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
- gams-mode-test-jump-to-lst-keeps-gms-modified replaces gams-get-lst-filename
  with cl-letf, which has no effect after byte-compiling because the function
  is a defsubst. The test passes anyway, because it uses real GMS and LST
  files. Remove the replacement.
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

- 17-7-9 (postponed; not needed after TODO 20, except for `gamslxi-import.exe`): `lxi/gamslxi.c` does not support LST files without form feeds, which GAMS 54.4 writes: it never ends if no form feed follows "Equation Listing", "Column Listing", or "Model Statistics". This is fixed in `gamslxi.c` and `gamslxi.exe` (2026-12-17): it stops at the end of the file, and the page header line ("GAMS 54.4.0 ... Page N") also ends a section. It does not use regular expressions, so it needs neither `emacs-regex.h` nor a DLL. The gamslxi.exe of 55c93e5 (2025-10-21) uses `regcomp` and `regexec` of cygwin1.dll, whose data types probably differ from those in `emacs-regex.h`; this probably caused the crashes (not checked). It was compiled with Visual Studio 2026 (`cl /O2 /MT`) and tested with 5 LST files. Remaining:
  - Update the compilation instructions in `lxi/README.md`, and remove `emacs-regex.h` if it is no longer needed.
  - Compile `gamslxi-import.exe` without cygwin1.dll too, if the version of 55c93e5 is used. `gamslxi-import.c` counts a line of 255 or more characters as two or more lines, unlike the new `gamslxi.c`. This matters only for LST files with more lines than `gams-lxi-maximum-line`.

### TODO 20. Let GAMS create the LXI file, and stop using gamslxi.exe

Decided on 2026-12-17. GAMS itself creates the LXI file next to the LST file if
it is run with `IDE=1` (GAMS Studio does this), so `gamslxi.c` and `gamslxi.exe`
are not needed. Other work on GAMS-LXI mode is postponed until this change is
made, including the remaining items of 17-7-9.

What to change:

- Add `IDE=1` to the command line in gams-start-processor, unless the options
  already have `ide=`. Changing only the default value of
  gams-process-command-option has no effect for users who have set it. Add an
  option to turn this off. The command line in the `#!` line of a GMS file is
  used as it is, so `IDE=1` is not added there.
- Fix gams-process-error-regexp. With `IDE=1`, GAMS adds text such as
  `[FIL:"c:\path\foo.gms",2,0]`, `[ERR:...]`, and `[LST:7]` to the end of lines in
  the log. The regexp requires "Error" or "Errors" at the end of the line, so
  jumping to errors from the process buffer would stop working. Consider hiding
  the added text.
- Correct the line numbers of display items (type I). The numbers written by GAMS
  are 1 to 3 lines before the item. The item is on the first non-empty line after
  that line, except for the header lines of a page (seen with `ps=50`). The line
  numbers of the other types are correct.
- If there is no LXI file or it is older than the LST file, show a message that
  asks the user to run GAMS again, instead of running gamslxi.
- The LXI file made by GAMS also has the strings of display statements (for
  example, `I 474 "Current tr..."`) and "Range Statistics". Check how they are
  shown in the GAMS-LXI buffer. A string is cut at 10 bytes, so a Japanese
  string can be cut in the middle of a character.
- The LXI file does not have the total number of lines. Use
  gams-lxi-count-lst-lines.
- Make gams-lxi-command-name obsolete, and remove `gamslxi.c`,
  `gamslxi.exe`, and `emacs-regex.h`. Update `lxi/README.md`,
  `gams-setting-sample.el`, the docstrings, the manual, and CHANGELOG.md.
- Decide what to do with `gamslxi-import.exe`. `IDE=1` does not replace it: it
  reads a part of an LST file with more lines than gams-lxi-maximum-line.
  Rewriting it in Emacs Lisp would remove the last external program.
- The changes for 17-7-8 (empty LXI files) were merged into gams-mode.el on
  2026-12-17. Remove the part that runs gamslxi (gams-lxi-create-lxi-file) and
  its tests, and correct CHANGELOG.md.

Checked: GAMS 50, 53, and 54 on Windows create the LXI file with `IDE=1`, also in
another directory given with `o=`. The LST file is the same except for times and
paths. Not checked: GAMS 49 or earlier, Linux, and macOS.

<!--
--------------------
Local Variables:
fill-column: 80
mode: markdown
End:
-->

