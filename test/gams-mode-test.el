;;; gams-mode-test.el --- ERT tests for GAMS mode  -*- lexical-binding: t -*-

;; This file is not part of GNU Emacs.

;;; Commentary:

;; Run the tests from the top directory of the repository with
;;
;;   emacs -Q -batch -L . -l test/gams-mode-test.el \
;;         -f ert-run-tests-batch-and-exit
;;
;; The tests do not need GAMS.  Before gams-mode.el is loaded, the user
;; data file, the template file, and `user-emacs-directory' are redirected
;; to a temporary directory, so that the tests never read or write the
;; files of the user.

;;; Code:

(require 'ert)
(require 'cl-lib)

(defvar gams-mode-test--dir (file-name-as-directory
                             (make-temp-file "gams-mode-test" t))
  "Temporary directory used by the tests.")

;; Redirect all files that GAMS mode reads or writes.  These must be set
;; before gams-mode.el is loaded.
(setq user-emacs-directory gams-mode-test--dir)
(defvar gams-user-data-file (expand-file-name "user-data.txt" gams-mode-test--dir))
(defvar gams-template-file (expand-file-name "template.txt" gams-mode-test--dir))
(with-temp-file gams-user-data-file)

;; Load the modified version.  It provides `gams-mode', so the
;; `require' below does not load gams-mode.el.
(require 'gams-mode)

;; Never save anything when the test run exits.
(remove-hook 'kill-emacs-hook 'gams-kill-emacs-hook)
(add-hook 'kill-emacs-hook
          (lambda () (ignore-errors (delete-directory gams-mode-test--dir t))))

(defun gams-mode-test--file (name &optional contents)
  "Return the name of file NAME in the test directory.
If CONTENTS is non-nil, write it to the file first."
  (let ((file (expand-file-name name gams-mode-test--dir)))
    (when contents
      (let ((coding-system-for-write 'utf-8-unix))
        (with-temp-file file (insert contents))))
    file))

(defmacro gams-mode-test--with-gms (text &rest body)
  "Run BODY in a temporary GAMS mode buffer containing TEXT."
  (declare (indent 1) (debug t))
  `(with-temp-buffer
     (insert ,text)
     (gams-mode)
     ,@body))

(defmacro gams-mode-test--with-buffer (&rest body)
  "Run BODY in a new ordinary buffer and kill it afterwards.
Unlike `with-temp-buffer', the buffer name does not start with a space,
so undo is enabled in it."
  (declare (indent 0) (debug t))
  (let ((buf (make-symbol "buf")))
    `(let ((,buf (generate-new-buffer "gams-mode-test")))
       (unwind-protect
           (with-current-buffer ,buf ,@body)
         (kill-buffer ,buf)))))

