;;; Hubert: ~/.config/hubert/init.scm (linked there by Guix Home; on
;;; another machine, link it to this file by hand).
;;;
;;; The look is the flavour of (my settings): paper (Hubert's own paper
;;; flavour) or a coder one (nord, catppuccin, gruvbox). Hubert is the whole
;;; screen, so the machine's status (volume, battery, clock, and a reminder
;;; when the Guix pin is old) sits in Hubert's status line instead of a bar
;;; of Gliver's, in every flavour.
;;;
;;; A private overlay adds to this file with ~/.config/hubert/private.scm
;;; (private/config/hubert/private.scm in the checkout), loaded at the end.

(use-modules (ice-9 rdelim)
             (ice-9 regex)
             (srfi srfi-1))

(define (config-file name)
  (string-append (or (getenv "XDG_CONFIG_HOME")
                     (string-append (getenv "HOME") "/.config"))
                 "/" name))

;; (my settings): on GUILE_LOAD_PATH on the machine and in the nested
;; session; elsewhere in the checkout this file is linked from. Hubert must
;; start without them.
(define settings
  (or (false-if-exception (resolve-interface '(my settings)))
      (let ((here (false-if-exception (canonicalize-path (config-file "hubert/init.scm")))))
        (and here
             (let ((checkout (dirname (dirname (dirname here)))))
               (and (file-exists? (string-append checkout "/my/settings.scm"))
                    (begin
                      (set! %load-path (append %load-path (list checkout)))
                      (false-if-exception (resolve-interface '(my settings))))))))))
(define (setting name default)
  (if settings (module-ref settings name) default))

(define-flavour (coder)
  "Like a code editor: one monospaced face, full width, markup as it is
written, in the palette of (my settings)."
  (let ((face (list (setting 'font-code "Cascadia Code") "Cascadia Mono")))
    (set-fonts! 'text face 'code face 'ui face 'size (setting 'text-size 17)))
  (set-option! 'light-theme 'light)
  (set-option! 'dark-theme 'dark)
  (set-option! 'measure #f)
  (set-option! 'auto-fill '())
  (set-option! 'render-markup '())
  (set-option! 'picker-layout 'floating)
  (set-option! 'picker-preview 'window))

(set-option! 'flavour (if (setting 'coder? #f) 'coder 'paper))
(set-option! 'status-style 'bar)
;; The pen drawing at the top of prose and folders. (A Hubert older than
;; the option starts without it.)
(let ((name (setting 'page-drawing #f)))
  (when name
    (false-if-exception
     (begin
       (set-option! 'page-drawing-in '("md" "markdown" "org" "txt" "/"))
       (set-option! 'page-drawing
                    ((module-ref settings 'schemium-file)
                     (string-append "art/" name ".png")))))))
(when (pair? (setting 'palette '()))
  (define-palette-theme schemium "The palette of (my settings)."
    (if (setting 'dark? #f) 'dark 'light)
    (setting 'palette '())))
(set-option! 'theme (setting 'theme 'paper-light))

(define-status-segment (clock)
  (strftime "%a %d %b  %H:%M" (localtime (current-time))))

;; The *repl* page (Alt+R) talks to the other parts too: `,to gliver`,
;; `,to page`, `,to services`. bin/schemium does the talking: the one on
;; PATH, or the one of the checkout this file is linked from.
(let* ((here (false-if-exception (canonicalize-path (config-file "hubert/init.scm"))))
       (beside (and here (string-append (dirname (dirname (dirname here))) "/bin/schemium")))
       (schemium (if (and (not (search-path (string-split (or (getenv "PATH") "") #\:) "schemium"))
                          beside (file-exists? beside))
                     beside
                     "schemium")))
  (set-option! 'repl-programs
               (map (lambda (part) (list part schemium "repl" part))
                    '("gliver" "page" "services"))))

;; Battery charge, e.g. "84%" (and "+" while charging); nothing without a
;; battery.
(define (battery-file name)
  (let ((dir "/sys/class/power_supply/BAT0/"))
    (and (file-exists? (string-append dir name))
         (call-with-input-file (string-append dir name)
           (lambda (port) (read-line port))))))

(define-status-segment (battery)
  (let ((capacity (battery-file "capacity")))
    (if capacity
        (string-append capacity "%"
                       (if (equal? (battery-file "status") "Charging") "+" ""))
        "")))

;; Volume of the default output, e.g. "vol 40%" or "vol muted"; nothing
;; without PipeWire or an output. A segment must not wait, so wpctl runs as
;; a child process, again whenever `pactl subscribe` reports a change of an
;; output or of the server (Gliver's volume keys, a new default), and on
;; every tick. The watcher starts again on the next tick if it ends.
(define volume-text "")
(define volume-reader 7101)
(define volume-watcher 7102)
(define volume-watching? #f)

(define (read-volume!)
  (process-start volume-reader "wpctl" "get-volume" "@DEFAULT_AUDIO_SINK@"))

(add-hook! 'process-output
  (lambda (id line)
    (cond
     ((eqv? id volume-reader)
      (let ((m (string-match "^Volume: ([0-9.]+)" line)))
        (set! volume-text
              (cond ((not m) "")
                    ((string-contains line "MUTED") "vol muted")
                    (else (string-append
                           "vol "
                           (number->string
                            (inexact->exact
                             (round (* 100 (string->number (match:substring m 1))))))
                           "%"))))))
     ((and (eqv? id volume-watcher)
           (or (string-contains line "on sink #") (string-contains line "on server")))
      (read-volume!)))))

(add-hook! 'process-exit
  (lambda (id code)
    (when (eqv? id volume-watcher)
      (set! volume-watching? #f))
    ;; A failed read (no output); a read replaced by the next one has no
    ;; exit code.
    (when (and (eqv? id volume-reader) (integer? code) (not (zero? code)))
      (set! volume-text ""))))

(define (program? name)
  (any (lambda (dir) (file-exists? (string-append dir "/" name)))
       (string-split (or (getenv "PATH") "") #\:)))

(define (watch-volume!)
  (when (program? "wpctl")
    (read-volume!)
    (when (and (not volume-watching?) (program? "pactl"))
      (set! volume-watching? #t)
      (process-start volume-watcher "pactl" "subscribe"))))

(add-hook! 'tick watch-volume!)
(watch-volume!)

(define-status-segment (volume) volume-text)

;; "Guix 45 days old" once the Guix pin in channels.scm (the copy Guix Home
;; installed, so the running machine's) is older than 30 days: time for
;; `schemium upgrade`. The date is the line `schemium update` keeps there.
(define (guix-pin-date)
  (let ((file (config-file "schemium/channels.scm")))
    (and (file-exists? file)
         (call-with-input-file file
           (lambda (port)
             (let loop ()
               (let ((line (read-line port)))
                 (cond ((eof-object? line) #f)
                       ((string-match "^;; Guix commit of ([0-9]+-[0-9]+-[0-9]+)" line)
                        => (lambda (m) (match:substring m 1)))
                       (else (loop))))))))))

(define guix-age-text "")
(define guix-age-day #f)                ; the day it was last worked out

(define-status-segment (guix-age)
  (let ((today (quotient (current-time) 86400)))
    (unless (eqv? today guix-age-day)
      (set! guix-age-day today)
      (set! guix-age-text
            (let ((date (false-if-exception (guix-pin-date))))
              (if date
                  (let ((days (quotient (- (current-time)
                                           (car (mktime (car (strptime "%Y-%m-%d" date)) "UTC")))
                                        86400)))
                    (if (> days 30)
                        (string-append "Guix " (number->string days) " days old")
                        ""))
                  ""))))
    guix-age-text))

;; The assistant (Schemer, the package schemer): Alt+A turns to its page
;; *agent* and takes the selection along; the segment shows its model and
;; costs. Its model, limit and private folders are options (see Schemer's
;; README); a private overlay sets them in private.scm.
(define agent-file
  (string-append (getenv "HOME") "/.guix-home/profile/share/schemer/hubert/agent.scm"))
(define agent? (file-exists? agent-file))
(when agent?
  (load agent-file)
  ;; What it should know about this machine: public and private files, and
  ;; how to upgrade. An older Schemer has no such option.
  (catch #t
    (lambda () (set-option! 'agent-instructions "~/.config/hubert/assistant.md"))
    (lambda _ #f))
  (bind! global-map "Alt+KeyA" 'agent-ask))

(set-status-line! 'text
  '((modified path) message)
  (append '(environment position language) (if agent? '(agent) '()) '(guix-age volume battery clock)))

(set-status-line! 'dired
  '(path message)
  '(chosen guix-age volume battery clock))

;; The programs to start from the command palette.
(let ((programs (config-file "hubert/programs.scm")))
  (when (file-exists? programs)
    (load programs)))

;; The private overlay's additions, if any.
(let ((private (config-file "hubert/private.scm")))
  (when (file-exists? private)
    (load private)))
