<!--
Author:			Shiro Takeda
First-written:  <2026-11-28>
Time-stamp: <2026-12-05 01:33:43 st>
-->

------------------------------------------------------------

# A list of TODO for GAMS mode.

A Japanese version of this file is in TODO_ja.md. Keep the two files in sync.

## TODO A command that converts equations to LaTeX format.

- A feature that converts models written in GAMS to LaTeX equations.

## Items from the code review of gams-mode.el (2026-12-02)

Line numbers refer to gams-mode.el at the time of the review. The fixed
items have been moved to TODO_done.md.

### TODO 8 (optional). Migrate old-style major modes to define-derived-mode.

The first step has been done: the 15 major modes defined with defun now call
run-mode-hooks, so after-change-major-mode-hook runs and global minor modes
are applied. gams-lst-mode, gams-ol-mode, gams-sil-select-mode, and
gams-ol-select-mode now call kill-all-local-variables, gams-sil-item-mode and
gams-ol-item-mode set major-mode to their own names, and gams-jump-to-lst-sub
no longer runs gams-lst-mode twice. Font-lock behavior in the LST, OUTLINE,
LXI, and template buffers has not been checked interactively.

The remaining step is migrating these modes to define-derived-mode. It needs
discussion because of its size:

- gams-ol-mode, gams-opt-select-mode, gams-command-select-mode,
  gams-sil-item-mode, gams-ol-item-mode, gams-sil-select-mode, and
  gams-ol-select-mode take an argument, so their callers must set the buffer
  local variables instead.
- Code that runs after the mode hook (font-lock-ensure in gams-lst-mode and
  gams-ol-mode, buffer-read-only in gams-sil-mode) must move to :after-hook.
- Use nil (fundamental-mode) as the parent; special-mode would change key
  bindings.
- :interactive nil requires Emacs 28, so the modes would become commands.
- Decide whether to add hook variables for modes that have none.

### TODO 12. Minor code quality issues (remaining items, left unchanged).

The fixed items have been moved to TODO_done.md. The following were
reviewed and left unchanged on purpose:

- The *#! command line in the file header is passed to the shell without
  confirmation. Not changed: a GAMS program can run any shell command with
  $call or execute, so running a GMS file from others is already as risky,
  and a confirmation would also be required for one's own files.
- Top-level setq-default forms (62, including setq). None of them overrides a
  defcustom variable; they set internal state variables. The setq forms for
  the *-initial variables record the values after the user data are read and
  are intended.
- make-keymap is used instead of make-sparse-keymap (17 places). Key lookup
  gives the same result, so the change would be cosmetic.
- gams-mode-load-hook is an obsolete style (with-eval-after-load is
  preferred), but it is kept for users who use it.
- Calls of the form (message (format "...")) or (message (concat ...)) remain
  (27 places, of which only 3 have a constant format string). They are
  harmless; simplify them only if the code is changed for another reason.

### TODO 13. Tests and project structure (remaining items).

Remaining:

- Fix the CI on GitHub (Emacs 27.1 and snapshot). The ERT step has failed
  since f675296 (2026-12-06). CI runs the tests after byte-compiling, and
  under that condition `gams-mode-test-lxi-file-not-created` (added in
  e694007) fails also on Windows: it replaces `gams-get-lst-filename` with
  cl-letf, which has no effect because the defsubst is inlined. The failures
  before e694007 have another cause, which is not known;
  `gams-mode-test-load-template-file-without-cl-extra`, added in f675296, is
  suspected, but it passes on Windows. Check the CI log.
- package-lint reports six reserved key bindings: C-c C-g (two places),
  C-c C-h, F7, F8, and F9 in gams-mode-map and the template edit map. They are
  documented bindings and were kept, so the lint step uses continue-on-error.
  Changing them would be a user-visible change and needs discussion.
- Add more tests as code is changed, for example for the LST and OUTLINE
  commands with sample LST files.
- In gams-mode-test-command-dos-shell-p, explicit-shell-file-name is bound
  lexically unless shell.el is loaded, so the binding has no effect on
  w32-shell-dos-semantics. Byte-compiling the test file warns "Unused lexical
  variable `explicit-shell-file-name'". Declare it with defvar in the test.
- Splitting gams-mode.el (over 17,000 lines) by feature (LST, outline, SIL,
  LXI, templates) is postponed. It affects require relations, the MELPA
  recipe, the manual installation steps, and load-path settings of users.
  Reconsider it after the tests cover more code.

### TODO 15. Follow-ups from item 11.

- The message for an unreadable user data file shows "#<killed buffer>", as in
  "End of file during parsing: #<killed buffer>", which does not tell the user
  where the error is.

### TODO 16. Sample files are not in the MELPA package.

The MELPA recipe does not include the sample template file gams-template.txt
or gams-setting-sample.el, but doc/gams-mode.texi says of the template file
"A sample file ships with the package." Users who install from MELPA cannot
find these files. Either add them to the recipe in melpa/melpa (this needs a
pull request to MELPA) or change the manual and README.md to say that the
files are in the GitHub repository. (The info manual is missing from MELPA
Stable 7.1 only because that tag predates doc/gams-mode.texi in the recipe.)

### TODO 17: DOCSTRING

Problems found while revising the docstrings. They are not docstring
problems, so they were left unchanged. The fixed items have been moved to
TODO_done.md.

Found in group 3 (TEMPLATE):

- 17-3-13: `doc/refcard-gams.tex` is out of date as a whole (version 6.16, dated 2024-07-08). Only the sections of GAMS--TEMPLATE mode (17-3-10) and GAMS-OUTLINE mode (17-5-13) were fixed. Check whether the other sections match the current keys, and decide what to do with the version and the date.

Found in group 7 (LXI):

- 17-7-8: In this environment (Windows 11, GAMS 54), `lxi/gamslxi.exe` crashes for every LST file tried (the LST files in `sample_gams_code` and the LST file made by running `lxi/gams-lxi-sample.gms` with GAMS 54): a segmentation fault from Git Bash, and exit code 5 from `call-process` in Emacs. It leaves an empty LXI file. With an empty LXI file, `gams-lxi-create-item-list` does not find "line=[N]" and signals `(wrong-type-argument integer-or-marker-p nil)`. The code before the fixes behaves the same. It is not known whether `gamslxi.exe` does not support the LST files of newer GAMS or whether the problem is in this environment. In Lisp, a message could be shown and the processing stopped if the LXI file is empty or has no "line=[N]". This was found while working on the LXI file creation item.

### TODO 19. Follow-ups of requiring Emacs 27.1

Version 8.0 requires Emacs 27.1 or later (it was 25.1). Remaining:

- README.md and doc/gams-mode.texi do not say which versions of Emacs are
  supported. Add "Emacs 27.1 or later".
- BUGS_PROBLEMS.md says that gams-mode.el has been tested only in Emacs 29 and
  is likely not to work well in older versions. Update it.
- (Optional) Remove code for Emacs versions that are no longer supported: the
  branches for XEmacs and Emacs 22 or earlier in gams-compatible-face, and the
  fboundp checks of find-image (two places), make-frame, and
  comment-or-uncomment-region. Keep the fboundp check of
  w32-shell-dos-semantics, which is for the difference between operating
  systems. The defvar of thing-at-point-file-name-chars in
  gams-open-included-file must also be kept (see its comment).
- The change has been tested on Emacs 28.1 and 31.1, but not on 27.1. Check the
  result of CI on 27.1 after the CI is fixed (TODO 13).

<!--
--------------------
Local Variables:
fill-column: 80
mode: markdown
End:
-->

