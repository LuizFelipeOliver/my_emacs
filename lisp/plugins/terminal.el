;;; terminal.el --- Terminal nativo em C (vterm) com splits rápidos -*- lexical-binding: t; -*-

(use-package vterm
  :custom
  (vterm-shell "/usr/bin/fish")
  (vterm-always-compile-module t)
  (vterm-max-scrollback 10000)
  (vterm-kill-buffer-on-exit t)
  :bind (:map vterm-mode-map
              ;; Permite sair do vterm para outros splits com Alt+hjkl (igual ao Neovim)
              ("M-h" . evil-window-left)
              ("M-j" . evil-window-down)
              ("M-k" . evil-window-up)
              ("M-l" . evil-window-right)))

(defun my/vterm-toggle ()
  "Abre ou esconde um split horizontal embaixo com vterm (estilo toggleterm)."
  (interactive)
  (let* ((buf (get-buffer "*vterm*"))
         (win (and buf (get-buffer-window buf))))
    (if win
        (delete-window win)
      (let ((new-win (split-window-below (floor (* 0.7 (window-height))))))
        (select-window new-win)
        (if buf
            (switch-to-buffer buf)
          (vterm))))))

(defun my/vterm-vsplit ()
  "Abre um split vertical ao lado com vterm (ótimo para TUIs como agy)."
  (interactive)
  (let* ((buf (get-buffer "*vterm*"))
         (win (and buf (get-buffer-window buf))))
    (if win
        (select-window win)
      (select-window (split-window-right))
      (if buf
          (switch-to-buffer buf)
        (vterm)))))

(provide 'plugins/terminal)
;;; terminal.el ends here
