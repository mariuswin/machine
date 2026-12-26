;;; Gliver: ~/.config/gliver/init.scm (linked there by Guix Home).
;;;
;;; Gliver alone arranges windows: splits, stacks (tabs) and moving
;;; between them. Hubert and page only open windows; new ones go into the
;;; focused stack. Keys: Gliver's defaults (s- is the Super key); s-SPC h ?
;;; lists them.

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

;; Borders and tabs: a tab is a window stacked with others in one container.
(container-border-enable!)
(container-tab-indicator-enable!)

;; Launcher and palette (s-SPC), and key hints.
(gleui-install-all!)
(which-key-enable!)

(define main-statusbar
  (make-statusbar
   #:modules-center
   (list (make-module-date #:formats '("%a %d %b  %H:%M")))))
(statusbar-assign-all! main-statusbar)
(statusbar-enable!)
