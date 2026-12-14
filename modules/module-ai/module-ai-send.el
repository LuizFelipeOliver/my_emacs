;;; module-ai-send.el --- Envio de prompts (TUI vterm ou headless com fila) + spinner -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'module-ai-provider)
(require 'module-ai-term)

(defvar module-ai-history nil
  "Histórico de prompts enviados (do mais antigo para o mais recente).")

;;; Spinner na mode-line

(defconst module-ai--spinner-frames
  ["⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏"]
  "Frames do spinner exibido na mode-line.")

(defvar module-ai--spinner-index 0)
(defvar module-ai--spinner-timer nil)
(defvar module-ai--spinner-text ""
  "Texto atual do spinner exibido em `global-mode-string'.")

(unless (member '(:eval module-ai--spinner-text) global-mode-string)
  (setq global-mode-string
        (append (or global-mode-string '(""))
                '((:eval module-ai--spinner-text)))))

(defun module-ai-spin-start ()
  "Inicia o spinner do provider ativo na mode-line."
  (unless module-ai--spinner-timer
    (let ((name (module-ai-provider-name (module-ai-provider-current))))
      (setq module-ai--spinner-timer
            (run-with-timer
             0 0.1
             (lambda ()
               (setq module-ai--spinner-index
                     (mod (1+ module-ai--spinner-index) (length module-ai--spinner-frames)))
               (setq module-ai--spinner-text
                     (format " %s %s... "
                             (aref module-ai--spinner-frames module-ai--spinner-index)
                             name))
               (force-mode-line-update t)))))))

(defun module-ai-spin-stop ()
  "Para o spinner e limpa o indicador da mode-line."
  (when module-ai--spinner-timer
    (cancel-timer module-ai--spinner-timer)
    (setq module-ai--spinner-timer nil))
  (setq module-ai--spinner-text "")
  (force-mode-line-update t))

;;; Recarregamento automático de arquivos modificados pela IA

(defun module-ai--revert-modified-buffers ()
  "Recarrega buffers de arquivos que mudaram no disco (equivalente ao checktime)."
  (dolist (buf (buffer-list))
    (when (and (buffer-live-p buf)
               (buffer-file-name buf)
               (not (buffer-modified-p buf))
               (file-exists-p (buffer-file-name buf))
               (not (verify-visited-file-modtime buf)))
      (with-current-buffer buf
        (revert-buffer t t t)))))

;;; Monitoramento de atividade na TUI (vterm)

(defvar module-ai--watch-timer nil)

(defun module-ai--watch-stop ()
  "Cancela o timer de monitoramento da TUI."
  (when module-ai--watch-timer
    (cancel-timer module-ai--watch-timer)
    (setq module-ai--watch-timer nil)))

(defun module-ai--watch-busy ()
  "Monitora as últimas linhas do vterm procurando `busy-strings' do provider."
  (module-ai--watch-stop)
  (let ((ticks 0)
        (seen nil)
        (prov (module-ai-provider-current)))
    (setq module-ai--watch-timer
          (run-with-timer
           0.5 0.5
           (lambda ()
             (setq ticks (1+ ticks))
             (let ((busy nil)
                   (buf (module-ai-term-buffer)))
               (when buf
                 (with-current-buffer buf
                   (save-excursion
                     (goto-char (point-max))
                     (forward-line -15)
                     (let ((tail (buffer-substring-no-properties (point) (point-max))))
                       (setq busy
                             (cl-some (lambda (pat) (string-match-p pat tail))
                                      (module-ai-provider-busy-strings prov)))))))
               (cond
                (busy
                 (setq seen t)
                 (module-ai-spin-start))
                (seen
                 (module-ai--watch-stop)
                 (module-ai-spin-stop)
                 (module-ai--revert-modified-buffers)
                 (message "[module-ai] %s finalizou" (module-ai-provider-name prov)))
                ((> ticks 30)
                 (module-ai--watch-stop)))))))))

;;; Fila headless assíncrona (make-process)

(defvar module-ai--sending nil)
(defvar module-ai--queue nil)

(defun module-ai--spawn-headless (prov text root resume)
  "Executa comando headless de PROV para TEXT em ROOT (com RESUME opcional)."
  (let* ((cmd (funcall (module-ai-provider-headless-cmd prov) text resume))
         (err-buf (generate-new-buffer " *module-ai-err*"))
         (out-buf (generate-new-buffer " *module-ai-out*"))
         (default-directory root))
    (module-ai-spin-start)
    (make-process
     :name (format "module-ai-%s" (module-ai-provider-name prov))
     :buffer out-buf
     :stderr err-buf
     :command cmd
     :noquery t
     :sentinel
     (lambda (proc _event)
       (when (memq (process-status proc) '(exit signal))
         (let* ((code (process-exit-status proc))
                (err-msg (if (buffer-live-p err-buf)
                             (with-current-buffer err-buf (string-trim (buffer-string)))
                           ""))
                (lock-pat (module-ai-provider-lock-pattern prov)))
           (when (buffer-live-p err-buf) (kill-buffer err-buf))
           (when (buffer-live-p out-buf) (kill-buffer out-buf))
           (if (and (/= code 0)
                    resume
                    lock-pat
                    (string-match-p (regexp-quote lock-pat) err-msg))
               ;; Sessão travada por outro processo → retenta sem -c
               (module-ai--spawn-headless prov text root nil)
             (module-ai-spin-stop)
             (module-ai--revert-modified-buffers)
             (if (zerop code)
                 (message "[module-ai] %s finalizou" (module-ai-provider-name prov))
               (message "[module-ai] %s falhou (%d): %s"
                        (module-ai-provider-name prov) code err-msg))
             (setq module-ai--sending nil)
             (module-ai--pump))))))))

(defun module-ai--pump ()
  "Consome o próximo item da fila headless, um por vez."
  (unless (or module-ai--sending (null module-ai--queue))
    (setq module-ai--sending t)
    (let* ((item (pop module-ai--queue))
           (text (car item))
           (root (cdr item))
           (prov (module-ai-provider-current))
           (resume (module-ai-provider-has-sessions-p root)))
      (module-ai--spawn-headless prov text root resume))))

;;; Interface pública

(defun module-ai-send (text)
  "Envia TEXT ao provider ativo (via vterm se aberto, ou fila headless)."
  (setq module-ai-history (append module-ai-history (list text)))
  (if (module-ai-term-live-p)
      (let ((buf (module-ai-term-buffer)))
        (with-current-buffer buf
          (vterm-send-string text))
        (run-at-time 0.2 nil
                     (lambda ()
                       (when (module-ai-term-live-p)
                         (with-current-buffer (module-ai-term-buffer)
                           (vterm-send-return)))))
        (module-ai--watch-busy))
    (setq module-ai--queue
          (append module-ai--queue (list (cons text (module-ai-project-root)))))
    (module-ai--pump)))

(provide 'module-ai-send)
;;; module-ai-send.el ends here
