;;; file-picker.el --- Emacs-side portal file picker -*- lexical-binding: t; -*-

;; Desktop portal registration/routing is deliberately configured separately.
;; Do not restart xdg-desktop-portal as a side effect of loading this module.
(use-package server
  :ensure nil
  :unless noninteractive
  :config
  (unless (server-running-p)
    (server-start)))

(use-package filechooser
  :ensure t
  :commands (filechooser-start filechooser-with-dired)
  :custom
  ;; This interface is for multiple files; keep the minibuffer for single
  ;; files and Save As, which must also allow filenames that do not exist.
  (filechooser-choose-files #'filechooser-with-dired)
  (filechooser-use-popup-frame t)
  ;; Upstream enables the Directories filter by default, hiding regular files.
  ;; Keep it available via C-f, but start without a user-defined filter.
  (filechooser-filters '(("Directories" filechooser-file-directory-p)))
  (filechooser-save-existing-files 'yes-or-no-p))

(defun my/file-picker-test ()
  "Try the Dired picker locally, without a desktop portal request.
Mark files with `m', accept with C-c C-c, or cancel with C-c C-k.
Display and return the selection without opening or modifying the files."
  (interactive)
  (require 'filechooser)
  (let ((files (filechooser-with-dired "Select files: " default-directory)))
    (message "Selected files: %S" files)
    files))

(provide 'file-picker)
;;; file-picker.el ends here
