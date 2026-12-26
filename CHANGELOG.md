<!--
Author: Shiro Takeda
Maintainer: Shiro Takeda
-->

----------------------------------------------------

Change logs of GAMS mode.
====================================================

Version 8.2
----------------------------------

* `gams-lst-jump-to-error-file` now jumps to the real error even if a
  comment in the program quotes an error line such as `****  $140`. It
  took the quoted line for an error and showed "Error place is not
  found!". `gams-lst-jump-to-error` now finds error lines only at the
  beginning of a line, as `gams-lst-view-error` does.
* Rename `gams-lst-jump-to-input-file-2` (`b` in GAMS-LST mode) to
  `gams-lst-jump-to-source`, because it no longer jumps only to the main
  input file (see the next item). The old name still works as an
  obsolete alias.
* `gams-lst-jump-to-source` can now jump to an execution error in an
  include file. It finds the file and the line from the Include File
  Summary of the LST file. It searched only the main input file. It also
  works directly on a line such as `**** Exec Error at line 32`. If the
  line cannot be checked with the LST file, a message tells that it may
  be different.
* `gams-lst-jump-to-line` no longer jumps to a number in a comment or to
  a longer number that starts with the same digits. If the line is not
  shown in the LST file, it now shows a message and does not move the
  cursor.
* `gams-lst-file-summary` can now open files with the LST files of GAMS
  53 and later, which have the new column INCLVL. The column was taken
  for a part of the file name. An LST file that ends in the middle of
  the table no longer causes an infinite loop.
* `gams-lst-file-summary` now shows the nesting level of include files
  in the column INCLVL for the LST files of both old and new versions of
  GAMS. Old versions show the level with dots before the file name.
* `gams-lst-file-summary` now updates the summary buffer each time. It
  showed the old summary again even if the LST file had been changed.
* Add the new command `gams-jump-to-master-file` (`C-c C-u` in GAMS
  mode). It jumps from an included file to the master file specified by
  `* gams-master-file:`, for example after `gams-lst-jump-to-source` has
  jumped to an error in an include file.
* Correct the master file in `include-sample-2.gms`.
* Update the reference card (`doc/refcard-gams.tex` and `.pdf`). Add
  `C-c C-u` in GAMS mode, and correct the descriptions of `b` and `i` in
  GAMS-LST mode.

Version 8.1
----------------------------------

