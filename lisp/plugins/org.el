;;; org.el --- Org Mode, Org Agenda, Org Capture e org-modern -*- lexical-binding: t; -*-

(use-package org
  :ensure nil
  :hook (org-mode . visual-line-mode)
  :custom
  ;; Visual limpo
  (org-startup-indented t)
  (org-hide-emphasis-markers t)
  (org-ellipsis " ▾")
  (org-src-fontify-natively t)
  (org-src-tab-acts-natively t)
  (org-src-lang-modes
   '(("go" . go-ts)
     ("golang" . go-ts)
     ("c" . c-ts)
     ("cpp" . c++-ts)
     ("c++" . c++-ts)
     ("lua" . lua-ts)
     ("js" . js-ts)
     ("javascript" . js-ts)
     ("ts" . typescript-ts)
     ("typescript" . typescript-ts)
     ("tsx" . tsx-ts)
     ("php" . php-ts)
     ("json" . json-ts)
     ("yaml" . yaml-ts)
     ("elisp" . emacs-lisp)
     ("emacs-lisp" . emacs-lisp)
     ("sh" . sh)
     ("bash" . sh)))

  ;; Arquivos da Agenda em ~/orgfiles (mesma pasta do Neovim)
  (org-directory "~/orgfiles")
  (org-agenda-files '("~/orgfiles"))
  (org-default-notes-file "~/orgfiles/inbox.org")

  ;; Estados de tarefas e registro de conclusão
  (org-todo-keywords
   '((sequence "TODO(t)" "DOING(p)" "WAIT(w)" "|" "DONE(d)" "CANCEL(c)")))
  (org-log-done 'time)

  ;; Agenda: mostra os próximos 7 dias a partir de hoje
  (org-agenda-span 'week)
  (org-agenda-start-on-weekday nil)
  (org-agenda-start-with-log-mode t)
  (org-agenda-window-setup 'current-window)

  ;; Templates de captura rápida (SPC o c)
  (org-capture-templates
   '(("t" "Tarefa com data" entry
      (file+headline "~/orgfiles/agenda.org" "Tarefas")
      "* TODO %?\n  SCHEDULED: %^t\n  %i"
      :empty-lines 1)
     ("i" "Inbox (tarefa rápida)" entry
      (file+headline "~/orgfiles/inbox.org" "Inbox")
      "* TODO %?\n  %U\n  %i"
      :empty-lines 1)
     ("e" "Evento / Compromisso" entry
      (file+headline "~/orgfiles/agenda.org" "Compromissos")
      "* %?\n  %^T\n  %i"
      :empty-lines 1)
     ("n" "Nota rápida" entry
      (file+headline "~/orgfiles/notes.org" "Notas")
      "* %?\n  %U\n  %i"
      :empty-lines 1))))

;; Estilo moderno para títulos, checkboxes, datas, tags e Org Agenda
(use-package org-modern
  :after org
  :custom
  (org-modern-star 'replace)
  :config
  (global-org-modern-mode 1))

(defun my/org-open-agenda-file ()
  "Abre diretamente ~/orgfiles/agenda.org."
  (interactive)
  (find-file (expand-file-name "agenda.org" org-directory)))

(defun my/org-open-inbox-file ()
  "Abre diretamente ~/orgfiles/inbox.org."
  (interactive)
  (find-file (expand-file-name "inbox.org" org-directory)))

(provide 'plugins/org)
;;; org.el ends here
