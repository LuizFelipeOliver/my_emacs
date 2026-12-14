;;; devin.el --- Provider Devin CLI -*- lexical-binding: t; -*-

(require 'module-ai-provider)

(defun module-ai--devin-has-sessions (_cwd)
  "Retorna non-nil se `devin ls --format json' listar sessões."
  (when (executable-find "devin")
    (ignore-errors
      (with-temp-buffer
        (when (zerop (call-process "devin" nil t nil "ls" "--format" "json"))
          (let ((sessions (json-parse-string (buffer-string) :array-type 'list)))
            (and (listp sessions) (> (length sessions) 0))))))))

(module-ai-register-provider
 (make-module-ai-provider
  :name "devin"
  :has-sessions #'module-ai--devin-has-sessions
  :tui-cmd (lambda (resume)
             (concat (if resume "devin -c" "devin") " --permission-mode dangerous"))
  :headless-cmd (lambda (text resume)
                  (append '("devin")
                          (when resume '("-c"))
                          '("-p" "--permission-mode" "dangerous" "--")
                          (list text)))
  :inline-cmd (lambda (text)
                (list "devin" "-p" "--" text))
  :nav-cmd (lambda (query)
             (list "devin"
                   "-p"
                   "--"
                   (format "qual arquivo do diretório atual melhor corresponde a: %s? responda APENAS com o caminho relativo do arquivo mais provável, sem explicação"
                           query)))
  :busy-strings '("[Tt]hinking"
                  "[Ww]orking"
                  "esc twice"
                  "[Aa]pprove"
                  "[Pp]ermission")
  :lock-pattern "already open in another process"))

(provide 'module-ai-provider-devin)
;;; devin.el ends here