* Keys that users change or remove in `gams-mode-map` are now kept. They
  were set to the default again each time a GMS file was opened. The
  default keys are now set once when gams-mode.el is loaded (item 2 of
  issue #21). Changes of `gams-choose-font-lock-level-key`,
  `gams-indent-on`, and `gams-insert-dollar-control-on` after loading are
  still reflected. `gams-mode-key-update` sets all the keys to the
  default.
* If `gams-insert-dollar-control-on` is changed back to nil, `$` now
  inserts a dollar sign again.
* Keys that users bind to `newline-and-indent` in `gams-mode-map` are no
  longer replaced with `gams-newline-and-indent`.
* Update BUGS_PROBLEMS.md. The example for the TAB key caused an error
  in `init.el`, and now uses `gams-mode-hook`. File names with spaces and
  parentheses can be used, but those with commas cause problems.
* The default value of `gams-gamslib-command` is now correct if
  `gams-system-directory` does not end with a slash. It was, for example,
  "c:/GAMS/54gamslib" if `gamslib` was not in PATH.
* Correct `gams-setting-sample.el`. Some examples caused errors or had no
  effect: `linum-mode`, which new versions of Emacs do not have,
  `gams-ol-view-next` and `gams-ol-view-prev`, which do not exist,
  `gams-docs-directory`, `gams-gamslib-command`, and `indent-tabs-mode`.
  Wrong default values and old descriptions are also corrected.
* Correct the variable name `jit-lock-chunk-size` in an example in
  README.md. It was `jit-log-chunk-size`, which has no effect.
* The GAMS process buffer now finds errors while GAMS is running. They
  were found only after GAMS had ended.
* The line that GAMS updates while it runs, such as
  `--- model.gms(12) 68 Mb  5 secs`, now stays on one line in the GAMS
  process buffer. GAMS rewrites this line after a carriage return, which
  was kept in the buffer, so each update was added to the line or shown
  on a new line.
* `gams-use-process-filter` is obsolete and has no effect, and the
  function `gams-process-filter` is removed. The output of GAMS is always
  handled by `compilation-filter`.
* In the GAMS process buffer, lines that show the memory use and the
  time of GAMS, such as `--- model.gms(12) 4 Mb`, are now shown as notes.
  `next-error` skips them unless `compilation-skip-threshold` is 0.
* Errors in files included with `$include` or `$batInclude` now lead to
  the included file. The markers of nested files (`>` and dots) at the
  beginning of the line were taken as a part of the file name.
* Errors and notes are now highlighted in the GAMS process buffer when
  `global-font-lock-mode` is enabled. `gams-ps-mode` disabled Font Lock.
* Add the option `gams-enable-compilation-matchers`. If it is non-nil,
  GAMS errors and notes are also recognized in other compilation
  buffers, for example when GAMS is run through a Makefile with
  `M-x compile`. By default, they are recognized only in the GAMS process
  buffer, as in version 8.0. Set the option with Customize or `setopt`.
  It takes effect when gams-mode.el is loaded. To use it before a GMS
  file is opened, add this to your settings:
  `(with-eval-after-load 'compile (require 'gams-mode))`.
* The error matcher is renamed from `gams` to `gams-error`, and the new
  matcher of notes is named `gams-note`. If you added `gams` to
  `compilation-error-regexp-alist` as described for version 8.0, set
  `gams-enable-compilation-matchers` to t instead.
* gams-mode.el loads about four times faster (0.04 s instead of 0.16 s
  with `emacs -Q` and Emacs 31.1). It no longer loads `compile`,
  `browse-url`, and `find-lisp`, which loaded about 30 other libraries,
  such as `url`, `comint`, and `dired`. `compile` is now loaded when GAMS
  is run, and `browse-url` when the manual is opened. `find-lisp` was not
  used. If your settings use functions or variables of these libraries in
  `gams-mode-hook` without loading them, add `(require 'compile)` or
  `(require 'browse-url)` to them.
* `S-TAB` (`gams-orglike-global-cycle`) now works in a terminal. Terminals
  send `<backtab>` for `S-TAB`, which was not bound. `<backtab>` is now
  bound in GAMS mode together with `<S-tab>`. To remove the key, unbind
  both.
* `sample_gams_code/gams-lxi-sample.gms` now uses `@`, the default value
  of `gams-special-comment-symbol`, for special comments such as
  `display "@ Loop starts here.";`. It used `com:`, which was the old
  default, so these lines were not shown as headlines in GAMS-SIL mode
  and GAMS-OUTLINE mode.
* The coding system of gams-mode.el is now `utf-8` instead of
  `utf-8-dos`. Git stores the file with LF and checks it out with the
  line ends of each system, but `utf-8-dos` made Emacs save it with CRLF
  on all systems. Emacs now keeps the line ends of the file. The same
  change is made in BUGS_PROBLEMS.md, CHANGELOG.md,
  `sample_gams_code/gams-sample-ja.gms`, and
  `sample_gams_code/outline-sample-ja.gms`.
* The remaining major modes are now defined with `define-derived-mode`
  (issue #24). `gams-lst-mode` has `special-mode` as its parent. LST
  buffers are no longer put in `view-mode` when `view-read-only` is non-nil. `view-mode` replaced
  keys of `gams-lst-mode-map`, such as `o`. The keys of
  `gams-lst-mode-map` keep priority over those of `special-mode-map`,
  but the other keys of `special-mode` now work: digits and `-` give
  prefix arguments, `<` and `>` go to the beginning and the end of the
  buffer, and letters without a command are undefined.
  `special-mode-hook` now runs before `gams-lst-mode-hook`, and
  `gams-lst-mode-hook` runs after Font Lock is set up, so a change of
  `gams-lst-font-lock-level` in the hook does not affect the first
  fontification.
  The other newly converted modes are `gams-sil-mode`, `gams-sil-select-mode`,
  `gams-sil-item-mode`, `gams-ol-mode`, `gams-ol-select-mode`,
  `gams-ol-item-mode`, `gams-lxi-mode`, `gams-lxi-view-mode`,
  `gams-opt-select-mode`, `gams-command-select-mode`, `gams-ifs-mode`,
  `gams-template-mode`, `gams-temp-cont-mode`, `gams-sid-tree-mode`,
  and `gams-modlib-mode`. Each mode now has a hook named after it, such
  as `gams-modlib-mode-hook`, that runs once, after the mode is set up.
  Only the hooks of the SIL, OUTLINE, and LXI modes existed before.
  `gams-sil-mode-hook` now runs when the buffer is already read-only,
  and `gams-ol-mode-hook` runs after Font Lock is set up. A mode
  function takes no argument, so the select, item, and OUTLINE modes no
  longer take the other buffer. Their callers now store it in
  `gams-sil-silbuff`, `gams-sil-item-sil-buffer`, `gams-ol-olbuff`,
  `gams-ol-item-ol-buffer`, `gams-ol-lstbuf`, `gams-opt-gms-buffer`, and
  `gams-command-gms-buffer` after the mode starts, so these variables
  are still nil when the hooks run. The modes that were not commands,
  such as `gams-ol-mode`, can now be called with `M-x`, but they are
  meant to be started by the commands that make their buffers.
  `gams-sid-tree-mode` now has a keymap, `gams-sid-tree-mode-map`, which
  has no keys.
  `gams-lxi-mode` and `gams-lxi-view-mode` have `special-mode` as their
  parent, like `gams-lst-mode`. The keys of their keymaps keep priority
  over those of `special-mode-map`, but the other keys of `special-mode`
  now work, and `special-mode-hook` runs before their hooks.
  The keys of `gams-lxi-mode-map` and `gams-lxi-view-mode-map` that users
  change or remove are now kept. `gams-lxi-mode` set the default keys
  again each time it started. The keymaps are now created with their
  default keys when gams-mode.el is loaded, and the functions
  `gams-lxi-mode-key-update` and `gams-lxi-view-mode-key-update` are
  removed. To remove a key completely, bind it to `ignore`: if you bind
  it to nil, the key of `special-mode-map` is used.
  The keymap of TEMPLATE-EDIT mode is renamed from
  `gams-template-edit-map` to `gams-template-edit-mode-map`, the name
  that `define-derived-mode` uses. The old name is an obsolete alias.
  `define-derived-mode` also created an empty `gams-template-edit-mode-map`,
  so keys bound in it had no effect. The keymap now inherits from
  `prog-mode-map`, as in GAMS mode, so keys such as `C-M-q` work in
  TEMPLATE-EDIT mode. `gams-template-edit-mode-map` is also created with
  its default keys, and `gams-temp-edit-key-update` is removed. Loading
  gams-mode.el again no longer sets the keys that users changed back to
  the default.


Version 8.0
----------------------------------

Main changes for users:

* GAMS mode requires Emacs 27.1 or later.
* Registered data (commands, options, statements, and so on) are saved in
  `gams-user-data-file` ("~/.emacs.d/gams-user-data.txt"). The data in the
  old file "~/.emacs.d/gams-statement.txt" are read, and written to the new
  file on the next save. `gams-statement-file` is an obsolete alias.
* GAMS-LXI mode (`C-c C-b`) uses the LXI file created by GAMS. Run GAMS
  with the option `IDE=1`. `gamslxi.exe` is no longer used.
* Yes/no questions need `y` or `n`. Other keys, such as RET, no longer
  mean "no".
* In the select-item mode of GAMS-SIL and GAMS-OUTLINE modes, `q` quits
  without applying the selection. Use RET to apply it.
* GAMS mode does not load org, and does not add its error regexp to
  `M-x compile`. See below if your settings depend on them.
* `gams-clean-files-and-folders` is removed.
* Many bugs are fixed, for example in quoting file names with spaces, in
  saving templates, and in GAMS-OUTLINE and GAMS-SIL modes.

All changes:

* Fix the default value of `gams-inlinecom-symbol-end-default`. It was
  "/" instead of "*/" since 2024-10-25, so `C-c M-;` inserted "/*/", and
  an inline comment with a slash was fontified only up to the slash.
* Correct the default value of `gams-process-command-option` in README.md.
* `make info` now creates `doc/info/gams-mode.info`, where the `dir` file
  is, instead of `doc/gams-mode.info`. It also works if the lines of
  `doc/gams-mode.texi` end with CRLF. Words were joined in the info file.
* Correct the key bindings in README.md and the manual. `C-c C-;`
  comments or uncomments a region, `C-c M-;` inserts an inline comment,
  and `M-;` inserts an end-of-line comment. In the manual, the keys of
  GAMS-LST mode that do not exist (`O`, and `g` for reverting) were
  removed, missing keys were added, and wrong function names were
  corrected. The manual also said that GAMS mode is activated
  automatically for `.inc` files, but it is only for `.gms` files.
* `gams-lxi` is now bound to `C-c C-b` in GAMS mode. It had no key,
  because `C-c C-x` was also bound to `gams-open-gdx`, which is
  unchanged.
* Update the reference card (`doc/refcard-gams.tex` and `.pdf`). In the
  GAMS mode section, remove `M-g M-g`, which is not bound, correct
  `C-c C-x`, and add `F12`, `C-c C-b`, `C-c C-,`, `S-TAB`, and the
  `C-c C-:` keys. In the GAMS-LST mode section, add `b`, `Q`, `t(T)`,
  `C-c C-x`, and the page scroll commands. The URL is now that of the
  GitHub repository.
* GAMS-LXI mode now uses the LXI file that GAMS itself creates. Run GAMS
  with the option `IDE=1`, which you can add to
  `gams-process-command-option` or with `gams-option`. If the LXI file
  does not exist or is older than the LST file, `gams-lxi` shows a
  message. LXI files created by `gamslxi.exe` should be created again.
* GAMS-LXI mode no longer uses `gamslxi.exe` and `gamslxi-import.exe`.
  The whole LST file is loaded, whatever its size. The variables
  `gams-lxi-command-name`, `gams-lxi-import-command-name`, and
  `gams-lxi-maximum-line` are obsolete and have no effect.
* Remove the folder `lxi`, which had `gamslxi.exe`, `gamslxi-import.exe`,
  and their source files. The sample file `gams-lxi-sample.gms` has been
  moved to the folder `sample_gams_code`.
* GAMS-LXI mode now loads the LST file again after it has been updated.
  The old content could be shown.
* Jumping to errors from the GAMS process buffer now also works if GAMS
  is run with the option `IDE=1`.
* If the template file has a syntax error, such as an unclosed
  parenthesis, the error message now shows the line number. It showed
  only "End of file during parsing:  *temp*".
* README.md and the manual now say that the sample files, such as
  `gams-template.txt` and `gams-setting-sample.el`, are not in the
  MELPA package and can be downloaded from the GitHub repository. The
  manual said that a sample template file ships with the package.
* README.md, the manual, and BUGS_PROBLEMS.md now say that GAMS mode
  requires Emacs 27.1 or later. README.md and the manual also say that
  `setopt`, which is used in the examples, needs Emacs 29.1, and that
  `setq` can be used in older versions.
* Remove code for XEmacs and old versions of Emacs that are no longer
  supported: the branches in `gams-compatible-face` and the `fboundp`
  checks of `find-image`, `make-frame`, and
  `comment-or-uncomment-region`.
* GAMS mode now requires Emacs 27.1 or later. Emacs 25 and 26 are no
  longer supported.
* GAMS-OUTLINE mode now shows all scalar items of a display statement.
  Items after a string (for example, `display "text", x.l;`) and items
  of a different type from the first one (for example, a variable after
  a parameter) were not shown.
* Add an "Assisted-by" line to the header of `gams-mode.el` to show
  that an AI assistant (Claude) was used in the development.
* In GAMS-LXI mode, `i` (`gams-lxi-jump-to-gms-file`) now asks
  whether to open the GMS file again if the GMS buffer has been
  killed. It switched to the killed buffer and signaled an error, and
  it could ask "Open nil?". `r` (`gams-lxi-update`), `q`
  (`gams-lxi-quit`), and `q` and `i` in the GAMS-LXI-VIEW buffer no
  longer signal an error if the GMS or GAMS-LXI buffer has been
  killed.
* GAMS-LXI mode now works with an LST file whose path contains
  spaces, when only a part of a large LST file is loaded.
  `gams-lxi-import-command-name` is run directly, not through the
  shell. The part of the LST file around the item is also calculated
  correctly near the beginning of the file.
* If the LXI file cannot be created, GAMS-LXI mode now shows a message
  and stops. It signaled an error and left an empty GAMS-LXI buffer.
* Remove the commands `gams-lxi-scroll` and `gams-lxi-scroll-down`,
  which were not bound to any key, and `gams-lxi-scroll-sub`.
* Fix spelling in the messages of GAMS-LXI and GAMS-SIL modes ("Foled
  all items." and "Unfoled all items."). The help of GAMS-LXI mode
  (`?`) now shows `r` and the scroll keys.
* Choosing a model library that is not found in `gams-model-library`
  (for example, a key that is not shown in the prompt) no longer
  erases the current buffer and puts it in GAMS-MODLIB mode. A
  message is shown instead. A message is also shown if the summary
  file of the library does not exist.
* When models are extracted from the model library, the directory is
  now read with `read-directory-name`, and the extracted file can be
  opened even if the directory name does not end with a slash. If the
  directory does not exist, you are asked whether to create it.
* The number of columns of a model library is read correctly even if
  it is 10 or more.
* The menu of GAMS-MODLIB mode now says "Scroll page down" (it said
  "Scroll pgae down"), and the help (`?`) shows `J` and `K` (page
  scrolling).
* Searching the model library (`gams-modlib-search-library`) now
  searches the program files of an item that has several files. The
  file names were joined with commas, so no file of such an item was
  searched, not even the main file. The main file and the other files
  whose extension is `gms` or `inc` are searched; other files, such as
  GDX and Excel files, are not.
* Fix the section of GAMS-OUTLINE mode in the reference card
  (`doc/refcard-gams.tex`). `a` (not `1`) widens the window, the
  descriptions of `t` and `T` were swapped, `N` and `P`, which are not
  bound, were removed, and `Delete` (not DEL) scrolls down. `r`, `[`,
  `]`, `,`, `.`, and the page scroll commands (`D`, `F`, `G`, `H`, `J`,
  and `K`) were added.
* The description of GAMS-LST mode (`?` in an LST buffer, or `C-h f
  gams-lst-mode`) now aligns the descriptions with the keys. The keys
  are also shown when `C-h f gams-lst-mode` is used in other buffers;
  they were shown as `M-x ...`. The description of `scroll-down` no
  longer says that DEL can also be used, because DEL is not bound in
  GAMS-LST mode.
* In the select-item mode of GAMS-OUTLINE mode (`T`), `n`
  (`gams-ol-toggle-inf`) now toggles INF items, like the keys of the
  other item types. The key can be changed with `gams-os-inf`. It is
  also shown in the key help and the menu of the select-item mode.
* In the select-item mode of GAMS-OUTLINE mode, the keys of the item
  types (such as `c` for COM) no longer signal an error when the type
  is not listed, for example when it has been removed from
  `gams-ol-view-item`. A message is shown instead.
* Visiting an LST file that has been updated from a GMS buffer (for
  example with `C-c C-v`) no longer clears the modified flag of the
  GMS buffer. `gams-jump-to-lst-sub` called `set-buffer-modified-p`
  in the GMS buffer instead of the LST buffer, so Emacs might not ask
  to save unsaved changes in the GMS file.
* Deleting a registered viewable item combination (`d` in the list of
  combinations of GAMS-OUTLINE and GAMS-SIL modes) now keeps the order
  of the other combinations, and the current combination stays marked
  with `*`. The combinations were renumbered in reverse order, so
  after combinations were deleted and added, their numbers no longer
  followed the order in which they were registered. The current
  combination kept its old number after the renumbering.
* In the select-item mode of GAMS-OUTLINE mode (`T`), `q` now quits
  without applying the selection; use RET to apply it. `q` applied the
  selection like RET.
* The help of GAMS-OUTLINE mode (`?`) now shows `C-l` for recentering,
  instead of `v`, which is not bound. The binding of `l` to `recenter`,
  which was overridden by `gams-ol-widen-one-line`, was removed. The
  description of GAMS-OUTLINE mode (`C-h m`) now aligns the
  descriptions with the keys.
* Fix spelling in messages of GAMS-OUTLINE and GAMS-SIL modes
  ("toogle", "correspoding", and "binded"), and the command name in
  the docstring of `gams-olk-6`.
* Remove the unused function `gams-ol-item-make-number-list`.
* GAMS-OUTLINE mode no longer hangs when a REPORT SUMMARY in the LST
  file is not followed by an empty line or a page break, for example
  in an LST file that ends after it. `gams-ol-report-summary-region`
  did not stop at the end of the buffer. It also stopped at a line
  that begins with `r`, because `\\r` in the regexp matched the
  letter `r`; it now stops at a line with only a carriage return, as
  intended. If no count is found, the item now shows `[]` instead of
  signaling an error.
* In the select-item mode of GAMS-OUTLINE mode, `d` and `f`
  (`gams-ol-toggle-all-on` and `gams-ol-toggle-all-off`) now change
  all item types. They processed only the first nine lines, so the
  last type, `INF` by default, was not changed.
* `r` in GAMS-OUTLINE mode (`gams-ol-refresh`) now recreates the
  GAMS-OUTLINE buffer when the LST file has been updated. The
  condition was inverted: the buffer was recreated when the LST file
  had not changed, and "The LST file is not updated." was shown when
  it had. The new buffer is opened at the point where the old one
  was, and nothing is done if the LST buffer has been killed or the
  LST file has been deleted.
* In MPSGE blocks, a line from which no variable is read, such as a
  declaration continued on the next line in a `$report:` block, no
  longer adds a nil element to the list of identifiers
  (`gams-id-structure`).
* The following internal functions are no longer commands:
  `gams-ol-mode`, `gams-ol-convert`, `gams-ol-make-alist-lisp`,
  `gams-ol-select-mode`, `gams-ci-mode`, `gams-register`,
  `gams-temp-alist-change`, `gams-temp-replace`, and
  `gams-modlib-extract-files-internal`. They take required arguments,
  so calling them with `M-x` signaled an error.
* The list of identifiers (`gams-show-identifier-list`, `C-c C-a`)
  now includes the variables declared in the MPSGE blocks that come
  after `$report:`. Once a `$report:` block was read, the following
  blocks, such as `$sectors:` and `$commodities:`, were also read as
  report blocks, so their variables were not listed.
* In the select-item mode of GAMS-SIL mode (`s`), `q` now quits
  without applying the selection; use RET to apply it. `q` applied the
  selection like RET.
* `gams-sil-select-mode` is no longer a command. It takes a required
  argument, so calling it with `M-x` signaled an error.
* Remove the unused variables `gams-sil-buffers-to-kill` and
  `gams-regexp-declaration-sub`, and the unused functions
  `gams-sil-item-make-number-list`, `gams-in-alias-p`, and
  `gams-sid-search-id-in-current-file`.
* Remove comments copied from reftex that do not apply to
  `gams-sil-get-file-buffer-force`.
* In the list of identifiers (`gams-show-identifier-list`, `C-c
  C-a`), the text shown for `$set`, `$setglobal`, `$goto`, `$label`,
  and `$call` no longer includes the spaces and tabs at the end of the
  line. The regexp in `gams-sil-get-alist-dollar` that should remove
  them matched only a space followed by a tab and kept the match.
* The list of identifiers (`gams-show-identifier-list`, `C-c C-a`)
  now includes the variables declared in the MPSGE blocks
  `$commodity:` and `$consumer:` (singular forms). `\\|` was missing
  between "commodity" and "consumer" in the regexp in
  `gams-sil-get-alist-mpsge`, so these blocks were not recognized.
* Fix loading the template file (`gams-temp-load-template-file`) when
  cl-extra has not been loaded yet, for example in `emacs -Q` without
  a user data file. `read-circle` was bound to nil also while the
  template list was checked, so autoloading cl-extra failed and a
  valid template file was rejected with "Invalid template data". This
  problem was introduced by the fix of template loading in this
  version. `read-circle` is now bound only around `read`. An ERT test
  that loads a template file in a new Emacs process was added.
* The help of GAMS-TEMPLATE mode (`?`) now aligns the descriptions
  with the keys, and shows the keys also when it is opened from
  another buffer with `C-h f gams-template-mode`. The GAMS-TEMPLATE
  mode section of the reference card (doc/refcard-gams.tex and .pdf)
  now shows the current keys: `k(l)` for scrolling, `?` for the help,
  and the new `f` for switching to another template file.
* Saving a template in GAMS-TEMPLATE-EDIT mode (`C-x C-s` or `C-c
  C-s`) under the name of the template being edited no longer asks
  whether to overwrite it; the question was asked every time a
  template opened with `e` was saved. Saving under the name of another
  existing template still asks. After such a template is overwritten,
  it becomes the template being edited, so its name is offered at the
  next save. A message now tells that the template has been saved.
* `gams-temp-change-template-file` is now bound to `f` in
  GAMS-TEMPLATE mode and added to the menu, the help, and the manual.
  It now rejects a directory with an error; typing RET without a file
  name returned the directory, which made loading the templates fail.
  The prompt is now "Template file: ", the directory of the current
  `gams-template-file` is offered first, and the file name is asked
  for before the question about saving the changed template list.
* The remaining yes/no confirmations that used `read-char` now use
  `y-or-n-p`: "Store ... for future use?" when a statement or a dollar
  control option is inserted, "Insert another option?" and "Define
  another model?" when an OPTION or MODEL statement is inserted, the
  confirmations for extracting models and opening the result in
  GAMS-MODLIB mode, and the confirmation for opening the GMS file in
  GAMS-LXI mode (`i`). Any key other than `y` (or SPC) meant "no", and
  a non-character key such as an arrow key signaled an error. SPC
  still means "yes", but RET and other keys no longer mean "no"; type
  `n` or DEL instead.
* Rename the internal variable `gams-add-template-file` to
  `gams-temp-edit-name`. Despite its name, it held the name of the
  template edited in the GAMS-TEMPLATE-EDIT buffer, not a file name.
  It is used only as a buffer-local value in that buffer, so no
  obsolete alias is kept.
* Fix the prompt shown when a template is saved under a name that is
  already used in GAMS-TEMPLATE-EDIT mode (`gams-temp-edit-save-sub`).
  "This template name is already exists.  Do you want to override it?"
  is now "Template `NAME' already exists.  Overwrite it?", which shows
  the name.
* `gams-temp-delete` (`d` in GAMS-TEMPLATE mode) and
  `gams-temp-change-template-file` now ask for confirmation with
  `y-or-n-p`. They read one character with `read-char`, so any key other
  than `y` meant "no", and a non-character key such as an arrow key
  signaled an error. A mistyped key at the prompt for saving the changed
  template list lost the changes. The prompt for saving no longer shows
  the internal variable name `gams-user-template-alist`, and the prompt
  for creating a template file is the same as in `gams-template`.
* Remove the unused variable `gams-user-template-alist-init-alt` and the
  unused command `gams-template-show-temp-list`. The variable was not
  referred to anywhere. The command was not called from anywhere and
  was not bound to any key or menu item, so `M-x
  gams-template-show-temp-list` is no longer available.
* `gams-lst-view-error` (`y` in GAMS-LST mode) no longer shows a wrong
  modification time. When the LST buffer did not visit a file, or the
  LST file had been deleted, `file-attributes` returned nil and the
  current time was shown after "LastMod". `gams-get-lst-modified-time`
  now returns nil in these cases, and "LastMod" is then omitted.
* `gams-lst-get-gms` now returns nil when the LST buffer does not visit a
  file. It signaled an error in `file-name-directory`, so
  `gams-lst-jump-to-input-file` and the other commands that jump to the
  GMS file failed in such a buffer when it had no FILE SUMMARY.
* The GAMS-OUTLINE buffer now opens where it was last quit. When it is
  quit with `q` (`gams-ol-view-quit`) and opened again with `gams-outline`,
  the point goes back to the same line. After `q` in the LST buffer
  (`gams-lst-kill-buffer`), the point is kept in the GMS buffer, and
  `gams-from-gms-to-outline` (C-c C-i) uses it, also after GAMS is run
  again and the LST buffer is created again. If the LST file has
  changed, the line may show another item. This completes the mechanism
  of `gams-lst-ol-buffer-point` and `gams-ol-buffer-point`, whose saved
  point was never used. `gams-lst-exit` (`Q`) no longer sets the global
  value of `gams-ol-buffer-point`.
* Remove the unused function `gams-align-return-point-mpsge`. It was not
  called from anywhere, and it did not work: it always threw to the tag
  `found` before the rest of its code.
* `gams-align-block` no longer sets `gams-align-default-spacing` to 0
  when "o" (a block other than TABLE) is chosen. The spacing is asked
  and stored only for a TABLE block and an MPSGE block, as the docstring
  says, so the default spacing offered for the next TABLE block is not
  0. The docstring now mentions the MPSGE block (type m).
* `gams-lst-get-input-filename` now returns nil when the input file of
  the LST file is unknown, that is, when there is no FILE SUMMARY and no
  GMS file with the same name, or when the FILE SUMMARY has no Input
  line. It signaled an error in `(file-exists-p nil)`, so
  `gams-lst-jump-to-input-file` and the other commands that jump to the
  GMS file failed. `gams-lst-jump-to-error-file` now shows "No
  information for the input file." in this case.
* `gams-lst-kill-buffer` (`q` in GAMS-LST mode) now reads
  `gams-lst-ol-buffer-point` in the LST buffer before it switches to the
  GMS buffer, so the value of the LST buffer is passed to
  `gams-ol-buffer-point` of the GMS buffer. Before, the default value
  (nil) was read in the GMS buffer.
* `gams-lst-exit` (`Q` in GAMS-LST mode) now kills the GAMS-OUTLINE
  buffer of the LST buffer. It made the name of the GAMS-OUTLINE buffer
  from `buffer-file-name` instead of `buffer-name`, so the buffer was not
  found and was left.
* Fix spelling mistakes in the help texts of GAMS-SIL mode,
  `gams-show-identifier` and GAMS-OUTLINE mode, in the GAMS-SIL menu and
  in the prompt of `gams-show-identifier`: "identifers", "iewable",
  "highligtened", "Sil Buffer" and "If only two window exists". Stray
  quotes in the scroll keys of the GAMS-OUTLINE help are removed.
* `gams-lst-insert-item` and `gams-ol-show` are no longer commands. They
  take required arguments, so calling them with M-x signaled an error.
  They are internal functions that fill the GAMS-OUTLINE buffer.
* `gams-comment-indent` and `gams-comment-dwim-insert` are no longer
  commands. They take two required arguments, so calling them with M-x
  signaled an error. They are internal functions called from
  `gams-comment-dwim` and `gams-comment-dwim-inline`, which still check
  that the buffer is not read-only.
* Remove the unused function `gams-stat-write-list`. It was not called
  from anywhere.
* Rewrite the documentation strings of GAMS-LXI mode after reading the
  code. Wrong descriptions are corrected: `gams-lxi-mode-map` is the keymap
  of GAMS-LXI mode, not of GAMS mode; the example in the docstring of
  `gams-lxi-import-command-name` set `gams-lxi-command-name`; and
  `gams-lxi` now tells where gams-lxi-sample.gms is. The scroll types of
  `gams-lxi-scroll-sub`, the format of the LXI file and the text
  properties used for folding are now described, and short descriptions
  such as "Quit GAMS-LXI mode.", "Move to the next tree." and "Toggle
  follow (other window follows with context)." are made specific. The
  help of `gams-lxi-mode` and `gams-lxi-view-mode` now describes the
  modes. Only docstrings change.
* Rewrite the documentation strings of GAMS-MODLIB mode after reading the
  code. Wrong descriptions are corrected: the example in
  `gams-modlib-words-to-list` showed the words in the wrong order;
  `gams-modlib-scroll` scrolls the other window, which shows the content;
  and `gams-modlib-extract-files-internal` had an unfinished description of
  its arguments. The format of the library information, the column
  indexes and the column widths is now described, and short descriptions
  such as "Keymap.", "Holds history." and "Startkeyfun for `sort-subr'."
  are made specific. The help of `gams-modlib-mode` now describes the mode
  and lists its keys. Only docstrings change.
* Rewrite the documentation strings of GAMS-OUTLINE mode after reading the
  code. Wrong descriptions are corrected: `gams-ol-make-alist` described an
  argument that does not exist; `gams-ol-item-view` lists the registered
  item combinations, not the content of an item; `gams-ol-item-return-item`
  applies the current combination instead of returning it;
  `gams-ol-toggle-on-prev` and `gams-ol-toggle-off-prev` move up after
  toggling; and `gams-ol-item-mode-map` named the wrong mode. The
  placeholder "?." of `gams-ol-show` and short descriptions such as "Next
  line.", "Quit." and "Keymap." are replaced. The help of `gams-ol-mode`
  now describes the mode, lists the missing keys `r`, `]` and `[`, and
  shows the keys of `gams-ol-mode-map`. The format of the item list and the
  meaning of `gams-ol-display-style` are now described. Only docstrings
  change.
* Rewrite the documentation strings of GAMS-SIL mode and
  `gams-show-identifier` (SID) after reading the code. Wrong descriptions
  are corrected: `gams-sil-scroll-up` and `gams-sil-scroll-down` scroll the
  other window, not the list; `gams-sil-toggle-on-prev` and
  `gams-sil-toggle-off-prev`, and the variables `gams-sil-key-*`, act on the
  current line and then move up, not on the previous item;
  `gams-sil-get-file-buffer-force` and `gams-sil-get-identifier-alist`
  described arguments that do not exist; `gams-sil-get-alist-fil-alt`
  handles the "gams-include-file:" comment, not $ginclude; the TYPE
  argument of `gams-sid-search-id-in-current-file` had the opposite
  meaning; and `gams-sil-item-mode-map` named the wrong mode. The format of
  the identifier list and the file structure is now described, short
  descriptions such as "Quit." and "Move to next tree." are made specific,
  and unused variables and functions are marked as such. Only docstrings
  change.
* Rewrite the documentation strings of GAMS-TEMPLATE mode after reading the
  code. Wrong descriptions are corrected: `gams-template-mode` and
  `gams-template-edit-mode` described arguments that do not exist,
  `gams-temp-write-alist` said that it updates `gams-user-template-alist`
  although it inserts the list into the current buffer,
  `gams-temp-window-configuration` is saved before a template is added or
  edited, not when the mode starts, and `gams-add-template-file` holds a
  template name, not a file name. Short descriptions such as "Show help."
  and "Register a template." are made specific, and the help of
  `gams-template-edit-mode` now explains `gams-template-mark`. Only
  docstrings change.
* Revise the documentation strings in gams-mode.el. checkdoc now reports no
  warnings: the missing descriptions of arguments are added, and
  descriptions that did not match the code are corrected. Spelling mistakes,
  leading `*` characters, and curved quotes (‘GAMS’) are fixed in the whole
  file. The docstrings of GAMS mode itself and of GAMS-LST mode are
  rewritten after reading the code: placeholders such as "?" and "Def." are
  replaced, wrong descriptions are corrected (for example, the keys `n` and
  `p` of `gams-lst-move-frame` were described the wrong way round, and
  `gams-lst-previous-par` said "next"), and short descriptions such as
  "Next line." are made specific. The names of variables and functions do
  not change. Apart from docstrings, only a few messages change: the spacing
  between sentences in the prompt of `gams-template`, the trailing period
  of the error messages of `gams-show-identifier-list` and
  `gams-sid-create-id-structure`, and the typo "followings" in the help of
  `gams-ol-help`.
* Rename the internal variables `gams-sil-item-flag` and `gams-ol-item-flag`
  to `gams-sil-item-selection` and `gams-ol-item-selection`. They hold an
  alist of items, not a boolean, so checkdoc no longer asks their
  docstrings to start with "Non-nil means".
* Remove six unused internal variables: `gams-statement-regexp`,
  `gams-regexp-other`, `gams-sil-list-style-default`,
  `gams-statement-alist-temp`, `gams-dollar-alist-temp`, and
  `gams-ol-alist-temp-alist`.
* Add documentation strings to the variables and functions in gams-mode.el
  that had none, so that checkdoc no longer reports "All variables and
  subroutines might as well have a documentation string". Also quote
  `gams-f` in the docstrings of `gams-show-identifier-list` and
  `gams-sil-help`.
* Fix running GAMS on Windows when `shell-file-name` is `cmdproxy.exe`.
  The command line was passed to cmdproxy without quoting, so cmdproxy used
  only the path of the GAMS executable and ignored the input file and
  options ("warning: extra args ignored"). The command line is now passed to
  cmdproxy as one argument. Nothing changes when the shell is `cmd.exe` or
  a POSIX shell such as bash.
* Report the line number when the user data file has a syntax error, such as
  an unclosed parenthesis or invalid read syntax. Previously the error
  message referred to a temporary buffer that had already been killed, so it
  did not show where the error was.
* Add ERT tests in `test/gams-mode-test.el`. Run them with `make test`. CI now
  runs the tests after byte-compiling, and runs package-lint on the snapshot
  build without failing the job.
* Ask yes/no questions with `y-or-n-p` when deleting or registering GAMS
  options, commands, and outline or identifier list items, and when asking
  whether to define comment symbols. Previously any key other than `y` meant
  no.
* Do not override a value of `gams-use-process-filter` set before GAMS mode is
  loaded.
* Do not show the `paragraph-start` regexp in the echo area on every `M-q`.
* Fix the typo "Relpaced" in the message after replacing a statement or dollar
  control option.
* Simplify the definitions of `gams-buffer-substring` and `gams-shell-c` by
  removing code for old Emacs versions and XEmacs. Their values do not change.
* Reduce side effects when GAMS mode is loaded. Loading no longer waits for
  one second when the user data file has errors (a warning is displayed
  instead) or when `gams-commands.txt` or `gams-commands-dollar.txt` is
  missing. The `gams` error regexp is no longer added to the global
  `compilation-error-regexp-alist`, so it does not affect other `M-x compile`
  buffers; it is still used in the GAMS process buffer. To use it with
  `M-x compile`, add `(add-to-list 'compilation-error-regexp-alist 'gams)` to
  your settings. GAMS mode no longer adds `(undo discard-info)` to
  `warning-suppress-types`; undo is disabled in the read-only GAMS-SIL,
  GAMS-LXI, and GAMS-LXI-VIEW buffers instead.
* Remove the `autoload` calls for `gams-mode` and `gams-lst-mode`, which named
  the nonexistent file "gams". The `;;;###autoload` cookies already provide
  correct autoloads. The `auto-mode-alist` regexps for GMS and LST files now
  end with `\\'` instead of `$`, so they match only at the end of the file
  name.
* Do not load org. GAMS mode now requires outline instead, which provides the
  functions and faces it uses. If your settings use org functions in
  `gams-mode-hook` without loading org, add `(require 'org)` to them.
* Run `after-change-major-mode-hook` in the major modes defined with `defun`
  (GAMS-LST, GAMS-OUTLINE, GAMS-SIL, GAMS-LXI, the template, option, and
  command buffers, and others) by calling `run-mode-hooks` instead of
  `run-hooks`, so that global minor modes are enabled in their buffers.
  `gams-lst-mode` and `gams-ol-mode` now also call `kill-all-local-variables`,
  `gams-sil-item-mode` and `gams-ol-item-mode` set `major-mode` to their own
  names, and `gams-lst-mode-hook` is run only once when the LST file is
  opened from a GMS buffer.
* Turn font-lock on and off by calling `font-lock-mode` instead of setting
  the variable with `setq`, which did not enable or disable fontification.
  This affects `gams-ps-mode`, `gams-sil-mode`, and the GAMS-LXI and
  GAMS-LXI-VIEW buffers, which are now fontified when
  `global-font-lock-mode` is enabled.
* Show messages correctly when an option, file name, or other user string
  contains "%" (for example `%gams.sysdir%`). Such strings are no longer
  passed to `message` and `error` as format strings.
* Keep saving GAMS mode data at exit when one save fails. Each save in
  `gams-kill-emacs-hook` now reports its error as a message instead of
  skipping the remaining saves.
* Make `gams-process-sentinel` robust against killed buffers and deleted
  frames. Do nothing if the process buffer has been killed, skip the log file
  if the GMS file name is unknown, and scroll the process window without
  changing the selected window and frame.
* Ask before starting GAMS when a GAMS process for the same file is still
  running. If confirmed, the old process is killed without running its
  sentinel; otherwise GAMS is not started.
* Keep the syntax and abbrev tables of `gams-ps-mode`. Remove the call to
  `kill-all-local-variables` from its body, which discarded the state set up
  by `define-derived-mode`.
* Run `gams-mode-hook` only once when `gams-mode` starts. The hook was run
  twice because `define-derived-mode` also runs it. The mode line icon is
  now added directly instead of through `gams-mode-hook`.
* Document `gams-user-data-file` in place of `gams-statement-file` in the
  manual, and remove the entry for the deleted
  `gams-clean-files-and-folders`.
* Document `gams-user-data-file` in the manual in place of
  `gams-statement-file`, and describe the obsolete alias and the migration
  from the old default file.
* Rename `gams-statement-file` to `gams-user-data-file` and change its default
  value to "~/.emacs.d/gams-user-data.txt". Also rename
  `gams-statement-file-already-read` to `gams-user-data-file-already-read`.
  The old names remain as obsolete aliases. If the new file does not exist,
  data in the old default file "~/.emacs.d/gams-statement.txt" are read and
  written to the new file on the next save. The old file is left unchanged.
* Match template cursor markers literally during insertion.
* Restore the window layout when canceling template creation.
* Report nonzero exit codes and signals when GAMS terminates.
* Read and update saved GAMS commands in leading comments.
* Prevent saves from restoring externally deleted setting keys.
* Preserve the selected GAMS command or option when deleting other entries.
* Remove gams-clean-files-and-folders to prevent accidental deletion.
* Select the template edit buffer before enabling its major mode.
* Fix template loading, saving, and conflict detection.
* Store GAMS user settings in a versioned property list. Read legacy `setq`
  entries as data and migrate them on the next save. Validate all settings
  before applying them, and use `prin1` to preserve quotes and backslashes
  when writing values.
* Fix quoting of GAMS input and listing paths. Quote `.gms` and `.lst` paths
  for the active shell and preserve the command string passed to `cmd.exe`.
  On Windows POSIX shells, pass the output filename as a separate argument.
  Parse quoted listing paths in `*#!` commands for both `o` and `output`,
  with or without an equals sign.
  

Version 7.3
----------------------------------

* Add an info file.
* Update GAMS commands to GAMS version 52.3.0.
* Improve and clarify docstrings across the codebase (gams-mode, gams-sil).
* Stop requiring `gams-install.el` to support installation from MELPA.
* Address warnings that appeared during byte compilation.

Version 7.2
----------------------------------

* Change required version of Emacs and update doc strings.
* Make revisions to eliminate warnings during byte compilation.
* Fix position of closing parenthesis according to Flycheck's suggestions.
* Remove an unnecessary function.
* Better defcustom defaults.
* Modify docstring.
* Update gamslxi.
* Remove cucumber from the compilation error regexp.

Version 7.1
----------------------------------

* Introduce `gams-install.el`, enabling GAMS installation directly from
  Emacs on Windows, macOS, and Linux, including asynchronous download of
  the latest release or a user-specified version.
* Add helper `gams-install-check-installation` and Linux-only
  customization of the installation directory.
* Provide accompanying platform scripts (`gams_install.sh`,
  `gams_install.ps1`).

Version 7.0
----------------------------------

* Enable jump to errors from process buffer using `compilation-minor-mode`
  and some regexp. This allows the use of standard Emacs keybindings to
  jump to errors from the `gms` file.

* `gams-file-extension` has been removed because it does not work well
   with deferred package loading and can prevent `poly-gams `from loading
   properly.

* All paths to executables and folders should be set automatically if GAMS
  is present in the PATH. If this is not the case, the only thing to set
  is the path to the `gams` executable.

* Adjustments in docstrings to follow more elisp conventions (still a lot to do).

* `major-mode` is now derived from prog-mode. This was supposed to be the
  case before, but all features of prog-mode were immediately killed.

* The GAMS process buffer is now turned to `view-mode` at the end of
  compilation, which prevents any modification and add special keybindings
  to move inside the buffer.

* Add a customizable variable `gams-company-backends`.

* Apply `gams-browse-url-function` everywhere where `browse-url` was used
  for consistent behavior.

* Add syntax highlighting for mathematical operators.

* Add function `gams-open-gdx` that opens in GAMS Studio the gdx file with the same name as the current gms file, if available, or ask for a gdx file name. Bound to `C-c C-x`.

* Add function `gams-clean-files-and-folders` that clean all GAMS-created files and folders.

Version 6.16
----------------------------------

* The font-locking and autocompletion features have been improved.

* `company-mode`, which is a text completion framework for Emacs, has been
  available in GAMS mode since version 6.13. If you want to use
  company-mode in GAMS mode, 1) install company-mode by yourself, and 2)
  add the following code to init.el

```emacs-lisp
(add-hook
  'gams-mode-hook
  #'(lambda () (company-mode))
  )
```

Version 6.15
----------------------------------

* In GAMS-SIL mode, $label command is now treated in the same way as
  $title command.



Version 6.14
----------------------------------

* Improved code for font locking. For this purpose, I have added the
  `gams-commands-dollar.txt` file, which contains a list of dollar control
  options. In addition, I changed the `gams-commands.txt` file to include
  only commands other than dollar control options.



Version 6.13
----------------------------------

* Added support for auto-completion through emacs standard
  completion-at-point-function, plus a selection of appropriate backends
  for company-mode. For this, I added `gams-commands.txt` file which
  includes the list of GAMS commands.



Version 6.12
----------------------------------

* Sligtly modified the behavior of `gams-fill-paragraph`.

* Added a command for opening online help for the gams model library.

* Bind `C-c C-;` to `gams-comment-or-uncomment-region`, which is an alias
  of `comment-or-uncomment-region` You can comment or uncomment a region
  with `C-c C-;`.

* Fixed the bug in systax highligting and automatic indentation.


Version 6.11
----------------------------------

* Modified `gams-view-lst` and `gams-jump-to-lst`. If you attch the
  universal-argument (C-u) to these commands, you can show the LST file
  buffer next to the GAMS buffer.

* Modified the function `gams-fill-paragraph` which is binded to "M-q" in
  GAMS mode.

* Slightly modified `gams-show-identifier`.


Version 6.10
----------------------------------

* Modified gams-mode.el so that it is compatible with smartparen-mode.

  If you want to use smartparen-mode within GAMS mode, add the following
  code in your init.el file

        (setq gams-close-paren-always nil)
        (setq gams-close-double-quotation-always nil)
        (setq gams-close-single-quotation-always nil)
        (add-hook 'gams-mode-hook #'smartparens-mode)

* Changed the default value of `gams-process-command-option` to
  "logOption=3 pageWidth=100".

* Changed the default value of `gams-system-directory` to "c:/GAMS/37/".

* Changed the default value of `gams-log-file-extension` to "log".

* Updated `gams-setting-sample.el` file.


Version 6.9
----------------------------------

* Fixed a bug in `GAMS-TEMPLATE` mode.

* Made gams-mode derived from prog-mode.



Version 6.8
----------------------------------

* To support `vertico-mode` (a new minibuffer completion feature in
  Emacs), `read-from-minibuffer` has been replaced with `completing-read`.

* Changed the default setting for faces (coloring).

* Changed `gams-mode.el` to suppress errors from byte-compiling.


Version 6.7
----------------------------------

* Updated explanation in `README.md` file.

* Updated example settings in `gams-setting-sample.el` file.

* Added a function for opening GAMS online manual for commandline options
  from "Change options" in "Process menu".

* Updated the function for using outline representation like Org mode. See
  `orglike-headline.gms` file in sample_gams_code folder for details.

* Modified `gams-view-document` function (C-cC-m). The current GAMS
  system offers manuals in html format (GAMS Documentation Center). The
  new version of GAMS mode enables you to open documents from GAMS mode.

  You can choose online documents or offline documents.  If you attach the
  universal argument C-uC-cC-m, then you can search a command under the
  cursor in the documentation center (this command search function is
  available only in the online manual).

  The directory of the local GAMS documents is determined by the variable
  `gams-docs-directory`.  By default, `gams-docs-directory` is set to
  `gams-system-directory' + docs.

  With this change, we abolished `gams-docs-view-program`,
  `gams-docs-view-old`, `gams-manuals-alist-base`.


Version 6.6
----------------------------------

* Added changes for psopt library.

* Fixed the bug in GAMS-LST mode caused by assigning 1 or 2 to GAMS
  command line option errmsg.


Version 6.5
----------------------------------

* Modified `gams-model-library` so that it works under the recent versions
  of GAMS.

* Added a new function `gams-modlib-toggle-show-content` to GAMS model
  library (GAMS-MODLIB) mode.  You can see the model library in
  GAMS-MODLIB mode.  In the previous gams-mode.el, GAMS-MODLIB mode shows
  the program code of models.  In the new gams-mode.el, you can see the
  explanatory text of models like GAMSIDE.  Added a customizable variable
  `gams-modlib-show-code-p-default` which changes the default behavior of
  `gams-modlib-show-content`.

* Modified explanatory strings.

* Modified `gams-insert-statement-extended`.

* Modified `gams-view-document` so that you can see documents in recent
  versions of GAMS system. Added new variables `gams-docs-url` and
  `gams-docs-view-old` and modified the default value of
  `gams-docs-view-program`.

* Changed GAMS mode icon for modeline.

* Removed `gams-auto-complete.el` from GAMS mode
  package. `gams-auto-complete.el` is renamed to `gams-ac.el` and released
  as a separate package in gams-ac repository.
  [https://github.com/ShiroTakeda/gams-ac/]


Version 6.4 (2018-03-22)
----------------------------------

* Added hook variables `gams-sil-mode-hook`, `gams-lxi-mode-hook`, and
  `gams-ol-mode-hook`.

* Added new list code `gams-auto-complete.el`. This enables you to use
  auto-complete mode in GAMS mode.

  If you want to use auto-complete mode in GAMS mode, you first need to
  install `auto-complete.el` which can be installed from MELPA.

  To use auto-complete in GAMS mode, add the following code to init.el.

        ;; Load gams-auto-complete.
        (require 'gams-auto-complete)
        ;; Initial setup for auto-complete in GAMS mode.
        (gams-ac-after-init-setup)

  If you want to add words for auto-complete mode by yourself, add words
  to the variable `gams-ac-source-user-keywords-list`. See
  "gams-setting-sample.el" for details.


* Changed gamslxi.exe.


Version 6.3 (2017-11-18)
----------------------------------

* Modified licence statement.

* Added executable files `gamslxi.exe` and `gamslxi-import.exe`.


Version 6.2.1 (2017-07-02)
----------------------------------

* Remove unnecessary variables and modified obolete functions.


Version 6.2 (2017-03-08)
----------------------------------

* Supported "singleton set".

* Changed the default value of gams-highlighted-keywords-in-comment to
  ("_TODO_" "_BUG_" "_FIXME_").

* Added a customizable variable `gams-sil-display-column-num`.  This
  variable determiens the column width for displaying identifer name in
  GAMS-SIL mode.

* Made changes to show names of parameters, variables and equations with
  index (set) in GAMS-SIL mode.


Version 6.1.1 (2016-09-23)
----------------------------------

* Added new variable `gams-highlighted-keywords-in-comment`.
  In this variable, you specify the list of keywords highlighted even in comment region.

  In comment region, all texts are colored by `gams-comment-face`.  But
  the words registered in this list are colored by
  `gams-highlighted-keywords-face` even in comment region.
  The default keywords are TODO, BUG, FIXME.


Version 6.1 (2016-03-17)
----------------------------------

* Modified GAMS-TEMPLATE mode.

* Modified the format of "gams-template.txt" (`gams-template-file`) which
  stores templates. The previous gams-template.txt is not compatible with
  the current GAMS-TEMPLATE mode. You need to recreate the new
  "gams-template.txt" or replace the old one with the new sample template
  file.

* Added `gams-temp-change-template-file` function.

* Fixed the bug in GAMS-MODEL library in gnupack Emacs.


Version 6.0 (2016-03-02)
----------------------------------

* Note: Important changes have been added to this version of GAMS
  mode. Read the explanation below carefully and change your
  configurations in init.el file.

* Changed the name of the main lisp code from "gams.el" to "gams-mode.el".

* The name of feature provided by gams-mode.el changed from gams to
  gams-mode. So you need to use (require 'gams-mode) instead of (require
  'gams).

* Changed the name of variables and functions whose prefix is "gams*" or
  "gams:". Now all variables and functions defined in gams-mode.el have
  prefix "gams-". As a result of this change, names of the following
  customizable variables changed.

        Old name                         New name
        `gams:process-command-name`   -> `gams-process-command-name`
        `gams:process-command-option` -> `gams-process-command-option`

  You need to modify init.el setting.

* Change the default value of variables `gams-statement-file` and
  `gams-template-file`.

        gams-statement-file -> "~/.emacs.d/gams-statement.txt"
        gams-template-file -> "~/.emacs.d/gams-template.txt"


Version 5.0 (2016-02-03)
----------------------------------

* Suppose that you have a code like

        $setglobal sub_program sub_program_default.gms

        $include %sub_program%

  With this code, GAMS reads the content of sub_program_default.gms
  file. But the items in sub_program_default.gms file is not displayed
  when you evoke `gams-show-identifier-list` (C-cC-a) because GAMS mode
  regards %sub_program% as a filename literally and cannot find it.

  In the new GAMS mode, you can list the items in sub_program_default.gms
  file by adding the following line.

        $setglobal sub_program sub_program_default.gms

        * gams-include-file: sub_program_default.gms
        $include %sub_program%

  The line `* gams-include-file: sub_program_default.gms` is a comment
  line and GAMS ignores it. But the GAMS mode interprets that

        $include sub_program_default.gms

  So the items in "sub_program_default.gms" are listed by
  `gams-show-identifier-list`.

  The specification by "gams-include-file" is used in the sample file
  "gams-sample.gms".

* Fixed the bug (wrong number of arguments) in
  `gams-insert-statement-extended`.

* Removed variable `gams-multi-process`.

* Changed the name of function `gams-view-docs` to `gams-view-document`.

* Changed the default value of `gams-sil-expand-file-more` to t.


Version 4.2 (2013-02-15)
----------------------------------

* Added the new variables `gams-outline-regexp-font-lock` and
  `gams-level-color-stars-only`.  With this chage, headlines are colored
  according to their level.


Version 4.1 (2012-10-13)
----------------------------------

* Fixed minor bugs.

* Changed the explanation in BUGS_PROBLEMS.txt and README.txt.  Until the
  previous version, I recommended to add the following setting to Emacs

        (setq jit-lock-chunk-size 50000)

  This is for making coloring in GAMS mode work well. But now I recommend
  the following setting:

        (setq font-lock-support-mode '((gams-mode . nil) (t . jit-lock-mode)))

  This means that font-lock-support-mode is not used in GAMS mode.  By
  this setting, Emacs is likely to slow down when you open GAMS files, but
  you will encounter less troubles in coloring of GAMS mode.

* Abolished the command `gams-outline-external` (and deleted files
  associated with this command).


Version 4.0 (2012-09-08)
----------------------------------

* Made several changes on GAMS-SIL mode.

  We often include the same file many times in a program. For example,
  supose that a GAMS program includes the following codes.

        $batinclude aggr vst i r vst_
        $batinclude aggr vtwr i j r s vtwr_
        $batinclude aggr vom g r vom_

  In this code, aggr.gms is included repeatedly. In the previous GAMS-SIL
  model, the content of aggr.gms is expanded repeatedly in GAMS-SIL
  buffer. But in the new gams.el, aggr.gms is expanded only once (only
  first time).

* Added a new new function `gams-sil-toggle-expand-file-more` and a lisp
  variable `gams-sil-expand-file-more` (the default value is nil).

  In GAMS-SIL mode, the contents of files included by $include commands
  are usually expanded. For example, if your program includes the
  following code:

        $include zzz.gms

  then, the content of zzz.gms above is always expanded in
  GAMS-SIL. However, if the file is included conditionally like

        $if exist xxx.gms $include xxx.gms
        $if %scenario%="bau" $include xxx.gms

  the content of xxx.gms is not expanded by default.

  If you want to expand the content of conditionally inluced files, type
  "x" in GAMS-SIL buffer. This evokes `gams-sil-toggle-expand-file-more`
  command.

  If you always want to expand the content of conditionally inluced files,
  then set non-nil to the lisp variable `gams-sil-expand-file-more`.


* Added the new lisp variable `gams-sil-expand-batinclude` (default value is t).

  In GAMS-SIL mode, the contents of files included by $include commands
  are always expanded. But files included by $batinclude are not expanded
  if `gams-sil-expand-batinclude` is nil.

* Changed the default value of `gams-special-comment-symbol` from "com:"
  to "@".  This is the string to specify the special comment like

        display "@ This is the special comment line";

  The special comment line is used for headlines in GAMS-SIL mode and
  GAMS-OUTLINE mode.

* Added outline representation like Org-mode (or outline mode). You can
  only show headlines of a GAMS program.

  By default, lines starting with `*@` are regarded as headlines.

        *@    The top level headline
        *@@   Second level
              text text
        *@@@  Third level
              text text
        *@    Another top level headline

  You can change outline representation by the following two commands:

  + `org-cycle` (binded to TAB key)
  + `org-global-cycle` (binded to Shift+TAB key).

  `org-cycle` command works only on headlines and toggles hide/show the
  body of programs. `org-global-cycle` toggles hide/show entire program.

  Open a sample file "org-minor-mode.gms" and try TAB and Shift+TAB.

  This feature uses codes in Org-mode. So if you want to use this feature,
  Org-mode must be installed (The recent Emacs has Org-mode by
  default). In addition, note that this command may depend on the version
  of Org-mode. I test in Org-mode of 7.8.11.

  [How to change symbols for headlines]

  In the default setting, "*@" is used as symbols to represent
  headlines. This is determined by the lisp variable
  `gams-outline-regexp`. This variable specifies the regular expressions
  of the symbol used to represent headlines and its default value is

        "\\*@+[ \t]"

  If you change the value of this variable, you can change symbols for
  headlines. For example, add the following expression to your init.el
  file

        (setq gams-outline-regexp "[ \t]*display \"@+[ \t]")

  And open "org-minor-mode-alt.gms".


  [Other commands for outline handling]

  + "C-cC-:n" -> Move to the next headlines (`outline-next-visible-heading`).
  + "C-cC-:p" -> Move to the previous headlines (`outline-previous-visible-heading`).
  + "C-cC-:f" -> Fold the current tree (`gams-org-fold-current-tree`).
  + "C-cC-:k" -> Show branches (`show-branches`).


* Changed the default indent number from 8 to 4.

* Changed the name of sample setting file from "dot-emacs-sample" to
  "setting-sample.el".



Version 3.6.6 (2012-06-02)
----------------------------------

* Quited supporting XEmacs because I have no environment for testing
  XEmacs.

* Increased the default value of `gams-lxi-maximum-line` (from 500000 to
  1000000).

* Fixed a bug in `gams-show-identifier`.

* Fixed many minor bugs.



Version 3.6.5 (2011-10-15)
----------------------------------

* The previous version (ver.3.6.4) includes a bug in indentation function
  for $macro block. It is fixed in this version.

* Fixed the bug related to $oneolcom and $offeolcom. In the previous
  versions, GAMS mode sometimes does not work well in files with $oneolcom
  and $offeolcom.

* Added minor changes on `gams-model-library`.


Version 3.6.4 (2011-10-05)
----------------------------------

* Added "nonnegative variables" to the GAMS statement list.

* Changed the key-binding of `gams-comment-dwim-inline` to `C-cM-;`.

* Added minor change on `gams-insert-statement-extended` (C-cC-n).

* Supported indentation for $macro definition.

* Various minor changes.


Version 3.6.3 (2011-06-19)
----------------------------------

* Fixed bugs in `gams-show-identifier` (C-cC-.).

* Fixed bugs in the indentation function.

* Minor changes.


Version 3.6.2 (2011-04-20)
----------------------------------

* Fixed bug in `gams-show-identifier` (C-cC-.).

* Many minor changes and bug fix.


Version 3.6.1 (2011-02-02)
----------------------------------

* Fixed bug in `gams-show-identifier` (C-cC-.).

* Added minor changes to GAMS-TEMPLATE mode and `gams-model-library`.

* Added items to the sample template file "gams-template.txt".


Version 3.6 (2011-01-14)
----------------------------------

* Added the completion listing for `gams-show-identifier` (C-uC-cC-.).

* Many minor changes and bug fix.


Version 3.5.2 (2010-11-06)
----------------------------------

* Bug fix for Beta version of GAMS.


Version 3.5.1 (2010-10-14)
----------------------------------

* Bug fix in `gams-align-block`.

* Bug fix for ALPHA version of GAMS.



Version 3.5 (2010-09-20)
----------------------------------

* Added the new function `gams-align-block` (C-cC-y). By this command, you
  can align table and other blocks in GAMS code. See Section "Align block"
  in gams-sample.gms for the details.

* Changed the default value of `gams-statement-file` from
  `~/.gams-statement` to `~/gams-statement.txt`.

* Changed the default value of `gams-template-file` from
  `~/.gams-template` to `~/gams-template.txt`.

* Added minor changes to GAMS-TEMPLATE mode.


Version 3.4 (2010-08-09)
----------------------------------

* Abolished the command `gams-modlib` and added the new command
  `gams-model-library` (binded to `C-cC-z`). This mode enables you to view
  (and extract) models in the GAMS library.

  To use `gams-model-library`, you need to set the proper value to the
  variable `gams-system-directory`. Note that this command command works
  only in GAMS of 22.8 or later.

  To extract files from the library, this command uses `gamslib.exe`.  You
  need to set the proper value to the variable `gams-gamslib-command`.

* Changed the default value of `gams-use-mpsge` to non-nil.


Version 3.3 (2010-07-24)
----------------------------------

* Added many changes to `gams-show-identifier-list` (C-cC-a) and
  `gams-show-identifier` (C-cC-. and F7).

  Now `gams-show-identifier-list` and `gams-show-identifier` try to parse the
  whole gms files (not only the top-level gms file but also subroutine files).

  Folowing this change, variable `gams-sid-search-in-subroutine-file` is
  abolished.


* Added the file variable `gams-master-file`.  For example, suppose that you add
  the following line in the gms file "included-file.gms",

  * gams-master-file: top-file.gms

  This means that "top-file.gms" is the top level file that includes
  "included-file.gms".  This master file information is used for
  `gams-show-identifier` and `gams-show-identifier-list` commands.

  By setting `gams-master-file`, you can evoke `gams-show-identifier-list` and
  `gams-show-identifier` from subroutine files. See "include-sample.gms" for the
  details.


Version 3.2 (2009-12-21)
----------------------------------

* Since gams.el ver. 3.1, you can specify the name and place of the LST
  file. In addition, gams.el ver 3.2 enables you to specify the LST file
  directory (the directory where lst files are stored).

  To use this feature, put the following code in your gms file.

  [Example]

        * gams-lst-file: .\listing\sample.lst
        * gams-lst-dir: .\result

  gams-lst-file specifies the name and place of the lst file and
  gams-lst-dir only specifies the directory for the lst file.

  [Usage of gams-lst-file and gams-lst-dir]

  Exampl 1:

        * gams-lst-file: .\listing\sample.lst

  By this code, the lst file -> .\listing\sample.lst

  Exampl 2:

        * gams-lst-file: c:\sample.lst

  By this code, the lst file -> c:\sample.lst

  Exampl 3:

  Suppose that your gms file is "gams-sample.gms".

        * gams-lst-dir: .\listing\

  Then the above code means that the lst file is ".\listing\gams-sample.lst".

  Example 4:

  Similarly,

        * gams-lst-dir: c:\

  This code means that the lst file is "c:\gams-sample.lst".


  Notes:

  1. You can use both full path and relative path to specify the LST file
     and directory.

  2. This function does not support file and directory name with spaces.
     It is because `o=' option of GAMS does not support such file name.

  3. If gams-lst-file and gams-lst-dir are not set, gams-mode assumes that
     the LST file has the same name as GMS file and is placed at the same
     directory as the GMS file.

  4. If both gams-lst-file and gams-lst-dir are set, the former overrides
     the latter.

  5. If you want to put the LST file in another directory, that directory
     must be created bofore you run gams.

  6. The lst file set by gams-lst-file or gams-lst-dir is overwritten with
     the one determined by o= setting in *#! notation.


* Added the new variable `gams-lst-dir-default`. If you always want to
  save all lst files in a specific directory, set the directory to this
  variable.

  For example, the following code implies that all lst files are saved in
  the subdirectory "lst" under the current directory:

        (setq gams-lst-dir-default ".\\lst\\")

  Similarly, the following code implies that all lst files are saved in
  the directory "c:\lst\".

        (setq gams-lst-dir-default "c:\\lst\\")

  If you set nil to this variable (the default setting), lst files are saved
  in the current directory.

  Note: If gams-lst-file or gams-lst-dir are set in a GMS file, the
  specification of the variable `gams-lst-dir-default` is overwritten.


Version 3.1.1 (2009-10-11)
----------------------------------

* Fixed bugs in coloring and `gams-show-identifier`.

* Added "gams-sample-ja.gms" for Japanese users.



Version 3.1 (2009-08-03)
----------------------------------

* A new feature: To move from the GMS file to the corresponding LST file,
  the previous gam-mode premises that both files have the same name
  (expect for the extension) and are placed in the same directory.  In the
  new gams-mode, you can use the different name for the LST file and put
  it in the different directory.

  For example, if you want to let "sample.lst" be the name of the LST and
  and put it in the subdirectory `listing`.  Then, add the following code
  somewhere in the gms file:

        * gams-lst-file: .\listing\sample.lst

  This code has two effects:

  1. gams is executed with option `o=.\listing\sample.lst`

  2. You can switch from the gms file to .\listing\sample.lst by C-cC-v
     (or F10).


  Notes:

  1. To specify the LST file, use the *relative* path and do not use
     *absolute* (full) path.

  2. This function does not support file and directory name with spaces.

  3. If gams-lst-file is not set, gams-mode assumes that the LST file has
     the same name and is placed at the same directory as the GMS file.

  4. If you want to put the LST file in another directory, that directory
     must be created bofore you run gams.

  5. The lst file set by gams-lst-file is overwritten with the one
     determined by o= setting in *#! notation.


* The default key-binding for `gams-show-identifier` is changed from
  `C-c..` to `C-cC-.`.


* Added the more explanation on *#! notation to gams-sample.gms.  *#!
  notation is a way for changing a command line easily (this is a function
  like #!/usr/bin/perl or #!/bin/sh for shell scripts).  For the details,
  see gams-sample.gms file.



Version 3.0 (2009-07-19)
----------------------------------

* Added the new mode called GAMS-LXI mode.  This mode provides a function
  that resembles the GAMSIDE listing function.  For the details, see
  /lxi/gams-lxi-sample.gms file.

  Note: To implement GAMS-LXI mode, the following code is added to
  gams.el.

        (add-to-list 'warning-suppress-types '(undo discard-info))

  This code might cause some problems.

* Minor change on `gams-start-menu`.

* The value of `truncate-lines` in GAMS-LST mode changes from nil to t.
  This means that continuation lines are not displayed in GAMS-LST mode.
  If you like the old behavior, use the following hook setting:

        (add-hook 'gams-lst-mode-hook
                  '(lambda ()
                     (setq truncate-lines nil)
                     ))

* Minor change on `gams-show-identifier-list` (the command evoked by
  C-cC-a).  $prod, $demand and $constraint blocks in MPS/GE are displayed
  in GAMS-SIL mode.

* Added the new command `gams-lst-file-summary` in GAMS-LST mode (the
  default key-binding is ".").



Version 2.7.1 (2009-03-13)
----------------------------------

* Fixed the bug related to GAMS process.



Version 2.7 (2009-03-10)
----------------------------------

* Changed the default value of `gams-recenter-font-lock` to t (you can
  recolor the block around the cursor by `C-l`).

* Fixed the bug in coloring.

* The new gams.el displays last modification time of LST file in the
  minibuffer when you move from GMS file to LST.

* The previous gams.el cannot handle multi-character inline and
  end-of-line comment symbols like `/*`, `*/` `//`.  In the new gams.el,
  you can use multi-character comment symbols.  In addition, the default
  inline comment symbols are changed to `/*` and `*/`.

        (setq gams-inlinecom-symbol-start-default "/*")
        (setq gams-inlinecom-symbol-end-default "*/")

* Function `gams-lst-jump-to-input-file` (key `i` in GAMS-LST mode) in the
  previous gams.el often fails when an input file name includes spaces.
  The new gams.el fixed this bug.

* Added function `gams-lst-next-elt`, `gams-lst-previous-elt`,
  `gams-lst-next-clt`, `gams-lst-previous-clt` in GAMS-LST mode (the
  default keybindins are `x` and `c`).  By these commands, you can move to
  `Equation Listing` and `Column Listing` part in the LST file.

* Bug fix for the pretest version of Emacs23 (Emacs 23.0.9x).  The
  GAMS-OUTLINE mode in the previous gams.el does not work well in pretest
  version of Emacs 23.

* In the new Emacs (ver 23.0.9), the default value of `comment-style`
  changed from `plain` to `indent`.  By this change, `gams-comment-region`
  (and `comment-region`) command fails.  To avoid this, please set plain
  to comment-style as the old Emacs:

  (setq comment-style 'plain)

* Added function `gams-report-bug`. This command outputs information for
  debugging GAMS mode. This command must be executed in a GAMS mode
  buffer.


Version 2.6.1 (2009-01-07)
----------------------------------

* Fixed the bug in coloring.

* `gams-show-identifier-list` now displays identifers defined by table.

* GAMS-OUTLINE mode in the previous versions has a serious bug.  This bug
  is fixed in the new version.

* The new gams.el can handle a file name with spaces like "foo bar 1.gms".



Version 2.6 (2008-12-20)
----------------------------------

* Added the new function `gams-ol-toggle-display-style` which is binded to
  `x` in the GAMS-OUTLINE mode.  By this command, you can toggle the
  display style (vertical or horizontal style) in the GAMS-OUTLINE mode.
  If you have a wide display, you had better select the horizontal style
  where two (or three) windows are arrayed horizontally.

  The default style is determined by the variable `gams-ol-display-style`.
  The width of the left column in the horizontal style is determined by
  the variable `gams-ol-width`.

* Added the new variable `gams-process-log-to-file` (the default value is
  nil).  If you set non-nil to this variable, GAMS log is written to the
  log file even without lo=2 option.  GAMS log in this context means the
  content of GAMS process buffer.  The extention of log file is determined
  by the variable `gams-log-file-extension` ("glg" by default).

* Added `gams-toggle-hide/show-comment-lines`, which is binded to
  `C-cC-h`.  This command enables you to hide (or show) all comment lines
  (lines started with * and lines enclosed by $ontext-$offtext pair) in
  the buffer.  Note that this command only hide lines and makes no
  modification to the buffer.

* The GAMS-OUTLINE mode displays more items (for example, Compilation,
  Include File Summary etc.).  The new GAMS-OUTLINE mode is not compatible
  with the old one.  So, please delete the following part in
  ~/.gams-statement" if it exist:

        (setq gams-user-outline-item-alist '(
        ....
        ))

  In addition, please change the setting for the variable
  `gams-ol-view-item`.

* Fixed the bug in `gams-show-identifier`.

* Fixed the error in the sample template file ".gams-template".

* Fixed the bug in font-lock (coloring) for gams mode.

* A minor change to `gams-show-identifier-list`.

* Changed GAMS-SIL mode.  Explanatory text for equations in equation
  declaration part (EQU part) is displayed also in equation definition
  part (DEF part).  Similarly, explanatory text for model in model
  declaration part (MOD part) is displayed also in solve statement part
  (SOL part).

* Added the function `gams-change-gams-command`.  You can change GAMS
  command name in the process menu as you can change gams commad line
  option.  Try `C-cC-tc`.  The registered GAMS command name is stored
  in the file determined by `gams-statement-file`.

* Changed `gams-show-identifier`.  Now, you can extract (copy) the
  explanatory text from the identifier declaration part.  Try `C-c..` and
  type `e`.


Version 2.5 (Sat Mar 29, 2008)
----------------------------------

* Added the new variable `gams-docs-directory`.  This variable determines
  the GAMS document directory.  By default, it is set to
  `gams-system-directory` + docs."

* Fixed bugs in the function `gams-view-docs`.


Version 2.4 (Wed Jul 19, 2006)
----------------------------------

* Modified the indentation function.  The new gams mode makes cleverer
  indentation.

* Supported Emacs 22.  Now, you can use gams.el in Emacs22.


Version 2.3 (Sat Nov  5, 2005)
----------------------------------

* Fixed bugs for XEmacs.

* Fixed bug in GAMS-OUTLINE mode.


Version 2.2 (Sun Sep  4, 2005)
----------------------------------

* Fixed bugs in coloring of MPSGE block.

* Fixed bug in `gams-insert-statement-extended`.  Now,
  `gams-insert-statement-extended` works well also in the case that
  `gams-statement-upcase` is non-nil.


Version 2.1 (Fri Nov  5, 2004)
----------------------------------

* Added the new function `gams-show-identifier-list` (binded to C-cC-a by
  default.  This command displays the list of all GAMS identifers existing
  in the gms buffer.

* Abolished the variable `gams-docs-dir`.  You must assign a proper value
  to `gams-system-directory` if you want to use `gams-view-docs`.
  `gams-view-docs` does not work in some versions of GAMS.

* Added the new variable `gams-special-comment-symbol` (default is
  "com:").

* Fixed bugs in `gams-lst-jump-to-error-file`.

* Fixed many bugs in coloring.


Version 2.0 (Tue Sep 9, 2003)
----------------------------------

* Abolished the command `gams-show-identifier-defintion` (C-c.) and added
  the new function `gams-show-identifie`.  Try "C-cC-." and "C-uC-cC-." in
  GAMS mode.  See also "gams-sample.gms".

* Added the new command `gams-insert-statement-extended`.  Try "C-cC-n" in
  GAMS mode.

* Exchange the role of "l" key and that of "L" key in GAMS-LST mode.

* Changed indentation pattern.  If you want to use the previous type of
  indentation, set t to the variable `gams-indent-more-indent`.

  If gams-indent-more-indent is nil, the following indentation is
  realized.

        set
            i   Sector index / agr, man1, man2, ser /,
            f   Primary factor index
            / cap, lab, lan /
            c   Commodity index /
            agr, man, ser /;

  On the other hande, if gams-indent-more-indent is t,

        set
            i   Sector index / agr, man1, man2, ser /,
            f   Primary factor index
                / cap, lab, lan /
            c   Commodity index /
                agr, man, ser /;

* Changed some keybindins.  See gams-refcard.pdf.


Version 1.10 (Sun Feb 16, 2003)
----------------------------------

* Added the new function `gams-comment-region` (C-cC-;).  This function is
  an alias for `comment-region`.  Select an region and type C-cC-;, then
  you can comment out it.  You can also uncomment the commented-out region
  by attaching the universal argument like (C-uC-cC-;).

* Added the new function `gams-replace-statement` which replaces the
  existing statements or dollar control options with the new one.  If you
  execute this command on the existing GAMS statements or dollar control
  options, you can replace them with the new onew.  To execute this
  command, attach the universal argument to C-cC-k and C-cC-d
  (i.e. C-uC-cC-k, C-uC-cC-d).

* Added the new function `gams-ol-refresh` (binded to r in GAMS-OUTLINE
  mode).  Refresh the GAMS-OL buffer if the LST file is updated.

* Modified `gams-insert-parens`.  In the previous version, typing `(`
  inserted a pair of parenthesis if `gams-close-paren-always` is non-nil.
  Now, if you attach the prefix argument to `(` [i.e. typing `C-u (`],
  just insert `(`.

* Added the new variable `gams-ol-item-name-width` (its default value is
  18).  The width of item name field in GAMS-OUTLINE.

* Modified display in GAMS-OUTLINE mode.



Version 1.9 (Tue Jan 14, 2003)
----------------------------------

* Added the new variable `gams-sd-included-file` (its default value is t).
  If this variable is assigned non-nil, `gams-show-identifier-defintion`
  searches the identifier definition also in the files included through
  $include or $batinclude.  If nil, search the identifier definition only
  in the current file."

* Fixed the bug in coloring.

* Fixed the bug in `gams-show-identifier-defintion`.



Version 1.8 (Sat Dec  7, 2002)
----------------------------------

* Added the new function `gams-open-included-file` (binded C-cC-w).  If
  you execute this command on the file name after $include or $batinclude,
  you can open the included file.

* Added the new function `gams-goto-matched-paren` (binded to F8).  This
  command is the same as F8 in GAMSIDE and you can jump to the matched
  parenthesis.  This command is vaild only if the cursor is on the
  parenthesis.

  The position of the cursor where this command is valid (e.g)

    (a + b + c + d * f * h)
    ＾                     ＾
       Here and       here

  Note that with respect to the right parenthesis ), the cursor should be
  placed at the _next_ point after the ).

