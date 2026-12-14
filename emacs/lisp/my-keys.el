;;; my-keys.el --- the leader keys -*- lexical-binding: t; -*-
;;
;; SPC in vim normal/visual state, M-SPC everywhere.  A line reads
;;   "KEY" '("label for which-key" . command)   or just   "KEY" #'command
;; Several groups reuse Emacs's own key maps, so their keys are the same
;; as the Emacs ones:  SPC p = C-x p (projects), SPC g = C-x v (git, plus
;; g magit, G vc-dir, B blame), SPC w = vim's C-w.
;; SPC TAB = Doom's workspace keys (TAB/. switch, n new, d delete, 1-9, [ ]).

;; These live in packages that load later; this lets the keys work before.
(dolist (command '(eglot-rename eglot-code-actions eglot-format-buffer))
  (autoload command "eglot" nil t))
(autoload 'flymake-show-project-diagnostics "flymake" nil t)

(defvar-keymap my-project-keys :parent project-prefix-map
  "a" '("add project" . my/add-project))

(defvar-keymap my-git-keys :parent vc-prefix-map
  "g" '("magit" . my/git-status)
  "G" '("vc-dir (built-in)" . project-vc-dir)
  "B" '("blame" . vc-annotate))

;; Workspaces, Doom-style (they're tabs; see my-ui.el).
(defvar-keymap my-workspace-keys
  "TAB" '("switch workspace"   . tab-switch)
  "."   '("switch workspace"   . tab-switch)
  "`"   '("last used"          . tab-recent)
  "n"   '("new workspace"      . tab-new)
  "N"   '("new named"          . my/workspace-new-named)
  "d"   '("delete workspace"   . tab-close)
  "r"   '("rename workspace"   . tab-rename)
  "]"   '("next"               . tab-next)
  "["   '("previous"           . tab-previous)
  "0"   '("last in list"       . my/workspace-last-in-list))
(dotimes (i 9)
  (keymap-set my-workspace-keys (number-to-string (1+ i))
              (cons (format "workspace %d" (1+ i))
                    (lambda () (interactive) (tab-bar-select-tab (1+ i))))))

(defun my/open-init-file () "Open init.el." (interactive) (find-file user-init-file))

(defvar-keymap my-leader-keys
  ;; Your Doom bindings
  "e"   '("find file (fzf)"     . my/fzf-find-file)
  "E"   '("find file (browse)"  . find-file)
  "O"   '("focus project tree"  . my/sidebar-select)
  ;; Doom habits
  "SPC" '("find file (fzf)"     . my/fzf-find-file)
  "."   #'find-file
  ","   '("project buffers"     . project-switch-to-buffer)
  "<"   '("all buffers"         . switch-to-buffer)
  "`"   '("last buffer"         . mode-line-other-buffer)
  "/"   '("grep project (fzf)"  . my/fzf-grep)
  "*"   '("grep word at cursor" . my/fzf-grep-symbol)
  ":"   #'execute-extended-command

  "b" (cons "buffers" (define-keymap
        "b" #'switch-to-buffer  "k" #'kill-current-buffer  "i" #'ibuffer))
  "f" (cons "files" (define-keymap
        "f" #'find-file  "r" #'recentf-open  "R" #'rename-visited-file
        "p" #'my/open-init-file))
  "c" (cons "code" (define-keymap
        "c" '("build menu"        . my/build-project)
        "C" '("rebuild"           . recompile)
        "R" '("run from build/"   . my/run-from-build-folder)
        "f" '("clang-format"      . my/clang-format-buffer)
        "F" '("format via LSP"    . eglot-format-buffer)
        "r" '("rename symbol"     . eglot-rename)
        "a" '("code actions"      . eglot-code-actions)
        "x" '("errors in file"    . my/show-file-errors)
        "X" '("errors in project" . flymake-show-project-diagnostics)
        "g" '("debugger (gdb)"    . gdb)))
  "o" (cons "open" (define-keymap
        "p" '("project tree" . my/sidebar-toggle)
        "t" '("terminal"     . my/open-terminal)
        "-" '("dired here"   . dired-jump)))
  "s" (cons "search" (define-keymap
        "p" '("grep project"       . my/fzf-grep)
        "r" '("replace in project" . project-query-replace-regexp)
        "i" '("jump in file"       . imenu)))
  "q" (cons "quit" (define-keymap
        "q" #'save-buffers-kill-terminal  "r" #'restart-emacs))
  "p"   (cons "project" my-project-keys)
  "g"   (cons "git"     my-git-keys)
  "TAB" (cons "workspaces" my-workspace-keys)
  "w"   (cons "windows" window-prefix-map))   ; vim's C-w map when evil is on

;; SPC h/j/k/l: split that way, then fzf for a file.
;; SPC H/J/K/L: split that way, then browse for a file.  (Your Doom keys.)
(pcase-dolist (`(,key . ,side) '(("h" . left) ("j" . below) ("k" . above) ("l" . right)))
  (keymap-set my-leader-keys key
              (cons (format "split %s + fzf" side)
                    (lambda () (interactive) (my/split-and-go side) (my/fzf-find-file))))
  (keymap-set my-leader-keys (upcase key)
              (cons (format "split %s + browse" side)
                    (lambda () (interactive) (my/split-and-go side)
                      (call-interactively #'find-file)))))

;;;; Hook it up

(keymap-global-set "M-SPC" my-leader-keys)

(if (featurep 'evil)
    (progn
      (evil-define-key '(normal visual motion) 'global (kbd "SPC") my-leader-keys)
      (keymap-set my-leader-keys "w" (cons "windows" evil-window-map))
      (keymap-set my-sidebar-mode-map "SPC" my-leader-keys)  ; tree uses Emacs keys
      ;; C-h/j/k/l: windows, then tmux panes (my-evil.el).  Not in prompts.
      (evil-define-key '(normal motion emacs) 'global
        (kbd "C-h") (my/except-in-prompts #'my/go-left)
        (kbd "C-j") (my/except-in-prompts #'my/go-down)
        (kbd "C-k") (my/except-in-prompts #'my/go-up)
        (kbd "C-l") (my/except-in-prompts #'my/go-right)))
  (keymap-global-set "S-<left>"  #'my/go-left)
  (keymap-global-set "S-<down>"  #'my/go-down)
  (keymap-global-set "S-<up>"    #'my/go-up)
  (keymap-global-set "S-<right>" #'my/go-right))

(provide 'my-keys)
;;; my-keys.el ends here
