;;; atlas-theme.el --- Atlas-inspired Modus theme -*- lexical-binding: t; -*-

;;; Commentary:
;; A dark theme inspired by the Atlas systems programming club.

;;; Code:

(require-theme 'modus-themes)

(defvar atlas-palette
  '((bg-main "#121212")
    (fg-main "#ffffff")
    (bg-dim "#1c1c1c")
    (fg-dim "#b0b0b0")
    (bg-hl-line "#1e1e1e")
    (bg-region "#2a1500")
    (fg-region unspecified)
    (bg-mode-line-active "#2a2a2a")
    (fg-mode-line-active "#ffffff")
    (border-mode-line-active "#2a2a2a")
    (bg-mode-line-inactive "#1c1c1c")
    (fg-mode-line-inactive "#b0b0b0")
    (border-mode-line-inactive "#1c1c1c")
    (cursor "#ff6507")
    (fringe bg-main)
    (bg-line-number-inactive bg-main)
    (bg-line-number-active bg-main)
    (fg-line-number-inactive fg-dim)
    (fg-line-number-active fg-main)
    (builtin fg-dim)
    (comment fg-dim)
    (docstring fg-dim)
    (constant "#ff9955")
    (fnname fg-main)
    (fnname-call fg-main)
    (keyword "#ff9955")
    (string fg-dim)
    (type "#c0c0c0")
    (variable fg-main)
    (variable-use fg-main)
    (fg-prompt "#ff9955")
    (fg-link "#ff9955")
    (underline-link "#ff9955")
    (fg-heading-1 "#ff9955")
    (fg-heading-2 "#c0c0c0")
    (fg-heading-3 fg-dim)
    (fg-heading-4 "#ff9955"))
  "Palette entries for the Atlas theme.")

(defcustom atlas-palette-overrides nil
  "Palette overrides for the Atlas theme."
  :type '(repeat (list symbol (choice symbol string)))
  :group 'modus-themes)

(modus-themes-theme
 'atlas
 'atlas-themes
 "An Atlas-inspired dark Modus derivative."
 'dark
 'modus-vivendi-palette
 'atlas-palette
 'atlas-palette-overrides)

;;; atlas-theme.el ends here
