<!--
Author:			Shiro Takeda
First-written:  <2026-11-28>
Time-stamp: <2026-12-05 01:33:43 st>
-->

------------------------------------------------------------

# A list of TODO for GAMS mode.

## TODO A command that converts equations to LaTeX format.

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

The fixed items are listed above. The following were reviewed and left
unchanged on purpose:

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

Done: ERT tests were added in test/gams-mode-test.el (19 tests: settings in
the leading comment lines, quoting of command arguments, reading and saving
the user data file, loading and saving the template file, and regression tests
for items 1, 2, and 8-11). They run with "make test" and in CI after
byte-compiling. The tests redirect user-emacs-directory, gams-user-data-file,
and gams-template-file to a temporary directory and remove
gams-kill-emacs-hook, so they never touch the files of the user. They passed
on Emacs 28.1, 30.2, and 31.1 on Windows. package-lint is enabled in CI for
the snapshot build with package-lint-main-file set to gams-mode.el.

Remaining:

- Check the first CI run on GitHub: the YAML, the tests on Emacs 25.1 and
  27.1, and the installation of package-lint have not been checked.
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
- Checked, no change needed: the MELPA package includes gams-commands.txt and
  gams-commands-dollar.txt. The MELPA recipe lists both files in :files, and
  the packages on MELPA (20260121.924) and MELPA Stable (7.1) contain them.

### TODO 16. Sample files are not in the MELPA package.

The MELPA recipe does not include the sample template file gams-template.txt
or gams-setting-sample.el, but doc/gams-mode.texi says of the template file
"A sample file ships with the package." Users who install from MELPA cannot
find these files. Either add them to the recipe in melpa/melpa (this needs a
pull request to MELPA) or change the manual and README.md to say that the
files are in the GitHub repository. (The info manual is missing from MELPA
Stable 7.1 only because that tag predates doc/gams-mode.texi in the recipe.)

### TODO 17: DOCSTRING

気づいた点

2. checkdoc の警告が新たに2件出ます：gams-sil-item-flag と gams-ol-item-flag は名前が -flag で終わるため、docstring を「Non-nil means」で始めるよう警告されます。中身は真偽値ではなく項目の組み合わせ（alist）なので、正確さを優先してこの書き出しにはしていません。
   - 対応済み（2026-12-05）：gams-mode-new.el で gams-sil-item-flag を gams-sil-item-selection に、gams-ol-item-flag を gams-ol-item-selection に改名した（旧名のエイリアスは残さない）。checkdoc の上記2件の警告は出なくなった。

3. 既にほぼ全ての変数、関数に docstring が付加されているが、その既存の docstring を適切に修正してください。
   - 作業中（2026-12-05、gams-mode-new.el）：段階 1（ファイル全体：checkdoc の警告 55 件、スペルミス、先頭の `*`、曲がった引用符）は完了。段階 2（中身の書き直し）はモードごとに進める。GAMS mode 本体は完了。残りは LST、TEMPLATE、SIL/SID、OUTLINE、MODLIB、LXI。
   - 2026-12-05：段階 2 のグループ 2（LST：Include File Summary と align 関連の関数も含む）を完了。残りは TEMPLATE、SIL/SID、OUTLINE、MODLIB、LXI。
   - 2026-12-05：段階 2 のグループ 3（TEMPLATE）を完了（gams-mode-new.el）。残りは SIL/SID、OUTLINE、MODLIB、LXI。
   - 2026-12-05：段階 2 のグループ 4（SIL/SID）を完了（gams-mode-new.el）。残りは OUTLINE、MODLIB、LXI。
   - 2026-12-05：段階 2 のグループ 5（OUTLINE）を完了（gams-mode-new.el）。残りは MODLIB、LXI。
   - 2026-12-05：段階 2 のグループ 6（MODLIB）を完了（gams-mode-new.el）。残りは LXI。
   - 2026-12-05：段階 2 のグループ 7（LXI）を完了（gams-mode-new.el）。これで段階 2 はすべて完了。

