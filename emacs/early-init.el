;;; early-init.el --- runs before the UI and package system -*- lexical-binding: t; -*-

;; Faster startup: collect garbage rarely while loading, then restore.
(setq gc-cons-threshold most-positive-fixnum)
(add-hook 'emacs-startup-hook
          (lambda () (setq gc-cons-threshold (* 32 1024 1024))))

;; No toolbar/menubar/scrollbars (set before the first frame is drawn).
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)
(setq tool-bar-mode nil scroll-bar-mode nil)
(menu-bar-mode -1)                      ; also for the first terminal frame

;; Font (GUI frames, including emacsclient frames). Replaces doom-font and
;; the doom/reload-font timer hack.
(push '(font . "Source Code Pro-15") default-frame-alist)

(setq inhibit-startup-screen t
      frame-inhibit-implied-resize t
      native-comp-async-report-warnings-errors 'silent)

;;; early-init.el ends here
