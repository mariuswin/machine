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
10. **IceCat was the ordinary browser** of step 1 and stays installed
    beside page (see 13); screen locking is swaylock through the
    screen-locker service (Gliver has none).
11. **No swap.** Swap outside the encrypted volume would leak memory to
    disk; encrypted swap or a swap file on btrfs can come later.
12. **Not yet in step 1:** `sys/` and
    the sys package (later steps); mbsync, msmtp and notmuch
    configuration (step 8).
13. **page is installed ahead of step 7** (first cut 2026-12-27, the
    machine's browser since 2026-12-29): the package in `my/packages.scm`
    is copied from `guix.scm` in page's repository and pinned to a commit.
    - page is the default browser: Guix Home's
      `home-xdg-mime-applications-service-type` writes `~/.config/mimeapps.list`
      (http, https, HTML: `page.desktop`, which page installs), so
      `xdg-open` (now installed; Hubert opens files with it) hands links
      to the running page, and `BROWSER=page` covers programs that do not
      ask xdg-open.
    - Super+B opens a page window with its picker in the focused
      container (Gliver's defaults leave s-b free).
    - `config/page/init.scm` is linked to `~/.config/page/`: the spec's two
      keys and, commented, a site rule and the web search.
    - `my/settings.scm` gained `color-paper` and `color-ink` (Gliver's
      tab colours until now): Gliver's tabs and page's picker take them.
    - passage (`pass-age`) is installed and `PASSAGE_DIR` is `~/pass`, so
      page's fill-login works once the password kind (step 6) has records.
    - The VM test checks that page loads, shows a local page and writes
      `~/history.scm`, that it is the default browser, and that `xdg-open`
      opens an HTML file in page (in the VM's graphical session it goes to the
      running page).
    - IceCat stays until page has been the browser for a week (step 7's
      test); then drop it from `home.scm`.
14. **Hubert is installed ahead of its step** (2026-12-27), pinned to a
    commit in `my/packages.scm`:
    - GPUI needs Rust 1.100 and the pinned Guix stops at 1.98, so
      `my/rust.scm` builds 1.99 and 1.100 the way Guix chains its Rusts.
      Nothing serves them as substitutes: the first build compiles both
      (about two hours on 10 cores). Drop the module once Guix has 1.100.
    - helix-core comes from Guix's helix source (the same 25.07.1 tag),
      packaged as crates by `rust-helix`.
    - Guix's helix builds no tree-sitter grammars (helix fetches them at
      build time, which Guix's sandbox does not allow). `helix-runtime`
      does what nixpkgs' `helix.runtime` does: all 247 grammars of helix's
      `languages.toml`, locked in `my/helix-grammars.scm` (generated by
      `tools/gen-grammars.py`; the hashes equal nixpkgs' `grammars.json`)
      and compiled at build time, next to helix's queries. One repository
      has moved since helix pinned it (go-template), the generator maps it.
    - The package runs no tests: Hubert's GUI tests need a compositor.
    - Updating Hubert: new commit and hash in `my/packages.scm`, then
      `python3 tools/gen-crates.py <hubert>/Cargo.lock my/rust-crates.scm`;
      when Hubert moves to a new helix, also
      `python3 tools/gen-grammars.py <helix>/languages.toml my/helix-grammars.scm`.
15. **The paper look covers the whole machine** (the user's decision,
    2026-12-28):
    - Hubert's paper flavour is the machine's standard
      (`config/hubert/init.scm`), with one change: a status line (clock,
      battery) instead of the running head, because Gliver shows no bar.
      Hubert gained a `tick` hook for it (every ten seconds), so the clock
      moves without input.
    - Gliver has no status bar, no borders and no gaps at the screen
      edges; side-by-side windows are parted by a one-pixel black line
      (the black background in a one-pixel gap). Tabs show only for stacked
      windows, in ink and paper colours.
    - Splits belong to Gliver; Hubert has none.
    - At login Gliver opens one Hubert window on the home folder (dired).
      The screen is never empty: a new split opens Hubert in its half, a
      container whose last window closed goes, and when the last window
      closes Hubert opens again. Super+Return opens Hubert, Super+Shift+Return
      foot; programs start from Hubert (Alt+O A).
    - Later: one table of text-editing keys in `my/settings.scm`, from which
      `~/.inputrc` (Bash and Gash in foot) is generated, so every text
      field edits like Hubert.
16. **The standard Linux kernel and nonfree firmware by default** (the
    user's decision, 2026-12-29; answers the spec's open question whether
    the hardware runs on Guix's free kernel). The test PC's Intel Wi-Fi
    (AC 9560) has no firmware in linux-libre, so it had no network. Now
    nonguix is a pinned channel, and `system.scm` uses its `linux`,
    `linux-firmware` and `microcode-initrd`, with nonguix's substitute
    server and key (`my/nonguix.pub`) so the kernel is not compiled. Opt
    out with `install.sh --libre` or `(libre . #t)` in `host.scm`; the
    README says so at the top.
