;;; keepass-to-passage.scm: copy a KeePassXC database into passage (~/pass).
;;;
;;;   guix shell keepassxc age pass-age guile -- \
;;;     guile tools/keepass-to-passage.scm ~/Phone/Passwords.kdbx [--key-file F]
;;;
;;; keepassxc-cli asks for the master password and exports the database
;;; decrypted, as XML, into a pipe: nothing decrypted is written to disk,
;;; and nothing secret is printed. For every entry with a password:
;;;
;;;   ~/pass/HOST/USER.age   the password, then the notes, encrypted (passage)
;;;   ~/pass/HOST/USER.scm   the record page and q read, without a secret:
;;;                          ((kind . pass) (host . "github.com") (user . "anna")
;;;                           (changed . "2026-11-02") (tags . (work)))
;;;
;;; HOST is the URL's host; an entry without a URL goes to GROUP/TITLE. An
;;; entry with the attributes service=pi and provider=NAME (the keys Schemer
;;; finds through the Secret Service) also goes to api/NAME, where Schemer
;;; reads it. The recycle bin is skipped, and so are names that already
;;; exist in ~/pass. Attachments are not copied (their number is printed).
;;;
;;; Without ~/.passage/identities it makes one (age-keygen) and writes its
;;; public key to ~/pass/.age-recipients. That identity is a plain file:
;;; whoever reads it reads your passwords, so it relies on the disk's
;;; encryption.
;;;
;;; Testing: --xml FILE reads an export from FILE instead of keepassxc-cli
;;; ("-" for stdin); --dry-run prints what would be written.

(use-modules (ice-9 match)
             (ice-9 popen)
             (ice-9 rdelim)
             (ice-9 regex)
             (srfi srfi-1)
             (sxml simple))

(define (home) (getenv "HOME"))
(define pass-dir (or (getenv "PASSAGE_DIR") (string-append (home) "/pass")))
(define identities
  (or (getenv "PASSAGE_IDENTITIES_FILE") (string-append (home) "/.passage/identities")))

(define (die fmt . args)
  (apply format (current-error-port) (string-append "keepass-to-passage: " fmt "~%") args)
  (exit 1))

;;; ----- the export -----------------------------------------------------------

(define (children node tag)
  (filter (lambda (c) (and (pair? c) (eq? (car c) tag))) (cdr node)))

(define (child node tag)
  (let ((c (children node tag))) (and (pair? c) (car c))))

