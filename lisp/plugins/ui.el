;;; ui.el --- Visual: dashboard inicial, abas (mini.tabline), ícones e rainbow-delimiters -*- lexical-binding: t; -*-

;; Ícones Nerd Font (aproveitando sua Iosevka Nerd Font Mono)
(use-package nerd-icons)

;; Barra de status moderna com ícones Nerd Font, modo Vim, Git e LSP
(use-package doom-modeline
  :after nerd-icons
  :custom
  (doom-modeline-height 28)
  (doom-modeline-icon t)
  (doom-modeline-major-mode-icon t)
  (doom-modeline-buffer-file-name-style 'truncate-upto-project)
  :init
  (doom-modeline-mode 1))

;; Tela inicial moderna (estilo alpha.nvim / Doom dashboard)
(use-package dashboard
  :after nerd-icons
  :custom
  (dashboard-startup-banner 'logo)            ; logo do Emacs (ou 1, 2, 3 para banners ASCII)
  (dashboard-banner-logo-title "Bem-vindo ao Emacs")
  (dashboard-center-content t)
  (dashboard-vertically-center-content t)
  (dashboard-display-icons-p t)
  (dashboard-icon-type 'nerd-icons)
  (dashboard-set-heading-icons t)
  (dashboard-set-file-icons t)
  (dashboard-projects-backend 'project-el)
  (dashboard-items '((agenda    . 5)
                     (recents   . 6)
                     (projects  . 5)
                     (bookmarks . 5)))
  (dashboard-agenda-sort-strategy '(time-up priority-down))
  (dashboard-startupify-list '(dashboard-insert-banner
                               dashboard-insert-newline
                               dashboard-insert-banner-title
                               dashboard-insert-newline
                               dashboard-insert-navigator
                               dashboard-insert-newline
                               dashboard-insert-init-info
                               dashboard-insert-items
                               dashboard-insert-newline
                               dashboard-insert-footer))
  :config
  (dashboard-setup-startup-hook))

;; Barra de abas mostrando apenas buffers de usuário (igual ao mini.tabline)
(use-package tab-line
  :ensure nil
  :custom
  (tab-line-new-button-show nil)
  (tab-line-tabs-function #'my/user-buffers)
  :config
  (global-tab-line-mode 1))

;; Parênteses coloridos por nível em modos de programação
(use-package rainbow-delimiters
  :hook (prog-mode . rainbow-delimiters-mode))

(provide 'plugins/ui)
;;; ui.el ends here
