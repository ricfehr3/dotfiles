;;; my-ui.el --- theme, popups, tabs, welcome screen -*- lexical-binding: t; -*-
;;
;; - modus-vivendi with your terminal's background (transparency works).
;; - Relative line numbers; TODO/FIXME/... highlighted in code.
;; - which-key: pause after SPC to see what comes next.
;; - Help, compile output, errors, terminals open in a strip at the bottom
;;   (q closes one, C-x w s hides/shows the strip).
;; - Workspaces are tabs (SPC TAB n = new); the bar shows with 2+.
;; - *Welcome* screen from welcomemessage.txt; lines are cut, not wrapped.
;; The font is set in early-init.el.

;;;; Theme

(load-theme 'modus-vivendi t)

(defun my/use-terminal-background (&rest _)
  "Use the terminal's own background in terminal frames."
  (dolist (frame (frame-list))
    (unless (display-graphic-p frame)
      (set-face-background 'default "unspecified-bg" frame))))
(add-hook 'enable-theme-functions #'my/use-terminal-background)
(add-hook 'window-setup-hook #'my/use-terminal-background)
(add-hook 'server-after-make-frame-hook #'my/use-terminal-background)

;;;; Text area

(setq display-line-numbers-type 'relative
      scroll-margin 3
      scroll-conservatively 101)          ; scroll line by line
(setq-default indicate-empty-lines t)     ; like vim's ~ past the end
(dolist (hook '(prog-mode-hook text-mode-hook conf-mode-hook))
  (add-hook hook #'display-line-numbers-mode))
(column-number-mode 1)

(defun my/highlight-todo-words ()
  "Highlight TODO-style words in this buffer."
  (font-lock-add-keywords
   nil `((,(regexp-opt '("TODO" "FIXME" "HACK" "NOTE" "REVIEW" "BUG" "XXX") 'words)
          0 'font-lock-warning-face prepend))))
(add-hook 'prog-mode-hook #'my/highlight-todo-words)

(which-key-mode 1)
(setq which-key-idle-delay 0.4)

;;;; Popups at the bottom, tabs

(setq display-buffer-alist
      `((,(rx bos "*" (or "compilation" "Help" "eldoc" "Flymake" "xref"
                          "Warnings" "Backtrace" "grep" "Occur" "vc-diff"
                          "Messages" "terminal" "eshell"))
         (display-buffer-reuse-window display-buffer-in-side-window)
         (side . bottom) (window-height . 0.3)))
      help-window-select t
      compilation-scroll-output 'first-error
      switch-to-buffer-obey-display-actions t)

;;;; Workspaces (Doom's SPC TAB) are tabs: one per project, each with its
;;;; own windows.  Keys in my-keys.el; SPC p p makes them (my-projects.el).

(setopt tab-bar-show 1                    ; tab bar appears with 2+ workspaces
        tab-bar-tab-hints t               ; numbered, for SPC TAB 1..9
        tab-bar-new-tab-to 'rightmost     ; new ones go last, numbers don't shift
        tab-bar-close-button-show nil
        tab-bar-new-button-show nil)
(setq tab-bar-new-tab-choice #'my/show-welcome-screen)  ; new ones show *Welcome*

(defun my/workspace-open (name)
  "Switch to workspace NAME, creating it if needed.  Non-nil if it's new."
  (if (seq-find (lambda (tab) (equal (alist-get 'name tab) name)) (tab-bar-tabs))
      (progn (tab-bar-switch-to-tab name) nil)
    (tab-bar-new-tab)
    (tab-bar-rename-tab name)
    t))

(defun my/workspace-new-named (name)
  "Create a workspace called NAME."
  (interactive "sWorkspace name: ")
  (my/workspace-open name))

(defun my/workspace-last-in-list ()
  "Go to the last workspace in the list (Doom's SPC TAB 0)."
  (interactive)
  (tab-bar-select-tab (length (tab-bar-tabs))))

(defun my/split-and-go (side)
  "Split the window toward SIDE (left, right, above, below) and move there."
  (select-window (split-window nil nil side)))

;;;; Welcome screen

(define-derived-mode my-welcome-mode special-mode "Welcome"
  "Read-only welcome screen.  q closes it."
  (setq-local truncate-lines t))
(keymap-set my-welcome-mode-map "q" #'kill-current-buffer)

(defun my/show-welcome-screen (&optional project-root)
  "Show welcomemessage.txt in a *Welcome* buffer.  Returns the buffer.
With PROJECT-ROOT, use that project's own welcome buffer, so SPC SPC
from it searches that project."
  (interactive)
  (let ((buffer (get-buffer-create
                 (if project-root
                     (format "*Welcome: %s*" (my/project-name project-root))
                   "*Welcome*")))
        (file (expand-file-name "welcomemessage.txt" user-emacs-directory)))
    (unless (get-buffer-window buffer 'visible)
      (with-current-buffer buffer
        (let ((inhibit-read-only t))
          (erase-buffer)
          (when (file-exists-p file) (insert-file-contents file))
          (goto-char (point-max))
          (insert "\nPress `q` to close this message.\n")
          (goto-char (point-min)))
        (my-welcome-mode)
        (when project-root (setq default-directory project-root))))
    (switch-to-buffer buffer)
    buffer))

;; At startup, unless files were opened.
(add-hook 'emacs-startup-hook
          (lambda () (when (equal (buffer-name) "*scratch*")
                       (my/show-welcome-screen))))

(provide 'my-ui)
;;; my-ui.el ends here
