;;; packages.el --- Gerenciador de pacotes (estilo config/lazy.lua) -*- lexical-binding: t; -*-

(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)

(package-initialize)

(unless package-archive-contents
  (package-refresh-contents))

(require 'use-package)
(setq use-package-always-ensure t)

(provide 'config/packages)
;;; packages.el ends here
