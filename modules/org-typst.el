;;; org-typst.el --- Typst math previews throughout Org -*- lexical-binding: t; -*-

(require 'org)
(require 'use-package)

(defgroup my/org-typst nil
  "Typst equation previews in Org buffers."
  :group 'org)

(defcustom my/org-typst-cache-directory
  (expand-file-name "typst-overlays/"
                    (if (boundp 'my/emacs-cache-dir)
                        my/emacs-cache-dir
                      "~/.cache/emacs/"))
  "Root for generated equation SVGs, outside note and project directories."
  :type 'directory)

(use-package typst-overlay
  :ensure t
  ;; Keep the version tested in the flow-matching trial reproducible.
  :vc (:url "https://github.com/hesampakdaman/typst-overlay"
       :rev "5f688e903709ca7adda3e81b76cc8abc6e9c4ada")
  :demand t
  :custom
  (typst-overlay-scale 0.8)
  )

(defun my/org-typst-available-p ()
  "Whether this frame and installation can display Typst previews."
  (and (display-graphic-p)
       (image-type-available-p 'svg)
       (executable-find "typst")
       (treesit-language-available-p 'typst)))

(defun my/org-typst--cache-directory ()
  "Return a cache directory for the current document's source directory.
Separate directories keep relative Typst imports from sharing artifacts
across unrelated projects.  No generated SVGs are written beside notes."
  (file-name-as-directory
   (expand-file-name
    (secure-hash 'sha256
                 (expand-file-name
                  (if buffer-file-name
                      (file-name-directory buffer-file-name)
                    default-directory)))
    my/org-typst-cache-directory)))

(defun my/org-typst-setup ()
  "Enable buffer-local Typst previews and refresh on save in Org.
Skip terminal frames or installations missing preview prerequisites.
Existing Org buffers are not scanned when this module is loaded."
  (when (and (derived-mode-p 'org-mode) (my/org-typst-available-p))
    (let ((cache (my/org-typst--cache-directory)))
      ;; Also handles promoting a scratch preview to a saved document.
      (when (and typst-overlay-mode
                 (not (equal typst-overlay-cache-dir-name cache)))
        (typst-overlay-mode -1))
      (setq-local typst-overlay-cache-dir-name cache)
      (unless typst-overlay-mode
        (typst-overlay-mode 1)))
    (flymake-mode 1)
    (add-hook 'after-save-hook #'typst-overlay-save-refresh nil t)))

(defun my/org-typst-refresh ()
  "Refresh Typst equations, enabling previews in this Org buffer if needed."
  (interactive)
  (unless (derived-mode-p 'org-mode)
    (user-error "Typst Org previews require an Org buffer"))
  (if typst-overlay-mode
      (typst-overlay-refresh)
    (my/org-typst-setup)
    (unless typst-overlay-mode
      (user-error "Typst previews need a graphical frame, SVG support, Typst, and its tree-sitter grammar"))))

(add-hook 'org-mode-hook #'my/org-typst-setup)
(define-key org-mode-map (kbd "C-c C-x C-l") #'my/org-typst-refresh)

(provide 'org-typst)
;;; org-typst.el ends here
