;; -*- lexical-binding: t; -*-

(setq
 website-directory (expand-file-name "~/projects/website/")
 posts-directory "src/content/blog/"
 )

(defun util-find-blog-post ()
  (interactive)
  (let ((default-directory (concat website-directory posts-directory)))
    (call-interactively #'find-file)))

(setq org-notes-directory (expand-file-name "~/notes/"))

(defun util-find-notes ()
  (interactive)
  (consult-find org-notes-directory)
  )

(defun util-find-file-in-emacs-dir ()
  (interactive)
  (project-switch-project user-emacs-directory)
  )

(defun util-reload-module (name)
  "Reload the configuration module NAME, even if already provided.
Select a module explicitly rather than rerunning all startup side effects.
Modules should use named hooks and advice to remain safe to reload."
  (interactive
   (list (completing-read
          "Reload module: "
          (directory-files (expand-file-name "modules/" user-emacs-directory)
                           nil "\\.el\\'")
          nil t)))
  (let* ((directory (expand-file-name "modules/" user-emacs-directory))
         (file (expand-file-name name directory)))
    (unless (and (equal (file-name-directory file) directory)
                 (string-suffix-p ".el" file)
                 (file-regular-p file))
      (user-error "Not a configuration module: %s" name))
    (load-file file)))

;; Keep the old command available, but make its scope explicit.
(defalias 'util-reload-config #'util-reload-module)



(defun util-yay-update ()
  (interactive)
  (async-shell-command
   "yay -Syu --noconfirm --diffmenu=false --cleanmenu=false --editmenu=false"
   "*Yay Update*"))

(provide 'utils)
