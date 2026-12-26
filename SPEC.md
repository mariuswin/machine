# System spec: a Guile desktop where everything is a file

Dec 26, 2026 · Marius

*The user's spec, kept as written. Do not edit it; where the machine
differs, say so in [DEVIATIONS.md](DEVIATIONS.md).*

## Summary

The whole machine is configured in Guile, and its parts share one settings
module. Mail, notes, music, bookmarks and passwords are ordinary files. Each
is a kind: something you can search, open, delete and rename the same way
everywhere.

- Guix builds and configures the machine.
- Gliver is the only program that splits, stacks or tabs, and it has its own
  commands for moving between windows.
- Hubert edits text, shows folders and lists, and holds the shell.
- The shell runs Bash commands inside a Hubert buffer, as eshell does in
  Emacs. Replacing Bash with Gash is a goal for later.
- page is a new, small browser: one window per page, no tabs, and its
  history in a plain file.
- Passwords are age-encrypted files with searchable, non-secret records
  beside them.

Browser history is the only activity that is logged. Windows, commands and
processes are not turned into files.

Rust (Hubert's view), Zig (River) and C++ (WebKit) sit below Guile as
engines. sys, q and page are working names.

## Rules

1. One owner per job. Only Gliver arranges windows. Only kinds define how
   things are searched and acted on.
2. Use the format that already exists. Mail stays mail files, music stays
   audio files. Add a small Guile record only where no format fits.
3. Records are data. Programs parse them with `read` and never `eval` them.
4. Secrets are never plain files and never appear in search results.
5. Plain tools keep working. `ls`, `grep`, `cp` and `git` must be useful on
   every folder.
6. Any part may crash alone. Losing Gliver, Hubert or page must not end the
   session.
7. No forks to begin with. Use Gliver as released, and patch only when
   something needed is impossible.

## How the parts connect

*(A diagram in the original.)*

Window handling and searching your things are separate on purpose. Gliver
knows about windows, kinds know about files, and neither needs the other.

## Kinds

A kind is a folder plus a few Guile functions: how to list its things, which
fields they have, and what open, delete and rename do.

| Kind | Folder | Format | Fields to search |
|---|---|---|---|
| file | anywhere | any | name, folder, size, changed |
| note | ~/notes | Markdown or Org | title, tags, changed, text |
| mail | ~/mail | Maildir, one file per message | from, to, subject, date, tags, text |
| music | ~/music | audio files | artist, album, title, year |
| mark | ~/marks | one small .scm file per bookmark | title, url, tags |
| pass | ~/pass | encrypted .age plus a .scm record | host, user, tags, changed |
| visit | ~/history.scm | one file, one line per page visit | title, url, time |

Fields are read from the files themselves: a note's first heading, a song's
tags, a message's headers. Nothing is copied into a second place that could
go stale.

```scheme
(define-kind 'note
  #:source (files "~/notes" "*.md" "*.org")
  #:fields (lambda (path)
             `((title . ,(first-heading path))
               (tags . ,(note-tags path))))
  #:open   edit-file
  #:delete trash-file
  #:rename rename-file)
```

A bookmark is one record:

```scheme
((kind . mark) (title . "Guile Reference")
 (url . "https://www.gnu.org/software/guile/manual/") (tags . (guile docs)))