(define (text node)
  ;; The text of NODE, ignoring attributes (@ ...).
  (if node
      (string-concatenate
       (filter string? (remove (lambda (c) (and (pair? c) (eq? (car c) '@))) (cdr node))))
      ""))

(define (strings entry)
  ;; An entry's String fields as an alist, ("Title" . "...") and so on.
  (map (lambda (s) (cons (text (child s 'Key)) (text (child s 'Value))))
       (children entry 'String)))

(define (field entry key)
  (let ((p (assoc key (strings entry)))) (if p (cdr p) "")))

(define (read-export port)
  (let ((doc (xml->sxml port #:trim-whitespace? #t)))
    (or (find (lambda (c) (and (pair? c) (eq? (car c) 'KeePassFile))) (cdr doc))
        (die "not a KeePass export"))))

(define (entries file)
  ;; (group-path entry) for every entry outside the recycle bin.
  (let* ((meta (child file 'Meta))
         (bin (and meta (text (child meta 'RecycleBinUUID))))
         (root (child (child file 'Root) 'Group)))
    (let walk ((group root) (path '()) (top? #t))
      (if (and bin (not (string-null? bin)) (equal? (text (child group 'UUID)) bin))
          '()
          (let ((path (if top? path (append path (list (text (child group 'Name)))))))
            (append (map (lambda (e) (list path e)) (children group 'Entry))
                    (append-map (lambda (g) (walk g path #f)) (children group 'Group))))))))

;;; ----- names ------------------------------------------------------------------

(define (clean s)
  ;; One path component: no slashes, no leading dots, no control characters.
  (let* ((s (string-map (lambda (c) (if (or (char=? c #\/) (< (char->integer c) 32)) #\- c)) s))
         (s (string-trim-both s))
         (s (string-trim s #\.)))
    (if (string-null? s) "entry" s)))

(define (url-host url)
  (let ((m (string-match "^([a-zA-Z][a-zA-Z0-9+.-]*://)?([^/:?#@]+@)?([^/:?#]+)" url)))
    (and m (not (string-null? (match:substring m 3)))
         (string-downcase (match:substring m 3)))))

(define (entry-name path entry)
  (let ((host (url-host (field entry "URL")))
        (user (field entry "UserName"))
        (title (field entry "Title")))
    (if host
        (string-append (clean host) "/" (clean (if (string-null? user) title user)))
        (string-join (map clean (append path (list title))) "/"))))

(define (exists? name)
  (file-exists? (string-append pass-dir "/" name ".age")))

(define (unique name taken)
  ;; Two entries of this import with one name: the second gets "-2".
  (let loop ((n 1))
    (let ((candidate (if (= n 1) name (format #f "~a-~a" name n))))
      (if (or (member candidate taken) (exists? candidate))
          (loop (+ n 1))
          candidate))))

;;; ----- writing ----------------------------------------------------------------

(define (run . args)
  (unless (zero? (status:exit-val (apply system* args)))
    (die "~a failed" (car args))))

(define (ensure-identity!)
  (unless (file-exists? identities)
    (run "mkdir" "-p" (dirname identities))
    (run "age-keygen" "-o" identities)
    (chmod identities #o600)
    (format #t "made the age identity ~a~%" identities))
  (let ((recipients (string-append pass-dir "/.age-recipients")))
    (unless (file-exists? recipients)
      (run "mkdir" "-p" pass-dir)
      (let* ((p (open-pipe* OPEN_READ "age-keygen" "-y" identities))
             (key (read-line p)))
        (close-pipe p)
        (call-with-output-file recipients (lambda (o) (display key o) (newline o))))
      (format #t "wrote ~a~%" recipients))))

(define (insert! name secret)
  ;; passage reads the secret from the pipe; it never reaches a file
  ;; unencrypted.
  (let ((p (open-pipe* OPEN_WRITE "env" (string-append "PASSAGE_DIR=" pass-dir)
                       "sh" "-c" "exec passage insert -m \"$1\" >/dev/null" "sh" name)))
    (display secret p)
    (unless (zero? (status:exit-val (close-pipe p)))
      (die "passage insert ~a failed" name))))

(define (write-record! name host user changed tags)
  (call-with-output-file (string-append pass-dir "/" name ".scm")
    (lambda (o)
      (write `((kind . pass)
               ,@(if host `((host . ,host)) '())
               ,@(if (string-null? user) '() `((user . ,user)))
               ,@(if changed `((changed . ,changed)) '())
               ,@(if (null? tags) '() `((tags . ,tags))))
             o)
      (newline o))))

(define (entry-tags path entry)
  (delete-duplicates
   (map (lambda (t) (string->symbol (string-downcase (clean t))))
        (append path
                (filter (lambda (s) (not (string-null? s)))
                        (map string-trim-both
                             (string-split (text (child entry 'Tags)) #\;)))))))

(define (entry-changed entry)
  (let* ((times (child entry 'Times))
         (t (and times (text (child times 'LastModificationTime)))))
    (and t (>= (string-length t) 10) (string-match "^[0-9]{4}-" t) (substring t 0 10))))

;;; ----- main -------------------------------------------------------------------

(define (main args)
  (let loop ((args args) (db #f) (key-file #f) (xml #f) (dry? #f))
    (match args
      (("--key-file" f . rest) (loop rest db f xml dry?))
      (("--xml" f . rest) (loop rest db key-file f dry?))
      (("--dry-run" . rest) (loop rest db key-file xml #t))
      ((f . rest) (loop rest f key-file xml dry?))
      (()
       (unless (or db xml) (die "usage: keepass-to-passage.scm DATABASE.kdbx [--key-file F]"))
       (let* ((port (cond ((equal? xml "-") (current-input-port))
                          (xml (open-input-file xml))
                          (else (apply open-pipe* OPEN_READ "keepassxc-cli" "export" "-f" "xml"
                                       (append (if key-file (list "-k" key-file) '()) (list db))))))
              (file (read-export port))
              (all (entries file)))
         (when (and (not xml) (port? port)) (close-pipe port))
         (unless dry? (ensure-identity!))
         (let copy ((todo all) (taken '()) (copied 0) (skipped 0) (there 0) (attachments 0))
           (match todo
             (()
              (format #t "~a copied, ~a already in ~a, ~a without a password skipped, ~a attachments not copied~%"
                      copied there pass-dir skipped attachments))
             (((path entry) . rest)
              (let ((password (field entry "Password"))
                    (n-attach (length (children entry 'Binary))))
                (cond
                 ((string-null? password)
                  (copy rest taken copied (+ skipped 1) there (+ attachments n-attach)))
                 ;; Already copied (an earlier run): left as it is.
                 ((and (not (member (entry-name path entry) taken)) (exists? (entry-name path entry)))
                  (copy rest (cons (entry-name path entry) taken) copied skipped (+ there 1)
                        (+ attachments n-attach)))
                 (else
                    (let* ((name (unique (entry-name path entry) taken))
                           (notes (field entry "Notes"))
                           (secret (string-append password "\n"
                                                  (if (string-null? notes) "" (string-append notes "\n"))))
                           (attrs (strings entry))
                           (provider (and (equal? (assoc-ref attrs "service") "pi")
                                          (assoc-ref attrs "provider")))
                           (api (and provider (string-append "api/" (clean provider))))
                           (api (and api (not (file-exists? (string-append pass-dir "/" api ".age")))
                                     (not (member api taken)) api)))
                      (format #t "~a~a~%" name (if api (string-append "  and " api) ""))
                      (unless dry?
                        (insert! name secret)
                        (write-record! name (url-host (field entry "URL")) (field entry "UserName")
                                       (entry-changed entry) (entry-tags path entry))
                        (when api (insert! api (string-append password "\n"))))
                      (copy rest (append (if api (list api) '()) (cons name taken))
                            (+ copied 1) skipped there (+ attachments n-attach))))))))))))))

(main (cdr (command-line)))
