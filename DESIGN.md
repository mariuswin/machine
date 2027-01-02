# Schemium: design

A Guile desktop where everything is a file. This document describes the
machine as it is and, marked as such, what is still to come. It is kept up
to date with the code; how it got here is in the git history.

## Summary

The whole machine is configured in Guile, and its parts share one settings
module. Mail, notes, music, bookmarks and passwords are ordinary files. Each
is a kind: something you can search, open, delete and rename the same way
everywhere.

- Guix builds and configures the machine, from this one repository.
- Gliver is the only program that splits, stacks or tabs, and it has its own
  commands for moving between windows.
- Hubert edits text, shows folders and lists, and will hold the shell.
- The shell will run Bash commands inside a Hubert buffer, as eshell does in
  Emacs. Replacing Bash with Gash is a goal for later.
- page is the browser: one window per page, no tabs, and its history in a
  plain file.
- Passwords are age-encrypted files with searchable, non-secret records
  beside them.

Browser history is the only activity that is logged. Windows, commands and
processes are not turned into files.

Rust (Hubert's view), Zig (River) and C++ (WebKit) sit below Guile as
engines. sys and q are working names.

## Rules

1. One owner per job. Only Gliver arranges windows. Only kinds define how
   things are searched and acted on.
2. Use the format that already exists. Mail stays mail files, music stays
   audio files, a desktop entry stays a `.desktop` file. Add a small Guile
   record only where no format fits.
3. Records are data. Programs parse them with `read` and never `eval` them.
4. Secrets are never plain files and never appear in search results.
5. Plain tools keep working. `ls`, `grep`, `cp` and `git` must be useful on
   every folder.
6. Any part may crash alone. Losing Gliver, Hubert or page must not end the
   session.
7. No forks to begin with. Use Gliver as released, and patch only when
   something needed is impossible.

## Application model: no hidden tabs

Use one Gliver window per place you deliberately keep open, not per file
visited. Follow a link or definition in the current window and use Back
and Forward to retrace your steps. To keep two places open independently,
use two windows. Gliver switches, stacks and arranges them.

Programs may keep buffers for undo, drafts and cursor positions. Unsaved
work must stay discoverable without learning a second tab system.

A command can find a destination without owning the way back. For example,
`next-proposal` should find the edit and open or focus its document window.
Switching back to the chat through Gliver should leave the draft and
reading position intact, without requiring `agent-show`.

Before adding a new place, explain how to open it, find it again, return,
put it beside something else and close it using existing controls.

## How the parts connect

Window handling and searching your things are separate on purpose. Gliver
knows about windows, kinds know about files, and neither needs the other.
Programs share fonts, colours and keys through `(my settings)`, and each
starts with its own defaults when that module fails to load.

## The machine

### Installing

`install.sh` runs on the official Guix installation image (1.5.0 or
later). It partitions with [parti](https://github.com/mariuswin/parti): an
EFI system partition (or a BIOS boot partition) and a LUKS2 volume holding
btrfs with the subvolumes `@root` and `@home`. parti is a Guix channel, so
`system.scm` loads the disk description through `(parti guix)` and
`disk.scm` is the only description of the disks. There is no swap: swap
outside the encrypted volume would leak memory to disk.

The installation image's River is too old for Gliver (0.3.12; Gliver needs
0.4 or later), so the installer builds the system with the Guix revision
pinned in `channels.scm` (River 0.5.1), through `guix time-machine`.

The passwords typed during installation are hashed on the installer and
written to a root-only file, `/etc/schemium-passwords`, that the first boot
reads with `chpasswd -e` and deletes, so they never enter the
world-readable store. The first boot also locks root; the user is in
`wheel` and uses `sudo`.

The installer also asks for the user's full name and e-mail address (both
may stay empty), for git. It builds the system from a copy of the
repository in `/var/lib/schemium-checkout`, because the user's home does not
exist before the first boot; the first boot (`first-boot-checkout` in
`system.scm`) moves it to `~/schemium` and gives it to the user.

**The image.** `nix run .#iso` (`tools/iso.sh`) builds an installation image
from `installer.scm`: Guix's `make-installation-os` with the pinned Guix as
its Guix, the standard kernel and firmware, NetworkManager, this repository,
parti, and the closure of a whole Schemium as a garbage-collector root, so
`install-schemium` (install.sh with `SCHEMIUM_ISO=yes`) finds nearly
everything in the image's store. Only what depends on the answers (names,
disks, menus) is built during the install.

It is made on a machine without Guix: guix-daemon runs in a bubblewrap
sandbox as an ordinary user, with a store of its own mounted at
`/gnu/store`. The image is built for a made-up machine (`host.scm`,
`disk.scm` written by the script) from the files git knows, so nothing
private gets onto it.

