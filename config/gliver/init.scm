;;; Gliver: ~/.config/gliver/init.scm (linked there by Guix Home).
;;;
;;; Gliver alone arranges windows: splits, stacks (tabs) and moving
;;; between them. Hubert and page only open windows; new ones go into the
;;; focused stack (a page link opened with Ctrl+click too). Keys:
;;; Gliver's defaults (s- is the Super key); s-slash (Super+/) lists them.
;;;
;;; The paper look covers the whole screen: no bar, no borders, no gaps at
;;; the edges. Side-by-side windows are parted by a one-pixel black line
;;; (the background showing through the gap between them). The clock and
;;; the battery are in Hubert's status line. At startup Gliver opens one
;;; Hubert window on the home folder.

(use-modules (gliver core)
             (gliver contrib commands)
             (gliver contrib layout manual)
             (gliver contrib keybindings gliver)
             (gliver contrib ui container container-border)
             (gliver contrib ui container container-tab-indicator)
             (gliver contrib ui overlay which-key)
             (gliver contrib ui gleui))

;; Shared settings; Gliver must start without them (rule 6).
(define settings (false-if-exception (resolve-interface '(my settings))))
(define (setting name default)
  (if settings (module-ref settings name) default))

(set! *terminal* (setting 'terminal "foot"))
(set! *theme-font* (setting 'font-ui "Iosevka"))
(set! *keyboard-layouts* (setting 'keyboard-layouts '("us")))

(log-level-set! 'info)
(log-info (if settings "init.scm: (my settings) loaded"
              "init.scm: (my settings) missing, using defaults"))

(keybindings-clear!)
(keybindings-gliver-install-default!)

;; Hubert is the machine's terminal (its shell buffer): s-Return opens a
;; Hubert window in the focused container (a new tab there);
;; s-S-Return opens foot for full-screen programs; s-b opens a page window
;; with its picker (bookmarks, history, a URL or a search). Programs start
;; from Hubert's command palette (config/hubert/programs.scm).
(define (hubert-window)
  "Open a Hubert window on the home folder, in the focused container."
  (command-run-by-name 'exec "hubert ~"))

(define (page-window)
  "Open a page window with its picker, in the focused container."
  (command-run-by-name 'exec "page"))

(define-keys *top-map*
  "s-Return"   hubert-window
  "s-S-Return" 'terminal-spawn
  "s-b"        page-window
  ;; One chord for the key list (Gliver's own is the sequence s-space h ?).
  "s-slash"    'describe-top-map)

;; Sound through PipeWire (wpctl), instead of Gliver's pactl defaults;
;; Hubert's status line shows the volume. Brightness stays Gliver's
;; default (brightnessctl; system.scm lets the user write the backlight).
(define (run command)
  (lambda () (command-run-by-name 'exec command)))

;; Screenshots are files in ~/pictures/screenshots (grim): Print takes the
;; screen, Shift+Print a region chosen with the mouse (slurp; Escape
;; cancels). A notification names the file.
(define (screenshot region?)
  (run (string-append
        "sh -c 'd=\"$HOME/pictures/screenshots\"; mkdir -p \"$d\"; "
        "f=\"$d/$(date +%Y-%m-%d-%H%M%S).png\"; "
        (if region? "g=$(slurp) && grim -g \"$g\" \"$f\"" "grim \"$f\"")
        " && notify-send -a Screenshot \"Screenshot saved\" \"$f\"'")))

(define-keys *top-map*
  "XF86AudioRaiseVolume" (run "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+")
  "XF86AudioLowerVolume" (run "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
  "XF86AudioMute"        (run "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
  "XF86AudioMicMute"     (run "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")
  "Print"                (screenshot #f)
  "S-Print"              (screenshot #t))

;; Never an empty screen: a new split gets a Hubert window at once; when a
;; container's last window closes, the container goes (its neighbour
;; takes the space), and when the screen's last window closes, a new
;; Hubert window opens. (Named procedures, so reloading this file does not
;; add them twice.)
(set! *container-focus-new?* #t)
(define (paper-split-filled container new-container)
  (hubert-window))
(define (paper-window-closed window container workspace)
  (when (and container workspace (null? (container-windows container)))
    (if (> (length (workspace-containers workspace)) 1)
        (container-remove! container)
        (hubert-window))))
(gliver-hook-add! *container-split-hook* 'paper-split-filled)
(gliver-hook-add! *window-destroyed-hook* 'paper-window-closed)

;; Paper: a white screen, windows edge to edge, a black hairline between.
(set! *wallpaper* "#000000")
(set! *container-outer-gap* 0)
(set! *container-inner-gap* 1)
(set! *container-border-width* 0)
(set! *window-border-width* 0)

;; Tabs only where windows are stacked, in paper colours (a tab is a window
;; stacked with others in one container).
(define paper (setting 'color-paper "#fffff8"))
(define ink (setting 'color-ink "#151515"))
(set! *container-tab-indicator-show-single-window?* #f)
(set! *container-tab-indicator-font* (setting 'font-text "Libertinus Serif"))
(set! *container-tab-indicator-active-bg-color* ink)
(set! *container-tab-indicator-active-text-color* paper)
(set! *container-tab-indicator-inactive-bg-color* paper)
(set! *container-tab-indicator-inactive-text-color* ink)
(set! *container-tab-indicator-unfocused-active-bg-color* "#77756c")
(set! *container-tab-indicator-unfocused-active-text-color* paper)
(container-tab-indicator-enable!)

;; Notifications: Gliver is the notification daemon (gleui, started by
;; gleui-install-all! below), and its popups and messages are paper too:
;; ink on paper, a hairline frame, the text font.
(set! *gleui-toast-font* (setting 'font-text "Libertinus Serif"))
(set! *gleui-toast-font-size* (+ 1 (setting 'font-size 11)))
(set! *gleui-toast-bg-color* paper)
(set! *gleui-toast-fg-color* ink)
(set! *gleui-toast-border-color* ink)
(set! *gleui-toast-border-width* 1)
(set! *gleui-toast-border-radius* 0)

;; Launcher and palette (s-SPC), key hints, and the notification daemon.
(gleui-install-all!)
(which-key-enable!)

;; One Hubert window on the home folder at login; not again when Gliver is
;; restarted or this file reloaded while Hubert runs on this display.
;; Hubert listens on a socket per display; a Hubert on another display (as
;; when this session runs nested) does not count, nor a socket left by one
;; that died. (Gliver's startup hook runs before this file is loaded, so
;; this runs at load.)
(define (hubert-running?)
  (let ((runtime (getenv "XDG_RUNTIME_DIR"))
        (display (getenv "WAYLAND_DISPLAY")))
    (and runtime display
         (false-if-exception
          (let ((s (socket PF_UNIX SOCK_STREAM 0)))
            (dynamic-wind
              (const #f)
              (lambda ()
                (connect s AF_UNIX
                         (string-append runtime "/hubert-" display ".sock"))
                #t)
              (lambda () (close-port s))))))))
(unless (hubert-running?)
  (hubert-window))

;; A private overlay's additions: ~/.config/gliver/private.scm
;; (private/config/gliver/private.scm in the checkout), if any.
(let ((private (string-append (or (getenv "XDG_CONFIG_HOME")
                                  (string-append (getenv "HOME") "/.config"))
                              "/gliver/private.scm")))
  (when (file-exists? private)
    (load private)))
