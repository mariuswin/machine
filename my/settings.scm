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
;;;   ((flavour . nord) (font-size . 12))
;;;
;;; A flavour is a whole look for every program: colours, fonts, the drawing
;;; on the page. SCHEMIUM_FLAVOUR=nord in the environment tries one
;;; without changing a file.

(define-module (my settings)
  #:use-module (ice-9 match)
  #:use-module (srfi srfi-1)
  #:export (flavour flavours palette dark? coder? foot-ini
            font-text font-code font-ui font-picker font-size text-size theme color-paper color-ink
            page-drawing wallpaper wallpaper-margin border-width
            keyboard-layouts terminal host-ref private-ref schemium-file))

;; A file of this repository: next to this module's folder in a checkout
;; (system.scm, home.scm, the nested session), else the copy Guix Home puts
;; in ~/.config/schemium (the module itself is then a link into the store,
;; so "next to this file" is the store).
(define (schemium-file name)
  ;; (current-filename is relative to the load path once Guile has compiled
  ;; the module, so the load path says where it is.)
  ;; Links are followed: modules/my is one to my/.
  (let ((here (dirname (dirname (let ((file (or (%search-load-path "my/settings.scm")
                                                (current-filename)
                                                "./my/settings.scm")))
                                  (or (false-if-exception (canonicalize-path file)) file)))))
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

;; The flavours: NAME and what it sets. `palette` has the colours: bg (the
;; page), bg-alt (status line, lists), border, fg (text), dim, accent, and
;; red orange yellow green blue magenta cyan. `style` is paper (a serif face,
;; a centred column) or coder (one monospaced face, full width, a border on
;; the focused window). The rest are the settings further down.
;;
;; A flavour of your own goes in private/settings.scm, in the same form:
;;   ((flavour . mine) (flavours . ((mine (dark? . #t) (palette ...) ...))))
(define flavours
  (append
   (private-ref 'flavours '())
   '((paper
      (style . paper) (dark? . #f)
      (palette (bg . "#fffff8") (bg-alt . "#f6f5ec") (border . "#e3e1d5")
               (fg . "#151515") (dim . "#77756c") (accent . "#2b4f7e")
               (red . "#9b2c2c") (orange . "#8a5a1e") (yellow . "#76651c")
               (green . "#3d6b35") (blue . "#2b4f7e") (magenta . "#6b3f7a")
               (cyan . "#2f5f63"))
      (theme . paper-light)
      (font-text . "Libertinus Serif")
      (font-picker . ("NewComputerModern" "Libertinus Serif"))
      (text-size . 19)
      (page-drawing . "village")
      (border-width . 0))
     (nord
      (style . coder) (dark? . #t)
      (palette (bg . "#2e3440") (bg-alt . "#3b4252") (border . "#4c566a")
               (fg . "#d8dee9") (dim . "#7b88a1") (accent . "#88c0d0")
               (red . "#bf616a") (orange . "#d08770") (yellow . "#ebcb8b")
               (green . "#a3be8c") (blue . "#81a1c1") (magenta . "#b48ead")
               (cyan . "#8fbcbb")))
     (catppuccin                        ; Mocha
      (style . coder) (dark? . #t)
      (palette (bg . "#1e1e2e") (bg-alt . "#181825") (border . "#45475a")
               (fg . "#cdd6f4") (dim . "#7f849c") (accent . "#cba6f7")
               (red . "#f38ba8") (orange . "#fab387") (yellow . "#f9e2af")
               (green . "#a6e3a1") (blue . "#89b4fa") (magenta . "#cba6f7")
               (cyan . "#94e2d5")))
     (gruvbox
      (style . coder) (dark? . #t)
      (palette (bg . "#282828") (bg-alt . "#32302f") (border . "#504945")
               (fg . "#ebdbb2") (dim . "#928374") (accent . "#fabd2f")
               (red . "#fb4934") (orange . "#fe8019") (yellow . "#fabd2f")
               (green . "#b8bb26") (blue . "#83a598") (magenta . "#d3869b")
               (cyan . "#8ec07c"))))))

;; The one in use: the environment, the overlay, else paper; an unknown
;; name is paper too.
(define flavour
  (let ((name (or (and=> (getenv "SCHEMIUM_FLAVOUR") string->symbol)
                  (private-ref 'flavour 'paper))))
    (if (assq name flavours) name 'paper)))

(define (flavour-ref key default)
  "The overlay's value of KEY, else the flavour's, else DEFAULT."
  (private-ref key (lookup (assq-ref flavours flavour) key default)))

(define palette (flavour-ref 'palette '()))
(define dark? (flavour-ref 'dark? #f))
(define coder? (eq? (flavour-ref 'style 'coder) 'coder))

(define font-code (flavour-ref 'font-code "Cascadia Code"))
(define font-text (flavour-ref 'font-text font-code))
(define font-ui (flavour-ref 'font-ui "Iosevka"))
(define font-size (flavour-ref 'font-size 11))
;; The pickers of Hubert and page: their faces (the first one installed is
;; used), and the size of the text in Hubert and of what you type in a
;; picker, in pixels. (Hubert's paper flavour has the same values built in.)
(define font-picker (flavour-ref 'font-picker (list font-code "Cascadia Mono")))
(define text-size (flavour-ref 'text-size 17))
;; Hubert's theme; `schemium` is made of the palette (config/hubert/init.scm).
(define theme (flavour-ref 'theme 'schemium))
;; Page and ink: Gliver's tabs, page's picker, notifications.
(define color-paper (flavour-ref 'color-paper (lookup palette 'bg "#fffff8")))
(define color-ink (flavour-ref 'color-ink (lookup palette 'fg "#151515")))

;; The pen drawing at the top of a page in Hubert: a name in art/, or #f.
(define page-drawing (flavour-ref 'page-drawing #f))
;; Windows reach the screen's edges. A `wallpaper` (a name in art/) puts a
;; margin around them that it shows in, in pixels; no flavour here has one.
(define wallpaper (flavour-ref 'wallpaper #f))
(define wallpaper-margin (flavour-ref 'wallpaper-margin 20))
;; The border of a window; the focused one's is in the accent colour.
(define border-width (flavour-ref 'border-width 2))

(define terminal (private-ref 'terminal "foot"))

(define (foot-ini)
  "The text of foot's configuration: the code font, the palette's colours."
  (define (hex key) (string-drop (lookup palette key "#808080") 1))
  (define ansi '(red green yellow blue magenta cyan))
  (define (colours prefix first last)
    (string-concatenate
     (map (lambda (n key) (format #f "~a~a=~a\n" prefix n (hex key)))
          (iota 8) `(,first ,@ansi ,last))))
  ;; foot 1.26 and later: [colors-light], [colors-dark] with
  ;; initial-color-theme.
  (string-append
   (format #f "[main]\nfont=~a:size=~a\npad=12x12\ninitial-color-theme=~a\n" font-code font-size
           (if dark? "dark" "light"))
   (format #f "\n[colors-~a]\nbackground=~a\nforeground=~a\n"
           (if dark? "dark" "light") (hex 'bg) (hex 'fg))
   ;; Black and white: on a light page black is the ink.
   (if dark?
       (string-append (colours "regular" 'border 'fg) (colours "bright" 'dim 'fg))
       (string-append (colours "regular" 'fg 'border) (colours "bright" 'dim 'bg-alt)))))

(define keyboard-layouts (host-ref 'keyboard '("us")))
