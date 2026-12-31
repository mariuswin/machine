# Install

The installer erases the disk you give it. Try it in a virtual machine
first.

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
assistant, and Super+/ lists Gliver's keys. [KEYS.md](../KEYS.md) has every key of Hubert,
Gliver and page, and the grammar they share. The volume and brightness keys work, Print saves the screen and
Shift+Print a region to `~/pictures/screenshots`; the volume, battery and
clock are in Hubert's status line. Links and HTML files opened from Hubert (or anything using
`xdg-open`) open in page. The screen is
never empty: when the last window closes, Hubert opens again. The root account is locked; the user
may use `sudo`.

The first hour after that (passwords from KeePassXC into passage, the SSH
key, the assistant's keys, the keys to learn) is in
[ONBOARDING.org](../ONBOARDING.org), as commands to copy.

## From an image of its own

The [installation image](https://schemium.dev/download/schemium.iso) (4.7 GB,
[checksum](https://schemium.dev/download/schemium.iso.sha256)) has all of Schemium
on it: the pinned Guix, the standard kernel with firmware for Wi-Fi, and
every program already built, so that an install copies from the stick
instead of downloading and compiling (45 minutes in a virtual machine). Write it to a USB stick (this erases
the stick), with the name of your stick for `sdX`:

```sh
sha256sum -c schemium-*.iso.sha256
sudo dd if=schemium-….iso of=/dev/sdX bs=4M status=progress
```

Turn off Secure Boot, boot from the stick, press Enter, and:

```sh
nmtui               # Wi-Fi; a cable works by itself
install-schemium    # the same questions as above
```

`nix run .#iso` (on any Linux with Nix, without root) makes such an image
yourself, in `iso/`. The first image takes hours (it compiles Rust and Hubert) and some 40 GB in
`~/.cache/schemium-guix`; the next ones only build what changed. It holds
what git knows, never `private/`, `host.scm` or `disk.scm`.

## Without questions

Every question has an option (`sh install.sh --help`), for example:

```sh
sh install.sh --disk /dev/nvme0n1 --user anna --full-name 'Anna Example' \
  --email anna@example.org --host lap --timezone Europe/Berlin --keyboard de
```

## Without nonfree firmware

The machine runs the standard
Linux kernel, nonfree firmware and CPU microcode from
[nonguix](https://gitlab.com/nonguix/nonguix), so Wi-Fi, graphics and
the rest work on ordinary hardware, and it trusts nonguix's substitute
server for them. To opt out, install with `sh install.sh --libre` (or set
`(libre . #t)` in `~/schemium/host.scm` and reconfigure): Guix's free
kernel, linux-libre, and no firmware blobs. The nonguix channel is still
fetched then, but nothing from it is used.