;;;; Settings in the leading comment lines (*#! and others).

(ert-deftest gams-mode-test-get-builtin ()
  (gams-mode-test--with-gms "*#! gams a.gms\nset i;\n"
    (should (equal (gams-get-builtin "#!") "gams a.gms")))
  (gams-mode-test--with-gms "* title\n*#!gams b.gms lo=3\nset i;\n"
    (should (equal (gams-get-builtin "#!") "gams b.gms lo=3")))
  ;; Only the leading comment lines are searched.
  (gams-mode-test--with-gms "set i;\n*#! gams a.gms\n"
    (should-not (gams-get-builtin "#!")))
  (gams-mode-test--with-gms ""
    (should-not (gams-get-builtin "#!"))))

(ert-deftest gams-mode-test-update-builtin ()
  ;; Replace an existing value.
  (gams-mode-test--with-gms "* title\n*#! gams a.gms\nset i;\n"
    (gams-update-builtin "#!" "gams b.gms")
    (should (equal (buffer-string) "* title\n*#! gams b.gms\nset i;\n")))
  ;; Add a new line after the leading comment lines.
  (gams-mode-test--with-gms "* title\nset i;\n"
    (gams-update-builtin "#!" "gams c.gms")
    (should (equal (gams-get-builtin "#!") "gams c.gms"))
    (should (string-match-p "\\`\\* title\n\\*#!gams c.gms\nset i;\n\\'"
                            (buffer-string)))))

;;;; Quoting of command arguments.

(ert-deftest gams-mode-test-quote-command-argument-posix ()
  (cl-letf (((symbol-function 'gams-command-dos-shell-p) #'ignore))
    (should (equal (gams-quote-command-argument "a.gms") "'a.gms'"))
    (should (equal (gams-quote-command-argument "my file.gms") "'my file.gms'"))
    (should (equal (gams-quote-command-argument "it's.gms")
                   "'it'\"'\"'s.gms'"))
    (should (equal (gams-quote-command-argument "%gams.sysdir%")
                   "'%gams.sysdir%'"))))

(ert-deftest gams-mode-test-quote-command-argument-dos ()
  (cl-letf (((symbol-function 'gams-command-dos-shell-p) (lambda () t)))
    (should (equal (gams-quote-command-argument "my file.gms")
                   (shell-quote-argument "my file.gms")))))

(ert-deftest gams-mode-test-command-dos-shell-p ()
  (let ((shell-file-name "C:/Windows/System32/cmd.exe"))
    (should (gams-command-dos-shell-p)))
  (let ((shell-file-name "/bin/bash"))
    (should-not (gams-command-dos-shell-p))))

;;;; User data file.

(ert-deftest gams-mode-test-check-user-data-value ()
  (should-not (gams--check-user-data-value :statements '("a" "b")))
  (should-not (gams--check-user-data-value :commands '(("1" . "gams"))))
  (should-not (gams--check-user-data-value :outline-items '(("1" (0 1 1)))))
  (should-error (gams--check-user-data-value :statements '(a)))
  (should-error (gams--check-user-data-value :commands '(("1" . 2))))
  (should-error (gams--check-user-data-value :outline-items '(("1" (0 2)))))
  (should-error (gams--check-user-data-value :options 'not-a-list)))

(defun gams-mode-test--read-user-data (text)
  "Return the settings read from TEXT."
  (with-temp-buffer
    (insert text)
    (with-syntax-table emacs-lisp-mode-syntax-table
      (gams--read-user-data))))

(ert-deftest gams-mode-test-read-user-data ()
  ;; Version 1.
  (let ((data (gams-mode-test--read-user-data
               ";; comment\n(:version 1\n :commands ((\"1\" . \"gams\"))\n :statements (\"set\"))\n")))
    (should (equal (plist-get data :commands) '(("1" . "gams"))))
    (should (equal (plist-get data :statements) '("set")))
    (should-not (plist-member data :version)))
  ;; Legacy setq entries are read as data.
  (let ((data (gams-mode-test--read-user-data
               "(setq gams-user-option-alist '((\"1\" . \"lo=3\")))\n")))
    (should (equal (plist-get data :options) '(("1" . "lo=3")))))
  ;; An empty file has no settings.
  (should-not (gams-mode-test--read-user-data "")))

(ert-deftest gams-mode-test-read-user-data-errors ()
  (should-error (gams-mode-test--read-user-data "(:version 2)"))
  (should-error (gams-mode-test--read-user-data "(:version 1 :unknown nil)"))
  (should-error (gams-mode-test--read-user-data
                 "(:version 1 :statements nil :statements nil)"))
  (should-error (gams-mode-test--read-user-data "(:version 1) (:version 1)"))
  (should-error (gams-mode-test--read-user-data "(setq unknown-variable '(1))"))
  (should-error (gams-mode-test--read-user-data "(setq gams-user-statement-list (shell-command \"x\"))"))
  (should-error (gams-mode-test--read-user-data "(:version 1 :statements (1 2))"))
  (should-error (gams-mode-test--read-user-data "(:version 1")))

(ert-deftest gams-mode-test-read-user-data-error-messages ()
  "Read errors report the line instead of the killed temporary buffer."
  (let ((message-of
         (lambda (file contents)
           (error-message-string
            (should-error (gams--read-user-data-file
                           (gams-mode-test--file file contents)))))))
    (should (equal (funcall message-of "broken-1.txt"
                            ";; comment\n(:version 1\n :statements (\"a\"\n")
                   "Unexpected end of file: the expression at line 2 is not closed"))
    (should (equal (funcall message-of "broken-2.txt"
                            "(:version 1\n :statements (\"a))\n")
                   "Unexpected end of file: the expression at line 1 is not closed"))
    (let ((msg (funcall message-of "broken-3.txt"
                        "(:version 1\n :statements (\"a\"))\n)\n")))
      (should (string-match-p "\\`Invalid read syntax \")\" at line 3\\'" msg)))
    (should-not (string-match-p "killed buffer"
                                (funcall message-of "broken-4.txt" "(")))))

(defmacro gams-mode-test--with-user-data-file (file &rest body)
  "Run BODY with `gams-user-data-file' bound to FILE in the test directory."
  (declare (indent 1) (debug t))
  `(let ((gams-user-data-file (gams-mode-test--file ,file))
         (gams--legacy-user-data-file (gams-mode-test--file "no-legacy.txt"))
         (gams--user-data-file-keys (make-hash-table :test 'equal)))
     (when (file-exists-p gams-user-data-file)
       (delete-file gams-user-data-file))
     ,@body))

(ert-deftest gams-mode-test-save-user-data-round-trip ()
  (gams-mode-test--with-user-data-file "save-1.txt"
    (let ((statements '("with \"quote\"" "back\\slash" "%gams.sysdir%" "日本語")))
      (gams--save-user-data :statements statements nil)
      (gams--save-user-data :commands '(("1" . "gams lo=3")) nil)
      (let ((data (gams--read-user-data-file gams-user-data-file)))
        (should (equal (plist-get data :statements) statements))
        (should (equal (plist-get data :commands) '(("1" . "gams lo=3"))))))))

(ert-deftest gams-mode-test-save-user-data-conflicts ()
  (gams-mode-test--with-user-data-file "save-2.txt"
    (gams--save-user-data :statements '("a") nil)
    ;; Another Emacs changes the value on disk.
    (gams-mode-test--file "save-2.txt" "(:version 1 :statements (\"b\"))\n")
    (should-error (gams--save-user-data :statements '("c") '("a"))
                  :type 'user-error)
    ;; Saving the value already on disk is allowed.
    (gams--save-user-data :statements '("b") '("a"))
    ;; A key deleted on disk is not restored by a save.
    (gams-mode-test--file "save-2.txt" "(:version 1)\n")
    (should-error (gams--save-user-data :statements '("d") '("b"))
                  :type 'user-error)))

;;;; Template file.

(defmacro gams-mode-test--with-template-state (&rest body)
  "Run BODY without changing the global template state."
  (declare (indent 0) (debug t))
  `(let (gams-user-template-alist
         gams-user-template-alist-init
         gams--template-file-hash
         gams-template-file-already-loaded)
     ,@body))

(ert-deftest gams-mode-test-load-template-file ()
  (gams-mode-test--with-template-state
    (gams-temp-load-template-file
     (gams-mode-test--file "temp-1.txt"
                           ";;; -*- coding: utf-8 -*-\n((\"loop\" . \"loop(i,\\n);\"))\n"))
    (should (equal gams-user-template-alist '(("loop" . "loop(i,\n);"))))
    (should (equal gams-user-template-alist-init gams-user-template-alist))
    (should gams-template-file-already-loaded)
    (should (stringp gams--template-file-hash))))

(ert-deftest gams-mode-test-load-template-file-errors ()
  (gams-mode-test--with-template-state
    (dolist (text '("((\"a\" . 1))"
                    "((\"a\" . \"b\")) extra"
                    "(\"a\" \"b\")"
                    "((\"a\" . \"b\")"))
      (should-error (gams-temp-load-template-file
                     (gams-mode-test--file "temp-bad.txt" text))))
    (should-not gams-template-file-already-loaded)))

(ert-deftest gams-mode-test-load-template-file-error-lines ()
  "Read errors of the template file report the line (TODO 21).
The message was \"End of file during parsing:  *temp*\"."
  (gams-mode-test--with-template-state
    (dolist (case '(;; The list is not closed.
                    ("((\"a\" . \"b\")\n (\"c\" . \"d\")\n"
                     . "the parenthesis or string at line 1 is not closed")
                    ;; The last entry is not closed.
                    (";; comment (\n((\"a\" . \"b\")\n (\"c\" . \"d\"\n"
                     . "the parenthesis or string at line 3 is not closed")
                    ;; The last string is not closed.
                    ("((\"a\" . \"b\")\n (\"c\" .\n  \"d(\n))\n"
                     . "the parenthesis or string at line 3 is not closed")
                    (";; no list\n" . "no template list is found")
                    ("" . "no template list is found")))
      (let ((file (gams-mode-test--file "temp-line.txt" (car case))))
        (should (equal (error-message-string
                        (should-error (gams-temp-load-template-file file)))
                       (format "Invalid template file %s: %s"
                               file (cdr case))))))
    ;; Emacs 28 or earlier reports "#" instead of "#<".
    (should (string-match-p
             ": invalid read syntax \"#<?\" at line 2\\'"
             (error-message-string
              (should-error (gams-temp-load-template-file
                             (gams-mode-test--file
                              "temp-line.txt"
                              "((\"a\" . \"b\")\n (\"c\" . #<x>))\n"))))))
    (should-not gams-template-file-already-loaded)))

(ert-deftest gams-mode-test-load-template-file-without-cl-extra ()
  "A template file can be loaded before cl-extra is loaded.
cl-extra is already loaded in this Emacs, so the test runs a new
Emacs in batch mode that loads only gams-mode."
  (let* ((emacs (expand-file-name invocation-name invocation-directory))
         (lib-dir (file-name-directory (locate-library "gams-mode")))
         (dir (file-name-as-directory
               (expand-file-name "subprocess" gams-mode-test--dir)))
         (file (expand-file-name "temp-3.txt" dir))
         (form
          `(progn
             (setq user-emacs-directory ,dir)
             (defvar gams-user-data-file ,(expand-file-name "user-data.txt" dir))
             (defvar gams-template-file ,(expand-file-name "template.txt" dir))
             (require 'gams-mode)
             (remove-hook 'kill-emacs-hook 'gams-kill-emacs-hook)
             (princ
              (format "\nRESULT: %S\n"
                      (if (featurep 'cl-extra)
                          'cl-extra-loaded
                        (condition-case err
                            (progn (gams-temp-load-template-file ,file)
                                   gams-user-template-alist)
                          (error (list 'error (error-message-string err)))))))))
         (process-environment (cons (concat "HOME=" dir) process-environment))
         ;; `default-directory' may start with "~", which would be expanded
         ;; with the new HOME to a directory that does not exist.
         (default-directory dir)
         status result)
    (make-directory dir t)
    (let ((coding-system-for-write 'utf-8-unix))
      (with-temp-file file
        (insert ";;; -*- coding: utf-8 -*-\n((\"loop\" . \"loop(i,\\n);\"))\n")))
    (with-temp-buffer
      ;; Include stderr, so that the output shows why the new Emacs failed.
      (setq status (call-process emacs nil t nil "-Q" "-batch" "-L" lib-dir
                                 "--eval" (prin1-to-string form)))
      (goto-char (point-min))
      (ert-info ((format "%s (exit status: %s)\n%s" emacs status (buffer-string))
                 :prefix "Subprocess: ")
        (should (re-search-forward "^RESULT: " nil t)))
      (setq result (read (current-buffer))))
    (when (eq result 'cl-extra-loaded)
      (ert-skip "cl-extra is loaded together with gams-mode"))
    (should (equal result '(("loop" . "loop(i,\n);"))))))

(ert-deftest gams-mode-test-lazy-libraries ()
  "Loading gams-mode does not load `compile', `browse-url', or `find-lisp'.
These libraries are loaded only when they are needed, for example
when GAMS is run.  The test runs a new Emacs in batch mode, because
they are already loaded in this Emacs."
  (let* ((emacs (expand-file-name invocation-name invocation-directory))
         (lib-dir (file-name-directory (locate-library "gams-mode")))
         (dir (file-name-as-directory
               (expand-file-name "subprocess-lazy" gams-mode-test--dir)))
         (libs '(compile browse-url url find-lisp dired))
         (form
          `(progn
             (setq user-emacs-directory ,dir)
             (defvar gams-user-data-file ,(expand-file-name "user-data.txt" dir))
             (defvar gams-template-file ,(expand-file-name "template.txt" dir))
             (let ((before (cl-remove-if-not #'featurep ',libs)))
               (require 'gams-mode)
               (remove-hook 'kill-emacs-hook 'gams-kill-emacs-hook)
               (let ((loaded (cl-remove-if
                              (lambda (f) (or (memq f before) (not (featurep f))))
                              ',libs)))
                 ;; The process buffer loads `compile' and the matchers.
                 (with-temp-buffer (gams-ps-mode))
                 (princ
                  (format "\nRESULT: %S\n"
                          (list loaded
                                (and (assq 'gams-error compilation-error-regexp-alist-alist)
                                     (assq 'gams-note compilation-error-regexp-alist-alist)
                                     t))))))))
         (process-environment (cons (concat "HOME=" dir) process-environment))
         (default-directory dir)
         status result)
    (make-directory dir t)
    (with-temp-buffer
      (setq status (call-process emacs nil t nil "-Q" "-batch" "-L" lib-dir
                                 "-l" "cl-lib" "--eval" (prin1-to-string form)))
      (goto-char (point-min))
      (ert-info ((format "%s (exit status: %s)\n%s" emacs status (buffer-string))
                 :prefix "Subprocess: ")
        (should (re-search-forward "^RESULT: " nil t)))
      (setq result (read (current-buffer))))
    (should (equal result '(nil t)))))

(ert-deftest gams-mode-test-write-template-file ()
  (gams-mode-test--with-template-state
    (let* ((file (gams-mode-test--file "temp-2.txt"))
           (alist '(("a" . "x \"y\" \\z") ("b" . "日本語")))
           hash)
      (when (file-exists-p file) (delete-file file))
      ;; A new file.
      (setq hash (gams--write-template-file file alist nil))
      (gams-temp-load-template-file file)
      (should (equal gams-user-template-alist alist))
      (should (equal gams--template-file-hash hash))
      ;; A nil hash means that the file must be new.
      (should-error (gams--write-template-file file alist nil) :type 'user-error)
      ;; Update with the correct hash.
      (setq hash (gams--write-template-file file '(("c" . "d")) hash))
      ;; The file is changed on disk by someone else.
      (gams-mode-test--file "temp-2.txt" "((\"e\" . \"f\"))\n")
      (should-error (gams--write-template-file file alist hash) :type 'user-error))))

;;;; Regression tests.

(ert-deftest gams-mode-test-mode-hook-runs-once ()
  (let* ((count 0)
         (fn (lambda () (setq count (1+ count)))))
    (add-hook 'gams-mode-hook fn)
    (unwind-protect
        (with-temp-buffer (gams-mode))
      (remove-hook 'gams-mode-hook fn))
    (should (= count 1))))

(ert-deftest gams-mode-test-after-change-major-mode-hook ()
  (dolist (mode '(gams-mode gams-lst-mode gams-ifs-mode gams-sid-tree-mode
                  gams-modlib-mode gams-sil-mode gams-lxi-mode
                  gams-lxi-view-mode gams-temp-cont-mode
                  gams-opt-select-mode gams-command-select-mode
                  gams-sil-item-mode gams-ol-item-mode gams-ol-mode
                  gams-ol-select-mode gams-sil-select-mode))
    (let* ((count 0)
           (fn (lambda () (setq count (1+ count)))))
      (add-hook 'after-change-major-mode-hook fn)
      (unwind-protect
          (gams-mode-test--with-buffer
            (funcall mode)
            (should (eq major-mode mode)))
        (remove-hook 'after-change-major-mode-hook fn))
      (should (equal (list mode count) (list mode 1))))))

(ert-deftest gams-mode-test-lst-mode-derived ()
  (let* ((count 0)
         (fn (lambda () (setq count (1+ count)))))
    (add-hook 'gams-lst-mode-hook fn)
    (unwind-protect
        (with-temp-buffer
          (gams-lst-mode)
          (should (eq major-mode 'gams-lst-mode))
          (should (equal mode-name "GAMS-LST"))
          (should (eq (current-local-map) gams-lst-mode-map))
          (should (derived-mode-p 'gams-lst-mode))
          (should (derived-mode-p 'special-mode))
          (should (eq (get 'gams-lst-mode 'mode-class) 'special))
          (should buffer-read-only)
          (should truncate-lines))
      (remove-hook 'gams-lst-mode-hook fn))
    (should (= count 1))))

(ert-deftest gams-mode-test-lst-mode-keys-over-special-mode ()
  "The keys of `gams-lst-mode-map' win over those of `special-mode-map'."
  (with-temp-buffer
    (gams-lst-mode)
    (should (eq (keymap-parent gams-lst-mode-map) special-mode-map))
    (dolist (key '("o" "q" "g" "h" "?" "1" "2" "s"))
      (should (equal (list key (key-binding (kbd key)))
                     (list key (lookup-key gams-lst-mode-map (kbd key))))))
    (should (eq (key-binding (kbd "o")) 'gams-outline))))

(ert-deftest gams-mode-test-lst-mode-no-view-mode ()
  "`view-read-only' does not turn on `view-mode', which would hide the keys."
  (let* ((view-read-only t)
         (file (gams-mode-test--file "view-read-only-test.lst" "LST file\n"))
         (buf (find-file-noselect file)))
    (unwind-protect
        (with-current-buffer buf
          (should (eq major-mode 'gams-lst-mode))
          (should buffer-read-only)
          (should-not (bound-and-true-p view-mode))
          (should (eq (key-binding (kbd "o")) 'gams-outline)))
      (when (buffer-live-p buf)
        (with-current-buffer buf (set-buffer-modified-p nil))
        (kill-buffer buf)))))

(ert-deftest gams-mode-test-sil-mode-derived ()
  (let* ((count 0)
         (fn (lambda () (setq count (1+ count)))))
    (add-hook 'gams-sil-mode-hook fn)
    (unwind-protect
        (with-temp-buffer
          (gams-sil-mode)
          (should (eq major-mode 'gams-sil-mode))
          (should (equal mode-name "GAMS-SIL"))
          (should (eq (current-local-map) gams-sil-mode-map))
          (should (derived-mode-p 'gams-sil-mode))
          (should buffer-read-only)
          (should truncate-lines)
          (should (eq buffer-undo-list t))
          (should (memq 'gams-sil-pre-command-hook pre-command-hook)))
      (remove-hook 'gams-sil-mode-hook fn))
    (should (= count 1))))

(ert-deftest gams-mode-test-sil-select-and-item-modes-derived ()
  (dolist (spec '((gams-sil-select-mode "gams-select-item" gams-sil-select-mode-map)
                  (gams-sil-item-mode "item" gams-sil-item-mode-map)))
    (let* ((mode (nth 0 spec))
           (hook (intern (format "%s-hook" mode)))
           (count 0)
           (fn (lambda () (setq count (1+ count)))))
      (add-hook hook fn)
      (unwind-protect
          (with-temp-buffer
            (funcall mode)
            (should (eq major-mode mode))
            (should (equal mode-name (nth 1 spec)))
            (should (eq (current-local-map) (symbol-value (nth 2 spec))))
            (should (derived-mode-p mode))
            (should buffer-read-only))
        (remove-hook hook fn))
      (should (equal (list mode count) (list mode 1))))))

(ert-deftest gams-mode-test-ol-modes-derived ()
  (dolist (spec '((gams-ol-mode "GAMS-OUTLINE" gams-ol-mode-map)
                  (gams-ol-select-mode "gams-select-item" gams-ol-select-mode-map)
                  (gams-ol-item-mode "item" gams-ol-item-mode-map)))
    (let* ((mode (nth 0 spec))
           (hook (intern (format "%s-hook" mode)))
           (count 0)
           (fn (lambda () (setq count (1+ count)))))
      (add-hook hook fn)
      (unwind-protect
          (with-temp-buffer
            (funcall mode)
            (should (eq major-mode mode))
            (should (equal mode-name (nth 1 spec)))
            (should (eq (current-local-map) (symbol-value (nth 2 spec))))
            (should (derived-mode-p mode))
            (should buffer-read-only))
        (remove-hook hook fn))
      (should (equal (list mode count) (list mode 1))))))

(ert-deftest gams-mode-test-ol-mode-keeps-truncate-lines ()
  "`gams-ol-mode' turns on `truncate-lines', whatever its value was before."
  (with-temp-buffer
    (setq truncate-lines nil)
    (gams-ol-mode)
    (should truncate-lines)))

(ert-deftest gams-mode-test-ol-buffer-variables ()
  "The callers store the other buffer in a local variable after the mode."
  (with-temp-buffer
    (gams-ol-mode)
    (should (local-variable-p 'gams-ol-lstbuf)))
  (with-temp-buffer
    (gams-ol-select-mode)
    (should (local-variable-p 'gams-ol-olbuff))
    (should (local-variable-p 'gams-ol-item-selection)))
  (with-temp-buffer
    (gams-ol-item-mode)
    (should (local-variable-p 'gams-ol-item-ol-buffer))))

(ert-deftest gams-mode-test-lxi-modes-derived ()
  (dolist (spec '((gams-lxi-mode "GAMS-LXI" gams-lxi-mode-map)
                  (gams-lxi-view-mode "GAMS-LXI-VIEW" gams-lxi-view-mode-map)))
    (let* ((mode (nth 0 spec))
           (hook (intern (format "%s-hook" mode)))
           (count 0)
           (fn (lambda () (setq count (1+ count)))))
      (add-hook hook fn)
      (unwind-protect
          (with-temp-buffer
            (funcall mode)
            (should (eq major-mode mode))
            (should (equal mode-name (nth 1 spec)))
            (should (eq (current-local-map) (symbol-value (nth 2 spec))))
            (should (derived-mode-p mode))
            (should (derived-mode-p 'special-mode))
            (should buffer-read-only)
            (should truncate-lines)
            (should (eq buffer-undo-list t)))
        (remove-hook hook fn))
      (should (equal (list mode count) (list mode 1))))))

(ert-deftest gams-mode-test-lxi-modes-keys-over-special-mode ()
  "The keys of the LXI keymaps win over those of `special-mode-map'."
  (dolist (spec '((gams-lxi-mode gams-lxi-mode-map
                                 ("q" "g" "h" "?" "SPC" "n" "p" "i" "r"))
                  (gams-lxi-view-mode gams-lxi-view-mode-map
                                      ("q" "g" "h" "i" "d" "f"))))
    (with-temp-buffer
      (funcall (nth 0 spec))
      (let ((map (symbol-value (nth 1 spec))))
        (should (eq (keymap-parent map) special-mode-map))
        (dolist (key (nth 2 spec))
          (should (lookup-key map (kbd key)))
          (should (equal (list key (key-binding (kbd key)))
                         (list key (lookup-key map (kbd key))))))))))

(ert-deftest gams-mode-test-lxi-modes-local-variables ()
  (with-temp-buffer
    (gams-lxi-mode)
    (dolist (var '(gams-lxi-lxi-file gams-lxi-lxi-file-time gams-lxi-lst-file
                   gams-lxi-gms-file gams-lxi-gms-buffer
                   gams-lxi-lst-file-total-line gams-lxi-fold-all-items-p))
      (should (local-variable-p var)))
    (should (equal (assq 'gams-lxi buffer-invisibility-spec)
                   '(gams-lxi . t)))
    (should (eq (lookup-key gams-lxi-mode-map "q") 'gams-lxi-quit)))
  (with-temp-buffer
    (gams-lxi-view-mode)
    (should (local-variable-p 'gams-lxi-view-lxi-buffer))
    (should (eq (lookup-key gams-lxi-view-mode-map "q") 'gams-lxi-view-quit))))

(ert-deftest gams-mode-test-sil-select-and-item-buffer-variables ()
  "The callers store the GAMS-SIL buffer in a local variable after the mode."
  (with-temp-buffer
    (gams-sil-select-mode)
    (should (local-variable-p 'gams-sil-silbuff))
    (should (local-variable-p 'gams-sil-item-selection)))
  (with-temp-buffer
    (gams-sil-item-mode)
    (should (local-variable-p 'gams-sil-item-sil-buffer))))

(ert-deftest gams-mode-test-remaining-modes-derived ()
  "The other modes are derived modes with their own hook, keymap and name."
  (dolist (spec '((gams-opt-select-mode "OPTION" gams-opt-select-mode-map
                                        buffer-read-only)
                  (gams-command-select-mode "GAMS-COMMAND"
                                            gams-command-select-mode-map
                                            buffer-read-only)
                  (gams-ifs-mode "GAMS-IFS" gams-ifs-mode-map truncate-lines)
                  (gams-sid-tree-mode "GAMS-TREE" gams-sid-tree-mode-map
                                      buffer-read-only truncate-lines)
                  (gams-modlib-mode "GAMS-MODLIB" gams-modlib-mode-map
                                    truncate-lines)
                  (gams-temp-cont-mode "Content" gams-temp-cont-mode-map
                                       buffer-read-only)))
    (let* ((mode (nth 0 spec))
           (hook (intern (format "%s-hook" mode)))
           (count 0)
           (fn (lambda () (setq count (1+ count)))))
      (add-hook hook fn)
      (unwind-protect
          (with-temp-buffer
            (funcall mode)
            (should (eq major-mode mode))
            (should (equal mode-name (nth 1 spec)))
            (should (eq (current-local-map) (symbol-value (nth 2 spec))))
            (should (derived-mode-p mode))
            (dolist (var (nthcdr 3 spec))
              (should (equal (list mode var (symbol-value var))
                             (list mode var t)))))
        (remove-hook hook fn))
      (should (equal (list mode count) (list mode 1))))))

(ert-deftest gams-mode-test-remaining-modes-local-variables ()
  (dolist (spec '((gams-opt-select-mode gams-opt-gms-buffer)
                  (gams-command-select-mode gams-command-gms-buffer)
                  (gams-ifs-mode gams-ifs-lst-buffer)
                  (gams-sid-tree-mode gams-sid-tree-structure)
                  (gams-modlib-mode gams-modlib-marked-item-list)))
    (with-temp-buffer
      (funcall (car spec))
      (should (equal (list (car spec) (cadr spec)
                           (local-variable-p (cadr spec)))
                     (list (car spec) (cadr spec) t))))))

(ert-deftest gams-mode-test-template-mode-derived ()
  "GAMS-TEMPLATE mode shows the list, and the content in its own mode."
  (gams-mode-test--with-template-state
    (setq gams-user-template-alist '(("loop" . "loop(i,\n);")))
    (let* ((count 0)
           (cont-count 0)
           (fn (lambda () (setq count (1+ count))))
           (cont-fn (lambda () (setq cont-count (1+ cont-count)))))
      (add-hook 'gams-template-mode-hook fn)
      (add-hook 'gams-temp-cont-mode-hook cont-fn)
      (unwind-protect
          (save-window-excursion
            (with-temp-buffer
              (gams-template-mode)
              (should (eq major-mode 'gams-template-mode))
              (should (equal mode-name "GAMS-TEMPLATE"))
              (should (eq (current-local-map) gams-template-mode-map))
              (should (derived-mode-p 'gams-template-mode))
              (should buffer-read-only)
              (should (local-variable-p 'gams-prog-file-buff))
              (should (string-match-p "^1 +loop$" (buffer-string)))
              ;; Point is on the heading, so no content is shown yet.
              (goto-char (point-min))
              (forward-line 1)
              (gams-temp-show-cont)
              (with-current-buffer gams-temp-cont-buffer
                (should (eq major-mode 'gams-temp-cont-mode))
                (should (equal (buffer-string) "loop(i,\n);")))))
        (remove-hook 'gams-template-mode-hook fn)
        (remove-hook 'gams-temp-cont-mode-hook cont-fn)
        (when (get-buffer gams-temp-cont-buffer)
          (kill-buffer gams-temp-cont-buffer)))
      ;; Each hook runs once, and only for its own buffer.
      (should (equal (list count cont-count) '(1 1))))))

(ert-deftest gams-mode-test-option-and-command-select-callers ()
  "`gams-option' and `gams-change-gams-command' store the GMS buffer.
`gams-opt-quit' returns to it, and kills the selection buffer."
  (dolist (spec '((gams-option "*Select options*" gams-opt-select-mode
                               gams-opt-gms-buffer)
                  (gams-change-gams-command "*Select commands*"
                                            gams-command-select-mode
                                            gams-command-gms-buffer)))
    (let ((gms (generate-new-buffer "*gams-test-gms*"))
          (sel (nth 1 spec)))
      (unwind-protect
          (save-window-excursion
            (switch-to-buffer gms)
            (funcall (nth 0 spec))
            (should (equal (list (nth 0 spec) major-mode (buffer-name))
                           (list (nth 0 spec) (nth 2 spec) sel)))
            (should (eq (symbol-value (nth 3 spec)) gms))
            (should (local-variable-p (nth 3 spec)))
            (gams-opt-quit)
            (should (eq (current-buffer) gms))
            (should-not (get-buffer sel)))
        (when (get-buffer sel) (kill-buffer sel))
        (kill-buffer gms)))))

(ert-deftest gams-mode-test-ifs-buffer-after-mode ()
  "The Include File Summary buffer keeps its text and read-only state."
  (with-temp-buffer
    (gams-lst-file-summary-display-list
     "x.lst" '(("1" "1" "INPUT" "0" "0" "x.gms")))
    (should (eq major-mode 'gams-ifs-mode))
    (should buffer-read-only)
    (should (equal gams-ifs-lst-buffer "x.lst"))
    (should (local-variable-p 'gams-ifs-lst-buffer))
    (goto-char (point-min))
    (should (search-forward "x.gms" nil t))
    (should (equal (get-text-property (point) :data)
                   '("1" "1" "INPUT" "0" "0" "x.gms")))))

(ert-deftest gams-mode-test-sid-tree-buffer-after-mode ()
  "The tree is made after the mode, also when the buffer is reused."
  (let* ((count 0)
         (fn (lambda () (setq count (1+ count)))))
    (add-hook 'gams-sid-tree-mode-hook fn)
    (unwind-protect
        (save-window-excursion
          (dotimes (_ 2)
            (gams-sid-create-tree-buffer
             1 10 '((1 . "/data/sid.gms")) '((1 1 0 "/data/sid.gms" 1 eof)))
            (with-current-buffer gams-sid-tree-buffer
              (should (eq major-mode 'gams-sid-tree-mode))
              (should buffer-read-only)
              (should (local-variable-p 'gams-sid-tree-structure))
              (should gams-sid-tree-structure)
              (should (string-prefix-p "File structure of sid.gms"
                                       (buffer-string))))))
      (remove-hook 'gams-sid-tree-mode-hook fn)
      (when (get-buffer gams-sid-tree-buffer)
        (kill-buffer gams-sid-tree-buffer)))
    ;; The hook runs once each time the buffer is made.
    (should (= count 2))))

(ert-deftest gams-mode-test-ps-mode-syntax-table ()
  (with-temp-buffer
    (gams-ps-mode)
    (should (eq (syntax-table) gams-ps-mode-syntax-table))))

(ert-deftest gams-mode-test-undo-disabled-in-view-buffers ()
  (dolist (mode '(gams-sil-mode gams-lxi-mode gams-lxi-view-mode))
    (gams-mode-test--with-buffer
      (should-not (eq buffer-undo-list t))
      (funcall mode)
      (should (equal (list mode buffer-undo-list) (list mode t))))))

(ert-deftest gams-mode-test-auto-mode-alist ()
  (dolist (entry auto-mode-alist)
    (when (memq (cdr entry) '(gams-mode gams-lst-mode))
      ;; The regexps match only at the end of the file name.
      (should (string-match-p "\\\\'\\'" (car entry)))))
  (let ((case-fold-search nil))
    (should (eq (assoc-default "a.gms" auto-mode-alist #'string-match) 'gams-mode))
    (should (eq (assoc-default "A.GMS" auto-mode-alist #'string-match) 'gams-mode))
    (should (eq (assoc-default "a.lst" auto-mode-alist #'string-match) 'gams-lst-mode))
    (should-not (memq (assoc-default "a.gms\nx" auto-mode-alist #'string-match)
                      '(gams-mode gams-lst-mode)))))

(ert-deftest gams-mode-test-no-global-side-effects ()
  (should-not (featurep 'org))
  (should (eq (face-attribute 'gams-title-face :inherit) 'outline-1))
  ;; gams-mode.el registers its matchers when `compile' is loaded.
  (require 'compile)
  (should-not (memq 'gams-error (default-value 'compilation-error-regexp-alist)))
  (should-not (memq 'gams-note (default-value 'compilation-error-regexp-alist)))
  (should (assq 'gams-error compilation-error-regexp-alist-alist))
  (should (assq 'gams-note compilation-error-regexp-alist-alist))
  (should-not (member '(undo discard-info)
                      (bound-and-true-p warning-suppress-types))))

;;; Comment insertion (TODO 17-1-2).

(ert-deftest gams-mode-test-comment-helpers-not-commands ()
  "The internal comment helpers are not commands."
  (should-not (commandp 'gams-comment-indent))
  (should-not (commandp 'gams-comment-dwim-insert))
  (should (commandp 'gams-comment-dwim))
  (should (commandp 'gams-comment-dwim-inline)))

(ert-deftest gams-mode-test-comment-dwim-inserts-comment ()
  "`gams-comment-dwim' still inserts an end-of-line comment."
  (with-temp-buffer
    (gams-mode)
    (insert "x = 1;")
    (setq-local gams-eolcom-symbol "#")
    (let ((transient-mark-mode nil))
      ;; Finish the interactive positioning of `gams-ci-mode' at once.
      (cl-letf (((symbol-function 'read-char) (lambda (&rest _) ?q)))
        (gams-comment-dwim)))
    (should (string-match-p "x = 1;[ \t]+#"
                            (buffer-substring (line-beginning-position)
                                              (line-end-position))))))

(ert-deftest gams-mode-test-comment-dwim-read-only ()
  "`gams-comment-dwim' signals an error in a read-only buffer."
  (with-temp-buffer
    (gams-mode)
    (insert "x = 1;")
    (setq buffer-read-only t)
    (should-error (call-interactively 'gams-comment-dwim)
                  :type 'buffer-read-only)))

;;; OUTLINE buffer items (TODO 17-1-3).

(ert-deftest gams-mode-test-ol-show-helpers-not-commands ()
  "The functions that fill the OUTLINE buffer are not commands."
  (should-not (commandp 'gams-ol-show))
  (should-not (commandp 'gams-lst-insert-item)))

(ert-deftest gams-mode-test-ol-show-inserts-items ()
  "`gams-ol-show' inserts the items into the OUTLINE buffer."
  (let ((buffname " *gams-mode-test-outline*")
        (gams-ol-item-name-width 20))
    (unwind-protect
        (save-window-excursion
          (gams-ol-show buffname
                        '((1 nil "VAR" "x" "LEVEL 1")
                          (2 nil "COM" "Comment" "")))
          (should (equal (buffer-name) buffname))
          (goto-char (point-min))
          (should (looking-at "  VAR  x[ \t]+ LEVEL 1$"))
          ;; The content starts after `gams-ol-item-name-width' columns.
          (search-forward "LEVEL")
          (should (= (- (current-column) (length "LEVEL")) 27))
          (forward-line 1)
          (should (looking-at "\\[ Comment \\]$"))
          ;; No item.
          (gams-ol-show buffname nil)
          (should (string-prefix-p "No viewable item" (buffer-string))))
      (when (get-buffer buffname)
        (kill-buffer buffname)))))

;;; Closing the LST buffer (TODO 17-2-1).

(defun gams-mode-test--close-lst (command)
  "Visit an LST file, create its OUTLINE buffer and call COMMAND.
Return a list of whether the LST buffer and the OUTLINE buffer are
still live."
  (let* ((file (gams-mode-test--file "close-test.lst" "LST file\n"))
         (lst-buf (find-file-noselect file))
         ol-buf)
    (unwind-protect
        (save-window-excursion
          (with-current-buffer lst-buf
            (should (eq major-mode 'gams-lst-mode))
            (setq ol-buf (get-buffer-create
                          (concat "*" (buffer-name) "-OL*")))
            (setq gams-lst-ol-buffer-point nil)
            (call-interactively command))
          (list (buffer-live-p lst-buf) (buffer-live-p ol-buf)))
      (when (buffer-live-p lst-buf) (kill-buffer lst-buf))
      (when (buffer-live-p ol-buf) (kill-buffer ol-buf)))))

(ert-deftest gams-mode-test-lst-exit-kills-outline-buffer ()
  "`gams-lst-exit' kills the LST buffer and its OUTLINE buffer."
  (should (equal (gams-mode-test--close-lst 'gams-lst-exit) '(nil nil))))

(ert-deftest gams-mode-test-lst-kill-buffer-kills-outline-buffer ()
  "`gams-lst-kill-buffer' kills the LST buffer and its OUTLINE buffer."
  (should (equal (gams-mode-test--close-lst 'gams-lst-kill-buffer)
                 '(nil nil))))

(ert-deftest gams-mode-test-lst-kill-buffer-passes-ol-point ()
  "`gams-lst-kill-buffer' passes the OUTLINE point to the GMS buffer (TODO 17-2-2)."
  (let* ((gms-file (gams-mode-test--file "point-test.gms" "set i;\n"))
         (lst-file (gams-mode-test--file "point-test.lst" "LST file\n"))
         (gms-buf (find-file-noselect gms-file))
         (lst-buf (find-file-noselect lst-file)))
    (unwind-protect
        (save-window-excursion
          (switch-to-buffer lst-buf)
          (should (eq major-mode 'gams-lst-mode))
          (setq gams-lst-ol-buffer-point 5)
          (call-interactively 'gams-lst-kill-buffer)
          (should-not (buffer-live-p lst-buf))
          (should (eq (current-buffer) gms-buf))
          (should (equal (buffer-local-value 'gams-ol-buffer-point gms-buf) 5)))
      (when (buffer-live-p lst-buf) (kill-buffer lst-buf))
      (when (buffer-live-p gms-buf) (kill-buffer gms-buf)))))

;;; The input file of the LST file (TODO 17-2-3).

(defmacro gams-mode-test--with-lst (name contents &rest body)
  "Visit the LST file NAME with CONTENTS in the test directory and run BODY."
  (declare (indent 2))
  `(let ((lst-buf (find-file-noselect (gams-mode-test--file ,name ,contents))))
     (unwind-protect
         (with-current-buffer lst-buf
           (should (eq major-mode 'gams-lst-mode))
           ,@body)
       (when (buffer-live-p lst-buf) (kill-buffer lst-buf)))))

(ert-deftest gams-mode-test-lst-input-filename-no-summary-no-gms ()
  "No FILE SUMMARY and no GMS file: return nil without an error."
  (gams-mode-test--with-lst "nogms-test.lst" "LST file\n"
    (should-not (gams-lst-get-input-filename))))

(ert-deftest gams-mode-test-lst-input-filename-summary-without-input ()
  "FILE SUMMARY without the Input line: return nil without an error."
  (gams-mode-test--with-lst "noinput-test.lst"
      "LST file\n**** FILE SUMMARY\n\nOutput     c:\\work\\noinput-test.lst\n"
    (should-not (gams-lst-get-input-filename))))

(ert-deftest gams-mode-test-lst-input-filename-same-name-gms ()
  "No FILE SUMMARY: return the GMS file with the same name."
  (let ((gms-file (gams-mode-test--file "samename-test.gms" "set i;\n")))
    (gams-mode-test--with-lst "samename-test.lst" "LST file\n"
      (should (equal (gams-lst-get-input-filename) gms-file)))))

(ert-deftest gams-mode-test-lst-jump-to-input-file-no-gms ()
  "`gams-lst-jump-to-input-file' stays in the LST buffer without an error."
  (gams-mode-test--with-lst "nogms-jump-test.lst" "LST file\n"
    (save-window-excursion
      (switch-to-buffer lst-buf)
      (gams-lst-jump-to-input-file)
      (should (eq (current-buffer) lst-buf)))))

;;; Spacing of `gams-align-block' (TODO 17-2-4).

(defun gams-mode-test--align-block (type &optional input)
  "Call `gams-align-block' with TYPE and the spacing INPUT.
The aligning functions are replaced with `ignore'.  Return the value
of `gams-align-default-spacing' after the call."
  (let ((gams-align-default-spacing 3))
    (with-temp-buffer
      (insert "a 1\nb 2\n")
      (cl-letf (((symbol-function 'read-char) (lambda (&rest _) type))
                ((symbol-function 'read-string) (lambda (&rest _) input))
                ((symbol-function 'gams-align-table-block) #'ignore)
                ((symbol-function 'gams-align-other-block) #'ignore))
        (gams-align-block (point-min) (point-max))))
    gams-align-default-spacing))

(ert-deftest gams-mode-test-align-block-other-keeps-spacing ()
  "Choosing \"o\" does not change `gams-align-default-spacing'."
  (should (= (gams-mode-test--align-block ?o) 3)))

(ert-deftest gams-mode-test-align-block-table-stores-spacing ()
  "Choosing \"t\" stores the spacing in `gams-align-default-spacing'."
  (should (= (gams-mode-test--align-block ?t "5") 5)))

;;; The point in the GAMS-OUTLINE buffer (TODO 17-2-6).

(defconst gams-mode-test--ol-lst
  (concat "GAMS test\n\n"
          "----      1 PARAMETER a                    =        1.000  \n\n"
          "----      2 PARAMETER b                    =        2.000  \n\n"
          "----      3 PARAMETER c                    =        3.000  \n")
  "An LST file whose GAMS-OUTLINE buffer has three items: a, b and c.")

(defun gams-mode-test--ol-line ()
  "Return the name of the item on the current line of the OUTLINE buffer."
  (should (derived-mode-p 'gams-ol-mode))
  (should (bolp))
  (and (looking-at "  PAR  \\([abc]\\)")
       (match-string 1)))

(defmacro gams-mode-test--with-ol-files (base &rest body)
  "Write BASE.gms and BASE.lst, run BODY and kill their buffers.
In BODY, `gms-file' and `lst-file' are the names of the files."
  (declare (indent 1))
  `(let ((gms-file (gams-mode-test--file (concat ,base ".gms") "set i;\n"))
         (lst-file (gams-mode-test--file (concat ,base ".lst")
                                         gams-mode-test--ol-lst)))
     (unwind-protect
         (save-window-excursion ,@body)
       (dolist (file (list lst-file gms-file))
         (let ((buf (find-buffer-visiting file)))
           (when buf
             (let ((ol (get-buffer (concat "*" (buffer-name buf) "-OL*"))))
               (when ol (kill-buffer ol)))
             (with-current-buffer buf (set-buffer-modified-p nil))
             (kill-buffer buf)))))))

(ert-deftest gams-mode-test-outline-reopens-at-last-point ()
  "`gams-outline' opens the OUTLINE buffer where it was last quit."
  (gams-mode-test--with-ol-files "ol-reopen"
    (switch-to-buffer (find-file-noselect lst-file))
    (gams-outline)
    (should (equal (gams-mode-test--ol-line) "a"))
    (forward-line 2)
    (should (equal (gams-mode-test--ol-line) "c"))
    (gams-ol-view-quit)
    (should (eq major-mode 'gams-lst-mode))
    (should gams-lst-ol-buffer-point)
    (gams-outline)
    (should (equal (gams-mode-test--ol-line) "c"))))

(ert-deftest gams-mode-test-outline-point-beyond-end ()
  "A stored point beyond the end of the OUTLINE buffer is accepted."
  (gams-mode-test--with-ol-files "ol-beyond"
    (switch-to-buffer (find-file-noselect lst-file))
    (setq gams-lst-ol-buffer-point 100000)
    (gams-outline)
    (should (equal (gams-mode-test--ol-line) "c"))))

(ert-deftest gams-mode-test-outline-point-via-gms-buffer ()
  "The point is kept in the GMS buffer after `q' and used again."
  (gams-mode-test--with-ol-files "ol-gms"
    (let (gms-buf)
      (switch-to-buffer (setq gms-buf (find-file-noselect gms-file)))
      (gams-from-gms-to-outline)
      (should (equal (gams-mode-test--ol-line) "a"))
      (forward-line 1)
      (should (equal (gams-mode-test--ol-line) "b"))
      ;; q in the OUTLINE buffer, then q in the LST buffer.
      (gams-ol-view-quit)
      (gams-lst-kill-buffer)
      (should (eq (current-buffer) gms-buf))
      (should (buffer-local-value 'gams-ol-buffer-point gms-buf))
      (should-not (find-buffer-visiting lst-file))
      ;; The LST buffer is created again, as after running GAMS again.
      (gams-from-gms-to-outline)
      (should (equal (gams-mode-test--ol-line) "b")))))

(ert-deftest gams-mode-test-lst-exit-keeps-default-ol-point ()
  "`gams-lst-exit' does not change the default of `gams-ol-buffer-point'."
  (gams-mode-test--with-ol-files "ol-exit"
    (let ((default (default-value 'gams-ol-buffer-point)))
      (switch-to-buffer (find-file-noselect lst-file))
      (setq gams-lst-ol-buffer-point 7)
      (gams-lst-exit)
      (should (equal (default-value 'gams-ol-buffer-point) default)))))

;;; Refreshing the GAMS-OUTLINE buffer (TODO 17-5-1).

(ert-deftest gams-mode-test-ol-refresh-not-updated ()
  "`gams-ol-refresh' keeps the buffers if the LST file has not changed."
  (gams-mode-test--with-ol-files "ol-refresh-same"
    (let (lst-buf ol-buf)
      (switch-to-buffer (setq lst-buf (find-file-noselect lst-file)))
      (gams-outline)
      (setq ol-buf (current-buffer))
      (forward-line 1)
      (gams-ol-refresh)
      (should (eq (current-buffer) ol-buf))
      (should (buffer-live-p lst-buf))
      (should (eq (find-buffer-visiting lst-file) lst-buf))
      (should (equal (gams-mode-test--ol-line) "b")))))

(ert-deftest gams-mode-test-ol-refresh-updated ()
  "`gams-ol-refresh' recreates the buffers if the LST file has changed.
The new GAMS-OUTLINE buffer shows the new item and is opened at the
point where the old one was."
  (gams-mode-test--with-ol-files "ol-refresh-new"
    (let (lst-buf ol-buf)
      (switch-to-buffer (setq lst-buf (find-file-noselect lst-file)))
      (gams-outline)
      (setq ol-buf (current-buffer))
      (forward-line 2)
      (should (equal (gams-mode-test--ol-line) "c"))
      (gams-mode-test--file
       "ol-refresh-new.lst"
       (concat gams-mode-test--ol-lst "\n"
               "----      4 PARAMETER d                    =        4.000  \n"))
      (set-file-times lst-file (time-add (current-time) 60))
      (gams-ol-refresh)
      (should-not (buffer-live-p ol-buf))
      (should-not (buffer-live-p lst-buf))
      (should (derived-mode-p 'gams-ol-mode))
      (should (equal (gams-mode-test--ol-line) "c"))
      (should (save-excursion
                (goto-char (point-min))
                (re-search-forward "^  PAR  d" nil t)))
      (with-current-buffer (find-buffer-visiting lst-file)
        (should (eq major-mode 'gams-lst-mode))
        (should (verify-visited-file-modtime (current-buffer)))))))

(ert-deftest gams-mode-test-ol-refresh-deleted-file ()
  "`gams-ol-refresh' does nothing if the LST file has been deleted."
  (gams-mode-test--with-ol-files "ol-refresh-deleted"
    (let (lst-buf ol-buf)
      (switch-to-buffer (setq lst-buf (find-file-noselect lst-file)))
      (gams-outline)
      (setq ol-buf (current-buffer))
      (delete-file lst-file)
      (gams-ol-refresh)
      (should (eq (current-buffer) ol-buf))
      (should (buffer-live-p lst-buf)))))

(ert-deftest gams-mode-test-ol-refresh-no-lst-buffer ()
  "`gams-ol-refresh' does nothing if the LST buffer has been killed."
  (gams-mode-test--with-ol-files "ol-refresh-killed"
    (let (ol-buf dead-buf)
      (switch-to-buffer (find-file-noselect lst-file))
      (gams-outline)
      (setq ol-buf (current-buffer))
      (setq dead-buf (generate-new-buffer "ol-refresh-dead"))
      (kill-buffer dead-buf)
      (setq gams-ol-lstbuf dead-buf)
      (gams-ol-refresh)
      (should (eq (current-buffer) ol-buf)))))

;;; Turning on and off all item types in GAMS-OUTLINE (TODO 17-5-2).

(defun gams-mode-test--ol-select-marks ()
  "Return the list of marks (\"+\" or \"-\") in the select-item buffer."
  (let (marks)
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward "^  \\[\\([-+]\\)\\] [A-Z][A-Z][A-Z]$" nil t)
        (push (match-string 1) marks)))
    (nreverse marks)))

(ert-deftest gams-mode-test-ol-toggle-all ()
  "`gams-ol-toggle-all-off' and `gams-ol-toggle-all-on' change all types.
The last type, INF, was not changed because only nine lines were
processed."
  (gams-mode-test--with-ol-files "ol-toggle-all"
    (let ((view-item (copy-tree gams-ol-view-item))
          select-buf)
      (switch-to-buffer (find-file-noselect lst-file))
      (gams-outline)
      (unwind-protect
          (progn
            (gams-ol-select-item)
            (setq select-buf (current-buffer))
            (should (eq major-mode 'gams-ol-select-mode))
            (should (= (length (gams-mode-test--ol-select-marks))
                       (length gams-ol-item-alist)))
            (should (assoc "INF" gams-ol-item-selection))
            (gams-ol-toggle-all-off)
            (should-not (delete nil (mapcar #'cdr gams-ol-item-selection)))
            (should-not (member "+" (gams-mode-test--ol-select-marks)))
            (gams-ol-toggle-all-on)
            (should-not (memq nil (mapcar #'cdr gams-ol-item-selection)))
            (should-not (member "-" (gams-mode-test--ol-select-marks)))
            ;; The selection is not applied to `gams-ol-view-item'.
            (should (equal gams-ol-view-item view-item)))
        (when (buffer-live-p select-buf)
          (kill-buffer select-buf))))))

;;; The key for INF in the select-item mode (TODO 17-5-11).

(ert-deftest gams-mode-test-ol-toggle-inf ()
  "`gams-os-inf' toggles INF items like the keys of the other types."
  (gams-mode-test--with-ol-files "ol-toggle-inf"
    (let (select-buf)
      (switch-to-buffer (find-file-noselect lst-file))
      (gams-outline)
      (unwind-protect
          (progn
            (gams-ol-select-item)
            (setq select-buf (current-buffer))
            (should (eq (lookup-key gams-ol-select-mode-map gams-os-inf)
                        'gams-ol-toggle-inf))
            (should (string-match-p
                     (regexp-quote (format "[%s] = inf." gams-os-inf))
                     (buffer-string)))
            (let ((before (cdr (assoc "INF" gams-ol-item-selection)))
                  (marks (gams-mode-test--ol-select-marks)))
              (execute-kbd-macro gams-os-inf)
              (should (eq (cdr (assoc "INF" gams-ol-item-selection))
                          (not before)))
              ;; Only the mark of the INF line (the last line) changes.
              (should (equal (butlast (gams-mode-test--ol-select-marks))
                             (butlast marks)))
              (should-not (equal (car (last (gams-mode-test--ol-select-marks)))
                                 (car (last marks))))
              (gams-ol-toggle-inf)
              (should (eq (cdr (assoc "INF" gams-ol-item-selection))
                          before))
              (should (equal (gams-mode-test--ol-select-marks) marks))))
        (when (buffer-live-p select-buf)
          (kill-buffer select-buf))))))

(ert-deftest gams-mode-test-ol-toggle-func-missing-type ()
  "A key for a type that is not in the select-item buffer does nothing.
`gams-ol-toggle-func' signaled an error in that case."
  (gams-mode-test--with-ol-files "ol-toggle-missing"
    (let (select-buf)
      (switch-to-buffer (find-file-noselect lst-file))
      (gams-outline)
      (unwind-protect
          (progn
            (gams-ol-select-item)
            (setq select-buf (current-buffer))
            (let ((buffer-read-only nil))
              (goto-char (point-min))
              (re-search-forward "^  \\[[-+]\\] COM\n")
              (replace-match ""))
            (let ((selection (copy-tree gams-ol-item-selection))
                  (text (buffer-string)))
              (gams-ol-toggle-com)
              (should (equal gams-ol-item-selection selection))
              (should (equal (buffer-string) text))))
        (when (buffer-live-p select-buf)
          (kill-buffer select-buf))))))

;;; The end of REPORT SUMMARY in GAMS-OUTLINE (TODO 17-5-3).

(defun gams-mode-test--report-sum (text)
  "Return the REPORT SUMMARY counts read from TEXT.
The value is a list of the line number of the end of the REPORT SUMMARY
and the value of `gams-ol-report-sum', called after \"REPORT SUMMARY :\"
as in `gams-ol-make-alist'."
  (with-temp-buffer
    (insert text)
    (goto-char (point-min))
    (re-search-forward "^\\*\\*\\*\\* REPORT SUMMARY :")
    (list (line-number-at-pos (gams-ol-report-summary-region))
          (gams-ol-report-sum))))

(defconst gams-mode-test--report-summary
  (concat "**** REPORT SUMMARY :        0     NONOPT\n"
          "                             1 INFEASIBLE\n"
          "                             2  UNBOUNDED\n")
  "The beginning of a REPORT SUMMARY with three counts.")

(ert-deftest gams-mode-test-ol-report-sum ()
  "The REPORT SUMMARY ends at an empty line or a page break."
  (should (equal (gams-mode-test--report-sum
                  (concat gams-mode-test--report-summary
                          "\n    7  table row\n"))
                 '(4 "[0, 1, 2]")))
  (should (equal (gams-mode-test--report-sum
                  (concat gams-mode-test--report-summary
                          "\fGAMS\n    7  table row\n"))
                 '(4 "[0, 1, 2]"))))

(ert-deftest gams-mode-test-ol-report-sum-line-beginning-with-r ()
  "A line that begins with \"r\" does not end the REPORT SUMMARY."
  (should (equal (gams-mode-test--report-sum
                  (concat "**** REPORT SUMMARY :        0     NONOPT\n"
                          "regional model\n"
                          "                             1 INFEASIBLE\n"
                          "\n"))
                 '(4 "[0, 1]"))))

(ert-deftest gams-mode-test-ol-report-sum-carriage-return ()
  "A line with only a carriage return ends the REPORT SUMMARY.
Such lines are left when the LST file is not decoded as DOS text."
  (should (equal (gams-mode-test--report-sum
                  (concat (replace-regexp-in-string
                           "\n" "\r\n" gams-mode-test--report-summary)
                          "\r\n    7  table row\r\n\r\n"))
                 '(4 "[0, 1, 2]"))))

(ert-deftest gams-mode-test-ol-report-sum-end-of-buffer ()
  "The REPORT SUMMARY may end at the end of the buffer.
Before the fix, these cases never returned."
  (should (equal (gams-mode-test--report-sum gams-mode-test--report-summary)
                 '(4 "[0, 1, 2]")))
  (should (equal (gams-mode-test--report-sum
                  (substring gams-mode-test--report-summary 0 -1))
                 '(3 "[0, 1, 2]")))
  (should (equal (gams-mode-test--report-sum "**** REPORT SUMMARY :")
                 '(1 "[]"))))

;;; Keys and help of GAMS-OUTLINE mode (TODO 17-5-4 and 17-5-9).

(ert-deftest gams-mode-test-ol-mode-keys ()
  "`l' widens the window, and nothing in the help is shown as M-x."
  (should (eq (lookup-key gams-ol-mode-map "l") 'gams-ol-widen-one-line))
  (let ((doc (substitute-command-keys (documentation 'gams-ol-mode))))
    (should-not (string-match-p "M-x" doc))
    ;; The descriptions start at column 10.
    (should (string-match-p "^x        Toggle the display style\\.$" doc))
    (should (string-match-p "^C-l      Recenter\\.$" doc))
    (should (string-match-p "^<return> Scroll up the OUTLINE buffer\\.$" doc))
    (should (string-match-p "^DEL      Scroll down the OUTLINE buffer\\.$" doc))))

;;; DEL in GAMS-LST and GAMS-OUTLINE modes (TODO 17-5-14).

(ert-deftest gams-mode-test-del-scrolls-down ()
  "DEL scrolls down in GAMS-LST and GAMS-OUTLINE modes, like <delete>.
DEL was not bound, so it ran `delete-backward-char' and signaled an
error in the read-only buffers."
  (dolist (map (list gams-lst-mode-map gams-ol-mode-map))
    (should (eq (lookup-key map (kbd "DEL")) 'scroll-down))
    (should (eq (lookup-key map [delete]) 'scroll-down))))

;;; The description of GAMS-LST mode (TODO 17-5-12).

(ert-deftest gams-mode-test-lst-mode-docstring ()
  "The keys of GAMS-LST mode are shown, and the descriptions are aligned.
The keys were shown as M-x outside GAMS-LST buffers.  DEL is shown for
`scroll-down' since it was bound to it (TODO 17-5-14)."
  (let ((doc (with-temp-buffer
               (substitute-command-keys (documentation 'gams-lst-mode)))))
    (should-not (string-match-p "M-x" doc))
    (should-not (string-match-p "or DEL" doc))
    ;; The descriptions start at column 10.
    (dolist (line '("q         Close the buffer."
                    "s/S       Jump to the next/previous SOLVE SUMMARY."
                    "SPC       Scroll up."
                    "DEL       Scroll down."
                    "d/f       Scroll the current buffer LST-1 up/down one line."
                    "J/K       Scroll up/down two buffers LST-1 and LST-2 by a page."))
      (should (string-match-p (concat "^" (regexp-quote line) "$") doc)))
    (with-temp-buffer
      (insert doc)
      (goto-char (point-min))
      ;; Every line that begins with a key of `gams-lst-mode-map' has its
      ;; description at column 10.
      (while (re-search-forward "^\\([^ \n]+\\) +[A-Z]" nil t)
        (let ((keys (match-string 1))
              (end (match-end 0)))
          (when (cl-every (lambda (k) (commandp (lookup-key gams-lst-mode-map (kbd k))))
                          (split-string keys "/"))
            (goto-char end)
            (should (equal (cons keys (1- (current-column))) (cons keys 10)))))))))

;;; Quitting the select-item mode of GAMS-OUTLINE (TODO 17-5-5).

(ert-deftest gams-mode-test-ol-select-quit-discards-selection ()
  "`q' in the select-item mode does not apply the selection."
  (gams-mode-test--with-ol-files "ol-select-quit"
    (let ((gams-ol-view-item (copy-tree gams-ol-view-item))
          (orig (copy-tree gams-ol-view-item))
          ol-buf ol-text select-buf)
      (switch-to-buffer (find-file-noselect lst-file))
      (gams-outline)
      (setq ol-buf (current-buffer))
      (setq ol-text (buffer-string))
      (unwind-protect
          (progn
            (gams-ol-select-item)
            (setq select-buf (current-buffer))
            (gams-ol-toggle-all-off)
            (should-not (equal gams-ol-item-selection orig))
            (gams-ol-select-quit)
            (should-not (buffer-live-p select-buf))
            (should (eq (current-buffer) ol-buf))
            (should (equal gams-ol-view-item orig))
            (should (equal (buffer-string) ol-text)))
        (when (buffer-live-p select-buf)
          (kill-buffer select-buf))))))

;;; Renumbering the registered item combinations (TODO 17-5-7).

(defmacro gams-mode-test--with-item-delete (alist-var cur-var &rest body)
  "Run BODY with stubs for deleting registered item combinations.
ALIST-VAR and CUR-VAR are the variables of the registered combinations
and the current combination; they are bound to the initial values.  In
BODY, `delete-num' deletes the combination with the given number."
  (declare (indent 2))
  `(let ((,alist-var nil)
         (,cur-var "default")
         (gams-outline-item-alist nil)
         (gams-identifier-item-alist nil))
     (cl-letf (((symbol-function 'y-or-n-p) (lambda (&rest _) t))
               ((symbol-function 'gams-ol-item-view) #'ignore)
               ((symbol-function 'gams-sil-item-view) #'ignore))
       ,@body)))

(defun gams-mode-test--item-delete (delete num)
  "Call DELETE as if the combination NUM is on the current line."
  (cl-letf (((symbol-function 'gams-ol-item-return-item-num) (lambda () num))
            ((symbol-function 'gams-sil-item-return-item-num) (lambda () num)))
    (funcall delete)))

(defun gams-mode-test--items (&rest names)
  "Return an alist of combinations named \"N\" with the contents NAMES.
The last element of NAMES is named \"1\", and the list is in descending
order of the numbers, as `gams-ol-item-add' makes it."
  (let ((num (length names)))
    (mapcar (lambda (name)
              (prog1 (list (number-to-string num) name)
                (setq num (1- num))))
            names)))

(ert-deftest gams-mode-test-ol-item-delete-renumbers ()
  "Deleting a combination keeps the order of the others.
The current combination keeps pointing to the same combination."
  (gams-mode-test--with-item-delete
      gams-user-outline-item-alist gams-current-item-num
    (setq gams-user-outline-item-alist
          (gams-mode-test--items "c4" "c3" "c2" "c1"))
    (setq gams-current-item-num "4")
    (gams-mode-test--item-delete #'gams-ol-item-delete "2")
    (should (equal gams-user-outline-item-alist
                   (gams-mode-test--items "c4" "c3" "c1")))
    (should (equal gams-current-item-num "3"))
    ;; Add a combination as `gams-ol-item-add' does, and delete again.
    (push (list "4" "c5") gams-user-outline-item-alist)
    (gams-mode-test--item-delete #'gams-ol-item-delete "1")
    (should (equal gams-user-outline-item-alist
                   (gams-mode-test--items "c5" "c4" "c3")))
    (should (equal gams-current-item-num "2"))
    ;; Deleting the current combination makes "default" current.
    (gams-mode-test--item-delete #'gams-ol-item-delete "2")
    (should (equal gams-current-item-num "default"))
    (should (equal gams-user-outline-item-alist
                   (gams-mode-test--items "c5" "c3")))))

(ert-deftest gams-mode-test-ol-item-renumber-unordered-list ()
  "A list in ascending order, made by the old renumbering, is sorted."
  (gams-mode-test--with-item-delete
      gams-user-outline-item-alist gams-current-item-num
    (setq gams-user-outline-item-alist
          '(("1" "c1") ("2" "c3") ("4" "c5") ("3" "c4")))
    (gams-mode-test--item-delete #'gams-ol-item-delete "2")
    (should (equal gams-user-outline-item-alist
                   (gams-mode-test--items "c5" "c4" "c1")))))

(ert-deftest gams-mode-test-sil-item-delete-renumbers ()
  "Deleting a combination in GAMS-SIL mode keeps the order of the others."
  (gams-mode-test--with-item-delete
      gams-user-identifier-item-alist gams-sil-current-item-num
    (setq gams-user-identifier-item-alist
          (gams-mode-test--items "c4" "c3" "c2" "c1"))
    (setq gams-sil-current-item-num "4")
    (gams-mode-test--item-delete #'gams-sil-item-delete "2")
    (should (equal gams-user-identifier-item-alist
                   (gams-mode-test--items "c4" "c3" "c1")))
    (should (equal gams-sil-current-item-num "3"))
    (push (list "4" "c5") gams-user-identifier-item-alist)
    (gams-mode-test--item-delete #'gams-sil-item-delete "1")
    (should (equal gams-user-identifier-item-alist
                   (gams-mode-test--items "c5" "c4" "c3")))
    (should (equal gams-sil-current-item-num "2"))))

(ert-deftest gams-mode-test-item-number-after-delete ()
  "`gams-item-number-after-delete' follows the renumbering."
  (should (equal (gams-item-number-after-delete "default" "2") "default"))
  (should (equal (gams-item-number-after-delete "2" "2") "default"))
  (should (equal (gams-item-number-after-delete "1" "2") "1"))
  (should (equal (gams-item-number-after-delete "3" "2") "2"))
  (should (equal (gams-item-number-after-delete "10" "2") "9")))

;;; The modified flag of the GMS buffer (TODO 17-5-10).

(ert-deftest gams-mode-test-jump-to-lst-keeps-gms-modified ()
  "Visiting an updated LST file keeps the modified flag of the GMS buffer."
  (let* ((gms (gams-mode-test--file "jump-modified.gms" "set i;\n"))
         (lst (gams-mode-test--file "jump-modified.lst" "GAMS\n"))
         (gms-buf (find-file-noselect gms))
         (lst-buf (find-file-noselect lst)))
    (unwind-protect
        (save-window-excursion
          (with-current-buffer gms-buf
            (goto-char (point-max))
            (insert "set j;\n"))
          (should (buffer-modified-p gms-buf))
          (gams-mode-test--file "jump-modified.lst" "GAMS new\n")
          (set-file-times lst (time-add (current-time) 60))
          (should-not (verify-visited-file-modtime lst-buf))
          (switch-to-buffer gms-buf)
          (gams-jump-to-lst-sub)
          (should (buffer-modified-p gms-buf))
          (should-not (buffer-live-p lst-buf))
          (with-current-buffer (find-buffer-visiting lst)
            (should (equal (buffer-string) "GAMS new\n"))))
      (dolist (file (list lst gms))
        (let ((buf (find-buffer-visiting file)))
          (when buf
            (with-current-buffer buf (set-buffer-modified-p nil))
            (kill-buffer buf)))))))

;;; LST buffer that does not visit a file (TODO 17-2-7).

(ert-deftest gams-mode-test-lst-get-gms-without-file ()
  "In an LST buffer without a file, the GMS file name is nil."
  (with-temp-buffer
    (insert "LST file\n")
    (gams-lst-mode)
    (should-not (buffer-file-name))
    (should-not (gams-lst-get-gms))
    (should-not (gams-lst-get-input-filename))))

(ert-deftest gams-mode-test-lst-jump-to-input-file-without-file ()
  "`gams-lst-jump-to-input-file' works in an LST buffer without a file."
  (with-temp-buffer
    (insert "LST file\n")
    (gams-lst-mode)
    (save-window-excursion
      (switch-to-buffer (current-buffer))
      (let ((buf (current-buffer)))
        (gams-lst-jump-to-input-file)
        (should (eq (current-buffer) buf))))))

;;; The modification time in `gams-lst-view-error' (TODO 17-2-8).

(defun gams-mode-test--view-error-message ()
  "Call `gams-lst-view-error' in the current buffer.
Return the last message that it shows."
  (let (last)
    (save-window-excursion
      (switch-to-buffer (current-buffer))
      (cl-letf (((symbol-function 'message)
                 (lambda (fmt &rest args)
                   (setq last (and fmt (apply #'format fmt args))))))
        (gams-lst-view-error)))
    last))

(ert-deftest gams-mode-test-lst-modified-time-without-file ()
  "`gams-get-lst-modified-time' returns nil when there is no file."
  (should-not (gams-get-lst-modified-time nil))
  (should-not (gams-get-lst-modified-time
               (gams-mode-test--file "no-such-file.lst")))
  (should (stringp (gams-get-lst-modified-time
                    (gams-mode-test--file "time-test.lst" "LST file\n")))))

(ert-deftest gams-mode-test-lst-view-error-without-file ()
  "`gams-lst-view-error' works in an LST buffer without a file."
  (with-temp-buffer
    (insert "LST file\n")
    (gams-lst-mode)
    (let ((mess (gams-mode-test--view-error-message)))
      (should (stringp mess))
      (should-not (string-match-p "LastMod" mess)))))

(ert-deftest gams-mode-test-lst-view-error-with-file ()
  "`gams-lst-view-error' shows the modification time of the LST file.
After the file is deleted, the time is not shown."
  (let* ((file (gams-mode-test--file "view-error-test.lst" "LST file\n"))
         (buf (find-file-noselect file)))
    (unwind-protect
        (with-current-buffer buf
          (should (string-prefix-p "LastMod "
                                   (gams-mode-test--view-error-message)))
          (delete-file file)
          (should-not (string-match-p "LastMod"
                                      (gams-mode-test--view-error-message))))
      (kill-buffer buf))))

(ert-deftest gams-mode-test-sil-mpsge-singular-blocks ()
  "Variables in singular MPSGE blocks such as $commodity: are listed."
  (gams-mode-test--with-gms
      (concat "$ontext\n$model:m\n\n"
              "$sectors:\n  Y\n\n"
              "$commodity:\n  P\n\n"
              "$consumer:\n  RA\n\n"
              "$commodities:\n  PL\n\n"
              "$consumers:\n  RB\n\n"
              "$prod:Y s:1\n  o:P q:1\n  i:PL q:1\n\n"
              "$demand:RA\n  d:P\n\n"
              "$offtext\n")
    (goto-char (point-min))
    (search-forward "$model:")
    (let ((entries (reverse (gams-sil-get-alist-mpsge 1))))
      (should (equal (delq nil (mapcar (lambda (entry)
                                         (and (eq (car entry) 'mps)
                                              (nth 3 entry)))
                                       entries))
                     '("Y" "P" "RA" "PL" "RB"))))))

(ert-deftest gams-mode-test-sil-mpsge-report-block ()
  "The blocks after $report: are not read as report blocks."
  (dolist (case
           '(;; $report: first.
             ("$report:\n  v:PY o:P prod:Y\n\n$sectors:\n  Y\n\n$commodities:\n  P\n\n"
              . ("PY" "Y" "P"))
             ;; $report: between other blocks.
             ("$sectors:\n  Y\n\n$report:\n  v:PY o:P prod:Y\n\n$commodities:\n  P\n\n$prod:Y\n  o:P q:1\n\n"
              . ("Y" "PY" "P"))
             ;; $report: last.
             ("$sectors:\n  Y\n\n$commodities:\n  P\n\n$report:\n  v:PY o:P prod:Y\n\n"
              . ("Y" "P" "PY"))
             ;; A declaration continued on the next line.
             ("$sectors:\n  Y\n\n$report:\n  v:PY o:P\n     prod:Y\n  v:QY o:P prod:Y\n\n"
              . ("Y" "PY" "QY"))))
    (gams-mode-test--with-gms
        (concat "$ontext\n$model:m\n\n" (car case) "$offtext\n")
      (goto-char (point-min))
      (search-forward "$model:")
      (let ((entries (reverse (gams-sil-get-alist-mpsge 1))))
        (should-not (memq nil entries))
        (should (equal (delq nil (mapcar (lambda (entry)
                                           (and (eq (car entry) 'mps)
                                                (nth 3 entry)))
                                         entries))
                       (cdr case)))))))

(ert-deftest gams-mode-test-sil-dollar-text ()
  "The text of a dollar control option is taken up to the end of the line.
Spaces and tabs at the end of the line are removed."
  (dolist (case '(("$set a 1" . "a 1")
                  ("$set a 1   " . "a 1")
                  ("$set a 1\t\t" . "a 1")
                  ("$set a 1 \t" . "a 1")
                  ("$set a 1\t " . "a 1")
                  ("$set a \t1" . "a \t1")
                  ("$setglobal xx  some value " . "xx  some value")
                  ("$call gams foo.gms" . "gams foo.gms")
                  ("$set   " . "")))
    (gams-mode-test--with-gms (concat (car case) "\n")
      (goto-char (point-min))
      (re-search-forward "[$][ ]*\\(set\\|setglobal\\|goto\\|label\\|call\\)[ ]+")
      (let ((beg (match-beginning 1)))
        (skip-chars-forward " \t")
        (should (equal (nth 4 (gams-sil-get-alist-dollar 1 "$set" beg))
                       (cdr case)))))))

(ert-deftest gams-mode-test-sil-select-quit-discards-selection ()
  "`q' in the select-item mode does not apply the selection."
  (let* ((gams-sil-view-item (copy-tree gams-sil-view-item))
         (orig (copy-tree gams-sil-view-item))
         (silbuf (generate-new-buffer "*gams-test-sil*"))
         (selbuf (generate-new-buffer "*gams-test-sil-item*")))
    (unwind-protect
        (save-window-excursion
          (with-current-buffer silbuf (insert "SIL list\n"))
          (switch-to-buffer selbuf)
          (gams-sil-select-mode)
          (setq gams-sil-silbuff silbuf)
          ;; Turn off the first item type.
          (setcdr (car gams-sil-item-selection) nil)
          (should-not (equal gams-sil-item-selection gams-sil-view-item))
          (gams-sil-select-quit)
          (should (equal gams-sil-view-item orig))
          (should-not (buffer-live-p selbuf))
          (should (eq (current-buffer) silbuf))
          (should (equal (with-current-buffer silbuf (buffer-string))
                         "SIL list\n")))
      (when (buffer-live-p selbuf) (kill-buffer selbuf))
      (kill-buffer silbuf))))

(ert-deftest gams-mode-test-internal-functions-not-commands ()
  "Internal functions that take required arguments are not commands.
They were `(interactive)' without an argument specification, so
calling them with M-x signaled an error."
  (dolist (fn '(gams-ol-convert gams-ol-make-alist-lisp
                gams-ci-mode gams-register
                gams-temp-alist-change gams-temp-replace
                gams-modlib-extract-files-internal))
    (should (fboundp fn))
    (should-not (commandp fn))))

;;; Searching the program files of the model library (TODO 17-6-1).

(ert-deftest gams-mode-test-modlib-search-file-list ()
  "The main file and the GAMS source files of an item are searched."
  (should (equal (gams-modlib-search-file-list "trnsport.1")
                 '("trnsport.1")))
  (should (equal (gams-modlib-search-file-list
                  "gamsrep.101,gamsmod.inc,data.gdx,x.LIBSTEM,sub.GMS,y.zip.ignore")
                 '("gamsrep.101" "gamsmod.inc" "sub.GMS")))
  ;; The main file is always searched, whatever its extension is.
  (should (equal (gams-modlib-search-file-list "main.gdx,data.inc")
                 '("main.gdx" "data.inc"))))

(defun gams-mode-test--modlib-search (words)
  "Search the test library for WORDS and return the displayed items.
Return nil if no item matches."
  (let (displayed)
    (cl-letf (((symbol-function 'gams-modlib-return-type) (lambda () 'gam))
              ((symbol-function 'gams-modlib-query-search-words)
               (lambda () words))
              ((symbol-function 'gams-modlib-display)
               (lambda (_type list)
                 (setq displayed list)
                 (let ((buffer-read-only nil))
                   (erase-buffer)
                   (dolist (_item list) (insert "\n"))))))
      (with-temp-buffer
        (gams-modlib-search-library)))
    displayed))

(ert-deftest gams-mode-test-modlib-search-multiple-files ()
  "The program files of an item with several files are searched.
The file names were joined with commas, so no file of such an item was
searched."
  (let* ((dir (file-name-as-directory
               (expand-file-name "modlib" gams-mode-test--dir)))
         (item1 '(("file" . "main1.1,sub1.inc,data1.gdx")
                  (1 . "ONE") ("cont" . "First model")))
         (item2 '(("file" . "main2.2")
                  (1 . "TWO") ("cont" . "Second model")))
         (gams-modlib-gamslib (list item1 item2))
         (gams-modlib-directory-list (list (cons 'gam dir))))
    (make-directory dir t)
    (dolist (f '(("main1.1" . "word-in-main")
                 ("sub1.inc" . "word-in-include")
                 ("data1.gdx" . "word-in-gdx")
                 ("main2.2" . "word-in-second")))
      (with-temp-file (expand-file-name (car f) dir)
        (insert (cdr f) "\n")))
    ;; The main file and the include file of item1 are searched.
    (should (equal (gams-mode-test--modlib-search '("word-in-main"))
                   (list item1 item2)))
    (should (equal (gams-mode-test--modlib-search '("WORD-IN-INCLUDE"))
                   (list item1 item2)))
    (should (equal (gams-mode-test--modlib-search '("word-in-second"))
                   (list item2 item1)))
    ;; A GDX file is not searched.
    (should-not (gams-mode-test--modlib-search '("word-in-gdx")))))

;;; A library that is not found (TODO 17-6-3).

(ert-deftest gams-mode-test-modlib-missing-library-keeps-buffer ()
  "Choosing a library that is not found does not change the buffer.
The current buffer was erased and put in GAMS-MODLIB mode."
  (let ((gams-modlib-directory-list
         (list (cons 'gam (expand-file-name "gamslib_ml" gams-mode-test--dir))))
        (gams-modlib-psolib nil))
    (with-temp-buffer
      (insert "important text\n")
      (text-mode)
      (cl-letf (((symbol-function 'read-char) (lambda (&rest _) ?p)))
        (gams-model-library))
      (should (equal (buffer-string) "important text\n"))
      (should (eq major-mode 'text-mode))
      (should-not (get-buffer "*psoptlib*")))))

(ert-deftest gams-mode-test-modlib-missing-summary-file-keeps-buffer ()
  "A library directory without the summary file does not change the buffer."
  (let* ((dir (expand-file-name "emptylib_ml" gams-mode-test--dir))
         (gams-modlib-directory-list (list (cons 'gam dir)))
         (gams-modlib-gamslib nil))
    (make-directory dir t)
    (with-temp-buffer
      (insert "important text\n")
      (text-mode)
      (cl-letf (((symbol-function 'read-char) (lambda (&rest _) ?m)))
        (gams-model-library))
      (should (equal (buffer-string) "important text\n"))
      (should (eq major-mode 'text-mode))
      (should-not (get-buffer "*gamslib*")))))

;;; The number of columns of a library (TODO 17-6-4).

(ert-deftest gams-mode-test-modlib-create-alist-columns ()
  "A library with ten or more columns is read correctly."
  (let ((gams-modlib-gamslib nil)
        (gams-modlib-gamslib-index nil))
    (with-temp-buffer
      (insert "Version = 5\nLibraryName = Test Library\nColumns = 12\n")
      (dotimes (i 12)
        (insert (format "%d = Col%d\n" (1+ i) (1+ i))))
      (insert "*$*$*$\nFiles = one.1\n")
      (dotimes (i 12)
        (insert (format "%d = v%d\n" (1+ i) (1+ i))))
      (insert "Explanation\n")
      (gams-modlib-create-alist 'gam))
    (should (= (length gams-modlib-gamslib-index) 12))
    (should (= (length gams-modlib-gamslib) 1))
    (should (equal (assoc 12 (car gams-modlib-gamslib)) '(12 . "v12")))
    (should (equal (assoc 10 (car gams-modlib-gamslib)) '(10 . "v10")))))

;;; The directory to which models are extracted (TODO 17-6-2).

(ert-deftest gams-mode-test-modlib-read-extract-dir ()
  "The directory ends with a slash, and a new directory can be created."
  (let* ((base (expand-file-name "extract" gams-mode-test--dir))
         (new-dir (expand-file-name "new/sub" base))
         (file (expand-file-name "file.txt" base))
         (gams-modlib-extract-dir nil)
         answer input)
    (make-directory base t)
    (with-temp-file file)
    (cl-letf (((symbol-function 'read-directory-name)
               (lambda (&rest _) input))
              ((symbol-function 'y-or-n-p) (lambda (&rest _) answer)))
      ;; An existing directory without a trailing slash.
      (setq input base)
      (should (equal (gams-modlib-read-extract-dir "Dir: ")
                     (file-name-as-directory base)))
      ;; A directory that does not exist is not created if not wanted.
      (setq input new-dir answer nil)
      (should-not (gams-modlib-read-extract-dir "Dir: "))
      (should-not (file-exists-p new-dir))
      ;; It is created if wanted.
      (setq answer t)
      (should (equal (gams-modlib-read-extract-dir "Dir: ")
                     (file-name-as-directory new-dir)))
      (should (file-directory-p new-dir))
      ;; A file is not accepted.
      (setq input file)
      (should-not (gams-modlib-read-extract-dir "Dir: ")))))

(ert-deftest gams-mode-test-modlib-extract-current-item-opens-file ()
  "The extracted file is opened even if the directory has no trailing slash."
  (let* ((dir (expand-file-name "extract2" gams-mode-test--dir))
         (gams-modlib-extract-dir nil)
         (gams-modlib-gamslib-index '((1 . "Name") (2 . "SeqNr")))
         extracted opened)
    (make-directory dir t)
    (cl-letf (((symbol-function 'gams-modlib-get-seqnr) (lambda () "1"))
              ((symbol-function 'gams-modlib-return-type) (lambda () 'gam))
              ((symbol-function 'gams-modlib-return-item)
               (lambda (&rest _)
                 '(("file" . "trnsport.1") (1 . "TRNSPORT") (2 . "1"))))
              ((symbol-function 'y-or-n-p) (lambda (&rest _) t))
              ((symbol-function 'read-directory-name) (lambda (&rest _) dir))
              ((symbol-function 'gams-modlib-extract-files-internal)
               (lambda (_type _list d) (setq extracted d)))
              ((symbol-function 'find-file) (lambda (f) (setq opened f))))
      (gams-modlib-extract-current-item))
    (should (equal extracted (file-name-as-directory dir)))
    (should (equal opened (expand-file-name "trnsport.gms" dir)))
    (should (equal gams-modlib-extract-dir (file-name-as-directory dir)))))

;;; The help of GAMS-MODLIB mode (TODO 17-6-8).

(ert-deftest gams-mode-test-modlib-help-page-scroll ()
  "The help shows the page scroll keys."
  (save-window-excursion
    (gams-modlib-help)
    (unwind-protect
        (progn
          (should (string-match-p "^J +Scroll up by a page\\.$" (buffer-string)))
          (should (string-match-p "^K +Scroll down by a page\\.$" (buffer-string))))
      (kill-buffer "*MODLIB-HELP*"))))

;;; The GMS file and buffer of GAMS-LXI mode (TODO 17-7-1 and 17-7-2).

(defmacro gams-mode-test--with-lxi-buffers (&rest body)
  "Run BODY with a GMS buffer and a GAMS-LXI buffer.
In BODY, `gms-file' is the GMS file, `gms-buf' is its buffer and
`lxi-buf' is the GAMS-LXI buffer.  The buffers are killed afterwards."
  (declare (indent 0) (debug t))
  `(let* ((gms-file (expand-file-name "lxi-test.gms" gams-mode-test--dir))
          (gms-buf (progn (with-temp-file gms-file (insert "x = 1;\n"))
                          (find-file-noselect gms-file)))
          (lxi-buf (get-buffer-create "*lxi-test.gms-LXI*")))
     (unwind-protect
         (save-window-excursion
           (with-current-buffer lxi-buf
             (gams-lxi-mode)
             (gams-lxi-mode-start gms-buf "lxi-test.lst" "lxi-test.lxi"))
           (switch-to-buffer lxi-buf)
           ,@body)
       (dolist (b (list lxi-buf gms-buf (get-file-buffer gms-file)))
         (when (buffer-live-p b)
           (with-current-buffer b (set-buffer-modified-p nil))
           (kill-buffer b))))))

(ert-deftest gams-mode-test-lxi-mode-start-gms-file ()
  "`gams-lxi-gms-file' is the GMS file, not the GAMS-LXI buffer's file."
  (gams-mode-test--with-lxi-buffers
    (should (equal (buffer-local-value 'gams-lxi-gms-file lxi-buf) gms-file))
    (should (eq (buffer-local-value 'gams-lxi-gms-buffer lxi-buf) gms-buf))))

(ert-deftest gams-mode-test-lxi-jump-to-killed-gms-buffer ()
  "The GMS file is opened again if the GMS buffer has been killed.
`gams-lxi-jump-to-gms-file' switched to the killed buffer and
signaled an error."
  (gams-mode-test--with-lxi-buffers
    (kill-buffer gms-buf)
    (cl-letf (((symbol-function 'y-or-n-p) (lambda (&rest _) t)))
      (gams-lxi-jump-to-gms-file))
    (should (equal (buffer-file-name) gms-file))
    (should (eq (buffer-local-value 'gams-lxi-gms-buffer lxi-buf)
                (current-buffer)))))

(ert-deftest gams-mode-test-lxi-jump-to-unknown-gms-file ()
  "Nothing is asked if the GMS file is unknown."
  (gams-mode-test--with-lxi-buffers
    (kill-buffer gms-buf)
    (with-current-buffer lxi-buf (setq gams-lxi-gms-file nil))
    (cl-letf (((symbol-function 'y-or-n-p)
               (lambda (&rest _) (error "Should not ask"))))
      (gams-lxi-jump-to-gms-file))
    (should (eq (current-buffer) lxi-buf))))

(ert-deftest gams-mode-test-lxi-killed-gms-buffer-no-error ()
  "Updating and quitting do not fail if the GMS buffer has been killed."
  (gams-mode-test--with-lxi-buffers
    (kill-buffer gms-buf)
    (gams-lxi-update)
    (should (eq (current-buffer) lxi-buf))
    (gams-lxi-quit)
    (should-not (buffer-live-p lxi-buf))))

(ert-deftest gams-mode-test-lxi-view-killed-lxi-buffer-no-error ()
  "The GAMS-LXI-VIEW buffer works if the GAMS-LXI buffer has been killed."
  (let ((view-buf (get-buffer-create "*lxi-test-LXI-VIEW*"))
        (lxi-buf (get-buffer-create "*lxi-test-LXI*")))
    (unwind-protect
        (save-window-excursion
          (with-current-buffer view-buf
            (gams-lxi-view-mode)
            (setq gams-lxi-view-lxi-buffer lxi-buf))
          (kill-buffer lxi-buf)
          (switch-to-buffer view-buf)
          (gams-lxi-back-to-lxi)
          (should (eq (current-buffer) view-buf))
          (gams-lxi-view-quit)
          (should-not (buffer-live-p view-buf)))
      (when (buffer-live-p view-buf) (kill-buffer view-buf)))))

;;; Unused commands and messages of GAMS-LXI mode (TODO 17-7-5 and 17-7-6).

(ert-deftest gams-mode-test-lxi-unused-scroll-commands-removed ()
  "The unused scroll commands of GAMS-LXI mode are removed."
  (should-not (fboundp 'gams-lxi-scroll))
  (should-not (fboundp 'gams-lxi-scroll-down))
  (should-not (fboundp 'gams-lxi-scroll-sub)))

(ert-deftest gams-mode-test-lxi-sil-fold-messages ()
  "The messages for folding all items are spelled correctly."
  (let (msgs)
    (cl-letf (((symbol-function 'message)
               (lambda (fmt &rest args) (push (apply #'format fmt args) msgs))))
      (with-temp-buffer
        (gams-lxi-fold-all-items)
        (gams-lxi-unfold-all-items)
        (gams-sil-fold-all-items)
        (gams-sil-unfold-all-items)))
    (should (equal (nreverse msgs)
                   '("Folded all items." "Unfolded all items."
                     "Folded all items." "Unfolded all items.")))))

;;; The LXI file created by GAMS (TODO 20).

(defmacro gams-mode-test--with-lxi-files (lst-text lxi-text &rest body)
  "Run BODY in a GMS buffer whose LST and LXI files have the given texts.
LST-TEXT and LXI-TEXT are the contents.  If LXI-TEXT is nil, there is
no LXI file.  In BODY, `lst' and `lxi' are the files, `lxi-name' is the
name of the GAMS-LXI buffer, and `msg' is the last message."
  (declare (indent 2) (debug t))
  `(let* ((lst (gams-mode-test--file "lxifile.lst" ,lst-text))
          (lxi (gams-lxi-get-lxi-file-name lst))
          (lxi-text ,lxi-text)
          (gms-buf (find-file-noselect
                    (gams-mode-test--file "lxifile.gms" "set i;\n")))
          (lxi-name (concat "*" (buffer-name gms-buf) "-LXI*"))
          (view-name (concat "*" (buffer-name gms-buf) "-LXI-VIEW*"))
          (width (frame-width))
          msg)
     (when (file-exists-p lxi) (delete-file lxi))
     (when lxi-text (gams-mode-test--file "lxifile.lxi" lxi-text))
     (unwind-protect
         (save-window-excursion
           ;; The frame of Emacs 27 in batch mode is too narrow to split.
           ;; Do not change the width otherwise, because Emacs 32 signals
           ;; an error for the root frame of a terminal.
           (when (< width 80) (set-frame-width nil 100))
           (cl-letf (((symbol-function 'message)
                      (lambda (fmt &rest args)
                        (setq msg (and fmt (apply #'format fmt args))))))
             (switch-to-buffer gms-buf)
             ,@body))
       (when (< width 80) (set-frame-width nil width))
       (dolist (name (list lxi-name view-name))
         (when (get-buffer name) (kill-buffer name)))
       (kill-buffer gms-buf)
       (when (file-exists-p lxi) (delete-file lxi)))))

(ert-deftest gams-mode-test-lxi-no-file ()
  "A message is shown if the LXI file does not exist or is empty."
  (dolist (text '(nil ""))
    (gams-mode-test--with-lxi-files "LST\n" text
      (gams-lxi)
      (should-not (get-buffer lxi-name))
      (should (eq (current-buffer) gms-buf))
      (should (equal msg "The LXI file does not exist.  Run GAMS with the option IDE=1 to create it.")))))

(ert-deftest gams-mode-test-lxi-old-file ()
  "A message is shown if the LXI file is older than the LST file."
  (gams-mode-test--with-lxi-files "LST\n" "B 1 x\n"
    (set-file-times lxi (time-subtract (current-time) 60))
    (gams-lxi)
    (should-not (get-buffer lxi-name))
    (should (string-match-p "older than the LST file\\.  Run GAMS with the option IDE=1"
                            msg))
    ;; GAMS gives both files the same time.
    (set-file-times lxi (nth 5 (file-attributes lst)))
    (gams-lxi)
    (should (eq (current-buffer) (get-buffer lxi-name)))))

(defconst gams-mode-test--lxi-lst
  (concat "GAMS 54.7.0  Page 1\n"                                   ; 1
          "A title\nE x e c u t i o n\n\n\n"                       ; 2-5
          "----      1 SET i  \n\na\n\n\n"                         ; 6-10
          "----      2 first text\n"                                ; 11
          "            VARIABLE x.L    =   1.000  \n"               ; 12
          "            VARIABLE x.M    =   2.000  \n"               ; 13
          "GAMS 54.7.0  Page 2\n"                                   ; 14
          "A title\nE x e c u t i o n\n\n\n"                       ; 15-18
          "----      3 PARAMETER p  \n\n"                           ; 19-20
          "a 1.000\n\n\nGeneral\n")                                ; 21-24
  "An LST file in the format of GAMS 54.")

(defconst gams-mode-test--lxi-lxi
  (concat "B 1 C o m p i l a t i o n\r\nB 3 E x e c u t i o n\r\n"
          "I 3 i\r\nI 10 \"first text...\"\r\nI 11 x\r\nI 12 x\r\n"
          "I 13 p\r\n")
  "The LXI file that GAMS creates for `gams-mode-test--lxi-lst'.")

(ert-deftest gams-mode-test-lxi-goto-item ()
  "The line numbers of display items are corrected.
GAMS writes the number of a line before the item."
  (with-temp-buffer
    (insert gams-mode-test--lxi-lst)
    (dolist (case '((3 "I" 6) (10 "I" 11) (11 "I" 12) (12 "I" 13)
                    ;; The header of a page is skipped.
                    (13 "I" 19)
                    ;; Other types are exact.
                    (3 "B" 3) (14 "B" 14) (20 "G" 20)
                    ;; No error at the end of the file.
                    (24 "I" 25) (100 "I" 25)))
      (gams-lxi-goto-item (nth 0 case) (nth 1 case))
      (should (equal (list case (line-number-at-pos))
                     (list case (nth 2 case)))))))

(ert-deftest gams-mode-test-lxi-show-item ()
  "The whole LST file is loaded and the item is shown."
  (gams-mode-test--with-lxi-files gams-mode-test--lxi-lst gams-mode-test--lxi-lxi
    (gams-lxi)
    (should (eq (current-buffer) (get-buffer lxi-name)))
    (should (string-match-p "^     \"first text\\.\\.\\.\"$" (buffer-string)))
    (dolist (case '(("^     p$" 19 "PARAMETER p") ("^     x$" 12 "VARIABLE x.L")
                    ("^     i$" 6 "SET i")))
      (goto-char (point-min))
      (re-search-forward (nth 0 case))
      (gams-lxi-show-item)
      (should (equal (buffer-name) lxi-name))
      (should (string-prefix-p (format "On line %d (%d%%): " (nth 1 case)
                                       (/ (* 100 (nth 1 case)) 24))
                               msg))
      (with-current-buffer view-name
        (should (equal (buffer-size) (length gams-mode-test--lxi-lst)))
        (should (equal (line-number-at-pos (window-point
                                            (get-buffer-window view-name)))
                       (nth 1 case)))
        (should (looking-at-p (concat ".*" (nth 2 case))))))))

(ert-deftest gams-mode-test-lxi-update-loads-lst-again ()
  "The LST file is loaded again after the LXI file has been updated."
  (gams-mode-test--with-lxi-files gams-mode-test--lxi-lst gams-mode-test--lxi-lxi
    (gams-lxi)
    (goto-char (point-min))
    (re-search-forward "^     p$")
    (gams-lxi-show-item)
    ;; Nothing is done if the files are the same.
    (let ((view (get-buffer view-name)))
      (gams-lxi-update)
      (should (equal (buffer-name) lxi-name))
      (should (buffer-live-p view)))
    ;; Only the LST file is updated.
    (gams-mode-test--file "lxifile.lst" "----  1 SET new  \n")
    (set-file-times lst (time-add (current-time) 60))
    (gams-lxi-update)
    (should (equal (buffer-name) lxi-name))
    (should (string-match-p "older than the LST file" msg))
    ;; Both files are updated.
    (gams-mode-test--file "lxifile.lxi" "B 1 x\nI 0 new\n")
    (set-file-times lxi (nth 5 (file-attributes lst)))
    (gams-lxi-update)
    (should (equal (buffer-name) lxi-name))
    (should-not (get-buffer view-name))
    (goto-char (point-min))
    (re-search-forward "^     new$")
    (gams-lxi-show-item)
    (with-current-buffer view-name
      (should (equal (buffer-string) "----  1 SET new  \n")))))

(ert-deftest gams-mode-test-lxi-cut-characters ()
  "Strings that GAMS cuts in the middle of a character are read."
  (dolist (case '((utf-8-unix . "\346\227\245\346\234\254\350\252\236\343")
                  (japanese-shift-jis-unix
                   . "\223\372\226\173\214\352\202")))
    (let ((file (expand-file-name "cut.lxi" gams-mode-test--dir))
          (coding-system-for-write 'no-conversion))
      (with-temp-file file
        (set-buffer-multibyte nil)
        (insert "B 1 x\r\nI 2 \"" (cdr case) "...\"\r\nI 3 p\r\n"))
      (should (equal (gams-lxi-create-lxi-alist file (car case))
                     '(("I" "2" "\"\u65e5\u672c\u8a9e...\"") ("I" "3" "p")))))))

(ert-deftest gams-mode-test-process-note-highlighting ()
  "GAMS notes in the process buffer are highlighted, not just parsed."
  ;; Font Lock normally disables itself in batch mode and hidden buffers.
  (let ((noninteractive nil)
        (global-font-lock-mode t))
    (gams-mode-test--with-buffer
      (gams-ps-mode)
      (insert "--- > values.inc(1) 2 Mb\n")
      (font-lock-ensure)
      (goto-char (point-min))
      (search-forward "values")
      (should (get-text-property (point) 'compilation-message))
      (let ((face (get-text-property (point) 'face)))
        (should (memq compilation-info-face
                      (if (listp face) face (list face))))))))

(ert-deftest gams-mode-test-shift-tab ()
  "S-TAB cycles the headings in a GUI frame and in a terminal.
GUI frames send `S-tab', and terminals send `backtab'."
  (with-temp-buffer
    (gams-mode)
    (should (eq (key-binding [S-tab]) 'gams-orglike-global-cycle))
    (should (eq (key-binding [backtab]) 'gams-orglike-global-cycle))))

(ert-deftest gams-mode-test-derived-mode-setup ()
  "Modes defined with `define-derived-mode' set their name and keymap."
  (dolist (case `((gams-mode "GAMS" ,gams-mode-map)
                  (gams-ps-mode "GAMS-PS" ,gams-ps-mode-map)
                  (gams-template-edit-mode "TEMPLATE-EDIT"
                                           ,gams-template-edit-mode-map)))
    (with-temp-buffer
      (funcall (nth 0 case))
      (should (eq major-mode (nth 0 case)))
      (should (equal mode-name (nth 1 case)))
      (should (eq (current-local-map) (nth 2 case)))
      ;; The keymaps of GAMS and TEMPLATE-EDIT modes inherit from
      ;; `prog-mode-map', as their modes derive from `prog-mode'.
      (when (provided-mode-derived-p (nth 0 case) 'prog-mode)
        (should (eq (keymap-parent (current-local-map)) prog-mode-map))))))

(ert-deftest gams-mode-test-template-edit-map-alias ()
  "The old name `gams-template-edit-map' still refers to the keymap."
  (should (eq (with-no-warnings gams-template-edit-map)
              gams-template-edit-mode-map)))

(ert-deftest gams-mode-test-global-compilation-matchers ()
  "`gams-enable-compilation-matchers' toggles the global GAMS matchers."
  (require 'compile)
  (let ((compilation-error-regexp-alist '(gnu))
        (gams-enable-compilation-matchers nil))
    (customize-set-variable 'gams-enable-compilation-matchers t)
    (should (memq 'gams-error compilation-error-regexp-alist))
    (should (memq 'gams-note compilation-error-regexp-alist))
    (customize-set-variable 'gams-enable-compilation-matchers nil)
    (should (equal compilation-error-regexp-alist '(gnu)))))

(ert-deftest gams-mode-test-process-error-regexp ()
  "Errors are found in the log with and without the option IDE=1."
  (dolist (case '(("--- err.gms(2) 3 Mb 1 Error" "err.gms" "2")
                  ("--- a b.gms(3) 3 Mb 2 Errors" "a b.gms" "3")
                  ("--- err.gms(2) 3 Mb 1 Error[FIL:\"C:\\my (x86)\\err.gms\",2,0]"
                   "err.gms" "2")
                  ("--- err.gms(3) 3 Mb[FIL:\"C:\\x\\err.gms\",3,0]" nil nil)))
    (should (equal (and (string-match (car gams-process-error-regexp) (car case))
                        (list (match-string 1 (car case))
                              (match-string 2 (car case))))
                   (and (nth 1 case) (cdr case))))))

;;; The default symbols of inline comments (TODO 24).

(ert-deftest gams-mode-test-inline-comment-default-symbols ()
  "The default symbols of inline comments are a pair that GAMS accepts.
The end symbol was \"/\", so `gams-comment-dwim-inline' inserted \"/*/\",
and a comment with a slash was regarded as ending at the slash."
  (with-temp-buffer
    (insert "x /* a/b */ y\n")
    (gams-mode)
    (should (equal (cons gams-inlinecom-symbol-start gams-inlinecom-symbol-end)
                   '("/*" . "*/")))
    (goto-char (point-min))
    (should (gams-store-point-inlinecom (point-max)))
    (should (equal (match-string 0) "/* a/b */"))
    ;; With a prefix argument, the defaults are offered.
    (cl-letf (((symbol-function 'y-or-n-p) (lambda (&rest _) t))
              ((symbol-function 'read-string)
               (lambda (_prompt &optional initial &rest _) initial))
              ((symbol-function 'sit-for) #'ignore)
              ((symbol-function 'gams-comment-dwim-insert) #'ignore))
      (gams-comment-dwim-inline t))
    (goto-char (point-min))
    (should (looking-at-p "\\$inlinecom /\\* \\*/$"))))

;;; The key of `gams-lxi' (TODO 23).

(ert-deftest gams-mode-test-lxi-key ()
  "`gams-lxi' and `gams-open-gdx' have different keys."
  (with-temp-buffer
    (gams-mode)
    (should (eq (key-binding (kbd "C-c C-b")) 'gams-lxi))
    (should (eq (key-binding (kbd "C-c C-x")) 'gams-open-gdx))))

;;; The default value of `gams-gamslib-command'.

(ert-deftest gams-mode-test-gamslib-command-default ()
  "The path is correct if the system directory has no slash at the end."
  (dolist (elt '(("c:/GAMS/54" . "c:/GAMS/54/gamslib")
                 ("c:/GAMS/54/" . "c:/GAMS/54/gamslib")
                 ("" . "gamslib")))
    (let ((gams-system-directory (car elt)))
      (cl-letf (((symbol-function 'executable-find) #'ignore))
        (should (equal (eval (car (get 'gams-gamslib-command 'standard-value))
                             t)
                       (cdr elt)))))))

;;; Keys in `gams-mode-map' changed by the user (TODO 27).

(defmacro gams-mode-test--with-mode-map (&rest body)
  "Run BODY with a copy of `gams-mode-map', and then discard the copy."
  (declare (indent 0) (debug t))
  `(let ((gams-mode-map (copy-keymap gams-mode-map))
         (gams--mode-option-keys gams--mode-option-keys))
     ,@body))

(defun gams-mode-test--key-after-mode (key)
  "Call `gams-mode' in a temporary buffer and return the command of KEY."
  (with-temp-buffer
    (gams-mode)
    (lookup-key gams-mode-map key)))

(ert-deftest gams-mode-test-keys-set-at-load ()
  "The default keys are set when gams-mode.el is loaded."
  (dolist (elt '(("\C-l" . gams-recenter)
                 ("\M-q" . gams-fill-paragraph)
                 ("\t" . gams-indent-line)
                 ("\C-m" . gams-newline-and-indent)
                 ("\C-c\C-f" . gams-choose-font-lock-level)))
    (should (eq (lookup-key gams-mode-map (car elt)) (cdr elt))))
  (should-not (lookup-key gams-mode-map "$")))

(ert-deftest gams-mode-test-user-keys-kept ()
  "`gams-mode' keeps the keys changed or removed by the user."
  (dolist (key '("\C-l" "\M-;" "\M-q" "\t" "\C-m" "$" "\C-c\C-f"))
    (dolist (command '(ignore nil))
      (gams-mode-test--with-mode-map
        (define-key gams-mode-map key command)
        (should (eq (gams-mode-test--key-after-mode key) command))
        (should (eq (gams-mode-test--key-after-mode key) command))))))

(ert-deftest gams-mode-test-option-keys-changed-after-load ()
  "User options changed after loading are reflected in the keys."
  (gams-mode-test--with-mode-map
    (let ((gams-indent-on nil)
          (gams-insert-dollar-control-on t)
          (gams-choose-font-lock-level-key "\C-cf"))
      (should (eq (gams-mode-test--key-after-mode "\t") 'gams-insert-tab))
      (should (eq (lookup-key gams-mode-map "\C-m") 'newline))
      (should (eq (lookup-key gams-mode-map "$") 'gams-insert-dollar-control))
      (should (eq (lookup-key gams-mode-map "\C-cf")
                  'gams-choose-font-lock-level))
      (should-not (lookup-key gams-mode-map "\C-c\C-f")))
    ;; Back to the default values.
    (should (eq (gams-mode-test--key-after-mode "\t") 'gams-indent-line))
    (should (eq (lookup-key gams-mode-map "\C-m") 'gams-newline-and-indent))
    (should-not (lookup-key gams-mode-map "$"))
    (should (eq (lookup-key gams-mode-map "\C-c\C-f")
                'gams-choose-font-lock-level))))

(ert-deftest gams-mode-test-option-and-user-key ()
  "A key changed by the user is kept even if its option is changed too."
  (gams-mode-test--with-mode-map
    (define-key gams-mode-map "\t" 'ignore)
    (let ((gams-indent-on nil))
      (should (eq (gams-mode-test--key-after-mode "\t") 'ignore))
      (should (eq (lookup-key gams-mode-map "\C-m") 'newline)))))

(ert-deftest gams-mode-test-key-update-resets-keys ()
  "`gams-mode-key-update' sets all the default keys again."
  (gams-mode-test--with-mode-map
    (define-key gams-mode-map "\C-l" 'ignore)
    (define-key gams-mode-map "\t" 'ignore)
    (gams-mode-key-update)
    (should (eq (lookup-key gams-mode-map "\C-l") 'gams-recenter))
    (should (eq (lookup-key gams-mode-map "\t") 'gams-indent-line))))

;;; Keys in the keymaps of GAMS-LXI mode changed by the user.

(ert-deftest gams-mode-test-lxi-keys-set-at-load ()
  "The default keys of the LXI modes are set when gams-mode.el is loaded."
  (dolist (elt '((gams-lxi-mode-map
                  ("q" . gams-lxi-quit)
                  ("n" . gams-lxi-item-next)
                  ("\C-m" . gams-lxi-item)
                  ("?" . gams-lxi-help)
                  ("o" . gams-lxi-narrow-one-line))
                 (gams-lxi-view-mode-map
                  ("q" . gams-lxi-view-quit)
                  ("i" . gams-lxi-back-to-lxi)
                  ("d" . gams-lst-scroll-1))))
    (dolist (key (cdr elt))
      (should (eq (lookup-key (symbol-value (car elt)) (car key)) (cdr key))))))

(ert-deftest gams-mode-test-lxi-user-keys-kept ()
  "The LXI modes keep the keys changed or removed by the user."
  ;; Keys that `special-mode-map' does not bind, so that a removed key
  ;; is not found in the parent keymap.
  (dolist (spec '((gams-lxi-mode gams-lxi-mode-map ("n" "p" "\C-m" "o" "r"))
                  (gams-lxi-view-mode gams-lxi-view-mode-map ("i" "d" "f" "j"))))
    (dolist (key (nth 2 spec))
      (dolist (command '(ignore nil))
        (cl-progv (list (nth 1 spec))
            (list (copy-keymap (symbol-value (nth 1 spec))))
          (define-key (symbol-value (nth 1 spec)) key command)
          (dotimes (_ 2)
            (with-temp-buffer
              (funcall (nth 0 spec))
              (should (equal (list (nth 0 spec) key
                                   (lookup-key (symbol-value (nth 1 spec)) key))
                             (list (nth 0 spec) key command))))))))))

;;; Keys in `gams-template-edit-mode-map' changed by the user.

(ert-deftest gams-mode-test-template-edit-keys-set-at-load ()
  "The default keys of TEMPLATE-EDIT mode are set when gams-mode.el is loaded."
  (dolist (elt '(("\C-c\C-s" . gams-temp-edit-save-and-exit)
                 ("\C-x\C-s" . gams-temp-edit-save)
                 ("\C-xk" . gams-temp-edit-quit)
                 ("\C-xh" . gams-temp-edit-help)
                 ("\C-c\C-p" . gams-edit-temp-show-gms)))
    (should (eq (lookup-key gams-template-edit-mode-map (car elt)) (cdr elt)))))

(ert-deftest gams-mode-test-template-edit-user-keys-kept ()
  "`gams-template-edit-mode' keeps the keys changed or removed by the user."
  ;; Keys that `prog-mode-map' does not bind, so that a removed key is
  ;; not found in the parent keymap.
  (dolist (key '("\C-c\C-s" "\C-xk" "\C-xh" "\C-c\C-p"))
    (dolist (command '(ignore nil))
      (cl-progv '(gams-template-edit-mode-map)
          (list (copy-keymap gams-template-edit-mode-map))
        (define-key gams-template-edit-mode-map key command)
        (dotimes (_ 2)
          (with-temp-buffer
            (gams-template-edit-mode)
            (should (equal (list key (lookup-key gams-template-edit-mode-map key))
                           (list key command)))))))))

(ert-deftest gams-mode-test-template-edit-key-update-removed ()
  "The keys are set by the `defvar' of the keymap, not by a function."
  (should-not (fboundp 'gams-temp-edit-key-update)))

;;; The help of GAMS-LXI mode (TODO 17-7-7).

(ert-deftest gams-mode-test-lxi-help-keys ()
  "The help shows `r' and the scroll keys."
  (save-window-excursion
    (gams-lxi-help)
    (with-current-buffer "*LXI-HELP*"
      (unwind-protect
          (progn
            (should (string-match-p "^r +Update the buffer" (buffer-string)))
            (should (string-match-p "^d/f +Scroll" (buffer-string)))
            (should (string-match-p "^D/F +Scroll" (buffer-string))))
        (kill-buffer "*LXI-HELP*")))))

;;; Items below the first line of a display output in GAMS-OUTLINE mode.

(defun gams-mode-test--ol-items (&rest lines)
  "Return the OUTLINE items of an LST buffer that consists of LINES.
Each item has the form (LINE TYPE NAME EXPL), where LINE is the line
number of the item.  Check that the serial numbers are consecutive."
  (with-temp-buffer
    (insert (mapconcat #'identity lines "\n"))
    (let ((alist (gams-ol-make-alist-lisp (current-buffer)))
          (num 0))
      (mapcar (lambda (item)
                (setq num (1+ num))
                (should (equal (car item) num))
                (cons (line-number-at-pos (nth 1 item)) (nthcdr 2 item)))
              alist))))

(ert-deftest gams-mode-test-ol-display-string-first ()
  "The items after a string in a display statement are found.
The text is a part of the LST file of outline-sample.gms.  Only the
strings were found."
  (should
   (equal
    (gams-mode-test--ol-items
     "----    275 Current transport cost:"
     "            PARAMETER vt                   =        1.300  Value of transport cost"
     ""
     "----    289 Initail values"
     "            VARIABLE wone.L                =        1.014  Nominal wage of region one"
     "            VARIABLE wtwo.L                =        0.998  Nominal wage of region two"
     "            VARIABLE omeone.L              =        0.928  Real wage of region one"
     "            VARIABLE ometwo.L              =        0.992  Real wage of region two"
     "\fGAMS 54.7.0  8b4e16d1 Nov 9, 2026           WEX-WEI x86 64bit/MS Windows"
     "A sample program for GAMS-OUTLINE mode."
     "Equation Listing    SOLVE fkv Using MCP From line 293"
     "")
    '((1 "OTH" "" "Current transport cost:")
      (2 "PAR" "vt" "=        1.300  Value of transport cost")
      (4 "OTH" "" "Initail values")
      (5 "VRI" "wone.L" "=        1.014  Nominal wage of region one")
      (6 "VRI" "wtwo.L" "=        0.998  Nominal wage of region two")
      (7 "VRI" "omeone.L" "=        0.928  Real wage of region one")
      (8 "VRI" "ometwo.L" "=        0.992  Real wage of region two")
      (11 "INF" "Equation Listing" "SOLVE fkv Using MCP From line 293")))))

(ert-deftest gams-mode-test-ol-display-mixed-types ()
  "Items of different types in one display statement are found."
  (should
   (equal
    (gams-mode-test--ol-items
     "----     10 PARAMETER a  =  1.000  Par a"
     "            VARIABLE x.L  =  2.000  Var x"
     "            EQUATION e.M  =  3.000  Equ e"
     "            PARAMETER b  =  4.000  Par b"
     ""
     "----     11 VARIABLE y.L  =  5.000  Var y"
     "            PARAMETER c  =  6.000  Par c"
     "")
    '((1 "PAR" "a" "=  1.000  Par a")
      (2 "VRI" "x.L" "=  2.000  Var x")
      (3 "VRI" "e.M" "=  3.000  Equ e")
      (4 "PAR" "b" "=  4.000  Par b")
      (6 "VRI" "y.L" "=  5.000  Var y")
      (7 "PAR" "c" "=  6.000  Par c")))))

(ert-deftest gams-mode-test-ol-display-special-comment ()
  "The items after a special comment in a display statement are found."
  (let ((gams-special-comment-symbol "@"))
    (should
     (equal
      (gams-mode-test--ol-items
       "----     10 @ Comment"
       "            PARAMETER a  =  1.000  Par a"
       "")
      '((1 "COM" "Comment" nil)
        (2 "PAR" "a" "=  1.000  Par a"))))))

(ert-deftest gams-mode-test-ol-display-strings-not-items ()
  "The second and later strings in a display statement are not items.
A string that begins with the name of a type in lower case is not
mistaken for an item, and the items after the strings are found."
  (should
   (equal
    (gams-mode-test--ol-items
     "----     10 First string"
     "            parameter values are as follows"
     "            VARIABLE x.L  =  2.000  Var x"
     "")
    '((1 "OTH" "" "First string")
      (3 "VRI" "x.L" "=  2.000  Var x")))))

(ert-deftest gams-mode-test-ol-display-region ()
  "Only the lines that belong to the display output are searched."
  ;; After an empty line.
  (should
   (equal
    (gams-mode-test--ol-items
     "----     10 First string" ""
     "            VARIABLE x.L  =  2.000  Var x" "")
    '((1 "OTH" "" "First string"))))
  ;; The next "----" without an empty line is not skipped.
  (should
   (equal
    (gams-mode-test--ol-items
     "----     10 First string"
     "----     11 Second string"
     "            VARIABLE x.L  =  2.000  Var x" "")
    '((1 "OTH" "" "First string")
      (2 "OTH" "" "Second string")
      (3 "VRI" "x.L" "=  2.000  Var x"))))
  ;; The output at the end of the buffer, without an empty line.
  (should
   (equal
    (gams-mode-test--ol-items
     "----     10 First string"
     "            VARIABLE x.L  =  2.000  Var x")
    '((1 "OTH" "" "First string")
      (2 "VRI" "x.L" "=  2.000  Var x"))))
  ;; The solution listing has no line number after "----".
  (should
   (equal
    (mapcar #'cadr
            (gams-mode-test--ol-items
             "---- VAR x  Var x"
             "            VARIABLE y.L  =  2.000  Var y" ""))
    '("VAR"))))

;;; Error lines quoted in the program text of the LST file.

(defconst gams-mode-test--quoted-error-lst
  (concat "GAMS test\n\n"
          "       The LST file shows a message such as\n"
          "        \n"
          "           105  Error is here.\n"
          "          ****                  $140 $36\n"
          "          **** 140  Unknown symbol\n"
          "   4  $include sub.gms\n")
  "Beginning of an LST file with a comment that quotes an error line.")

(ert-deftest gams-mode-test-lst-jump-to-error-quoted-error ()
  "`gams-lst-jump-to-error' skips an error line quoted in a comment."
  (with-temp-buffer
    (insert gams-mode-test--quoted-error-lst
            "   8  -n = - m;\n"
            "****  $409\n")
    (goto-char (point-min))
    (should (equal (gams-lst-jump-to-error) "409"))
    (should (looking-at-p "\\$409$"))
    (should (= (line-beginning-position) (- (point) 6)))))

(ert-deftest gams-mode-test-lst-jump-to-error-only-quoted-error ()
  "`gams-lst-jump-to-error' returns nil if the only error line is quoted."
  (with-temp-buffer
    (insert gams-mode-test--quoted-error-lst)
    (goto-char 5)
    (should-not (gams-lst-jump-to-error))
    (should (= (point) 5))))

(ert-deftest gams-mode-test-lst-jump-to-error-file-nested-include ()
  "Jump to an error in a nested include file in spite of a quoted error."
  (let* ((main (gams-mode-test--file "nest-main.gms" "$include nest-1.gms\n"))
         (inc-1 (gams-mode-test--file "nest-1.gms" "$include nest-2.gms\n"))
         (inc-2 (gams-mode-test--file "nest-2.gms"
                                      "parameter m, n;\nm = 10;\n-n = - m;\n")))
    (unwind-protect
        (gams-mode-test--with-lst "nest-main.lst"
            (concat gams-mode-test--quoted-error-lst
                    "   6  parameter m, n;\n"
                    "   7  m = 10;\n"
                    "   8  -n = - m;\n"
                    "****  $409\n"
                    "**** LINE      3 INCLUDE     " inc-2 "\n"
                    "**** LINE      1 INCLUDE     " inc-1 "\n"
                    "**** LINE      1 INPUT       " main "\n"
                    "**** 409  Unrecognizable item\n"
                    "\n**** FILE SUMMARY\n\n"
                    "Input      " main "\n")
          (save-window-excursion
            (switch-to-buffer lst-buf)
            (gams-lst-jump-to-error-file)
            (should (eq (current-buffer) (find-buffer-visiting inc-2)))
            (should (= (line-number-at-pos) 3))))
      (dolist (file (list main inc-1 inc-2))
        (let ((buf (find-buffer-visiting file)))
          (when buf (kill-buffer buf)))))))

;;; Jump to the place of an execution error in an include file.

(defun gams-mode-test--file-summary (inclvl &rest rows)
  "Return an Include File Summary made of ROWS.
Each row is a list (GLOBAL TYPE PARENT LOCAL FILENAME LEVEL).  LEVEL
is the nesting level, which is 0 if omitted.  If INCLVL is non-nil,
add the INCLVL column as GAMS 53 and later do.  Otherwise, add dots
before the file name as older versions do."
  (let ((seq 0))
    (concat
     "GAMS test\nInclude File Summary\n\n\n"
     "   SEQ   GLOBAL TYPE      PARENT   LOCAL"
     (if inclvl "  INCLVL" "") "  FILENAME\n\n"
     (mapconcat
      (lambda (row)
        (setq seq (1+ seq))
        (format "%6d %8d %-10s %5d %7d%s  %s\n"
                seq (nth 0 row) (nth 1 row) (nth 2 row) (nth 3 row)
                (if inclvl (format "%8d" (or (nth 5 row) 0)) "")
                (concat (unless inclvl (make-string (or (nth 5 row) 0) ?.))
                        (nth 4 row))))
      rows "")
     "\n\nCOMPILATION TIME     =        0.000 SECONDS\n")))

(defmacro gams-mode-test--with-include-files (files &rest body)
  "Write FILES, an alist of names and contents, and run BODY.
The buffers that visit the files are killed afterwards."
  (declare (indent 1))
  `(let ((names (mapcar (lambda (ele)
                          (gams-mode-test--file (car ele) (cdr ele)))
                        ,files)))
     (unwind-protect
         (progn ,@body)
       (dolist (name names)
         (let ((buf (find-buffer-visiting name)))
           (when buf (kill-buffer buf)))))))

(defun gams-mode-test--jump-from (lst-buf regexp &optional via-line)
  "Call `gams-lst-jump-to-source' on the line REGEXP of LST-BUF.
If VIA-LINE is non-nil, call `gams-lst-jump-to-line' first.  Return
a list of the file name, the line number, and the last message."
  (let (mess)
    (save-window-excursion
      (switch-to-buffer lst-buf)
      (goto-char (point-min))
      (re-search-forward regexp)
      (cl-letf (((symbol-function 'message)
                 (lambda (fmt &rest args)
                   (setq mess (and fmt (apply #'format fmt args))))))
        (when via-line (gams-lst-jump-to-line))
        (setq mess nil)
        (gams-lst-jump-to-source))
      (list (file-name-nondirectory (buffer-file-name))
            (line-number-at-pos) mess))))

(defconst gams-mode-test--exec-files
  '(("exec-main.gms" . "parameter z; z = 0;\n$include exec-1.gms\na = 5/z;\n")
    ("exec-1.gms" . "b = 1/z;\n$include exec-2.gms\nb = 2/z;\n")
    ("exec-2.gms" . "* comment\nm = 3/z;"))
  "A main file and two nested include files.")

(ert-deftest gams-mode-test-lst-create-file-list-inclvl ()
  "The INCLVL column is not included in the file name."
  (dolist (inclvl '(nil t))
    (with-temp-buffer
      (insert (gams-mode-test--file-summary
               inclvl '(1 "INPUT" 0 0 "c:\\w\\a.gms")
               '(7 "INCLUDE" 1 7 "c:\\w\\1 b.gms" 1)
               '(9 "BATINCLUDE" 2 2 "c:\\w\\c.gms" 2)
               '(15 "CALL" 1 8 "echo 1")))
      (should (equal (gams-lst-create-file-list)
                     '(("1" "1" "INPUT" "0" "0" "c:\\w\\a.gms" "0")
                       ("2" "7" "INCLUDE" "1" "7" "c:\\w\\1 b.gms" "1")
                       ("3" "9" "BATINCLUDE" "2" "2" "c:\\w\\c.gms" "2")
                       ("4" "15" "CALL" "1" "8" "echo 1" "0")))))))

(ert-deftest gams-mode-test-lst-create-file-list-continued-name ()
  "File names that continue on the next line are joined."
  (dolist (ele '(("" "" "") ("  INCLVL" "       1" "        ")))
    (with-temp-buffer
      (insert "Include File Summary\n\n"
              "   SEQ   GLOBAL TYPE      PARENT   LOCAL" (nth 0 ele) "  FILENAME\n\n"
              "     1        1 INPUT          0       0"
              (if (equal (nth 0 ele) "") "" "       0") "  c:\\w\\a.gms\n"
              "     2        7 INCLUDE        1       7" (nth 1 ele)
              (if (equal (nth 0 ele) "") "  ." "  ") "c:\\w\\lo\n"
              (make-string 42 ?\s) (nth 2 ele)
              (if (equal (nth 0 ele) "") " " "") "ng.gms\n\n")
      (should (equal (nth 1 (gams-lst-create-file-list))
                     '("2" "7" "INCLUDE" "1" "7" "c:\\w\\long.gms" "1"))))))

(ert-deftest gams-mode-test-lst-file-summary ()
  "Show the same summary for old and new versions of GAMS."
  (gams-mode-test--with-include-files
      '(("sum-main.gms" . "$include sum-1.gms\n") ("sum-1.gms" . "set i;\n"))
    (let (texts)
      (dolist (inclvl '(nil t))
        (gams-mode-test--with-lst "sum-main.lst"
            (gams-mode-test--file-summary
             inclvl (list 1 "INPUT" 0 0 (nth 0 names))
             (list 1 "INCLUDE" 1 1 (nth 1 names) 1))
          (save-window-excursion
            (switch-to-buffer lst-buf)
            ;; The summary buffer of the previous LST file is updated.
            (with-current-buffer (get-buffer-create
                                  "*Include File Summary of sum-main.lst*")
              (let ((inhibit-read-only t))
                (insert "old")))
            (gams-lst-file-summary)
            (should (eq major-mode 'gams-ifs-mode))
            (push (buffer-string) texts)
            (goto-char (point-min))
            (re-search-forward "INCLUDE[ \t].* 1  .*sum-1\\.gms$")
            (gams-ifs-open-file)
            (should (equal (file-name-nondirectory (buffer-file-name))
                           "sum-1.gms")))))
      (kill-buffer "*Include File Summary of sum-main.lst*")
      (should-not (string-match-p "old" (car texts)))
      (should (equal (nth 0 texts) (nth 1 texts))))))

(ert-deftest gams-mode-test-lst-create-file-list-truncated ()
  "A summary that ends at the end of the buffer does not cause a loop."
  (with-temp-buffer
    (insert "Include File Summary\n\n"
            "   SEQ   GLOBAL TYPE      PARENT   LOCAL  FILENAME\n\n"
            "     1        1 INPUT          0       0  c:\\w\\a.gms\n"
            "     2        7 INCLUDE        1       7  c:\\w\\b.gms\n")
    ;; Signal an error instead of looping forever.
    (let ((count 0)
          (func (symbol-function 'gams-buffer-substring)))
      (cl-letf (((symbol-function 'gams-buffer-substring)
                 (lambda (&rest args)
                   (when (> (setq count (1+ count)) 100)
                     (error "Infinite loop"))
                   (apply func args))))
        (should (equal (gams-lst-create-file-list)
                       '(("1" "1" "INPUT" "0" "0" "c:\\w\\a.gms" "0")
                         ("2" "7" "INCLUDE" "1" "7" "c:\\w\\b.gms" "0"))))))))

(ert-deftest gams-mode-test-lst-jump-to-include-file ()
  "Jump to execution errors in the main file and nested include files."
  (gams-mode-test--with-include-files gams-mode-test--exec-files
    (dolist (inclvl '(nil t))
      (gams-mode-test--with-lst "exec-main.lst"
          (concat "GAMS test\nC o m p i l a t i o n\n\n"
                  "   1  parameter z; z = 0;\n"
                  "INCLUDE    " (nth 1 names) "\n"
                  "   3  b = 1/z;\n"
                  "INCLUDE    " (nth 2 names) "\n"
                  "   5  * comment\n   6  m = 3/z;\n"
                  "   7  b = 2/z;\n   8  a = 5/z;\n"
                  (gams-mode-test--file-summary
                   inclvl
                   (list 1 "INPUT" 0 0 (nth 0 names))
                   (list 2 "INCLUDE" 1 2 (nth 1 names))
                   (list 4 "INCLUDE" 2 2 (nth 2 names)))
                  "E x e c u t i o n\n\n"
                  (mapconcat
                   (lambda (n)
                     (format "**** Exec Error at line %d: division by zero (0)\n"
                             n))
                   '(3 6 7 8) ""))
        (dolist (ele '((3 "exec-1.gms" 1) (6 "exec-2.gms" 2)
                       (7 "exec-1.gms" 3) (8 "exec-main.gms" 3)))
          (let ((regexp (format "Error at line %d:" (car ele)))
                (result (append (cdr ele) '(nil))))
            ;; From the error line, and from the echo print.
            (should (equal (gams-mode-test--jump-from lst-buf regexp) result))
            (should (equal (gams-mode-test--jump-from lst-buf regexp t)
                           result))))))))

(ert-deftest gams-mode-test-lst-jump-to-include-file-skipped-lines ()
  "Lines that GAMS skipped or did not print are handled."
  (gams-mode-test--with-include-files
      '(("skip-main.gms" . "z = 0;\n$include skip-1.gms\na = 9/z;\n")
        ("skip-1.gms" . "$ifthen set x\na = 1;\na = 2;\n$endif\na = 3/z;\na = 4/z;\n"))
    (gams-mode-test--with-lst "skip-main.lst"
        (concat "GAMS test\n\n   1  z = 0;\n"
                ;; Lines 2 and 3 of the include file have no number.
                "   5  a = 3/z;\n   7  a = 9/z;\n"
                (gams-mode-test--file-summary
                 t (list 1 "INPUT" 0 0 (nth 0 names))
                 (list 2 "INCLUDE" 1 2 (nth 1 names)))
                "**** Exec Error at line 5: division by zero (0)\n"
                "**** Exec Error at line 6: division by zero (0)\n"
                "**** Exec Error at line 7: division by zero (0)\n")
      (should (equal (gams-mode-test--jump-from lst-buf "at line 5:")
                     '("skip-1.gms" 5 nil)))
      (should (equal (gams-mode-test--jump-from lst-buf "at line 7:")
                     '("skip-main.gms" 3 nil)))
      ;; Line 6 is not in the echo print.  The place is only estimated.
      (let ((result (gams-mode-test--jump-from lst-buf "at line 6:")))
        (should (equal (car result) "skip-1.gms"))
        (should (string-match-p "could not be checked" (nth 2 result)))))))

(ert-deftest gams-mode-test-lst-file-candidates-other-types ()
  "CALL and EXIT in the summary show the line number in the parent."
  (gams-mode-test--with-include-files
      '(("type-main.gms" . "1\n2\n3\n4\n5\n6\n7\n8\n")
        ("type-bat.gms" . "x\n$exit\nx\nx\n"))
    (let ((file-list
           (list (list "1" "1" "INPUT" "0" "0" (nth 0 names))
                 (list "2" "4" "CALL" "1" "3" "echo hi")
                 (list "3" "6" "BATINCLUDE" "1" "5" (nth 1 names))
                 (list "4" "8" "EXIT" "3" "2" (nth 1 names)))))
      (dolist (ele '((5 "type-main.gms" 4) (7 "type-bat.gms" 1)
                     (9 "type-main.gms" 6)))
        (let ((place (gams--lst-locate-program-line (car ele) nil file-list)))
          (should (equal (list (file-name-nondirectory (nth 0 place))
                               (nth 1 place))
                         (cdr ele))))))))

(ert-deftest gams-mode-test-lst-jump-to-include-file-missing ()
  "If the include file does not exist, stay in the LST buffer."
  (gams-mode-test--with-include-files '(("miss-main.gms" . "$include x.gms\n"))
    (gams-mode-test--with-lst "miss-main.lst"
        (concat "GAMS test\n\n   2  a = 3/z;\n"
                (gams-mode-test--file-summary
                 t (list 1 "INPUT" 0 0 (nth 0 names))
                 (list 1 "INCLUDE" 1 1 (gams-mode-test--file "miss-x.gms")))
                "**** Exec Error at line 2: division by zero (0)\n")
      (let ((result (gams-mode-test--jump-from lst-buf "at line 2:")))
        (should (equal (car result) "miss-main.lst"))
        (should (string-match-p "does not exist" (nth 2 result)))))))

(ert-deftest gams-mode-test-lst-jump-to-source-no-summary ()
  "Without the Include File Summary, search the input file."
  (gams-mode-test--with-include-files
      '(("nosum.gms" . "z = 0;\n$offlisting\na = 1/z;\n$onlisting\na = 2/z;\n"))
    (gams-mode-test--with-lst "nosum.lst"
        (concat "GAMS test\n\n   1  z = 0;\n   5  a = 2/z;\n\n"
                "COMPILATION TIME     =        0.000 SECONDS\n"
                "**** Exec Error at line 3: division by zero (0)\n"
                "**** Exec Error at line 5: division by zero (0)\n"
                "\n**** FILE SUMMARY\n\nInput      " (car names) "\n")
      (should (equal (gams-mode-test--jump-from lst-buf "at line 5:" t)
                     '("nosum.gms" 5 nil)))
      (should (equal (gams-mode-test--jump-from lst-buf "at line 5:")
                     '("nosum.gms" 5 nil)))
      ;; Line 3 is not in the echo print.
      (should (equal (butlast (gams-mode-test--jump-from
                               lst-buf "at line 3:"))
                     '("nosum.gms" 3)))))
  ;; Lines 3 and 4 have no line number, because GAMS skipped them.
  (gams-mode-test--with-include-files
      '(("nosum-2.gms" . "z = 0;\n$ifthen set x\na = 1;\na = 2;\n$endif\na = 3/z;\n"))
    (gams-mode-test--with-lst "nosum-2.lst"
        (concat "GAMS test\n\n   1  z = 0;\n   4  a = 3/z;\n\n"
                "COMPILATION TIME     =        0.000 SECONDS\n"
                "**** Exec Error at line 4: division by zero (0)\n"
                "\n**** FILE SUMMARY\n\nInput      " (car names) "\n")
      (should (equal (gams-mode-test--jump-from lst-buf "at line 4:" t)
                     '("nosum-2.gms" 6 nil))))))

(ert-deftest gams-mode-test-lst-jump-to-line-exact-number ()
  "`gams-lst-jump-to-line' finds only the line with the same number."
  (with-temp-buffer
    (insert "GAMS test\n\n"
            "           105  quoted in a comment\n"
            "1050  a = 0;\n 105  a = 1/z;\n\n"
            "COMPILATION TIME     =        0.000 SECONDS\n"
            "   7  not a program line\n"
            "**** Exec Error at line 105: division by zero (0)\n"
            "**** Exec Error at line 7: division by zero (0)\n")
    (goto-char (point-min))
    (search-forward "at line 105")
    (gams-lst-jump-to-line)
    (should (looking-at-p " 105  a = 1/z;"))
    ;; Do not move if the line is not in the echo print.
    (search-forward "at line 7")
    (let ((pos (point)))
      (gams-lst-jump-to-line)
      (should (= (point) pos)))))

(ert-deftest gams-mode-test-lst-jump-to-source-old-name ()
  "The old name of `gams-lst-jump-to-source' can still be used."
  (let ((old 'gams-lst-jump-to-input-file-2))
    (should (commandp old))
    (should (eq (indirect-function old)
                (indirect-function 'gams-lst-jump-to-source)))
    (should (equal (get old 'byte-obsolete-info)
                   '(gams-lst-jump-to-source nil "8.2"))))
  (should (eq (lookup-key gams-lst-mode-map gams-lk-4)
              'gams-lst-jump-to-source)))

;;; Jump to the master file.

(defun gams-mode-test--jump-to-master (file)
  "Visit FILE and call `gams-jump-to-master-file'.
Return a list of the name of the current file and the last message."
  (let (mess)
    (save-window-excursion
      (find-file file)
      (cl-letf (((symbol-function 'message)
                 (lambda (fmt &rest args)
                   (setq mess (and fmt (apply #'format fmt args))))))
        (gams-jump-to-master-file))
      (list (file-name-nondirectory (buffer-file-name)) mess))))

(ert-deftest gams-mode-test-jump-to-master-file ()
  "Jump to the file specified by `gams-master-file:'."
  (make-directory (gams-mode-test--file "master-sub") t)
  (gams-mode-test--with-include-files
      '(("master-main.gms" . "set i;\n$include master-sub/inc-1.gms\nset j;\n")
        ("master-sub/inc-1.gms" . "$title x\n* gams-master-file: ../master-main.gms  \nset k;\n")
        ("master-inc-2.gms" . "* gams-master-file: \"master-main.gms\"\nset k;\n"))
    ;; The master file is not visited yet.
    (should (equal (car (gams-mode-test--jump-to-master (nth 1 names)))
                   "master-main.gms"))
    ;; The point is kept if the master file is already visited.
    (with-current-buffer (find-buffer-visiting (nth 0 names))
      (goto-char (point-max)))
    ;; Do not use the point that the window remembers.
    (let ((switch-to-buffer-preserve-window-point nil))
      (should (equal (gams-mode-test--jump-to-master (nth 2 names))
                     '("master-main.gms" nil))))
    (with-current-buffer (find-buffer-visiting (nth 0 names))
      (should (eobp)))
    ;; The comment line is found in a narrowed buffer, too.
    (with-current-buffer (find-buffer-visiting (nth 2 names))
      (goto-char (point-max))
      (narrow-to-region (line-beginning-position 0) (point-max)))
    (should (equal (car (gams-mode-test--jump-to-master (nth 2 names)))
                   "master-main.gms"))))

(ert-deftest gams-mode-test-jump-to-master-file-not-available ()
  "Stay in the buffer if there is no master file to jump to."
  (gams-mode-test--with-include-files
      '(("master-none.gms" . "set i;\n")
        ("master-self.gms" . "* gams-master-file: master-self.gms\nset i;\n")
        ("master-missing.gms" . "* gams-master-file: no-such.gms\nset i;\n"))
    (dolist (ele '((0 "master-none.gms" "No other master file")
                   (1 "master-self.gms" "No other master file")
                   (2 "master-missing.gms" "does not exist")))
      (let ((result (gams-mode-test--jump-to-master (nth (car ele) names))))
        (should (equal (car result) (nth 1 ele)))
        (should (string-match-p (nth 2 ele) (nth 1 result))))))
  ;; A buffer that does not visit a file.
  (gams-mode-test--with-gms "set i;\n"
    (let ((buf (current-buffer)))
      (gams-jump-to-master-file)
      (should (eq (current-buffer) buf)))))

(ert-deftest gams-mode-test-jump-to-master-file-key ()
  "`gams-jump-to-master-file' is bound to C-c C-u."
  (should (eq (lookup-key gams-mode-map (kbd "C-c C-u"))
              'gams-jump-to-master-file)))

(provide 'gams-mode-test)

;;; gams-mode-test.el ends here
