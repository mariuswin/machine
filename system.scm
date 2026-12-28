;;; system.scm: the whole machine (Guix System).
;;;
;;; Build it with bin/machine (or by hand, from this folder):
;;;   guix time-machine -C channels.scm -- system reconfigure -L . system.scm
;;;
;;; Two files next to this one belong to one machine and are not in git;
;;; install.sh writes them:
;;;   host.scm  data, read with `read`: host name, user, time zone, keyboard,
;;;             and (libre . #t) for Guix's free kernel without firmware
;;;   disk.scm  the disks, described for parti (file systems, LUKS, boot)

(use-modules (gnu)
             (gnu services guix)
             (gnu system setuid)
             (guix gexp)
             (ice-9 match)
             (parti guix)
             (nongnu packages linux)
             (nongnu system linux-initrd)
             (my packages))
(use-service-modules base desktop shepherd xorg)
(use-package-modules admin bash glib linux window-management zig-xyz)

;; This folder. Guix gives loaded files a name; under a plain `load` there
;; is none, and the folder is the current one (bin/machine changes to it).
(define here (or (and=> (current-filename) dirname) (getcwd)))

(define host
  (call-with-input-file (string-append here "/host.scm") read))

(define (host-ref key default)
  (match (assq key host)
    ((_ . value) value)
    (_ default)))

(define user (host-ref 'user "user"))
(define keyboard (apply keyboard-layout (host-ref 'keyboard '("us"))))
(define serial-console? (host-ref 'serial-console #f))

;; The standard Linux kernel, all firmware and CPU microcode from nonguix,
;; so Wi-Fi, graphics and the rest work; (libre . #t) in host.scm keeps
;; Guix's linux-libre and no firmware blobs instead.
(define libre? (host-ref 'libre #f))

;; nonguix's substitute server, so its kernel is downloaded, not compiled.
(define (with-nonguix-substitutes config)
  (guix-configuration
   (inherit config)
   (substitute-urls (append (guix-configuration-substitute-urls config)
                            '("https://substitutes.nonguix.org")))
   (authorized-keys (cons (local-file (string-append here "/my/nonguix.pub"))
                          (guix-configuration-authorized-keys config)))))

(define disks (load-disks (string-append here "/disk.scm")))

;; Gliver may crash alone (rule 6): River keeps the session and windows,
;; and this loop starts Gliver again until River itself is gone.
(define gliver-loop
  (program-file
   "gliver-loop"
   #~(let ((socket (string-append (or (getenv "XDG_RUNTIME_DIR") "/tmp") "/"
                                  (or (getenv "WAYLAND_DISPLAY") "wayland-0"))))
       (let loop ()
         (system* #$(file-append gliver "/bin/gliver"))
         (when (file-exists? socket)
           (sleep 1)
           (loop))))))

;; The session greetd starts after login: a login shell (so Guix Home's
;; environment is set), a D-Bus session bus, River, and Gliver inside it.
(define desktop-session
  (greetd-user-session
   (command (file-append bash "/bin/bash"))
   (command-args
    (list "-l" "-c"
          #~(string-append "exec " #$(file-append dbus "/bin/dbus-run-session")
                           " -- " #$(file-append river "/bin/river")
                           " -c " #$gliver-loop)))
   (xdg-session-type "wayland")))

;; Passwords chosen during installation are set at the first boot, from a
;; root-only file that is deleted afterwards (they never enter the store).
(define first-boot-passwords
  (simple-service
   'first-boot-passwords shepherd-root-service-type
   (list (shepherd-service
          (provision '(first-boot-passwords))
          (requirement '(file-systems user-processes))
          (one-shot? #t)
          (start
           #~(lambda _
               (let ((file "/etc/machine-passwords"))
                 ;; Root is locked and the file deleted only once the
                 ;; user's password is set; otherwise the next boot retries.
                 (when (and (file-exists? file)
                            (zero? (system
                                    (string-append
                                     #$(file-append shadow "/sbin/chpasswd")
                                     " -e < " file))))
                   (system* #$(file-append shadow "/bin/passwd") "-l" "root")
                   (delete-file file))
                 #t)))))))

(operating-system
  (host-name (host-ref 'host-name "machine"))
  (timezone (host-ref 'timezone "Etc/UTC"))
  (locale (host-ref 'locale "en_US.utf8"))
  (keyboard-layout keyboard)
  (kernel (if libre? linux-libre linux))
  (initrd (if libre? base-initrd microcode-initrd))
  (firmware (if libre? %base-firmware (list linux-firmware)))
  (kernel-arguments
   (append (if serial-console? '("console=tty0" "console=ttyS0,115200") '())
           %default-kernel-arguments))
  (bootloader
   (bootloader-configuration
    (inherit (disks-bootloader disks))
    (keyboard-layout keyboard)
    (terminal-outputs (if serial-console? '(serial console) '(gfxterm)))
    (terminal-inputs (if serial-console? '(serial console) '(console)))
    (serial-speed 115200)))
  (mapped-devices (disks-mapped-devices disks))
  (file-systems (append (disks-file-systems disks) %base-file-systems))
  (swap-devices (disks-swap-devices disks))

  (users (cons (user-account
                (name user)
                (comment (host-ref 'full-name ""))
                (group "users")
                (supplementary-groups '("wheel" "netdev" "audio" "video" "input")))
               %base-user-accounts))

  (packages (append (specifications->packages '("btrfs-progs" "cryptsetup" "git"))
                    %base-packages))

  (services
   (append
    (list
     (service greetd-service-type
              (greetd-configuration
               (greeter-supplementary-groups '("video" "input"))
               (terminals
                (list (greetd-terminal-configuration
                       (terminal-vt "7")
                       (terminal-switch #t)
                       (default-session-command
                         (greetd-agreety-session (command desktop-session)))
                       ;; Only for tests: log in without a password.
                       (initial-session-user
                        (and (host-ref 'autologin #f) user))
                       (initial-session-command desktop-session))))))
     (service screen-locker-service-type
              (screen-locker-configuration
               (name "swaylock")
               (program (file-append swaylock "/bin/swaylock"))
               (using-pam? #t)
               (using-setuid? #f)))
     (service guix-home-service-type
              `((,user ,(load (string-append here "/home.scm")))))
     first-boot-passwords)
    (modify-services %desktop-services
      (delete gdm-service-type)
      (guix-service-type config => (if libre? config
                                       (with-nonguix-substitutes config)))))))
