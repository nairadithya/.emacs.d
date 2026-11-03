;;; notes-publish.el --- Deliberate Org-to-Astro export -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'json)
(require 'org-element)
(require 'ox-md)
(require 'subr-x)

(declare-function org-roam-db-query "org-roam-db")
(declare-function org-roam-node-file "org-roam-node")
(declare-function org-roam-node-from-id "org-roam-node")
(declare-function org-roam-node-level "org-roam-node")
(declare-function org-roam-node-title "org-roam-node")
(declare-function typst-overlay--analyze-org "typst-overlay")
(declare-function typst-overlay-analysis-math-nodes "typst-overlay")
(declare-function typst-overlay-math-node-beg "typst-overlay")
(declare-function typst-overlay-math-node-end "typst-overlay")
(declare-function typst-overlay-math-node-text "typst-overlay")

(defgroup my/notes-publish nil
  "Manual publication of Org-roam notes."
  :group 'org)

(defcustom my/notes-publish-cv-directory
  (expand-file-name "~/projects/cv/src/content/notes/")
  "Destination for notes explicitly marked PUBLISH_TO: cv."
  :type 'directory)

(defconst my/notes-publish--slug-regexp
  "\\`[a-z0-9]+\\(?:-[a-z0-9]+\\)*\\'")

(defconst my/notes-publish--kinds
  '("literature" "concept" "experiment" "tbr"))

(defconst my/notes-publish--fields
  '("TITLE" "DESCRIPTION" "PUBLISH_TO" "PUBLISH_SLUG" "PUBLISH_KIND"
    "PUBLISH_TAGS" "PUBLISH_TOC"))

(defun my/notes-publish--default-slug (file)
  "Derive a default publication slug from FILE's base name."
  (when file
    (let* ((base (downcase (file-name-base file)))
           (stripped (replace-regexp-in-string "\\`[0-9]\\{14\\}-" "" base)))
      (replace-regexp-in-string "_" "-" stripped))))

(defun my/notes-publish--file-source (file)
  "Return FILE's text, preferring an open buffer if one is visiting it."
  (if-let* ((buffer (find-buffer-visiting file)))
      (with-current-buffer buffer
        (save-restriction
          (widen)
          (buffer-substring-no-properties (point-min) (point-max))))
    (with-temp-buffer
      (insert-file-contents file)
      (buffer-string))))

(defun my/notes-publish--metadata ()
  "Read explicit keywords without following setup files or includes.
Call before enabling Org mode in the temporary export buffer."
  (let ((major-mode 'org-mode)
        (org-element-use-cache nil)
        fields)
    (org-element-map (org-element-parse-buffer) '(keyword macro citation babel-call)
      (lambda (element)
        (unless (eq (org-element-type element) 'keyword)
          (user-error "Macros, citations and Babel calls are not supported by this exporter yet"))
        (let ((key (org-element-property :key element))
              (value (string-trim (org-element-property :value element))))
          (when (member key '("SETUPFILE" "INCLUDE" "MACRO" "BIND" "CALL"
                              "BIBLIOGRAPHY" "OPTIONS" "SELECT_TAGS" "EXCLUDE_TAGS"))
            (user-error "%s is not supported by this exporter yet" key))
          (when (and (string-prefix-p "PUBLISH_" key)
                     (not (member key my/notes-publish--fields)))
            (user-error "Unknown publication keyword: %s" key))
          (when (member key my/notes-publish--fields)
            (when (assoc key fields)
              (user-error "Use only one #+%s keyword" key))
            (push (cons key value) fields)))))
    fields))

(defun my/notes-publish--frontmatter (fields &optional file)
  "Validate FIELDS and return (SLUG . YAML-FRONTMATTER)."
  (let* ((title (alist-get "TITLE" fields nil nil #'equal))
         (target (alist-get "PUBLISH_TO" fields nil nil #'equal))
         (slug (or (alist-get "PUBLISH_SLUG" fields nil nil #'equal)
                   (my/notes-publish--default-slug file)))
         (kind (alist-get "PUBLISH_KIND" fields nil nil #'equal))
         (raw-desc (alist-get "DESCRIPTION" fields nil nil #'equal))
         (description (and raw-desc (not (string-empty-p raw-desc)) raw-desc))
         (raw-tags (alist-get "PUBLISH_TAGS" fields nil nil #'equal))
         (tags (and raw-tags (split-string raw-tags)))
         (toc (alist-get "PUBLISH_TOC" fields nil nil #'equal)))
    (unless (equal target "cv")
      (user-error "Set #+publish_to: cv to explicitly select this note for export"))
    (unless (and title (not (string-empty-p title)))
      (user-error "An explicit #+title is required"))
    (unless (and slug (string-match-p my/notes-publish--slug-regexp slug))
      (user-error "PUBLISH_SLUG must use lowercase words or numbers separated by hyphens"))
    (unless (member kind my/notes-publish--kinds)
      (user-error "PUBLISH_KIND must be literature, concept, experiment or tbr"))
    (when (and toc (not (member toc '("true" "false"))))
      (user-error "PUBLISH_TOC must be true or false"))
    (cons slug
          (concat "---\n"
                  (mapconcat
                   (lambda (entry)
                     (format "%s: %s\n" (car entry) (json-serialize (cdr entry))))
                   (delq nil (list (cons "title" title)
                                   (cons "kind" kind)
                                   (and description (cons "description" description))
                                   (and tags (cons "tags" (vconcat tags)))))
                   "")
                  (if toc (concat "toc: " toc "\n") "")
                  "---\n\n"))))

(defun my/notes-publish--protect-math ()
  "Replace Typst spans with opaque tokens; return their Markdown forms.
Reuse the pinned preview package's Org-aware parser so previews and export
agree about math boundaries, nested dollars and literal code."
  (require 'typst-overlay)
  (unless (treesit-language-available-p 'typst)
    (user-error "Export requires the Typst tree-sitter grammar used by previews"))
  (let* ((nodes (typst-overlay-analysis-math-nodes (typst-overlay--analyze-org)))
         (nonce (make-temp-name "CVORGMATH"))
         replacements)
    (dolist (node (reverse nodes))
      (let* ((inner (substring (typst-overlay-math-node-text node) 1 -1))
             (display (and (string-match-p "\\`[ \t\r\n]" inner)
                           (string-match-p "[ \t\r\n]\\'" inner)))
             (markdown (if display
                           (concat "$$\n" (string-trim inner) "\n$$")
                         (concat "$" inner "$")))
             (token (format "%sX%dEND" nonce (length replacements))))
        (goto-char (typst-overlay-math-node-beg node))
        (delete-region (point) (typst-overlay-math-node-end node))
        (insert token)
        (push (cons token markdown) replacements)))
    replacements))

(defun my/notes-publish--node-target (node)
  "Return (:file FILE :slug SLUG :title TITLE) if NODE is a file-level cv note.
Return nil when NODE is missing, a heading node, or does not set PUBLISH_TO.
Signal an error if NODE sets PUBLISH_TO but has invalid cv metadata."
  (let ((file (and node (org-roam-node-file node))))
    (when (and file (zerop (org-roam-node-level node)) (file-exists-p file))
      (with-temp-buffer
        (insert (my/notes-publish--file-source file))
        (let* ((major-mode 'org-mode)
               (org-element-use-cache nil)
               (public (org-element-map (org-element-parse-buffer) 'keyword
                         (lambda (keyword)
                           (and (equal (org-element-property :key keyword) "PUBLISH_TO")
                                (equal (string-trim (org-element-property :value keyword)) "cv")))
                         nil t)))
          (when public
            (let ((fields (my/notes-publish--metadata)))
            (condition-case err
                (let ((slug-and-fm (my/notes-publish--frontmatter fields file)))
                  (list :file (file-truename file)
                        :slug (car slug-and-fm)
                        :title (alist-get "TITLE" fields nil nil #'equal)))
              (error
               (user-error "In linked note %s: %s"
                           (file-name-nondirectory file)
                           (error-message-string err)))))))))))

(defun my/notes-publish--roam-target (title)
  "Resolve a roam:TITLE link to a unique published cv note, or nil."
  (require 'org-roam)
  (let* ((rows (org-roam-db-query
                [:select [id] :from nodes
                 :where (and (= level 0) (= title $s1))
                 :collate NOCASE
                 :union
                 :select [nodes:id] :from aliases
                 :left-join nodes :on (= aliases:node-id nodes:id)
                 :where (and (= nodes:level 0) (= aliases:alias $s1))
                 :collate NOCASE]
                title))
         (targets (delq nil (mapcar (lambda (row)
                                      (my/notes-publish--node-target
                                       (org-roam-node-from-id (car row))))
                                    rows))))
    (when (> (length targets) 1)
      (user-error "Multiple published cv notes match roam:%s" title))
    (car targets)))

(defun my/notes-publish-follow-cv-link (target _argument)
  "Inspect an explicit public-site TARGET without creating a note."
  (unless (string-match-p my/notes-publish--slug-regexp target)
    (user-error "Invalid public-site target"))
  (let* ((stem (expand-file-name target my/notes-publish-cv-directory))
         (file (cl-find-if #'file-exists-p (list (concat stem ".md") (concat stem ".mdx")))))
    (unless file (user-error "This public-site target does not exist yet"))
    (find-file-read-only file)))

(org-link-set-parameters "cv" :follow #'my/notes-publish-follow-cv-link)

(defun my/notes-publish--protect-site-links ()
  "Resolve ID, roam, and cv links; return (:replacements ALIST :files FILES).
Published targets become wiki links and are queued for DFS export.
Unpublished or non-existent ID/roam targets become plain text."
  (require 'org-roam)
  (let ((nonce (make-temp-name "CVORGLINK"))
        replacements regions linked-files)
    (org-element-map (org-element-parse-buffer) 'link
      (lambda (link)
        (let ((type (org-element-property :type link))
              (path (org-element-property :path link)))
          (when (member type '("id" "roam" "cv"))
            (let* ((contents (org-element-contents link))
                   (explicit-label
                    (when contents
                      (unless (cl-every #'stringp contents)
                        (user-error "Public note link labels must be plain text"))
                      (apply #'concat contents)))
                   (node (and (equal type "id") (org-roam-node-from-id path)))
                   (target
                    (pcase type
                      ("id" (my/notes-publish--node-target node))
                      ("roam" (my/notes-publish--roam-target path))
                      ("cv"
                       (unless (string-match-p my/notes-publish--slug-regexp path)
                         (user-error "Invalid public-site target: %s" path))
                       (list :slug path :title path))))
                   (label (or explicit-label
                              (plist-get target :title)
                              (and node (org-roam-node-title node))
                              path))
                   (markdown
                    (if target
                        (progn
                          (when (string-match-p "[][|\r\n]" label)
                            (user-error "Public note link label cannot contain brackets, pipes or newlines"))
                          (when-let* ((linked-file (plist-get target :file)))
                            (cl-pushnew linked-file linked-files :test #'equal))
                          (format "[[%s|%s]]" (plist-get target :slug) label))
                      (replace-regexp-in-string
                       "[[:punct:]]" (lambda (character) (concat "\\\\" character))
                       label t t)))
                   (token (format "%sX%dEND" nonce (length replacements))))
              (push (cons token markdown) replacements)
              (push (list (org-element-property :begin link)
                          (- (org-element-property :end link)
                             (org-element-property :post-blank link))
                          token)
                    regions))))))
    (dolist (region regions)
      (goto-char (car region))
      (delete-region (point) (cadr region))
      (insert (caddr region)))
    (list :replacements replacements
          :files (nreverse linked-files))))

(defun my/notes-publish--check-link (link)
  "Reject remaining LINK unless it is external; site links are protected."
  (unless (member (org-element-property :type link) '("http" "https" "mailto"))
    (user-error "File, local-heading and unsupported links cannot be exported yet")))

(defun my/notes-publish--link (link description info)
  "Export an external LINK after checking its type."
  (my/notes-publish--check-link link)
  (org-md-link link description info))

(defun my/notes-publish--fence (code &optional language)
  "Wrap CODE in a Markdown fenced code block with optional LANGUAGE."
  (let ((body (string-trim-right (or code "") "\n+"))
        (ticks "```"))
    (while (string-match-p (regexp-quote ticks) body)
      (setq ticks (concat ticks "`")))
    (concat ticks (or language "") "\n" body "\n" ticks)))

(defun my/notes-publish--src-block (block _contents info)
  "Export SRC-BLOCK as a fenced Markdown code block."
  (my/notes-publish--fence
   (org-export-format-code-default block info)
   (org-element-property :language block)))

(defun my/notes-publish--example-block (block _contents info)
  "Export EXAMPLE-BLOCK as a fenced Markdown code block."
  (my/notes-publish--fence (org-export-format-code-default block info)))

(defun my/notes-publish--fixed-width (block _contents _info)
  "Export FIXED-WIDTH (such as Babel scalar results) as a fenced block."
  (my/notes-publish--fence (org-element-property :value block)))

(org-export-define-derived-backend 'my-notes-markdown 'md
  :translate-alist '((link . my/notes-publish--link)
                     (src-block . my/notes-publish--src-block)
                     (example-block . my/notes-publish--example-block)
                     (fixed-width . my/notes-publish--fixed-width)))

(defun my/notes-publish--render-source (source &optional file)
  "Render Org SOURCE string from FILE.
Return (:file FILE :slug SLUG :content MARKDOWN :files LINKED-FILES)."
  (with-temp-buffer
    (insert source)
    (let* ((fields (my/notes-publish--metadata))
           (slug-and-fm (my/notes-publish--frontmatter fields file))
           (org-mode-hook nil)
           (org-inhibit-startup t)
           (org-export-use-babel nil)
           (org-babel-default-header-args
            (cons '(:exports . "both") org-babel-default-header-args))
           (org-export-replace-macros nil)
           (org-export-allow-bind-keywords nil)
           (org-export-before-processing-functions nil)
           (org-export-before-parsing-functions nil))
      (org-mode)
      (let* ((math (my/notes-publish--protect-math))
             (links (my/notes-publish--protect-site-links))
             (replacements (append math (plist-get links :replacements))))
        (org-element-map (org-element-parse-buffer) 'link
          #'my/notes-publish--check-link)
        (let ((body (org-export-as
                     'my-notes-markdown nil nil t
                     '(:with-toc nil :with-title nil :with-author nil
                       :with-date nil :with-email nil :section-numbers nil
                       :with-tags nil :with-todo-keywords nil :with-priority nil
                       :with-properties nil :with-drawers nil :with-planning nil
                       :with-clocks nil :with-sub-superscript nil
                       :with-smart-quotes nil :with-special-strings nil
                       :with-cite-processors nil :select-tags nil
                       :md-headline-style atx))))
          (dolist (entry replacements)
            (setq body (replace-regexp-in-string
                        (regexp-quote (car entry)) (cdr entry) body t t)))
          (list :file file
                :slug (car slug-and-fm)
                :content (concat (cdr slug-and-fm) (string-trim body) "\n")
                :files (plist-get links :files)))))))

(defun my/notes-publish--render ()
  "Render only the current Org buffer."
  (unless (derived-mode-p 'org-mode)
    (user-error "Run this command from the Org document you want to export"))
  (my/notes-publish--render-source
   (save-restriction
     (widen)
     (buffer-substring-no-properties (point-min) (point-max)))
   (and buffer-file-name (file-truename buffer-file-name))))

(defun my/notes-publish--render-graph ()
  "Render the current Org buffer and all reachable published cv notes (DFS)."
  (unless (derived-mode-p 'org-mode)
    (user-error "Run this command from the Org document you want to export"))
  (let ((visited (make-hash-table :test #'equal))
        (slugs (make-hash-table :test #'equal))
        documents)
    (cl-labels
        ((record-doc (doc source-id)
           (let ((slug (plist-get doc :slug)))
             (if-let* ((other (gethash slug slugs)))
                 (unless (equal other source-id)
                   (user-error "Duplicate publication slug %s across %s and %s"
                               slug other source-id))
               (puthash slug source-id slugs))
             (push doc documents)
             (dolist (linked-file (plist-get doc :files))
               (visit-file linked-file))))
         (visit-file (file)
           (let ((truename (file-truename file)))
             (unless (gethash truename visited)
               (puthash truename t visited)
               (record-doc
                (my/notes-publish--render-source
                 (my/notes-publish--file-source truename) truename)
                truename)))))
      (if buffer-file-name
          (visit-file buffer-file-name)
        (record-doc (my/notes-publish--render) "<buffer>")))
    (nreverse documents)))

(defun my/notes-publish--check-destination (file)
  "Ensure FILE can be safely written."
  (when (or (file-symlink-p file)
            (let ((buffer (get-file-buffer file)))
              (and buffer (buffer-modified-p buffer))))
    (user-error "Destination %s is a symlink or has unsaved edits; export stopped"
                (file-name-nondirectory file))))

(defun my/notes-publish--write (document file &optional overwrite)
  "Write DOCUMENT atomically to FILE, replacing it only if OVERWRITE."
  (my/notes-publish--check-destination file)
  (let ((temporary (make-temp-file
                    (expand-file-name ".org-export-" (file-name-directory file))))
        (coding-system-for-write 'utf-8-unix))
    (unwind-protect
        (progn
          (write-region (plist-get document :content) nil temporary nil 'silent)
          (rename-file temporary file overwrite))
      (when (file-exists-p temporary) (delete-file temporary))))
  file)

(defun my/notes-publish-preview ()
  "Export the current Org document to a temporary Markdown file.
The website is untouched.  Return the staged filename."
  (interactive)
  (let* ((document (my/notes-publish--render))
         (directory (make-temp-file "cv-org-preview-" t))
         (file (expand-file-name (concat (plist-get document :slug) ".md") directory)))
    (my/notes-publish--write document file)
    (when (called-interactively-p 'interactive)
      (pop-to-buffer-same-window (find-file-noselect file))
      (read-only-mode 1))
    (message "Staged Org export: %s (website unchanged)" file)
    file))

(defun my/notes-publish-export ()
  "Export the current Org document and linked cv notes (DFS) to the CV site.
This writes local source files only; it does not build, commit or deploy."
  (interactive)
  (unless (file-directory-p my/notes-publish-cv-directory)
    (user-error "The configured CV notes directory does not exist"))
  (let ((documents (my/notes-publish--render-graph))
        targets existing)
    (dolist (doc documents)
      (let* ((slug (plist-get doc :slug))
             (stem (expand-file-name slug my/notes-publish-cv-directory))
             (file (concat stem ".md")))
        (when (file-exists-p (concat stem ".mdx"))
          (user-error "An MDX note already uses slug %s; export stopped" slug))
        (my/notes-publish--check-destination file)
        (when (file-exists-p file)
          (push slug existing))
        (push (cons doc file) targets)))
    (setq targets (nreverse targets)
          existing (nreverse existing))
    (unless (yes-or-no-p
             (format "Export %d notes (%s); replace %d existing files? "
                     (length targets)
                     (mapconcat (lambda (pair) (plist-get (car pair) :slug))
                                targets ", ")
                     (length existing)))
      (user-error "Export cancelled; website unchanged"))
    (dolist (pair targets)
      (let ((doc (car pair))
            (file (cdr pair)))
        (my/notes-publish--write doc file t)
        (when-let* ((buffer (get-file-buffer file)))
          (with-current-buffer buffer (revert-buffer t t)))))
    (let ((slugs (mapcar (lambda (pair) (plist-get (car pair) :slug)) targets)))
      (message "Exported %s; no commit or deployment performed"
               (string-join slugs ", "))
      (mapcar #'cdr targets))))

(provide 'notes-publish)
;;; notes-publish.el ends here
