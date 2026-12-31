;;; installer.scm: Schemium's own installation image (`nix run .#iso`).
;;;
;;; Guix's installation system with: the pinned Guix and its channels
;;; (channels.scm), the standard kernel and all firmware (Wi-Fi works),
;;; NetworkManager (nmtui), this repository, parti, the command
;;; `install-schemium`, and a whole Schemium in its store, so an install
;;; copies from the stick instead of downloading and building.
;;;
;;; tools/iso.sh loads this from a copy of the files in git, with a host.scm
;;; and disk.scm of a made-up machine; PARTI_SOURCE is parti's checkout.

(use-modules (gnu)
             (gnu system install)
             (gnu packages package-management)
             (guix build-system trivial)
             (guix gexp)
             (guix packages)
             (guix channels)
             (nongnu packages linux)
             (nongnu system linux-initrd)
             (srfi srfi-1))
(use-service-modules base dbus networking)
(use-package-modules admin disk linux gnome version-control)

(define here (or (and=> (current-filename) dirname) (getcwd)))
(define (in-here name) (string-append here "/" name))

(define pinned-guix (guix-for-channels (load (in-here "channels.scm"))))

;; What install.sh installs for the made-up machine. Only the small parts
;; that depend on the answers (names, disks, menus) are built on the spot.
(define schemium-system (load (in-here "system.scm")))

;; The files of the repository, without this image's additions.
(define checkout
  (local-file here "schemium-checkout" #:recursive? #t
              #:select? (lambda (file stat)
                          (not (member file (map in-here '("host.scm" "disk.scm")))))))
(define parti-checkout (local-file (getenv "PARTI_SOURCE") "parti-checkout" #:recursive? #t))

(define install-schemium
  (program-file "install-schemium"
    #~(begin
        (setenv "SCHEMIUM_ISO" "yes")
        (apply execl "/bin/sh" "sh" #$(file-append checkout "/install.sh")
               "--source" #$checkout "--parti" #$parti-checkout
               (cdr (command-line))))))

(define commands ; a package, as only these go into the system's profile
  (package
    (name "schemium-installer-commands")
    (version "1")
    (source #f)
    (build-system trivial-build-system)
    (arguments
     (list #:builder
           #~(begin
               (mkdir #$output)
               (mkdir (string-append #$output "/bin"))
               (symlink #$install-schemium
                        (string-append #$output "/bin/install-schemium")))))
    (home-page "https://github.com/mariuswin/schemium")
    (synopsis "The command install-schemium")
    (description "Installs Schemium from its own image.")
    (license #f)))

(define base (make-installation-os))

;; The image's files are compressed in a way GRUB cannot read, except those
;; named like (gnu build image) expects of an initrd: *.gz. nonguix's, with
;; the CPU microcode in front, is an initrd.img.
(define (readable-initrd . arguments)
  (let ((initrd (apply microcode-initrd arguments)))
    (file-append
     (computed-file "installer-initrd"
       #~(begin
           (mkdir #$output)
           (copy-file #$initrd (string-append #$output "/initrd.cpio.gz"))
           ;; Keeps what the initrd refers to on the image.
           (symlink #$initrd (string-append #$output "/source"))))
     "/initrd.cpio.gz")))

(define (root-console tty)
  (service mingetty-service-type
           (mingetty-configuration (tty tty) (auto-login "root") (login-pause? #t))))

(operating-system
  (inherit base)
  (host-name "schemium-installer")
  (label "Schemium installer")
  (kernel linux)
  (initrd readable-initrd)
  (firmware (list linux-firmware))
  (issue "
\x1b[1;37mSchemium installer.\x1b[0m  Press Enter for a shell, then:

    nmtui               connect to Wi-Fi (a cable works by itself)
    install-schemium    asks for the disk, your name and the passwords

It shows the disk and asks again before it erases anything.

")
  (packages (append (list commands git-minimal lvm2 network-manager)
                    (operating-system-packages base)))
  (services
   (append
    (list (root-console "tty1")
          (service network-manager-service-type)
          (simple-service 'schemium-closure gc-root-service-type
                          (list schemium-system)))
    (modify-services (operating-system-user-services base)
      (delete kmscon-service-type)
      (delete connman-service-type)
      (guix-service-type config =>
        (guix-configuration
         (inherit config)
         (guix pinned-guix)
         (substitute-urls (append (guix-configuration-substitute-urls config)
                                  '("https://substitutes.nonguix.org")))
         (authorized-keys (cons (local-file (in-here "my/nonguix.pub"))
                                (guix-configuration-authorized-keys config)))))))))
