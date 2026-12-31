;;; home.scm: the user's programs and configuration files (Guix Home).
;;;
;;; system.scm applies this for the user named in host.scm (through
;;; guix-home-service-type), so one `guix system reconfigure` does both.
;;; It also works alone: guix home reconfigure -L modules home.scm
;;;
;;; A private overlay in private/ (its own repository, ignored by this one)
;;; adds to it when present: private/home.scm is a list of Guix Home
;;; services, appended to the ones below; the files in private/config/ are
;;; linked into ~/.config (a file there replaces the public one of the same
;;; name); private/settings.scm overrides (my settings).

(use-modules (gnu home)
             (gnu home services)
             (gnu home services desktop)
             (gnu home services shells)
             (gnu home services sound)
             (gnu home services ssh)
             (gnu home services xdg)
             (gnu packages)
             (gnu services)
             (guix gexp)
             (ice-9 ftw)
             (srfi srfi-1)
             (my packages)
             (my settings))

;; This folder. Guix gives loaded files a name; under a plain `load` there
;; is none, and the folder is the current one (bin/schemium changes to it).
(define here (or (and=> (current-filename) dirname) (getcwd)))

;; Where the checkout lives once the machine runs: install.sh builds the
;; system from a copy elsewhere and records the final place in host.scm.
(define checkout (host-ref 'checkout here))

(define (schemium-file name)
  (local-file (string-append here "/" name) #:recursive? #t))

(define (exists? name)
  (file-exists? (string-append here "/" name)))

;; The files under FOLDER of this repository, as relative names.
(define (files-under folder)
  (let walk ((rel #f))
    (let ((dir (if rel (string-append here "/" folder "/" rel)
                   (string-append here "/" folder))))
      (append-map
       (lambda (name)
         (let ((r (if rel (string-append rel "/" name) name)))
           (if (eq? 'directory (stat:type (stat (string-append dir "/" name))))
               (walk r)
               (list r))))
       (or (scandir dir (lambda (n) (not (member n '("." ".."))))) '())))))

;; The overlay's services (a list), or none.
(define private-services
  (if (exists? "private/home.scm")
      (load (string-append here "/private/home.scm"))
      '()))

(define foot.ini (plain-file "foot.ini" (foot-ini)))

;; Git: the name and e-mail from host.scm, Hubert as the editor. In
;; ~/.config/git/config, so `git config --global` still writes ~/.gitconfig.
(define (git-quote s)
  (string-append "\""
                 (string-concatenate
                  (map (lambda (c)
                         (case c
                           ((#\") "\\\"") ((#\\) "\\\\") ((#\newline) " ")
                           (else (string c))))
                       (string->list s)))
                 "\""))

(define editor "hubert --wait")

(define git-config
  (let ((name (host-ref 'full-name ""))
        (email (host-ref 'email "")))
    (plain-file "git-config"
                (string-append
                 (if (and (string-null? name) (string-null? email))
                     ""
                     (string-append
                      "[user]\n"
                      (if (string-null? name) "" (string-append "\tname = " (git-quote name) "\n"))
                      (if (string-null? email) "" (string-append "\temail = " (git-quote email) "\n"))))
                 "[core]\n\teditor = " editor "\n"))))

;; ~/.config: the public files, then the overlay's (which win).
(define private-config
  (if (exists? "private/config")
      (map (lambda (name)
             (list name (schemium-file (string-append "private/config/" name))))
           (files-under "private/config"))
      '()))

(define public-config
  `(("gliver/init.scm" ,(schemium-file "config/gliver/init.scm"))
    ("hubert/init.scm" ,(schemium-file "config/hubert/init.scm"))
    ("hubert/programs.scm" ,(schemium-file "config/hubert/programs.scm"))
    ("hubert/assistant.md" ,(schemium-file "config/hubert/assistant.md"))
    ("page/init.scm" ,(schemium-file "config/page/init.scm"))
    ("foot/foot.ini" ,foot.ini)
    ("git/config" ,git-config)
    ;; (my settings), host.scm and the overlay's settings, for every Guile
    ;; program of the user; channels.scm for the age of the Guix pin.
    ("schemium/my/settings.scm" ,(schemium-file "my/settings.scm"))
    ("schemium/art" ,(schemium-file "art"))
    ("schemium/channels.scm" ,(schemium-file "channels.scm"))
    ,@(if (exists? "host.scm")
          `(("schemium/host.scm" ,(schemium-file "host.scm")))
          '())
    ,@(if (exists? "private/settings.scm")
          `(("schemium/private/settings.scm" ,(schemium-file "private/settings.scm")))
          '())))

(home-environment
 (packages
  (append
   (list gliver page hubert schemer)
   (specifications->packages
    '(;; Terminal for full-screen programs. page is the browser; IceCat
      ;; stays as a second one until page has been the browser for a week.
      "foot" "icecat"
      ;; xdg-open (Hubert opens files and links with it) and passage, the
      ;; password store page fills logins from. KeePassXC beside it.
      "xdg-utils" "pass-age" "keepassxc"
      ;; Hubert's .vc folder (Alt+Shift+G).
      "jujutsu"
      ;; Fonts from (my settings).
      "font-libertinus" "font-microsoft-cascadia" "font-new-computer-modern"
      "font-iosevka" "font-dejavu"
      ;; Desktop plumbing: portals (file dialogs, screen sharing), locker,
      ;; notify-send (Gliver shows notifications), screenshots, pactl (the
      ;; volume segment listens to it; wpctl comes with the PipeWire
      ;; service).
      "xdg-desktop-portal" "xdg-desktop-portal-wlr" "swaylock"
      "libnotify" "grim" "slurp" "pulseaudio"
      "wl-clipboard" "git" "guile"
      ;; Everyday command-line tools. zoxide: the folders you visit,
      ;; shared by Hubert's folder picker and the shell (z).
      "openssh" "rsync" "curl" "ripgrep" "fd" "fzf" "zoxide" "htop" "unzip" "jq"
      "age" "gnupg"))))
 (services
  (append
   (list
    ;; zoxide's z and zi in bash (Hubert's shell page too).
    (service home-bash-service-type
             (home-bash-configuration
              (bashrc
               (list (plain-file "zoxide.bash"
                                 "eval \"$(zoxide init bash)\"\n")))))
    ;; One session bus for everything, PipeWire and the desktop alike
    ;; (greetd's session waits for it instead of starting its own).
    (service home-dbus-service-type)
    ;; Sound: PipeWire with WirePlumber, and its PulseAudio server.
    (service home-pipewire-service-type)
    (service home-ssh-agent-service-type)
    ;; Lowercase folders, and only the ones in use: page saves to
    ;; ~/downloads, screenshots go to ~/pictures/screenshots, music to
    ;; ~/music. The rest point at the home folder, which turns them off.
    (service home-xdg-user-directories-service-type
             (home-xdg-user-directories-configuration
              (download "$HOME/downloads")
              (pictures "$HOME/pictures")
              (music "$HOME/music")
              (desktop "$HOME") (documents "$HOME") (projects "$HOME")
              (publicshare "$HOME") (templates "$HOME") (videos "$HOME")))
    ;; ~/.config/mimeapps.list: page opens web links and HTML files, Hubert
    ;; pictures, for xdg-open and everything that uses it (the packages
    ;; bring page.desktop and hubert.desktop).
    (service home-xdg-mime-applications-service-type
             (home-xdg-mime-applications-configuration
              (default
               (append
                (map (lambda (type) (cons type 'page.desktop))
                     '(x-scheme-handler/http x-scheme-handler/https
                       text/html application/xhtml+xml))
                (map (lambda (type) (cons type 'hubert.desktop))
                     '(image/png image/jpeg image/gif image/webp image/bmp
                       image/svg+xml))))))
    (service home-xdg-configuration-files-service-type
             (append (remove (lambda (entry) (assoc (car entry) private-config))
                             public-config)
                     private-config))
    (simple-service 'schemium-environment home-environment-variables-service-type
                    `(("GUILE_LOAD_PATH" . "$HOME/.config/schemium:$GUILE_LOAD_PATH")
                      ;; schemium and dev, straight from the checkout.
                      ("PATH" . ,(string-append checkout "/bin:$PATH"))
                      ("EDITOR" . ,editor)
                      ("VISUAL" . ,editor)
                      ;; Programs that do not ask xdg-open.
                      ("BROWSER" . "page")
                      ;; passage's store (~/pass), for page's fill-login.
                      ("PASSAGE_DIR" . "$HOME/pass")
                      ;; A dark flavour: GTK, and the sites page shows.
                      ,@(if dark? '(("GTK_THEME" . "Adwaita:dark")) '()))))
   private-services)))
