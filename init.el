;; --- init.el --- Emacs configuration -*- lexical-binding: t; -*-
;; GC Optimization 
(setq gc-cons-threshold (* 50 1000 1000))
(add-hook 'after-init-hook (lambda () (setq gc-cons-threshold (* 2 1000 1000))))

;; Custom file setup
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-exists-p custom-file)
  (load custom-file))

;; Load External Files
;; NOTE: Any file in modules/ needs to `(provide 'module)` at the end.
(defun load-module (name)
  (require (intern name)
           (expand-file-name (concat name ".el")
                             (concat user-emacs-directory "modules/"))))

;; Themes Loading
(add-to-list 'custom-theme-load-path
             (expand-file-name "themes" user-emacs-directory))

(setq emacs-theme 'ef-bio)

;; Emacs stuff
(load-module "cache")
(load-module "packages")
(load-module "visuals")
(load-module "utils")

;; Code
(load-module "treesitter")
(load-module "ocaml")
(load-module "haskell")
(load-module "rust")
(load-module "markdown")
(load-module "web")
(load-module "agents")

;; Configuration
(load-module "meow-config")
(load-module "org-config")
(load-module "org-typst")
(load-module "notes")
(load-module "notes-publish")
(load-module "help-config")


;; use-package with package.el:
(use-package meow :ensure t
  :config
  (meow-setup)
  (meow-global-mode 1)
  )

(use-package dashboard
  :ensure t
  :config
  (dashboard-setup-startup-hook)
  :custom
  (dashboard-center-content t)
  (dashboard-vertically-center-content t)
  (dashboard-show-shortcuts nil)
  )

(use-package emacs
  :custom
  (enable-recursive-minibuffers t)
  (tab-always-indent 'complete)
  (text-mode-ispell-word-completion nil)
  (read-extended-command-predicate #'command-completion-default-include-p)
  (minibuffer-prompt-properties '(read-only t cursor-intangible t face minibuffer-prompt))
  (initial-buffer-choice 'dashboard-open)
  (read-file-name-completion-ignore-case t)
  (read-buffer-completion-ignore-case t)
  (completion-ignore-case t)
  ;; Choose newer config over compiled/elisp
  (load-prefer-newer t)
  (use-short-answers t)
  (ediff-window-setup-function 'ediff-setup-windows-plain)
  (auto-save-visited-interval 30)
  (auto-save-default nil)
  (backup-by-copying t)
  :config
  (save-place-mode 1) ;; Save  place your cursor was at for files.
  (global-auto-revert-mode t)
  (winner-mode 1)
  (auto-save-visited-mode 1) ;; Automatically saves buffers, with a timer.
  ;; Settings
  ;; Flash frame (see visuals.el for the flash frame
  )

(use-package transient 
  :demand t 
  :ensure t
  :config
  )

(use-package magit
  :defer t
  :ensure t
  :after transient
  :commands (magit-status) 
  :bind ("C-x g" . #'magit-status)
  :config (setq magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1)
  )

(use-package exec-path-from-shell
  :ensure t
  :config
  ;; Import PATH, MANPATH and these session variables in one shell call.
  (dolist (var '("DISPLAY"
                 "WAYLAND_DISPLAY"
                 "XDG_CURRENT_DESKTOP"
                 "DBUS_SESSION_BUS_ADDRESS"
                 "XDG_RUNTIME_DIR"))
    (add-to-list 'exec-path-from-shell-variables var))
  (exec-path-from-shell-initialize))

(use-package dired
  :ensure nil
  :config
  (setq dired-listing-switches "-alh --group-directories-first"
        dired-dwim-target t
	dired-recursive-copies t
	dired-recursive-deletes 'top
	dired-kill-when-opening-new-dired-buffer t
	delete-by-moving-to-trash t)
  (add-hook 'dired-mode-hook #'dired-hide-details-mode)
  )

(load-module "file-picker")

(use-package helpful
  :bind
  ("C-h f" . helpful-callable)
  ("C-h v" . helpful-variable)
  ("C-h k" . helpful-key))

(use-package compile
  :defer t
  :ensure nil
  :custom
  (compilation-always-kill t)
  (compilation-scroll-output 'first-error)
  (ansi-color-for-compilation-mode t)
  (compilation-max-output-line-length nil) 
  :config
  (put 'compile-command 'safe-local-variable #'stringp)
  (add-hook 'compilation-filter-hook #'ansi-color-compilation-filter)
  )

(use-package project
  :ensure nil
  :config
  (setq project-switch-commands 'project-find-file)
  )

;; MINAD Stack
(use-package vertico
  :ensure t
  :config
  (vertico-mode)
  (setq vertico-count 20
	vertico-resize nil
	vertico-cycle t)
  (define-key minibuffer-local-map (kbd "<escape>") #'abort-recursive-edit)
  )

(use-package orderless
  :ensure t
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles partial-completion))
                                   (eglot-capf (styles orderless basic))))
  (completion-pcm-leading-wildcard t)) 

(use-package marginalia :ensure t :init (marginalia-mode))

(use-package typst-ts-mode
  :ensure t
  :vc (:url "https://codeberg.org/meow_king/typst-ts-mode.git"))

(use-package consult
  :ensure t
  :bind (("C-x b"   . consult-buffer)
         ("C-x C-r" . consult-recent-file)
         ("M-y"     . consult-yank-pop)      ; replaces default yank-pop
         ("M-s g"   . consult-grep)
         ("M-s l"   . consult-line)
         ("M-g i"   . consult-imenu)))


(use-package consult-eglot
  :ensure t
  :after eglot
  :bind (:map eglot-mode-map
              ("M-g s" . consult-eglot-symbols)))

(use-package embark-consult
  :ensure t
  :hook (embark-collect-mode . consult-preview-at-point-mode))

(use-package embark
  :ensure t
  :bind ("C-." . embark-act))

(use-package corfu
  :init
  (defun my/corfu-prose-setup ()
    "Make automatic completion less eager in prose buffers."
    (setq-local corfu-auto-delay 0.6
                corfu-auto-prefix 4))
  (add-hook 'text-mode-hook #'my/corfu-prose-setup)
  (global-corfu-mode)
  :defer t
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.2)
  (corfu-auto-prefix 2)
  )

(use-package cape
  :defer t
  :init
  (add-hook 'completion-at-point-functions #'cape-dabbrev 90)
  (add-hook 'completion-at-point-functions #'cape-file 90)
  ;; Lisp symbols are useful in Elisp buffers, not in prose (e.g. Org).
  (defun my/cape-elisp-setup ()
    (add-hook 'completion-at-point-functions #'cape-elisp-symbol 90 t))
  (add-hook 'emacs-lisp-mode-hook #'my/cape-elisp-setup)
  (add-hook 'lisp-interaction-mode-hook #'my/cape-elisp-setup))

(use-package doom-modeline
  :ensure t
  :hook (after-init . doom-modeline-mode)
  :config
  (setq doom-modeline-height 25
	doom-modeline-bar-width 2
	doom-modeline-icon t
	doom-modeline-buffer-encoding nil 
	doom-modeline-modal-modern-icon t
	doom-modeline-major-mode-icon t
	doom-modeline-buffer-file-name-style 'truncate-upto-project
	))

(use-package eat
  :ensure t
  )

(use-package jinx
  :custom (jinx-languages "en_GB")
  :hook (emacs-startup . global-jinx-mode)
  :bind (("M-$" . jinx-correct)
         ("C-M-$" . jinx-languages)))

(use-package tempel
  :init
  (defun tempel-setup-capf ()
    (add-hook 'completion-at-point-functions #'tempel-expand nil t))
  (add-hook 'prog-mode-hook #'tempel-setup-capf)
  (add-hook 'text-mode-hook #'tempel-setup-capf)
  :config
  (setq tempel-path (expand-file-name "templates/*.tem" user-emacs-directory))
)

(use-package pdf-tools
  :config
  (pdf-tools-install))
