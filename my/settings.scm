;;; (my settings): what every program on the machine shares.
;;;
;;; Gliver's and Hubert's init.scm import this module, so a font or colour
;;; is set once. Programs must start without it: import it with
;;; `(false-if-exception (resolve-interface '(my settings)))` and fall back
;;; to their own defaults.
;;;
;;; host-ref reads this machine's host.scm (written by install.sh), which is
;;; data: it is read with `read`, never evaluated.

(define-module (my settings)
  #:use-module (ice-9 match)
  #:export (font-text font-code font-ui font-size theme
            keyboard-layouts terminal host-ref))

(define font-text "Libertinus Serif")
(define font-code "Cascadia Code")
(define font-ui "Iosevka")
(define font-size 11)
(define theme 'paper-light)
(define terminal "foot")

(define host-file
  ;; Next to this file in the repository, or in ~/.config/machine where
  ;; Guix Home puts a copy.
  (let ((here (dirname (dirname (or (current-filename) "./my/settings.scm")))))
    (string-append here "/host.scm")))

(define host
  (catch #t
    (lambda () (call-with-input-file host-file read))
    (lambda _ '())))

(define (host-ref key default)
  "The value of KEY in this machine's host.scm, or DEFAULT."
  (match (and (list? host) (assq key host))
    ((_ . value) value)
    (_ default)))

(define keyboard-layouts (host-ref 'keyboard '("us")))
