#import "report.typ": *
#show: report.with(title: [Emacs configs, condensed: patterns and the upgrades that matter for this setup], date: datetime.today())

= Question

Which patterns recur across the Emacs configurations people copy most, and which packages or workflows would change daily work in `~/.emacs.d`, as opposed to polishing it?

The daily work, as read from the config and `~/.claude/CLAUDE.md`, is:
- Python ML experiments run on `mosaic-gpu` over SSH, with `systemd-run` units, `rsync`, and `journalctl`.
- Experiment reports and design docs in Typst.
- Org-roam notes with a dailies frame and an Astro publishing pipeline.
- Rust, OCaml, Haskell, and Astro side projects.
- Coding agents (pi through `agent-shell`, Claude Code, Codex).

= Method

Three research passes ran in parallel on 2026-12-06:
+ A survey of 13 public configs: Prot's dotfiles, karthink, minimal-emacs.d, emacs-bedrock, emacs-solo, xenodium's dotsies, Doom, tecosaur, purcell, Crafted Emacs, daviwil, MinEmacs, and bbatsov.
+ A survey of notes, research, and writing packages.
+ A survey of development, remote, and AI packages.

Package status (last push, archive) comes from the GitHub and Codeberg APIs and the live MELPA, GNU ELPA, and NonGNU ELPA indexes. Emacs 31 claims were checked against `/usr/share/emacs/31.1/etc/NEWS` and `EGLOT-NEWS` on this machine. Arch availability comes from `pacman -Si`. The rankings are judgement, not measurement.

= Where the config stands

The base is already what the surveyed configs converge on. It loads topic modules from a thin `init.el`, uses the Minad completion stack (Vertico, Orderless, Marginalia, Consult, Embark, Corfu, Cape), and uses Eglot, project.el, Tempel, and Jinx. More polish on this base gives small returns.

The large returns are in gaps where the main work has no tooling at all:

#figure(
  booktab(
    columns: 3, align: (left, left, left),
    header: ([Work], [What exists], [What is missing]),
    [Python ML code], [`basedpyright`, `ty`, `ruff` in `~/.local/bin`], [No Eglot hook, no `python-ts-mode`, no formatter],
    [Typst reports], [`typst-ts-mode`, `typst-overlay`], [No language server, no live preview, no citation insert],
    [GPU host], [Manual SSH, `rsync`, `journalctl`], [No Tramp setup, no notification when a run ends],
    [Literature], [Citar on one project `.bib`; `zotero-bin` installed], [Zotero not connected to Emacs; no paper notes],
    [Org display], [`org-bullets` (unmaintained since 2020)], [No reveal of hidden emphasis markers],
    [Windows], [`winner-mode`], [No `display-buffer-alist` rules for agent, compile, and help buffers],
  ),
  caption: [Gaps between the daily work and the config.],
) <tab:gaps>

= Patterns across the surveyed configs

The configs disagree on taste but agree on structure. @tab:patterns lists the patterns that appear in at least three of them, and whether `~/.emacs.d` follows each one.

#figure(
  booktab(
    columns: 3, align: (left, left, left),
    header: ([Pattern], [Seen in], [Here]),
    [Thin `init.el` that requires topic modules in order], [purcell, karthink, Prot, xenodium, emacs-solo, MinEmacs], [Yes],
    [Built-ins first, packages only to fill gaps], [Bedrock, emacs-solo, Crafted, minimal-emacs.d], [Partly],
    [Startup work in `early-init.el`], [minimal-emacs.d, Prot, xenodium, purcell], [No `early-init.el`],
    [Minad completion stack], [Prot, karthink, Bedrock, purcell, Doom], [Yes],
    [`display-buffer-alist` as window policy], [Prot, karthink, emacs-solo, Doom], [No],
    [Workspaces from `tab-bar` and frames], [Prot, karthink, emacs-solo, Crafted], [Notes frame only],
    [project.el as the hub, with custom switch commands], [karthink, emacs-solo, Bedrock, Prot], [Default only],
    [Tree-sitter by mode remap; Eglot per language], [Bedrock, emacs-solo, purcell], [Manual grammar list],
    [Several language servers per buffer through `rass`], [emacs-solo], [No],
    [Writing and LLM tools as their own modules], [Prot, karthink, xenodium, emacs-solo, Doom], [Yes],
  ),
  caption: [Recurring patterns and whether this config follows them.],
) <tab:patterns>

