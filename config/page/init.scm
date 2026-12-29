;;; page: ~/.config/page/init.scm (linked there by Guix Home).
;;;
;;; page has no browser chrome. Ctrl+L opens the picker over bookmarks
;;; (~/marks) and history (~/history.scm); text that matches none is a URL
;;; or a web search. Ctrl+Shift+P lists every command. Fonts and the paper
;;; and ink colours come from (my settings).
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

;; A private overlay's additions (sites, a search engine of your own):
;; ~/.config/page/private.scm (private/config/page/private.scm in the
;; checkout), if any.
(let ((private (string-append (or (getenv "XDG_CONFIG_HOME")
                                  (string-append (getenv "HOME") "/.config"))
                              "/page/private.scm")))
  (when (file-exists? private)
    (load private)))
