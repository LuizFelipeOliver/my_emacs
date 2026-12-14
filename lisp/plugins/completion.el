;;; completion.el --- Busca estilo Telescope (Vertico/Consult) e popup (Corfu) -*- lexical-binding: t; -*-

;; Lista vertical no minibuffer com navegação Ctrl+j / Ctrl+k
(use-package vertico
  :init
  (vertico-mode 1)
  :custom
  (vertico-cycle t)
  :bind (:map vertico-map
              ("C-j" . vertico-next)
              ("C-k" . vertico-previous)))

;; Busca fuzzy + palavras fora de ordem (igual ao fzf no Telescope)
(use-package orderless
  :custom
  (completion-styles '(orderless basic))
  (orderless-matching-styles '(orderless-literal orderless-regexp orderless-flex))
  (completion-category-overrides '((file (styles basic partial-completion)))))

;; Descrições e atalhos ao lado de cada item no minibuffer
(use-package marginalia
  :init
  (marginalia-mode 1))

;; Busca com preview ao vivo (buffers, ripgrep, linhas, marks)
(use-package consult
  :bind (("C-x b" . consult-buffer)
         ("M-s l" . consult-line)
         ("M-s r" . consult-ripgrep)))

;; Popup de autocomplete minimalista no código (igual ao completeopt/blink do Neovim)
(use-package corfu
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.2)
  (corfu-auto-prefix 2)
  (corfu-cycle t)
  :bind (:map corfu-map
              ("C-j" . corfu-next)
              ("C-k" . corfu-previous))
  :init
  (global-corfu-mode 1))

(provide 'plugins/completion)
;;; completion.el ends here