```

### Mail

mbsync keeps ~/mail in step with the server and notmuch indexes it. The mail
kind passes searches to notmuch, because a large mailbox needs a real index.
Messages open as text in Hubert, new mail is a Hubert buffer, and msmtp sends
it. HTML-only messages can open in page with remote content blocked.

### Music

mpv plays files and is controlled from Guile through its socket. Reading tags
from thousands of files is slow, so this kind keeps a cache that can be
deleted at any time.

### Notes

Notes are plain files with links between them. "What links here" is a text
search for the note's name.

## Search and actions

q searches any kind. It is a Guile library, `(sys kinds)`, with a thin
command around it, so Hubert's pickers, page and the shell all behave the
same.

```sh
q mail from:anna since:7d            # this week's mail from Anna
q notes tag:guix sort:-changed       # newest Guix notes first
q music artist:simone -x open        # play them
q pass changed:<2025-01-01           # passwords older than 2025
q marks,notes guile                  # two kinds at once
```

- Words match any field, in any order, as in Hubert's orderless search.
- `field:value` narrows one field, `!` negates, and `since:` and `before:`
  take dates or ages.
- Output is a table for people and one record per line in a pipe.
- `-x` runs an action on every match and asks first when there is more than
  one.

The same search in Scheme:

```scheme
(q 'mail (field 'from "anna") (since "7d") (sort-by 'date >))
```

### Three actions for every kind

| Kind | Open | Delete | Rename |
|---|---|---|---|
| file | In Hubert or its app | Trash | Rename |
| note | In Hubert | Trash | Rename and fix links |
| mail | In Hubert | Move to the mail trash | Not available |
| music | Play | Trash | Edit title and artist |
| mark | In page | Trash | Rename |
| pass | Fill or copy | Trash after asking | Rename |
| visit | In page | Remove the line | Not available |

A kind can add its own actions, such as reply and archive for mail or queue
for music.

## Windows, tabs and splits

A tab is a window stacked with others in one Gliver container. Pages, files
and shells can share a stack, and the same keys move between all of them.

Gliver has splits and per-container window stacks, and draws tabs, borders
and the status bar itself. That covers the first version without changes to
Gliver.

Moving between windows is a Gliver command, separate from q and from kinds:

- next and previous window in the stack
- focus the split to the left, right, above or below
- search open windows by title and jump to one
- split, and move a window to another split or stack

If Gliver has no title search, write a small one in its init.scm.

New windows open in the focused stack. Hubert and page only open windows.
They never ask for a position, so no messages between programs are needed.

Known limit: River keeps the session alive when a window manager crashes, but
Gliver loses the arrangement on restart. Accept this for now.

Windows can become a kind later if Gliver turns out to report window events.
Nothing else in this design depends on it.

## Hubert

Hubert keeps its architecture: Rust draws and handles built-in keys, and
Scheme runs on its own thread. Two things change: Chez becomes Guile, and one
window becomes many.

### Chez to Guile

The reason for the switch is sharing. In Guile, Hubert loads the same
settings and kinds as the rest of the machine, can use Guix's own modules,
and can run Gash once that is ready.

Replace chez-sys/ and chez/ with guile-sys/ and guile/ behind the same
boundary: guarded calls, plain data both ways.

- Errors stop in C. Guile's non-local exits must not jump over Rust frames,
  so the C shim catches everything and returns a result.
- Rust never holds a Guile object. Values are copied to plain data, so the
  garbage collector cannot free something Rust still uses.
- Waiting commands use prompts. pick and read-string suspend through Guile's
  delimited continuations. Those cannot be captured across a C call, so the
  event loop must itself be Scheme.
- Compile ahead of time. Guile compiles more slowly than Chez. Ship the
  built-in files as .go files and measure start-up against today's 40 ms.
- Keep the public API. define-command, bind!, pick, set-option! and the rest
  keep their names, so an init.scm changes only where it uses Chez's own
  procedures.

### One process, many windows

- Each window shows one view of one buffer. Cursor, selection and scroll
  position belong to the view; text and undo belong to the buffer.
- `hubert FILE` hands the file to the running process, which opens a window.
- To split, open another window on the same buffer. Gliver places it.
- Several folder views can be open at once. Today a second folder reuses the
  first.
- Pickers, completion and dialogs stay inside the window.
- Ctrl+W closes the view and asks about unsaved changes only when it is the
  buffer's last one.

### Folders become the general list view

The file browser gains a second source: a search. The result is a read-only
text buffer with one item per line, where marking, Enter, Delete and F2 run
the kind's actions.

```scheme
(define-command (inbox)
  "Unread mail, newest first."
  (open-query "mail tag:unread sort:-date"))

(define-command (find-anything)
  "Search notes, mail, music and bookmarks together."
  (let ((r (pick "Find" 'items (q->candidates "notes,mail,music,marks"))))
    (when r (act 'open r))))
```

Recent files, folders and open buffers stay as they are in Hubert today.

## Shell

The shell is a Hubert buffer, like eshell in Emacs. You type a line, the
output appears as ordinary text, and every editor command works on it:
search, selection, copying, opening a path under the cursor.

```
~/projects/hubert $ git status --short
 M app/src/main.rs
~/projects/hubert $ (length (q 'notes (field 'tags "guix")))
14
~/projects/hubert $ q mail since:1d
```

- A line that starts with `(` is Guile. Any other line goes to Bash.
- Output arrives as it is produced. Ctrl+C with no selection stops the
  command.
- Several shells can be open, each in its own window.

### Configured in Scheme

Hubert owns the prompt, aliases, command history and completion, and sends
only the finished line to Bash. All of it is set in init.scm:

```scheme
(set-option! 'shell-prompt (lambda (dir status) (format #f "~a $ " dir)))
(define-alias "gs" "git status --short")
(define-shell-command (note title)
  "Start a new note."
  (edit-file (string-append "~/notes/" title ".md")))
```

Each shell buffer keeps one Bash process running, so cd, variables and
functions last between lines. Guile lines run in a separate Guile process in
the same folder, where a mistake cannot hurt the editor.

### Full-screen programs

Programs such as htop and vim cannot draw in a text buffer. They get an
ordinary terminal window, for example foot, opened by a Gliver key and placed
like any other window. Programs on a short list open there by themselves:

```scheme
(set-option! 'full-screen-programs '("htop" "vim" "less"))
```

### Later: Gash instead of Bash

Gash would make the shell Guile all the way down. Since version 0.3.0 it is a
language inside Guile: `,L sh` switches a Guile prompt to shell syntax.
Hubert could load it as a library, without a fork and without a configuration
file of its own.

It is not ready yet. Its README calls it extremely limited and slow, and
advises against using it as your shell.

To keep the switch cheap, Hubert reaches Bash through one small interface:
run a line, stream its output, stop it, report the folder and exit status.
Try Gash behind that interface when a new version appears, and switch once it
handles a normal week of your commands.

Bash stays the login shell and /bin/sh. The Linux text console with Bash is
the way in when Hubert is broken.

## Browser

Build page: a small Guile program that puts one WebKitGTK view in one window.
Nothing available fits as it is.

| Option | Guile | One window per page | Problem |
|---|---|---|---|
| page (new) | Yes | Yes | You maintain it |
| Nomad | Yes | No | Removed from Guix in September 2025 |
| surf | No, C | Yes | Controlled through X11 window properties |
| qutebrowser | No, Python | With tabs_are_windows | Keeps its own history and bookmarks |

page uses G-Golf, the Guile bindings for GNOME libraries, with GTK 4 and
WebKitGTK 6.0.

### Behaviour

- No browser chrome. No tab bar, address bar, bookmark menu or history page.
- Opening: one key shows a picker over bookmarks and history. Text that
  matches none is a URL or a web search.
- New windows: Ctrl+click and links that ask for a new tab open a new window,
  which Gliver puts in the same stack.
- Back and forward work within a window, because many sites depend on them.
  The list lives in memory and ends with the window.
- History is one file. Each page you load adds a line with time, title and
  URL to ~/history.scm. You search it and delete from it like any other kind,
  and page has no history view of its own.
- Bookmark: one key writes a file to ~/marks. Its folders are your bookmark
  folders.
- Downloads go to ~/downloads as ordinary files.

```scheme
;; ~/.config/page/init.scm
(bind! page-map "Ctrl+KeyD" 'mark-page)
(bind! page-map "Ctrl+KeyL" 'go-to)
(site "news.example" #:javascript #f)
(site "*.bank.example" #:history #f)     ; never record these
```

### Cookies and cache

Cookies, cache and site storage are databases owned by WebKit, in one folder
per profile. They persist, so you stay logged in to sites. A command clears
them for one site or all.

### When a site does not work

Expect problems with DRM video and some heavy web apps. The open-elsewhere
command opens the current URL in a second browser inside a Guix container.

## Passwords

Use passage, packaged in Guix as pass-age. It stores one age-encrypted file
per secret in ordinary folders, so it works as a kind. Set PASSAGE_DIR to
~/pass.

```
pass/
├── .age-recipients
└── github.com/
    ├── anna.age      the secret, encrypted
    └── anna.scm      searchable, contains no secret
```

```scheme
((kind . pass) (host . "github.com") (user . "anna")
 (changed . "2026-11-02") (tags . (work)))
```

`q pass changed:<2025-01-01` then finds old passwords without decrypting
anything.

### Filling a login

1. You press the fill key in page.
2. page looks for records whose host equals the page's real host. It never
   matches on the title, and requires HTTPS.
3. You choose an entry and confirm it. Nothing is filled without a key press.
4. The secret goes from age through a pipe into the page. It never touches a
   file or the clipboard.

For other programs, `sys pass copy` uses the clipboard, clears it after 45
seconds, and marks it as sensitive for clipboard managers.

### Unlocking

A YubiKey through age-plugin-yubikey is the recommended setup, with a second
recipient kept offline as a backup. Without one, protect the identity file
with a passphrase. A small agent then holds the unlocked identity for 15
minutes and drops it when the screen locks. Guile cannot reliably wipe
memory, so write that agent in Rust or C.

### What is visible

File names and .scm records show which sites you use and under which names.
Full-disk encryption covers a stolen laptop. If that is not enough, for
example when syncing to someone else's server, encrypt the names as well and
give up plain search on them.

Hubert opens .age files from this folder with undo history, backups and the
recent-files list turned off for that buffer.

## Guix

One repository holds the whole machine and doubles as a Guix channel.

```
machine/
├── channels.scm           pinned Guix revision
├── system.scm             kernel, disks, users, services
├── home.scm               packages, services, config files
├── my/
│   ├── settings.scm       fonts, colours, shared keys
│   └── packages.scm       hubert, page, sys, gliver
├── sys/
│   └── kinds.scm          search, actions, the built-in kinds
└── config/
    ├── gliver/init.scm
    ├── hubert/init.scm    editor and shell
    └── page/init.scm
```

my/settings.scm is imported by every program, so a font or colour is set
once:

```scheme
(define-module (my settings)
  #:export (font-text font-code theme))

(define font-text "Libertinus Serif")
(define font-code "Cascadia Code")
(define theme 'paper-light)
```

Guix Home links the files in config/ into place. It also generates the
configuration of mbsync, msmtp and notmuch from Guile, since those programs
have their own formats.

### Packaging work

| Package | State | Work |
|---|---|---|
| Gliver | Pull request open, not merged | Copy the definition until it lands |
| Hubert | Nix flake; Guix manifest untested | Rust dependencies, patched GPUI backend, tree-sitter grammars |
| page, sys | New | Small Guile packages |
| foot, pass-age, WebKitGTK, G-Golf, isync, notmuch | Packaged | None expected |

Use one Guile version for everything. Compiled .go files are tied to it, and
mixing versions causes slow recompiling or load errors.

Services: `river -c gliver` starts from the login manager. Shepherd runs the
password agent and fetches mail every few minutes. The system also needs
xdg-desktop-portal with its wlr backend, because Hubert's file dialogs and
screen sharing use portals, and a separate screen locker, which Gliver does
not have yet.

## Failure and security

| If this fails | What happens | Recovery |
|---|---|---|
| Gliver | Windows stay open, the arrangement is lost | Restart loop, then arrange again by hand |
| Hubert | Editor and shell windows close | Restart; unsaved text needs a recovery file, which must be added |
| page | All pages close | Reopen from history |
| River | The session ends | Log in again |
| my/settings.scm has an error | Every program is affected | Each falls back to built-in defaults and shows the error; Guix rolls back |
| A .scm record is damaged | q skips it and names the file | Fix it in Hubert |

Hubert now holds the shell too, so a Hubert crash also stops commands running
in it. Start long jobs as Shepherd services or with setsid.

### Security rules

- Mail subjects, page titles and song tags are written by strangers. Write
  records with `write`, never by joining strings, and strip control
  characters before showing them.
- Web pages have no route to q, the shell or your folders. WebKit's process
  sandbox stays on.
- Gliver's REPL socket runs any code it receives. Keep it readable by you
  only.
- Run untrusted programs in `guix shell --container` without ~/pass and
  ~/mail.
- ~/pass, ~/marks and ~/notes may go in git. Mail and music need an ordinary
  backup.

## Build order

Each step is useful alone, and the riskiest questions come early.

| Step | Build | Done when |
|---|---|---|
| 1 | Guix machine with River, Gliver, and an ordinary browser and terminal for now | You work in it for a week |
| 2 | Hubert on Guile, one window | Existing tests pass, scrolling still meets 120 Hz, start-up is within 100 ms of the Chez version |
| 3 | Hubert with many windows | Two windows edit one buffer, arranged by Gliver |
| 4 | Shell buffer running Bash | You do a week's work in it and open the terminal only for full-screen programs |
| 5 | Kinds and q, with files, notes and bookmarks | One picker finds all three, and rename works from a list |
| 6 | Password kind, copying to the clipboard | No secret appears in search results or on disk |
| 7 | page with bookmarks, history and password filling | It is your browser for a week, and a look-alike host is refused |
| 8 | Mail kind | You read, answer and archive a week of mail in Hubert |
| 9 | Music kind | You find and play an album without leaving Hubert |

Before step 2, spend a day on a trial: a Rust program that starts Guile on a
thread, catches an error, and suspends a command for a picker. If that fails,
run Guile as a separate process and send the same plain data over a socket.

Future goal: move the shell from Bash to Gash when Gash is good enough. No
step above depends on it.

## Open decisions

- [ ] Does anything in DEVIATIONS.md still stand against Guile? Hubert is
  returning to Guile to share code with the system. The file records why it
  left, so read it before step 2.
- [ ] Does the hardware run on Guix's free kernel? Hubert's test laptop has
  an NVIDIA Quadro T2000. Check graphics, Wi-Fi and firmware first.
- [ ] Do you need passkeys? Test WebKitGTK on your important sites before
  step 7.
- [ ] Can Gliver report window events? Only matters if windows should become
  a kind.

## Sources

- Gliver README, Codeberg and GitHub mirror
- Guix pull request for Gliver
- River: separating the compositor and window manager
- Gash README, manual page and 0.3.0 release notes
- Nomad's removal from Guix
- passage README
- Hubert README, supplied with the request
