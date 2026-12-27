;;; (my packages): programs of this machine that Guix does not have yet.
;;;
;;; gliver: copied from the definition in Gliver's own guix.scm until the
;;; Guix pull request for it is merged (then delete it here and use Guix's).
;;; page: copied from guix.scm in page's repository (same build), with a
;;; git-fetch source pinned to a commit; update both together.
;;; Planned: hubert and sys (see README.md).

(define-module (my packages)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix gexp)
  #:use-module (guix build-system gnu)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages guile)
  #:use-module (gnu packages guile-xyz)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages webkit)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages zig-xyz)
  #:export (gliver page))

(define gliver
  (let ((commit "aa652715a9f46a8a716c660f45523e419e5bb512")
        (revision "0"))
    (package
      (name "gliver")
      (version (git-version "0.0.6" revision commit))
      (source
       (origin
         (method git-fetch)
         (uri (git-reference
               (url "https://codeberg.org/ebeem/gliver")
               (commit commit)))
         (file-name (git-file-name name version))
         (sha256
          (base32 "1lhkzfhf0z60pyd6pir0dxj9zpv7p4indz3zil93qlb9z8vp6wmn"))))
      (build-system gnu-build-system)
      (arguments
       (list
        #:make-flags #~(list (string-append "PREFIX=" #$output))
        #:phases
        #~(modify-phases %standard-phases
            (delete 'configure)
            ;; The programs find their own modules and Guile-Cairo's
            ;; without anything on the user's load path.
            (add-after 'install 'wrap
              (lambda _
                (let ((site "/share/guile/site/3.0")
                      (ccache "/lib/guile/3.0/site-ccache")
                      (dirs (list #$output #$(this-package-input "guile-cairo"))))
                  (for-each
                   (lambda (program)
                     (wrap-program (string-append #$output "/bin/" program)
                       `("GUILE_LOAD_PATH" prefix
                         ,(map (lambda (d) (string-append d site)) dirs))
                       `("GUILE_LOAD_COMPILED_PATH" prefix
                         ,(map (lambda (d) (string-append d ccache)) dirs))))
                   '("gliver" "gliver-repl"))))))))
      (native-inputs (list pkg-config guile-3.0))
      (inputs (list bash-minimal
                    guile-3.0
                    guile-cairo
                    librsvg
                    libxkbcommon
                    pango
                    river
                    wayland
                    wayland-protocols))
      (synopsis "Guile Scheme window manager for River")
      (description
       "Gliver brings the keyboard-driven, manual-tiling workflow of StumpWM to
Wayland, using River as the compositor and GNU Guile as the extension
language.")
      (home-page "https://codeberg.org/ebeem/gliver")
      (license license:gpl3+))))

(define page
  (let ((commit "025c4bd4324dfa75f5d2e38eb92f0b704e7b84b0")
        (revision "0"))
    (package
      (name "page")
      (version (git-version "0.1.0" revision commit))
      (source
       (origin
         (method git-fetch)
         (uri (git-reference
               (url "https://github.com/mariuswin/page")
               (commit commit)))
         (file-name (git-file-name name version))
         (sha256
          (base32 "0jf9wczjv27lhnxfjskh226ss6s90hsy5j4cj2knlhl3wl24lhwx"))))
      (build-system gnu-build-system)
      (arguments
       (list
        #:make-flags #~(list (string-append "PREFIX=" #$output))
        ;; Unit tests only: page's window test needs a Wayland compositor.
        #:test-target "check-unit"
        #:phases
        #~(modify-phases %standard-phases
            (delete 'configure)
            ;; patch-shebangs cannot handle "env -S"; Guile's meta switch (a
            ;; lone "\", the arguments on the next line) passes them instead.
            (add-after 'install 'patch-guile-shebang
              (lambda _
                (substitute* (string-append #$output "/bin/page")
                  (("^#!/usr/bin/env -S guile -e main -s")
                   (string-append "#!" #$(this-package-input "guile")
                                  "/bin/guile \\\n-e main -s")))))
            (add-after 'patch-guile-shebang 'wrap
              (lambda _
                (let ((site "/share/guile/site/3.0")
                      (ccache "/lib/guile/3.0/site-ccache")
                      (dirs (list #$output
                                  #$(this-package-input "guile-g-golf")
                                  #$(this-package-input "guile-lib"))))
                  (wrap-program (string-append #$output "/bin/page")
                    `("GUILE_LOAD_PATH" prefix
                      ,(map (lambda (d) (string-append d site)) dirs))
                    `("GUILE_LOAD_COMPILED_PATH" prefix
                      ,(map (lambda (d) (string-append d ccache)) dirs))
                    `("GI_TYPELIB_PATH" prefix (,(getenv "GI_TYPELIB_PATH")))
                    ;; TLS for WebKit's network process.
                    `("GIO_EXTRA_MODULES" prefix
                      (,(string-append #$(this-package-input "glib-networking")
                                       "/lib/gio/modules"))))))))))
      (native-inputs (list guile-3.0 gobject-introspection))
      (inputs (list bash-minimal
                    guile-3.0
                    guile-g-golf
                    guile-lib
                    gtk
                    webkitgtk
                    glib-networking
                    gsettings-desktop-schemas))
      (synopsis "Small web browser in Guile: one WebKit view per window")
      (description
       "page puts one WebKitGTK view in one window, with no tabs and no
address bar.  A picker opens bookmarks (files in ~/marks), history (lines
in ~/history.scm), URLs and web searches; logins are filled from
age-encrypted files in ~/pass.  It is configured in Scheme, in
~/.config/page/init.scm.")
      (home-page "https://github.com/mariuswin/page")
      (license license:gpl3+))))
