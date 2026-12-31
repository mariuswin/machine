# How the session runs

greetd shows a login prompt on virtual terminal 7. After login it starts a
login shell (so Guix Home's environment is set), a D-Bus session bus, and
`river -c gliver-loop`. The loop runs Gliver and starts it again if it
crashes, for as long as River runs: windows stay open and only their
arrangement is lost (a known limit). Gliver reads
`~/.config/gliver/init.scm`, which imports `(my settings)` and falls back to
its own defaults if that fails.

On another Linux desktop with Nix (Hyprland, for example) the session runs
as one window: `nix run .#nested` from this checkout, with Hubert built in
a checkout next to it (`../hubert`) or installed. page comes along; a
checkout next to it (`../page`) is used instead when there is one. See [DESIGN.md](../DESIGN.md#nested-on-another-desktop).

The passwords typed during installation are hashed on the installer and set
at the first boot from a root-only file that is then deleted; they never
enter the store. The first boot also locks root.

## What is in it

Besides River, Gliver, Hubert and page: foot as the terminal, portals and a
screen locker, sound (PipeWire), notifications, screenshots, an SSH agent,
and the fonts of the shared settings. IceCat stays installed beside page
until page has done a week as the only browser. The disk is encrypted.
