;;; (my rust): Rust newer than the pinned Guix has, for Hubert.
;;;
;;; Hubert's GPUI needs Rust 1.100; the Guix in channels.scm stops at 1.98.
;;; Guix builds each Rust with the one before it (rust-bootstrapped-package),
;;; so 1.99 and 1.100 follow the same way. Like Guix's own intermediate
;;; Rusts they are for building, not for a profile. Drop this module once
;;; Guix has Rust >= 1.100.

(define-module (my rust)
  #:use-module (guix packages)
  #:use-module (gnu packages rust)
  #:export (rust-1.99 rust-1.100))

(define rust-bootstrapped-package
  (@@ (gnu packages rust) rust-bootstrapped-package))

;; What Guix's rust-1.98 snippet removes, by pattern instead of by exact
;; vendored version, so it fits the next releases too: LLVM, bundled C
;; libraries and prebuilt binaries; nghttp2 comes from Guix; tempfile uses
;; rustix's libc backend.
(define %unbundle-snippet
  '(begin
     (define (vendored prefix)
       (map (lambda (name) (string-append "vendor/" name))
            (scandir "vendor"
                     (lambda (name)
                       (and (string-prefix? prefix name)
                            (char-numeric?
                             (string-ref name (string-length prefix))))))))
     (define (remove-in prefix sub)
       (for-each (lambda (dir)
                   (let ((path (string-append dir "/" sub)))
                     (when (file-exists? path)
                       (delete-file-recursively path))))
                 (vendored prefix)))
     (delete-file-recursively "src/llvm-project")
     (remove-in "curl-sys-" "curl")
     (remove-in "jemalloc-sys-" "jemalloc")
     (remove-in "tikv-jemalloc-sys-" "jemalloc")
     (remove-in "libffi-sys-" "libffi")
     (remove-in "libmimalloc-sys-" "c_src/mimalloc")
     (remove-in "libz-sys-" "src/zlib")
     (remove-in "openssl-src-" "openssl")
     (for-each delete-file (find-files "vendor" "\\.(a|dll|exe|lib)$"))
     (for-each (lambda (dir)
                 (when (file-exists? (string-append dir "/nghttp2"))
                   (delete-file-recursively (string-append dir "/nghttp2")))
                 (call-with-output-file (string-append dir "/build.rs")
                   (lambda (port)
                     (display "fn main() {
    println!(\"cargo:rustc-link-lib=nghttp2\");
}
" port))))
               (vendored "libnghttp2-sys-"))
     (for-each (lambda (dir)
                 (substitute* (string-append dir "/Cargo.toml")
                   (("features = \\[\"fs\"" all)
                    (string-append all ", \"use-libc\""))))
               (vendored "tempfile-"))))

(define (next-rust base version checksum)
  (let ((rust (rust-bootstrapped-package base version checksum)))
    (package
      (inherit rust)
      (source
       (origin
         (inherit (package-source rust))
         (modules '((guix build utils) (ice-9 ftw)))
         (snippet %unbundle-snippet))))))

(define rust-1.99
  (next-rust rust-1.98 "1.99.1"
             "0p140ayrqa10yx2djvwh729n670jdld838kqdgdcx4dl9p3bnmnv"))

(define rust-1.100
  (next-rust rust-1.99 "1.100.1"
             "047pdgyvl53z06i3r8s0vy2wc3zw4w2j0nk8ncngddbpn4cyb9k7"))
