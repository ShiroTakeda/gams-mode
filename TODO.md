<!--
Author:			Shiro Takeda
First-written:  <2026-11-28>
Time-stamp: <2026-12-02 14:33:40 st>
-->

------------------------------------------------------------

# A list of TODO for GAMS mode.

## TODO A command that converts equations to LaTeX format.

## Items from the code review of gams-mode.el (2026-12-02)

Line numbers refer to gams-mode.el at the time of the review. Items 7-11
have medium priority. All high priority items have been fixed: item 1
(gams-mode-hook run twice), item 2 (kill-all-local-variables in
gams-ps-mode), item 3 (a second GAMS process in the same process buffer),
item 4 (killed buffers in gams-process-sentinel), and item 5 (errors in
gams-kill-emacs-hook). Item 6 (user strings passed as format strings to
message) has also been fixed. Note on item 4: in Emacs 31 a killed GMS buffer
keeps its buffer-file-name, so the log file error was not reproduced, and the
sentinel restored the selected window, so it did not steal focus; the fix
still guards against both. Note on item 5: in Emacs 28, 30, and 31 an error
in kill-emacs-hook did not abort exiting, but it skipped the remaining saves;
Emacs 25-27 were not checked. Note on item 6: calls whose arguments contain
only constant strings were left as they are; see item 12.

### TODO 7. Disable font-lock with (font-lock-mode -1).

(setq font-lock-mode nil) at lines 4196, 8659, 15291, 15344 and
(setq font-lock-mode t) at lines 15320, 15551 only change the variable.

### TODO 8. Modernize old-style major mode definitions.

About 15 modes (gams-lst-mode, gams-ol-mode, gams-sil-mode, gams-template-mode,
gams-lxi-mode, etc.) use defun, kill-all-local-variables, and run-hooks, so
after-change-major-mode-hook does not run and global minor modes are not
applied. At least replace run-hooks with run-mode-hooks; migrating to
define-derived-mode needs discussion because of its size.

### TODO 9. Remove the unnecessary (require 'org).

org functions are not called; "org-" appears only in comments and local
variable names (line 58). Loading org slows startup. Also review
(require 'lisp-mode), which is only used for emacs-lisp-mode-syntax-table
(line 870).

### TODO 10. Fix the autoload and auto-mode-alist entries.

(autoload 'gams-mode "gams" ...) names the wrong file and is unnecessary in the
same file (line 3174). Use \\' instead of $ in "\\.\\(GMS\\|gms\\)$".

### TODO 11. Reduce side effects at load time.

- Loading the file reads the statement file, calls (sleep-for 1) on errors
  (line 938), and adds kill-emacs-hook.
- gams is added to the global compilation-error-regexp-alist (line 4062),
  which affects other M-x compile buffers. The sentinel already sets it
  buffer-locally.

### TODO 12. Minor code quality issues.

- The *#! command line in the file header is passed to the shell without
  confirmation. Consider confirming it the first time for files from others.
- defvar followed by setq overrides user settings (gams-use-process-filter,
  line 4116). Review the 57 top-level setq-default forms.
- Replace read-char confirmations with y-or-n-p (lines 4939, 5135).
- gams-shell-c refers to the XEmacs-era shell-command-option and is computed
  at load time (line 1014).
- The fset fallback for gams-buffer-substring is unnecessary in Emacs 25+
  (line 1022).
- Use make-sparse-keymap instead of make-keymap. gams-mode-load-hook is an
  obsolete style; with-eval-after-load is preferred.
- gams-fill-paragraph-sub calls (message paragraph-start), which looks like
  leftover debug code; it shows the regexp on every M-q (line 3850).
- Typo "Relpaced" in the message after replacing a statement or dollar
  control option (line 5244).
- Many calls still pass constant strings as (message (format "...")) or
  (message (concat ...)). They are harmless but could be simplified.

### TODO 13. Tests and project structure.

- Add ERT tests. Pure functions such as gams--builtin-bounds,
  gams-quote-command-argument, statement-file reading and writing, and
  template validation can be tested without GAMS.
- Enable package-lint, which is commented out in .github/workflows/ci.yaml.
- Consider splitting gams-mode.el (over 17,000 lines) by feature (LST, outline,
  SIL, LXI, templates). This is a large refactoring and needs discussion.

### TODO 14. Check that killing a GAMS process stops gams.exe on Windows.

GAMS is started through the shell, so on Windows Emacs kills cmd.exe, and
gams.exe may keep running and writing the LST file (unverified). This affects
gams-kill-processor and gams--confirm-kill-running-process.




<!--
--------------------
Local Variables:
fill-column: 80
mode: markdown
End:
-->

