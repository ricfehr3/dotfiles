# emacs-vanilla: plain-Emacs port of ~/.config/doom

Run:  `emacs --init-directory ~/.config/emacs-vanilla`  (add `-nw` for a terminal)
Alias idea: `alias em='emacs -nw --init-directory ~/.config/emacs-vanilla'`

Doom (~/.config/emacs + ~/.config/doom) is untouched and still runs with `emacs`.

## Files (start with init.el: it's the table of contents)
- early-init.el   font (Source Code Pro 15), no bars, fast startup
- init.el         my-use-evil switch + the list of pieces below, in load order
- lisp/
    my-basics.el    var/ state, backups, editing defaults, plugin installs
    my-ui.el        theme, line numbers, TODO words, popups, tabs, welcome screen
    my-prompts.el   prompt keys (C-j/C-k, C-l/C-h, Esc) + code completion
    my-evil.el      vim keys + C-h/j/k/l across Emacs windows and tmux panes
    my-tree.el      project tree sidebar (browse; d = dired for file operations)
    my-projects.el  SPC p p / SPC p a, dired, magit, terminal
    my-fzf.el       fzf in a tmux popup: files and live grep
    my-code.el      tree-sitter, eglot, flymake, extra languages, build and run
    my-keys.el      every SPC key (SPC p/g/TAB reuse C-x p/v/t)
- var/            history, recent files, projects, backups
- elpa/           plugins: evil, magit, evil-collection, + languages on demand

## Doom module -> what replaces it
| Doom                | here (built-in unless noted)                       |
|---------------------|----------------------------------------------------|
| ivy +fuzzy          | fido-vertical-mode (flex matching)                 |
| company             | completion-preview-mode (ghost text, TAB accepts)  |
| projectile          | project.el (SPC p ...)                             |
| lsp                 | eglot (auto for C/C++/Rust if clangd/rust-analyzer)|
| syntax (flycheck)   | flymake                                            |
| magit               | magit on SPC g g (asks to install on first use, + evil-collection magit keys); SPC g G = built-in vc-dir |
| treemacs            | lisp/my-tree.el (SPC o p toggle, SPC O focus): j/k, l/h expand/collapse, RET/TAB toggle, v/s split, d dired here, . dotfiles, r refresh, q close |
| workspaces          | tab-bar (SPC TAB = C-x t: 2 new, 0 close, o next, RET pick) |
| popup               | display-buffer-alist bottom side window            |
| vterm               | ansi-term with zsh (SPC o t)                       |
| debugger            | gdb UI (SPC c g)                                   |
| fold                | hs-minor-mode (zc/zo/za)                           |
| hl-todo, vi-tilde   | font-lock keyword, indicate-empty-lines            |
| tmux-pane pkg       | my/nav-*: windmove, else `tmux select-pane`        |
| clang-format pkg    | my/clang-format-buffer (SPC c f)                   |
| evil +everywhere    | evil only; dired/vc/term use Emacs keys            |
| doom-dashboard      | your *Welcome* buffer (welcomemessage.txt)         |
| modeline, minimap, snippets, file-templates, vc-gutter, emoji | dropped |

## Your custom bindings (kept)
SPC e / E, SPC O, SPC h j k l / H J K L splits, C-h/j/k/l (tmux-aware),
SPC c c build menu, SPC c f clang-format, SPC c R run-from-build (was unbound).
Doom-ish extras: SPC SPC, SPC ., SPC ,, SPC /, SPC b/f/g/p/w/s/o/t/q.
Help: since SPC h and C-h are taken (like in Doom), use F1.

## Tree-sitter
Grammars present: c, lua, markdown. Add more with
`sudo pacman -S tree-sitter-rust tree-sitter-bash` (no C++ package; C++ uses
c++-mode, or `M-x treesit-install-language-grammar RET cpp`).
Without the rust grammar, .rs files offer to install rust-mode.