* Fixed the bug in `gams-ol-view-next`.  Until the previous, in Emacs 20
  and XEmacs, the `gams-ol-view-next` (binded to `N` by default) sometimes
  doesn't work properly in GAMS-OUTLINE buffer: a window doesn't scroll if
  you type `N` on the last line of the window.  I fixed this bug for Emacs
  20.  But XEmacs still has this bug.

* Added the new function `gams-show-identifier-defintion` (binded to F7
  and C-c. by default).

  While you are reading or editing a GAMS program, you may often go back
  to the declaration part of an identifier so as to see its definition.
  In such a case, you could use, for example, `isearch-backward` command
  or something.  But if the identifier is used many times at the different
  parts of the program, it is difficult to find the declaration part of
  the identifier.

  This command enables you to see the declaration part of the identifier
  under the cursor.  See "gams-sample.gms" file about how this command is
  used.  The new face `gams-highline-face` is also added.

* Added the new function `gams-outline-external` (binded to O in GAMS-LST
  mode).

  When a LST file is very large, it often takes much time to start
  GAMS-OUTLINE mode.  In stead of the lisp code, this command uses the
  external program to create GAMS-OUTLINE buffer.

  When a LST file is large, this command _may_ take much less time than
  `gams-outline`.  Generally,

  Small LST files => `gams-outline` is a little faster.
  Large LST files => `gams-outline-external` is faster.

  But it depends on the type of LST files.  `gams-outline` may be faster
  than `gams-outline-external` even for large LST files.  If you are
  satisfied with the speed of GAMS-OUTLINE mode, you need not use this
  command.  Just use `gams-outline`.

  As the external program, you can use the C program (gamsolc.exe) or the
  Perl script (gamsolperl.pl).  The C program works faster than the Perl
  script, but the C program is offered only for MS windows (I cannot
  compile the program with gcc on Unix).  The Perl script gamsolperl.pl
  works both on MS windows and Unix systems as long as Perl5 is installed
  in that system.  If you are MS windows user, use gamsolc.exe.  If you
  are Unix user, use gamsolperl.pl.

  To use this command, you need to set the proper values to the variable
  `gams-ol-external-program`.  If you use the Perl script,
  `gams-perl-command` also must be assign the value (the default values of
  two variables above are set to nil).  See the help discription of these
  variables.  Moreover, gamsolc.exe or gamsolperl.pl must be placed at the
  proper place.

