;;; init.el --- table of contents for this Emacs config -*- lexical-binding: t; -*-
;;
;; Start it with:   emacs -nw --init-directory ~/.config/emacs-vanilla
;;
;; This file only loads the pieces, in order.  Each piece is a short file
;; in lisp/ that starts with a comment saying what it does and what you can
;; change.  To turn a piece off, comment out its line below.
;;
;; Naming used everywhere:
;;   my/do-something       a command or function you can call / bind
;;   my/module--helper     internal helper ("--"), you rarely need these
;;   my-something          a setting (variable), face or keymap
;;
;; Handy while editing:  C-h f (describe function), C-h v (variable),
;; C-h k (what does this key do?), M-x eval-buffer (reload a file).
;; (In vim normal state C-h is window navigation, so use F1 instead of C-h.)

;;;; Settings you might want to flip -------------------------------------

(defvar my-use-evil t
  "t = vim keys (installs evil, leader on SPC).
nil = plain Emacs keys, zero plugins (leader on M-SPC).")

;;;; Where the pieces live ------------------------------------------------

(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

;; Settings made through M-x customize go to custom.el, not this file.
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror 'nomessage)

;;;; The pieces, in load order (later ones use earlier ones).

(require 'my-basics)    ; var/ state, backups, editing defaults, plugin installs
(require 'my-ui)        ; theme, line numbers, popups, tabs, welcome screen
(require 'my-prompts)   ; minibuffer prompts (C-j/C-k, Esc) + code completion
(require 'my-evil)      ; vim keys + C-h/j/k/l across windows and tmux
(require 'my-tree)      ; project tree sidebar
(require 'my-projects)  ; projects, dired, magit, terminal
(require 'my-fzf)       ; fzf in a tmux popup: files and live grep
(require 'my-code)      ; tree-sitter, LSP, errors, languages, build and run
(require 'my-keys)      ; every SPC key

;;; init.el ends here
