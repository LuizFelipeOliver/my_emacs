;;; module-ai-prompt.el --- Janela flutuante de prompt multi-linha com histórico -*- lexical-binding: t; -*-

(require 'module-ai-provider)
(require 'module-ai-send)

(defvar module-ai-prompt--frame nil
  "Child-frame flutuante atual do prompt (em modo GUI).")

(defvar-local module-ai-prompt--on-submit nil)
(defvar-local module-ai-prompt--origin-win nil)
(defvar-local module-ai-prompt--origin-frame nil)
(defvar-local module-ai-prompt--hist-idx 0)

(defvar module-ai-prompt-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "RET") #'module-ai-prompt-submit)
    (define-key map (kbd "<return>") #'module-ai-prompt-submit)
    (define-key map (kbd "C-j") #'newline)
    (define-key map (kbd "<escape>") #'module-ai-prompt-cancel)
    (define-key map (kbd "C-g") #'module-ai-prompt-cancel)
    (define-key map (kbd "C-c C-k") #'module-ai-prompt-cancel)
    (define-key map (kbd "<up>") #'module-ai-prompt-history-prev)
    (define-key map (kbd "<down>") #'module-ai-prompt-history-next)
    map)
  "Mapa de teclas do buffer de prompt do `module-ai'.")

(define-derived-mode module-ai-prompt-mode text-mode "AI-Prompt"
  "Modo para digitar prompts rápidos para o provider de IA."
  (visual-line-mode 1)
  (display-line-numbers-mode 0)
  (setq-local mode-line-format nil)
  (setq-local tab-line-format nil))

(with-eval-after-load 'evil
  (evil-define-key '(insert normal) module-ai-prompt-mode-map
    (kbd "RET") #'module-ai-prompt-submit
    (kbd "<return>") #'module-ai-prompt-submit
    (kbd "C-j") #'newline
    (kbd "<escape>") #'module-ai-prompt-cancel
    (kbd "<up>") #'module-ai-prompt-history-prev
    (kbd "<down>") #'module-ai-prompt-history-next)
  (evil-define-key 'normal module-ai-prompt-mode-map
    (kbd "q") #'module-ai-prompt-cancel))

(defun module-ai-prompt--close ()
  "Fecha a janela/child-frame e o buffer do prompt, restaurando o foco anterior."
  (let ((origin-win module-ai-prompt--origin-win)
        (origin-frame module-ai-prompt--origin-frame)
        (buf (current-buffer))
        (win (selected-window)))
    (cond
     ((and module-ai-prompt--frame (frame-live-p module-ai-prompt--frame))
      (delete-frame module-ai-prompt--frame)
      (setq module-ai-prompt--frame nil))
     ((window-live-p win)
      (delete-window win)))
    (when (buffer-live-p buf)
      (kill-buffer buf))
    (when (and origin-frame (frame-live-p origin-frame))
      (select-frame-set-input-focus origin-frame))
    (when (and origin-win (window-live-p origin-win))
      (select-window origin-win))))

(defun module-ai-prompt-cancel ()
  "Cancela e fecha o prompt sem enviar."
  (interactive)
  (module-ai-prompt--close))

(defun module-ai-prompt-submit ()
  "Envia o conteúdo do prompt para `on-submit' ou `module-ai-send'."
  (interactive)
  (let ((text (string-trim (buffer-string)))
        (callback (or module-ai-prompt--on-submit #'module-ai-send)))
    (module-ai-prompt--close)
    (unless (string-empty-p text)
      (funcall callback text))))

(defun module-ai-prompt--hist-nav (delta)
  "Navega pelo `module-ai-history' usando DELTA (-1 mais antigo, +1 mais novo)."
  (let* ((len (length module-ai-history))
         (next (max 0 (min (+ module-ai-prompt--hist-idx delta) len))))
    (unless (= next module-ai-prompt--hist-idx)
      (setq module-ai-prompt--hist-idx next)
      (erase-buffer)
      (when (< next len)
        (insert (nth next module-ai-history))))))

(defun module-ai-prompt-history-prev ()
  "Mostra o prompt anterior do histórico."
  (interactive)
  (module-ai-prompt--hist-nav -1))

(defun module-ai-prompt-history-next ()
  "Mostra o próximo prompt do histórico."
  (interactive)
  (module-ai-prompt--hist-nav 1))

(defun module-ai-prompt--open-child-frame (buf parent)
  "Cria um child-frame flutuante acima da modeline exibindo BUF sobre PARENT."
  (when (and module-ai-prompt--frame (frame-live-p module-ai-prompt--frame))
    (delete-frame module-ai-prompt--frame))
  (let* ((width (max 56 (floor (* 0.55 (frame-width parent)))))
         (height 5)
         (border-color (or (face-foreground 'font-lock-keyword-face nil t) "#fabd2f"))
         (frame (make-frame
                 `((parent-frame . ,parent)
                   (left . 0.5)
                   (top . 0.68)
                   (width . ,width)
                   (height . ,height)
                   (minibuffer . nil)
                   (undecorated . t)
                   (internal-border-width . 2)
                   (child-frame-border-width . 2)
                   (menu-bar-lines . 0)
                   (tool-bar-lines . 0)
                   (tab-bar-lines . 0)
                   (vertical-scroll-bars . nil)
                   (horizontal-scroll-bars . nil)
                   (left-fringe . 8)
                   (right-fringe . 8)
                   (no-other-frame . t)
                   (skip-taskbar . t)
                   (unsplittable . t)
                   (auto-raise . t)))))
    (when (facep 'child-frame-border)
      (set-face-background 'child-frame-border border-color frame))
    (set-face-background 'internal-border border-color frame)
    (setq module-ai-prompt--frame frame)
    (select-frame-set-input-focus frame)
    (switch-to-buffer buf)
    (selected-window)))

(defun module-ai-prompt-open (&optional prefill on-submit)
  "Abre uma caixinha flutuante acima da modeline para digitar um prompt.
PREFILL (string opcional) preenche o buffer inicial.
ON-SUBMIT (função opcional) recebe o texto no lugar de `module-ai-send'."
  (interactive)
  (let* ((origin-win (selected-window))
         (origin-frame (selected-frame))
         (prov-name (module-ai-provider-name (module-ai-provider-current)))
         (buf (get-buffer-create "*module-ai-prompt*")))
    (with-current-buffer buf
      (erase-buffer)
      (module-ai-prompt-mode)
      (setq module-ai-prompt--on-submit on-submit
            module-ai-prompt--origin-win origin-win
            module-ai-prompt--origin-frame origin-frame
            module-ai-prompt--hist-idx (length module-ai-history))
      (setq-local header-line-format
                  (format " %s · ⏎ envia · C-j nova linha · ↑↓ histórico · Esc sai "
                          prov-name))
      (when prefill
        (insert prefill))
      (goto-char (point-max)))
    (if (display-graphic-p origin-frame)
        (module-ai-prompt--open-child-frame buf origin-frame)
      (let ((win (display-buffer-in-side-window
                  buf
                  '((side . top)
                    (slot . 1)
                    (window-height . 5)))))
        (select-window win)))
    (when (fboundp 'evil-insert-state)
      (evil-insert-state))))

(provide 'module-ai-prompt)
;;; module-ai-prompt.el ends here
