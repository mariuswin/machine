;;; Gliver: ~/.config/gliver/init.scm (linked there by Guix Home).
;;;
;;; Gliver alone arranges windows: splits, stacks (tabs) and moving
;;; between them. Hubert and page only open windows; new ones go into the
;;; focused stack (a page link opened with Ctrl+click too). Keys:
;;; Gliver's defaults (s- is the Super key) with arrows only (no H/J/K/L, N/P)
;;; and no Super+Space prefix, as KEYS.md says; s-slash (Super+/) lists
;;; them.
;;;
;;; Windows cover the whole screen in every flavour: no bar, no gaps, a
;;; hairline between windows side by side (the black background showing
;;; through); the coder flavours have a thin border on the focused one. The
;;; clock and the battery are in Hubert's status line. At startup Gliver
;;; opens one Hubert window on the home folder.

(use-modules (srfi srfi-1)
             (gliver core)
             (gliver contrib commands)
             (gliver contrib layout manual)
             (gliver contrib keybindings gliver)
             (gliver contrib ui container container-border)
             (gliver contrib ui container container-tab-indicator)
             (gliver contrib ui wallpaper wallpaper-basic)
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

;; Arrows and Tab are the directions: no vim or Emacs letters (H/J/K/L,
;; N/P). One chord per command: no Super+Space prefix (its help keys are
;; Super+/ and Hubert's palette).
(for-each (lambda (key) (undefine-key *top-map* key))
          (append '("s-n" "s-p" "s-C-n" "s-C-p")
                  (append-map (lambda (mods)
                                (map (lambda (letter) (string-append mods letter))
                                     '("h" "j" "k" "l")))
                              '("s-" "s-M-" "s-C-" "s-C-M-"))))
(undefine-key *top-map* "s-space")

;; Hubert is the machine's terminal (its shell buffer): s-Return opens a
;; Hubert window in the focused container (a new tab there);
;; s-S-Return opens foot for full-screen programs; s-b opens a page window
;; asking for a URL or a search. s-o is the launcher: a Hubert window with
;; the programs (config/hubert/programs.scm) that closes once one starts
;; or on Escape.
(define (hubert-window)
  "Open a Hubert window on the home folder, in the focused container."
  (command-run-by-name 'exec "hubert ~"))

(define (page-window)
  "Open a page window asking for a URL, in the focused container."
  (command-run-by-name 'exec "page"))

(define (programs)
  "Pick a program in a Hubert window of its own and start it."
  (command-run-by-name 'exec "hubert --run programs"))

(define-keys *top-map*
  "s-Return"   hubert-window
  "s-S-Return" 'terminal-spawn
  "s-b"        page-window
  "s-o"        programs
  ;; One chord for the key list (Gliver's own is the sequence s-space h ?).
  "s-slash"    'describe-top-map)

;; s-S-arrows grow the focused container that way: the edge it shares
;; with its neighbours moves a twentieth of the screen, and every
;; container with an edge on that line moves with it, so the screen stays
;; tiled. At the screen's edge, or when a neighbour would get narrower
;; than a tenth of the screen, nothing moves. (Gliver's manual layout keeps
;; containers as rectangles, not a split tree; its container-resize is not
;; written yet.)
(define (container-grow direction)
  (let* ((me (container-current))
         (workspace (and me (container-workspace me)))
         (output (and workspace (workspace-output workspace))))
    (when output
      (let* ((across? (memq direction '(left right)))
             (start (if across? container-x container-y))
             (size (if across? container-width container-height))
             (span (if across? (output-usable-width output) (output-usable-height output)))
             (end (lambda (c) (+ (start c) (size c))))
             (near? (lambda (a b) (< (abs (- a b)) 3)))
             (gap (* 2 (+ *container-inner-gap* *container-border-width*)))
             (step (round (/ span 20)))
             (least (/ span 10))
             (forward? (memq direction '(right down)))
             ;; The line between me and the neighbours that give way.
             (line (if forward? (end me) (- (start me) gap)))
             (all (workspace-containers workspace))
             (before (filter (lambda (c) (near? (end c) line)) all))
             (after (filter (lambda (c) (near? (start c) (+ line gap))) all))
             (shrinking (if forward? after before))
             (delta (if forward? step (- step))))
        (when (and (pair? shrinking)
                   (every (lambda (c) (>= (- (size c) step) least)) shrinking))
          (for-each
           (lambda (c)
             (let ((w (container-width c)) (h (container-height c)))
               (if across?
                   (container-size-set! c (+ w delta) h)
                   (container-size-set! c w (+ h delta)))))
           before)
          (for-each
           (lambda (c)
             (let ((w (container-width c)) (h (container-height c))
                   (x (container-x c)) (y (container-y c)))
               (if across?
                   (begin (container-position-set! c (+ x delta) y)
                          (container-size-set! c (- w delta) h))
                   (begin (container-position-set! c x (+ y delta))
                          (container-size-set! c w (- h delta))))))
           after))))))

(define-keys *top-map*
  "s-S-Left"  (lambda () (container-grow 'left))
  "s-S-Right" (lambda () (container-grow 'right))
  "s-S-Up"    (lambda () (container-grow 'up))
  "s-S-Down"  (lambda () (container-grow 'down)))

;; The focused window is the one you see of its stack. Gliver's own
;; window-place-top! does nothing for a container without a border (it puts
;; the window below the border's node), and the paper flavour has none.
(use-modules ((gliver river window-manager) #:select (with-render-sequence))
             ((gliver river wm-node-manager) #:select (wm-node-place-top!)))
(define (window-raise window)
  (let ((container (window-container window))
        (node ((@@ (gliver core window) window-node-get!) window)))
    (if (and container (container-wl-node-proxy container))
        (window-place-top! window)
        (when node
          (with-render-sequence (wm-node-place-top! node))))))
(gliver-hook-add! *window-focused-hook* 'window-raise)

;; Workspaces: Gliver starts with one, and its s-C-arrows only go to those
;; that exist. Here, right of the last one is a new one (with a Hubert
;; window: the screen is never empty).
(set! *workspace-grid-wrap?* #f)
(define (workspace-beside direction)
  "The workspace in DIRECTION; to the right of the last one, a new one."
  (if (eq? direction 'left)
      (workspace-left)
      (or (workspace-right)
          (let* ((output (output-current))
                 (new (make-workspace
                       #:name (number->string (1+ (length (output-workspaces output))))
                       #:output output)))
            (workspace-add! new #:focus #f)
            new))))

(define (workspace-go direction)
  (let ((workspace (workspace-beside direction)))
    (when workspace
      (workspace-focus! workspace)
      (when (null? (workspace-windows workspace)) (hubert-window)))))

;; A window that moves comes to the front of the stack it joins (Gliver does
;; that only when the focus changes, and it had it before). If it leaves its
;; container empty, the container goes, as when its last window closes.
(define (moving-away move)
  (let ((from (container-current)) (window (window-current)))
    (move)
    (when window (window-raise window))
    (when (and from (null? (container-windows from))
               (> (length (workspace-containers (container-workspace from))) 1))
      (container-remove! from))))

(define (window-carry direction)
  "Move the window to the workspace in DIRECTION and go along."
  (when (window-current)
    (moving-away
     (lambda ()
       (let ((window (window-current)) (workspace (workspace-beside direction)))
         (when workspace
           (workspace-focus! workspace)
           (window-move-to-workspace! window workspace)))))))

(define (window-move command)
  (lambda () (moving-away (lambda () (command-run-by-name command)))))

(define-keys *top-map*
  "s-C-Left"    (lambda () (workspace-go 'left))
  "s-C-Right"   (lambda () (workspace-go 'right))
  "s-C-M-Left"  (lambda () (window-carry 'left))
  "s-C-M-Right" (lambda () (window-carry 'right))
  "s-M-Left"    (window-move 'window-container-move-left)
  "s-M-Right"   (window-move 'window-container-move-right)
  "s-M-Up"      (window-move 'window-container-move-up)
  "s-M-Down"    (window-move 'window-container-move-down))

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

;; The flavour's colours (my/settings.scm).
(define palette (setting 'palette '()))
(define (colour name default) (or (assq-ref palette name) default))
(define paper (setting 'color-paper "#fffff8"))
(define ink (setting 'color-ink "#151515"))
(define coder? (setting 'coder? #f))

;; Windows edge to edge, a black hairline between them.
(set! *wallpaper* "#000000")
(set! *container-outer-gap* 0)
(set! *container-inner-gap* 1)
(set! *container-border-width* (setting 'border-width 0))
(set! *window-border-width* 0)
(set! *container-border-radius* 0)
(set! *container-border-color-focused* (colour 'accent ink))
(set! *container-border-color-unfocused* (colour 'border paper))

;; For those who like it (no flavour does): a `wallpaper` in (my settings),
;; a PNG in art/, and a margin around the windows for it to show in.
(let* ((name (setting 'wallpaper #f))
       (file (and name ((module-ref settings 'schemium-file)
                        (string-append "art/" name ".png")))))
  (when file
    (let ((margin (setting 'wallpaper-margin 20)))
      (set! *wallpaper* file)
      (set! *container-outer-gap* margin)
      (set! *container-inner-gap* (quotient margin 4))
      (wallpaper-enable!))))

;; Tabs only where windows are stacked, in the flavour's colours (a tab is a
;; window stacked with others in one container).
(set! *container-tab-indicator-show-single-window?* #f)
(set! *container-tab-indicator-font* (setting 'font-text "Libertinus Serif"))
(set! *container-tab-indicator-active-bg-color* (if coder? (colour 'accent ink) ink))
(set! *container-tab-indicator-active-text-color* paper)
(set! *container-tab-indicator-inactive-bg-color* (if coder? (colour 'bg-alt paper) paper))
(set! *container-tab-indicator-inactive-text-color* ink)
(set! *container-tab-indicator-unfocused-active-bg-color* (colour 'dim "#77756c"))
(set! *container-tab-indicator-unfocused-active-text-color* paper)
(container-tab-indicator-enable!)
(if (> *container-border-width* 0)
    (container-border-enable!)
    (container-border-disable!))

;; Notifications: Gliver is the notification daemon (gleui, started by
;; gleui-install-all! below), and its popups and messages look like the
;; windows: the flavour's colours, a hairline frame, the text font.
(set! *gleui-toast-font* (setting 'font-text "Libertinus Serif"))
(set! *gleui-toast-font-size* (+ 1 (setting 'font-size 11)))
(set! *gleui-toast-bg-color* paper)
(set! *gleui-toast-fg-color* ink)
(set! *gleui-toast-border-color* (if coder? (colour 'accent ink) ink))
(set! *gleui-toast-border-width* 1)
(set! *gleui-toast-border-radius* 0)

;; The key hints' colours.
(set! *theme-text* ink)
(set! *theme-mauve* (colour 'accent ink))
(set! *theme-yellow* (colour 'yellow ink))
(set! *theme-overlay1* (colour 'dim ink))

;; Gliver's launcher and palette (now unbound: s-o is Hubert's programs),
;; key hints, and the notification daemon.
(gleui-install-all!)
(which-key-enable!)

;; `schemium repl gliver`, and Hubert's *repl* page after `,to gliver`, talk
;; to the REPL socket Gliver opens at its start. Gliver answers it in a
;; thread of its own, beside its event loop; tools/repl.scm hands each
;; expression to this procedure instead, which runs it in the loop, in a
;; manage sequence as a key's command is, and waits for the answer. (Kept
;; over a reload of this file, which may be what was asked for.)
(use-modules (ice-9 threads)
             ((gliver river window-manager) #:select (with-manage-sequence)))
(define repl-lock (if (defined? 'repl-lock) repl-lock (make-mutex)))
(define repl-answered (if (defined? 'repl-answered) repl-answered (make-condition-variable)))
(define repl-waiting (if (defined? 'repl-waiting) repl-waiting '()))

(define (repl-in-main-loop thunk)
  "Run THUNK in Gliver's event loop and return its value."
  (let ((job (vector thunk #f #f)))     ; thunk, done?, value
    (with-mutex repl-lock
      (set! repl-waiting (append repl-waiting (list job)))
      (let wait ()
        (unless (vector-ref job 1)
          (wait-condition-variable repl-answered repl-lock)
          (wait))))
    (vector-ref job 2)))

(define (repl-run-waiting)
  (unless (null? repl-waiting)
    (let ((jobs (with-mutex repl-lock
                  (let ((jobs repl-waiting)) (set! repl-waiting '()) jobs))))
      (for-each
       (lambda (job)
         (with-manage-sequence #:dirty? #t
           (let ((value (catch #t (vector-ref job 0)
                          (lambda (key . args) (format #f "~a: ~s~%" key args)))))
             (with-mutex repl-lock
               (vector-set! job 2 value)
               (vector-set! job 1 #t)
               (broadcast-condition-variable repl-answered)))))
       jobs))))
(gliver-hook-add! *manager-tick-hook* 'repl-run-waiting)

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