4. docstring の修正中に気づいた問題（docstring 以外なので未修正）
   - `gams-stat-write-list` はどこからも呼ばれていない。
   - `gams-comment-indent` は `(interactive "*")` だが必須引数を2つ取るため、M-x で呼ぶとエラーになる。
   - `gams-lst-insert-item` は `(interactive)` だが必須引数を取るため、M-x で呼ぶとエラーになる。
   - `gams-sil-help` などのヘルプ文字列（docstring ではない）に "identifers" などのスペルミスが残っている。
   - （以下はグループ 2 で気づいたもの）
   - `gams-lst-exit` は OUTLINE バッファの名前を `buffer-file-name` から作っているため、OUTLINE バッファが削除されない（`gams-lst-kill-buffer` は `buffer-name` を使っている）。
   - `gams-lst-kill-buffer` は `gams-lst-jump-to-input-file` で GMS バッファに切り替えた後に `gams-lst-ol-buffer-point` を読むため、LST バッファのローカル値ではなく既定値が使われる可能性がある。
   - `gams-lst-get-input-filename` は、FILE SUMMARY がなく GMS ファイルも見つからないとき、`(file-exists-p nil)` でエラーになる。
   - `gams-align-block` で "o"（table 以外）を選ぶと、`gams-align-default-spacing` が 0 に書き換えられる。
   - `gams-align-return-point-mpsge` はどこからも呼ばれておらず、`throw` より後のコードは実行されない。
   - （以下はグループ 3 で気づいたもの）
   - `gams-user-template-alist-init-alt` は使われていない。`gams-template-show-temp-list` はどこからも呼ばれず、キーにも割り当てられていない。
   - `gams-temp-delete` と `gams-temp-change-template-file` は確認に `read-char` を使っており、`y` 以外のどのキーでも「いいえ」になる（ほかの確認は `y-or-n-p` に変更済み）。
   - `gams-temp-edit-save-sub` のプロンプト "This template name is already exists." は文法が誤っている（"is already used" などが正しい）。
   - `gams-add-template-file` は名前と違い、ファイル名ではなくテンプレート名を保持している（内部変数なので改名も検討できる）。
   - （以下はグループ 4 で気づいたもの）
   - `gams-sil-get-alist-mpsge` の正規表現で `"commodity"` と `"consumer"` の間に `\\|` が抜けており、`$commodity:` と `$consumer:`（単数形）のブロックが認識されない。
   - `gams-sil-get-alist-dollar` の `(re-search-forward " \t" ...)` は「空白の後にタブ」という並びを探しており、`"[ \t]"` の誤りと思われる。
   - `gams-sil-select-quit`（q）は `gams-sil-select-select`（RET）と同じく選択を反映する。キャンセルのつもりで q を押しても変更が反映される。
   - `gams-sil-select-mode` は `(interactive)` だが必須引数を取るため、M-x で呼ぶとエラーになる。
   - 次は使われていない：`gams-sil-buffers-to-kill`、`gams-sil-item-make-number-list`、`gams-regexp-declaration-sub`、`gams-in-alias-p`、`gams-sid-search-id-in-current-file`。
   - `gams-sil-get-file-buffer-force` には reftex から写したコメント（"license to kill" など）が残っている。
   - （以下はグループ 5 で気づいたもの）
   - `gams-ol-refresh` の条件が逆になっている。`verify-visited-file-modtime` はファイルがディスク上で変更されていないときに t を返すため、LST ファイルが更新されていないときに作り直し、更新されたときは "The LST file is not updated." と表示する。
   - `gams-ol-toggle-all-on` と `gams-ol-toggle-all-off` は 9 行だけ処理するが、項目の種類は 10 個（`INF` を含む）あるため、最後の種類が変わらない。
   - `gams-ol-report-summary-region` の正規表現 `"\n\|\f\|\r"` の `\r` は、復帰文字ではなく文字 `r` に一致する。そのため `r` で始まる行で REPORT SUMMARY が終わったと判断される。
   - `gams-ol-mode-map` で `l` に `recenter` と `gams-ol-widen-one-line` の両方を割り当てており、`recenter` は上書きされている。`gams-ol-help` には "v  Recenter." とあるが、`v` には何も割り当てられていない。
   - `gams-ol-select-quit`（q）は `gams-ol-select-select`（RET）と同じく選択を反映する（SIL と同じ問題）。
   - `gams-ol-select-mode` は `(interactive)` だが必須引数を取るため、M-x で呼ぶとエラーになる。
   - `gams-ol-item-make-number-list` は使われていない。`gams-ol-item-renumber` はリストの順序を逆にする（SIL と同じ）。
   - メッセージのスペルミス："toogle"（`gams-ol-show-key`）、"correspoding"（`gams-ol-view-quit`）、"binded"（`gams-ol-item-view`）。
   - （以下はグループ 6 で気づいたもの）
   - `gams-modlib-search-library` は項目のプログラムファイルも検索するが、ファイル名を `(cdr (assoc "file" ele))` からそのまま作っている。複数のファイルを持つ項目では "a.gms,b.inc" のような名前になり、ファイルが見つからないため検索されない。
   - `gams-modlib-extract-current-item` は `(concat dir fname)` でファイル名を作るため、入力したディレクトリ名の末尾に `/` がないと、抽出したファイルを開けない。
   - `gams-model-library` は、ディレクトリが見つからないとき `(message "%s does not exist." dir)` を dir が nil のまま呼ぶため、"nil does not exist." と表示される。
   - `gams-modlib-create-alist` は列数を正規表現 `Columns = \([0-9]\)` で読むため、列数が 10 以上だと 1 桁目しか読まれない。
   - `gams-modlib-show-code-buffer-height` と `gams-modlib-show-exp-buffer-height` はどこでも設定されず、常に nil（画面を半分に分割）になる。
   - `gams-modlib-extract-files-internal` は `(interactive)` だが必須引数を取る。また `(setq lib lib)` は何もしない。
   - `gams-modlib-extract-current-item` などの確認に `read-char` を使っており、`y` 以外のどのキーでも「いいえ」になる。
   - `gams-modlib-words-to-list` の docstring の例は語の順序が実際と逆だった（docstring は修正済み。OR 検索なので動作には影響しない）。
   - メニューの "Scroll pgae down" のスペルミス。`gams-modlib-help` に J と K（ページ単位のスクロール）が書かれていない。
   - （以下はグループ 7 で気づいたもの）
   - `gams-lxi-mode-start` は `gams-lxi-gms-file` に GAMS-LXI バッファの `(buffer-file-name)`（nil）を設定している。この変数はどこでも使われていない。
   - `gams-lxi-jump-to-gms-file` は `gams-lxi-gms-buffer` が nil かどうかだけを調べ、`buffer-live-p` を調べない。GMS バッファを削除した後に呼ぶと、削除済みのバッファに `switch-to-buffer` してエラーになる。また、削除済みのバッファからはファイル名が得られないため、GMS ファイルを開き直す処理も働かない。
   - `gams-lxi-calculate-region` は `(< beg 0)` で範囲の先頭を補正しているが、`beg` が 0 のときは補正されない（`(< beg 1)` が正しいと思われる）。
   - `gams-lxi-show-item-process` は LST ファイル名を引用符で囲まずにシェルのコマンドを作っているため、空白を含むパスで失敗する。
   - `gams-lxi-scroll` と `gams-lxi-scroll-down` はどのキーにも割り当てられておらず、どこからも呼ばれていない。
   - メッセージのスペルミス："Foled all items."、"Unfoled all items."（`gams-lxi-fold-all-items`、`gams-lxi-unfold-all-items`）。`gams-lxi-create-lxi-buffer` のメッセージ "LXI (GLX) file is not created.  See ..." は文が途中で終わっている。
   - `gams-lxi-help` に、スクロールのキー（d、f、g、h、j、k など）と `r`（`gams-lxi-update`）が書かれていない。
   - `gams-lxi-import-command-name` の docstring の設定例は、誤って `gams-lxi-command-name` を設定していた（docstring は修正済み）。


<!--
--------------------
Local Variables:
fill-column: 80
mode: markdown
End:
-->

