#!/bin/sh
# End-to-end install test in QEMU (see tests/vm/install-test.py).
#
#   tests/vm/install-test.sh [--boot-only]
#   tests/vm/install-test.sh --own-iso iso/schemium-DATE-COMMIT.iso
#
# With --own-iso it installs from Schemium's own image (nix run .#iso).
# Without, it uses the Guix 1.5.0 installation image from parti's cache
# (~/.cache/parti-vm; downloaded if missing) and a parti checkout next to
# this repository (or $PARTI). Needs Nix, KVM and network access.
set -eu
top=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
parti=${PARTI:-$top/../parti}
cache=${PARTI_VM_CACHE:-$HOME/.cache/parti-vm}
iso_name=guix-system-install-1.5.0.x86_64-linux.iso
iso=$cache/$iso_name
own=
if [ "${1-}" = --own-iso ]; then
  own=--own-iso iso=$2
  shift 2
fi
mkdir -p "$cache"
if [ ! -f "$iso" ]; then
  nix shell nixpkgs#aria2 -c aria2c -x 8 -s 8 -d "$cache" -o "$iso_name.part" \
    "https://ftpmirror.gnu.org/gnu/guix/$iso_name" "https://ftp.gnu.org/gnu/guix/$iso_name"
  mv "$cache/$iso_name.part" "$iso"
fi
ovmf=$(nix build --no-link --print-out-paths nixpkgs#OVMF.fd)
exec nix shell nixpkgs#python3 nixpkgs#qemu_kvm nixpkgs#xorriso nixpkgs#git -c \
  python3 "$top/tests/vm/install-test.py" \
    $own --iso "$iso" --parti "$parti" \
    --ovmf-code "$ovmf/FV/OVMF_CODE.fd" --ovmf-vars "$ovmf/FV/OVMF_VARS.fd" \
    --workdir "${SCHEMIUM_VM_WORKDIR:-$HOME/.cache/schemium-vm}" "$@"
