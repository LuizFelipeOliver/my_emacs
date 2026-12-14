;;; module-ai.el --- Módulo de IA separado e plugável (estilo Neovim module-ai) -*- lexical-binding: t; -*-

(require 'flymake)
(require 'module-ai-provider)
(require 'module-ai-term)
(require 'module-ai-send)
(require 'module-ai-prompt)
(require 'module-ai-nav)
(require 'module-ai-inline)

;;; Comandos rápidos para seleção (igual ao init.lua)

(defvar module-ai-commands
  '(("explique o que este trecho faz, em português, de forma direta" . inline)
    ("revise este trecho: bugs, edge cases e performance. seja direto" . inline)
    ("refatore este trecho deixando mais simples, sem mudar o comportamento" . edit)
    ("escreva testes para este trecho" . edit)
    ("escreva um post de LinkedIn sobre esta mudança, em português, tom casual" . inline))
  "Comandos rápidos de `module-ai-command-on-selection' (texto . inline|edit).")

;;; Helpers de contexto do buffer

(defun module-ai--relative-path ()
  "Retorna o caminho relativo do arquivo atual à raiz do projeto (ou nil)."
  (when buffer-file-name
    (file-relative-name buffer-file-name (module-ai-project-root))))

(defun module-ai--selection-ref (beg end)
  "Retorna referência `arquivo:inicio-fim' para a região entre BEG e END."
  (let* ((path (or (module-ai--relative-path) (buffer-name)))
         (s (line-number-at-pos beg))
         (e (line-number-at-pos
             (if (and (> end beg)
                      (save-excursion (goto-char end) (bolp)))
                 (1- end)
               end))))
    (format "%s:%d-%d" path (min s e) (max s e))))

(defun module-ai--mode-language ()
  "Retorna o nome legível da linguagem do buffer atual (ex: `go', `lua')."
  (replace-regexp-in-string "\\(-ts\\)?-mode\\'" "" (symbol-name major-mode)))

(defun module-ai--pseudo-send (ref scope)
  "Salva o buffer e envia prompt de pseudocode → código real para REF e SCOPE."
  (let ((rel (module-ai--relative-path)))
    (if (null rel)
        (message "[module-ai] Salve o arquivo primeiro — o %s lê do disco"
                 (module-ai-provider-name (module-ai-provider-current)))
      (when (buffer-modified-p)
        (save-buffer))
      (let ((lang (module-ai--mode-language)))
        (module-ai-send
         (format "%s\nos comentários %s descrevem a intenção — implemente/corrija o código%s para cumpri-los, mantendo os comentários como documentação"
                 ref
                 scope
                 (if (string-empty-p lang) "" (concat " em " lang))))))))

;;; Comandos interativos

(defun module-ai-prompt-with-selection (beg end)
  "Abre o prompt preenchido com a referência `arquivo:L1-L2' da seleção."
  (interactive "r")
  (let ((ref (module-ai--selection-ref beg end)))
    (when (fboundp 'evil-exit-visual-state)
      (evil-exit-visual-state))
    (module-ai-prompt-open (concat ref "\n"))))

(defun module-ai-command-on-selection (beg end)
  "Escolhe um comando pronto e envia com a seleção atual.
Comandos de leitura exibem a resposta inline no buffer; os de edição vão para o agente."
  (interactive "r")
  (let* ((ref (module-ai--selection-ref beg end))
         (anchor (if (and (> end beg)
                          (save-excursion (goto-char end) (bolp)))
                     (1- end)
                   end)))
    (when (fboundp 'evil-exit-visual-state)
      (evil-exit-visual-state))
    (when-let* ((cmd (completing-read "Comando IA: "
                                      (mapcar #'car module-ai-commands)
                                      nil nil)))
      (unless (string-empty-p (string-trim cmd))
        (let ((kind (cdr (assoc cmd module-ai-commands))))
          (if (eq kind 'inline)
              (module-ai-inline-run (concat ref "\n" cmd) anchor)
            (module-ai-send (concat ref "\n" cmd))))))))

(defun module-ai-inline-ask ()
  "Abre prompt e exibe a resposta da IA inline no buffer (sem alterar o arquivo)."
  (interactive)
  (let* ((buf (current-buffer))
         (has-region (use-region-p))
         (ref (if has-region
                  (module-ai--selection-ref (region-beginning) (region-end))
                (format "%s:%d"
                        (or (module-ai--relative-path) (buffer-name))
                        (line-number-at-pos))))
         (anchor (if has-region
                     (let ((end (region-end)))
                       (if (and (> end (region-beginning))
                                (save-excursion (goto-char end) (bolp)))
                           (1- end)
                         end))
                   (point))))
    (when (and has-region (fboundp 'evil-exit-visual-state))
      (evil-exit-visual-state))
    (module-ai-prompt-open
     (concat ref "\n")
     (lambda (text)
       (when (buffer-live-p buf)
         (with-current-buffer buf
           (module-ai-inline-run text anchor)))))))

(defun module-ai-inline-explain ()
  "Explica o trecho selecionado (ou linha atual) inline no buffer sem precisar digitar."
  (interactive)
  (let* ((has-region (use-region-p))
         (ref (if has-region
                  (module-ai--selection-ref (region-beginning) (region-end))
                (format "%s:%d"
                        (or (module-ai--relative-path) (buffer-name))
                        (line-number-at-pos))))
         (anchor (if has-region
                     (let ((end (region-end)))
                       (if (and (> end (region-beginning))
                                (save-excursion (goto-char end) (bolp)))
                           (1- end)
                         end))
                   (point))))
    (when (and has-region (fboundp 'evil-exit-visual-state))
      (evil-exit-visual-state))
    (module-ai-inline-run
     (concat ref "\nexplique o que este trecho faz, em português, de forma direta")
     anchor)))

(defun module-ai-pseudocode ()
  "Implementa pseudocode dos comentários do arquivo inteiro (ou região selecionada)."
  (interactive)
  (if (use-region-p)
      (let ((ref (module-ai--selection-ref (region-beginning) (region-end))))
        (when (fboundp 'evil-exit-visual-state)
          (evil-exit-visual-state))
        (module-ai--pseudo-send ref "deste trecho"))
    (module-ai--pseudo-send
     (module-ai--relative-path)
     "deste arquivo (veja o git diff pra saber o que mudou; sem diff, o arquivo inteiro é o escopo)")))

(defun module-ai-implement-line ()
  "Implementa/corrige apenas o ponto descrito no comentário sob o cursor."
  (interactive)
  (let ((rel (module-ai--relative-path)))
    (if (null rel)
        (message "[module-ai] Salve o arquivo primeiro — o %s lê do disco"
                 (module-ai-provider-name (module-ai-provider-current)))
      (module-ai--pseudo-send
       (format "%s:%d" rel (line-number-at-pos))
       "do ponto nesta linha — implemente/corrija apenas ele, sem tocar o resto"))))

(defun module-ai-send-diagnostics ()
  "Envia todos os diagnósticos Flymake/Eglot do buffer atual para a IA."
  (interactive)
  (let ((diags (flymake-diagnostics)))
    (if (null diags)
        (message "[module-ai] Sem diagnostics neste buffer")
      (let* ((rel (or (module-ai--relative-path) (buffer-name)))
             (lines
              (cons (format "Diagnostics de %s:" rel)
                    (mapcar
                     (lambda (d)
                       (let* ((beg (flymake-diagnostic-beg d))
                              (lnum (line-number-at-pos beg))
                              (col (save-excursion (goto-char beg) (1+ (current-column))))
                              (sev (pcase (flymake-diagnostic-type d)
                                     (:error "ERROR")
                                     (:warning "WARN")
                                     (_ "INFO")))
                              (msg (replace-regexp-in-string
                                    "[ \t\n\r]+" " "
                                    (or (flymake-diagnostic-text d) ""))))
                         (format "%s %d:%d: %s" sev lnum col msg)))
                     diags))))
        (module-ai-send (string-join lines "\n"))))))

(defun module-ai-switch-provider (&optional name)
  "Troca o provider de IA ativo (ex: `agy' ou `devin') e reseta a TUI."
  (interactive)
  (let* ((current (module-ai-provider-name (module-ai-provider-current)))
         (choice (if (and name (not (string-empty-p name)))
                     name
                   (completing-read
                    (format "AI provider (atual: %s): " current)
                    (module-ai-provider-list)
                    nil t))))
    (when (and choice (not (string= choice current)))
      (when (module-ai-provider-set choice)
        (module-ai-term-reset)
        (message "[module-ai] AI provider: %s"
                 (module-ai-provider-name (module-ai-provider-current)))))))

;;; Atalhos Evil (espelhando 1:1 o init.lua do Neovim) + :AiProvider

(with-eval-after-load 'evil
  (evil-define-key 'normal 'global
    (kbd "<leader>ai") #'module-ai-term-toggle
    (kbd "<leader>ap") #'module-ai-prompt-open
    (kbd "<leader>ae") #'module-ai-inline-ask
    (kbd "<leader>aE") #'module-ai-inline-explain
    (kbd "<leader>ax") #'module-ai-inline-clear
    (kbd "<leader>ay") #'module-ai-inline-copy
    (kbd "<leader>ao") #'module-ai-inline-open-org
    (kbd "<leader>an") #'module-ai-nav-go
    (kbd "<leader>aP") #'module-ai-pseudocode
    (kbd "<leader>af") #'module-ai-implement-line
    (kbd "<leader>ad") #'module-ai-send-diagnostics
    (kbd "<leader>as") #'module-ai-switch-provider
    (kbd "<leader>ar") #'module-ai-term-reset)

  (evil-define-key 'visual 'global
    (kbd "<leader>ap") #'module-ai-prompt-with-selection
    (kbd "<leader>ae") #'module-ai-inline-ask
    (kbd "<leader>aE") #'module-ai-inline-explain
    (kbd "<leader>ac") #'module-ai-command-on-selection
    (kbd "<leader>aP") #'module-ai-pseudocode)

  ;; Permite rodar :AiProvider e :AiClear igual ao Neovim
  (evil-ex-define-cmd "AiProvider" #'module-ai-switch-provider)
  (evil-ex-define-cmd "AiClear" #'module-ai-inline-clear-all))

(with-eval-after-load 'which-key
  (which-key-add-key-based-replacements
    "SPC a" "AI"))

(provide 'module-ai)
;;; module-ai.el ends here
