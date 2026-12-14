# my_emacs

Configuração modular do **GNU Emacs 31+** construída do zero, estruturada de forma parecida com minha config do Neovim (`my_neovim`), usando **Evil Mode**, **Vertico/Consult/Corfu**, **Eglot + Tree-sitter**, **Magit + Forge**, **Org Mode**, **Gnus**, **vterm (Fish)** e um módulo de IA próprio e isolado (`module-ai`).

## Estrutura

```text
~/.config/emacs/
├── init.el                      # Entry point
├── lisp/
│   ├── config/
│   │   ├── packages.el          # MELPA + use-package nativo
│   │   ├── options.el           # Tema Gruvbox, fonte Iosevka, números relativos, opções base
│   │   ├── keymaps.el           # Atalhos SPC (leader), H/L buffers, Alt+hjkl splits, which-key
│   │   └── lsp.el               # Eglot (LSP nativo) + Flymake + atalhos gd/gr/K/SPC c
│   └── plugins/
│       ├── ui.el                # Dashboard (com Agenda), doom-modeline, tab-line, rainbow-delimiters
│       ├── vim.el               # Evil + evil-collection + evil-commentary + evil-surround
│       ├── completion.el        # Vertico + Orderless + Marginalia + Consult + Corfu
│       ├── treesitter.el        # treesit-auto (C, C++, Go, JS/TS, PHP, Lua, JSON, YAML, Bash)
│       ├── comments.el          # hl-todo + consult-todo (TODO/FIXME em comentários)
│       ├── terminal.el          # vterm com Fish (SPC t t / SPC t v)
│       ├── git.el               # Magit + Forge + diff-hl
│       ├── org.el               # Org Mode + Org Agenda + Org Capture + org-modern
│       └── mail.el              # Gnus + Gmail (IMAP/SMTP)
└── modules/
    └── module-ai/               # Módulo de IA isolado e plugável (TUI, headless, inline Org overlays)
        ├── module-ai.el
        ├── module-ai-provider.el
        ├── module-ai-term.el
        ├── module-ai-send.el
        ├── module-ai-prompt.el
        ├── module-ai-nav.el
        ├── module-ai-inline.el
        └── providers/
            ├── agy.el
            └── devin.el
```

## Principais atalhos (`SPC` como leader)

- **Arquivos & Busca:** `SPC f d` (projeto/arquivo), `SPC f f` (find-file), `SPC f r` (recentes), `SPC f g` (ripgrep), `SPC f l` (linha), `SPC f t` (TODOs), `SPC e` / `SPC E` (Dired)
- **Buffers & Splits:** `H` / `L` (anterior/próximo buffer), `SPC b b` / `SPC b c` / `SPC b o`, `Alt + h/j/k/l` (splits)
- **Git:** `SPC g g` (Magit)
- **LSP:** `gd`, `gr`, `gI`, `K`, `[d` / `]d`, `SPC c r` (rename), `SPC c a` (code action), `SPC c f` (format), `SPC c d` (diagnostics)
- **Terminal (`vterm`):** `SPC t t` (toggle embaixo), `SPC t v` (split vertical)
- **Org & Mail:** `SPC o a` (Agenda), `SPC o c` (Capture), `SPC o t` / `SPC o i`, `SPC m m` (Gnus), `SPC m c` (escrever email)
- **IA (`module-ai`):** `SPC a i` (TUI lateral), `SPC a p` (prompt flutuante), `SPC a e` / `SPC a E` (resposta inline em Org overlay), `SPC a o` (abrir resposta em `.org`), `SPC a x` / `:AiClear` (limpar overlays), `SPC a y` (copiar), `SPC a c` (comandos na seleção), `SPC a P` / `SPC a f` (pseudocode → código), `SPC a d` (diagnostics), `SPC a n` (navegação semântica), `SPC a s` / `:AiProvider` (trocar provider)
