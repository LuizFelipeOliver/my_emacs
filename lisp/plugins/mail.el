;;; mail.el --- Email nativo no Emacs com Gnus + Gmail (IMAP + SMTP) -*- lexical-binding: t; -*-

;; Preencha com o seu nome e endereço do Gmail:
(setq user-full-name "Seu Nome"
      user-mail-address "seu.email@gmail.com")

;; Usa ~/.authinfo.gpg (preferencial, criptografado) ou ~/.authinfo
(setq auth-sources '("~/.authinfo.gpg" "~/.authinfo"))

;; Gnus: guarda arquivos de estado dentro de ~/.config/emacs/gnus/ (sem sujar o ~/)
(let ((gnus-dir (expand-file-name "gnus" user-emacs-directory)))
  (make-directory gnus-dir t)
  (setq gnus-home-directory gnus-dir
        gnus-directory (expand-file-name "News" gnus-dir)
        message-directory (expand-file-name "Mail" gnus-dir)
        gnus-startup-file (expand-file-name "newsrc" gnus-dir)
        gnus-save-newsrc-file nil
        gnus-read-newsrc-file nil))

(use-package gnus
  :ensure nil
  :custom
  ;; Sem servidor NNTP padrão — conecta direto no Gmail via IMAP
  (gnus-select-method '(nnnil ""))
  (gnus-secondary-select-methods
   '((nnimap "gmail"
             (nnimap-address "imap.gmail.com")
             (nnimap-server-port "imaps")
             (nnimap-stream ssl)
             (nnimap-inbox "INBOX")
             (nnir-search-engine imap))))

  ;; Mais recentes primeiro e threads com visual limpo
  (gnus-thread-sort-functions '(gnus-thread-sort-by-most-recent-date))
  (gnus-sum-thread-tree-root "")
  (gnus-sum-thread-tree-false-root "")
  (gnus-sum-thread-tree-indent " ")
  (gnus-sum-thread-tree-vertical "│")
  (gnus-sum-thread-tree-leaf-with-other "├─▶ ")
  (gnus-sum-thread-tree-single-leaf "└─▶ ")
  (gnus-summary-line-format "%U%R%z %(%&user-date;  %-22,22f  %B%s%)\n")
  (gnus-user-date-format-alist '((t . "%d/%m %H:%M")))

  ;; Não mostra grupos vazios por padrão (use L no Gnus para ver todas as pastas)
  (gnus-permanently-visible-groups "INBOX")
  (gnus-use-cache t))

;; Envio de emails via SMTP do Gmail (STARTTLS porta 587)
(use-package smtpmail
  :ensure nil
  :custom
  (send-mail-function #'smtpmail-send-it)
  (message-send-mail-function #'smtpmail-send-it)
  (smtpmail-smtp-server "smtp.gmail.com")
  (smtpmail-smtp-service 587)
  (smtpmail-stream-type 'starttls))

(provide 'plugins/mail)
;;; mail.el ends here
