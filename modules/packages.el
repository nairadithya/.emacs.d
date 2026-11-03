;; Packages Setup  -*- lexical-binding: t; -*-
(require 'package)
(setq use-package-compute-statistics t)
(setq package-archives ;; Repo setup
      '(("gnu"   . "https://elpa.gnu.org/packages/")
	("nongnu" . "https://elpa.nongnu.org/nongnu/")
	("melpa" . "https://melpa.org/packages/")))
(setopt package-install-upgrade-built-in t)

;; Force ELPA packages to load before built-ins
(package-initialize)
;; Refresh archives explicitly with M-x package-refresh-contents when needed.
;; Options
(setq native-comp-jit-compilation t ;; Enabling Native Compilation and ignoring async reports and erros
      native-comp-async-report-warnings-errors nil)
(unless (package-installed-p 'use-package) ;; Guard that Claude told me toadd.
  (package-install 'use-package))
(require 'use-package)
(setq use-package-always-ensure t) ;; Basically ensures every package


(provide 'packages)
