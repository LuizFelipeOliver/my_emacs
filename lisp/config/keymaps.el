;;; keymaps.el --- Atalhos globais e controle de buffers (estilo Neovim) -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'project)

;;; Funções auxiliares de buffers e navegação (estilo mini.lua + telescope.lua + oil.lua)

(defun my/user-buffer-p (buf)
  "Retorna t se BUF for um buffer de arquivo ou Dired (oculta *scratch* e internos)."
  (let ((name (buffer-name buf)))
    (and (buffer-live-p buf)
         (not (string-prefix-p " " name))
         (or (buffer-file-name buf)
             (with-current-buffer buf
               (derived-mode-p 'dired-mode))))))

(defun my/user-buffers ()
  "Lista os buffers de usuário abertos, mantendo uma ordem estável."
  (let ((bufs (seq-filter #'my/user-buffer-p (buffer-list))))
    (sort bufs (lambda (a b) (string< (buffer-name a) (buffer-name b))))))

(defun my/next-user-buffer ()
  "Vai para o próximo buffer de usuário (igual ao :bnext / Shift+l no Neovim)."
  (interactive)
  (let* ((bufs (my/user-buffers))
         (pos (cl-position (current-buffer) bufs)))
    (cond
     ((null bufs) (next-buffer))
     ((null pos) (switch-to-buffer (car bufs)))
     (t (switch-to-buffer (nth (mod (1+ pos) (length bufs)) bufs))))))

(defun my/prev-user-buffer ()
  "Vai para o buffer de usuário anterior (igual ao :bprevious / Shift+h no Neovim)."
  (interactive)
  (let* ((bufs (my/user-buffers))
         (pos (cl-position (current-buffer) bufs)))
    (cond
     ((null bufs) (previous-buffer))
     ((null pos) (switch-to-buffer (car (last bufs))))
     (t (switch-to-buffer (nth (mod (1- pos) (length bufs)) bufs))))))

(defun my/kill-other-buffers ()
  "Fecha todos os outros buffers de arquivos, mantendo apenas o atual (igual ao <leader>bo)."
  (interactive)
  (let ((current (current-buffer)))
    (dolist (buf (buffer-list))
      (when (and (not (eq buf current))
                 (buffer-file-name buf))
        (kill-buffer buf)))))

(defun my/find-files ()
  "Busca arquivos no projeto atual (ou abre `find-file' fora de projetos)."
  (interactive)
  (if (project-current)
      (call-interactively #'project-find-file)
    (call-interactively #'find-file)))

(defun my/find-config-file ()
  "Abre um arquivo dentro da pasta de config do Emacs (igual ao <leader>ve)."
  (interactive)
  (let ((default-directory user-emacs-directory))
    (call-interactively #'find-file)))

(defun my/dired-project-root ()
  "Abre o Dired na raiz do projeto atual (igual ao Oil na raiz)."
  (interactive)
  (if-let* ((proj (project-current)))
      (dired (project-root proj))
    (dired default-directory)))

;;; Atalhos Evil (espelhando init.lua, mini.lua, telescope.lua, oil.lua, tmux.lua, neogit.lua)

(with-eval-after-load 'evil
  (evil-set-leader '(normal visual motion) (kbd "SPC"))

  ;; Navegação entre splits com Alt+hjkl (igual ao plugins/tmux.lua)
  (evil-define-key '(normal visual motion) 'global
    (kbd "M-h") #'evil-window-left
    (kbd "M-j") #'evil-window-down
    (kbd "M-k") #'evil-window-up
    (kbd "M-l") #'evil-window-right)

  ;; Controles de buffers e leader no modo Normal
  (evil-define-key 'normal 'global
    ;; Trocar de buffer com Shift+h / Shift+l (igual ao mini.lua)
    (kbd "H") #'my/prev-user-buffer
    (kbd "L") #'my/next-user-buffer

    ;; Find / Busca (igual ao telescope.lua)
    (kbd "<leader>fd") #'my/find-files
    (kbd "<leader>ff") #'find-file
    (kbd "<leader>fr") #'recentf-open
    (kbd "<leader>fg") #'consult-ripgrep
    (kbd "<leader>fl") #'consult-line
    (kbd "<leader>ft") #'consult-todo-project
    (kbd "<leader>fh") #'describe-symbol
    (kbd "<leader>fk") #'describe-bindings
    (kbd "<leader>fm") #'consult-mark

    ;; Navegação de TODOs em comentários (igual ao todo-comments.nvim)
    (kbd "]t") #'hl-todo-next
    (kbd "[t") #'hl-todo-previous

    ;; Explorer (igual ao oil.lua — dentro do Dired, C-x C-q edita arquivos como buffer)
    (kbd "<leader>e")  #'dired-jump
    (kbd "<leader>E")  #'my/dired-project-root

    ;; Buffers (igual ao mini.lua)
    (kbd "<leader>bb") #'consult-buffer
    (kbd "<leader>bc") #'kill-current-buffer
    (kbd "<leader>bo") #'my/kill-other-buffers

    ;; Projetos
    (kbd "<leader>pp") #'project-switch-project
    (kbd "<leader>pf") #'project-find-file

    ;; Git (igual ao neogit.lua)
    (kbd "<leader>gg") #'magit-status

    ;; Org Mode / Agenda
    (kbd "<leader>oa") #'org-agenda
    (kbd "<leader>oc") #'org-capture
    (kbd "<leader>ot") #'my/org-open-agenda-file
    (kbd "<leader>oi") #'my/org-open-inbox-file

    ;; Mail (Gnus)
    (kbd "<leader>mm") #'gnus
    (kbd "<leader>mc") #'compose-mail

    ;; Terminal (ghostel / libghostty)
    (kbd "<leader>tt") #'my/terminal-toggle
    (kbd "<leader>tv") #'my/terminal-vsplit

    ;; Config / Elisp (igual ao init.lua: ve, vs, vx)
    (kbd "<leader>ve") #'my/find-config-file
    (kbd "<leader>vs") #'eval-buffer
    (kbd "<leader>vx") #'eval-defun)

  ;; Modo Visual
  (evil-define-key 'visual 'global
    (kbd "<leader>vx") #'eval-region))

;; Nomes dos grupos no which-key (igual ao plugins/which-key.lua)
(with-eval-after-load 'which-key
  (which-key-add-key-based-replacements
    "SPC f" "Find"
    "SPC b" "Buffer"
    "SPC c" "Code"
    "SPC g" "Git"
    "SPC m" "Mail"
    "SPC p" "Project"
    "SPC o" "Org"
    "SPC t" "Terminal"
    "SPC v" "Config/Elisp"))

(provide 'config/keymaps)
;;; keymaps.el ends here
