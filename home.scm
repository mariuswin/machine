;;; home.scm: the user's programs and configuration files (Guix Home).
;;;
;;; system.scm applies this for the user named in host.scm (through
;;; guix-home-service-type), so one `guix system reconfigure` does both.
;;; It also works alone: guix home reconfigure -L . home.scm

(use-modules (gnu home)
             (gnu home services)
             (gnu home services shells)
             (gnu packages)
             (gnu services)
             (guix gexp)
             (my packages)
             (my settings))

;; This folder. Guix gives loaded files a name; under a plain `load` there
;; is none, and the folder is the current one (bin/machine changes to it).
(define here (or (and=> (current-filename) dirname) (getcwd)))

(define (machine-file name)
  (local-file (string-append here "/" name) #:recursive? #t))

(define foot.ini
  (plain-file "foot.ini"
              ;; foot 1.26 and later: [colors-light] with initial-color-theme.
              (string-append "[main]\nfont=" font-code ":size=" (number->string font-size)
                             "\ninitial-color-theme=light"
                             "\n\n[colors-light]\nbackground=fbfaf5\nforeground=2b2a27\n")))

(define mimeapps.list
  ;; page opens web links and HTML files, for xdg-open and everything
  ;; that uses it.
  (plain-file "mimeapps.list"
              (string-append
               "[Default Applications]\n"
               (string-concatenate
                (map (lambda (type) (string-append type "=page.desktop\n"))
                     '("x-scheme-handler/http" "x-scheme-handler/https"
                       "text/html" "application/xhtml+xml"))))))

(home-environment
 (packages
  (append
   (list gliver page hubert)
   (specifications->packages
    '(;; Terminal for full-screen programs. page is the browser; IceCat
      ;; stays as a second one until page has been the browser for a week.
      "foot" "icecat"
      ;; xdg-open (Hubert opens files and links with it) and passage, the
      ;; password store page fills logins from.
      "xdg-utils" "pass-age"
      ;; Fonts from (my settings).
      "font-libertinus" "font-microsoft-cascadia" "font-new-computer-modern"
      "font-iosevka" "font-dejavu"
      ;; Desktop plumbing: portals (file dialogs, screen sharing), locker.
      "xdg-desktop-portal" "xdg-desktop-portal-wlr" "swaylock"
      "wl-clipboard" "git" "guile"))))
 (services
  (list
   (service home-bash-service-type)
   ;; (my settings) and host.scm, for every Guile program of the user.
   (service home-xdg-configuration-files-service-type
            `(("gliver/init.scm" ,(machine-file "config/gliver/init.scm"))
              ("hubert/init.scm" ,(machine-file "config/hubert/init.scm"))
              ("page/init.scm" ,(machine-file "config/page/init.scm"))
              ("foot/foot.ini" ,foot.ini)
              ("mimeapps.list" ,mimeapps.list)
              ("machine/my/settings.scm" ,(machine-file "my/settings.scm"))
              ,@(if (file-exists? (string-append here "/host.scm"))
                    `(("machine/host.scm" ,(machine-file "host.scm")))
                    '())))
   (simple-service 'machine-environment home-environment-variables-service-type
                   '(("GUILE_LOAD_PATH" . "$HOME/.config/machine:$GUILE_LOAD_PATH")
                     ;; Programs that do not ask xdg-open.
                     ("BROWSER" . "page")
                     ;; passage's store (the spec's ~/pass), for page's fill-login.
                     ("PASSAGE_DIR" . "$HOME/pass"))))))
