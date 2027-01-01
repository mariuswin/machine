;;; Hubert: ~/.config/hubert/programs.scm, loaded by init.scm. The
;;; programs Ctrl+Shift+P starts, one define-program each (the
;;; programs that home.scm installs). Hubert reads no .desktop files:
;;; a program is here or it is not in the palette. The private overlay adds
;;; its own in private.scm.
;;;
;;; (define-program NAME COMMAND DOC [#:terminal #t]): NAME becomes a
;;; command, found by its name or its DOC; COMMAND runs with sh, outside
;;; Hubert; #:terminal runs it in (option 'terminal), foot.

(define-program 'page "page" "The web browser, page: a new window asking for a URL or a search.")
(define-program 'icecat "icecat" "IceCat, the second web browser (Firefox).")
(define-program 'keepassxc "keepassxc" "KeePassXC, the password manager: opens .kdbx databases.")
(define-program 'foot "foot" "A terminal, for full-screen programs.")
(define-program 'htop "htop" "Processes and their CPU and memory use (in a terminal)."
  #:terminal #t)
(define-program 'lock-screen "swaylock -f -c f4f1ea" "Lock the screen (swaylock).")
