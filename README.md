<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/b-file/schemium-tile-dark.svg">
  <img src="logo/b-file/schemium-tile-light.svg" alt="Schemium: element tile with the symbol .scm, number 75, mass 349" width="120">
</picture>

# schemium

**[schemium.dev](https://schemium.dev)**

Your whole system, declared in Guile Scheme: one repository that builds
your computer with [GNU Guix](https://guix.gnu.org), runs
[River](https://codeberg.org/river/river) with the
[Gliver](https://codeberg.org/ebeem/gliver) window manager, and carries
[Hubert](https://github.com/mariuswin/hubert) (editor and folders, later
the shell) and [page](https://github.com/mariuswin/page) (the browser).
The assistant, [Schemer](https://github.com/mariuswin/schemer), lives inside
Hubert: its chat is a page you write on, its tools are Hubert's own
commands, and its edits appear in your text as proposals. Kinds (one search
over notes, mail, music, bookmarks and passwords) come next. How it is
built is in [DESIGN.md](DESIGN.md).

<p align="center">
  <a href="docs/media/schemium-demo.mp4"><img src="docs/media/schemium-demo.gif" alt="Screen recording: an Org file opens in Hubert, the screen splits and page loads schemium.dev, the agent is asked to check a table, and its correction is accepted in the file" width="860"></a><br>
  <sub>One session, keyboard only: open a paper in Hubert, split, start page, ask the agent to check a table, accept its correction. The model's answer is scripted for the recording; the tool calls and the proposal are real. Waits are shortened. <a href="docs/media/schemium-demo.mp4">Full video (MP4)</a></sub>
</p>

> **Experimental.** The installer erases the disk you give it. Try it in a
> virtual machine first (see [Testing](#testing)).

> **Not only free software, by default.** The machine runs the standard
> Linux kernel, nonfree firmware and CPU microcode from
> [nonguix](https://gitlab.com/nonguix/nonguix), so Wi-Fi, graphics and
> the rest work on ordinary hardware, and it trusts nonguix's substitute
> server for them. To opt out, install with `sh install.sh --libre` (or set
> `(libre . #t)` in `~/schemium/host.scm` and reconfigure): Guix's free
> kernel, linux-libre, and no firmware blobs. The nonguix channel is still
> fetched then, but nothing from it is used.

**Status: build step 1 of 9.** A Guix System with full-disk encryption,
River and Gliver started from a login manager, foot as the terminal, page
as the browser (IceCat beside it until page has done a week), the fonts of
the shared settings, portals and a screen locker, sound (PipeWire),
notifications, screenshots, an SSH agent, and Hubert. Not yet:
kinds and q, the password, mail and music kinds.

## Flavours

One setting changes the look of everything: the editor, the browser, the
terminal and the windows.

![The paper flavour: a Markdown page in a serif face, a pen drawing of a village at its top, beside a web page](docs/media/flavour-paper.png)

**paper** is the official standard flavour: ink on warm paper, a serif face,
a centred column, and at the top of the page a pen drawing that the text
lies over and that scrolls away as you read. That it is the standard
doesn't matter much, because you can configure literally everything. Three
more come along that look like a code editor, with one monospaced face and
the full width:

| **nord** | **catppuccin** (Mocha) | **gruvbox** |
|---|---|---|
| ![The Nord flavour: cool greys and blues](docs/media/flavour-nord.png) | ![The Catppuccin flavour: dark violet with pastel colours](docs/media/flavour-catppuccin.png) | ![The Gruvbox flavour: warm browns with yellow](docs/media/flavour-gruvbox.png) |

Choose one in `private/settings.scm` and run `schemium reconfigure`:

```scheme
((flavour . nord))
```

Or make your own there. A flavour is a dozen colours and a few settings, and
whatever you leave out has a default. This one likes gaps around its
windows and a picture behind them:

```scheme
((flavour . mine)
 (flavours
  . ((mine
      (style . coder)                    ; or paper
      (dark? . #t)
      (font-code . "Cascadia Code")
      (wallpaper . "arkona-catppuccin")  ; a PNG in art/
      (wallpaper-margin . 20)
      (palette (bg . "#1e1e2e") (bg-alt . "#181825") (border . "#45475a")
               (fg . "#cdd6f4") (dim . "#7f849c") (accent . "#cba6f7")
               (red . "#f38ba8") (orange . "#fab387") (yellow . "#f9e2af")
               (green . "#a6e3a1") (blue . "#89b4fa") (magenta . "#cba6f7")
               (cyan . "#94e2d5"))))))
```

![An example of your own flavour: dark violet windows with gaps, a drawing of a coast behind them](docs/media/example-gaps.png)

Settings are only the start: keys, commands, window layouts and the status
line are Scheme too, in `config/`. To try a flavour without changing a file,
start the [nested session](#how-the-session-runs) with
`SCHEMIUM_FLAVOUR=nord nix run .#nested`.

## Install

Boot the [Guix System installation image](https://guix.gnu.org/download/)
(1.5.0 or later), switch to a text console (Ctrl+Alt+F3), connect to the
network, and as root:

```sh
guix shell curl nss-certs -- curl -fsSLO https://raw.githubusercontent.com/mariuswin/schemium/main/install.sh
sh install.sh
```

It asks for the disk, a login name, your full name and e-mail address (for
git; both may stay empty), the host name, the time zone, the keyboard
layout, the user's password and the disk passphrase, shows the disk and
asks once more before erasing it. Then it:

1. partitions the disk with [parti](https://github.com/mariuswin/parti):
   an EFI system partition (or a BIOS boot partition) and a LUKS2 volume
   holding btrfs with the subvolumes `@root` and `@home`;
2. copies this repository to the new system and writes two files for this
   machine beside it: `host.scm` (host name, user, name and e-mail, time
   zone, keyboard; plain data) and `disk.scm` (the disk, for parti); the
   first boot moves the copy to `~/schemium`, owned by the user;
3. runs `guix system init` with the Guix revision pinned in `channels.scm`,
   through `guix time-machine`, which also sets up the user's home (Guix
   Home).

This downloads a few gigabytes and takes 30 to 90 minutes. Reboot, type the
disk passphrase (GRUB asks, then the system), log in, and River with Gliver
starts with one Hubert window on the home folder. Super+Return opens
another Hubert window, Super+V and Super+S split the screen (the new half
opens Hubert), Super+Shift+Return a terminal (foot), Super+B a page window
asking for a URL or a search (Ctrl+L there asks again, Ctrl+F finds in the
page, Ctrl+D bookmarks it, Ctrl+Shift+P lists page's commands), Super+O
starts a program (type its name or what it is: "browser", "terminal";
`config/hubert/programs.scm` lists them), Alt+A in Hubert asks the
assistant, and Super+/ lists Gliver's keys. [KEYS.md](KEYS.md) has every key of Hubert,
Gliver and page, and the grammar they share. The volume and brightness keys work, Print saves the screen and
Shift+Print a region to `~/pictures/screenshots`; the volume, battery and
clock are in Hubert's status line. Links and HTML files opened from Hubert (or anything using
`xdg-open`) open in page. The screen is
never empty: when the last window closes, Hubert opens again. The root account is locked; the user
may use `sudo`.

The first hour after that (passwords from KeePassXC into passage, the SSH
key, the assistant's keys, the keys to learn) is in
[ONBOARDING.org](ONBOARDING.org), as commands to copy.

### From an image of its own

`nix run .#iso` (on any Linux with Nix, without root) makes an installation
image with all of Schemium on it, in `iso/`: the pinned Guix, the standard
kernel with firmware for Wi-Fi, and every program already built, so that an
install copies from the stick instead of downloading and compiling. Write
it to a USB stick (this erases the stick), boot from it, press Enter, and:

```sh
nmtui               # Wi-Fi; a cable works by itself
install-schemium    # the same questions as above
```

The first image takes hours (it compiles Rust and Hubert) and some 40 GB in
`~/.cache/schemium-guix`; the next ones only build what changed. It holds
what git knows, never `private/`, `host.scm` or `disk.scm`.

### Without questions

Every question has an option (`sh install.sh --help`), for example:

```sh
sh install.sh --disk /dev/nvme0n1 --user anna --full-name 'Anna Example' \
  --email anna@example.org --host lap --timezone Europe/Berlin --keyboard de
```

## Changing the machine

Everything is in `~/schemium`, a git checkout of this repository. Your own
changes go into its `private` folder (see [Your own things](#your-own-things-the-private-overlay)),
the rest is only pulled. Its `bin` is on `PATH`:

```sh
schemium upgrade      # the newest Schemium: fetch, show what's new, build, switch
schemium reconfigure  # build and switch after a change of yours; asks for sudo to switch
schemium rollback     # back to the previous generation
```

`schemium upgrade` switches only if the new version built. If it didn't, the
machine runs on as before and the checkout goes back to the old version. It
brings the Guix revision this repository was tested with. Hubert's status
line says "Guix 45 days old" once that is older than a month: time to
upgrade.

`schemium update` moves Guix, parti and nonguix in `channels.scm` to their
newest commits. That is for maintaining this repository, or a fork of it; on
your own machine it gets in the way of the next upgrade.

A machine installed before the checkout moved has it in `/etc/machine`,
owned by root. Move it once, then add `(checkout . "/home/anna/schemium")`
to its `host.scm` and reconfigure:

```sh
sudo mv /etc/machine ~/schemium && sudo chown -R "$USER:users" ~/schemium
```

A machine installed while the checkout was `~/machine` keeps it there (its
`host.scm` says so). Run `~/machine/bin/schemium reconfigure` once; from
then on the command is `schemium`.

| File | Holds |
|---|---|
| `channels.scm` | The pinned Guix revision, parti, and nonguix (kernel, firmware) |
| `system.scm` | Disks (from `disk.scm` through parti), users, greetd starting River and Gliver, the screen locker, services |
| `home.scm` | The user's programs, fonts and configuration files (Guix Home) |
| `my/settings.scm` | The flavours (colours, fonts, the drawing on the page), terminal, keyboard: imported by Gliver, Hubert and page |
| `art/` | The drawings |
| `my/packages.scm` | Programs Guix does not have yet: Gliver (until its Guix pull request lands), page, Hubert |
| `my/rust.scm` | Rust 1.99 and 1.100, built from Guix's 1.98, for Hubert's GPUI |
| `my/rust-crates.scm` | Hubert's crates, generated from its `Cargo.lock` by `tools/gen-crates.py` |
| `my/nonguix.pub` | nonguix's substitute signing key |
| `my/helix-grammars.scm` | Tree-sitter grammars for Hubert's highlighting, generated from helix's `languages.toml` by `tools/gen-grammars.py` |
| `demo/` | Makes the films and pictures here, in Hubert's and page's READMEs and on schemium.dev: `nix run .#demo` ([how](demo/README.md)) |
| `config/gliver/init.scm` | Gliver's configuration, linked to `~/.config/gliver/` |
| `config/page/init.scm` | page's configuration (keys, per-site rules, web search), linked to `~/.config/page/` |
| `host.scm`, `disk.scm` | This machine only, written by `install.sh`, not in git |
| `install.sh` | The installer |
| `installer.scm`, `tools/iso.sh` | The installation image (`nix run .#iso`) |
| `bin/schemium` | reconfigure, build, update, rollback, repl |
| `bin/dev` | A command in the project's Guix environment (see below) |
| `private/` | Your private overlay, not in git (see below) |
| `tests/vm/` | The install test in QEMU |

The repository is also a Guix channel (`.guix-channel`), so another
configuration can use `(my packages)`.

## Talking to the running desktop

Every part is a Guile program with a REPL. **Alt+R** in Hubert opens it;
`,to gliver`, `,to page` and `,to services` (your Shepherd) turn to the
other parts and `,to hubert` back. From a terminal or a script:

```sh
schemium repl gliver                     # a prompt; Ctrl+D leaves
schemium repl page '(length (all-pages))'
schemium repl services < changes.scm     # each expression in the file
```

An expression in Hubert can use the other parts with `in`:

```scheme
(when (in 'services (service-running? (lookup-service 'backup)))
  (in 'gliver (container-split-vertical)))
```

`,source NAME` shows how a function is defined, `,doc NAME` what it does,
`,apropos TEXT` finds names. A definition replaces the running one at once
and lasts until that part ends; put it in the part's `init.scm` to keep it.

## Your own things: the private overlay

There are two repositories. This one is public: you pull it and don't edit
it, so an upgrade never runs into your changes. What concerns only you goes
in `~/schemium/private/`, a git repository of your own that this one
ignores. It is loaded last, so what it says wins. (Your name, your e-mail
and your disks are in `host.scm` and `disk.scm`, which stay on the machine.)
Every file in `private/` is optional:

| File | Does |
|---|---|
| `private/home.scm` | A list of Guix Home services, added to `home.scm`'s: more programs, files in your home, environment variables |
| `private/system.scm` | A list of system services, added to `system.scm`'s |
| `private/settings.scm` | Data overriding `(my settings)`, e.g. `((flavour . nord) (font-size . 12))` |
| `private/config/…` | Files linked into `~/.config` at the same paths; one with a public file's name replaces it |
| `private/config/hubert/private.scm` | Loaded at the end of Hubert's `init.scm` (likewise `gliver/private.scm`, `page/private.scm`) |

For example, a `private/home.scm` with two more programs:

```scheme
(use-modules (gnu home services) (gnu packages))
(list (simple-service 'my-programs home-profile-service-type
                      (specifications->packages '("keepassxc" "mpv"))))
```

And a `private/config/hubert/private.scm` for a wider text column:

```scheme
(set-option! 'measure 90)
```

- Prefer a few lines in a `private.scm` to a copy of a whole public file: the
  copy replaces the original and no longer gets its improvements.
- Keep it with `git init` there and a private remote. On a new machine,
  install Schemium, `git clone` your repository into `~/schemium/private`
  and run `schemium reconfigure`.
- No passwords or keys in it: Guix copies the files into `/gnu/store`, which
  every user of the machine can read.
- Something that would be useful to everyone belongs in this repository: send
  a pull request.

The assistant knows all this too ([config/hubert/assistant.md](config/hubert/assistant.md)
goes with every chat): ask it for a change, and it proposes it in `private/`.

## Project environments

Guix loads a project's `manifest.scm` or `guix.scm` with `guix shell`.
`dev` runs a command in it from anywhere in the project, without
authorizing the folder:

```sh
dev make test        # in the project's environment
dev                  # bash in it
touch .fhs           # mark a project that needs /lib64 (npm, workerd)
echo '--share=~/.npm' >> .fhs
dev npx wrangler dev # now in a container with a usual file system layout
```

## How the session runs

greetd shows a login prompt on virtual terminal 7. After login it starts a
login shell (so Guix Home's environment is set), a D-Bus session bus, and
`river -c gliver-loop`. The loop runs Gliver and starts it again if it
crashes, for as long as River runs: windows stay open and only their
arrangement is lost (a known limit). Gliver reads
`~/.config/gliver/init.scm`, which imports `(my settings)` and falls back to
its own defaults if that fails.

On another Linux desktop with Nix (Hyprland, for example) the session runs
as one window: `nix run .#nested` from this checkout, with Hubert built in
a checkout next to it (`../hubert`). See [DESIGN.md](DESIGN.md#nested-on-another-desktop).

The passwords typed during installation are hashed on the installer and set
at the first boot from a root-only file that is then deleted; they never
enter the store. The first boot also locks root.

## Testing

```sh
tests/vm/install-test.sh
```

Boots the official Guix 1.5.0 installation image in QEMU (UEFI, KVM),
types its way to a root shell on the serial port, mounts a CD with this
checkout and parti's, and runs `install.sh` with every answer given as an
option. Then it boots the installed disk, answers the two passphrase
prompts, logs in on the serial console and checks: btrfs on LUKS, the
password set and the file gone, root locked, `sudo`, greetd, the home,
`(my settings)` and the fonts, River and Gliver running, Gliver's log,
Hubert opening at login, Super+Return opening another Hubert window,
Super+Shift+Return opening foot, and Gliver coming back after it is killed.
Screenshots and serial transcripts go to `~/.cache/schemium-vm/`. Needs Nix,
KVM, network access and about an hour; the installation image (1.2 GB) is
shared with parti's tests in `~/.cache/parti-vm/`. The test logs the user
in without a password (`--autologin`) and puts a console on the serial port
(`--serial-console`); a normal install does neither.

`tests/vm/install-test.sh --own-iso iso/schemium-….iso` does the same with
[an image of our own](#from-an-image-of-its-own), and writes what was not on
it to `not-on-the-image.txt`.

## Next steps

The build order, with what is done and what is open, is in
[DESIGN.md](DESIGN.md#build-order): next are Hubert with many windows, the
shell buffer, kinds and q, and a week of real use for the machine and page.

## License

GPL-3.0-or-later, like Gliver, whose package definition is copied here.
