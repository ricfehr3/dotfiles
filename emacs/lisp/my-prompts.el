;;; my-prompts.el --- prompts (the ivy replacement) and code completion -*- lexical-binding: t; -*-
;;
;; Prompts (M-x, switch buffer, find file, ...) use built-in fido-vertical,
;; which matches fuzzily.  Keys in any prompt:
;;   C-j / C-k   next / previous      RET  pick
;;   Esc         cancel (with vim keys; otherwise C-g)
;; In file and directory prompts:
;;   C-l / TAB   into the highlighted directory      C-h / DEL  up one
;;   (to pick a directory: go into it, then RET on ./)
;;
;; While typing code: grey ghost text after 2 characters.  TAB accepts,
;; M-n / M-p cycle.  (The company replacement.)

(fido-vertical-mode 1)

;; File, project and buffer lists start A-Z (folders first); once you
;; type, the best fuzzy matches come first.  M-x keeps recent-first.
;; (SPC ` still jumps to the previous buffer.)
(defun my/sort-folders-first (candidates)
  "Sort CANDIDATES A-Z, with folders (ending in /) before files."
  (sort candidates
        (lambda (a b)
          (let ((a-folder (string-suffix-p "/" a)) (b-folder (string-suffix-p "/" b)))
            (if (eq a-folder b-folder) (string-version-lessp (downcase a) (downcase b))
              a-folder)))))
(setq completion-category-overrides
      '((file (cycle-sort-function . my/sort-folders-first))
        (project-file (cycle-sort-function . my/sort-folders-first))
        (buffer (cycle-sort-function . my/sort-folders-first))
        (project-buffer (cycle-sort-function . my/sort-folders-first))))
(setq completion-ignore-case t
      read-buffer-completion-ignore-case t
      read-file-name-completion-ignore-case t)

(with-eval-after-load 'icomplete
  ;; fido has three keymaps; C-j/C-k go in all of them so its own
  ;; meanings (C-j = exit, C-k = delete file) don't win.
  (dolist (map (list icomplete-minibuffer-map icomplete-fido-mode-map
                     icomplete-vertical-mode-minibuffer-map))
    (keymap-set map "C-j" #'icomplete-forward-completions)
    (keymap-set map "C-k" #'icomplete-backward-completions))
  (keymap-set icomplete-fido-mode-map "C-l" #'icomplete-force-complete)
  (keymap-set icomplete-fido-mode-map "C-h" #'icomplete-fido-backward-updir)
  (keymap-set icomplete-minibuffer-map "<escape>" #'abort-minibuffers))
(keymap-set minibuffer-local-map "<escape>" #'abort-minibuffers)

(defvar completion-preview-active-mode-map)
(setq tab-always-indent 'complete
      completion-preview-minimum-symbol-length 2)
(add-hook 'prog-mode-hook #'completion-preview-mode)
(add-hook 'text-mode-hook #'completion-preview-mode)
(with-eval-after-load 'completion-preview
  (keymap-set completion-preview-active-mode-map "M-n" #'completion-preview-next-candidate)
  (keymap-set completion-preview-active-mode-map "M-p" #'completion-preview-prev-candidate))

(provide 'my-prompts)
;;; my-prompts.el ends here
