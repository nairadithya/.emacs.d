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
  (project-switch-project org-notes-directory))

(defun util-find-file-in-emacs-dir ()
  (interactive)
  (project-switch-project user-emacs-directory)
  )

(defun util-reload-config ()
  (interactive)
  (load-file (expand-file-name (concat user-emacs-directory "init.el"))))



(defun util-yay-update ()
  (interactive)
  (async-shell-command
   "yay -Syu --noconfirm --diffmenu=false --cleanmenu=false --editmenu=false"
   "*Yay Update*"))

(provide 'utils)
