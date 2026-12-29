;;; Hubert: ~/.config/hubert/init.scm (linked there by Guix Home; on
;;; another machine, link it to this file by hand).
;;;
;;; The paper flavour is the machine's look. Hubert is the whole screen,
;;; so the machine's status (clock, battery) sits in Hubert's status line
;;; instead of a bar of Gliver's: the one departure from the flavour,
;;; which otherwise has a running head and no status line.

(use-modules (ice-9 rdelim))

(set-option! 'flavour 'paper)
(set-option! 'status-style 'bar)

(define-status-segment (clock)
  (strftime "%a %d %b  %H:%M" (localtime (current-time))))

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

(set-status-line! 'text
  '((modified path) message)
  '(position language battery clock))

(set-status-line! 'dired
  '(path message)
  '(marked battery clock))

;; The assistant (Schemer, ~/Sync/Code/schemer): Alt+A asks, the chat is
;; the page *agent*. Its key comes from KeePassXC or ZAI_API_KEY, never from
;; this file. Hubert starts without it when the checkout is missing.
(let ((agent (string-append (getenv "HOME")
                            "/Sync/Code/schemer/hubert/agent.scm")))
  (when (file-exists? agent)
    (load agent)
    (set-option! 'agent-provider 'zai)      ; or 'redpill, 'openai
    (bind! global-map "Alt+KeyA" 'agent-ask)))