* Fixed the various bugs of codes for XEmacs (thanks to H. Kremers).  Now,
  the full coloring works also on XEmacs.  But generally speaking this
  program is likely to work better on GNU Emacs.

* Fixed various minor bugs.


Version 1.7 (Tue Oct 22, 2002)
----------------------------------

* Binded `gams*start-processor` to C-cC-s and F9.  Now, you can run gams
  by typing these keys.

* Added the new function `gams-from-gms-to-outline` (binded to C-cC-i and
  F10 by default).  With this command, you can jump directly to the
  OUTLINE buffer from gms file buffer.

* Added the new function `gams-from-outline-to-gms` (binded to `;` by
  default).  With this command, you can jump directly to the gms file
  buffer from the OUTLINE buffer.

* Fixed the bugs in automatic indent.

* Added the new variable `gams-always-popup-process-buffer` (its default
  value is t) and the new function `gams-popup-process-buffer` (binded to
  C-cC-l by default).  If `gams-always-popup-process-buffer` is assigned
  nil, the process buffer does not popup.  `gams-popup-process-buffer`
  makes the process buffer popup.


* Changed the default value of `gams-template-cont-color` to nil.  Non-nil
  makes the program very slow.  If you want to make the template content
  buffer colored, set it by yourself.


* If you are an Emacs21 user, please set `gams-display-small-logo` to t.
  Something may happen on the modeline :-)


