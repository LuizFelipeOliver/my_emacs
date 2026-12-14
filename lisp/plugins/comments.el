;;; comments.el --- Destaque e busca de TODO/FIXME em comentários (estilo todo-comments.nvim) -*- lexical-binding: t; -*-

(use-package hl-todo
  :custom
  (hl-todo-keyword-faces
   '(("TODO"    . "#42c6ff")
     ("FIXME"   . "#e61f44")
     ("BUG"     . "#e61f44")
     ("HACK"    . "#ffd400")
     ("WARN"    . "#ffd400")
     ("WARNING" . "#ffd400")
     ("NOTE"    . "#a7da1e")
     ("PERF"    . "#ff2afc")
     ("XXX"     . "#df85ff")))
  :config
  (global-hl-todo-mode 1))

;; Busca de TODO/FIXME no buffer e no projeto inteiro via Consult
(use-package consult-todo
  :after (hl-todo consult))

(provide 'plugins/comments)
;;; comments.el ends here
