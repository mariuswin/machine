#!/usr/bin/env bash
# Build Schemium's installation image, on any Linux with Nix:
#
#   nix run .#iso                 # -> iso/schemium-DATE-COMMIT.iso
#   nix run .#iso -- system       # only build the system an install would get
#   nix run .#iso -- shell        # a shell in the sandbox, with guix
#
# Needs no root and no installed Guix: Guix and its build daemon run in a
# sandbox whose /gnu/store is ~/.cache/schemium-guix (some 30 GB; delete it
# with `chmod -R u+w` first, the next build then downloads everything anew).
# Only the files git knows get onto the image: never private/, host.scm or
# disk.scm.
set -euo pipefail

# ----- in the sandbox --------------------------------------------------------

if [ "${1-}" = --inside ]; then
  what=$2
  for key in "$GUIX_KEYS"/{bordeaux.guix.gnu.org,ci.guix.gnu.org}.pub /stage/my/nonguix.pub; do
    guix archive --authorize < "$key"
  done
  guix-daemon --max-jobs=3 --cores="${CORES:-6}" --substitute-urls="https://bordeaux.guix.gnu.org https://ci.guix.gnu.org https://substitutes.nonguix.org" \
    > /tmp/daemon.log 2>&1 &
  until [ -S /var/guix/daemon-socket/socket ]; do sleep .2; done
  commits() { grep -o '(commit "[0-9a-f]*"' | sort; }
  if [ "$(guix describe -p ~/guix -f channels 2>/dev/null | commits)" != "$(commits < /stage/channels.scm)" ]; then
    guix pull --allow-downgrades -C /stage/channels.scm -p ~/guix
  fi
  export PATH=$HOME/guix/bin:$PATH
  cd /stage
  # A download that fails must not stop the others; what is done stays done,
  # so a second and third try only do the rest.
  again() {
    local try
    for try in 1 2 3; do
      "$@" && return
      echo "iso.sh: try $try failed" >&2
      sleep 20
    done
    return 1
  }
  case $what in
    system) again guix system build --keep-going --max-silent-time=3600 -L /stage/modules system.scm ;;
    shell) exec bash ;;
    iso) again guix system image --keep-going --max-silent-time=3600 -t iso9660 --label=SCHEMIUM -L /stage/modules -r /tmp/iso installer.scm ;;
    *) echo "iso.sh: system, shell or nothing" >&2; exit 2 ;;
  esac
  exit
fi

# ----- outside ---------------------------------------------------------------

[ -f installer.scm ] || { echo "start it in a checkout of schemium" >&2; exit 1; }
top=$PWD
cache=${SCHEMIUM_GUIX_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/schemium-guix}
mkdir -p "$cache"/{gnu/store,var/guix,var/log,home,tmp,etc-guix,stage}

# The files of the checkout, a made-up machine, and parti at its pin.
commit=$(git rev-parse --short HEAD)      # now: the checkout may move on meanwhile
stage=$cache/stage
rm -rf "$stage"
# A checkout with its newest commit, so `git pull` works once installed.
git clone -q --depth 1 "file://$top" "$stage"
git -C "$stage" remote set-url origin https://github.com/mariuswin/schemium
[ -z "$(git status --porcelain)" ] || echo "iso.sh: with changes that are not committed" >&2
git ls-files -z | xargs -0 ls -d 2>/dev/null | tar -c -T - | tar -C "$stage" -x
cat > "$stage/host.scm" <<'SCM'
((host-name . "schemium") (user . "user") (full-name . "") (email . "")
 (checkout . "/home/user/schemium") (timezone . "Etc/UTC")
 (locale . "en_US.utf8") (keyboard "us"))
SCM
cat > "$stage/disk.scm" <<'SCM'
(disk
 (name "main") (device "/dev/sda") (type 'gpt)
 (partitions
  (list (partition (label "ESP") (size "512M") (type (quote efi)))
        (partition
         (label "root") (size 'rest) (type 'luks) (luks-name "cryptroot")
         (passphrase-file "/root/luks.key")
         (content (filesystem (type (quote btrfs)) (label "root")
           (mount-options (quote ("compress=zstd")))
           (subvolumes
            (list (subvolume (name "@root") (mount-point "/"))
                  (subvolume (name "@home") (mount-point "/home")
                             (mount-options (quote ("noatime"))))))))))))
SCM
parti_commit=$(sed -n '/(name .parti)/,/commit/s/.*(commit "\([0-9a-f]*\)").*/\1/p' channels.scm)
rm -rf "$cache/parti"
git clone -q https://github.com/mariuswin/parti "$cache/parti"
git -C "$cache/parti" checkout -q "$parti_commit"
rm -rf "$cache/parti/.git"
# The same files give the same image, whenever it is built.
find "$stage" "$cache/parti" -exec touch -h -d @1 {} +

etc=()
for f in passwd group hosts nsswitch.conf resolv.conf ssl services protocols; do
  if [ -e /etc/$f ]; then etc+=(--ro-bind "$(readlink -f "/etc/$f")" "/etc/$f"); fi
done
rm -f "$cache/tmp/iso"
bwrap --tmpfs / --ro-bind /nix /nix --ro-bind-try /bin /bin --ro-bind-try /usr /usr \
  --tmpfs /etc "${etc[@]}" --bind "$cache/etc-guix" /etc/guix \
  --dev /dev --unshare-pid --proc /proc --bind "$cache/tmp" /tmp \
  --bind "$cache/gnu" /gnu --bind "$cache/var" /var --bind "$cache/home" /home/builder \
  --ro-bind "$stage" /stage --ro-bind "$cache/parti" /parti --ro-bind "$top/tools/iso.sh" /iso.sh \
  --clearenv --setenv PARTI_SOURCE /parti --setenv PATH "$PATH" --setenv HOME /home/builder --setenv USER builder \
  --setenv TERM "${TERM:-dumb}" --setenv GUIX_KEYS "$GUIX_KEYS" \
  --setenv SSL_CERT_FILE "$CERTS" --setenv GIT_SSL_CAINFO "$CERTS" --setenv CURL_CA_BUNDLE "$CERTS" --setenv CORES "${CORES:-6}" \
  --die-with-parent \
  bash /iso.sh --inside "${1:-iso}"

if [ "${1:-iso}" = iso ]; then
  mkdir -p iso
  name=iso/schemium-$(date +%Y-%m-%d)-$commit.iso
  cp "$cache$(readlink "$cache/tmp/iso")" "$name"
  chmod u+w "$name"
  (cd iso && sha256sum "$(basename "$name")" > "$(basename "$name").sha256")
  ls -lh "$name"
fi
