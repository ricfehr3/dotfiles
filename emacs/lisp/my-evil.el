;;; my-evil.el --- vim keys and tmux-aware window moves -*- lexical-binding: t; -*-
;;
;; Vim keys only when `my-use-evil' (init.el) is t; evil installs itself on
;; first start.  Buffers in `my-evil-emacs-state-modes' start with Emacs
;; keys instead (their own one-letter keys matter more there).  C-z
;; toggles vim/Emacs keys in any buffer.
;;
;; C-h/j/k/l: move to the Emacs window that way, or, if there's none, to
;; the next tmux pane (your tmux.conf passes these keys to Emacs).
;; Without evil: Shift+arrows do the same.  Bound in my-keys.el.

(defvar my-evil-emacs-state-modes
  '(dired-mode vc-dir-mode log-view-mode vc-annotate-mode diff-mode
    term-mode eshell-mode ibuffer-mode xref--xref-buffer-mode
    flymake-diagnostics-buffer-mode my-sidebar-mode)
  "Modes that start with Emacs keys instead of vim keys.")

(when (and my-use-evil (my/install-if-missing 'evil))
  (setq evil-want-keybinding nil          ; needed by evil-collection (magit)
        evil-want-C-u-scroll t
        evil-want-C-i-jump nil            ; keep TAB for indent/complete
        evil-want-Y-yank-to-eol t
        evil-undo-system 'undo-redo
        evil-split-window-below t
        evil-vsplit-window-right t
        evil-search-module 'evil-search
        evil-symbol-word-search t)
  ;; evil 1.15 reads this variable, which Emacs 31 no longer creates.
  ;; Without it every normal-state buffer errors after its first command.
  (defvar evil-mode-buffers nil)
  (require 'evil)
  (evil-mode 1)
  (dolist (mode my-evil-emacs-state-modes)
    (evil-set-initial-state mode 'emacs))
  (evil-set-initial-state 'my-welcome-mode 'motion)
  (evil-define-key 'motion special-mode-map "q" #'quit-window)
  (evil-define-key 'motion help-mode-map "q" #'quit-window)
  ;; :q (and :wq, :x, ZZ) on a workspace's last window closes the workspace.
  (advice-add 'evil-quit :around #'my/quit-closes-workspace-first))

(defun my/quit-closes-workspace-first (evil-quit &rest args)
  "Make :q close the workspace (tab) instead of quitting Emacs.
Applies when the cursor is in the tab's last normal window (the tree and
bottom popups don't count) and other tabs exist.  Otherwise :q behaves as
usual: closes the window, or quits Emacs from the last window of the last tab."
  (if (and (cdr (tab-bar-tabs))
           (not (window-parameter (selected-window) 'window-side))
           (= 1 (seq-count (lambda (window) (not (window-parameter window 'window-side)))
                           (window-list nil 'no-mini))))
      (tab-close)
    (apply evil-quit args)))

;;;; Window / tmux navigation

(defun my/go (direction)
  "Select the Emacs window in DIRECTION, else the tmux pane that way."
  (condition-case nil
      (windmove-do-window-select direction)
    (error (if (getenv "TMUX" (selected-frame))
               (call-process "tmux" nil 0 nil "select-pane"
                             (alist-get direction '((left . "-L") (down . "-D")
                                                    (up . "-U") (right . "-R"))))
             (message "No window %s" direction)))))

(defun my/go-left  () "Window or tmux pane left."  (interactive) (my/go 'left))
(defun my/go-down  () "Window or tmux pane below." (interactive) (my/go 'down))
(defun my/go-up    () "Window or tmux pane above." (interactive) (my/go 'up))
(defun my/go-right () "Window or tmux pane right." (interactive) (my/go 'right))

(defun my/except-in-prompts (command)
  "Bind to COMMAND, but let the key fall through inside prompts.
That keeps C-j / C-k moving through candidate lists."
  `(menu-item "" ,command :filter ,(lambda (cmd) (unless (minibufferp) cmd))))

(provide 'my-evil)
;;; my-evil.el ends here
