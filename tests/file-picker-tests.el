;;; file-picker-tests.el --- Fork selection tests -*- lexical-binding: t; -*-

(require 'ert)
(require 'cl-lib)
(require 'package-vc)
(require 'use-package)

(defconst file-picker-test-module
  (expand-file-name "../modules/file-picker.el"
                    (file-name-directory (or load-file-name buffer-file-name))))

(defvar file-picker-test-origin)

(defun file-picker-test-bootstrap (already-installed)
  (let* ((root (make-temp-file "file-picker-bootstrap-" t))
         (archive (expand-file-name "archive" root))
         (checkout (expand-file-name "checkout" root))
         (descriptor (package-desc-create :name 'filechooser :kind 'vc
                                          :version '(0 3 0) :dir checkout))
         (installed already-installed)
         (load-path (cons archive load-path))
         installation)
    (unwind-protect
        (progn
          (make-directory archive)
          (make-directory checkout)
          (dolist (entry `((,archive . archive) (,checkout . checkout)))
            (with-temp-file (expand-file-name "filechooser.el" (car entry))
              (insert (format ";;; -*- lexical-binding: t; -*-\n(defconst file-picker-test-origin '%s)\n(provide 'filechooser)\n"
                              (cdr entry)))))
          (cl-letf (((symbol-function 'package-get-descriptor)
                     (lambda (&rest _) (and installed descriptor)))
                    ((symbol-function 'package-vc-install)
                     (lambda (spec revision &rest _)
                       (setq installed t installation (list spec revision)))))
            (load file-picker-test-module nil t)
            (require 'filechooser)
            (should (eq file-picker-test-origin 'checkout))
            (should (equal (car load-path) checkout))
            (if already-installed
                (should-not installation)
              (should (equal installation
                             '((filechooser :url "https://github.com/nairadithya/filechooser"
                                            :branch "master")
                               "9ffef8e204695d493fb180c072745258672bb0ab"))))))
      (when (featurep 'filechooser) (unload-feature 'filechooser t))
      (delete-directory root t))))

(ert-deftest file-picker-prefers-installed-fork-over-archive ()
  (file-picker-test-bootstrap t))

(ert-deftest file-picker-installs-pinned-fork-when-only-archive-is-present ()
  (file-picker-test-bootstrap nil))
