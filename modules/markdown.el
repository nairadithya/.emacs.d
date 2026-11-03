;; -*- lexical-binding: t; -*-
(defun my/markdown-mode-setup ()
  (visual-line-mode 1)
  (variable-pitch-mode 1)
  (visual-fill-column-mode 1))

(use-package markdown-mode
  :ensure t
  :mode (("\\.md\\'" . markdown-mode)
	 ("\\.mdx\\'" . markdown-mode)
	 ("README\\.md\\'" . gfm-mode))
  :bind (:map markdown-mode-map
              ("C-c C-e" . markdown-do)
	      ("C-c C-o" . markdown-follow-thing-at-point))
  :hook (markdown-mode . my/markdown-mode-setup)
  :custom
  (markdown-command "multimarkdown"))


(provide 'markdown)
