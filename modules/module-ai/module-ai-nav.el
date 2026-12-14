;;; module-ai-nav.el --- Navegação semântica: LSP primeiro, provider depois (estilo nav.lua) -*- lexical-binding: t; -*-

(require 'eglot)
(require 'module-ai-provider)
(require 'module-ai-term)
(require 'module-ai-send)
(require 'module-ai-prompt)

(defun module-ai-nav--lsp-jump (query)
  "Tenta pular via LSP `workspace/symbol' do Eglot para QUERY. Retorna non-nil se achar."
  (when-let* ((server (eglot-current-server)))
    (ignore-errors
      (let ((items (jsonrpc-request server :workspace/symbol
                                    `(:query ,query)
                                    :timeout 1)))
        (when (and (vectorp items) (> (length items) 0))
          (let* ((item (aref items 0))
                 (loc (plist-get item :location))
                 (uri (plist-get loc :uri))
                 (range (plist-get loc :range))
                 (start (plist-get range :start))
                 (line (1+ (or (plist-get start :line) 0)))
                 (file (and uri (eglot-uri-to-path uri))))
            (when (and file (file-readable-p file))
              (find-file file)
              (goto-char (point-min))
              (forward-line (1- line))
              t)))))))

(defun module-ai-nav--parse-output (text)
  "Extrai (CAMINHO . LINHA-OPCIONAL) da primeira linha útil de TEXT."
  (let ((lines (split-string text "\n" t "[ \t\r]+"))
        (found nil))
    (dolist (line lines)
      (unless found
        (let ((clean (replace-regexp-in-string "\\`[`'\"]+\\|[`'\"]+\\'" "" (string-trim line))))
          (unless (string-empty-p clean)
            (setq found clean)))))
    (when found
      (if (string-match "\\`\\(.+\\):\\([0-9]+\\)\\'" found)
          (cons (match-string 1 found) (string-to-number (match-string 2 found)))
        (cons found nil)))))

(defun module-ai-nav-go ()
  "Pergunta uma descrição e abre o arquivo mais provável (LSP → provider IA)."
  (interactive)
  (let ((root (module-ai-project-root)))
    (module-ai-prompt-open
     nil
     (lambda (query)
       (unless (module-ai-nav--lsp-jump query)
         (let* ((prov (module-ai-provider-current))
                (cmd (funcall (module-ai-provider-nav-cmd prov) query))
                (out-buf (generate-new-buffer " *module-ai-nav*"))
                (default-directory root))
           (module-ai-spin-start)
           (make-process
            :name "module-ai-nav"
            :buffer out-buf
            :command cmd
            :noquery t
            :sentinel
            (lambda (proc _event)
              (when (memq (process-status proc) '(exit signal))
                (let ((raw (if (buffer-live-p out-buf)
                               (with-current-buffer out-buf (buffer-string))
                             "")))
                  (when (buffer-live-p out-buf) (kill-buffer out-buf))
                  (module-ai-spin-stop)
                  (let* ((parsed (module-ai-nav--parse-output raw))
                         (rel (car parsed))
                         (lnum (cdr parsed))
                         (full (and rel (expand-file-name rel root))))
                    (if (and full (file-readable-p full))
                        (progn
                          (find-file full)
                          (when lnum
                            (goto-char (point-min))
                            (forward-line (1- lnum))))
                      (message "[module-ai] %s não achou arquivo para: %s"
                               (module-ai-provider-name prov) query)))))))))))))

(provide 'module-ai-nav)
;;; module-ai-nav.el ends here
