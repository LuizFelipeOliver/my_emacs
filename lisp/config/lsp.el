;;; lsp.el --- LSP nativo com Eglot + Flymake (estilo config/lsp/init.lua) -*- lexical-binding: t; -*-

;; Garante que o Emacs encontre os LSPs já instalados pelo Mason, Go e npm
(dolist (dir '("~/.local/share/nvim/mason/bin"
               "~/go/bin"
               "~/.npm-global/bin"
               "~/.local/bin"))
  (let ((expanded (expand-file-name dir)))
    (when (file-directory-p expanded)
      (add-to-list 'exec-path expanded)
      (unless (string-match-p (regexp-quote expanded) (or (getenv "PATH") ""))
        (setenv "PATH" (concat expanded path-separator (getenv "PATH")))))))

;; Eglot (cliente LSP nativo do Emacs 29+)
(use-package eglot
  :ensure nil
  :hook ((c-mode . eglot-ensure)
         (c-ts-mode . eglot-ensure)
         (c++-mode . eglot-ensure)
         (c++-ts-mode . eglot-ensure)
         (go-ts-mode . eglot-ensure)
         (js-mode . eglot-ensure)
         (js-ts-mode . eglot-ensure)
         (typescript-ts-mode . eglot-ensure)
         (tsx-ts-mode . eglot-ensure)
         (lua-ts-mode . eglot-ensure)
         (php-ts-mode . eglot-ensure))
  :custom
  (eglot-autoshutdown t) ; desliga o server quando fechar os arquivos do projeto
  (eglot-events-buffer-config '(:size 0 :format full)) ; menos uso de memória
  :config
  ;; Flags do clangd (espelhando lua/config/lsp/cpp.lua)
  (add-to-list 'eglot-server-programs
               '((c-mode c-ts-mode c++-mode c++-ts-mode)
                 . ("clangd"
                    "--background-index"
                    "--clang-tidy"
                    "--header-insertion=iwyu"
                    "--completion-style=detailed"
                    "--function-arg-placeholders"
                    "--fallback-style=llvm")))

  ;; Configurações de workspace para gopls (espelhando lua/config/lsp/go.lua)
  (setq-default eglot-workspace-configuration
                '(:gopls (:gofumpt t)))

  ;; Atalhos LSP no modo Normal (espelhando lua/config/lsp/init.lua)
  (with-eval-after-load 'evil
    (evil-define-key 'normal eglot-mode-map
      (kbd "gd") #'xref-find-definitions
      (kbd "gr") #'xref-find-references
      (kbd "gI") #'eglot-find-implementation
      (kbd "K")  #'eldoc-doc-buffer
      (kbd "[d") #'flymake-goto-prev-error
      (kbd "]d") #'flymake-goto-next-error
      (kbd "<leader>cr") #'eglot-rename
      (kbd "<leader>ca") #'eglot-code-actions
      (kbd "<leader>cf") #'eglot-format-buffer
      (kbd "<leader>cd") #'consult-flymake)))

;; ElDoc: mostra assinatura/doc discretamente no rodapé ao mover o cursor
(use-package eldoc
  :ensure nil
  :custom
  (eldoc-idle-delay 0.3)
  (eldoc-echo-area-use-multiline-p nil))

(provide 'config/lsp)
;;; lsp.el ends here
