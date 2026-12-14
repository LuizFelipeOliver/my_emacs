;;; init.el --- Minha configuração do Emacs (estrutura estilo Neovim) -*- lexical-binding: t; -*-

;; Adiciona ~/.config/emacs/lisp ao load-path (equivalente à pasta lua/ do Neovim)
(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

;;; Core (equivalente a lua/config/)
(require 'config/packages)
(require 'config/options)
(require 'config/keymaps)
(require 'config/lsp)

;;; Plugins (equivalente a lua/plugins/)
(require 'plugins/ui)
(require 'plugins/vim)
(require 'plugins/completion)
(require 'plugins/treesitter)
(require 'plugins/comments)
(require 'plugins/terminal)
(require 'plugins/git)
(require 'plugins/org)
(require 'plugins/mail)

;;; Módulos próprios separados (independentes da config principal)
(add-to-list 'load-path (expand-file-name "modules/module-ai" user-emacs-directory))
(require 'module-ai)

;;; init.el ends here
