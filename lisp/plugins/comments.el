;;; comments.el --- Destaque e busca de TODO/FIXME em comentários (estilo todo-comments.nvim) -*- lexical-binding: t; -*-

(use-package hl-todo
  :custom
  (hl-todo-keyword-faces
   '(("TODO"    . "#83a598")
     ("FIXME"   . "#fb4934")
     ("BUG"     . "#fb4934")
     ("HACK"    . "#fabd2f")
     ("WARN"    . "#fabd2f")
     ("WARNING" . "#fabd2f")
     ("NOTE"    . "#8ec07c")
     ("PERF"    . "#d3869b")
     ("XXX"     . "#fe8019")))
  :config
  (global-hl-todo-mode 1))

;; Busca de TODO/FIXME no buffer e no projeto inteiro via Consult
(use-package consult-todo
  :after (hl-todo consult))

(provide 'plugins/comments)
;;; comments.el ends here
