;;; git.el --- Git no Emacs (Magit + Forge + diff-hl estilo gitsigns) -*- lexical-binding: t; -*-

;; Magit (interface Git completa, equivalente ao Neogit)
(use-package magit
  :bind ("C-x g" . magit-status))

;; Forge (Issues e PRs do GitHub/GitLab dentro do Magit)
(use-package forge
  :after magit)

;; Indicadores de alteração Git na margem (igual ao gitsigns.nvim)
(use-package diff-hl
  :hook ((prog-mode . diff-hl-mode)
         (org-mode . diff-hl-mode)
         (dired-mode . diff-hl-dired-mode)
         (magit-pre-refresh . diff-hl-magit-pre-refresh)
         (magit-post-refresh . diff-hl-magit-post-refresh)))

(provide 'plugins/git)
;;; git.el ends here
