# Testing the installer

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
[an image of our own](install.md#from-an-image-of-its-own), and writes what was not on
it to `not-on-the-image.txt`.
