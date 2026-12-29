#!/bin/sh
# Render the logo SVGs to PNG previews in logo/preview/, to check that they
# render and that the icons read at 32 and 16 pixels. Run from the
# repository root:
#
#   nix shell nixpkgs#librsvg nixpkgs#imagemagick -c sh logo/tools/preview.sh
set -eu
out=logo/preview
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$out"

for c in a-tile b-file c-list; do
  for t in light dark; do
    if [ $t = light ]; then bg='#ffffff'; else bg='#0d1117'; fi
    rsvg-convert -h 240 -b "$bg" logo/$c/schemium-tile-$t.svg -o "$tmp/$c-$t-1.png"
    rsvg-convert -h 240 -b "$bg" logo/$c/schemium-wordmark-$t.svg -o "$tmp/$c-$t-2.png"
    for px in 64 32 16; do
      # Rendered small, then enlarged without smoothing: what a tab shows.
      rsvg-convert -w $px -h $px -b "$bg" logo/$c/schemium-icon-$t.svg -o "$tmp/i.png"
      magick "$tmp/i.png" -filter point -resize 240x240 "$tmp/$c-$t-3-$px.png"
    done
    magick montage "$tmp/$c-$t-1.png" "$tmp/$c-$t-2.png" \
      "$tmp/$c-$t-3-64.png" "$tmp/$c-$t-3-32.png" "$tmp/$c-$t-3-16.png" \
      -tile 5x1 -geometry +20+20 -background "$bg" "$tmp/$c-$t.png"
  done
  magick "$tmp/$c-light.png" "$tmp/$c-dark.png" -append "$out/$c.png"
  rsvg-convert -w 32 -h 32 logo/$c/schemium-icon-light.svg -o "$out/$c-icon-32.png"
  echo "$out/$c.png"
done
