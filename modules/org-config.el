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

(defun my/org-mode-setup ()
  (org-indent-mode)
  (auto-fill-mode 0)
  (visual-line-mode 1)
  (visual-fill-column-mode 1)
  (variable-pitch-mode 1)
  (my/org-aesthetics)
  (setq org-startup-indented t)
  ;; Prettify list bullets
  (push '("+ " . "➤ ") prettify-symbols-alist)
  (push '("- " . "– ") prettify-symbols-alist)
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


(use-package org
  :hook (org-mode . my/org-mode-setup)
  :config
  (setq org-ellipsis " ▾"
        org-hide-emphasis-markers t)
  :bind
  ("M-k" . org-move-item-up)
  ("M-j" . org-move-item-down)
  ("M-k" . org-move-subtree-up)
  ("M-j" . org-move-subtree-down)
  ("C-c n a". org-agenda)
  )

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
(defvar journal-boilerplate-format "** %A, %e %B %Y\n*** Win\n*** Log\n*** Feelings\n*** Ideas / Insights\n*** Next Step\n")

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
	  ("w" "Writing Idea" entry (file+headline "~/notes/todo.org" "Writing") "* %?")
	  ;; Experiment loop capture templates (x prefix)
	  ("xp" "Paper experiment" entry
	   (file (lambda () (experiment--notes-path 'paper)))
	   "* %^{Paper slug}\n:PROPERTIES:\n:EXPECT: %^{I expect this paper to claim ___}\n:END:\n\n%?")
	  ("xw" "Draft experiment" entry
	   (file (lambda () (experiment--notes-path 'draft)))
	   "* %^{Draft slug}\n:PROPERTIES:\n:TAKEAWAY: %^{The one thing a reader will take away is ___}\n:END:\n\n%?")
	  ("xs" "Spike experiment" entry
	   (file (lambda () (experiment--notes-path 'spike)))
	   "* %^{Spike slug} — %^{Topic}\n:PROPERTIES:\n:CAPABILITY: %^{By the end of 2 weeks, I will be able to ___}\n:END:\n\n%?")
	  ("xo" "Social experiment" entry
	   (file (lambda () (experiment--notes-path 'social)))
	   "* %^{Intervention slug} — %^{Person}\n:PROPERTIES:\n:PREDICTION: %^{I will ___, and I predict it will feel ___}\n:END:\n\n%?")
	  ("xb" "Book chapter experiment" entry
	   (file (lambda () (experiment--notes-path 'book)))
	   "* %^{Book} — Chapter %^{Chapter}\n:PROPERTIES:\n:CAPABILITY: %^{After this chapter, I will be able to ___}\n:END:\n\n%?"))))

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


(provide 'org-config)

;; Local Variables:
;; jinx-languages: "en_GB"
;; End:
