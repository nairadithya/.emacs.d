;;; notes.el --- A dedicated daily writing frame -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'use-package)

(defgroup my/notes nil
  "Daily writing and linked notes in a separate Emacs frame."
  :group 'org)

(defcustom my/notes-directory (expand-file-name "~/notes/roam/")
  "Directory for the new Org-roam notes, separate from older Org files."
  :type 'directory)

(defconst my/notes-frame-title "emacs-notes"
  "Fixed title used by Hyprland to identify the dedicated notes frame.")

(use-package org-roam
  :ensure t
  :demand t
  :init
  (setq org-roam-directory my/notes-directory
        org-roam-db-location
        (expand-file-name "org-roam.db"
                          (if (boundp 'my/emacs-cache-dir)
                              my/emacs-cache-dir
                            "~/.cache/emacs/"))
        org-roam-dailies-directory "daily/"
        org-roam-capture-templates
        '(("d" "note" plain "%?"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n\n")
           :unnarrowed t))
        org-roam-dailies-capture-templates
        '(("d" "daily" plain "%?"
           :target (file+head "%<%Y-%m-%d>.org"
                              "#+title: %<%Y-%m-%d>\n\n")
           :unnarrowed t)))
  :bind (("C-c n f" . org-roam-node-find)
         ("C-c n l" . org-roam-node-insert)
         ("C-c n b" . org-roam-buffer-toggle))
  :config
  (require 'org-roam-dailies)
  (make-directory (expand-file-name org-roam-dailies-directory
                                    org-roam-directory) t)
  (org-roam-db-autosync-mode 1))

(defun my/notes--hide-daily-candidates (candidates)
  "Remove daily-file nodes and aliases from completion CANDIDATES.
Keep the database unchanged so daily links and backlinks still work.
Classify by source directory, not by note title or metadata."
  (let ((directory (expand-file-name org-roam-dailies-directory
                                      org-roam-directory)))
    (cl-remove-if
     (lambda (candidate)
       (let ((file (org-roam-node-file (cdr candidate))))
         (and file (file-in-directory-p file directory))))
     candidates)))

;; Org-roam has per-call filters but no default picker filter.  Filter the
;; shared completion list so both keybindings and M-x use the same policy.
(advice-add 'org-roam-node-read--completions :filter-return
            #'my/notes--hide-daily-candidates)

(defun my/notes--frame ()
  "Return the live notes frame, creating it without reusing another frame."
  (or (cl-find-if (lambda (frame)
                    (and (frame-live-p frame)
                         (frame-parameter frame 'my/notes-frame)))
                  (frame-list))
      (make-frame `((my/notes-frame . t)
                    (name . ,my/notes-frame-title)
                    (title . ,my/notes-frame-title)
                    (minibuffer . t)))))

(defun my/notes--goto-today ()
  "Visit today's daily note in the selected window, without capture prompts.
Existing buffers, including unsaved writing, are reused without modifying
or saving their contents.  Only a newly initialized daily note is saved."
  (let* ((directory (expand-file-name org-roam-dailies-directory
                                      org-roam-directory))
         (file (expand-file-name
                (format-time-string "%Y-%m-%d.org" (current-time)) directory))
         (buffer (get-file-buffer file)))
    (make-directory directory t)
    (if (or buffer (file-exists-p file))
        (switch-to-buffer (or buffer (find-file-noselect file)))
      (org-roam-dailies-goto-today "d")
      (save-buffer)
      (goto-char (point-max)))))

(defun my/notes-copy-subtree-to-today ()
  "Copy the Org subtree at point to the end of today's daily note.
Promote its root to level one, retaining its contents and child structure.
Save the destination, including any existing unsaved writing, and show the
pasted entry in this window.  Never modify or save the source, or change
the kill ring.  Refuse ID-bearing subtrees rather than duplicate Org IDs."
  (interactive)
  (unless (derived-mode-p 'org-mode)
    (user-error "Run this command from an Org heading or its body"))
  (let* ((source (current-buffer))
         (subtree
          (save-excursion
            (save-restriction
              (widen)
              (org-back-to-heading t)
              (let ((begin (point)))
                (org-end-of-subtree t t)
                (narrow-to-region begin (point))
                (when (org-element-map (org-element-parse-buffer) 'node-property
                        (lambda (property)
                          (equal (org-element-property :key property) "ID"))
                        nil t)
                  (user-error "This subtree has Org IDs; copying would duplicate them"))
                (buffer-substring-no-properties (point-min) (point-max))))))
         (destination
          (save-window-excursion
            (let ((pop-up-frames nil)
                  (display-buffer-overriding-action '(display-buffer-same-window)))
              (my/notes--goto-today)
              (current-buffer))))
         position)
    (when (eq (or (buffer-base-buffer source) source)
              (or (buffer-base-buffer destination) destination))
      (user-error "Already in today's note; nothing was copied"))
    (with-current-buffer destination
      (when (buffer-narrowed-p)
        (user-error "Widen today's note before copying into it"))
      (barf-if-buffer-read-only)
      (goto-char (point-max))
      (atomic-change-group
        (unless (bolp) (insert "\n"))
        (unless (save-excursion (forward-line -1) (looking-at-p "[ \t]*$"))
          (insert "\n"))
        (org-paste-subtree 1 subtree))
      (setq position (point)))
    ;; Show the copy even if saving fails; the source is still untouched.
    (pop-to-buffer-same-window destination)
    (goto-char position)
    (org-fold-show-context 'lineage)
    (org-fold-show-entry)
    (save-excursion (save-buffer))
    (message "Copied subtree to today's note and saved it; source unchanged")))

(defun my/notes-open-today ()
  "Open today's note exclusively in the dedicated notes frame.
Called by the Hyprland workspace launcher.  Restore the previously selected
Emacs frame and window; Hyprland handles showing and focusing the workspace."
  (interactive)
  (with-selected-frame (my/notes--frame)
    (let ((pop-up-frames nil)
          (display-buffer-overriding-action '(display-buffer-same-window)))
      (select-window (frame-first-window))
      (delete-other-windows)
      (my/notes--goto-today)))
  nil)

(provide 'notes)
;;; notes.el ends here
