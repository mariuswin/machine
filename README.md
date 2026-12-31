<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/b-file/schemium-tile-dark.svg">
  <img src="logo/b-file/schemium-tile-light.svg" alt="Schemium: element tile with the symbol .scm, number 75, mass 349" width="120">
</picture>

# Schemium

**Your whole system, declared in Guile Scheme.**

[schemium.dev](https://schemium.dev) | [Install](#install) | [Keys](KEYS.md) | [Design](DESIGN.md)

Schemium is a Linux desktop on top of [GNU Guix](https://guix.gnu.org). One
git repository builds the computer, from the disk layout to the colour of
the status line:

- **System:** Disks, services, programs and fonts are declared in a few
  Scheme files. `schemium upgrade` builds the next version before it
  switches, and `schemium rollback` goes back.
- **Windows:** [Gliver](https://codeberg.org/ebeem/gliver) tiles them on
  [River](https://codeberg.org/river/river), a Wayland compositor. No other
  program here splits, stacks or tabs.
- **Editor, folders, shell:** [Hubert](https://github.com/mariuswin/hubert)
  does all three, and typesets Markdown and Org while you write.
- **Browser:** [page](https://github.com/mariuswin/page) is one web page in
  one window. History and bookmarks are plain files.
- **Assistant:** [Schemer](https://github.com/mariuswin/schemer) lives in
  Hubert and works with Hubert's own commands. What it wants to change
  waits in your text until you accept it.
- **REPL:** Every part is a running Guile program you can talk to. Redefine
  a function and it is used at once.

<p align="center">
  <a href="docs/media/schemium-demo.mp4"><img src="docs/media/schemium-demo.gif" alt="Screen recording: an Org file opens in Hubert, the screen splits and page loads schemium.dev, the agent is asked to check a table, and its correction is accepted in the file" width="860"></a><br>
  <sub>One session, keyboard only. The model's answer is scripted for the recording; the tool calls and the proposal are real. Waits are shortened. <a href="docs/media/schemium-demo.mp4">Full video (MP4)</a></sub>
</p>

## Install

> **Experimental, and the installer erases the disk you give it.** Try it in
> a virtual machine first.

[Download the installation image](https://schemium.dev/download/schemium.iso)
(4.7 GB, [checksum](https://schemium.dev/download/schemium.iso.sha256)).
Every program is on it, already built; copying took 45 minutes in our test.
Write it to a USB stick (this erases the stick), turn off Secure Boot, start
from the stick, and:

```sh
nmtui               # Wi-Fi; a cable works by itself
install-schemium
```

Or boot the [Guix System installation image](https://guix.gnu.org/download/)
(1.5.0 or later), switch to a text console (Ctrl+Alt+F3), connect to the
network, and as root:

```sh
guix shell curl nss-certs -- curl -fsSLO https://raw.githubusercontent.com/mariuswin/schemium/main/install.sh
sh install.sh
```

It asks its questions, shows you the disk, and asks once more before erasing
it. Then it downloads a few gigabytes, which takes 30 to 90 minutes. You
reboot into an encrypted system with one Hubert window open on your home
folder.

By default you get the standard Linux kernel and nonfree firmware from
[nonguix](https://gitlab.com/nonguix/nonguix), because many Wi-Fi cards need
it. If yours doesn't: `sh install.sh --libre`.

What the installer does, installing without questions, and building your own
USB image: [docs/install.md](docs/install.md). After that,
[ONBOARDING.org](ONBOARDING.org) covers the first hour.

## Flavours

One setting changes the editor, the browser, the terminal and the windows
together. **paper** is the standard:

![The paper flavour: a Markdown page in a serif face, a pen drawing of a village at its top, beside a web page](docs/media/flavour-paper.png)

| **nord** | **catppuccin** (Mocha) | **gruvbox** |
|---|---|---|
| ![The Nord flavour: cool greys and blues](docs/media/flavour-nord.png) | ![The Catppuccin flavour: dark violet with pastel colours](docs/media/flavour-catppuccin.png) | ![The Gruvbox flavour: warm browns with yellow](docs/media/flavour-gruvbox.png) |

A flavour of your own is a dozen colours and a few settings:
[docs/flavours.md](docs/flavours.md).

## Your own things

This repository is public and you only pull it. Your changes go into
`~/schemium/private/`, a git repository of your own that is loaded last, so
what it says wins and an upgrade never runs into it.

```scheme
;; ~/schemium/private/settings.scm
((flavour . nord) (font-size . 12))
```

```sh
schemium reconfigure  # build and switch, after a change of yours
schemium upgrade      # the newest Schemium; switches only if it built
schemium rollback     # back to the previous generation
```

There is also `schemium update`, which moves Guix itself to its newest
commit. That one is for maintaining Schemium; on your own machine it gets in
the way of the next upgrade.

Don't put passwords or keys in `private/`. Guix copies the files into
`/gnu/store`, where every user of the machine can read them.

More, with examples: [docs/your-machine.md](docs/your-machine.md).

## Documentation

| Document | What is in it |
|---|---|
| [Install](docs/install.md) | The installer step by step, its options, your own image |
| [First hour](ONBOARDING.org) | Passwords, SSH key, the assistant's keys, as commands to copy |
| [Keys](KEYS.md) | Every key of Hubert, Gliver and page, and the grammar they share |
| [Your machine](docs/your-machine.md) | Upgrading, what each file holds, the private folder |
| [Flavours](docs/flavours.md) | Choosing a look and making one |
| [REPL](docs/repl.md) | Talking to the running desktop |
| [Projects](docs/projects.md) | A project's own tools, with `dev` |
| [Session](docs/session.md) | From login to the first window; Schemium in a window on another desktop |
| [Testing](docs/testing.md) | The install test in QEMU |
| [Design](DESIGN.md) | How it all fits together, and why |

## Status

The machine, the windows, the editor with its shell, the browser and the
search over files, notes and bookmarks are built. Mail and music are not.
The full list is the [build order](DESIGN.md#build-order).

## License

GPL-3.0-or-later, like Gliver, whose package definition is copied here.
