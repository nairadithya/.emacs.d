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
  :ensure nil
  :commands (filechooser-start filechooser-with-dired)
  :init
  (require 'package-vc)
  (let ((package (package-get-descriptor 'filechooser 'installed #'package-vc-p)))
    (unless package
      (package-vc-install
       '(filechooser :url "https://github.com/nairadithya/filechooser"
                     :branch "master")
       "9ffef8e204695d493fb180c072745258672bb0ab")
      (setq package (package-get-descriptor 'filechooser 'installed #'package-vc-p)))
    (add-to-list 'load-path (package-desc-dir package)))
  :custom
  ;; This interface is for multiple files; keep the minibuffer for single
  ;; files and Save As, which must also allow filenames that do not exist.
  (filechooser-choose-files #'filechooser-with-dired)
  (filechooser-use-popup-frame t)
  (filechooser-filters '(("Directories" filechooser-file-directory-p)))
  (filechooser-save-existing-files 'yes-or-no-p))

(defun my/file-picker-test ()
  "Try the Dired picker locally, without a desktop portal request.
RET enters directories or accepts files.  Mark multiple files with `m'.
C-c C-c accepts the marked files or file at point; C-c C-k cancels.
Display and return the selection without opening or modifying the files."
  (interactive)
  (require 'filechooser)
  (let ((files (filechooser-with-dired "Select files: " default-directory)))
    (message "Selected files: %S" files)
    files))

(provide 'file-picker)
;;; file-picker.el ends here
