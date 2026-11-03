;; -*- lexical-binding: t; -*-
(require 'org)

(defun my/org-aesthetics ()
  (require 'org-indent)
  ;; Aesthetique  
  (set-face-attribute 'org-code nil   :inherit '(shadow fixed-pitch))
  (set-face-attribute 'org-indent nil :inherit '(org-hide fixed-pitch))
  (set-face-attribute 'org-verbatim nil :inherit '(shadow fixed-pitch))
  (set-face-attribute 'org-special-keyword nil :inherit '(font-lock-comment-face fixed-pitch))
  (set-face-attribute 'org-meta-line nil :inherit '(font-lock-comment-face fixed-pitch))
  (set-face-attribute 'org-checkbox nil :inherit 'fixed-pitch)
  (set-face-attribute 'org-block nil :inherit 'fixed-pitch)
  )

(defun my/org-prettify-at-bol-p (start end _match)
  "Return t for prettification only at line start and outside src blocks."
  (and (save-excursion (goto-char start) (bolp))
       (not (org-in-src-block-p nil start))))

(defun my/org-mode-setup ()
  (org-indent-mode)
  (auto-fill-mode 0)
  (visual-line-mode 1)
  (visual-fill-column-mode 1)
  (variable-pitch-mode 1)
  (my/org-aesthetics)
  (setq org-startup-indented t)
  ;; Prettify list bullets: only at BOL, not inside src blocks
  (setq-local prettify-symbols-compose-predicate #'my/org-prettify-at-bol-p)
  (push '("+ " . ?➤) prettify-symbols-alist)
  (prettify-symbols-mode 1))

(setq org-refile-targets
      '((nil :maxlevel . 3)          ;; current buffer, up to depth 3
        (org-agenda-files :maxlevel . 3)))  ;; all agenda files

(setq org-refile-use-outline-path 'file)  ;; show "todo.org > Ideas" not just "Ideas"
(setq org-outline-path-complete-in-steps nil)  ;; complete the full path at once

(setq org-todo-keywords
      '((sequence "TODO(t)" "|" "DONE(d)")
        (sequence "PROJ(p)" "|" "DONE(d)")
        (sequence "HOLD(h)" "|" "DONE(d)")))

(setq org-file-apps
      '((auto-mode . emacs)
        ("\\.pdf\\'" . (lambda (file _link)
                         (start-process "sioyek" nil "sioyek" file)))
        ("\\.x?html?\\'" . default)))


;; Org Babel's Scheme backend evaluates through Geiser, including non-session blocks.
(use-package geiser-guile
  :ensure t
  :demand t
  :custom
  (geiser-guile-binary "guile")
  (geiser-default-implementation 'guile))

(use-package org
  :hook (org-mode . my/org-mode-setup)
  :config
  (setq org-ellipsis " ▾"
        org-hide-emphasis-markers t)
  (setq org-confirm-babel-evaluate nil    
        org-babel-default-header-args
        '((:session . "none")
          (:results . "replace")
          (:exports . "code")
          (:cache . "no")
          (:noweb . "no")
          (:hlines . "no")
          (:tangle . "no")))
  (org-babel-do-load-languages
   'org-babel-load-languages
   '((emacs-lisp . t)
     (shell . t)
     (python . t)
     (scheme . t)))
  (setq org-babel-default-header-args:scheme '((:scheme . "guile")))
  :bind
  (("C-c n a" . org-agenda)
   :map org-mode-map
   ("M-k" . org-metaup)
   ("M-j" . org-metadown))
  )

;; Insert a clipboard URL using the webpage title as its description.
;; Meow's SPC leader exposes this Org-local C-c binding as SPC m l c.
(use-package org-cliplink
  :ensure t
  :after org
  :bind (:map org-mode-map
              ("C-c m l c" . org-cliplink)))

(use-package ox-typst
  :after org
  :custom
  (org-typst-from-latex-environment #'org-typst-from-latex-with-naive)
  (org-typst-from-latex-fragment #'org-typst-from-latex-with-naive))


(use-package org-bullets
  :after org
  :hook (org-mode . org-bullets-mode)
  :custom
  (org-bullets-bullet-list '("◉" "○" "●" "○" "●" "○" "●")))

(defcustom journal-directory "~/notes/journal/"
  "Journal Directory"
  :type 'directory)

(setq notes-directory "~/notes/")

(defvar journal-filename-format "%Y_%m_%d.org")
(defvar journal-boilerplate-format "** %A, %e %B %Y\n***Plan*** Win\n*** Log\n*** Feelings\n*** Ideas / Insights\n*** Next Step\n")

(defun journal-today-filename ()
  (format-time-string journal-filename-format (current-time))
  )  

(defun journal--init-entry (filepath)
  (write-region (format-time-string journal-boilerplate-format (current-time)) nil filepath)
  (find-file filepath))

(defun journal-today-create-entry ()
  (interactive)
  (setq journal-file-path (expand-file-name (concat journal-directory (journal-today-filename))))
  (if (file-exists-p journal-file-path)
      (find-file journal-file-path)
    (journal--init-entry journal-file-path)))

(defun journal-search-entries ()
  (interactive)
  (consult-ripgrep journal-directory))

(use-package org-capture
  :ensure nil
  :config
  (setq org-capture-templates
	'(
	  ("e" "College evaluation" entry (file+headline "~/notes/events.org" "Evaluations") "* %?\nSCHEDULED: %^T")
	  ("i" "Quick Inbox Capture" entry (file+headline "~/notes/todo.org" "Inbox") "* %^{Enter the thing to capture:}")
	  ("w" "Writing Idea" entry (file+headline "~/notes/todo.org" "Writing") "* %?"))))

;; AGENDA
(setq org-agenda-custom-commands
      '(("d" "Today"
         ((agenda "" ((org-agenda-span 'day)
                      (org-agenda-overriding-header "Today")))
          (todo "TODO" ((org-agenda-overriding-header "Open Tasks")
                        (org-agenda-files '("~/notes/todo.org"))
                        (org-agenda-skip-function
                         '(org-agenda-skip-entry-if 'scheduled 'deadline))))))
        ("i" "Inbox"
         ((todo "TODO" ((org-agenda-files '("~/notes/todo.org"))
                        (org-agenda-overriding-header "Inbox")))))
        ("p" "Projects"
         ((todo "PROJ" ((org-agenda-overriding-header "Active Projects")
                        (org-agenda-files '("~/notes/todo.org"))))))))


;; citar setup
(use-package citar
  :custom
  (citar-bibliography '("~/notes/final year project/final year project bibliography/final year project bibliography.bib"))
  (org-cite-global-bibliography citar-bibliography)
  )

(setq org-preview-latex-default-process 'dvisvgm
         org-format-latex-options
         (list :foreground 'default
               :background "Transparent"
               :scale 0.5                 ; ← adjust this
               :html-foreground "Black"
               :html-background "Transparent"
               :html-scale 1.0
               :matchers '("begin" "$1" "$" "$$" "\\(" "\\[")))

(provide 'org-config)

;; Local Variables:
;; jinx-languages: "en_GB"
;; End:
