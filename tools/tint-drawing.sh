#!/bin/sh
# Ink a wallpaper of art/ in other colours, from dark to light:
#   tools/tint-drawing.sh arkona arkona-mine '#101020' '#50506a' '#e0d0c0'
# makes art/arkona-mine.png. Needs ImageMagick 7.
set -eu
cd "$(dirname "$0")/../art"
[ $# -ge 4 ] || { sed -n '2,5s/^# \{0,1\}//p' "$0" >&2; exit 1; }
from=$1 to=$2; shift 2
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
# One pixel per colour, stretched to a smooth scale of 256.
for colour; do set -- "$@" "xc:$colour"; shift; done
magick -size 1x1 "$@" -append -filter triangle -resize '1x256!' "$tmp/scale.png"
magick "$from.png" -colorspace Gray -normalize -depth 8 "$tmp/gray.png"
magick "$tmp/gray.png" "$tmp/scale.png" -clut -colors 256 "PNG8:$to.png"
