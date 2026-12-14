;;; vim.el --- Edição modal Vim (Evil + Collection + Commentary + Surround) -*- lexical-binding: t; -*-

(use-package evil
  :init
  (setq evil-want-integration t
        evil-want-keybinding nil
        evil-want-C-u-scroll t       ; Ctrl+u sobe meia tela (igual ao Vim)
        evil-undo-system 'undo-redo) ; u / Ctrl+r nativos do Emacs
  :config
  (evil-mode 1))

;; Atalhos estilo Vim no resto do Emacs (Magit, Dired, Help, Vertico, etc.)
(use-package evil-collection
  :after evil
  :config
  (evil-collection-init))

;; Comentar com gcc (linha) e gc (seleção/motion)
(use-package evil-commentary
  :after evil
  :config
  (evil-commentary-mode 1))

;; Envolver/trocar/remover delimitadores com ys, cs, ds (igual ao mini.surround)
(use-package evil-surround
  :after evil
  :config
  (global-evil-surround-mode 1))

(provide 'plugins/vim)
;;; vim.el ends here
