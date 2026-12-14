;;; terminal.el --- Terminal libghostty (ghostel) com Fish + fallback vterm -*- lexical-binding: t; -*-

;; Ghostel: emulador baseado em libghostty-vt (Kitty protocols, truecolor, Fish nativo)
(use-package ghostel
  :custom
  (ghostel-shell "/usr/bin/fish")
  (ghostel-module-auto-install 'download)
  (ghostel-kill-buffer-on-exit t)
  (ghostel-keymap-exceptions
   '("C-c" "C-x" "C-u" "C-h" "M-x" "M-:" "C-\\" "M-h" "M-j" "M-k" "M-l"))
  :bind (:map ghostel-mode-map
              ("M-h" . evil-window-left)
              ("M-j" . evil-window-down)
              ("M-k" . evil-window-up)
              ("M-l" . evil-window-right)))

;; Integração oficial do Ghostel com Evil Mode (insert/normal + alt-screen TUIs)
(use-package evil-ghostel
  :after (ghostel evil)
  :hook (ghostel-mode . evil-ghostel-mode))

(defun my/terminal-toggle ()
  "Abre ou esconde um split horizontal embaixo com ghostel (estilo toggleterm)."
  (interactive)
  (let* ((buf (get-buffer "*ghostel*"))
         (win (and buf (get-buffer-window buf))))
    (if win
        (delete-window win)
      (let ((new-win (split-window-below (floor (* 0.7 (window-height))))))
        (select-window new-win)
        (if buf
            (switch-to-buffer buf)
          (ghostel))))))

(defun my/terminal-vsplit ()
  "Abre um split vertical ao lado com ghostel (ótimo para TUIs como agy ou yazi)."
  (interactive)
  (let* ((buf (get-buffer "*ghostel*"))
         (win (and buf (get-buffer-window buf))))
    (if win
        (select-window win)
      (select-window (split-window-right))
      (if buf
          (switch-to-buffer buf)
        (ghostel)))))

;; vterm mantido como backend do module-ai-term.el
(use-package vterm
  :custom
  (vterm-shell "/usr/bin/fish")
  (vterm-always-compile-module t)
  (vterm-max-scrollback 10000)
  (vterm-kill-buffer-on-exit t)
  :bind (:map vterm-mode-map
              ("M-h" . evil-window-left)
              ("M-j" . evil-window-down)
              ("M-k" . evil-window-up)
              ("M-l" . evil-window-right)))

(provide 'plugins/terminal)
;;; terminal.el ends here
