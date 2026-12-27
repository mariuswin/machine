# Deviations from SPEC.md

Where the machine differs from the spec, and choices the spec leaves open.

## Build step 1

1. **An installer script.** Not in the spec (asked for on 2026-12-26).
   `install.sh` runs on the official Guix installation image, partitions
   with parti and installs with `guix system init`. parti became a Guix
   channel for this (`.guix-channel` in parti), so `system.scm` loads the
   disk description through `(parti guix)` and `disk.scm` stays the only
   description of the disks.
2. **Installed through `guix time-machine`.** The installation image
   (Guix 1.5.0) has River 0.3.12; Gliver needs River 0.4 or later. The
   installer therefore builds the system with the Guix revision pinned in
   `channels.scm` (master of 2026-12-23, River 0.5.1). This downloads that
   Guix first and takes longer than a plain `guix system init`.
3. **The repository lives in `/etc/machine`**, owned by root, and is
   rebuilt with `sudo /etc/machine/bin/machine reconfigure`. The spec does
   not say where it lives. `host.scm` and `disk.scm` sit beside it and are
   not in git.
4. **`host.scm` holds what differs between machines** (host name, user,
   time zone, locale, keyboard). It is data, read with `read` (rule 3), by
   `system.scm` and by `(my settings)` through `host-ref`; `install.sh`
   writes it with Guile's `write`.
5. **Login manager: greetd with agreety** (a text prompt) on virtual
   terminal 7. The spec says only "the login manager". The session is
   `dbus-run-session river -c gliver-loop` inside a login shell.
6. **Gliver restarts by itself.** The spec's failure table asks for a
   restart loop: `gliver-loop` (a small Guile program in `system.scm`)
   starts Gliver again while River's socket exists.
7. **Gliver's package is wrapped** so that `gliver` finds its own modules
   and Guile-Cairo's without anything on the user's load path, and is
   built with `guile-3.0` (the spec's one Guile version) instead of
   upstream's `guile-3.0-latest`.
8. **`(my settings)` reaches Guile programs through
   `~/.config/machine`**: Guix Home puts a copy of `my/settings.scm` and
   `host.scm` there and adds it to `GUILE_LOAD_PATH`. It exports, beyond
   the spec's `font-text`, `font-code` and `theme`: `font-ui`,
   `font-size`, `terminal`, `keyboard-layouts` and `host-ref`.
9. **Passwords chosen at install time are set at the first boot** from a
   root-only file (`/etc/machine-passwords`, a `chpasswd -e` hash list)
   that is then deleted, so they never enter the world-readable store. The
   first boot also locks root; the user is in `wheel` and uses `sudo`.
10. **IceCat is the ordinary browser** of step 1, and screen locking is
    swaylock through the screen-locker service (Gliver has none).
11. **No swap.** Swap outside the encrypted volume would leak memory to
    disk; encrypted swap or a swap file on btrfs can come later.
12. **Not yet in step 1:** `sys/`, `config/hubert/`, `config/page/` and
    the sys package (later steps); mbsync, msmtp and notmuch
    configuration (step 8).
13. **page is installed ahead of step 7** (first cut, 2026-12-27): the
    package in `my/packages.scm` is copied from `guix.scm` in page's
    repository and pinned to a commit. The VM test checks that it loads and
    that it shows a local page and writes `~/history.scm`. IceCat stays
    until page has been the browser for a week.
14. **Hubert is installed ahead of its step** (2026-12-27), pinned to a
    commit in `my/packages.scm`:
    - GPUI needs Rust 1.100 and the pinned Guix stops at 1.98, so
      `my/rust.scm` builds 1.99 and 1.100 the way Guix chains its Rusts.
      Nothing serves them as substitutes: the first build compiles both
      (about two hours on 10 cores). Drop the module once Guix has 1.100.
    - helix-core comes from Guix's helix source (the same 25.07.1 tag),
      packaged as crates by `rust-helix`.
    - Guix's helix builds no tree-sitter grammars, so Hubert has no syntax
      highlighting on the machine yet.
    - The package runs no tests: Hubert's GUI tests need a compositor.
    - Updating Hubert: new commit and hash in `my/packages.scm`, then
      `python3 tools/gen-crates.py <hubert>/Cargo.lock my/rust-crates.scm`.
