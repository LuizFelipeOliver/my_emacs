;;; options.el --- Opções do editor e visual (estilo init.lua) -*- lexical-binding: t; -*-

;; Interface limpa, fonte e transparência real do fundo (blur do Hyprland)
(set-fringe-mode 10)
(set-face-attribute 'default nil :font "Iosevka Nerd Font Mono" :height 110)
(add-to-list 'default-frame-alist '(alpha-background . 90))
(set-frame-parameter nil 'alpha-background 90)

;; Tema Synthwave neon (doom-outrun-electric)
(use-package doom-themes
  :custom
  (doom-themes-enable-bold t)
  (doom-themes-enable-italic t)
  (doom-outrun-electric-brighter-modeline t)
  :config
  (load-theme 'doom-outrun-electric t)
  (doom-themes-org-config))

;; Qualidade de vida nativa
(electric-pair-mode 1)               ; fecha (), [], {}, "" automaticamente
(which-key-mode 1)                   ; mostra atalhos disponíveis ao pausar
(setq which-key-idle-delay 0.3)      ; delay de 300ms (igual ao which-key.lua)
(recentf-mode 1)                     ; histórico de arquivos recentes
(global-auto-revert-mode 1)          ; autoread: recarrega arquivos mudados fora

;; Indentação de 4 espaços e sem quebra de linha (igual ao init.lua)
(setq-default tab-width 4
              indent-tabs-mode nil
              truncate-lines t)

;; Scroll mais suave (cursor com folga vertical e horizontal)
(setq scroll-margin 8
      scroll-conservatively 101
      hscroll-margin 5
      hscroll-step 5)

;; Remove espaços no final da linha ao salvar (igual ao BufWritePre)
(add-hook 'before-save-hook #'delete-trailing-whitespace)

;; Números relativos (igual ao relativenumber)
(setq display-line-numbers-type 'relative)
(column-number-mode 1)
(global-display-line-numbers-mode 1)

(dolist (mode '(org-mode-hook
                term-mode-hook
                eshell-mode-hook
                vterm-mode-hook
                ghostel-mode-hook
                dashboard-mode-hook))
  (add-hook mode (lambda () (display-line-numbers-mode 0))))

;; Guarda customizações automáticas do Emacs fora do init.el
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-exists-p custom-file)
  (load custom-file nil 'nomessage))

(provide 'config/options)
;;; options.el ends here
