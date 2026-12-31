#!/bin/sh
# Make a pen drawing for the top of a page (`page-drawing`) from a scan of
# an etching or a drawing: ink on a transparent background, the paper's tone
# taken out, the edges faded.
#   tools/ink-drawing.sh scan.jpg 2330x760+365+640 village
# cuts WIDTHxHEIGHT+X+Y out of the scan (best three times as wide as high)
# and makes art/village.png. Needs ImageMagick 7.
set -eu
[ $# = 3 ] || { sed -n '2,8s/^# \{0,1\}//p' "$0" >&2; exit 1; }
out="$(dirname "$0")/../art/$3.png"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
# Darkness compared with the paper around it becomes opacity.
magick "$1" -crop "$2" +repage -colorspace Gray -resize 2200x \
  \( +clone -blur 0x60 \) -compose Divide_Src -composite -level 42%,88% -negate "$tmp/ink.png"
w=$(magick identify -format %w "$tmp/ink.png"); h=$(magick identify -format %h "$tmp/ink.png")
magick -size "${w}x$h" xc:black -fill white \
  -draw "roundrectangle 130,60 $((w - 130)),$((h - 150)) 90,90" -blur 0x55 "$tmp/fade.png"
magick "$tmp/ink.png" "$tmp/fade.png" -compose Multiply -composite "$tmp/opacity.png"
magick -size "${w}x$h" xc:'#1a1815' "$tmp/opacity.png" -alpha off \
  -compose CopyOpacity -composite "$out"
