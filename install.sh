#!/bin/sh
# shellcheck disable=SC2034,SC2154  # ask and ask_secret assign through eval
# Install this machine on an empty disk, from the Guix System installation
# image (https://guix.gnu.org/download/). As root, with a network:
#
#   curl -fsSL https://raw.githubusercontent.com/mariuswin/schemium/main/install.sh -o install.sh
#   sh install.sh
#
# It asks for the disk, the user and the passwords, then:
#   1. partitions the disk with parti: EFI system partition (or a BIOS boot
#      partition) and a LUKS-encrypted btrfs root with @root and @home;
#   2. puts this repository where the first boot moves it to ~/schemium
#      (owned by the user), with host.scm (host name, user, name and e-mail,
#      time zone, keyboard) and disk.scm beside it;
#   3. runs `guix system init` with the Guix revision pinned in channels.scm
#      (through guix time-machine), which also sets up the user's home.
# The system gets the standard Linux kernel, firmware and CPU microcode from
# nonguix (https://gitlab.com/nonguix/nonguix), so Wi-Fi and graphics work;
# --libre keeps Guix's free kernel (linux-libre) and no firmware instead.
# Then reboot. The disk is erased; nothing is asked twice.
#
# Options (each one skips its question):
#   --disk DEV          disk to erase and install on, e.g. /dev/nvme0n1
#   --user NAME         login name          --full-name TEXT
#   --email ADDRESS     for git (with --full-name)
#   --host NAME         host name           --timezone ZONE (Europe/Berlin)
#   --keyboard LAYOUT   e.g. de, or "us intl" (layout and variant)
#   --locale LOCALE     default en_US.utf8
#   --no-encrypt        plain btrfs root instead of LUKS
#   --libre             Guix's free kernel, no nonfree firmware or microcode
#   --password-file F   the user's password (first line), instead of asking
#   --passphrase-file F the disk passphrase (whole file), instead of asking
#   --source DIR        this repository from DIR instead of cloning it
#   --parti DIR         parti from DIR instead of cloning it
#   --substitute-url U  ask this substitute server first, e.g. a machine
#                       that has built this system (guix publish)
#   --substitute-key F  that server's public key, authorized for the install
#   --yes               do not ask before erasing the disk
#   --serial-console    console on ttyS0 too (for tests in a VM)
#   --autologin         log the user in without a password (for tests)
set -eu

repo_url=https://github.com/mariuswin/schemium
parti_url=https://github.com/mariuswin/parti

disk='' user='' full_name='' email='' host='' timezone='' keyboard='' locale=en_US.utf8
encrypt=yes password_file='' passphrase_file='' source='' parti='' yes=''
serial_console=no autologin=no libre=no substitute_url='' substitute_key=''

# On Schemium's own image (installer.scm) guix is already the pinned one,
# with its channels, and the tools are installed: nothing to fetch for them.
iso=${SCHEMIUM_ISO:-no}
with() { # with PACKAGE... -- COMMAND...
  if [ "$iso" = yes ]; then
    while [ "$1" != -- ]; do shift; done
    shift; "$@"
  else
    guix shell "$@"
  fi
}

die() { echo "install.sh: $*" >&2; exit 1; }
say() { printf '\n==> %s\n' "$*"; }

while [ $# -gt 0 ]; do
  case $1 in
    --disk) disk=$2; shift ;;
    --user) user=$2; shift ;;
    --full-name) full_name=$2; shift ;;
    --email) email=$2; shift ;;
    --host) host=$2; shift ;;
    --timezone) timezone=$2; shift ;;
    --keyboard) keyboard=$2; shift ;;
    --locale) locale=$2; shift ;;
    --no-encrypt) encrypt=no ;;
    --libre) libre=yes ;;
    --password-file) password_file=$2; shift ;;
    --passphrase-file) passphrase_file=$2; shift ;;
    --source) source=$2; shift ;;
    --parti) parti=$2; shift ;;
    --substitute-url) substitute_url=$2; shift ;;
    --substitute-key) substitute_key=$2; shift ;;
    --yes) yes=yes ;;
    --serial-console) serial_console=yes ;;
    --autologin) autologin=yes ;;
    -h|--help) sed -n '3,/^set -eu/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option $1 (see --help)" ;;
  esac
  shift
done

[ "$(id -u)" = 0 ] || die "run this as root"
command -v guix >/dev/null || die "guix not found; boot the Guix System installation image"

# Questions go to the terminal even when the script comes through a pipe.
tty=/dev/tty
ask() { # ask VAR "question" "default"
  if [ -n "${3-}" ]; then printf '%s [%s]: ' "$2" "$3" >$tty; else printf '%s: ' "$2" >$tty; fi
  read -r answer <$tty || answer=
  eval "$1=\${answer:-\${3-}}"
}
ask_secret() { # ask_secret VAR "question": asks twice, no echo
  while :; do
    printf '%s: ' "$2" >$tty; stty -echo <$tty; read -r s1 <$tty || s1=; stty echo <$tty; echo >$tty
    printf 'Again: ' >$tty; stty -echo <$tty; read -r s2 <$tty || s2=; stty echo <$tty; echo >$tty
    if [ -z "$s1" ]; then echo "Empty; try again." >$tty
    elif [ "$s1" != "$s2" ]; then echo "They differ; try again." >$tty
    else eval "$1=\$s1"; return; fi
  done
}