Four of these patterns are worth acting on.

*Built-ins have replaced several packages in Emacs 30 and 31.* Bedrock and emacs-solo both require Emacs 31.1 and drop packages that the release made redundant. `treesit-enabled-modes` and `treesit-auto-install-grammar` replace `treesit-auto` and most of a manual `treesit-language-source-alist`. Eglot 1.20 runs several language servers in one buffer through the Rassumfrassum multiplexer (`rass`), and its default Python entry already tries `("rass" "python")` first. `which-key`, `editorconfig`, and `completion-preview-mode` have been built in since Emacs 30. Emacs 31's `user-lisp-directory` byte-compiles a directory of personal Lisp and scans it for autoloads, which Prot uses for his libraries. Your `modules/` directory could use it too, although `load-module` already works.

*Window placement is declarative.* Prot, karthink, and emacs-solo do not advise commands to control where buffers open. They write `display-buffer-alist` rules that match on buffer name or `derived-mode`. emacs-solo already has rules that put `claude:` and `opencode:` agent buffers on the right. With an agent buffer, a compile buffer, and a help buffer open together, rules decide which window each one takes.

*Startup and GC settings belong in `early-init.el`.* Your GC threshold change is in `init.el`, after package initialisation has started. minimal-emacs.d is the most complete reference. It raises GC to `most-positive-fixnum` during startup, clears `file-name-handler-alist` and restores it afterwards, and wraps `inhibit-redisplay` in `unwind-protect` so an init error never leaves a blank frame. You run Emacs as a daemon, so startup time is a minor gain. The `unwind-protect` safety is the part to copy.

*Literate configs are declining.* daviwil retired his literate config. tecosaur had to build a tangling system (confpkg) to keep his literate config fast and bisectable. Your plain `.el` modules are the direction the field is moving in, so do not convert them to Org.

= The upgrades, ranked

@tab:rank ranks the upgrades by expected change to daily work, divided by adoption effort. Tier 1 closes a gap in @tab:gaps with a few lines of config. Tier 2 needs some design. Tier 3 is optional.

