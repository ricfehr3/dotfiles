;;; my-tree.el --- project tree sidebar (the treemacs replacement) -*- lexical-binding: t; -*-
;;
;; SPC o p toggles it, SPC O focuses it and reveals the current file.
;; With vim keys, C-h from the leftmost window moves into it, C-l back out.
;;
;;   j / k   down / up             g / G   first / last
;;   l       expand folder (again: step in) / open file
;;   h       collapse folder, or jump to its parent
;;   RET TAB toggle folder / open file
;;   v / s   open in a vertical / horizontal split
;;   d       dired on that folder (add, rename, delete files there)
;;   .       show/hide dotfiles    r  refresh    q  close

(defvar my-sidebar-width 35)
(defvar my-sidebar-ignore '(".git" ".cache" ".ccls-cache" "__pycache__")
  "Names never shown.")
(defvar my-sidebar-show-hidden nil "Non-nil: show dotfiles.")

(defvar-local my-sidebar--root nil "Root folder of the tree.")
(defvar-local my-sidebar--open nil "Hash table of expanded folders.")

(defvar-keymap my-sidebar-mode-map
  "j" #'my/sidebar-next  "k" #'my/sidebar-prev
  "g" #'my/sidebar-first "G" #'my/sidebar-last
  "l" #'my/sidebar-expand-or-open
  "h" #'my/sidebar-collapse-or-parent
  "RET" #'my/sidebar-toggle-or-open  "TAB" #'my/sidebar-toggle-or-open
  "v" #'my/sidebar-open-vsplit  "s" #'my/sidebar-open-split
  "d" #'my/sidebar-dired
  "." #'my/sidebar-toggle-hidden
  "r" #'my/sidebar-refresh
  "q" #'my/sidebar-toggle)

(define-derived-mode my-sidebar-mode special-mode "Tree"
  "Treemacs-like file tree."
  (setq-local truncate-lines t
              mode-line-format '(" " (:eval (abbreviate-file-name (or my-sidebar--root "")))))
  (hl-line-mode 1))

;;;; Drawing

(defun my/sidebar--children (folder)
  "Folders, then files, in FOLDER (sorted, ignored names removed)."
  (let* ((names (ignore-errors
                  (directory-files folder nil directory-files-no-dot-files-regexp t)))
         (paths (mapcar (lambda (name) (expand-file-name name folder))
                        (seq-remove (lambda (name)
                                      (or (member name my-sidebar-ignore)
                                          (and (not my-sidebar-show-hidden)
                                               (string-prefix-p "." name))))
                                    names)))
         (by-name (lambda (a b) (string-version-lessp (downcase a) (downcase b)))))
    (append (sort (seq-filter #'file-directory-p paths) by-name)
            (sort (seq-remove #'file-directory-p paths) by-name))))

(defun my/sidebar--open-p (path)
  (gethash (file-name-as-directory path) my-sidebar--open))

(defun my/sidebar--insert (folder depth)
  "Insert FOLDER's entries indented by DEPTH, recursing into open folders."
  (dolist (path (my/sidebar--children folder))
    (let ((folderp (file-directory-p path))
          (start (point)))
      (insert (make-string (* 2 depth) ?\s)
              (propertize (cond ((not folderp) "  ")
                                ((my/sidebar--open-p path) "▾ ")
                                (t "▸ "))
                          'face 'shadow)
              (propertize (file-name-nondirectory path)
                          'face (if folderp 'dired-directory 'default))
              "\n")
      (add-text-properties start (point) `(my-path ,path my-depth ,depth))
      (when (and folderp (my/sidebar--open-p path))
        (my/sidebar--insert path (1+ depth))))))

(defun my/sidebar--line-property (property)
  "PROPERTY of this entry (on the empty last line: of the entry above)."
  (or (get-text-property (line-beginning-position) property)
      (and (eobp) (not (bobp))
           (get-text-property (line-beginning-position 0) property))))
(defun my/sidebar--path () (my/sidebar--line-property 'my-path))
(defun my/sidebar--depth () (my/sidebar--line-property 'my-depth))
(defun my/sidebar--to-name () (beginning-of-line) (skip-chars-forward " ▸▾"))

(defun my/sidebar--goto-path (path)
  "Move to PATH's line.  Non-nil if found."
  (goto-char (point-min))
  (when-let* ((match (text-property-search-forward 'my-path path t)))
    (goto-char (prop-match-beginning match))
    (my/sidebar--to-name)
    t))

(defun my/sidebar--render ()
  "Redraw the tree, keeping the cursor on the same entry."
  (let ((inhibit-read-only t)
        (path (my/sidebar--path))
        (line (line-number-at-pos)))
    (erase-buffer)
    (insert (propertize (file-name-nondirectory (directory-file-name my-sidebar--root))
                        'face 'bold 'my-path my-sidebar--root 'my-depth -1)
            "\n")
    (my/sidebar--insert my-sidebar--root 0)
    (unless (and path (my/sidebar--goto-path path))
      (goto-char (point-min))
      (forward-line (1- line))
      (my/sidebar--to-name))))

;;;; Showing the window

(defun my/sidebar-window ()
  (seq-find (lambda (w) (window-parameter w 'my-sidebar)) (window-list nil 'no-mini)))

(defun my/sidebar--buffer (folder)
  "The tree buffer for FOLDER (one per root, so each workspace keeps its own)."
  (let ((folder (file-name-as-directory (expand-file-name folder))))
    (with-current-buffer (get-buffer-create
                          (format "*Tree: %s*" (abbreviate-file-name folder)))
      (unless (eq major-mode 'my-sidebar-mode) (my-sidebar-mode))
      (unless (equal folder my-sidebar--root)
        (setq my-sidebar--root folder
              my-sidebar--open (make-hash-table :test #'equal)
              default-directory folder))
      (my/sidebar--render)
      (current-buffer))))

(defun my/sidebar-show-folder (folder)
  "Show the tree of FOLDER on the left.  Returns the window."
  (display-buffer-in-side-window
   (my/sidebar--buffer folder)
   `((side . left) (window-width . ,my-sidebar-width)
     ;; Not `no-other-window': windmove would skip it and C-h couldn't reach it.
     (window-parameters (my-sidebar . t) (no-delete-other-windows . t)))))

(defun my/sidebar-toggle ()
  "Show or hide the project tree."
  (interactive)
  (if-let* ((window (my/sidebar-window)))
      (delete-window window)
    (my/sidebar-show-folder (my/project-root-or-here))))

(defun my/sidebar-select ()
  "Focus the tree (opening it if needed) and reveal the current file."
  (interactive)
  (let ((file buffer-file-name))
    (select-window (or (my/sidebar-window)
                       (my/sidebar-show-folder (my/project-root-or-here))))
    (when file (my/sidebar-reveal file))))

(defun my/sidebar-reveal (file)
  "Expand the folders leading to FILE and move to it."
  (let ((file (expand-file-name file)))
    (when (string-prefix-p my-sidebar--root file)
      (let ((folder (file-name-directory file)))
        (while (not (equal folder my-sidebar--root))
          (puthash folder t my-sidebar--open)
          (setq folder (file-name-directory (directory-file-name folder)))))
      (my/sidebar--render)
      (my/sidebar--goto-path file))))

;;;; Commands

(defun my/sidebar-next () (interactive)
       (forward-line 1) (when (eobp) (forward-line -1)) (my/sidebar--to-name))
(defun my/sidebar-prev () (interactive) (forward-line -1) (my/sidebar--to-name))
(defun my/sidebar-first () (interactive) (goto-char (point-min)) (my/sidebar--to-name))
(defun my/sidebar-last () (interactive)
       (goto-char (point-max)) (forward-line -1) (my/sidebar--to-name))

(defun my/sidebar--open-file (path &optional split-side)
  "Open PATH in a normal window (in a new split toward SPLIT-SIDE)."
  (select-window (or (seq-find (lambda (w) (not (window-parameter w 'window-side)))
                               (delq nil (cons (get-mru-window nil nil t) (window-list))))
                     (selected-window)))
  (when split-side (my/split-and-go split-side))
  (find-file path))

(defun my/sidebar--set-open (path open)
  (puthash (file-name-as-directory path) open my-sidebar--open)
  (my/sidebar--render))

(defun my/sidebar-toggle-or-open ()
  "Toggle the folder at point, or open the file."
  (interactive)
  (let ((path (my/sidebar--path)))
    (cond ((equal path my-sidebar--root))
          ((file-directory-p path) (my/sidebar--set-open path (not (my/sidebar--open-p path))))
          (path (my/sidebar--open-file path)))))

(defun my/sidebar-expand-or-open ()
  "Expand a closed folder, step into an open one, or open a file."
  (interactive)
  (let ((path (my/sidebar--path)))
    (cond ((or (equal path my-sidebar--root) (and (file-directory-p path) (my/sidebar--open-p path)))
           (my/sidebar-next))
          ((file-directory-p path) (my/sidebar--set-open path t))
          (path (my/sidebar--open-file path)))))

(defun my/sidebar-collapse-or-parent ()
  "Collapse an open folder, otherwise jump to the parent folder."
  (interactive)
  (let ((path (my/sidebar--path)))
    (if (and (file-directory-p path) (my/sidebar--open-p path)
             (not (equal path my-sidebar--root)))
        (my/sidebar--set-open path nil)
      (let ((depth (my/sidebar--depth)))
        (while (and (>= depth 0) (zerop (forward-line -1))
                    (>= (my/sidebar--depth) depth)))
        (my/sidebar--to-name)))))

(defun my/sidebar-open-vsplit () "Open the file in a split to the right." (interactive)
       (unless (file-directory-p (my/sidebar--path)) (my/sidebar--open-file (my/sidebar--path) 'right)))
(defun my/sidebar-open-split () "Open the file in a split below." (interactive)
       (unless (file-directory-p (my/sidebar--path)) (my/sidebar--open-file (my/sidebar--path) 'below)))

(defun my/sidebar-dired ()
  "Open dired on the folder at point (or the file's folder) for file operations."
  (interactive)
  (let ((path (my/sidebar--path)))
    (my/sidebar--open-file (if (file-directory-p path) path (file-name-directory path)))))

(defun my/sidebar-toggle-hidden () "Show or hide dotfiles." (interactive)
       (setq my-sidebar-show-hidden (not my-sidebar-show-hidden))
       (my/sidebar--render))

(defun my/sidebar-refresh () "Redraw the tree." (interactive) (my/sidebar--render))

;; Redraw on save, so new files show up (only for files inside the tree).
(add-hook 'after-save-hook
          (lambda ()
            (when-let* ((window (my/sidebar-window))
                        (root (buffer-local-value 'my-sidebar--root (window-buffer window))))
              (when (and (string-prefix-p root buffer-file-name) (not (file-remote-p root)))
                (with-selected-window window (my/sidebar--render))))))

(provide 'my-tree)
;;; my-tree.el ends here
