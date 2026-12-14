;;; agy.el --- Provider Antigravity CLI (agy) -*- lexical-binding: t; -*-

(require 'module-ai-provider)

(defun module-ai--agy-has-sessions (cwd)
  "Retorna non-nil se existe conversa salva do agy para CWD."
  (let ((cache (expand-file-name "~/.gemini/antigravity-cli/cache/last_conversations.json")))
    (when (file-readable-p cache)
      (ignore-errors
        (let* ((json (with-temp-buffer
                       (insert-file-contents cache)
                       (json-parse-string (buffer-string) :object-type 'hash-table)))
               (clean (directory-file-name (expand-file-name cwd)))
               (real (directory-file-name (file-truename cwd))))
          (and (hash-table-p json)
               (or (gethash clean json)
                   (gethash real json))))))))

(module-ai-register-provider
 (make-module-ai-provider
  :name "agy"
  :has-sessions #'module-ai--agy-has-sessions
  :tui-cmd (lambda (resume)
             (concat (if resume "agy -c" "agy") " --dangerously-skip-permissions"))
  :headless-cmd (lambda (text resume)
                  (append '("agy")
                          (when resume '("-c"))
                          '("--dangerously-skip-permissions" "-p")
                          (list text)))
  :inline-cmd (lambda (text)
                (list "agy"
                      "--disable-slash-commands"
                      "--mode" "plan"
                      "-p"
                      text))
  :nav-cmd (lambda (query)
             (list "agy"
                   "--disable-slash-commands"
                   "-p"
                   (format "qual arquivo do diretório atual melhor corresponde a: %s? responda APENAS com o caminho relativo do arquivo mais provável, sem explicação"
                           query)))
  :busy-strings '("[Tt]hinking"
                  "[Ww]orking"
                  "[Rr]unning"
                  "[Ee]sc to interrupt"
                  "[Ee]sc to cancel"
                  "[Aa]pprove"
                  "[Pp]ermission")
  :lock-pattern nil))

(provide 'module-ai-provider-agy)
;;; agy.el ends here
