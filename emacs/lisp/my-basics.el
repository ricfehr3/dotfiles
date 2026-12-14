;;; my-basics.el --- housekeeping, editing defaults, package installs -*- lexical-binding: t; -*-
;;
;; - Clutter (backups, auto-saves, history, recent files) lives in var/.
;; - Remembers recent files (SPC f r), prompt history, cursor positions.
;; - 4-space indent (no tabs), folding (zc/zo/za), trailing whitespace
;;   removed when saving code.
;; - `my/install-if-missing' / `my/offer-to-install': the only way this
;;   config installs plugins (into elpa/; delete that folder to start clean).

;;;; State files in var/

(defun my/state-file (name)
  "Path of NAME inside var/ in this config folder."
  (expand-file-name name (expand-file-name "var/" user-emacs-directory)))

(make-directory (my/state-file "auto-save/") t)

(setq backup-directory-alist         `(("." . ,(my/state-file "backup/")))
      auto-save-file-name-transforms `((".*" ,(my/state-file "auto-save/") t))
      backup-by-copying t
      create-lockfiles nil
      recentf-save-file      (my/state-file "recentf.eld")
      savehist-file          (my/state-file "history")
      save-place-file        (my/state-file "places")
      project-list-file      (my/state-file "projects.eld")
      transient-history-file (my/state-file "transient-history.el")
      recentf-max-saved-items 300)

(recentf-mode 1)
(savehist-mode 1)
(save-place-mode 1)
(global-auto-revert-mode 1)               ; reload files changed on disk

(setq ring-bell-function #'ignore
      use-short-answers t                 ; y/n instead of yes/no
      confirm-kill-processes nil)

;; From your Doom config.
(setenv "DEVKITARM" "/opt/devkitpro/devkitARM")
(setenv "DEVKITPRO" "/opt/devkitpro")

;;;; Editing
;; No auto-closing brackets: your Doom config turned smartparens off.

;; Your C: 4 spaces, no tabs, Allman braces (your .clang-format).  Projects
;; with an .editorconfig (the kernel: tabs, width 8) override this per file.
;; C uses Emacs's classic c-mode: it indents correctly while you type; the
;; tree-sitter c-ts-mode reset half-written lines to column 0.
(setq-default tab-width 4 c-basic-offset 4 indent-tabs-mode nil)
(setq c-default-style '((other . "bsd")))
;; editorconfig values arrive like .dir-locals; without this Emacs asks
;; "apply local variables?" on every file of such a project (e.g. the kernel).
(put 'evil-shift-width 'safe-local-variable #'integerp)
(setq require-final-newline t)
(delete-selection-mode 1)                 ; typing replaces the selection
(editorconfig-mode 1)
(add-hook 'prog-mode-hook #'hs-minor-mode)            ; folding
;; Strip trailing whitespace in code only: in .patch files it's meaningful.
(add-hook 'prog-mode-hook
          (lambda () (add-hook 'before-save-hook #'delete-trailing-whitespace nil t)))

;;;; Installing plugins

(require 'package)
(setq package-archives '(("gnu"    . "https://elpa.gnu.org/packages/")
                         ("nongnu" . "https://elpa.nongnu.org/nongnu/")
                         ("melpa"  . "https://melpa.org/packages/")))

(defun my/install-if-missing (package)
  "Install PACKAGE if needed.  Non-nil if it's usable afterwards.
On failure (e.g. offline) show a message instead of stopping startup."
  (or (package-installed-p package)
      (condition-case err
          (progn (unless (assq package package-archive-contents)
                   (package-refresh-contents))
                 (package-install package)
                 t)
        (error (message "Could not install %s: %s" package
                        (error-message-string err))
               nil))))

(defun my/offer-to-install (package why)
  "Non-nil if PACKAGE is installed, asking first.  WHY ends the question."
  (or (package-installed-p package)
      (and (y-or-n-p (format "Install %s %s? " package why))
           (my/install-if-missing package))))

(provide 'my-basics)
;;; my-basics.el ends here
