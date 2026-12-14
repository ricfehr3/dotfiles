;;; my-fzf.el --- real fzf in a tmux popup (files + grep) -*- lexical-binding: t; -*-
;;
;; In terminal Emacs inside tmux, these open fzf in a tmux popup; Emacs
;; opens what you pick.  In the GUI they use the built-in prompts instead
;; (fzf inside an Emacs terminal buffer was tried: it can't draw it right).
;;
;;   SPC e / SPC SPC   files (TAB marks several)
;;   SPC /             live grep (rg as you type; RET jumps to line:column)
;;   SPC *             live grep for the word under the cursor
;;   M-, (C-o in vim)  back to where you were before the grep
;;
;; Install `bat' for colored previews.

(require 'ansi-color)
(require 'xref)

(defvar my-fzf-popup-size '("90%" . "85%") "Popup width and height.")

(defun my/fzf--program (name)
  "Full path of NAME (the popup has tmux's PATH, not ours).  Also ~/.NAME/bin/."
  (or (executable-find name)
      (let ((file (expand-file-name (format "~/.%s/bin/%s" name name))))
        (and (file-executable-p file) file))))

(defun my/fzf-available-p ()
  "Non-nil in terminal Emacs inside tmux with fzf installed."
  (and (not (display-graphic-p)) (getenv "TMUX" (selected-frame))
       (not (file-remote-p default-directory))   ; fd/rg would run locally
       (my/fzf--program "fzf") (my/fzf--program "tmux") t))

(defun my/fzf--preview (bat-version plain-version)
  (if-let* ((bat (my/fzf--program "bat"))) (format bat-version bat) plain-version))

(defun my/fzf--run (folder title command)
  "Run shell COMMAND in a tmux popup in FOLDER; return the picked lines."
  (let ((output (make-temp-file "emacs-fzf-"))
        (pane (getenv "TMUX_PANE" (selected-frame))))
    (unwind-protect
        (progn
          ;; Blocks until the popup closes.
          (apply #'call-process (my/fzf--program "tmux") nil nil nil
                 `("display-popup" "-E" ,@(when pane (list "-t" pane))
                   "-w" ,(car my-fzf-popup-size) "-h" ,(cdr my-fzf-popup-size)
                   "-d" ,(directory-file-name (expand-file-name folder))
                   "-T" ,(format " %s " title)
                   ,(format "%s > %s" command (shell-quote-argument output))))
          (redraw-frame)
          (with-temp-buffer
            (insert-file-contents output)
            (split-string (ansi-color-filter-apply (buffer-string)) "\n" t)))
      (delete-file output))))

(defun my/fzf-find-file ()
  "Pick project files with fzf (TAB marks several)."
  (interactive)
  (if (not (my/fzf-available-p))
      (if (project-current) (project-find-file) (call-interactively #'find-file))
    (let ((root (my/project-root-or-here)))
      (dolist (file (my/fzf--run
                     root (abbreviate-file-name root)
                     (format "%s | %s -m --layout=reverse --prompt 'files> ' --preview %s --preview-window right,55%%"
                             (if-let* ((fd (my/fzf--program "fd")))
                                 (format "%s --type f --hidden --exclude .git --strip-cwd-prefix" fd)
                               "find . -type f -not -path '*/.git/*' | sed 's|^\\./||'")
                             (my/fzf--program "fzf")
                             (shell-quote-argument
                              (my/fzf--preview "%s --color=always --style=numbers {}"
                                               "head -n 200 {}")))))
        (find-file (expand-file-name file root))))))

(defun my/fzf-pick-folder (parents)
  "Pick a folder under PARENTS (2 levels deep) with fzf.  Returns it or nil."
  (when-let* ((fd (my/fzf--program "fd"))
              (parents (seq-filter #'file-directory-p (mapcar #'expand-file-name parents))))
    (car (my/fzf--run
          (car parents) "pick a folder"
          (format "%s --type d --max-depth 2 --exclude .git --absolute-path . %s | sort | %s --layout=reverse --prompt 'folder> ' --preview 'ls -p {}'"
                  fd (mapconcat #'shell-quote-argument parents " ")
                  (my/fzf--program "fzf"))))))

(defun my/fzf-grep-symbol ()
  "Live grep starting with the word under the cursor (Doom's SPC *)."
  (interactive)
  (my/fzf-grep (or (thing-at-point 'symbol t) "")))

(defun my/fzf-grep (&optional query)
  "Search the project with rg as you type; jump to the pick.
Starts with QUERY, the selected text, or nothing."
  (interactive)
  (if (not (and (my/fzf-available-p) (my/fzf--program "rg")))
      (call-interactively #'project-find-regexp)
    (let* ((root (my/project-root-or-here))
           (query (or query (and (use-region-p)
                                 (buffer-substring-no-properties (region-beginning) (region-end)))
                      ""))
           ;; fzf re-runs this per keystroke; skip rg while the query is empty.
           (search (format "[ -n {q} ] && %s --column --line-number --no-heading --color=always --smart-case --hidden --glob '!.git' -- {q} || true"
                           (my/fzf--program "rg")))
           (pick (car (my/fzf--run
                       root (format "rg in %s" (abbreviate-file-name root))
                       (mapconcat
                        #'identity
                        (list (my/fzf--program "fzf") "--disabled --ansi --layout=reverse --prompt 'rg> '"
                              "--query" (shell-quote-argument query) "--delimiter :"
                              "--bind" (shell-quote-argument (concat "start:reload:" search))
                              "--bind" (shell-quote-argument (concat "change:reload:sleep 0.1; " search))
                              "--preview" (shell-quote-argument
                                           (my/fzf--preview "%s --color=always --style=numbers --highlight-line {2} {1}"
                                                            "cat -n {1}"))
                              "--preview-window" (shell-quote-argument "up,60%,border-bottom,+{2}+3/3"))
                        " ")))))
      (when pick (my/fzf--jump-to-match pick root)))))

(defun my/fzf--jump-to-match (match root)
  "Open MATCH, an rg \"file:line:column:text\" line, relative to ROOT."
  (when (string-match "\\`\\(.+?\\):\\([0-9]+\\):\\([0-9]+\\):" match)
    (let ((line (string-to-number (match-string 2 match)))
          (column (string-to-number (match-string 3 match))))
      (xref-push-marker-stack)            ; so M-, comes back
      (when (fboundp 'evil-set-jump) (evil-set-jump))  ; and C-o, even in the same file
      (find-file (expand-file-name (match-string 1 match) root))
      (goto-char (point-min))
      (forward-line (1- line))
      (move-to-column (1- column))
      (recenter))))

(provide 'my-fzf)
;;; my-fzf.el ends here
