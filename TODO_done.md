<!--
Author:			Shiro Takeda
First-written:  <2026-11-28>
Time-stamp: <2026-12-07 15:10:11 st>
-->

------------------------------------------------------------

# A list of TODO for GAMS mode.

- A Japanese version of this file is in TODO_ja.md. Keep the two files in sync.
- Move the items addressed in TODO.md to this file.

## Items from the code review of gams-mode.el (2026-12-02)

Line numbers refer to gams-mode.el at the time of the review. All high and
medium priority items have been fixed, except the optional part of item 8.
High priority items: item 1
(gams-mode-hook run twice), item 2 (kill-all-local-variables in
gams-ps-mode), item 3 (a second GAMS process in the same process buffer),
item 4 (killed buffers in gams-process-sentinel), and item 5 (errors in
gams-kill-emacs-hook). Item 6 (user strings passed as format strings to
message) and item 7 (font-lock-mode set with setq) have also been fixed. Note
on item 4: in Emacs 31 a killed GMS buffer keeps its buffer-file-name, so the
log file error was not reproduced, and the sentinel restored the selected
window, so it did not steal focus; the fix still guards against both. Note on
item 5: in Emacs 28, 30, and 31 an error in kill-emacs-hook did not abort
exiting, but it skipped the remaining saves; Emacs 25-27 were not checked.
Note on item 6: calls whose arguments contain only constant strings were left
as they are; see item 12. Item 9 ((require 'org)) has also been fixed: it was
replaced with (require 'outline), because the orglike folding commands and the
gams-title-face and gams-level-face-N faces use outline functions and faces.
(require 'lisp-mode) was kept; lisp-mode is preloaded, so it costs nothing.
Item 10 (autoload and auto-mode-alist entries) has also been fixed for both
gams-mode and gams-lst-mode: the autoload calls naming the file "gams" were
removed, because the ;;;###autoload cookies already provide them, and the
regexps now end with \\' instead of $. Item 11 (side effects at load time)
has also been fixed: reading the user data file no longer waits with sleep-for
on errors but calls display-warning, a missing gams-commands.txt or
gams-commands-dollar.txt no longer waits with sit-for, gams is added to
compilation-error-regexp-alist only buffer-locally in the process buffer, and
the global (undo discard-info) entry in warning-suppress-types was replaced by
buffer-disable-undo in the SIL, LXI, and LXI-VIEW buffers. Reading the user
data file and adding kill-emacs-hook at load time were kept, because many
commands need the data and the hook saves only changed data. Part of item 12
has also been fixed: the typo "Relpaced", the debug message in
gams-fill-paragraph-sub, the setq that overrode gams-use-process-filter, the
fset fallback for gams-buffer-substring (now a defalias), the XEmacs branch in
gams-shell-c (now shell-command-switch), and the eight read-char yes/no
confirmations (now y-or-n-p). The rest of item 12 was left unchanged; see
item 12 for the reasons. Item 14 (killing a GAMS process on Windows) was
checked and needs no change. With GAMS 54.4 and Emacs 31.1 on Windows, a model
that sleeps for 30 seconds was started through cmdproxy.exe, cmd.exe, and Git
bash.exe in the same way as gams-start-process-other-window, and the shell was
stopped with kill-process (gams-kill-processor) or delete-process
(gams--confirm-kill-running-process). In all cases gamscmex.exe, which executes
the model, stopped within 4 seconds and the LST file had no execution output.
gams.exe sometimes stayed a few seconds longer but always exited within 5
seconds. Killing the process tree with taskkill was therefore not added.

### TODO 13. Tests and project structure (done items).

Done: ERT tests were added in test/gams-mode-test.el (19 tests: settings in
the leading comment lines, quoting of command arguments, reading and saving
the user data file, loading and saving the template file, and regression tests
for items 1, 2, and 8-11). They run with "make test" and in CI after
byte-compiling. The tests redirect user-emacs-directory, gams-user-data-file,
and gams-template-file to a temporary directory and remove
gams-kill-emacs-hook, so they never touch the files of the user. They passed
on Emacs 28.1, 30.2, and 31.1 on Windows. package-lint is enabled in CI for
the snapshot build with package-lint-main-file set to gams-mode.el.

- (Fixed) The ERT step of the CI on GitHub had failed since f675296
  (2026-12-06) because of two tests. Both were problems of the tests, not of
  gams-mode.el. Fixed in 5b7a70c (2026-12-16); all steps of the CI now pass on
  Emacs 27.1 and snapshot.
  - `gams-mode-test-load-template-file-without-cl-extra` (added in f675296)
    started a new Emacs with HOME set to a temporary directory. In CI
    `default-directory` is "~/work/gams-mode/gams-mode/", which was expanded
    with the new HOME to a directory that does not exist. The test now binds
    `default-directory` to the temporary directory. It also shows the output of
    the new Emacs if no result is returned.
  - `gams-mode-test-lxi-file-not-created` (added in e694007) replaced
    `gams-get-lst-filename` with cl-letf, which has no effect after
    byte-compiling because the function is a defsubst. The test now uses real
    GMS and LST files.
  - `fail-fast: false` was added to ci.yaml, so that the job of each Emacs
    version runs to the end even if another fails.
- (Fixed in test/gams-mode-test.el, 2026-12-17)
  `gams-mode-test-command-dos-shell-p` bound `explicit-shell-file-name` and the
  environment variable ESHELL, and byte-compiling the test file warned "Unused
  lexical variable `explicit-shell-file-name'". The bindings were removed
  instead of adding a defvar: in Emacs 27.1, 28.1, and 31.1,
  `w32-shell-dos-semantics` does not use `explicit-shell-file-name`, and it uses
  ESHELL only if `shell-file-name` is nil.
- (Fixed in test/gams-mode-test.el, 2026-12-17)
  `gams-mode-test-jump-to-lst-keeps-gms-modified` replaced
  `gams-get-lst-filename`, a defsubst, with cl-letf, which had no effect after
  byte-compiling. The replacement was removed. No other test replaces a defsubst.

### TODO 15. Follow-ups from item 11 (done items).

- Checked, no change needed: the MELPA package includes gams-commands.txt and
  gams-commands-dollar.txt. The MELPA recipe lists both files in :files, and
  the packages on MELPA (20260121.924) and MELPA Stable (7.1) contain them.
- (Fixed in b247364, 2026-12-04) The message for an unreadable user data file
  showed "#<killed buffer>", as in "End of file during parsing: #<killed
  buffer>". It now shows the line number. The ERT test
  `gams-mode-test-read-user-data-error-messages` checks it.

### TODO 16. Sample files are not in the MELPA package (done).

- (Fixed in README.md and doc/gams-mode.texi, 2026-12-17) The documents
  now say that the sample files, such as gams-template.txt and
  gams-setting-sample.el, are not in the MELPA package and can be downloaded from
  the GitHub repository. The MELPA recipe was not changed.

### TODO 17: DOCSTRING (fixed items)

Found in stage 1 and group 1 (GAMS mode):

- (Fixed) `gams-stat-write-list` is not called from anywhere. The function was removed.
- (Fixed) `gams-comment-indent` is `(interactive "*")` but takes two required arguments, so calling it with M-x signals an error. The interactive spec was removed. `gams-comment-dwim-insert` had the same problem (`(interactive "*P")` with two required arguments), and its interactive spec was also removed.
- (Fixed) `gams-lst-insert-item` is `(interactive)` but takes a required argument, so calling it with M-x signals an error. The interactive spec was removed. `gams-ol-show` had the same problem (`(interactive)` with two required arguments), and its interactive spec was also removed.
- (Fixed) Help strings (not docstrings), such as the one in `gams-sil-help`, still contain spelling mistakes such as "identifers". The spelling mistakes in `gams-sil-help`, `gams-sid-show-help` and `gams-ol-help` were fixed, together with the same mistakes in the GAMS-SIL menu and in the prompt of `gams-show-identifier`. The stray quotes in the scroll keys of `gams-ol-help` were removed.

Found in group 2 (LST):

- (Fixed) `gams-lst-exit` makes the name of the OUTLINE buffer from `buffer-file-name`, so the OUTLINE buffer is not killed (`gams-lst-kill-buffer` uses `buffer-name`). `gams-lst-exit` now uses `buffer-name`.
- (Fixed) `gams-lst-kill-buffer` reads `gams-lst-ol-buffer-point` after it switches to the GMS buffer with `gams-lst-jump-to-input-file`, so the default value may be used instead of the local value in the LST buffer. The value is now read in the LST buffer before the switch.
- (Fixed) `gams-lst-get-input-filename` signals an error in `(file-exists-p nil)` when there is no FILE SUMMARY and the GMS file is not found. It now returns nil. The same error occurred when the FILE SUMMARY has no Input line, and in `gams-lst-jump-to-error-file`, which called `file-exists-p` on the result without checking for nil; both were fixed.
- (Fixed) If "o" (other than table) is chosen in `gams-align-block`, `gams-align-default-spacing` is set to 0. The spacing is now stored only when the type is not "o".
- (Fixed) `gams-align-return-point-mpsge` is not called from anywhere, and the code after `throw` is never run. The function was removed.
- (Fixed) `gams-ol-buffer-point` is not read from anywhere. `gams-ol-view-quit` stores the point of the OUTLINE buffer in `gams-lst-ol-buffer-point`, and `gams-lst-kill-buffer` copies it to `gams-ol-buffer-point` of the GMS buffer, but `gams-outline` does not use it to restore the point. Either remove this mechanism or complete it in `gams-outline`. Note that `gams-lst-kill-buffer` switches to the GMS file only when `gams-lst-ol-buffer-point` is non-nil, so removing it changes the behavior of `q`. Also, `gams-lst-exit` does not switch to the GMS buffer, so its `setq` of `gams-ol-buffer-point` changes the global default value. The mechanism was completed: `gams-outline` moves to `gams-lst-ol-buffer-point` when it creates the OUTLINE buffer, `gams-from-gms-to-outline` passes `gams-ol-buffer-point` of the GMS buffer to the LST buffer, and the `setq` in `gams-lst-exit` was removed.
- (Fixed) `gams-lst-get-gms` signals an error in `file-name-directory` when the LST buffer does not visit a file (`buffer-file-name` is nil). This affects `gams-lst-get-input-filename` when the LST buffer has no FILE SUMMARY. It now shows a message and returns nil.
- (Fixed) `gams-lst-view-error` signals an error when the LST buffer does not visit a file, because `(gams-get-lst-modified-time (buffer-file-name))` calls `(file-attributes nil t)`. The command is usually called through `gams-view-lst`, where the LST buffer always visits a file, so the effect is small. Correction: in Emacs 28.1 and 31.1, `(file-attributes nil t)` returns nil without an error, so the current time was shown after "LastMod" (Emacs 25–27 were not checked). The same happened when the LST file had been deleted. The command is also bound to `y` in GAMS-LST mode. `gams-get-lst-modified-time` now returns nil in these cases, and `gams-lst-view-error` then omits "LastMod".

Found in group 3 (TEMPLATE):

- (Fixed) `gams-user-template-alist-init-alt` is not used. `gams-template-show-temp-list` is not called from anywhere and is not bound to any key. Both were removed. `gams-template-show-temp-list` was an interactive command, so `M-x gams-template-show-temp-list` is no longer available.
- (Fixed) `gams-temp-delete` and `gams-temp-change-template-file` use `read-char` for confirmation, so any key other than `y` means "no" (the other confirmations were changed to `y-or-n-p`). The three confirmations now use `y-or-n-p`. A key other than `y` or `n` no longer means "no", and a non-character key such as an arrow key no longer signals an error. The prompt for saving no longer shows the internal variable name `gams-user-template-alist`, and the prompt for creating a file is the same as in `gams-template`.
- (Fixed) The prompt "This template name is already exists." in `gams-temp-edit-save-sub` is ungrammatical ("is already used" would be correct). The prompt is now "Template `NAME' already exists.  Overwrite it? ". It shows the name, and "override" was changed to "overwrite".
- (Fixed) Despite its name, `gams-add-template-file` holds a template name, not a file name (it is internal, so it could be renamed). It was renamed to `gams-temp-edit-name`, after `gams-temp-edit-save` and the other names of GAMS-TEMPLATE-EDIT mode. No obsolete alias was kept, because the variable is internal and is used only as a buffer-local value in the GAMS-TEMPLATE-EDIT buffer.
- (Fixed) Outside GAMS-TEMPLATE mode, some yes/no confirmations still use `read-char` and treat any key other than `y` (or SPC) as "no": "Store ... for future use?" in `gams-insert-statement-internal` and `gams-insert-dollar-control-internal`, "Insert another option?" in `gams-insert-post-option` (SPC means "yes"), "Define another model?" in `gams-insert-post-model`, the confirmations for extracting models and opening the result in `gams-modlib-extract-current-item` and `gams-modlib-extract-marked-items`, and "GMS file Buffer does not exist.  Open?" in `gams-lxi-jump-to-gms-file`. Check each case, including how the keys are used there, and change them to `y-or-n-p` where it fits. All eight confirmations now use `y-or-n-p`, with prompts such as "Store `NAME' for future use? ", "Insert another option? ", "Define another model? ", "Extract model `NAME'? ", and "Extract the marked models? ". The prompt in `gams-lxi-jump-to-gms-file` shows the file name. SPC still means "yes" in `y-or-n-p`, so `gams-insert-post-option` can be used as before. However, a key other than `y`, `n`, SPC, or DEL, such as RET, no longer means "no" ("Please answer y or n" is shown and the question is asked again). The other uses of `read-char` (choosing a mode, a sort key, moving the frame, and so on) are not yes/no confirmations and were not changed.
- (Fixed) In `gams-temp-change-template-file`, typing RET without a file name returns the directory name, so `gams-temp-load-template-file` signals an error in `insert-file-contents`. Also, `read-file-name` never returns nil, so `(when file ...)` has no effect. A directory should be rejected. A directory now signals a `user-error`, and `(when file ...)` was removed. The file name is expanded with `expand-file-name`, the directory of the current `gams-template-file` is offered first, and the prompt is now "Template file: " (it no longer shows the variable name). The file name is now asked for before the question about saving the changed list, so stopping at the file prompt with C-g or an error no longer saves the list by itself.
- (Fixed) `gams-temp-change-template-file` is not bound to any key or menu item and is not described in the manual. Consider binding it in GAMS-TEMPLATE mode (and adding it to the menu and the help) or documenting it. It is now bound to `f` in GAMS-TEMPLATE mode and added to the menu ("Switch to another template file") and the help (the docstring of `gams-template-mode`). The manual describes it in the "Template management" section.
- (Fixed) When an existing template is opened with `e` (`gams-temp-reedit`) and saved with `C-x C-s`, `gams-temp-edit-save-sub` asks whether to overwrite it every time, even when the default name (the template's own name) is accepted. The question could be skipped when the name is the same as `gams-temp-edit-name`. This changes the behavior. The template is now overwritten without asking when the name is the same as `gams-temp-edit-name` (the template being edited). This also applies when a newly registered template is edited further and saved again. Saving under the name of another existing template still asks for confirmation. Because the question no longer tells that the template was saved, `C-x C-s` (`gams-temp-edit-save`) and `C-c C-s` (`gams-temp-edit-save-and-exit`) now show "Template `NAME' saved ..." (new function `gams-temp-edit-saved-message`). If `gams-save-template-change` is nil, the message also tells that the template file is updated when Emacs exits.
- (Fixed) When `gams-temp-edit-save-sub` overwrites an existing template (the `reedit` branch), it does not set `gams-temp-edit-name`, unlike the branch that registers a new template. If template `a` is being edited and saved under the name of another existing template `b`, the default name offered at the next save is still `a`. Fixed together with the previous item. `gams-temp-edit-name` is now also set when a template is overwritten, so after overwriting `b`, `b` becomes the template being edited and the default name at the next save (`a` is not overwritten without asking).
- (Fixed) The GAMS--TEMPLATE mode section of `doc/refcard-gams.tex` does not match the current keys. It lists `s(S)` for scrolling (now `k`/`l`) and `h` for the help (now `?`), the description of `o` shows the internal variable name `gams-user-template-alist`, and `f` (`gams-temp-change-template-file`) is missing. The PDF must be rebuilt after the fix. Only this section was fixed (`k(l)`, `?`, the description of `o`, and the new `f`), and `doc/refcard-gams.pdf` was rebuilt. The other sections and the version and date (6.16, 2024-07-08) were not changed (see the item about reviewing the whole card below).
- (Fixed) In the docstring of `gams-template-mode` (the help shown by `?`), the number of spaces after each `\\[...]` does not match the length of the key name, so the descriptions are not aligned. The spaces now match the key names shown (at most four characters with the default bindings), so the descriptions start at column 9. `\\<gams-template-mode-map>` was added at the beginning, so the keys, not `M-x ...`, are also shown when the help is opened from another buffer with `C-h f gams-template-mode`. "Show a content of a template." was changed to "Show the content of a template.". If a key is rebound to a longer one, that line is not aligned.
- (Fixed) `gams-temp-load-template-file` calls `cl-list-length` and `cl-every` while `read-circle` is bound to nil. They are autoloaded from cl-extra, so if cl-extra has not been loaded yet, cl-extra.elc is loaded at this point and fails to read its `#1=` syntax. The error is ignored by `ignore-errors`, which returns nil, so even a valid template file is rejected with "Invalid template data". This was checked with Emacs 31.1 and 28.1 by loading only gams-mode into `emacs -Q`. When cl-extra is loaded first, the file is read correctly (an empty template file too). It was introduced in commit 3112051 on the large-change branch and is not in master. The binding of `read-circle` could be limited to the call to `read`, or cl-extra could be loaded first, for example with `(require 'cl-extra)`. As in `gams--read-user-data`, `read-circle` is now bound only around the call to `read`. A file that contains `#1=` is still rejected as "Invalid template file". The ERT test `gams-mode-test-load-template-file-without-cl-extra` was added. It starts a new Emacs with `-Q -batch`, loads only gams-mode (with `HOME` and the files redirected to a temporary directory), and reads a template file. The test is skipped if cl-extra is already loaded in the new Emacs.

Found in group 4 (SIL/SID):

- (Fixed) In the regexp in `gams-sil-get-alist-mpsge`, `\\|` is missing between `"commodity"` and `"consumer"`, so `$commodity:` and `$consumer:` blocks (singular) are not recognized. `\\|` was added, so the variables in the singular blocks are now listed in SIL. The ERT test `gams-mode-test-sil-mpsge-singular-blocks` was added.
- (Fixed) `(re-search-forward " \t" ...)` in `gams-sil-get-alist-dollar` searches for a space followed by a tab; `"[ \t]"` was probably meant. The regexp is meant to take the text up to the end of the line, without the spaces and tabs at the end of the line. However, `" \t"` matched only a space directly followed by a tab, and even then the text ended at `(point)` (after the match), so the spaces and tabs at the end of the line were not removed. The regexp is now `"[ \t]*$"`, and the text ends at `(match-beginning 0)`, so the spaces and tabs at the end of the line are removed. Spaces and tabs inside the line are kept. The ERT test `gams-mode-test-sil-dollar-text` was added.
- (Fixed) `gams-sil-select-quit` (q) applies the selection, like `gams-sil-select-select` (RET). The changes are applied even if q is pressed to cancel. `q` now kills the select-item buffer and returns to the SIL buffer without applying the selection. Use RET to apply it (as the help says: `[ret] = select`, `[q] = quit.`). `a` (registering a combination) is not affected. The ERT test `gams-mode-test-sil-select-quit-discards-selection` was added. The same problem in OUTLINE has not been fixed yet.
- (Fixed) `gams-sil-select-mode` is `(interactive)` but takes a required argument, so calling it with M-x signals an error. `(interactive)` was removed. The ERT test `gams-mode-test-sil-select-mode-not-command` was added. See the item about other such commands below.
- (Fixed) Not used: `gams-sil-buffers-to-kill`, `gams-sil-item-make-number-list`, `gams-regexp-declaration-sub`, `gams-in-alias-p`, and `gams-sid-search-id-in-current-file`. All five were removed. None of them is a command, and no other function or variable became unused. The entry in Version 8.0 of CHANGELOG about the TYPE argument of `gams-sid-search-id-in-current-file` was left as it is.
- (Fixed) `gams-sil-get-file-buffer-force` still has comments copied from reftex (such as "license to kill"). The comments about branches that gams-mode does not have ("Visit the file with full magic", "Else: Visit the file just briefly ...", and "license to kill") and an empty line were removed. The comments that describe the code correctly were kept. The code was not changed.
- (Fixed) In `gams-sil-get-alist-mpsge`, the variable `rep` is set to t when a `$report:` block is read and is never reset to nil. Blocks after `$report:`, such as `$sectors:` and `$commodities:`, are therefore also read as report blocks: their variables are not listed, and broken entries such as `(nil nil)` are made (checked with a model in which `$report:` comes first). If `$report:` is the last block, the model is read correctly. `rep` could be set again for each block. `rep` is now set again with `(setq rep (string-match "report" m-string))` each time a block heading is read. The result for a model whose last block is `$report:` does not change. The ERT test `gams-mode-test-sil-mpsge-report-block` was added (models with `$report:` first, in the middle, and last).
- (Fixed) Besides `gams-sil-select-mode`, some commands are `(interactive)` without an argument specification but take required arguments, so calling them with M-x signals an error. In addition to `gams-ol-select-mode` and `gams-modlib-extract-files-internal` (recorded in groups 5 and 6), they are `gams-ol-mode`, `gams-ol-convert`, `gams-ol-make-alist-lisp`, `gams-ci-mode`, `gams-register`, `gams-temp-alist-change`, and `gams-temp-replace`. Consider removing `(interactive)` or adding a proper `interactive` specification for each. All of them are internal functions called with arguments from other functions, and none of them is bound to a key, in a menu, or in the manual, so `(interactive)` was removed from all nine, including the two recorded in groups 5 and 6. A new check after the fix found no other such commands. The ERT test `gams-mode-test-internal-functions-not-commands` was added.
- (Fixed) In a report block, a line that does not start with `v:` (for example, a declaration continued on the next line) makes `gams-sil-get-alist-mpsge` add the nil returned by `gams-sil-get-mpsge-report-variable` to the alist. The same happens when `gams-sil-get-mpsge-variable` returns nil. `gams-sil-create-list`, which makes the SIL list, checks the type with `(symbol-name (car ele))`, so nil elements are skipped and probably do not affect the list. However, the same data is stored in `gams-id-structure` and used by other features such as SID, and it has not been checked whether nil elements cause problems there. nil could be left out of the alist. A check showed that the SIL list, the completion list of identifiers, and the variable names taken when inserting a SOLVE statement all work correctly, and other functions such as SID check the type of an element before using it, so no problem caused by nil elements was found. Still, it is safer not to add meaningless elements, so nil is no longer added to the alist when no variable is read from a line. A model with a declaration continued on the next line was added to the ERT test `gams-mode-test-sil-mpsge-report-block`.

Found in group 5 (OUTLINE):

- (Fixed) The condition in `gams-ol-refresh` is inverted. `verify-visited-file-modtime` returns t when the file has not been changed on disk, so the buffer is recreated when the LST file has not been updated, and "The LST file is not updated." is shown when it has been. The condition was reversed. In addition, nothing is done if the LST buffer has been killed or the LST file has been deleted, and `gams-lst-mode` is turned on if the LST buffer visited again is not in it. Killing the LST buffer also lost `gams-lst-ol-buffer-point`, so the new OUTLINE buffer was shown from the top; it is now opened at the point before the refresh. The ERT tests `gams-mode-test-ol-refresh-*` were added.
- (Fixed) `gams-ol-toggle-all-on` and `gams-ol-toggle-all-off` process only nine lines, but there are ten item types (including `INF`), so the last type does not change. As in `gams-sil-toggle-all-on` of SIL, they now process as many lines as the length of `gams-ol-item-alist`, which is the number of lines in the select-item buffer. They also work when the number of types is changed by customizing `gams-ol-view-item`. The note "Note that only the item types on the first nine lines are changed." was removed from the docstrings. The ERT test `gams-mode-test-ol-toggle-all` was added.
- (Fixed) In the regexp `"\n\|\f\|\r"` in `gams-ol-report-summary-region`, `\r` matches the letter `r`, not a carriage return, so a line that begins with `r` is taken as the end of the REPORT SUMMARY. The lines with the counts begin with spaces, so the actual effect of this was small. The check found that the loop has no `eobp` test, so it never ends if it reaches the end of the buffer without finding an empty line, a page break, or a line that begins with `r` (when the LST file ends after a REPORT SUMMARY, or when carriage returns are left and empty lines consist only of `"\r"`). `\\r` was changed to a real carriage return `\r`, and the loop now stops at `(eobp)`. Also, when no count is found (the LST file ends right after `**** REPORT SUMMARY :`), `gams-ol-report-sum` signaled `(wrong-type-argument stringp nil)`; it now returns `[]`. The ERT tests `gams-mode-test-ol-report-sum*` were added.
- (Fixed) In `gams-ol-mode-map`, `l` is bound to both `recenter` and `gams-ol-widen-one-line`, so the binding to `recenter` is overridden. `gams-ol-help` says "v  Recenter.", but nothing is bound to `v`. The keymap of GAMS-OUTLINE mode does not define `C-l`, so `recenter` is available with the global `C-l`, as the reference card says. The unused binding of `l` to `recenter` was removed, and the help and the docstring of `gams-ol-mode` now show `C-l`. No new key was added. The ERT test `gams-mode-test-ol-mode-keys` was added.
- (Fixed) `gams-ol-select-quit` (q) applies the selection, like `gams-ol-select-select` (RET) (the same problem as in SIL). As in SIL, `q` now kills the select-item buffer and returns to the GAMS-OUTLINE buffer without applying the selection. The docstrings of `gams-os-quit`, `gams-ol-item-selection`, and `gams-ol-select-item` were updated. The ERT test `gams-mode-test-ol-select-quit-discards-selection` was added.
- (Fixed) `gams-ol-select-mode` is `(interactive)` but takes a required argument, so calling it with M-x signals an error. `(interactive)` was removed together with the other such commands found in group 4.
- (Fixed) `gams-ol-item-make-number-list` is not used. `gams-ol-item-renumber` reverses the order of the list (as in SIL). The function was removed. Checking the renumbering showed that, after combinations are deleted and added, the numbers no longer follow the order of registration (for example, after c1 to c4 are registered, "2" is deleted, c5 is added, and "1" is deleted, the list became ("1" c4) ("2" c3) ("3" c5)). Also, `gams-current-item-num` kept its old number after the renumbering, so `*` was not shown on any line. `gams-ol-item-renumber` and `gams-sil-item-renumber`, which had the same problem, now sort the combinations by their old numbers with the new function `gams-item-sort-by-number` and keep the list in descending order of the numbers, as `gams-ol-item-add` makes it. A list already in the wrong order (for example, in the user data file) is also sorted. `gams-ol-item-delete` and `gams-sil-item-delete` now update the current number with the new function `gams-item-number-after-delete`; the two `when` forms with the same meaning were replaced. The ERT tests `gams-mode-test-ol-item-delete-renumbers`, `gams-mode-test-ol-item-renumber-unordered-list`, `gams-mode-test-sil-item-delete-renumbers`, and `gams-mode-test-item-number-after-delete` were added.
- (Fixed) Spelling mistakes in messages: "toogle" (`gams-ol-show-key`), "correspoding" (`gams-ol-view-quit`), and "binded" (`gams-ol-item-view`). They were fixed ("binded" was changed to "bound"). The same "binded" in `gams-sil-item-view` was also fixed, and `gams-ol-quit`, which does not exist, in the docstring of `gams-olk-6` was changed to `gams-ol-view-quit`.
- (Fixed) In the docstring of `gams-ol-mode`, the number of spaces after each `\\[...]` also matches the length of the command name, so the descriptions are not aligned when the help is shown (for example, "x Toggle the display style."). It can be fixed in the same way as the help of GAMS-TEMPLATE mode. Check whether the docstrings of other modes are written in the same way. Spaces were added to match the displayed key names, so that the descriptions start at column 10 (the longest keys, `<return>` and `<delete>`, have eight characters). `\\[scroll-up] or ENT`, which was shown as "<return> or ENT", was changed to `\\[scroll-up]`, and the line of `recenter` now shows `C-l`. If keys are rebound to longer ones, those lines are not aligned. Among the other modes, only the docstring of `gams-lst-mode` is written in the same way (see the next items).
- (Fixed) When the LST file has been updated, `gams-jump-to-lst-sub` calls `(set-buffer-modified-p nil)` while the current buffer is still the GMS buffer. The modified flag of the GMS buffer, not of the LST buffer, is therefore cleared, and Emacs may not ask to save unsaved changes in the GMS file. This was found by reading the code while working on the `gams-ol-refresh` item and has not been checked by running it. It was confirmed by running it, and `set-buffer-modified-p` is now called in the LST buffer with `with-current-buffer`. The ERT test `gams-mode-test-jump-to-lst-keeps-gms-modified` was added.
- (Fixed) In the select-item mode of GAMS-OUTLINE, `INF` has no key to toggle it by type (there are no `gams-os-inf` and `gams-ol-toggle-inf`). `INF` is not shown in the key help of `gams-ol-select-key` or in the menu either. The `INF` line can be toggled with SPC or `j`/`h`. Consider making it consistent with the other types. This was found while working on the `gams-ol-toggle-all-on` item. The variable `gams-os-inf` (`n`, for i*n*f; `i` is used by `gams-os-on-prev`) and the command `gams-ol-toggle-inf` were added to the keymap, the menu, and the key help, in the same way as the other types. `gams-ol-toggle-func` signaled `wrong-type-argument` when the buffer had no line for the type (for example, when the type was removed from `gams-ol-view-item`); it now shows a message and does nothing. The regexp now also matches the end of the line. The ERT tests `gams-mode-test-ol-toggle-inf` and `gams-mode-test-ol-toggle-func-missing-type` were added (in test/gams-mode-test-new.el).
- (Fixed in gams-mode-new.el) The docstring of `gams-lst-mode` has the same problem as that of `gams-ol-mode`: the number of spaces after each `\\[...]` matches the length of the command name, so the descriptions are not aligned (no tabs are used; only spaces). It also has no `\\<gams-lst-mode-map>`, so all keys are shown as "M-x ..." when `C-h f gams-lst-mode` is used outside GAMS-LST buffers (`?` and `C-h m` in a GAMS-LST buffer show the keys correctly). It can be fixed in the same way. This was found while working on the docstring of `gams-ol-mode`. `\\<gams-lst-mode-map>` was added before the first key line, and spaces were inserted according to the displayed key names so that the descriptions start at column 10 (the longest key is `<delete>`, with 8 characters). All key lines, including those of the scrolling and page scrolling commands, were changed. If a key is rebound to a longer one, for example with `gams-lk-1` to `gams-lk-5`, its line is no longer aligned. The docstring also said "\\[scroll-down] or DEL", but `gams-lst-mode-map` does not define DEL, so DEL runs the global `delete-backward-char` and signals "Buffer is read-only"; "or DEL" was removed (see the item on DEL below). No key bindings were changed. The ERT test `gams-mode-test-lst-mode-docstring` was added (in test/gams-mode-test-new.el).
- (Fixed) The reference card (`doc/refcard-gams.tex`) says "1  Widen the window." in GAMS-OUTLINE mode, but `delete-other-windows` is bound to `a`. This was found while working on the `recenter` item. Comparing the section line by line with `gams-ol-mode-map` showed other differences: the descriptions of `t` and `T` were swapped (`T` is `gams-ol-select-item` and `t` is `gams-ol-item`); nothing is bound to `N` and `P` (show the content of the next/previous item), and the commands have been removed; DEL in `M-v/DEL` is not bound (see the item on DEL below). These were fixed (`1` to `a`, `t` and `T` swapped, the lines of `N` and `P` removed, and `M-v/DEL` to `M-v/Delete`). The keys that were not listed were added: `r` (`gams-ol-refresh`), `[/]` (move the mark to the previous/next line), `,/.` (the beginning/end of the buffer), and `D,F,G,H,J,K` (page scrolling). Only the section of GAMS-OUTLINE mode was changed; the version and the date were not changed (see the item on the whole reference card). It was confirmed with pdflatex of TeX Live 2026 that the card still fits on one page. `doc/refcard-gams.pdf` was not rebuilt. Note that pdflatex of Cygwin did not typeset this file correctly (the commands were output as text).
- (Fixed in gams-mode-new.el) In GAMS-LST mode, DEL (Backspace) runs the global `delete-backward-char` and signals "Buffer is read-only", because `gams-lst-mode-map` does not define DEL. Consider binding DEL to `scroll-down`, as in view-mode (this adds a new key, so it is a user-visible change). Check the other modes, such as GAMS-OUTLINE mode, too. This was found while working on the docstring of `gams-lst-mode`. GAMS-OUTLINE mode does not define DEL either (confirmed while fixing the reference card). The section of GAMS-LST mode in the reference card still says `M-v/DEL`; if no binding is added, fix it when the whole reference card is updated. A check of all keymaps showed that only GAMS-LST and GAMS-OUTLINE modes bind `<delete>` to `scroll-down`; the other modes do not bind `scroll-down` at all. As in view-mode, special-mode, and Info, DEL was also bound to `scroll-down` in these two modes (the binding of `[delete]` was kept). In GUI, Backspace also works, because `<backspace>` is not bound and is translated to DEL. When DEL is bound, `\\[scroll-down]` is shown as `DEL` instead of `<delete>`, so the spaces in the docstrings of `gams-lst-mode` and `gams-ol-mode` were adjusted for `DEL`. `gams-ol-help` already said "DEL Scroll down the OUTLINE buffer.", which is now correct. In the reference card, `M-v/DEL` in the section of GAMS-LST mode was kept, and `M-v/Delete` in the section of GAMS-OUTLINE mode, which was changed in the reference card item, was changed back to `M-v/DEL`. The ERT test `gams-mode-test-del-scrolls-down` was added, and `gams-mode-test-ol-mode-keys` and `gams-mode-test-lst-mode-docstring` now check the line of Scroll down (in test/gams-mode-test-new.el). In a terminal (`emacs -nw`), the Delete key often sends `<deletechar>`, and then the binding of `[delete]` does not work either. This was not checked in a terminal.

Found in group 6 (MODLIB):

- (Fixed in gams-mode-new.el) `gams-modlib-search-library` also searches the program files of the items, but it makes the file name directly from `(cdr (assoc "file" ele))`. For an item with several files, the name becomes something like "a.gms,b.inc", the file is not found, and it is not searched. Even the main file was not searched. In GAMS 54, the items with several files are 56 in gamslib, 222 in testlib, 80 in datalib, and 36 in finlib. Besides `.inc` and `.gms`, the second and later files include binary files such as `.gdx`, `.xlsx`, and `.accdb`, and names that do not exist, such as `tricclib.LIBSTEM`. The new function `gams-modlib-search-file-list` returns only the main file (the first file, whose extension may be a number) and the files whose extension is gms or inc (case is ignored), and these files are searched in order until a match is found. Binary files are not read. The existing `gams-modlib-get-filename-list` is used to split the file names, and the paths are made with `expand-file-name`. Searching gamslib for "solveLink" now finds 29 items by their program files instead of 22. Items that share an include file match together. The ERT tests `gams-mode-test-modlib-search-file-list` and `gams-mode-test-modlib-search-multiple-files` were added (in test/gams-mode-test-new.el).
- (Fixed in gams-mode-new.el) `gams-modlib-extract-current-item` makes the file name with `(concat dir fname)`, so the extracted file cannot be opened if the directory name entered does not end with `/`. Also, `gams-modlib-extract-current-item` and `gams-modlib-extract-marked-items` pass t as MUSTMATCH to `read-file-name`, so a file is accepted instead of a directory. `read-file-name` never returns nil, so `(when dir ...)` in `gams-modlib-extract-marked-items` has no effect. `read-directory-name` and `file-name-as-directory` could be used. The new function `gams-modlib-read-extract-dir` now reads the directory with `read-directory-name` instead of `read-file-name`. The input is normalized with `file-name-as-directory` and `expand-file-name`, and if the directory does not exist, the user is asked with `y-or-n-p` whether to create it with `make-directory` (the extraction is canceled if not). If a file name is entered, the extraction is canceled. The extracted file is opened with `(expand-file-name fname dir)`. `(when dir ...)` in `gams-modlib-extract-marked-items` is now meaningful, because the value is nil when the user chooses not to create the directory. The ERT tests `gams-mode-test-modlib-read-extract-dir` and `gams-mode-test-modlib-extract-current-item-opens-file` were added.
- (Fixed in gams-mode-new.el) When a directory is not found, `gams-model-library` calls `(message "%s does not exist." dir)` while dir is nil, so "nil does not exist." is shown. A check showed that the problem was not only the message. Because `gams-modlib-display` and `gams-modlib-mode` after `(if (not dir) (message ...) ...)` were outside the `if`, pressing the key of a library that is not in the prompt (such as `p`) erased the current buffer (for example, a GMS file) and put it in GAMS-MODLIB mode (reproduced in batch mode). If the directory is not found, "The library directory psoptlib_ml is not found in ..." is now shown and nothing is done. If the summary file (.glb) does not exist, a message is shown instead of creating an empty library buffer. The usual message (`gams-modlib-mess`) is shown only when a library is displayed. The ERT tests `gams-mode-test-modlib-missing-library-keeps-buffer` and `gams-mode-test-modlib-missing-summary-file-keeps-buffer` were added.
- (Fixed in gams-mode-new.el) `gams-modlib-create-alist` reads the number of columns with the regexp `Columns = \([0-9]\)`, so only the first digit is read if there are ten or more columns. The regexp was changed to `Columns = \([0-9]+\)`. The .glb files of GAMS 54 have 4 to 6 columns, so there was no actual problem. The ERT test `gams-mode-test-modlib-create-alist-columns` was added.
- (Fixed in gams-mode-new.el) `gams-modlib-show-code-buffer-height` and `gams-modlib-show-exp-buffer-height` are never set, so they are always nil (the frame is split in half). Since the variables work if the user sets them, they were kept, and their docstrings now explain the value (the number of lines of the window that lists the models; nil splits the frame in half) and that they can be set in the init file. The behavior was not changed.
- (Fixed in gams-mode-new.el) `gams-modlib-extract-files-internal` is `(interactive)` but takes required arguments. Also, `(setq lib lib)` does nothing. (The `(interactive)` part was fixed together with the other such commands found in group 4. The `(setq lib lib)` part remains.) `(setq lib lib)` was removed.
- (Fixed) `gams-modlib-extract-current-item` and other commands use `read-char` for confirmation, so any key other than `y` means "no". They were changed to `y-or-n-p` together with the other confirmations in group 3.
- (Fixed in gams-mode-new.el) Spelling mistake "Scroll pgae down" in the menu. `gams-modlib-help` does not mention J and K (scrolling by a page). The spelling mistake was fixed to "Scroll page down", and J and K were added to `gams-modlib-help`. Comparing the help with the keymap showed that these two were the only keys missing. The ERT test `gams-mode-test-modlib-help-page-scroll` was added.

Found in group 7 (LXI):

- (Fixed in gams-mode-new.el) `gams-lxi-mode-start` sets `gams-lxi-gms-file` to `(buffer-file-name)` of the GAMS-LXI buffer, which is nil. This variable is not used anywhere. `gams-lxi-mode-start` now sets it to `(buffer-file-name gms)`, so that the GMS file name is kept. The value is used to open the GMS file again after the GMS buffer has been killed (see the next item). The docstring of the variable was fixed. The ERT test `gams-mode-test-lxi-mode-start-gms-file` was added.
- (Fixed in gams-mode-new.el) `gams-lxi-jump-to-gms-file` checks only whether `gams-lxi-gms-buffer` is nil and does not check `buffer-live-p`. If it is called after the GMS buffer is killed, it calls `switch-to-buffer` on the killed buffer and signals an error. Also, the file name cannot be obtained from the killed buffer, so reopening the GMS file does not work either. When `gams-lxi-gms-buffer` is nil, the file name is also nil, so the prompt (changed in group 3) shows "Open nil?", and answering "yes" makes `file-exists-p` signal an error. `(when g-buf (switch-to-buffer g-buf))` in `gams-lxi-quit` has the same problem with a killed buffer. `gams-lxi-jump-to-gms-file` now switches to the GMS buffer if it is live, and asks whether to open `gams-lxi-gms-file` again if it has been killed. The opened buffer is set to `gams-lxi-gms-buffer`. If the file name is unknown, a message is shown without asking, and a message is also shown if the file does not exist. `gams-lxi-quit` and `gams-lxi-update` now also check `buffer-live-p` (`r` signaled an error after the GMS buffer had been killed). GAMS-LXI-VIEW mode had the same problem, so `gams-lxi-view-quit` and `gams-lxi-back-to-lxi` now check `buffer-live-p` too (`get-buffer` does not return nil for a killed buffer). The ERT tests `gams-mode-test-lxi-jump-to-killed-gms-buffer`, `gams-mode-test-lxi-jump-to-unknown-gms-file`, `gams-mode-test-lxi-killed-gms-buffer-no-error`, and `gams-mode-test-lxi-view-killed-lxi-buffer-no-error` were added.
- (Fixed in gams-mode-new.el) `gams-lxi-calculate-region` corrects the beginning of the region with `(< beg 0)`, but the beginning is not corrected when `beg` is 0 (`(< beg 1)` is probably correct). The region is now corrected with `(< beg 1)`, and `end` is extended by `(- 1 beg)` (in two places). When `beg` was negative, `end` was extended by `-beg`, which was one line short. This is used only if the LST file has more lines than `gams-lxi-maximum-line` (one million by default). The ERT test `gams-mode-test-lxi-calculate-region` was added.
- (Fixed in gams-mode-new.el) `gams-lxi-show-item-process` builds the shell command without quoting the LST file name, so it fails for paths that contain spaces. `gams-lxi-import-command-name` is now run directly with `call-process`, not through the shell, as in `gams-lxi-create-lxi-file`, and the line numbers and the LST file name are passed as separate arguments. The ERT test `gams-mode-test-lxi-show-item-process-spaces` was added.
- (Fixed in gams-mode-new.el) `gams-lxi-scroll` and `gams-lxi-scroll-down` are not bound to any key and are not called from anywhere. `gams-lxi-scroll`, `gams-lxi-scroll-down`, and `gams-lxi-scroll-sub`, which was called only by them, were removed. Scrolling in GAMS-LXI mode uses `gams-lst-scroll-*` with `d`, `f`, and so on. The ERT test `gams-mode-test-lxi-unused-scroll-commands-removed` was added.
- (Fixed in gams-mode-new.el) Spelling mistakes in messages: "Foled all items." and "Unfoled all items." (`gams-lxi-fold-all-items` and `gams-lxi-unfold-all-items`). The message "LXI (GLX) file is not created.  See ..." in `gams-lxi-create-lxi-buffer` ends in the middle of a sentence. The messages were fixed to "Folded all items." and "Unfolded all items.". SIL (`gams-sil-fold-all-items` and `gams-sil-unfold-all-items`) had the same spelling mistakes, which were fixed too. In addition, `gams-lxi-create-lxi-buffer` went on after the message when the LXI file was not created, signaled an error when reading the LXI file, and left an empty GAMS-LXI buffer. The LXI file is now created or updated before the GAMS-LXI buffer is created, and if it is not created, "The LXI file FILE is not created.  Check `gams-lxi-command-name'." is shown and nothing else is done. The ERT tests `gams-mode-test-lxi-sil-fold-messages` and `gams-mode-test-lxi-file-not-created` were added.
- (Fixed in gams-mode-new.el) `gams-lxi-help` does not mention the scroll keys (d, f, g, h, j, k, and so on) or `r` (`gams-lxi-update`). Lines for `r` (update the buffer if the LST file has been updated), `d/f` and `D/F` (scrolling the GAMS-LXI-VIEW buffer), and the other scroll keys were added. The ERT test `gams-mode-test-lxi-help-keys` was added.

- (Fixed in gams-mode-new.el) 17-7-8: With an empty LXI file, which gamslxi.exe leaves when it crashes, `gams-lxi-create-item-list` signaled `(wrong-type-argument integer-or-marker-p nil)`. The empty file was newer than the LST file, so it was never created again. `gams-lxi-create-lxi-file` now deletes the LXI file if the program fails or is interrupted with C-g, and an empty LXI file (checked with the new function `gams-lxi-file-usable-p`) is created again. If it is still missing or empty, "The LXI file FILE is not created or empty.  Check `gams-lxi-command-name'." is shown and the processing stops. The original idea of stopping also when "line=[N]" is missing was not used, because gamslxi has not written it since 1868326 (2018-02-05), and all LXI files would be rejected. Without it the total number of lines was 0, percentages such as "inf%" were shown, and the whole LST file was loaded even if it had more lines than `gams-lxi-maximum-line`. The lines of the LST file are now counted with the new function `gams-lxi-count-lst-lines`. The ERT tests `gams-mode-test-lxi-empty-file`, `gams-mode-test-lxi-file-without-total-line`, `gams-mode-test-lxi-item-list-total-line`, `gams-mode-test-lxi-count-lst-lines`, and `gams-mode-test-lxi-create-file-failure` were added. The problem in gamslxi itself is item 17-7-9 in TODO.md.

### TODO 18. Items of a display statement in GAMS-OUTLINE mode (fixed)

- (Fixed) GAMS-OUTLINE mode did not show the items after a string in a display statement, such as `display "Initail values", wone.l, wtwo.l;` in `sample_gams_code/outline-sample.gms`. GAMS writes "----" only on the line of the first element, and `gams-ol-make-alist-lisp` searched the lines below it only if the first element was a parameter, a variable, or an equation, and only for items of the same type. Items of a different type from the first one, such as a variable after a parameter, were therefore not shown either. The new function `gams-ol-display-sub-items` returns the SET, PARAMETER, VARIABLE, and EQUATION lines up to an empty line, a page break, or the next "----", and `gams-ol-make-alist-lisp` calls it for every display output. The type names are matched only in upper case, so that a string that begins with, for example, "parameter" is not mistaken for an item. The number of items for `outline-sample.lst` increased from 1645 to 1975; no items were lost. The ERT tests `gams-mode-test-ol-display-string-first`, `gams-mode-test-ol-display-mixed-types`, `gams-mode-test-ol-display-special-comment`, `gams-mode-test-ol-display-strings-not-items`, and `gams-mode-test-ol-display-region` were added. This was not checked on Emacs 25.1 or interactively in the OUTLINE buffer.

### TODO 19. Follow-ups of requiring Emacs 27.1 (done items)

- (Done) Emacs 27.1 was tested. On 2026-12-16 the byte-compile and the 94 ERT
  tests passed on 27.1 in CI (5b7a70c), and also on Emacs 27.1, 28.1, and 31.1 on
  Windows.
- (Fixed in README.md, doc/gams-mode.texi, and BUGS_PROBLEMS.md,
  2026-12-17) The documents now say that GAMS mode requires Emacs 27.1 or later.
  README.md and the manual also say that `setopt`, which is used in the
  examples, needs Emacs 29.1, and that `setq` can be used in older versions.
- (Fixed in gams-mode.el, 2026-12-17) Removed code for Emacs versions that
  are no longer supported: the branches for XEmacs and Emacs 22 or earlier in
  gams-compatible-face, and the fboundp checks of find-image (two places),
  make-frame, and comment-or-uncomment-region. The fboundp check of
  w32-shell-dos-semantics and the defvar of thing-at-point-file-name-chars were
  kept on purpose.

### TODO 21. The message for an unreadable template file does not show the line (fixed)

- (Fixed in gams-mode.el, 2026-12-17) If a parenthesis or a string was not
  closed in the template file, `gams-temp-load-template-file` showed "End of file
  during parsing:  *temp*". It now shows the line of the innermost unclosed
  parenthesis or string, which the new function `gams--template-unclosed-line`
  finds. The line where the expression begins, which is shown for the user data
  file, is not useful here, because the whole file is one list. The line of an
  invalid read syntax is also shown. The ERT test
  `gams-mode-test-load-template-file-error-lines` was added.

### TODO 20. Let GAMS create the LXI file, and stop using gamslxi.exe (done items)

- (Fixed in gams-mode.el, 2026-12-17) `gams-lxi` reads the LXI file that GAMS
  creates with the option `IDE=1`. The user adds the option to
  `gams-process-command-option` or with `gams-option`; GAMS mode does not add it.
  If the LXI file does not exist or is older than the LST file, a message asks
  the user to run GAMS with `IDE=1`.
  - The line numbers of display items, which GAMS writes 1 to 3 lines too small,
    are corrected by `gams-lxi-goto-item`.
  - The whole LST file is loaded, whatever its size. With 1.26 million lines (26
    MB), showing the first item took 0.4 seconds or less, and other items about
    0.1 seconds.
  - Strings that GAMS cuts in the middle of a Japanese character are read.
  - The LST file is loaded again after the LXI file has been updated. An old
    GAMS-LXI-VIEW buffer was used before.
  - `gams-process-error-regexp` also matches the log with `IDE=1`.
  - `gams-lxi-command-name`, `gams-lxi-import-command-name`, and
    `gams-lxi-maximum-line` are obsolete and have no effect.
  - Checked with GAMS 50, 53, and 54 on Windows.
- (Done, 2026-12-17) The folder `lxi`, which had the programs and their source
  files, was removed. `gams-lxi-sample.gms` was moved to `sample_gams_code`.
- 17-7-9 (problems of `gamslxi.c` and `gamslxi-import.c`) is no longer needed,
  because the programs are not used.

### TODO 17-3-13. The reference card is out of date (fixed)

- (Fixed in doc/refcard-gams.tex, 2026-12-17) All sections were checked
  against the keymaps, and the date was updated. In the GAMS mode section,
  `M-g M-g`, which is not bound, was removed, `C-c C-x` was corrected (it opens a
  GDX file), and `F12`, `C-c C-,`, `S-TAB`, and the `C-c C-:` keys were added. In
  the GAMS-LST mode section, `b`, `Q`, `t(T)`, `C-c C-x`, and the page scroll
  commands were added. GAMS-SIL, GAMS-LXI, and GAMS-MODLIB modes are not on the
  card, which is kept to one page.

### TODO 23. `gams-lxi` has no key (fixed)

- (Fixed in gams-mode.el, 2026-12-17) `gams-lxi` is now bound to `C-c C-b`.
  `C-c C-x` was bound to `gams-lxi` and then to `gams-open-gdx` (since b4bcabe,
  2025-01-06), so only the latter worked. `C-c C-x` stays `gams-open-gdx`.
  README.md, the manual, the reference card, and `gams-lxi-sample.gms` describe
  the new key. Added the ERT test `gams-mode-test-lxi-key`.

### TODO 22. Wrong key bindings in README.md and the manual (fixed)

- (Fixed in README.md and doc/gams-mode.texi, 2026-12-17) The keys in
  README.md and the manual were checked against the keymaps.
  - `README.md`: `C-c C-;`, `C-c M-;`, and `l` (GAMS-LST mode) were corrected,
    and `M-;` was added.
  - The manual: wrong keys and descriptions were corrected, and keys that do not
    exist (`O` and `g` for reverting in GAMS-LST mode) were removed. Missing keys
    such as `M-;`, `C-c C-y`, `C-c C-,`, `t`, `T`, `Q`, and the page scroll
    commands were added. Function and variable names that do not exist (19
    places) were corrected. GAMS mode is activated automatically only for
    `.gms` files, not for `.inc` files.

### TODO 24. The default of `gams-inlinecom-symbol-end-default` is wrong (fixed)

- (Fixed in gams-mode.el, 2026-12-17) It was "/", but it should be "*/".
  060c6ea (2024-10-25), which removed the leading "*" of docstrings, also removed
  the "*" of this value. GMS buffers without `$inlinecom` use the default, so
  `C-c M-;` inserted "/*/", and "/* a/b */" was fontified only up to the first
  slash after "/*". Added the ERT test
  `gams-mode-test-inline-comment-default-symbols`.

### TODO 25. Small corrections before releasing version 8.0 (done)

- (Fixed in README.md and doc/gams-mode.texi, 2026-12-17) The default of
  `gams-process-command-option` in `README.md`, and the copyright years in the
  manual.
- (Done, 2026-12-17) `gams-mode.el` and `CHANGELOG.md` were stored with CRLF in
  the repository (since 7.1 or earlier), and `package-install-file` of Emacs 27.1
  failed for such a file ("Package lacks a "Version""). They are now stored with
  LF (96aacf0). The contents did not change.

### TODO 26. CI fails with the snapshot of Emacs (fixed)

- (Fixed in test/gams-mode-test.el, 2026-12-17) The ERT step of the snapshot build
  had failed since 5220682, because the tests of GAMS-LXI mode changed the frame
  width with `set-frame-width`, which signals "Cannot set width of tty root frame"
  in the snapshot. The width is now changed only if the frame is narrower than 80
  columns, as in Emacs 27.1 in batch mode. It was not a problem of gams-mode.el.
  CI succeeded with Emacs 27.1 and the snapshot (c38f19c).

### TODO 27. Keys set by users in `gams-mode-map` are overwritten (GitHub issue #21, item 2) (fixed)

- (Fixed in gams-mode.el, 2026-12-17) `gams-mode` called `gams-mode-key-update`
  each time it was activated, and the default keys came back even if the user had
  changed or removed them. `gams-init-setting` overwrote `TAB`, `RET`, `M-q`, and
  `$` in the same way. The keys are now set once when gams-mode.el is loaded.
  Changes of `gams-choose-font-lock-level-key`, `gams-indent-on`, and
  `gams-insert-dollar-control-on` after loading are still reflected by the new
  function `gams--update-mode-option-keys`, which does not change keys that the
  user has bound to other commands. `gams-mode-key-update` was kept, and sets all
  the keys to the default. Added five ERT tests.

### TODO 31. `gams-lst-jump-to-error-file` stops at an error line quoted in a comment (fixed)

- (Fixed in gams-mode.el, 2026-12-26) The regexp in `gams-lst-jump-to-error`
  had no `^`, so it matched an indented text such as `****  $140` in a comment of
  the program in the echo print. `gams-lst-jump-to-error-file` then did not find
  the `**** LINE` line of the real error, and showed "Error place is not found!".
  The regexp now matches only at the beginning of a line, as in
  `gams-lst-view-error`. Added three ERT tests (test/gams-mode-test.el).

### TODO 32. Jump to execution errors in include files (fixed)

- (Fixed in gams-mode.el, 2026-12-26) `gams-lst-jump-to-input-file-2`
  searched only the main input file. It now finds the file and the line from the
  Include File Summary, so it can jump to a place in an include file. It also
  works on a line such as `**** Exec Error at line N`.
- (Fixed in gams-mode.el, 2026-12-26) `gams-lst-create-file-list` put the
  INCLVL column of GAMS 53 and later into the file name, and looped forever if the
  LST file ended in the middle of the table.
- (Fixed in gams-mode.el, 2026-12-26) `gams-lst-jump-to-line` matched numbers
  in comments and longer numbers that start with the same digits, and moved to
  the beginning of the buffer if the line was not in the LST file.
- Added eight ERT tests (test/gams-mode-test.el).
- Remaining limitation: if GAMS skipped lines in the file and the line cannot be
  compared with the echo print ($offlisting, or `%v%` replaced by its value), the
  file is correct but the line is only estimated. A message tells this.

### TODO 33. The nesting level is missing in the Include File Summary (fixed)

- (Fixed in gams-mode.el, 2026-12-26) `gams-lst-file-summary` did not show the
  nesting level of include files for the LST files of GAMS 53 and later. Older
  versions print dots before the file name, but new versions print the column
  INCLVL, which was skipped (see TODO 32). `gams-lst-create-file-list` now returns
  the level as the seventh element, and the summary shows it in the column INCLVL
  for both formats. The dots are removed from the file name.
- (Fixed in gams-mode.el, 2026-12-26) `gams-lst-file-summary` showed an existing
  summary buffer again without updating it, even if the LST file had been changed.
  The summary is now made again each time.
- Added two ERT tests and changed two tests for the new element.

<!--
--------------------
Local Variables:
fill-column: 80
mode: markdown
End:
-->

