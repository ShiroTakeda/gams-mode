<!--
Author: Shiro Takeda
Maintainer: Shiro Takeda
-->

Known bugs and problems of GAMS mode.
============================================================

## Older Versions of Emacs

GAMS mode requires Emacs 27.1 or later. It does not support Emacs 26 or earlier.


## Viewing documents

The `gams-view-document` command (C-c C-m) may not open the offline manual of older versions of GAMS, because their folder structure is different from that of the current GAMS. In this case, set `gams-docs-directory` to the folder that contains `index.html` of the manual. The online manual can be opened regardless of the version of GAMS.


## Ending GAMS Statement Blocks with Semicolons

Automatic indentation and syntax highlighting often fail when GAMS statement blocks do not end with a semicolon (;). Although GAMS syntax does not necessarily require a semicolon (it is often optional), please end statement blocks with a semicolon.


## Keep GAMS Declaration Blocks Small

You might often include many elements in one declaration block. For example, you may declare hundreds of sets in one `set` statement. However, such large declaration blocks often make GAMS mode extremely slow because it requires a lot of time to color the buffer. Therefore, it is better to divide large declaration blocks into several smaller blocks.


## TAB key

Emacs comes with various major modes such as C mode, Perl mode, Fortran mode, Java mode, LaTeX mode, etc. In these major modes, the TAB key is conventionally bound not to insert the TAB character itself but to another function, namely, indentation. GAMS mode follows this convention. Therefore, in GAMS mode, the TAB key is used to indent the current line and not to insert a TAB character.

If you want to use the TAB key to insert a TAB character, add the following code to your `init.el`:

```emacs-lisp
(add-hook 'gams-mode-hook
          (lambda ()
            ;; Bind the F2 key to indentation.
            (define-key gams-mode-map [f2] 'gams-indent-line)
            ;; Bind the TAB key to inserting a TAB character.
            (define-key gams-mode-map "\t" 'gams-insert-tab)))
```

With this code, the TAB key will be bound to insert a TAB character, and the F2 key will be bound to indentation.

If you do not need automatic indentation at all, add the following code instead. The TAB key inserts a TAB character, and the RET key inserts a newline without indentation.

```emacs-lisp
(setq gams-indent-on nil)
```


## File name

File names with spaces and parentheses, such as "test (example 1).gms", can be used. However, the following file names cause problems:

- File names with commas, such as "a,b.gms". GAMS treats a comma as a separator of command line options.
- On Japanese Windows, file names with characters whose second byte in Shift_JIS is a backslash, such as "表", "ソ", "十", "予", and "能". The LST file is not created, or is created with a wrong name. Other Japanese characters can be used.

If you have trouble with a file name, use only letters, numbers, hyphens, and underscores.



<!--
--------------------
Local Variables:
mode: markdown
fill-column: 76
coding: utf-8-dos
End:
-->