if [ -z "$disk" ]; then
  echo "Disks:" >$tty
  lsblk -dpno NAME,SIZE,MODEL -e 7,11 >$tty
  ask disk "Disk to erase and install on"
fi
[ -b "$disk" ] || die "$disk is not a block device"
[ -n "$user" ] || ask user "Login name" ""
case $user in ''|*[!a-z0-9_-]*|[!a-z_]*) die "login name: lowercase letters, digits, - and _" ;; esac
[ -n "$full_name" ] || ask full_name "Your full name (for git; may stay empty)" ""
[ -n "$email" ] || ask email "Your e-mail address (for git; may stay empty)" ""
[ -n "$host" ] || ask host "Host name" "schemium"
[ -n "$timezone" ] || ask timezone "Time zone" "Etc/UTC"
[ -f "/run/current-system/profile/share/zoneinfo/$timezone" ] || [ -f "/usr/share/zoneinfo/$timezone" ] ||
  echo "warning: time zone $timezone not found on the installer; using it anyway" >&2
[ -n "$keyboard" ] || ask keyboard "Keyboard layout (e.g. us, de, \"us intl\")" "us"

work=/root/schemium-install        # not /tmp: cow-store hides /tmp later
mkdir -p "$work"
chmod 700 "$work"

if [ -n "$password_file" ]; then
  password=$(head -n 1 "$password_file")
else
  ask_secret password "Password for $user"
fi
if [ "$encrypt" = yes ]; then
  if [ -n "$passphrase_file" ]; then
    cp "$passphrase_file" "$work/luks.key"
  else
    ask_secret passphrase "Disk passphrase (asked at every boot)"
    printf '%s' "$passphrase" > "$work/luks.key"
    unset passphrase
  fi
  chmod 600 "$work/luks.key"
fi

if [ "$yes" != yes ]; then
  echo >$tty
  lsblk -po NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS "$disk" >$tty
  ask confirm "Erase everything on $disk? Type yes" ""
  [ "$confirm" = yes ] || die "stopped; nothing was changed"
fi

say "Fetching the Schemium repository and parti"
if [ -n "$source" ]; then
  rm -rf "$work/schemium"
  cp -a "$source" "$work/schemium"
  chmod -R u+w "$work/schemium"            # a store copy is read-only
else
  rm -rf "$work/schemium"
  with git nss-certs -- git clone --quiet --depth 1 "$repo_url" "$work/schemium"
fi
parti_commit=$(sed -n '/(name .parti)/,/commit/s/.*(commit "\([0-9a-f]*\)").*/\1/p' "$work/schemium/channels.scm")
if [ -n "$parti" ]; then
  parti_dir=$parti
else
  parti_dir=$work/parti
  rm -rf "$parti_dir"
  with git nss-certs -- sh -c "git clone --quiet '$parti_url' '$parti_dir' &&
    git -C '$parti_dir' checkout --quiet '$parti_commit'"
fi

say "Describing the disk for parti"
if [ -d /sys/firmware/efi ]; then
  boot_part='(partition (label "ESP") (size "512M") (type (quote efi)))'
else
  boot_part='(partition (label "bios") (size "1M") (type (quote bios-boot)))'
fi
btrfs='(type (quote btrfs)) (label "root") (mount-options (quote ("compress=zstd")))
           (subvolumes
            (list (subvolume (name "@root") (mount-point "/"))
                  (subvolume (name "@home") (mount-point "/home")
                             (mount-options (quote ("noatime"))))))'
