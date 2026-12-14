;;; module-ai-term.el --- Janela lateral (side-window) com vterm para a TUI de IA -*- lexical-binding: t; -*-

(require 'project)
(require 'module-ai-provider)

(defvar module-ai-term--buf nil
  "Buffer vterm atual da TUI de IA.")

(defvar module-ai-term--win nil
  "Janela side-window atual da TUI de IA.")

(defun module-ai-project-root ()
  "Retorna o diretório raiz do projeto atual (ou `default-directory')."
  (expand-file-name
   (if-let* ((proj (project-current)))
       (project-root proj)
     default-directory)))

(defun module-ai-term-buffer ()
  "Retorna o buffer vterm da IA se ainda existir."
  (when (and module-ai-term--buf (buffer-live-p module-ai-term--buf))
    module-ai-term--buf))

(defun module-ai-term-live-p ()
  "Retorna non-nil se o buffer e processo vterm da IA estiverem ativos."
  (when-let* ((buf (module-ai-term-buffer))
              (proc (get-buffer-process buf)))
    (process-live-p proc)))

(defun module-ai-term-close-window ()
  "Fecha apenas a side-window da IA, mantendo o processo rodando."
  (interactive)
  (when (and module-ai-term--win (window-live-p module-ai-term--win))
    (delete-window module-ai-term--win))
  (setq module-ai-term--win nil))

(defun module-ai-term--display (buf)
  "Exibe BUF numa side-window à direita com 45% da largura."
  (let ((win (display-buffer-in-side-window
              buf
              '((side . right)
                (slot . 0)
                (window-width . 0.45)
                (window-parameters . ((no-delete-other-windows . t)))))))
    (setq module-ai-term--win win)
    win))

(defun module-ai-term-open (&optional focus)
  "Garante que a TUI do provider ativo está rodando e aberta na side-window.
Se FOCUS for non-nil, foca a janela e entra em insert state."
  (interactive)
  (require 'vterm)
  (let* ((prov (module-ai-provider-current))
         (tui-fn (module-ai-provider-tui-cmd prov))
         (root (module-ai-project-root))
         (origin (selected-window)))
    (unless tui-fn
      (user-error "[module-ai] %s não possui TUI interativa"
                  (module-ai-provider-name prov)))
    (let* ((need-start (not (module-ai-term-live-p)))
           (buf (if (module-ai-term-buffer)
                    module-ai-term--buf
                  (get-buffer-create (format "*module-ai:%s*" (module-ai-provider-name prov)))))
           (win (module-ai-term--display buf)))
      (setq module-ai-term--buf buf)
      (when need-start
        (let* ((resume (module-ai-provider-has-sessions-p root))
               (cmd (funcall tui-fn resume))
               (dir-name (file-name-nondirectory (directory-file-name root))))
          (with-selected-window win
            (let ((default-directory root)
                  (vterm-shell cmd)
                  (vterm-kill-buffer-on-exit nil))
              (vterm-mode)
              (display-line-numbers-mode 0)
              (setq-local header-line-format
                          (format " %s · %s   [q / C-c C-q fecha · Alt+hjkl navega]"
                                  (module-ai-provider-name prov)
                                  dir-name))
              (local-set-key (kbd "C-c C-q") #'module-ai-term-close-window)
              (when (fboundp 'evil-local-set-key)
                (evil-local-set-key 'normal (kbd "q") #'module-ai-term-close-window))))))
      (if focus
          (progn
            (select-window win)
            (when (fboundp 'evil-insert-state)
              (evil-insert-state)))
        (when (window-live-p origin)
          (select-window origin))))))

(defun module-ai-term-toggle ()
  "Alterna a side-window da TUI (abre → foca → esconde, igual ao term.lua)."
  (interactive)
  (let ((win-alive (and module-ai-term--win (window-live-p module-ai-term--win))))
    (cond
     ((not win-alive)
      (module-ai-term-open nil))
     ((eq (selected-window) module-ai-term--win)
      (module-ai-term-close-window))
     (t
      (select-window module-ai-term--win)
      (when (fboundp 'evil-insert-state)
        (evil-insert-state))))))

(defun module-ai-term-reset ()
  "Fecha a janela, encerra o processo e remove o buffer da TUI."
  (interactive)
  (module-ai-term-close-window)
  (when-let* ((buf (module-ai-term-buffer)))
    (when-let* ((proc (get-buffer-process buf)))
      (when (process-live-p proc)
        (set-process-query-on-exit-flag proc nil)
        (delete-process proc)))
    (kill-buffer buf))
  (setq module-ai-term--buf nil))

(provide 'module-ai-term)
;;; module-ai-term.el ends here
