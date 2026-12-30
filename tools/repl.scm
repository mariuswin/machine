;;; repl.scm: talk to a running part of the machine in Scheme.
;;; `schemium repl PART` starts it; see usage below.
;;;
;;; Every part evaluates in its own process, so a definition stays there
;;; until the part ends. This program only carries text: it sends one form
;;; that evaluates what you wrote and returns what to show.
;;;
;;;   gliver    Gliver's own REPL socket. config/gliver/init.scm lends it
;;;             repl-in-main-loop, so that an expression runs between two
;;;             events and not beside them in another thread.
;;;   page      page's socket (page/repl.scm there), in its main loop.
;;;   services  your Shepherd, through `herd eval root`.
;;;   hubert    `hubert --repl`, which has all this itself.
;;;
;;; The machine's own Shepherd (PID 1, root) is left out on purpose:
;;; `sudo herd eval root EXPRESSION` when you mean it.

(use-modules (ice-9 match)
             (ice-9 popen)
             (ice-9 rdelim)
             (ice-9 textual-ports)
             (srfi srfi-1))

(define (fail fmt . args)
  (apply format (current-error-port) (string-append "schemium repl: " fmt "~%") args)
  (exit 1))

;;; ----- the form a part evaluates -------------------------------------------

(define (evaluation text module uses wrap limit)
  "A form that evaluates TEXT in MODULE (made, with USES, if it is not
there) and returns what to show. WRAP names a procedure that runs a thunk
where it is safe to; #f calls it at once. LIMIT is the seconds of computing
after which an expression is stopped (it holds up the part's event loop),
#f for none."
  `(let* ((text ,text)
          (module (or (resolve-module ',module #f #:ensure #f)
                      (let ((m (resolve-module ',module #f #:ensure #t)))
                        (beautify-user-module! m)
                        (for-each (lambda (name)
                                    (module-use! m (resolve-interface name)))
                                  ',uses)
                        m)))
          (value-of (lambda (name)
                      (let ((v (module-variable module name)))
                        (and v (variable-bound? v) (variable-ref v)))))
          (fresh-line (lambda (port)
                        (unless (zero? (port-column port)) (newline port))))
          (show (lambda (v)
                  (unless (unspecified? v)
                    (fresh-line (current-output-port))
                    ((@ (ice-9 pretty-print) pretty-print) v))))
          ;; ,doc and ,source take a name, ,apropos a part of one.
          (help
           (lambda (command arg)
             (cond
              ((not arg) (display ,help-text))
              ((string=? command ",apropos")
               (save-module-excursion
                (lambda ()
                  (set-current-module module)
                  (let ((names (sort (map symbol->string
                                          ((@ (ice-9 session) apropos-internal)
                                           ((@ (ice-9 regex) regexp-quote) arg)))
                                     string<?)))
                    (if (null? names)
                        (display "Nothing found\n")
                        (for-each (lambda (n) (display n) (newline)) names))))))
              (else
               (let ((v (value-of (string->symbol arg))))
                 (cond
                  ((not v) (format #t "Nothing is called ~a~%" arg))
                  ((string=? command ",doc")
                   (display (or (and (procedure? v)
                                     (or (procedure-documentation v)
                                         (object->string v)))
                                (object->string v)))
                   (newline))
                  ((string=? command ",source")
                   (let* ((s (and (procedure? v)
                                  ((@ (system vm program) program?) v)
                                  ((@ (system vm program) program-source) v 0)))
                          ;; Code that is not compiled, such as what you
                          ;; typed, seems to come from the evaluator.
                          (file (and s (cadr s)
                                     (not (string-suffix? "ice-9/eval.scm" (cadr s)))
                                     (cadr s)))
                          (path (and file
                                     (if (string-prefix? "/" file)
                                         file
                                         (or (search-path %load-path file) file)))))
                     (if path
                         (format #t "source ~s ~s~%" path (caddr s))
                         (format #t "No source is known for ~a~%" arg))))
                  (else (display ,help-text))))))))
          (run
           (lambda ()
             (let ((words (string-tokenize text)))
               (if (and (pair? words) (string-prefix? "," (car words)))
                   (help (car words) (and (pair? (cdr words)) (cadr words)))
                   (let ((in (open-input-string text)))
                     (save-module-excursion
                      (lambda ()
                        (set-current-module module)
                        (let loop ()
                          (let ((x (read in)))
                            (unless (eof-object? x)
                              ;; Not eval: it is written in C, and what C
                              ;; calls cannot wait. Starting a service does,
                              ;; and Shepherd hangs when it cannot.
                              (call-with-values (lambda () (primitive-eval x))
                                (lambda vs (for-each show vs)))
                              (loop))))
                        (fresh-line (current-output-port)))))))))
          (answer
           (lambda ()
             (call-with-output-string
              (lambda (port)
                (with-exception-handler
                 (lambda (e)
                   (fresh-line port)
                   (print-exception port #f (exception-kind e) (exception-args e)))
                 (lambda ()
                   (parameterize ((current-output-port port)
                                  (current-error-port port)
                                  (current-warning-port port))
                     ,(if limit
                          `((@ (ice-9 sandbox) call-with-time-limit) ,limit run
                            (lambda ()
                              (fresh-line port)
                              (display ,(format #f "Stopped after ~a seconds\n" limit) port)))
                          '(run))))
                 #:unwind? #t))))))
     (let* ((name ',wrap)
            (v (and name (module-variable (resolve-module '(guile-user)) name))))
       (if v ((variable-ref v) answer) (answer)))))

(define help-text
  ",doc NAME      describe a procedure or value
,source NAME   show how a procedure is defined
,apropos TEXT  names with TEXT in them
,q             leave
Anything else is evaluated in the running program.\n")

;;; ----- ways in --------------------------------------------------------------

(define (env name default)
  (let ((v (getenv name))) (if (and v (not (string-null? v))) v default)))

(define (home-path . parts) (string-concatenate (cons (getenv "HOME") parts)))

(define start-mark "\x02schemium\x02")
(define end-mark "\x03schemium\x03")

(define (ask-socket part path form)
  "Send FORM to the Guile REPL listening at PATH; the string it returns."
  (let ((sock (socket AF_UNIX SOCK_STREAM 0)))
    (catch 'system-error
      (lambda () (connect sock AF_UNIX path))
      (lambda _ (fail "~a is not running (nothing answers at ~a)" part path)))
    (set-port-encoding! sock "UTF-8")
    ;; The marks are put together there, so that an echo of this line is
    ;; not taken for the answer.
    (write `(let ((answer ,form))
              (display (string-append "\x02" "schemium" "\x02" answer
                                      "\x03" "schemium" "\x03"))
              (force-output))
           sock)
    (newline sock)
    (force-output sock)
    (let ((text (read-until sock end-mark)))
      (close-port sock)
      (let ((from (and text (string-contains text start-mark))))
        (if from
            (substring text (+ from (string-length start-mark)))
            (fail "~a ended the connection" part))))))

(define (read-until port mark)
  "What PORT says before MARK, or #f if it ends without it."
  (let* ((last (string-ref mark (- (string-length mark) 1)))
         (out (open-output-string)))
    (let loop ()
      (let ((c (read-char port)))
        (cond ((eof-object? c) #f)
              (else
               (write-char c out)
               (if (and (char=? c last)
                        (string-suffix? mark (get-output-string out)))
                   (let ((s (get-output-string out)))
                     (substring s 0 (- (string-length s) (string-length mark))))
                   (loop))))))))

(define (gliver-socket)
  ;; As *gliver-runtime-dir* in Gliver's core/config.scm.
  (let ((base (string-append (env "XDG_STATE_HOME" (home-path "/.local/state")) "/gliver"))
        (display (getenv "WAYLAND_DISPLAY")))
    (or (getenv "GLIVER_REPL_SOCKET")
        (string-append base
                       (if (and display (not (string=? display "wayland-1")))
                           (string-append "/" display)
                           "")
                       "/repl.sock"))))

(define (page-socket)
  (string-append (env "XDG_RUNTIME_DIR" "/tmp") "/page/"
                 (env "PAGE_PROFILE" "default") ".sock"))

(define (ask-shepherd form)
  "FORM's string from the user's Shepherd."
  (let* ((port (catch 'system-error
                 (lambda ()
                   (open-pipe* OPEN_READ "herd" "eval" "root" (object->string form)))
                 (lambda _ (fail "there is no herd here"))))
         (_ (set-port-encoding! port "UTF-8"))
         ;; herd repeats the expression first; the value is the last line.
         (lines (remove string-null? (string-split (get-string-all port) #\newline)))
         (status (close-pipe port)))
    (if (and (eqv? 0 (status:exit-val status)) (pair? lines))
        (let ((v (false-if-exception (call-with-input-string (last lines) read))))
          (if (string? v) v (fail "herd said: ~a" (last lines))))
        (fail "your Shepherd did not answer"))))

(define (ask part text)
  (match part
    ("gliver"
     (ask-socket "Gliver" (gliver-socket)
                 (evaluation text '(guile-user) '() 'repl-in-main-loop 10)))
    ("page"
     (ask-socket "page" (page-socket)
                 (evaluation text '(page browser) '() #f 10)))
    ("services"
     (ask-shepherd
      (evaluation text '(schemium repl) '((shepherd service) (shepherd support)) #f #f)))))

;;; ----- showing source -------------------------------------------------------

(define (definition file line)
  "The top-level form in FILE that LINE (0-based) is in, or #f."
  (false-if-exception
   (let* ((lines (list->vector
                  (string-split (call-with-input-file file get-string-all
                                                      #:encoding "UTF-8")
                                #\newline)))
          (start (let up ((n (min line (- (vector-length lines) 1))))
                   (if (or (zero? n) (string-prefix? "(" (vector-ref lines n)))
                       n
                       (up (- n 1)))))
          (text (string-join (list-tail (vector->list lines) start) "\n"))
          (port (open-input-string text)))
     (read port)
     (substring text 0 (ftell port)))))

(define (with-source answer)
  ;; `source FILE LINE` from a part becomes the text of the definition.
  (match (and (string-prefix? "source \"" answer)
              (false-if-exception
               (call-with-input-string (string-append "(" answer ")") read)))
    (('source file line)
     (string-append ";; " file ":" (number->string (+ line 1)) "\n"
                    (let ((d (definition file line)))
                      (if d (string-append d "\n") ""))))
    (_ answer)))

(define (answer-to part text) (with-source (ask part text)))

;;; ----- a terminal -----------------------------------------------------------

(define (complete? text)
  "Whether TEXT is whole: every expression in it ends."
  (or (string-prefix? "," (string-trim text))
      (let ((port (open-input-string text)))
        (catch #t
          (lambda ()
            (let loop () (if (eof-object? (read port)) #t (loop))))
          ;; Broken in another way than by ending early: let the part say so.
          (lambda _ (not (eof-object? (peek-char port))))))))

(define (talk part prompt)
  (let loop ((pending ""))
    (when (and prompt (string-null? pending))
      (display prompt) (force-output))
    (let ((line (read-line)))
      (cond
       ((eof-object? line)
        (unless (string-null? (string-trim-both pending))
          (display (answer-to part pending)))
        (when prompt (newline)))
       ((member (string-trim-both line) '(",q" ",quit")) #t)
       (else
        (let ((text (string-append pending line "\n")))
          (cond ((string-null? (string-trim-both text)) (loop ""))
                ((complete? text)
                 (display (answer-to part text)) (force-output)
                 (loop ""))
                (else (loop text)))))))))

(define usage "Usage: schemium repl PART [EXPRESSION]

PART is hubert, gliver, page or services (your Shepherd). With an
EXPRESSION it is evaluated and the answer printed; without one you get a
prompt, or, when input is not a terminal, each expression read from it is
evaluated.
")

(define (main args)
  (setlocale LC_ALL "")
  (for-each (lambda (p) (set-port-encoding! p "UTF-8"))
            (list (current-input-port) (current-output-port) (current-error-port)))
  (match (cdr args)
    (("hubert" . rest)
     (catch 'system-error
       (lambda ()
         (match rest
           (() (execlp "hubert" "hubert" "--repl"))
           ((text)
            (let ((port (open-pipe* OPEN_WRITE "hubert" "--repl")))
              (display text port) (newline port)
              (exit (status:exit-val (close-pipe port)))))))
       (lambda _ (fail "there is no hubert here"))))
    (((and part (or "gliver" "page" "services")))
     (let ((terminal? (isatty? (current-input-port))))
       (when terminal?
         (format #t "~a, in Guile. ,help lists the few commands; Ctrl+D leaves.~%" part))
       (talk part (and terminal? (string-append part "> ")))))
    (((and part (or "gliver" "page" "services")) text)
     (display (answer-to part text)))
    (_ (display usage (current-error-port)) (exit 2))))

(main (command-line))