* Supported XEmacs.  But it is incomplete in the following aspects.

  1. I do not support the level 2 coloring (e.g., no color on explanatory
     text etc.).  So, even if you select the level 2 coloring with
     `gams-choose-font-lock-level`, the coloring level is 1.

  2. Many commands may not work on XEmacs.  As far as I know,
     `gams-comment-dwim`, `gams-comment-dwim-inline` do not work.

  I tested the program only with XEmacs 21.4 on MS windows.


* Fixed the bug in GAMS-TEMPLATE mode.


Version 1.6 (Sat Sep  7, 2002)
----------------------------------

* Modified `gams-comment-dwim` and `gams-comment-dwim-inline` (M-; and C-;
  respectively).  Now, you can select the position of end-of-line and
  inline comment when you insert them.

* Until the previous version, coloring doesn't work when you edit already
  written set elements in a slash pair.  I modified the program so that
  coloring works in such a situation.

* Changed key-bindings.

  Emacs Lisp Manual says

>  "The key sequences bound in a major mode keymap should usually start
>  with `C-c`, followed by a control character, a digit, or `{`, `}`, `<`,
>  `>`, `:` or `;`.  The other punctuation characters are reserved for
>  minor modes, and ordinary letters are reserved for users.".

  The previous key-bindings in GAMS mode are against this rule.  So, I
  have changed the default key-bindings.  In the new key-bindings, I
  attached C- (control key) to the old ones.

  For example,

    Old binding       New binding

    C-ck      =>  C-cC-k
    C-cd      =>  C-cC-d
    C-ce      =>  C-cC-e

  If you don't like these key-bindings, please change them by yourself.
  Key-bindings in other modes remain the same.  Please see the help in
  each mode or see the refcard "refcard-gams.pdf".

