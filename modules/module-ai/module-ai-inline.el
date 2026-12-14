;;; module-ai-inline.el --- Respostas da IA inline em Org Mode com syntax highlight real -*- lexical-binding: t; -*-

(require 'ansi-color)
(require 'cl-lib)
(require 'org)
(require 'module-ai-provider)
(require 'module-ai-term)
(require 'module-ai-send)

;;; Faces do card inline (paleta Synthwave / doom-outrun-electric)

(defface module-ai-inline-accent-face
  '((t :foreground "#ff2afc" :background "#131033" :weight bold))
  "Barra vertical de destaque na esquerda do card."
  :group 'module-ai)

(defface module-ai-inline-header-title-face
  '((t :foreground "#42c6ff" :background "#1f1147" :weight bold))
  "Título (provider) no cabeçalho do card."
  :group 'module-ai)

(defface module-ai-inline-header-hint-face
  '((t :foreground "#7984D1" :background "#1f1147" :slant italic :extend t))
  "Dicas de atalho no cabeçalho do card."
  :group 'module-ai)

(defface module-ai-inline-body-face
  '((t :foreground "#f2f3f7" :background "#131033" :extend t))
  "Corpo de texto do card inline."
  :group 'module-ai)

(defface module-ai-inline-body-bg-face
  '((t :background "#131033" :extend t))
  "Fundo do corpo preservando as cores do Org Mode."
  :group 'module-ai)

(defface module-ai-inline-codeblock-face
  '((t :foreground "#f2f3f7" :background "#090819" :extend t))
  "Fundo dos blocos de código (#+begin_src) no card."
  :group 'module-ai)

(defface module-ai-inline-codeblock-bg-face
  '((t :background "#090819" :extend t))
  "Fundo do bloco de código preservando o syntax highlight do Tree-sitter/font-lock."
  :group 'module-ai)

(defface module-ai-inline-codeblock-accent-face
  '((t :foreground "#42c6ff" :background "#090819"))
  "Barra esquerda dos blocos de código dentro do card."
  :group 'module-ai)

(defface module-ai-inline-codeblock-lang-face
  '((t :foreground "#df85ff" :background "#090819" :slant italic :extend t))
  "Rótulo da linguagem no topo do bloco de código."
  :group 'module-ai)

(defface module-ai-inline-bullet-face
  '((t :foreground "#ffd400" :background "#131033" :weight bold))
  "Marcador de lista (•) no card."
  :group 'module-ai)

(defface module-ai-inline-loading-face
  '((t :foreground "#919ad9" :background "#131033" :slant italic :extend t))
  "Texto de carregamento do card inline."
  :group 'module-ai)

;;; Normalização (aceita Org nativo e converte eventual Markdown para Org)

(defun module-ai-inline--normalize-to-org (text)
  "Normaliza TEXT para sintaxe Org Mode limpa (converte Markdown se vier misturado)."
  (with-temp-buffer
    (insert (string-trim text))

    ;; 1. Blocos cercados ```lang ... ``` -> #+begin_src lang ... #+end_src
    (goto-char (point-min))
    (let ((in-fence nil))
      (while (not (eobp))
        (let ((line (buffer-substring-no-properties (line-beginning-position) (line-end-position))))
          (cond
           ((and (not in-fence) (string-match "^```\\([A-Za-z0-9_+-]*\\)[ \t]*$" line))
            (let ((lang (match-string 1 line)))
              (delete-region (line-beginning-position) (line-end-position))
              (insert (if (string-empty-p lang) "#+begin_src text" (concat "#+begin_src " lang)))
              (setq in-fence t)))
           ((and in-fence (string-match-p "^```[ \t]*$" line))
            (delete-region (line-beginning-position) (line-end-position))
            (insert "#+end_src")
            (setq in-fence nil))))
        (forward-line 1)))

    ;; Aplica conversões de Markdown apenas fora de blocos #+begin_src ... #+end_src
    (let ((in-src nil))
      (goto-char (point-min))
      (while (not (eobp))
        (let* ((bol (line-beginning-position))
               (eol (line-end-position))
               (line (buffer-substring-no-properties bol eol)))
          (cond
           ((string-match-p "^[ \t]*#\\+begin_src\\b" (downcase line))
            (setq in-src t))
           ((string-match-p "^[ \t]*#\\+end_src\\b" (downcase line))
            (setq in-src nil))
           ((not in-src)
            ;; Títulos Markdown (### Título -> *** Título)
            (when (string-match "^\\(#+\\)[ \t]+\\(.+\\)$" line)
              (setq line (concat (make-string (length (match-string 1 line)) ?*)
                                 " " (match-string 2 line))))
            ;; Links Markdown [label](url) -> [[url][label]]
            (setq line (replace-regexp-in-string
                        "\\[\\([^]\n]+\\)\\](\\([^)\n]+\\))" "[[\\2][\\1]]" line))
            ;; **`code`** -> *~code~*
            (setq line (replace-regexp-in-string "\\*\\*`\\([^`\n]+\\)`\\*\\*" "*~\\1~*" line))
            ;; `code` -> ~code~
            (setq line (replace-regexp-in-string "`\\([^`\n]+\\)`" "~\\1~" line))
            ;; **bold** -> *bold*
            (setq line (replace-regexp-in-string "\\*\\*\\([^*\n]+\\)\\*\\*" "*\\1*" line))
            (delete-region bol eol)
            (insert line))))
        (forward-line 1)))
    (buffer-string)))

;;; Renderização real em Org Mode + Tree-sitter syntax highlight

(defun module-ai-inline--strip-invisible (str)
  "Remove trechos marcados com `invisible' de STR (pois overlays em outros modos não ocultam Org)."
  (let ((len (length str))
        (pos 0)
        (parts nil))
    (while (< pos len)
      (let* ((next (or (next-single-property-change pos 'invisible str) len))
             (inv (get-text-property pos 'invisible str)))
        (unless inv
          (push (substring str pos next) parts))
        (setq pos next)))
    (apply #'concat (nreverse parts))))

(defun module-ai-inline--merge-bg (str bg-only-face default-face)
  "Aplica BG-ONLY-FACE nos trechos já coloridos e DEFAULT-FACE nos trechos sem face."
  (let ((len (length str))
        (pos 0)
        (out (copy-sequence str)))
    (while (< pos len)
      (let* ((next (or (next-single-property-change pos 'face out) len))
             (cur (get-text-property pos 'face out)))
        (cond
         ((null cur)
          (put-text-property pos next 'face default-face out))
         ((listp cur)
          ;; Remove `org-block' se vier na lista para o fundo do nosso card prevalecer
          (let ((clean (remq 'org-block cur)))
            (put-text-property pos next 'face (append clean (list bg-only-face)) out)))
         ((eq cur 'org-block)
          (put-text-property pos next 'face default-face out))
         (t
          (put-text-property pos next 'face (list cur bg-only-face) out)))
        (setq pos next)))
    out))

(defun module-ai-inline--wrap-propertized-line (line max-width)
  "Quebra LINE (preservando faces do Org Mode) em linhas de até MAX-WIDTH colunas."
  (if (<= (length line) max-width)
      (list line)
    (let ((is-bullet (string-match-p "^[ \t]*• " line))
          (lead (if (string-match "^\\([ \t]*\\)" line) (match-string 1 line) "")))
      (with-temp-buffer
        (insert line)
        (let ((fill-column max-width)
              (fill-prefix (if is-bullet (concat lead "  ") lead)))
          (fill-region (point-min) (point-max)))
        (split-string (buffer-string) "\n")))))

(defun module-ai-inline--render-org-lines (org-text max-width)
  "Fontifica ORG-TEXT usando `org-mode' real (com syntax highlight nativo em blocos) e formata."
  (let ((org-src-fontify-natively t)
        (org-hide-emphasis-markers t)
        (org-fontify-whole-heading-line t)
        (org-startup-folded nil)
        (fontified-lines nil))
    (with-temp-buffer
      (insert org-text)
      (let ((inhibit-message t))
        (org-mode)
        (font-lock-mode 1)
        (font-lock-ensure))
      (goto-char (point-min))
      (while (not (eobp))
        (let* ((bol (line-beginning-position))
               (eol (line-end-position))
               (raw-plain (buffer-substring-no-properties bol eol))
               (rich (module-ai-inline--strip-invisible (buffer-substring bol eol))))
          (push (cons raw-plain rich) fontified-lines))
        (forward-line 1)))

    (let ((out nil)
          (in-src nil))
      (dolist (pair (nreverse fontified-lines))
        (let ((plain (car pair))
              (rich (cdr pair)))
          (cond
           ;; Início de bloco #+begin_src lang -> rótulo discreto da linguagem
           ((string-match "^[ \t]*#\\+begin_src\\(?:[ \t]+\\([^ \t]+\\)\\)?" (downcase plain))
            (setq in-src t)
            (let ((lang (or (match-string 1 plain) "")))
              (unless (string-empty-p lang)
                (push (concat
                       (propertize "▎ " 'face 'module-ai-inline-codeblock-accent-face)
                       (propertize (concat "  " lang "\n") 'face 'module-ai-inline-codeblock-lang-face))
                      out))))
           ;; Fim de bloco #+end_src
           ((string-match-p "^[ \t]*#\\+end_src\\b" (downcase plain))
            (setq in-src nil))
           ;; Código dentro de #+begin_src: mantém 100% do syntax highlight!
           (in-src
            (push (concat
                   (propertize "▎   " 'face 'module-ai-inline-codeblock-accent-face)
                   (module-ai-inline--merge-bg rich
                                               'module-ai-inline-codeblock-bg-face
                                               'module-ai-inline-codeblock-face)
                   (propertize "\n" 'face 'module-ai-inline-codeblock-face))
                  out))
           ;; Texto Org normal (títulos, negrito, itálico, ~código~, links, listas)
           (t
            ;; Troca estrelas de título Org (* / ** / ***) por marcadores modernos
            (when (string-match "^\\(\\*+\\)[ \t]+" rich)
              (let* ((lvl (length (match-string 1 rich)))
                     (sym (nth (mod (1- lvl) 4) '("◉" "○" "✸" "✿")))
                     (hface (intern (format "org-level-%d" (min lvl 8)))))
                (setq rich (concat (propertize (concat sym " ") 'face hface)
                                   (substring rich (match-end 0))))))
            ;; Troca bullet "- " por "• " laranja Gruvbox
            (when (string-match "^\\([ \t]*\\)-[ \t]+" rich)
              (setq rich (concat (match-string 1 rich)
                                 (propertize "•" 'face 'module-ai-inline-bullet-face)
                                 " "
                                 (substring rich (match-end 0)))))
            (dolist (wline (module-ai-inline--wrap-propertized-line rich max-width))
              (push (concat
                     (propertize "▎ " 'face 'module-ai-inline-accent-face)
                     (module-ai-inline--merge-bg wline
                                                 'module-ai-inline-body-bg-face
                                                 'module-ai-inline-body-face)
                     (propertize "\n" 'face 'module-ai-inline-body-face))
                    out))))))
      (nreverse out))))

(defun module-ai-inline--render-card (title text &optional loading)
  "Constrói a string propertizada do callout Org para TITLE e TEXT."
  (let* ((max-width (min 90 (max 50 (- (window-body-width) 8))))
         (icon (if (fboundp 'nerd-icons-mdicon)
                   (or (ignore-errors (nerd-icons-mdicon "nf-md-robot_outline")) "◆")
                 "◆"))
         (header (concat
                  (propertize "▎ " 'face '(:foreground "#ff2afc" :background "#1f1147" :weight bold))
                  (propertize (format "%s %s" icon title) 'face 'module-ai-inline-header-title-face)
                  (propertize "   SPC a x fecha · SPC a y copia · SPC a o abrir .org\n"
                              'face 'module-ai-inline-header-hint-face)))
         (spacer (concat (propertize "▎" 'face 'module-ai-inline-accent-face)
                         (propertize "\n" 'face 'module-ai-inline-body-face)))
         (body (if loading
                   (concat (propertize "▎ " 'face 'module-ai-inline-accent-face)
                           (propertize text 'face 'module-ai-inline-loading-face)
                           (propertize "\n" 'face 'module-ai-inline-body-face))
                 (apply #'concat
                        (module-ai-inline--render-org-lines
                         (module-ai-inline--normalize-to-org text)
                         max-width)))))
    (concat "\n" header spacer body spacer)))

;;; Gerenciamento de overlays no buffer

(defun module-ai-inline--overlays-in-buffer (&optional buf)
  "Retorna todos os overlays inline do `module-ai' em BUF (ou buffer atual)."
  (with-current-buffer (or buf (current-buffer))
    (seq-filter (lambda (ov) (overlay-get ov 'module-ai-inline))
                (overlays-in (point-min) (point-max)))))

(defun module-ai-inline--overlay-at-line ()
  "Retorna o overlay inline ancorado na linha atual, se existir."
  (let ((bol (line-beginning-position))
        (eol (line-end-position)))
    (cl-find-if (lambda (ov) (overlay-get ov 'module-ai-inline))
                (overlays-in bol (min (point-max) (1+ eol))))))

(defun module-ai-inline--create-overlay (buf pos title text &optional loading)
  "Cria um overlay inline em BUF no fim da linha de POS."
  (with-current-buffer buf
    (save-excursion
      (goto-char pos)
      (let* ((eol (line-end-position))
             (ov (make-overlay eol eol buf t nil)))
        (overlay-put ov 'module-ai-inline t)
        (overlay-put ov 'module-ai-inline-text text)
        (overlay-put ov 'after-string (module-ai-inline--render-card title text loading))
        ov))))

(defun module-ai-inline--update-overlay (ov title text)
  "Atualiza o overlay OV com a resposta final TEXT (normalizada para Org)."
  (when (overlay-buffer ov)
    (let ((org-text (module-ai-inline--normalize-to-org text)))
      (overlay-put ov 'module-ai-inline-text org-text)
      (overlay-put ov 'after-string (module-ai-inline--render-card title org-text nil)))))

;;; Comandos interativos

(defun module-ai-inline-clear ()
  "Fecha o card inline na linha atual, ou limpa todos os cards do buffer."
  (interactive)
  (if-let* ((ov (module-ai-inline--overlay-at-line)))
      (progn
        (delete-overlay ov)
        (message "[module-ai] Card inline removido"))
    (let ((ovs (module-ai-inline--overlays-in-buffer)))
      (if (null ovs)
          (message "[module-ai] Nenhum card inline neste buffer")
        (mapc #'delete-overlay ovs)
        (message "[module-ai] %d card(s) inline removido(s)" (length ovs))))))

(defun module-ai-inline-clear-all ()
  "Limpa todos os cards inline em todos os buffers abertos (igual ao :AiClear)."
  (interactive)
  (let ((count 0))
    (dolist (buf (buffer-list))
      (when (buffer-live-p buf)
        (dolist (ov (module-ai-inline--overlays-in-buffer buf))
          (delete-overlay ov)
          (setq count (1+ count)))))
    (message "[module-ai] %d card(s) inline limpo(s)" count)))

(defun module-ai-inline-copy ()
  "Copia o texto (Org) do card inline na linha atual para o clipboard."
  (interactive)
  (let ((ov (or (module-ai-inline--overlay-at-line)
                (car (module-ai-inline--overlays-in-buffer)))))
    (if (and ov (overlay-get ov 'module-ai-inline-text))
        (progn
          (kill-new (overlay-get ov 'module-ai-inline-text))
          (message "[module-ai] Resposta inline copiada para o clipboard"))
      (message "[module-ai] Nenhum card inline para copiar"))))

(defun module-ai-inline-open-org ()
  "Abre a resposta inline sob o cursor em um buffer `org-mode' completo."
  (interactive)
  (let ((ov (or (module-ai-inline--overlay-at-line)
                (car (module-ai-inline--overlays-in-buffer)))))
    (if (and ov (overlay-get ov 'module-ai-inline-text))
        (let ((text (overlay-get ov 'module-ai-inline-text))
              (buf (get-buffer-create "*module-ai-org*")))
          (with-current-buffer buf
            (erase-buffer)
            (insert text "\n")
            (org-mode)
            (goto-char (point-min)))
          (pop-to-buffer buf))
      (message "[module-ai] Nenhum card inline para abrir em Org"))))

(defun module-ai-inline-run (prompt-text anchor-pos)
  "Envia PROMPT-TEXT pedindo resposta em Org Mode e exibe inline em ANCHOR-POS."
  (let* ((buf (current-buffer))
         (root (module-ai-project-root))
         (prov (module-ai-provider-current))
         (prov-name (module-ai-provider-name prov))
         (cmd-fn (or (module-ai-provider-inline-cmd prov)
                     (module-ai-provider-nav-cmd prov)))
         (full-prompt
          (concat prompt-text
                  "\n\nInstruções de formato: responda em português de forma concisa usando sintaxe Emacs Org Mode (* títulos, *negrito*, /itálico/, ~código~, - listas e blocos #+begin_src <linguagem> ... #+end_src). NÃO edite nenhum arquivo no disco e NÃO rode comandos destrutivos."))
         (cmd (funcall cmd-fn full-prompt))
         (ov (module-ai-inline--create-overlay
              buf anchor-pos prov-name "Pensando..." t))
         (out-buf (generate-new-buffer " *module-ai-inline-out*"))
         (err-buf (generate-new-buffer " *module-ai-inline-err*"))
         (default-directory root))
    (module-ai-spin-start)
    (make-process
     :name (format "module-ai-inline-%s" prov-name)
     :buffer out-buf
     :stderr err-buf
     :command cmd
     :noquery t
     :sentinel
     (lambda (proc _event)
       (when (memq (process-status proc) '(exit signal))
         (let* ((code (process-exit-status proc))
                (raw-out (if (buffer-live-p out-buf)
                             (with-current-buffer out-buf (buffer-string))
                           ""))
                (raw-err (if (buffer-live-p err-buf)
                             (with-current-buffer err-buf (buffer-string))
                           ""))
                (clean-out (string-trim (ansi-color-filter-apply raw-out)))
                (clean-err (string-trim (ansi-color-filter-apply raw-err))))
           (when (buffer-live-p out-buf) (kill-buffer out-buf))
           (when (buffer-live-p err-buf) (kill-buffer err-buf))
           (module-ai-spin-stop)
           (if (and (zerop code) (not (string-empty-p clean-out)))
               (progn
                 (module-ai-inline--update-overlay ov prov-name clean-out)
                 (message "[module-ai] Resposta inline pronta (SPC a x fecha · SPC a o abre .org)"))
             (module-ai-inline--update-overlay
              ov prov-name
              (format "Erro (%d): %s"
                      code
                      (if (string-empty-p clean-err) "sem resposta" clean-err))))))))))

(provide 'module-ai-inline)
;;; module-ai-inline.el ends here
