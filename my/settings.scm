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
  #:use-module (srfi srfi-1)
  #:export (font-text font-code font-ui font-size theme color-paper color-ink
            keyboard-layouts terminal host-ref))

(define font-text "Libertinus Serif")
(define font-code "Cascadia Code")
(define font-ui "Iosevka")
(define font-size 11)
(define theme 'paper-light)
;; The paper look: Gliver's tabs, page's picker.
(define color-paper "#fffff8")
(define color-ink "#151515")
(define terminal "foot")

(define host-file
  ;; Next to this file in the repository, else the copy Guix Home puts in
  ;; ~/.config/machine (the module itself is then a link into the store, so
  ;; "next to this file" is the store), else the system's checkout.
  (let ((here (dirname (dirname (or (current-filename) "./my/settings.scm"))))
        (config (or (getenv "XDG_CONFIG_HOME")
                    (string-append (or (getenv "HOME") "") "/.config"))))
    (or (find file-exists?
              (list (string-append here "/host.scm")
                    (string-append config "/machine/host.scm")
                    "/etc/machine/host.scm"))
        "/etc/machine/host.scm")))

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