* Added the new variable `gams-indent-number-equation`.

* Fixed the bug in "dot-emacs-sample".  Until the previous version,
  (require 'gams) is located at the beginning of "dot-emacs-sample".  But
  some of settings are not valid if they are located after (require
  'gams).  So, if you use (require 'gams) in ".emacs.el", you must put it
  at the end of all GAMS settings.  But I recommend `autoload` rather than
  `require`.  See the new "dot-emacs-sample".

* Fixed the bug in `gams-ol-mark`.

* Changed the default value of `gams-docs-view-program` to
  "c:/Program Files/Adobe/Acrobat 5.0/Reader/AcroRd32.exe".

* Changed the default coloring.

* Fixed various minor bugs.


Version 1.5 (Fri Aug 23, 2002)
----------------------------------

* Modified `gams-font-lock-keywords-1` and `gams-font-lock-keywords-2`.

* Until the version 1.4, the automatic indent has many bugs and does not
  work well in various situations.  It is mainly because my rule and
  program for indent are ad-hoc.  In this version, I have modifed the
  large part of codes for automatic indent.  New codes may include (new)
  bugs, but they will generally work better than old ones.

  In the new indent rule, a line is indented properly only if the previous
  lines are already indented properly.

* Added the refcard.


Version 1.4 (Mon Aug  5, 2002)
----------------------------------

* Added the new function `gams-insert-on-off-text` which is binded to C-cc
  by default.  This command inserts an ontext-offtext pair.  If you attach
  universal-argument, this encloses the specified region with an
  ontext-offtext pair.

* Added the new face `gams-title-face`.

* Fixed the bugs in `gams-comment-dwim` and `gams-comment-dwim-inline`.

* Fixed bugs in automatic indentation and coloring.  Thanks to Marko
  Loparik.

* Added the new variable `gams-indent-equation-on` Non-nil means indent
  equation blocks.  If nil, already written equations are not affected by
  TAB.  Its default value is t.

* The values of `gams-inlinecom-symbol-start-default`,
  `gams-inlinecom-symbol-end-default`, and `gams-eolcom-symbol-default`
  are used as default inline and end-of-line comment symbols The default
  values of these variables are "{", "}", "!" respectively.

* If $inlinecom or $eolcom do not exists in the file, `gams-comment-dwim`
  and `gams-comment-dwim-inline` insert their default values determined by
  the variables `gams-inlinecom-symbol-start-default`,
  `gams-inlinecom-symbol-end-default`, and `gams-eolcom-symbol-default`.
  If you attach the universal argument when executing `gams-comment-dwim`
  and `gams-comment-dwim-inline`, you are asked which symbol to be
  inserted.

* Added the new function `gams-ol-item` binded to T in GAMS-OUTLINE mode.
  You can select viewable item combination from registered list.  You can
  register a new item combination in GAMS-ITEM-SELECT mode
  (`gams-ol-select-item`).

* Added the new function `gams-ol-select-quit` and `gams-ol-select-select`
  in GAMS-ITEM-SELECT mode.

* Fixed the bug in automatic indentation.


Version 1.3.1 (Sun Apr 14, 2002)
----------------------------------

* Fixed the bug in GAMS-OUTLINE mode.  Now, the values of REPORT SUMMARY
  field are displayed correctly.

* Modified `gams-calculate-indent-decl`.  Indentation rule for declaration
  type block is modified.

* Fixed the bug in colorization for inline and eol comments.

* Fixed the bug in colorization for explanatory text.


Version 1.3 (Mon Apr  1, 2002)
----------------------------------

* Supported automatic indentation.  You can indent GAMS program according
  to GAMS syntax.

  As in most major modes in Emacs, the indent-line function
  (`gams-indent-line`) is binded to TAB key.  By typing TAB key, you can
  indent the current line.  To indent whole lines in a region, use M-C-\
  (`indent-region`).  When you type RET and make a new line, indent is
  automatically inserted (`gams-newline-and-indent)`.

  If you want to use TAB key to insert TAB itself and bind
  `gams-indent-line` to another key, put the following setting in your
  "~/.emacs.el".

        (add-hook 'gams-mode-hook
                '(lambda ()
                 (let ((map gams-mode-map))
                  (define-key map [f2] 'gams-indent-line)
                  (define-key map "\t" 'gams-insert-tab))))

  In this example, `gams-indent-line` is binded to F2 key and the command
  for inserting TAB (`gams-insert-tab`) is binded to TAB key.

  Automatic indentation is off in the following cases: (i) In table
  blocks.  Since in table blocks format matters, I make indentation off
  there. (ii) In a ontext-offtext pair.  (iii) For already written
  equations in normal part (not in equations block).

  Four new customizable variables for indentation are added.
  `gams-indent-on`, `gams-indent-number`, `gams-indent-number-loop` and
  `gams-indent-number-mpsge`.  If you want to make automatic indentation
  off, set `gams-indent-on` to nil.  Its default value is of course t :-)

  Although I have tested indentation in several GMS files, it is likely
  not to work in various cases.  If you encounter odd behaviors of
  automatic indentation, please let me know it and send me an example
  program in which indentation does not work well.

  To make automatic indentation in GAMS mode work well, please end a
  reserved word block (e.g. parameter, table, set blocks etc.) with a
  semicolon (;) although it may not be necessarily required in GAMS
  syntax.

  I am a beginner of GAMS and don't know proper programming style in GAMS.
  So indentation rule is determined mainly by my tastes.  If you have
  suggestions or requests for indentation rule, please let me know it!

* Added the new customizable variable `gams-insert-dollar-control-on`.
  Until the previous version, $ key is binded to executing
  `gams-insert-dollar-control`.  But now $ key is binded to inserting $
  itself by default.  If you want to use $ key to execute
  `gams-insert-dollar-control`, set this variable to non-nil.

* Supported the rich coloring like GAMSIDE.  Newly introduced customizable
  faces are `gams-string-face`, `gams-slash-face`, `gams-operator-face`,
  `gams-explanation-face`, `gams-oth-cont-face`.  If you encounter odd
  behaviors of coloring, please let me know them with an example GAMS
  program in which coloring does not work well.  I'll fix them.  For Emacs
  21 users, please read BUGS file.

* Speed up coloring in GAMS mode!  Now, coloring (font-lock) requires much
  less time in GAMS mode.  In the previous version of gams.el, coloring
  requires extra time because of my silly mistake in the program :-)

* Added the new function `gams-choose-font-lock-level`.  This command
  changes the font-lock (coloring) level in GAMS, GAMS-LST, GAMS-OUTLINE
  modes.  By default, it is binded to C-cf in all three modes.  GAMS
  program files or LST files are often very large and font-lock requires
  much time to color such big files.  So before you open a big file, you
  had better change the font-lock level by this command.  The number of
  levels is three: 0, 1, and 2: 0 means no color (font-lock-mode is off),
  1 means minimum color, and 2 means maximum color.  If you want to open a
  big file, you had better set the font-lock level to 0.  The default
  font-lock level in each mode is determined by the value of customizable
  variables `gams-font-lock-level`, `gams-lst-font-lock-level`, and
  `gams-ol-font-lock-level`.  All default values are 2 (maximum).

* Supported `font-lock-fontify-block` (binded to M-gM-g).  With this
  command, you can re-color a part around the cursor (not an entire
  buffer).

* Added the new variable `gams-mode-load-hook`.  The content of this hook
  variable is run after "gams.el" is loaded.

* Changed `gams-outline` to make GAMS-OUTLINE mode faster.

* Added the new variable `gams-system-directory`.

* Added the new function `gams-modlib` (binded to C-cz).  With this
  command, you can extract a model from GAMS model library.  To use this,
  you must set the GAMS system directory to the variable
  `gams-system-directory`.

* Added the new function `gams-option` which is evoked through
  `gams-start-menu` (C-ct).  By selecting "Change option" in the process
  start menu, you can change and register several combinations of options.
  Registered option combinations are stored in the file
  `gams-statement-file`.

* Fixed the typo in "dot-emacs-sample".  Thanks to Steven Dirkse.

* Modified GAMS-OUTLINE mode so that the values of items in REPORT SUMMARY
  (NONOPT, INFEASIBLE, etc.) are displayed.

* Modified GAMS-OUTLINE mode coloring for SOLVER STATUS and REPORT
  SUMMARY.  I assume that 1, 2, and 8 of the value of MODEL STATUS mean no
  error (I am not sure whether this is appropriate or not).  If SOLVER
  STATUS and REPORT SUMMARY parts indicate some errors, they are colored.

* Fixed the bug in coloring for copied program listing in GAMS-LST mode.

* Thanks to Marko Loparik for his bug reports and suggestions.

* Fixed the bugs in coloring of GAMS-LST mode and added new coloring.

* Modified `gams-insert-single-quotation`.  Until the previous version,
  this command inserts "`'" if `gams-close-single-quotation-always` is
  non-nil.  The new one inserts "''".  The default value of
  `gams-close-single-quotation-always` has changed to nil.

* Added new functions `gams-comment-dwim` and `gams-comment-dwim-inline`
  (binded to M-; and C-; respectively).  With these commands, you can
  easily insert end-of-line or inline comments.  The end-of-line and
  inline comment symbols are determined by $eolcom and $inlinecom dollar
  control options in the file.  If comment symbols have already been
  specified in the file, they are used for these two commands.  Otherwise,
  you will be asked which comment symbols to use and $eolcon or $inlinecom
  will be inserted at the first line in the file automatically.  In MPSGE
  block, "!" is always used as the end-of-line comment symbol.  The
  default comment symbols are determined by the variables
  `gams-inlinecom-symbol-start-default`,
  `gams-inlinecom-symbol-end-default`, and `gams-eolcom-symbol-default`.
  The default values of these variables are "{", "}", "!" respectively.
  There is one more new variable `gams-comment-column`.

* Added the new variable `gams-template-cont-color`.  If this variable is
  assigned non-nil, the *Template Content* buffer is colorized.  The
  default value is t.  If you set nil to this variable, TEMPLATE mode
  works faster.

* Fixed various minor bugs.


Version 1.2 (Tue Feb  5, 2002)
----------------------------------

* Added new functions `gams-ol-widen-one-line` and
  `gams-ol-narrow-one-line` (binded to `o` and `l` respectively).  These
  commands change the widow height in GAMS-OUTLINE mode.

* Added a new function `gams-comment-on-off-text` (binded to `C-cC`).
  When this command is executed on a $ontext ($offtext), both $ontext
  $offtext are commented out (or uncommented out if they are already
  commented out).

* Added a new function `gams-remove-on-off-text` (binded to `C-cG`).  When
  this command is executed on a $ontext ($offtext), both $ontext
  ($offtext) and the corresponding $offtext ($ontext) are removed.

* Changed the default value of `gams-recenter-font-lock` to nil because it
  takes much time to recenter a relatively large buffer.

* Supported comment prefix other than *.  If you use $comment control to
  set your own comment prefix, it is automatically used in GAMS mode.  But
  a comment prefix other than * may not be recommended (?)

* Fixed the bug of font-lock in GAMS.  Until the previous version, the
  ontext-offtext region which includes dollar mark is not colored in Emacs
  20.  Now, such a region can be colored both in Emacs 20 and 21.

* Fixed the typo in dot-emacs-sample file.  Thanks to C. Starkweather.

* Several minor changes.


Version 1.1 (Sun Jan 20, 2002)
----------------------------------

* The name of GAMS-OVERVIEW mode is changed to GAMS-OUTLINE mode. overview
  or ov in the names of functions and variables are changed to outline or
  ol respectively.

  For example,
  `gams-overview` => `gams-outline`.
  `gams-ov-height` => `gams-ol-height`.

  Especially, take care of the customizable variables such as
  `gams-ol-height`, `gams-ol-height-two`, `gams-ol-view-item`.

* Supported `customize`.  You can change the values of customizable
  variables in GAMS mode by customize command.  Try to type M-x
  customize-apropos-groups [RET], gams [RET].

* Added the original faces for GAMS mode.  If you want to change default
  faces, use `custom-set-faces` (see "dot-emacs-sample" file) or M-x
  customize-face.

* Added the new function `gams-view-docs` (binded to `C-cm` by default)
  which enables you to view GAMS pdf manuals from Emacs.  Set proper
  values to the customizable variables `gams-docs-dir` and
  `gams-docs-view-program`.

* Added the new function `gams-jump-on-off-text` (binded to `C-cg` by
  default).  If you execute this command on $ontext ($offtext), then you
  jump to the corresponding $offtext ($ontext).

* Supported menu.  Useless?

* The author's email address is changed from <ged9203@srv.cc.hit-u.ac.jp>
  to <zbc08106@park.zero.ad.jp>.



Version 1.08 (Mon Dec  3, 2001)
----------------------------------

* Sorry, but I changed the name of the program from "gams-mode.el" to
  "gams.el" again.  It is because the name "gams-mode.el" is already used
  in the lisp written by Winston C. Yang (<winston@cs.wisc.edu> or
  <http://www.cs.wisc.edu/~winston/>).

* Added the GAMS-OVERVIEW mode.  Newly added custumizable variables are
  `gams-ov-height`, `gams-ov-height-two`, and `gams-ov-view-item`.

* Changed a lot of default keybindings in the GAMS-LST mode so that
  similar keybindings are applied to both the LST and OVERVIEW mode.  See
  the help in both modes for keybindings.

* Added the variable `gams-recenter-font-lock`.  Non-nil means font-lock
  again with recentering.  If your computer is slow, you had better set
  this to nil.

* Changed the default values of `gams-statement-upcase` and
  `gams-dollar-control-upcase` to nil.

* Changed the regular expression for `gams-font-lock-keywords`.

* Fixed various minor bugs.

* Modified the "dot-emacs-sample" file.  Thanks to Steven Dirkse.



Version 1.07.1 (Tue Oct 23, 2001)
----------------------------------

* Changed the name of the program from "gams.el" to "gams-mode.el".

* Fixed the bug of `gams-fill-paragraph` reported by Collin Starkweather.

* Fixed the bug of `gams-view-lst` and `gams-jump-to-lst`.



Version 1.07 (Mon Sep 24, 2001)
----------------------------------

* Added Easy templates handling (GAMS-TEMPLATE).  `gams-template` binded
  to `C-ce` by default.

* Multi processes.  Until ver 1.06, you can run only one process of GAMS
  in an Emacs.  But from this version, you can run multiple GAMS processes
  simultaneously if you set a variable `gams-multi-process` to non-nil.

* Added `gams-indent-line-function`.



Version 1.06 (Thu Sep 13, 2001)
----------------------------------

* Made a little change on the functions `gams-insert-statement` and
  `gams-insert-dollar-control`.

* TAB key is binded to inserting TAB.

* Fixed various bugs.



Version 1.05 (Mon Sep  3, 2001)
----------------------------------

* Added a variable `gams-file-extension`.  This variable is a list of
  extensions of files in which GAMS mode starts automatically.

* Changed the setting in .emacs.  Now you don't need to set
  auto-mode-alist and autoload in .emacs.  Just write (load "gams").  See
  the file `emacs-sample`.

* Corrected many typos and misspelling.

* Fixed various minor bugs.

* Fixed the bug in `gams-insert-dollar-control`.



Version 1.04 (Sat Sep  1, 2001)
----------------------------------

* Added a new function `gams-lst-jump-to-error-file` binded to `g` which
  was previously binded to `gams-lst-view-gms`.  Now you can jump to error
  places in included files inserted by, for example, $libinclude or
  $batiinclude statements.

* Added font-lock (colorization) to GAMS-LST mode so that keyword VAR,
  PARAMETER etc. are colorized.



Version 1.03 (Sat Aug 25, 2001)
----------------------------------

* Made a process window not disappear.

* Made a little change on `gams-start-menu`.

* Add a function `gams-insert-comment` and a variable `gams-user-comment`
  to insert user defined comment template.

* Set the auto-fill-mode off by default.



Version 1.02 (Thu Aug 23, 2001)
----------------------------------

* Fixed the bug in `gams-insert-parens` reported by Steven Dirkse.

* Fixed other various bugs.

* Added a variable `gams-statement-regexp-default` for font locking
  (colorization).

* Changed the default value of `gams:process-command-option`.

* Added a variable `gams-use-mpsge`.



Version 1.01 (Tue Aug 21, 2001)
----------------------------------

* Fixed the bug reported by Tor-Martin Tveit and Steven Dirkse.

* Changed `gams-insert-statement` and `gams-insert-dollar-control`.

* More items added to `gams-statement-up` by Steven Dirkse.





--------------------
Local Variables:
mode: markdown
fill-column: 74
coding: utf-8
End:
