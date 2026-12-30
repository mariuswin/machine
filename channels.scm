;; The pinned channels: the Guix revision the machine is built from; parti,
;; which turns disk.scm into the file systems of system.scm; and nonguix,
;; for the standard Linux kernel, firmware and CPU microcode (system.scm
;; uses it unless host.scm says (libre . #t)).
;; `schemium update` moves all three to their newest commits and keeps the
;; next line (Hubert shows the Guix pin's age once it is a month old).
;; Guix commit of 2026-12-23
(list (channel
       (name 'guix)
       (url "https://codeberg.org/guix/guix.git")
       (branch "master")
       (commit "1da9776363592cb256c01a77f5f7c642b7ce3797")
       (introduction
        (make-channel-introduction
         "9edb3f66fd807b096b48283debdcddccfea34bad"
         (openpgp-fingerprint
          "BBB0 2DDF 2CEA F6A8 0D1D  E643 A2A0 6DF2 A33A 54FA"))))
      (channel
       (name 'parti)
       (url "https://github.com/mariuswin/parti")
       (branch "main")
       (commit "98c37a4b1a7c2a60362f698e6d81933e2f08c94a"))
      (channel
       (name 'nonguix)
       (url "https://gitlab.com/nonguix/nonguix")
       (branch "master")
       (commit "2bd10bd1021455050cd0889e265ed715b9c872d6")
       (introduction
        (make-channel-introduction
         "897c1a470da759236cc11798f4e0a5f7d4d59fbc"
         (openpgp-fingerprint
          "2A39 3FFF 68F4 EF7A 3D29  12AF 6F51 20A0 22FB B2D5")))))
