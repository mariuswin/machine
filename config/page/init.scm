;;; page: ~/.config/page/init.scm (linked there by Guix Home).
;;;
;;; page has no browser chrome. Ctrl+L opens the picker over bookmarks
;;; (~/marks) and history (~/history.scm); text that matches none is a URL
;;; or a web search. Ctrl+Shift+P lists every command. Fonts and the paper
;;; and ink colours come from (my settings).
;;;
;;; This file runs in a module that sees (page config) and (page browser).
;;; An error here is shown in the first window and page starts anyway.

;; The spec's keys (page's defaults, written out so they are easy to move).
(bind! page-map "Ctrl+KeyD" 'mark-page)
(bind! page-map "Ctrl+KeyL" 'go-to)

;; Per-site rules: a later rule wins; "*.example" also matches example
;; itself.
;; (site "news.example" #:javascript #f)
;; (site "*.bank.example" #:history #f)     ; never record these

;; Web search for text that is not a URL (DuckDuckGo by default).
;; (set-option! 'search-url "https://duckduckgo.com/?q=%s")
