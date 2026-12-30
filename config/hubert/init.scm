;;; Hubert: ~/.config/hubert/init.scm (linked there by Guix Home; on
;;; another machine, link it to this file by hand).
;;;
;;; The paper flavour is the machine's look. Hubert is the whole screen,
;;; so the machine's status (volume, battery, clock, and a reminder when
;;; the Guix pin is old) sits in Hubert's status line instead of a bar of
;;; Gliver's: the one departure from the flavour, which otherwise has a
;;; running head and no status line.
;;;
;;; A private overlay adds to this file with ~/.config/hubert/private.scm
;;; (private/config/hubert/private.scm in the checkout), loaded at the end.

(use-modules (ice-9 rdelim)
             (ice-9 regex)
             (srfi srfi-1))

(set-option! 'flavour 'paper)
(set-option! 'status-style 'bar)

(define (config-file name)
  (string-append (or (getenv "XDG_CONFIG_HOME")
                     (string-append (getenv "HOME") "/.config"))
                 "/" name))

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
;; `schemium update`. The date is the line `schemium update` keeps there.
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
