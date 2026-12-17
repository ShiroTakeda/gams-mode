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
- Splitting gams-mode.el (over 17,000 lines) by feature (LST, outline, SIL,
  LXI, templates) is postponed. It affects require relations, the MELPA
  recipe, the manual installation steps, and load-path settings of users.
  Reconsider it after the tests cover more code.

### TODO 20. Let GAMS create the LXI file, and stop using gamslxi.exe (remaining items)

gams-mode.el no longer uses gamslxi.exe and gamslxi-import.exe, and the folder
`lxi` was removed. Remaining:

- Not checked: GAMS 49 or earlier, Linux, and macOS.

### TODO 25. Small corrections before releasing version 8.0 (remaining item)

- `gams-mode.el` is stored with CRLF in the repository (since 7.1 or earlier).
  `package-install-file` of Emacs 27.1 fails for such a file ("Package lacks a
  "Version""). It works with LF, and with Emacs 28.1 and 31.1. Convert
  `gams-mode.el` and `CHANGELOG.md` with `git add --renormalize`, and commit them
  separately, because all lines change.

### TODO 26. CI fails with the snapshot of Emacs (check the result)

Fixed in test/gams-mode-test.el (2026-12-17). Check that CI succeeds after it
is pushed. The ERT step of the snapshot build had failed since 5220682, because
the tests of GAMS-LXI mode changed the frame width with `set-frame-width`, which
signals "Cannot set width of tty root frame" in the snapshot. The width is now
changed only if the frame is narrower than 80 columns, as in Emacs 27.1 in batch
mode. It was not a problem of gams-mode.el.

<!--
--------------------
Local Variables:
fill-column: 80
mode: markdown
End:
-->

