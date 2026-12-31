;;; page: ~/.config/page/init.scm (linked there by Guix Home).
;;;
;;; page has no browser chrome. Ctrl+L asks for an address or a web search;
;;; Ctrl+Shift+P lists every command, `bookmarks` (~/marks) and `history`
;;; (~/history.scm) among them, in the same picker as Hubert's. Fonts and
;;; colours come from (my settings).
;;;
;;; This file runs in a module that sees (page config) and (page browser).
;;; An error here is shown in the first window and page starts anyway.

;; page's default keys, written out so they are easy to move.
(bind! page-map "Ctrl+KeyD" 'mark-page)
(bind! page-map "Ctrl+KeyL" 'go-to)

;; Per-site rules: a later rule wins; "*.example" also matches example
;; itself.
;; (site "news.example" #:javascript #f)
;; (site "*.bank.example" #:history #f)     ; never record these

;; Web search for text that is not a URL (DuckDuckGo by default).
;; (set-option! 'search-url "https://duckduckgo.com/?q=%s")

;; A dark flavour of (my settings): sites that have a dark look show it, and
;; so do GTK's own parts. (WebKit asks GTK's settings, not GTK_THEME; they
;; exist once GTK has started.)
(let ((settings (false-if-exception (resolve-interface '(my settings)))))
  (when (and settings (module-ref settings 'dark? #f))
    (use-modules (g-golf))
    (gi-import-by-name "Gtk" "init" #:version "4.0")
    (gi-import-by-name "Gtk" "Settings" #:version "4.0")
    (gtk-init)
    (slot-set! (gtk-settings-get-default) 'gtk-application-prefer-dark-theme #t)))

;; A private overlay's additions (sites, a search engine of your own):
;; ~/.config/page/private.scm (private/config/page/private.scm in the
;; checkout), if any.
(let ((private (string-append (or (getenv "XDG_CONFIG_HOME")
                                  (string-append (getenv "HOME") "/.config"))
                              "/page/private.scm")))
  (when (file-exists? private)
    (load private)))
