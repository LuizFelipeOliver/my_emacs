;;; module-ai-provider.el --- Registro e descoberta dinâmica de providers -*- lexical-binding: t; -*-

(require 'cl-lib)

(cl-defstruct module-ai-provider
  "Definição de um provider de IA CLI."
  name
  has-sessions
  tui-cmd
  headless-cmd
  inline-cmd
  nav-cmd
  busy-strings
  lock-pattern)

(defvar module-ai-providers (make-hash-table :test #'equal)
  "Tabela de providers registrados (nome -> `module-ai-provider').")

(defvar module-ai-default-provider "agy"
  "Nome do provider ativo por padrão.")

(defvar module-ai--active-provider nil
  "Instância do `module-ai-provider' ativo atualmente.")

(defvar module-ai--providers-dir
  (expand-file-name "providers"
                    (file-name-directory (or load-file-name buffer-file-name)))
  "Diretório onde os arquivos de providers são descobertos dinamicamente.")

(defun module-ai-register-provider (provider)
  "Registra PROVIDER (struct `module-ai-provider')."
  (puthash (module-ai-provider-name provider) provider module-ai-providers)
  (when (and (null module-ai--active-provider)
             (string= (module-ai-provider-name provider) module-ai-default-provider))
    (setq module-ai--active-provider provider))
  provider)

(defun module-ai-provider-list ()
  "Retorna lista ordenada com os nomes dos providers disponíveis."
  (let (names)
    (when (file-directory-p module-ai--providers-dir)
      (dolist (file (directory-files module-ai--providers-dir nil "\\.el\\'"))
        (push (file-name-sans-extension file) names)))
    (maphash (lambda (k _v) (cl-pushnew k names :test #'equal)) module-ai-providers)
    (sort names #'string<)))

(defun module-ai-provider-load (name)
  "Carrega o arquivo de provider NAME, se existir, e retorna a struct."
  (or (gethash name module-ai-providers)
      (let ((file (expand-file-name (concat name ".el") module-ai--providers-dir)))
        (when (file-exists-p file)
          (load file nil 'nomessage)
          (gethash name module-ai-providers)))))

(defun module-ai-provider-set (name)
  "Define o provider ativo para NAME. Retorna t se bem-sucedido."
  (let ((prov (module-ai-provider-load name)))
    (if prov
        (progn
          (setq module-ai--active-provider prov)
          t)
      (message "[module-ai] Provider inválido: %s" name)
      nil)))

(defun module-ai-provider-current ()
  "Retorna o `module-ai-provider' ativo (carregando o padrão se necessário)."
  (or module-ai--active-provider
      (and (module-ai-provider-set module-ai-default-provider)
           module-ai--active-provider)
      (error "[module-ai] Nenhum provider de IA encontrado")))

(defun module-ai-provider-has-sessions-p (cwd)
  "Verifica se o provider ativo tem sessão salva para CWD."
  (let ((fn (module-ai-provider-has-sessions (module-ai-provider-current))))
    (and fn (funcall fn cwd))))

(provide 'module-ai-provider)
;;; module-ai-provider.el ends here
