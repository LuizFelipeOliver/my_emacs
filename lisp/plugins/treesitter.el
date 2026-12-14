;;; treesitter.el --- Tree-sitter nativo + treesit-auto (estilo plugins/treesitter.lua) -*- lexical-binding: t; -*-

(use-package treesit-auto
  :custom
  (treesit-auto-install 'prompt) ; pergunta antes de compilar uma gramática que ainda não existe
  (treesit-auto-langs '(c cpp go gomod javascript typescript tsx php lua json yaml bash))
  :config
  (treesit-auto-add-to-auto-mode-alist 'all)
  (global-treesit-auto-mode 1))

(provide 'plugins/treesitter)
;;; treesitter.el ends here