### The repository

The repository is an ordinary git checkout owned by the user, `~/schemium`
(the place is recorded as `checkout` in `host.scm`). Its `bin` folder is on
`PATH`, so `schemium reconfigure` rebuilds system and home in one go: it
fetches the Guix pinned in `channels.scm` as the user (`guix pull -p
~/.cache/schemium/guix`) and uses `sudo` only to switch, with that Guix's
`guix system reconfigure`. Root fetches nothing and owns nothing in the
checkout. `schemium upgrade` is `git pull --ff-only`, the new commits'
subjects, a build, and a reconfigure only if it built; otherwise the
checkout goes back to the commit before (`git reset --keep`), so the user
can still reconfigure. Run as root (a rescue shell), `schemium reconfigure` falls back to
`guix time-machine`. The repository doubles as a Guix channel
(`.guix-channel`), so another configuration can use `(my packages)`.

```
schemium/
├── channels.scm           pinned Guix, parti and nonguix
├── system.scm             kernel, disks, users, greetd, services
├── home.scm               packages, services, config files (Guix Home)
├── install.sh             the installer
├── installer.scm          the installation image: `nix run .#iso`
├── bin/
│   ├── schemium           reconfigure, build, update, rollback
│   └── dev                a command in a project's Guix environment
├── my/
│   ├── settings.scm       fonts, colours, terminal, keyboard
│   ├── packages.scm       gliver, page, hubert
│   ├── rust.scm           Rust 1.99 and 1.100 for Hubert
│   ├── rust-crates.scm    Hubert's crates (generated)
│   ├── helix-grammars.scm tree-sitter grammars (generated)
│   └── nonguix.pub        nonguix's substitute key
├── modules/              Guix's load path (-L): only a link to my/, since Guix
│                          runs every .scm file below it
├── config/
│   ├── gliver/init.scm
│   ├── hubert/init.scm
│   └── page/init.scm
├── tools/                 the generators
├── demo/                  films and pictures of the READMEs and the website: `nix run .#demo`
├── tests/vm/              the install test in QEMU
├── host.scm, disk.scm     this machine only, written by install.sh
└── private/               the private overlay, a repository of its own
```

Planned: `sys/kinds.scm` (search, actions, the built-in kinds) and the sys
package; the configuration of mbsync, msmtp and notmuch, generated from
Guile because those programs have their own formats.

`host.scm` holds what differs between machines: host name, user, the
user's full name and e-mail, the checkout's place, time zone, locale,
keyboard, and `(libre . #t)` to opt out of nonfree firmware. It is data,
read with `read` by `system.scm` and by `(my settings)` through `host-ref`;
`install.sh` writes it with Guile's `write`.

### Public and private

The repository is public, its flavours included, and works fully on its own.
Everything that concerns only one person stays out of it, in two places
that are not in its git:

- `host.scm`, per machine: name, e-mail, user, host.
- `private/`, the private overlay: a git repository of its own inside the
  checkout (ignored by the public one; it may also be a link to a clone
  elsewhere), the same on every machine of that person. Every part of it is
  optional:

```
private/
├── home.scm       a list of Guix Home services, appended to home.scm's
│                  (packages, files in ~, environment variables)
├── system.scm     a list of system services, appended to system.scm's
├── settings.scm   data, overrides (my settings): ((font-size . 12) ...)
└── config/        files linked into ~/.config at the same paths;
    ├── hubert/private.scm   loaded at the end of Hubert's init.scm
    ├── gliver/private.scm   loaded at the end of Gliver's init.scm
    └── page/private.scm     loaded at the end of page's init.scm
```

The overlay uses only existing mechanisms: Guix services (rule 1: Guix
Home stays the one owner of the home), `load` of a Guile file, data read
with `read` (rule 3). A file in `private/config/` with the same name as a
public one replaces it (`private/config/git/config`, for example). Errors
in the overlay stop `schemium reconfigure`, as errors in the public files
do. Personal paths (a checkout of one's own projects), account settings,
per-site rules and extra programs belong there; secrets do not (rule 4:
they stay in passage). The overlay of this machine's author, for example,
picks the assistant's provider.

### Kernel and firmware

The machine runs the standard Linux kernel, `linux-firmware` and CPU
microcode from [nonguix](https://gitlab.com/nonguix/nonguix), with
nonguix's substitute server and key so the kernel is not compiled. Guix's
free kernel lacks firmware for common hardware (the test PC's Intel AC 9560
Wi-Fi has none in linux-libre). `install.sh --libre` or `(libre . #t)` in
`host.scm` gives linux-libre and no firmware blobs.

### Shared settings

`my/settings.scm` is imported by every Guile program, so a font or colour
is set once. A **flavour** is a whole look as data: a palette of a dozen
colours (the keys Hubert's `define-palette-theme` takes), a style (`paper`: a
serif face and a centred column; `coder`: one monospaced face, full width, a
border on the focused window), fonts, and the pen drawing at the top of a page (Hubert's
`page-drawing`; a file in `art/`).
`paper` is the standard; `nord`, `catppuccin` and `gruvbox` come with it.

Each value is looked up in the private overlay's `settings.scm`, then in
the flavour, then a default (`flavour-ref`), so the overlay can choose a
flavour, change one value of it, or add flavours. `SCHEMIUM_FLAVOUR` in the
environment overrides the choice, to try one in the nested session.

| Program | What it takes from the flavour |
|---|---|
| Hubert | its `paper` flavour, or the `coder` one in `config/hubert/init.scm` with a theme made from the palette; the drawing on the page |
| Gliver | tabs, borders, notifications, key hints |
| page | the picker, the same as Hubert's (colours, faces, sizes); a dark flavour tells WebKit to prefer dark, so sites with a dark look show it |
| foot | the whole `foot.ini` (`foot-ini`), for Guix Home and the nested session |

Guix Home puts a copy of it, of `host.scm`, of the overlay's
`settings.scm` and of `channels.scm` in `~/.config/schemium` and adds that
folder to `GUILE_LOAD_PATH`. Programs must start without it:
they import it with `(false-if-exception (resolve-interface '(my
settings)))` and fall back to their own defaults. Guix Home also links the
files in `config/` into `~/.config`.

### Packages

| Package | State | Work |
|---|---|---|
| Gliver | Guix pull request open, not merged | Copied into `my/packages.scm` until it lands; wrapped so it finds its own modules and Guile-Cairo's, built with `guile-3.0` |
| Hubert | Pinned to a commit in `my/packages.scm` | Rust dependencies (`my/rust-crates.scm`), Rust 1.100 (`my/rust.scm`), tree-sitter grammars (`my/helix-grammars.scm`) |
| page | Pinned to a commit in `my/packages.scm` | Copied from `guix.scm` in page's repository |
| sys | Not yet | A small Guile package |
| foot, pass-age, xdg-utils, WebKitGTK, G-Golf, isync, notmuch, PipeWire, grim, slurp, brightnessctl | In Guix | None |

Use one Guile version for everything (`guile-3.0`). Compiled `.go` files
are tied to it, and mixing versions causes slow recompiling or load
errors.

Hubert's build needs more than Guix gives:

- GPUI needs Rust 1.100 and the pinned Guix stops at 1.98, so
  `my/rust.scm` builds 1.99 and 1.100 the way Guix chains its Rusts.
  Nothing serves them as substitutes: the first build compiles both (about
  two hours on 10 cores). Drop the module once Guix has 1.100.
- helix-core comes from Guix's helix source (the same 25.07.1 tag),
  packaged as crates by `rust-helix`.
- Guix's helix builds no tree-sitter grammars (helix fetches them at build
  time, which Guix's sandbox does not allow). `helix-runtime` builds all
  247 grammars of helix's `languages.toml`, locked in
  `my/helix-grammars.scm` (the hashes equal nixpkgs' `grammars.json`), next
  to helix's queries.
- The package runs no tests: Hubert's GUI tests need a compositor.
- Updating Hubert: new commit and hash in `my/packages.scm`, then
  `python3 tools/gen-crates.py <hubert>/Cargo.lock my/rust-crates.scm`;
  when Hubert moves to a new helix, also
  `python3 tools/gen-grammars.py <helix>/languages.toml my/helix-grammars.scm`.

### The session

greetd shows a text login prompt (agreety) on virtual terminal 7 and then
runs `river -c gliver-loop` inside a login shell, so Guix Home's
environment is set and its Shepherd started. `gliver-loop`, a small Guile
program in `system.scm`, starts Gliver again while River's socket exists.
The system also runs xdg-desktop-portal with its wlr backend (Hubert's file
dialogs, screen sharing) and swaylock through the screen-locker service,
because Gliver has no locker.

The user's Shepherd (Guix Home) runs the session's services:

- D-Bus (`home-dbus-service-type`): one session bus for the desktop and
  PipeWire. The session waits up to five seconds for its socket and starts
  a bus of its own (`dbus-run-session`) only without it. Gliver exports
  `WAYLAND_DISPLAY` to it, so programs D-Bus starts (the portals) reach
  the screen.
- Sound (`home-pipewire-service-type`): PipeWire, WirePlumber and
  PipeWire's PulseAudio server. Gliver's volume keys run `wpctl`;
  Hubert's status line shows the volume.
- The SSH agent (`home-ssh-agent-service-type`), with `SSH_AUTH_SOCK` set;
  `ssh-add` adds a key for the session.

Notifications are Gliver's own popups (its gleui notification daemon owns
`org.freedesktop.Notifications`), drawn in the flavour's colours like Gliver's
other messages: ink on paper, a hairline frame, `font-text`
(`config/gliver/init.scm`). `notify-send` sends one from a script.

Brightness keys run `brightnessctl` (Gliver's defaults); its udev rule, installed by
`system.scm`, lets the `video` group, which the user is in, write the
backlight.

The home's folders are lowercase, and only the ones in use exist:
`~/downloads` (page, and the XDG download folder for everything else),
`~/pictures` (screenshots go to `~/pictures/screenshots`) and `~/music`.
Guix Home writes `~/.config/user-dirs.dirs`; the other XDG folders point at
the home folder, which turns them off.

Git reads `~/.config/git/config`, written by Guix Home from `host.scm`
(`user.name`, `user.email`) with `core.editor` set to `hubert --wait`,
which `EDITOR` and `VISUAL` are too. `git config --global` still works: it
writes `~/.gitconfig`, which git reads after that file.

### Project environments

A project describes its tools in a `manifest.scm` or a `guix.scm`, as
Guix expects, and `guix shell` in its folder loads them (once the folder
is authorized). `dev` (`bin/dev`, on `PATH`) adds only what is missing:

- `dev COMMAND` runs one command in the environment of the project you
  are in (the nearest folder upwards with either file; plain `dev` opens
  bash). It passes the file to `guix shell` itself (`-m manifest.scm`, or
  `-D -f guix.scm`), so nothing has to be authorized.
- An empty file `.fhs` in the project marks one whose programs expect a
  usual Linux system: npm packages with prebuilt binaries, such as
  Cloudflare's workerd, need `/lib64`, which plain `guix shell` does not
  give. `dev` then runs a container with a file system hierarchy
  (`guix shell -C -N -F`), the network, the project folder, and bash,
  coreutils and certificates. Each line in `.fhs` is one more `guix shell`
  option, such as `--share=~/.npm` for npm's cache.
- Hubert reads the same files by itself: language servers, compile and the
  shell page run with the project's tools (its [docs/code.md](https://github.com/mariuswin/hubert/blob/main/docs/code.md#project-environments)). It loads them once and keeps the variables, and asks
  before it runs a project's file, and again when the file has changed;
  `dev` does not ask, because there you typed the command. `.fhs` projects
  need the container, so Hubert leaves them to `dev`.

### A REPL for every part

`schemium repl PART` (`tools/repl.scm`) talks to the running Hubert,
Gliver, page or Shepherd. Hubert's `*repl*` page runs the same command
after `,to PART` (its option `repl-programs`, set in
`config/hubert/init.scm`), so there is one client. Each part evaluates in
its own process, where its own code and yours live:

| Part | Way in | Runs in |
|---|---|---|
| Hubert | `hubert --repl`, the socket `hubert FILE` uses | its Scheme thread, as an event |
| Gliver | the REPL socket it opens at its start | its event loop, through `repl-in-main-loop` in `config/gliver/init.scm` |
| page | a socket in `$XDG_RUNTIME_DIR/page/` | GTK's event loop |
| Shepherd | `herd eval root` | a fiber of Shepherd's |

- `(in 'PART EXPRESSION ...)` in Hubert gives the value from a part, so one
  expression can use several (Hubert's design, "The REPL"). The parts stay
  processes of their own: a loop or a crash in one leaves the others.
- The assistant has two tools for it: `look-up-scheme` (free, names and
  definitions, never values) and `run-scheme` (you see the code and agree
  each time). It could reach `~/pass` with the second; the question is what
  stands before that.
- The client sends one form that evaluates the text, catches errors and
  returns what to show, so the parts need no protocol and answer alike.
- Gliver would evaluate in a thread beside its event loop, where changing
  windows can corrupt its state; hence the detour. Its other socket (IPC)
  is opened but never read, so it is no way in.
- Gliver and page stop an expression after ten seconds, since the desktop
  stands still meanwhile. Shepherd has no limit: starting a service may
  take longer. An endless loop there blocks Shepherd.
- In Shepherd, definitions go to a module of their own, `(schemium repl)`,
  which stays between expressions. The form uses `primitive-eval`: under
  `eval`, which is C, starting a service hangs Shepherd.
- The system's Shepherd (PID 1, root) is left out on purpose:
  `sudo herd eval root EXPRESSION`.

### Nested on another desktop

On a machine with Nix instead of Guix, `nix run .#nested` (`flake.nix`,
`tools/nested.sh`) opens the session as one window of the running Wayland
desktop. River runs as a window, Gliver arranges the windows inside it with
`config/gliver/init.scm`, and Hubert and page run with the machine's
configuration. Hubert uses this instead of tabs and splits of its own.

- The flake builds Gliver from the same commit as `my/packages.scm`, with
  River and Guile-Cairo from nixpkgs.
- Hubert is the one Hubert's installer put on PATH, else a build in the
  checkout next to this one (`../hubert`, `cargo build --release`); page
  runs from `../page` through a wrapper with its dev shell's libraries
  (G-Golf from page's flake), so it starts without `nix develop`; without
  a checkout it is the page `flake.lock` names, the commit of
  `my/packages.scm`.
  `HUBERT_DIR` and `PAGE_DIR` choose other checkouts.
- `config/gliver/init.scm` and `(my settings)` are read from the checkout,
  so Super+Shift+R reloads edits. Hubert's and page's `init.scm` are the
  files in `config/`, linked by hand on that machine.
- The rest of `home.scm` for the session: `xdg-open` sends web links and
  HTML files to page, `BROWSER=page`, foot with the machine's `foot.ini`,
  passage with `PASSAGE_DIR=~/pass`, and the machine's fonts on top of the
  desktop's. GTK is light or dark as the flavour is, whatever the outer
  desktop prefers. Programs start in the home folder.
- The session shares the outer desktop's D-Bus. Gliver's start would export
  its WAYLAND_DISPLAY to D-Bus and systemd and restart the portals; a
  failing stand-in for `dbus-update-activation-environment` stops that, so
  the outer desktop keeps its environment.
- Hubert keeps one process per display (a socket named after it), so a
  Hubert on the outer desktop and one in the nested session do not mix.
  The login check in `init.scm` connects to that socket instead of looking
  for a process. page has one process per D-Bus name, so a page already
  open on the outer desktop would take the session's links.
- River ends when Gliver ends, which closes the window. River 0.5.2 also
  ends when a client's window vanishes mid-frame (a crashing program), so a
  crash in the session closes it.
- The outer desktop sees Super first. In Hyprland, a submap with only a
  key to leave it passes every other key to the nested session.

## Windows, tabs and splits

A tab is a window stacked with others in one Gliver container. Pages, files
and shells can share a stack, and the same keys move between all of them.

Gliver has splits and per-container window stacks, and draws tabs itself.
Moving between windows is a Gliver command, separate from q and from kinds:
next and previous window in the stack, focus the split to the left, right,
above or below, split, and move a window to another split or stack.
Planned: search open windows by title and jump to one (in Gliver's init.scm
if Gliver has no title search).

New windows open in the focused stack. Hubert and page only open windows.
They never ask for a position, so no messages between programs are needed.

Windows cover the whole screen in every flavour (`config/gliver/init.scm`):
no bar, no gaps, a black hairline between windows side by side (the black
background in a one-pixel gap). The coder flavours have a thin border on the
focused window. A `wallpaper` in `(my settings)` adds a margin around the
windows for a picture to show in; no flavour uses it. Tabs show only where windows are
stacked, in paper and ink. The clock and the battery sit in Hubert's status
line.

The screen is never empty. At login Gliver opens one Hubert window on the
home folder; a new split opens Hubert in its half; a container whose last
window closed goes, and when the screen's last window closes, Hubert opens
again.

| Key | Does |
|---|---|
| Super+Return | A Hubert window on the home folder |
| Super+Shift+Return | foot, for full-screen programs |
| Super+B | A page window with its picker |
| Super+V, Super+S | Split (the new half opens Hubert) |
| Volume keys, mute, microphone mute | `wpctl` (PipeWire) |
| Brightness keys | `brightnessctl` (Gliver's default) |
| Print, Shift+Print | The screen, or a region chosen with the mouse, as a file in `~/pictures/screenshots` (grim, slurp) |
| Super+/ | Gliver's keys |

The rest are Gliver's defaults. `KEYS.md` lists every key of the three
programs and the modifier grammar they share (one chord per command,
Shift selects or reverses, Ctrl a bigger unit, Alt moves and goes back,
Alt+letter a place in Hubert, Super the window manager). Programs start from Hubert's
command palette: `config/hubert/programs.scm` makes each a command with
`define-program` (no `.desktop` files); the private overlay adds its own in
`private.scm`.

Known limit: River keeps the session alive when the window manager
crashes, but Gliver loses the arrangement on restart. Accept this for now.
Windows can become a kind later if Gliver turns out to report window
events. Nothing else in this design depends on it.

## Hubert

Hubert keeps its architecture: Rust draws and handles built-in keys, and
Scheme runs on its own thread. It embeds Guile (it used Chez Scheme
before), so it loads the same settings and kinds as the rest of the
machine, can use Guix's own modules, and can run Gash once that is ready.

- Errors stop in C. Guile's non-local exits must not jump over Rust frames,
  so the C shim catches everything and returns a result.
- Rust never holds a Guile object. Values are copied to plain data, so the
  garbage collector cannot free something Rust still uses.
- Waiting commands use prompts. pick and read-string suspend through Guile's
  delimited continuations; the event loop is itself Scheme.
- Built-in Scheme ships as compiled `.go` files.
- The public API keeps its names: define-command, bind!, pick, set-option!
  and the rest.

Hubert follows the flavour of `(my settings)` (`config/hubert/init.scm`),
with one change to its own paper flavour: a status line instead of the running head, because
Gliver shows no bar. Its segments, from the right: the clock, the battery,
the volume, and, once the Guix pin is older than 30 days, a reminder such
as "Guix 45 days old" (time for `schemium upgrade`). A `tick` hook moves the
clock every ten seconds without input.

- A segment must not wait, so the volume comes from `wpctl get-volume`
  run as a child process, again whenever `pactl subscribe` reports a
  change of an output, and on every tick.
- The pin's date is the line `;; Guix commit of 2026-12-23` in
  `channels.scm`, which `schemium update` keeps (it fetches the one commit
  object to learn its date). Hubert reads the copy Guix Home installed, so
  the reminder goes once the machine runs the newer Guix.

The assistant, Schemer, is the package `schemer`: `config/hubert/init.scm`
loads its `agent.scm` from the home profile and binds Alt+A to its page,
and Hubert starts `schemer --serve` the first time you ask. Every chat gets
`config/hubert/assistant.md` (also `AGENTS.md`, for other agents), which says
what is public and private, and how the machine is upgraded. Its model,
monthly limit and private folders are options a private overlay sets.

On a computer that is not Schemium, Hubert can be configured from a
checkout of this repository: link `~/.config/hubert/init.scm` (and
`private.scm`, `~/.config/page/init.scm`) to the files in it, as the nested
session reads Gliver's config from it. Guix Home links only `init.scm`
from `config/hubert/`; a second public file loaded from it needs its own
line in `home.scm`.

### One process, many windows

Hubert runs one process per display. It listens on
`$XDG_RUNTIME_DIR/hubert-$WAYLAND_DISPLAY.sock`, and a later `hubert FILE`
on the same display hands the file to it, which opens a window
(`--standalone` starts a process of its own instead). Super+Return and a
new split therefore cost a window, not a process.

Planned:

- Each window shows one view of one buffer. Cursor, selection and scroll
  position belong to the view; text and undo belong to the buffer.
- To split, open another window on the same buffer. Gliver places it.
- Several folder views can be open at once.
- Pickers, completion and dialogs stay inside the window.
- Ctrl+W closes the view and asks about unsaved changes only when it is the
  buffer's last one.

### Planned: folders become the general list view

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

Recent files, folders and open buffers stay as they are.

## Shell

The shell is a page in Hubert (Alt+S), like eshell in Emacs. You type a
line, the output appears as ordinary text, and every editor command works on
it: search, selection, copying, opening a path under the cursor.

- It is a Bash of your own with your `~/.bashrc`, one running process per
  page, so cd, variables and functions last between lines. Several can be
  open, each in its own window if you like.
- Output arrives as it is produced, with its colours. Ctrl+C with no
  selection stops the command.
- What you type is edited by Hubert; the finished line goes to Bash. The
  history and completion are pickers.
- Passwords go straight to the program that asks, and are neither shown nor
  kept.
- Programs such as htop and vim need a whole screen. Hubert offers to show
  them in a terminal (foot), and the page goes on when they end.
- A page has the tools of the project whose folder it is in.

Scheme has a page of its own, the repl (Alt+R), instead of lines that start
with `(` in the shell. The keys are in [KEYS.md](KEYS.md), the options in
Hubert's README.

Later, Gash instead of Bash: since version 0.3.0 Gash is a language inside
Guile (`,L sh` switches a Guile prompt to shell syntax), so Hubert could
load it as a library. It is not ready yet; its README calls it extremely
limited and slow. Try it again when a new version appears,
and switch once it handles a normal week of your commands.

Bash stays the login shell and /bin/sh. The Linux text console with Bash is
the way in when Hubert is broken.

## Browser: page

page is a small Guile program, in [its own
repository](https://github.com/mariuswin/page), that puts one WebKitGTK
view in one window. It uses G-Golf (the Guile bindings for GNOME
libraries), GTK 4 and WebKitGTK 6.0. Nothing available fitted as it was:

| Option | Guile | One window per page | Problem |
|---|---|---|---|
| page | Yes | Yes | We maintain it |
| Nomad | Yes | No | Removed from Guix in September 2025 |
| surf | No, C | Yes | Controlled through X11 window properties |
| qutebrowser | No, Python | With tabs_are_windows | Keeps its own history and bookmarks |

- No browser chrome: no tab bar, address bar, bookmark menu, history page
  or title bar. The title is in Gliver's tabs.
- Opening: Ctrl+L asks for an address or a web search; the `bookmarks` and
  `history` commands pick from those. The picker is the same as Hubert's.
- New windows: Ctrl+click and links that ask for a new tab open a new
  window, which Gliver puts in the same stack.
- Back and forward work within a window. The list lives in memory and ends
  with the window.
- History is one file, `~/history.scm`. Each page you load adds a line with
  time, title and URL. You search it and delete from it like any other
  kind; page has no history view of its own.
- Bookmark: Ctrl+D writes a file to `~/marks`. Its folders are your
  bookmark folders.
- Downloads go to `~/downloads` as ordinary files (also the XDG download
  folder, so other programs save there too).
- page is the default browser: Guix Home's
  `home-xdg-mime-applications-service-type` writes `~/.config/mimeapps.list`
  (http, https and HTML to `page.desktop`, which page installs), so
  `xdg-open`, and Hubert through it, hands links to the running page.
  `BROWSER=page` covers programs that do not ask xdg-open.
- One page process runs per profile; `page URL` hands the URL to it.

```scheme
;; ~/.config/page/init.scm (config/page/init.scm)
(bind! page-map "Ctrl+KeyD" 'mark-page)
(bind! page-map "Ctrl+KeyL" 'go-to)
(site "news.example" #:javascript #f)
(site "*.bank.example" #:history #f)     ; never record these
```

Cookies, cache and site storage are databases owned by WebKit, in one folder
per profile. They persist, so you stay logged in to sites. A command clears
them for one site or all.

Expect problems with DRM video and some heavy web apps. The open-elsewhere
command opens the current URL in Chromium inside a Guix container (not yet
tested on the machine). IceCat stays installed until page has been the
browser for a week; then it goes from `home.scm`.

Details (keys, record formats, filling logins) are in page's
[DESIGN.md](https://github.com/mariuswin/page/blob/main/DESIGN.md).

## Kinds

*First version, in Hubert only.* Alt+F and the find page search notes,
bookmarks, projects and files; the shared `(sys kinds)`, and mail and music,
are still to come.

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

A bookmark and a visit are one record each, as page writes them:

```scheme
((kind . mark) (title . "Guile Reference")
 (url . "https://www.gnu.org/software/guile/manual/") (tags . (guile docs)))
((kind . visit) (title . "Guile Reference")
 (url . "https://www.gnu.org/software/guile/manual/") (time . "2026-12-27T14:03:12"))
```

### Mail

*Planned.* mbsync keeps ~/mail in step with the server and notmuch indexes
it. The mail kind passes searches to notmuch, because a large mailbox needs
a real index. Messages open as text in Hubert, new mail is a Hubert buffer,
and msmtp sends it. HTML-only messages can open in page with remote content
blocked.

### Music

*Planned.* mpv plays files and is controlled from Guile through its socket.
Reading tags from thousands of files is slow, so this kind keeps a cache
that can be deleted at any time.

### Notes

*Planned.* Notes are plain files with links between them. "What links
here" is a text search for the note's name.

## Search and actions

*Planned.* q searches any kind. It is a Guile library, `(sys kinds)`, with
a thin command around it, so Hubert's pickers, page and the shell all
behave the same.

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
for music. Until q exists, page's picker reads `~/marks` and
`~/history.scm` itself.

## Passwords

passage (Guix: pass-age) is installed and `PASSAGE_DIR` is `~/pass`. It
stores one age-encrypted file per secret in ordinary folders, so it works
as a kind.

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

A KeePassXC database moves in with `tools/keepass-to-passage.scm`:
keepassxc-cli exports it decrypted into a pipe (nothing decrypted on
disk), and every entry with a password becomes `HOST/USER.age` and its
record, or `GROUP/TITLE` without a URL. Schemer's keys (entries with
`service=pi` and `provider=NAME`) also go to `api/NAME`. A second run
leaves what is already there.

### Filling a login

1. You press the fill key in page (Ctrl+Shift+L).
2. page looks for records whose host equals the page's real host. It never
   matches on the title or on a parent or look-alike host, and requires
   HTTPS.
3. You choose an entry and confirm it. Nothing is filled without a key press.
4. The secret goes from passage through a pipe into the page. It never
   touches a file or the clipboard.

*Planned:* for other programs, `sys pass copy` uses the clipboard, clears
it after 45 seconds, and marks it as sensitive for clipboard managers.

### Unlocking

*Planned.* A YubiKey through age-plugin-yubikey is the recommended setup,
with a second recipient kept offline as a backup. Without one, protect the
identity file with a passphrase. A small agent then holds the unlocked
identity for 15 minutes and drops it when the screen locks. Guile cannot
reliably wipe memory, so write that agent in Rust or C.

### What is visible

File names and .scm records show which sites you use and under which names.
Full-disk encryption covers a stolen laptop. If that is not enough, for
example when syncing to someone else's server, encrypt the names as well and
give up plain search on them.

*Planned:* Hubert opens .age files from this folder with undo history,
backups and the recent-files list turned off for that buffer.

## Failure and security

| If this fails | What happens | Recovery |
|---|---|---|
| Gliver | Windows stay open, the arrangement is lost | `gliver-loop` restarts it; arrange again by hand |
| Hubert | Editor (and later shell) windows close | Restart; unsaved text needs a recovery file, which must be added |
| page | All pages close | Reopen from history |
| River | The session ends | Log in again |
| my/settings.scm has an error | Every program is affected | Each falls back to built-in defaults and shows the error; Guix rolls back |
| A .scm record is damaged | q skips it and names the file | Fix it in Hubert |

Once Hubert holds the shell, a Hubert crash also stops commands running in
it. Start long jobs as Shepherd services or with setsid.

- Mail subjects, page titles and song tags are written by strangers. Write
  records with `write`, never by joining strings, and strip control
  characters before showing them.
- Web pages have no route to q, the shell or your folders. WebKit's process
  sandbox stays on.
- The REPL sockets of Gliver, page, Hubert and Shepherd run any code they
  receive. Only your user may write to them. Do not share their folders
  (`$XDG_RUNTIME_DIR`, `~/.local/state/gliver`) with a container.
- Run untrusted programs in `guix shell --container` without ~/pass and
  ~/mail.
- ~/pass, ~/marks and ~/notes may go in git. Mail and music need an ordinary
  backup.

## Build order

Each step is useful alone, and the riskiest questions come early.

| Step | Build | Done when | State |
|---|---|---|---|
| 1 | Guix machine with River, Gliver, a browser and a terminal | You work in it for a week | Built; the week is open |
| 2 | Hubert on Guile, one window | Existing tests pass, scrolling meets 120 Hz, start-up within 100 ms of the Chez version | Done, packaged here |
| 3 | Hubert with many windows | Two windows edit one buffer, arranged by Gliver | One process with many windows; one buffer in two windows open |
| 4 | Shell buffer running Bash | You do a week's work in it and open the terminal only for full-screen programs | Built; the week is open |
| 5 | Kinds and q, with files, notes and bookmarks | One picker finds all three, and rename works from a list | Built (Alt+F); in use from now on |
| 6 | Password kind, copying to the clipboard | No secret appears in search results or on disk | passage installed |
| 7 | page with bookmarks, history and password filling | It is your browser for a week, and a look-alike host is refused | Built and the default browser; the week is open |
| 8 | Mail kind | You read, answer and archive a week of mail in Hubert | Open |
| 9 | Music kind | You find and play an album without leaving Hubert | Open |

Future goal: move the shell from Bash to Gash when Gash is good enough. No
step above depends on it.

Also to do, outside that order:

- **A substitute server of our own** (`guix publish`) for updates, so that
  a machine downloads Hubert and its Rust instead of compiling them.
- **Disks that move between computers** (USB SSDs): GRUB at the
  removable-media path `EFI/BOOT/BOOTX64.EFI` as well
  (`grub-efi-removable-bootloader`), so any PC's firmware finds it.
  The first real install, done from a VM, copied it there by hand.
- **One table of text-editing keys** in `my/settings.scm`, from which
  `~/.inputrc` (Bash and Gash in foot) is generated, so every text field
  edits like Hubert.
- **Encrypted swap** or a swap file on btrfs.

## Open questions

- [ ] Do you need passkeys? Test WebKitGTK on your important sites.
- [ ] Can Gliver report window events? Only matters if windows should become
  a kind.

## Sources

- Gliver README, Codeberg and GitHub mirror
- Guix pull request for Gliver
- River: separating the compositor and window manager
- Gash README, manual page and 0.3.0 release notes
- Nomad's removal from Guix
- passage README
- Hubert README
