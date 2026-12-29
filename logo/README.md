# The Schemium logo

Schemium is drawn as a chemical element, the way a periodic table prints
one: a tile with the atomic number, the symbol, the name and the atomic
mass. The symbol is the Scheme file ending.

- **Symbol `Scm`** (concept B: `.scm`): what every file of this machine
  ends with, from `system.scm` to `home.scm`.
- **Number 75**: Scheme was born in 1975.
- **Mass 349**: MIT AI Memo 349, *Scheme: An Interpreter for Extended
  Lambda Calculus* (Sussman and Steele, December 1975), where it was first
  described.
- **Name SCHEMIUM.**

Colours are the machine's `paper-light` theme: ink `#16161a`, paper
`#f4f2ed`, nothing else. The letters are the machine's own fonts from
`my/settings.scm`, Libertinus (text) and Cascadia Code (code), converted to
paths: the SVGs embed no font and need none installed. Both fonts are under
the SIL Open Font License, which allows that; the logo is artwork, not font
software, and sits under the repository's licence.

## Concepts

| | Concept | Symbol | Look |
|---|---|---|---|
| **A** (primary) | `a-tile/`: the element tile | `Scm` in Libertinus Serif | outlined square, number top left, mass top right, name below |
| B | `b-file/`: the file | `.scm` in Cascadia Code | solid square, letters cut out, number top left |
| C | `c-list/`: the list | `Scm` in Libertinus Sans | the tile's sides are a Lisp's parentheses: `(Scm)` |

**A is the primary logo**: it is unmistakably an element tile, carries
number, mass and name, and its thin frame and serif fit the institutional,
restrained direction. B is the strongest at 16 to 32 pixels and suits a
terminal or code context (GitHub avatar, boot splash); C is the most
playful.

Previews of every file on light and dark backgrounds, with the icon at 64,
32 and 16 pixels: `preview/a-tile.png`, `preview/b-file.png`,
`preview/c-list.png`; the 32-pixel icons alone are `preview/*-icon-32.png`.

## Files (per concept folder)

| File | Use |
|---|---|
| `schemium-tile-light.svg` | the full tile, ink on a transparent ground (light pages) |
| `schemium-tile-dark.svg` | the same in paper colour (dark pages) |
| `schemium-wordmark-light.svg`, `-dark.svg` | tile and the name SCHEMIUM beside it, for headers |
| `schemium-icon-light.svg`, `-dark.svg` | symbol only, heavier, for favicons and 16 to 48 px |
| `schemium-avatar.svg` | monochrome on an opaque square (GitHub avatar, splash) |

In a README, light and dark together:

```html
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/a-tile/schemium-tile-dark.svg">
  <img src="logo/a-tile/schemium-tile-light.svg" alt="Schemium" width="120">
</picture>
```

## Changing it

The SVGs are generated; edit `tools/build.py` (layout, sizes, number,
mass) rather than the SVGs, then rebuild and re-render the previews:

```sh
nix shell --impure --expr '(builtins.getFlake "nixpkgs").legacyPackages.x86_64-linux.python3.withPackages (p: [p.fonttools])' \
  -c python3 logo/tools/build.py
nix shell nixpkgs#librsvg nixpkgs#imagemagick -c sh logo/tools/preview.sh
```

`build.py` finds the fonts with `fc-match` (on this machine they are
installed); elsewhere set `LIBERTINUS_DIR` and `CASCADIA_DIR` to the
folders holding the `.otf` files.