if [ "$encrypt" = yes ]; then
  root_part="(partition
         (label \"root\") (size 'rest) (type 'luks) (luks-name \"cryptroot\")
         (passphrase-file \"$work/luks.key\")
         (content (filesystem $btrfs)))"
else
  root_part="(partition (label \"root\") (size 'rest) $btrfs)"
fi
cat > "$work/disk.scm" <<EOF
;; This machine's disk, for parti (https://github.com/mariuswin/parti).
;; Written by install.sh; system.scm loads it through (parti guix).
(disk
 (name "main")
 (device "$disk")
 (type 'gpt)
 (partitions
  (list $boot_part
        $root_part)))
EOF
cat "$work/disk.scm"

tools="guile parted cryptsetup lvm2 btrfs-progs dosfstools e2fsprogs util-linux"
parti_cmd() { with $tools -- "$parti_dir/bin/parti" "$@"; }

say "Erasing, partitioning and mounting $disk"
parti_cmd run --mode destroy,format,mount --yes "$work/disk.scm"

# The checkout waits here until the first boot moves it into the user's
# home (system.scm, first-boot-checkout), which does not exist before.
staged=/mnt/var/lib/schemium-checkout
checkout=/home/$user/schemium
say "Writing the checkout (moved to $checkout at the first boot)"
mkdir -p /mnt/var/lib /mnt/etc
rm -rf "$staged"
cp -a "$work/schemium" "$staged"
cp "$work/disk.scm" "$staged/disk.scm"
# host.scm is data: written by Guile's `write`, so any text is quoted right.
SCHEMIUM_HOST=$host SCHEMIUM_USER=$user SCHEMIUM_FULL_NAME=$full_name \
SCHEMIUM_EMAIL=$email SCHEMIUM_CHECKOUT=$checkout SCHEMIUM_STAGED=$staged \
SCHEMIUM_TIMEZONE=$timezone SCHEMIUM_LOCALE=$locale SCHEMIUM_KEYBOARD=$keyboard \
SCHEMIUM_SERIAL=$serial_console SCHEMIUM_AUTOLOGIN=$autologin SCHEMIUM_LIBRE=$libre \
  with guile -- guile --no-auto-compile -c '
(use-modules (ice-9 pretty-print))
(define (env name) (or (getenv name) ""))
(define (words s) (filter (lambda (w) (not (string-null? w))) (string-split s #\space)))
(call-with-output-file (string-append (env "SCHEMIUM_STAGED") "/host.scm")
  (lambda (port)
    (display ";; This machine, for system.scm and (my settings). Data only: it is\n" port)
    (display ";; read with `read`, never evaluated. Written by install.sh.\n" port)
    (pretty-print
     `((host-name . ,(env "SCHEMIUM_HOST"))
       (user . ,(env "SCHEMIUM_USER"))
       (full-name . ,(env "SCHEMIUM_FULL_NAME"))
       (email . ,(env "SCHEMIUM_EMAIL"))
       (checkout . ,(env "SCHEMIUM_CHECKOUT"))
       (timezone . ,(env "SCHEMIUM_TIMEZONE"))
       (locale . ,(env "SCHEMIUM_LOCALE"))
       (keyboard . ,(words (env "SCHEMIUM_KEYBOARD")))
       (serial-console . ,(string=? (env "SCHEMIUM_SERIAL") "yes"))
       (autologin . ,(string=? (env "SCHEMIUM_AUTOLOGIN") "yes"))
       (libre . ,(string=? (env "SCHEMIUM_LIBRE") "yes")))
     port)))'
cat "$staged/host.scm"

# The user's password, hashed; system.scm sets it at the first boot and
# deletes the file.
# No "n" in the salt: chpasswd in shadow 4.19 rejects salts containing it
# (its hash regex has [^$:\\n], a literal backslash-n).
salt=$(head -c 18 /dev/urandom | base64 | tr -d '/+=n' | cut -c1-16)
hash=$(printf '%s\n' "$password" | with guile -- guile --no-auto-compile -c \
  "(use-modules (ice-9 rdelim)) (display (crypt (read-line) \"\$6\$$salt\$\"))")
unset password
case $hash in '$6$'*) ;; *) die "could not hash the password" ;; esac
( umask 077; printf '%s:%s\n' "$user" "$hash" > /mnt/etc/schemium-passwords )

say "Installing (guix system init; this downloads a lot and takes a while)"
if herd status cow-store >/dev/null 2>&1; then
  herd start cow-store /mnt
fi
cd "$staged"
# nonguix's kernel comes from its substitute server (key in my/nonguix.pub)
# instead of being compiled here; the installed system trusts it too.
substitutes=''
urls='https://bordeaux.guix.gnu.org https://ci.guix.gnu.org'
if [ "$libre" = no ]; then
  guix archive --authorize < my/nonguix.pub
  urls="$urls https://substitutes.nonguix.org"
fi
# Another machine's store first (--substitute-url), for what it has built.
if [ -n "$substitute_url" ]; then
  [ -z "$substitute_key" ] || guix archive --authorize < "$substitute_key"
  urls="$substitute_url $urls"
fi
if [ "$libre" = no ] || [ -n "$substitute_url" ]; then
  substitutes="--substitute-urls=$urls"
fi
pinned() { guix time-machine ${substitutes:+"$substitutes"} -C channels.scm -- "$@"; }
if [ "$iso" = yes ]; then pinned() { guix "$@"; }; fi
# Fetch the pinned channels first, retrying: Codeberg sometimes answers the
# large clone with 504. system init then uses the cached checkout.
tries=0
until pinned describe; do
  tries=$((tries + 1))
  [ "$tries" -lt 3 ] || die "could not fetch the channels in channels.scm"
  say "Fetching the channels failed; trying again in 30 s"
  sleep 30
done
# A download that stalls is given up after half an hour (not the daemon's
# hour), and then built from source (--fallback) instead of failing.
pinned system init --fallback --max-silent-time=1800 ${substitutes:+"$substitutes"} \
  -L "$staged/modules" system.scm /mnt

if [ -f "$work/luks.key" ]; then
  shred -u "$work/luks.key" 2>/dev/null || rm -f "$work/luks.key"
fi

say "Done. Reboot, unlock the disk, and log in as $user."
echo "Afterwards, change the machine in ~/schemium and run: schemium reconfigure"