#figure(
  booktab(
    columns: 4, align: (right, left, left, left),
    header: ([\#], [Upgrade], [Effort], [Tier]),
    [1], [Python: `python-ts-mode` + Eglot with `ty` and `ruff` through `rass`], [Low], [1],
    [2], [Typst: tinymist through Eglot + `typst-preview`], [Low], [1],
    [3], [Desktop notification when a compile or log buffer ends], [15 lines], [1],
    [4], [Tramp profile for `mosaic-gpu`; remote `compile` on `journalctl`], [Low], [1],
    [5], [Zotero + Better BibTeX export, `citar-embark`, `citar-typst`, `citar-org-roam`], [Low], [1],
    [6], [`envrc` + `direnv` for per-project environments], [Low], [2],
    [7], [`org-modern` + `org-appear` in place of `org-bullets`], [Low], [2],
    [8], [`display-buffer-alist` rules for agent, compile, and help buffers], [Medium], [2],
    [9], [`org-node` alongside org-roam], [Medium], [2],
    [10], [`emacs-jupyter` with a kernel on `mosaic-gpu`], [Medium], [2],
    [11], [`harper-ls` grammar checks in Org and Markdown], [Low], [3],
    [12], [`gptel` + `gptel-agent` for in-buffer LLM work], [Low], [3],
    [13], [`dape` + `debugpy`; `diff-hl`, `vundo`, `wgrep`, `apheleia`], [Low each], [3],
    [14], [`ghostel` in place of `eat` for agent terminals], [Medium], [3],
  ),
  caption: [Upgrades ranked by expected impact against effort. The ranking is judgement.],
) <tab:rank>

== Python gets a language server and tree-sitter

Python is the language you write most, and it is the only one in the config with no Eglot hook. `ty` (release 1.2.0, 2026-12-05) does type checking, hover, and rename. `ruff` does lint diagnostics, code actions, and formatting. Eglot 1.20 can run both in one buffer through `rass`, so you do not have to pick one. Both binaries are already installed.

```lisp
;; modules/python.el
(add-to-list 'major-mode-remap-alist '(python-mode . python-ts-mode))
(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs
               '((python-mode python-ts-mode) . ("rass" "python"))))
(add-hook 'python-ts-mode-hook #'eglot-ensure)
```

Install Rassumfrassum from #link("https://github.com/joaotavora/rassumfrassum")[its repository] first. Without `rass`, use `("ty" "server")`. Keep `basedpyright` for code where `ty`'s inference falls short on heavy torch typing. #link("https://github.com/mwolson/eglot-python-preset")[eglot-python-preset] handles uv scripts with inline dependencies (PEP 723) if you write many of them.

`pi-probe-auto-modes` in `modules/pi-probe.el` lists `python-mode` but not `python-ts-mode`. Add it, or `pi-probe-mode` will not start in remapped buffers.

== Typst gets completion, diagnostics, and live preview

Typst reports are the main written output, and `.typ` buffers have no language server. tinymist gives completion of labels, references, and bib keys, inline compile errors, hover docs, and formatting. Arch has it in `extra` (version 0.15.12). `typst-ts-mode` ships `typst-ts-lsp.el` but deliberately adds no `eglot-server-programs` entry, so add it yourself:

```lisp
(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs '(typst-ts-mode . ("tinymist"))))
(add-hook 'typst-ts-mode-hook #'eglot-ensure)
(use-package typst-preview :ensure t)   ; needs `websocket'
```

#link("https://github.com/havarddj/typst-preview.el")[typst-preview.el] runs `tinymist preview` and opens a live preview in a browser. Clicks in the preview jump to the source, and the preview can follow point in the source. If you prefer sioyek, `typst-ts-watch-mode` runs `typst watch`, and sioyek reloads the PDF when it changes.

`typst-ts-mode` is now on NonGNU ELPA (0.12.3), so the `:vc` install in `init.el` can become a plain `:ensure t`.

== Long runs notify you when they end

Training runs on `mosaic-gpu` take hours, and nothing tells you when one finishes or crashes. Emacs has `notifications-notify` built in, which sends a desktop notification over D-Bus. Hook it to the end of every compilation buffer:

```lisp
(require 'notifications)
(defun my/compile-notify (buffer status)
  (notifications-notify :title (buffer-name buffer)
                        :body (string-trim status)))
(add-hook 'compilation-finish-functions #'my/compile-notify)
```

Combine it with the next section. Run `journalctl --user -fu <unit>` through `M-x compile` with a remote `default-directory`. The log streams into a compilation buffer, tracebacks become clickable, and the notification fires when the unit stops. For a phone notification, call `curl` against an ntfy topic in the same function. No ntfy package exists on MELPA or ELPA.

Skip `detached`. It has had no release since 2024, and your `systemd-run` units already detach jobs from the SSH session.

== Tramp makes the GPU host one more directory

Tramp opens `/ssh:mosaic-gpu:~/experiments/` as an ordinary directory. When `default-directory` is remote, `compile`, `project-shell`, `dired`, and Eglot all run their processes on the host. Since Emacs 30, `tramp-direct-async-process` is a user option that you can set per host through a connection-local profile. It starts remote processes without Tramp's shell handshake, which makes them much faster:

```lisp
(connection-local-set-profile-variables
 'my/direct-async '((tramp-direct-async-process . t)))
(connection-local-set-profiles
 '(:application tramp :protocol "ssh" :machine "mosaic-gpu")
 'my/direct-async)
```

Turn on SSH `ControlMaster` for the host in `~/.ssh/config` so each command reuses one connection. Emacs 30 renamed `tramp-use-ssh-controlmaster-options` to `tramp-use-connection-share`.

Keep editing code locally and sending it with `rsync`. Remote Eglot on a shared host adds latency and needs `ty` installed there. Use Tramp for logs, `dired`, quick fixes, and `journalctl`. #link("https://github.com/stsquad/dired-rsync")[dired-rsync] copies marked `dired` files to a remote `dired` buffer asynchronously, which fits a host that cannot reach GitHub.

== Zotero becomes the one source of references

`zotero-bin` is installed, but Citar reads one project's `.bib` file. The low-effort pipeline has three steps:
+ Save papers with the Zotero browser connector.
+ Have the Better BibTeX plugin auto-export the whole library to one `.bib` file, and point `citar-bibliography` at it.
+ Add three Citar packages:

```lisp
(use-package citar-embark :after (citar embark)
  :config (citar-embark-mode))
(use-package citar-org-roam :after (citar org-roam)
  :config (citar-org-roam-mode))
(use-package citar-typst :after citar)   ; see its README for setup
```

`citar-embark` adds open, note, and attach actions on a citation at point. `citar-org-roam` keeps one roam note per paper, keyed by `ROAM_REFS`, so literature notes join the graph. #link("https://codeberg.org/ashton314/citar-typst")[citar-typst] makes `citar-insert-citation` write Typst syntax in `.typ` buffers, so one command inserts citations in both Org and Typst.

Let Better BibTeX be the only program that writes the `.bib` file. Tools such as `arXiv-citation` and `biblio.el` also write `.bib` entries. Two writers on one file will overwrite each other's entries.

For arXiv triage, the standard setup is `elfeed` (now at #link("https://github.com/emacs-elfeed/elfeed")[emacs-elfeed/elfeed]) on arXiv category RSS feeds, ranked by `elfeed-score` keyword and author rules. Open a kept paper in the browser, and the Zotero connector takes over.

== Per-project environments with envrc

`exec-path-from-shell` sets one global environment. `ty` finds `.venv` on its own, but `compile`, `eat`, and agent subprocesses do not. #link("https://github.com/purcell/envrc")[envrc] reads each project's `.envrc` through `direnv` and sets `PATH`, `VIRTUAL_ENV`, and CUDA variables per buffer. `direnv` is in Arch `extra` but not installed. Enable `envrc-global-mode` last, after `exec-path-from-shell`.

== Org display: org-modern and org-appear

`org-bullets` has had no update since 2020. #link("https://github.com/minad/org-modern")[org-modern] (GNU ELPA 1.15) replaces it and also styles TODO keywords, tags, tables, blocks, timestamps, and checkboxes. org-modern cannot draw its block brackets while `org-indent-mode` is on, and `my/org-mode-setup` turns that mode on. Either add #link("https://github.com/jdtsmith/org-modern-indent")[org-modern-indent] through `:vc`, which is not on any archive, or drop `org-indent-mode`.

You set `org-hide-emphasis-markers` to `t`, so editing bold or code text means editing invisible characters. `org-appear` shows the markers while point is inside the emphasis and hides them again when point leaves.

== Window rules for agent, compile, and help buffers

`agent-shell`, compilation, `eat`, and Help buffers currently open wherever `display-buffer` puts them. A few rules give each buffer kind a fixed place:

```lisp
(add-to-list 'display-buffer-alist
             '((derived-mode . agent-shell-mode)
               (display-buffer-in-side-window)
               (side . right) (window-width . 0.4)))
(add-to-list 'display-buffer-alist
             '((derived-mode . compilation-mode)
               (display-buffer-reuse-mode-window display-buffer-at-bottom)
               (window-height . 0.3)))
```

For popups that you toggle and cycle, use karthink's #link("https://github.com/karthink/popper")[popper]. A tab per experiment with `tab-bar-mode` and `bufferlo` (per-tab buffer lists) is the next step if one frame gets crowded.

== org-node: faster search and backlinks over the same files

#link("https://github.com/meedstrom/org-node")[org-node] replaces org-roam's search, insert, backlinks, and refile with the same file format, so it can run beside org-roam without a migration. Its README reports indexing 3000 notes in 2 seconds, against 2 minutes 48 seconds for org-roam. Your vault has 34 non-daily notes, so speed matters less today than it will in a year. The more important part is `org-mem-roamy-db-mode`, which emulates the org-roam database. `notes-publish.el` calls `org-roam-db-query`, so that mode could let the publishing pipeline survive an eventual removal of org-roam. This is untested against your queries.

Do not migrate to Denote. It stores metadata in file names instead of a database. That is a different model, and the move would mean rewriting both the vault and the publishing pipeline.

== A Jupyter kernel on the GPU host from Org

`org-config.el` already loads Babel `python`. #link("https://github.com/emacs-jupyter/jupyter")[emacs-jupyter] adds `jupyter-python` blocks with `:async yes`, and a `:session` on `/ssh:mosaic-gpu:` starts the kernel on the GPU host over SSH. An Org note then holds both the exploration code and the plots from a kernel that has the 5090. It needs the native `emacs-zmq` module. Check free VRAM before starting a kernel, as for any job on the shared host.

== Tier 3, in brief

- *harper-ls.* Offline grammar checks in Rust, in Arch `extra` (3.3.0). Add an `eglot-server-programs` entry for `org-mode` and `markdown-mode`. Eglot runs one server per buffer unless you use `rass`, so a `.typ` buffer gets harper only through a `rass` preset with tinymist.
- *gptel and gptel-agent.* Calls an LLM on a region or buffer, with rewrite, presets, and MCP tools through `mcp.el`. It complements `agent-shell`. Use `agent-shell` for an agent session and gptel for "rewrite this paragraph" or "explain this traceback". Unpublished data must not go to cloud models.
- *agent-shell updates.* Recent versions add diff review with accept-all and reject-all, session resume and fork, steering a running turn, and shared `agent-shell-mcp-servers`. Update before you consider `claude-code-ide.el`, which overlaps heavily and works with Claude only.
- *Small editing tools.* `dape` with `debugpy` replaces print debugging in data pipelines. `diff-hl` shows changed hunks in the fringe, and is on your TODO list. `vundo` shows the undo tree. `wgrep` edits `consult-ripgrep` results after `embark-export`. `apheleia` formats asynchronously on save with `ruff` and keeps point in place.
- *ghostel.* A terminal on libghostty, the engine behind Ghostty. Agent TUIs render better in it than in `eat`. Expect friction with meow's insert state, so try it before you replace `eat`.

= What to skip

#figure(
  booktab(
    columns: 2, align: (left, left),
    header: ([Package], [Reason]),
    [`eglot-booster`], [Archived. Its README says the JSON parser in Emacs 30 and 31 makes it unnecessary],
    [`treesit-auto`], [Replaced by `treesit-enabled-modes` and `treesit-auto-install-grammar` in Emacs 31],
    [`detached`], [No release since 2024; `systemd-run` already detaches],
    [Denote], [A migration of the vault and the publishing pipeline, not an upgrade],
    [`org-noter`, `org-pdftools`], [Need PDFs open in pdf-tools; you read in sioyek],
    [`avy`, `expreg`], [Overlap with meow's find, visit, and expand commands],
    [`ein`, `org-drill`, `writegood-mode`], [Declining or unmaintained],
  ),
  caption: [Packages that the surveys rejected for this setup.],
) <tab:skip>

= Next steps

+ Install the system tools: `sudo pacman -S tinymist harper direnv`.
+ Add a `modules/python.el` with the Python block above, and add `python-ts-mode` to `pi-probe-auto-modes`.
+ Add the tinymist entry and `typst-preview` to `modules/treesitter.el`, or move Typst into its own module.
+ Add the notification hook and the Tramp profile to a new `modules/remote.el`.
+ Turn on Better BibTeX auto-export in Zotero, and point `citar-bibliography` at the exported file. Then add the three Citar packages.
+ Replace `org-bullets` with `org-modern` and `org-appear`, and decide whether to keep `org-indent-mode`.
+ Move the GC settings into a new `early-init.el`.

Each step is one module, so you can bisect with `util-reload-module` and revert by deleting one `load-module` line.

= Unverified claims

- Whether `org-mem-roamy-db-mode` answers the exact SQL in `notes-publish.el`.
- The install command for Rassumfrassum, and how `citar-typst` is set up.
- How Orgzly Revived handles `id:` links and org-roam property drawers. Test one roam file before relying on mobile capture.
- Whether `arXiv-citation`'s clipboard command works on Wayland.
- The org-node benchmark numbers, which come from its README, not from a run here.
