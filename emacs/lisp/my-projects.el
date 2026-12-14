;;; my-projects.el --- projects, dired, magit, terminal -*- lexical-binding: t; -*-
;;
;; A project is any folder with .git, .project or compile_commands.json.
;;   SPC p p   switch project: tree + welcome screen (SPC SPC for files)
;;   SPC p a   add a project folder
;;   SPC p ... the rest of Emacs's project commands (same as C-x p)
;;   SPC g g   magit (asks to install it the first time; no = built-in vc-dir)
;;   SPC o t   zsh terminal for this project, in the bottom strip
;;   SPC o -   dired here (the file manager)

(setq project-vc-extra-root-markers '(".project" "compile_commands.json")
      xref-search-program (if (executable-find "rg") 'ripgrep 'grep))

(defun my/project-root-or-here ()
  "Root of the current project, or the current folder."
  (if-let* ((project (project-current))) (project-root project) default-directory))

(defun my/project-root-or-error ()
  "Root of the current project; error if not in one."
  (if-let* ((project (project-current))) (project-root project)
    (user-error "Not in a project")))

(defun my/after-switching-project ()
  "After SPC p p: go to the project's workspace (a tab named after it).
A new workspace gets the tree + welcome screen (what your old Doom
`my/projectile-switch-project-manually' did); an existing one is left as
you had it.  On a fresh start the first project reuses the startup tab."
  (interactive)
  ;; project.el passes the choice via `project-current', not default-directory.
  (let* ((root (project-root (project-current t)))
         (name (my/project-name root)))
    (when (if (and (= (length (tab-bar-tabs)) 1)
                   (not (alist-get 'explicit-name (tab-bar--current-tab))))
              (progn (tab-bar-rename-tab name) t)       ; reuse startup tab
            (my/workspace-open name))
      (delete-other-windows)
      (my/sidebar-show-folder root)
      (my/show-welcome-screen root))      ; its own *Welcome*, so SPC SPC searches here
    (message "Workspace: %s" name)))
(setq project-switch-commands #'my/after-switching-project)

;;;; Picking a project or a folder (SPC p p, SPC p a)

(defvar my-project-parent-folders '("/build/projects/" "~/")
  "Where SPC p a (and \"another folder\" in SPC p p) look for folders, 2 deep.")

(defun my/project-name (root)
  "Short name for ROOT: its folder name, plus the parent if another known
project has the same folder name (two \"linux\" checkouts stay apart)."
  (let* ((name (lambda (dir) (file-name-nondirectory (directory-file-name dir))))
         (short (funcall name root)))
    (if (seq-some (lambda (other) (and (not (equal (expand-file-name other) (expand-file-name root)))
                                       (equal (funcall name other) short)))
                  (project-known-project-roots))
        (format "%s/%s" (funcall name (file-name-directory (directory-file-name root))) short)
      short)))

(defun my/pick-folder (prompt)
  "Pick a folder with fzf (in tmux), else with the normal folder prompt."
  (if (and (my/fzf-available-p) (my/fzf--program "fd"))
      (or (my/fzf-pick-folder my-project-parent-folders)
          (keyboard-quit))                ; Esc in fzf cancels, no second prompt
    (read-directory-name prompt nil nil t)))

(defun my/pick-project (&optional prompt _predicate _require-known)
  "Known projects A-Z, plus \"another folder\".  Used by SPC p p."
  (let* ((other "... (another folder)")
         (roots (sort (copy-sequence (project-known-project-roots)) #'string-version-lessp))
         (choice (completing-read (or prompt "Select project: ")
                                  (my/keep-order-table (append roots (list other)))
                                  nil t)))
    (if (equal choice other) (my/pick-folder "Project folder: ") choice)))
(setq project-prompter #'my/pick-project)

(defun my/keep-order-table (candidates)
  "Completion table that shows CANDIDATES in the given order."
  (lambda (input predicate action)
    (if (eq action 'metadata)
        '(metadata (cycle-sort-function . identity) (display-sort-function . identity))
      (complete-with-action action candidates input predicate))))

(defun my/add-project (folder)
  "Remember FOLDER as a project and switch to it."
  (interactive (list (my/pick-folder "Add project: ")))
  (let ((project (or (project-current nil folder)
                     (user-error "%s is not a project (no .git, .project or compile_commands.json)" folder))))
    (project-remember-project project)
    (project-switch-project (project-root project))))

;;;; dired

(setq dired-listing-switches "-alhv --group-directories-first"
      dired-dwim-target t                       ; copy/move to the other dired
      dired-kill-when-opening-new-dired-buffer t
      delete-by-moving-to-trash t)
(add-hook 'dired-mode-hook #'dired-hide-details-mode)  ; ( shows details

;;;; magit
;; Vim keys in magit (j/k, s stage, x discard, c c commit, v select, ? help)
;; come from evil-collection's magit part, installed alongside.

(defun my/git-status ()
  "Open magit, offering to install it the first time."
  (interactive)
  (if (my/offer-to-install 'magit "(git interface)")
      (magit-status)
    (project-vc-dir)))

(defvar magit-display-buffer-function)
(with-eval-after-load 'magit
  (setq magit-display-buffer-function   ; current window, like Doom
        #'magit-display-buffer-same-window-except-diff-v1)
  (when (and (featurep 'evil) (my/install-if-missing 'evil-collection))
    (require 'evil-collection)
    (evil-collection-init '(magit))))

;;;; Terminal

(defun my/open-terminal ()
  "Open (or return to) a zsh terminal in the project root."
  (interactive)
  (let* ((default-directory (my/project-root-or-here))
         (name (format "terminal %s" (my/project-name default-directory)))
         (existing (get-buffer (format "*%s*" name))))
    (if (and existing (get-buffer-process existing))
        (pop-to-buffer existing)
      (ansi-term (or (executable-find "zsh") shell-file-name) name))))

(provide 'my-projects)
;;; my-projects.el ends here
