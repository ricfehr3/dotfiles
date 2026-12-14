;;; my-code.el --- programming: modes, LSP, errors, build and run -*- lexical-binding: t; -*-
;;
;; - Tree-sitter modes for languages whose grammar is installed (not C/C++)
;;   (sudo pacman -S tree-sitter-rust tree-sitter-bash ...).
;; - Eglot (LSP) starts by itself for C/C++ (clangd) and Rust.
;; - Flymake errors: M-n / M-p, SPC c x (file), SPC c X (project).
;; - Languages Emacs lacks install on first open, after a y/n question.
;; - SPC c c build menu, SPC c C rebuild, SPC c R run from build/,
;;   SPC c f clang-format.  Edit `my-build-commands' to change them.

(require 'treesit)

;;;; Modes

(setopt treesit-enabled-modes
        (seq-keep (lambda (grammar-and-mode)
                    (when (treesit-language-available-p (car grammar-and-mode))
                      (cdr grammar-and-mode)))
                  ;; No C/C++ here on purpose: see c-mode note in my-basics.el.
                  '((rust . rust-ts-mode)
                    (bash . bash-ts-mode) (cmake . cmake-ts-mode) (lua . lua-ts-mode)
                    (python . python-ts-mode) (json . json-ts-mode) (yaml . yaml-ts-mode))))
(add-to-list 'auto-mode-alist '("/Kbuild\\'" . makefile-gmake-mode))
(when (treesit-language-available-p 'markdown)
  (add-to-list 'auto-mode-alist '("\\.md\\'" . markdown-ts-mode)))

(defvar my-extra-languages
  `((bitbake       bitbake-mode  "\\.bb\\'" "\\.bbappend\\'" "\\.bbclass\\'"
                   "/meta[^/]*/.*\\.inc\\'")           ; .inc only inside Yocto layers
    (dts-mode      dts-mode      "\\.dtsi?\\'" "\\.dtso\\'" "\\.overlay\\'")
    (wgsl-mode     wgsl-mode     "\\.wgsl\\'")
    (gdscript-mode gdscript-mode "\\.gd\\'" "\\.tscn\\'" "\\.tres\\'")
    (dart-mode     dart-mode     "\\.dart\\'")
    (haskell-mode  haskell-mode  "\\.hs\\'" "\\.cabal\\'")
    (swift-mode    swift-mode    "\\.swift\\'")
    ,@(unless (treesit-language-available-p 'cmake)  ; grammar: built-in cmake-ts-mode
        '((cmake-mode cmake-mode "CMakeLists\\.txt\\'" "\\.cmake\\'")))
    ,@(unless (treesit-language-available-p 'rust)   ; no grammar: use rust-mode
        '((rust-mode rust-mode "\\.rs\\'"))))
  "(PACKAGE MODE FILE-PATTERNS...) installed the first time you open such a file.")

(pcase-dolist (`(,package ,mode . ,patterns) my-extra-languages)
  (dolist (pattern patterns)
    (add-to-list 'auto-mode-alist
                 (cons pattern
                       (lambda ()
                         (if (my/offer-to-install package "for this file")
                             (progn (require package nil t)
                                    (if (fboundp mode) (funcall mode) (fundamental-mode)))
                           (fundamental-mode)))))))

;;;; LSP and errors

;; clangd may not reformat lines as you type (it would apply LLVM style where
;; there's no .clang-format, e.g. kernel code).  Format on purpose: SPC c f.
(setq eglot-ignored-server-capabilities '(:documentOnTypeFormattingProvider))
(setq eglot-autoshutdown t
      eglot-events-buffer-config '(:size 0 :format full)
      eldoc-echo-area-use-multiline-p nil)

(defun my/lsp-server-works-p ()
  "Non-nil if this buffer's language server is installed and runs.
\(rustup puts a placeholder rust-analyzer on PATH even when it isn't
installed; `rustup component add rust-analyzer' installs the real one.)"
  (if (derived-mode-p 'rust-mode 'rust-ts-mode)
      (ignore-errors (zerop (call-process "rust-analyzer" nil nil nil "--version")))
    (executable-find "clangd")))

(defun my/start-lsp ()
  "Start eglot for local files whose language server is available."
  (when (and (not (file-remote-p default-directory)) (my/lsp-server-works-p))
    (eglot-ensure)))
(dolist (hook '(c-mode-hook c++-mode-hook c-ts-mode-hook c++-ts-mode-hook
                rust-ts-mode-hook rust-mode-hook))
  (add-hook hook #'my/start-lsp))

(defvar eglot-server-programs)
(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs
               '((c-mode c-ts-mode c++-mode c++-ts-mode)
                 "clangd" "--background-index" "--header-insertion=never")))

(defvar flymake-mode-map)
(with-eval-after-load 'flymake
  (keymap-set flymake-mode-map "M-n" #'flymake-goto-next-error)
  (keymap-set flymake-mode-map "M-p" #'flymake-goto-prev-error))
(add-hook 'emacs-lisp-mode-hook #'flymake-mode)
(add-hook 'sh-mode-hook #'flymake-mode)

(defun my/show-file-errors ()
  "List this file's errors.  Works around an Emacs 31 bug where
`flymake-show-buffer-diagnostics' fails on a line with 2+ errors."
  (interactive)
  (require 'flymake)
  (flymake-show-buffer-diagnostics (car (flymake-diagnostics (point)))))

(defun my/clang-format-buffer ()
  "Format the buffer with clang-format (nearest .clang-format), keeping the cursor."
  (interactive)
  (let ((formatted (generate-new-buffer " *clang-format*")))
    (unwind-protect
        (if (zerop (call-process-region (point-min) (point-max) "clang-format" nil
                                        (list formatted nil) nil
                                        (concat "--assume-filename="
                                                (or buffer-file-name (buffer-name)))))
            (replace-region-contents (point-min) (point-max) formatted)
          (message "clang-format failed"))
      (kill-buffer formatted))))

(setq gdb-many-windows t)                 ; SPC c g: gdb with source, locals, stack

;;;; Build and run (from your Doom config)

(require 'compile)

(defvar my-build-commands
  '(("Run CMake"       . "cmake -DOE_BUILD=ON -B build/ && cmake --build build/ --target all -- -j$(nproc)  && ln -srf build/compile_commands.json compile_commands.json")
    ("Run Make"        . "bear -- make -j$(nproc)")
    ("Run CMake Clean" . "rm -r build")
    ("Run Make Clean"  . "make clean"))
  "Menu label . shell command, for SPC c c.")

(defun my/build-project ()
  "Pick a command from `my-build-commands' and run it in the project root."
  (interactive)
  (let* ((default-directory (my/project-root-or-error))
         (choice (completing-read "Choose a command: " my-build-commands nil t)))
    (compile (cdr (assoc choice my-build-commands)))))

(defconst my-run--pick-executable "Select a new executable file...")
(defconst my-run--type-command    "Just write out a command, fuck it...")
(defconst my-run--clear-history   "nuke history")

(defun my/run-from-build-folder ()
  "Run a past command, a new executable from build/, or a typed command."
  (interactive)
  (let* ((root (my/project-root-or-error))
         (choice (completing-read
                  "Select command, choose to run a new file, clear history, or fuck off: "
                  (append compile-history (list my-run--pick-executable
                                                my-run--type-command
                                                my-run--clear-history))
                  nil t))
         (command
          (cond ((equal choice my-run--pick-executable)
                 (let ((file (read-file-name "Select executable file to run: "
                                             (expand-file-name "build/" root)
                                             nil t nil #'file-executable-p)))
                   (string-trim (concat (shell-quote-argument (expand-file-name file)) " "
                                        (read-string (format "Enter arguments for %s: "
                                                             (file-name-nondirectory file)))))))
                ((equal choice my-run--type-command) (read-string "Tell me whatcha need: "))
                ((equal choice my-run--clear-history)
                 (setq compile-history nil)
                 (message "Compile history cleared!")
                 (sit-for 1)
                 (call-interactively #'my/run-from-build-folder) ; ask again
                 nil)
                (t choice))))
    (when command
      (let ((history-delete-duplicates t))
        (add-to-history 'compile-history command))
      (let ((default-directory root))
        (compile command)))))

(provide 'my-code)
;;; my-code.el ends here
