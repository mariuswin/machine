# Your machine

Upgrading, changing and rolling back.

Everything is in `~/schemium`, a git checkout of this repository. Your own
changes go into its `private` folder (see [Your own things](#your-own-things-the-private-overlay)),
the rest is only pulled. Its `bin` is on `PATH`:

```sh
schemium upgrade      # the newest Schemium: fetch, show what's new, build, switch
schemium reconfigure  # build and switch after a change of yours; asks for sudo to switch
schemium check        # does Hubert's configuration load? (reconfigure asks this too)
schemium rollback     # back to the previous generation
```

`schemium upgrade` switches only if the new version built. If it didn't, the
machine runs on as before and the checkout goes back to the old version. It
brings the Guix revision this repository was tested with. Hubert's status
line says "Guix 45 days old" once that is older than a month: time to
upgrade.

Before it switches, `schemium reconfigure` (and so `upgrade`) loads Hubert's
`init.scm` and your `private.scm` in a Hubert without a window, and stops
if they have an error. `schemium check` does only that, with the Hubert you
have. If Hubert is unusable anyway, start `hubert --safe` from a terminal: it
skips both files. A rollback does not mend a mistake in `private/`: the next
reconfigure brings it back.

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
| `demo/` | Makes the films and pictures here, in Hubert's and page's READMEs and on schemium.dev: `nix run .#demo` ([how](../demo/README.md)) |
| `config/gliver/init.scm` | Gliver's configuration, linked to `~/.config/gliver/` |
| `config/page/init.scm` | page's configuration (keys, per-site rules, web search), linked to `~/.config/page/` |
| `host.scm`, `disk.scm` | This machine only, written by `install.sh`, not in git |
| `install.sh` | The installer |
| `installer.scm`, `tools/iso.sh` | The installation image (`nix run .#iso`) |
| `bin/schemium` | reconfigure, build, check, update, rollback, repl |
| `bin/dev` | A command in the project's Guix environment ([more](projects.md)) |
| `private/` | Your private overlay, not in git (see below) |
| `tests/check.sh` | Tests of `schemium check` |
| `tests/vm/` | The install test in QEMU |

The repository is also a Guix channel (`.guix-channel`), so another
configuration can use `(my packages)`.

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

The assistant knows all this too ([config/hubert/assistant.md](../config/hubert/assistant.md)
goes with every chat): ask it for a change, and it proposes it in `private/`.
