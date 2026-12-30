;;; (my settings): what every program on the machine shares.
;;;
;;; Gliver's and Hubert's init.scm import this module, so a font or colour
;;; is set once. Programs must start without it: import it with
;;; `(false-if-exception (resolve-interface '(my settings)))` and fall back
;;; to their own defaults.
;;;
;;; host-ref reads this machine's host.scm (written by install.sh), which is
;;; data: it is read with `read`, never evaluated. A private overlay's
;;; private/settings.scm, also data, overrides the values below, e.g.
;;;   ((font-size . 12) (font-text . "New Computer Modern"))

(define-module (my settings)
  #:use-module (ice-9 match)
  #:use-module (srfi srfi-1)
  #:export (font-text font-code font-ui font-size theme color-paper color-ink
            keyboard-layouts terminal host-ref private-ref))

;; A file of this repository: next to this module's folder in a checkout
;; (system.scm, home.scm, the nested session), else the copy Guix Home puts
;; in ~/.config/schemium (the module itself is then a link into the store,
;; so "next to this file" is the store).
(define (schemium-file name)
  (let ((here (dirname (dirname (or (current-filename) "./my/settings.scm"))))
        (config (or (getenv "XDG_CONFIG_HOME")
                    (string-append (or (getenv "HOME") "") "/.config"))))
    (find file-exists?
          (list (string-append here "/" name)
                (string-append config "/schemium/" name)))))

(define (read-data name)
  (catch #t
    (lambda ()
      (let ((file (schemium-file name)))
        (if file (call-with-input-file file read) '())))
    (lambda _ '())))

(define (lookup alist key default)
  (match (and (list? alist) (assq key alist))
    ((_ . value) value)
    (_ default)))

(define host (read-data "host.scm"))
(define private (read-data "private/settings.scm"))

(define (host-ref key default)
  "The value of KEY in this machine's host.scm, or DEFAULT."
  (lookup host key default))

(define (private-ref key default)
  "The value of KEY in the private overlay's settings.scm, or DEFAULT."
  (lookup private key default))

(define font-text (private-ref 'font-text "Libertinus Serif"))
(define font-code (private-ref 'font-code "Cascadia Code"))
(define font-ui (private-ref 'font-ui "Iosevka"))
(define font-size (private-ref 'font-size 11))
(define theme (private-ref 'theme 'paper-light))
;; The paper look: Gliver's tabs, page's picker, notifications.
(define color-paper (private-ref 'color-paper "#fffff8"))
(define color-ink (private-ref 'color-ink "#151515"))
(define terminal (private-ref 'terminal "foot"))

(define keyboard-layouts (host-ref 'keyboard '("us")))
