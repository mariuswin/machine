# schemium-nested: River as a window in the running Wayland desktop,
# Gliver arranging the windows in it with config/gliver/init.scm, Hubert
# and page from their checkouts, and the rest of what home.scm sets up for
# the session (xdg-open to page, foot, passage, fonts, environment).
# Built by flake.nix: `nix run .#nested`.
#
# Environment:
#   SCHEMIUM_DIR  this repository (default: the current folder when it is
#                 a checkout, as with `nix run .#nested`, else the copy in
#                 the store); config/gliver/init.scm and (my settings) are
#                 read from here, so s-S-r reloads your edits
#   HUBERT_DIR    Hubert's checkout, used when no `hubert` is on PATH
#                 (default: hubert next to this repository's checkout)
#   PAGE_DIR      page's checkout (default: page next to it)
#
# The session shares the outer desktop's D-Bus (portals, notifications),
# but Gliver's start may not export its WAYLAND_DISPLAY there: see the
# stand-in below. Hubert keeps one process per display, so Hubert windows
# started here stay here.

if [ -z "${WAYLAND_DISPLAY:-}" ]; then
  echo "schemium-nested: no WAYLAND_DISPLAY; start it from a Wayland desktop" >&2
  exit 1
fi

schemium="${SCHEMIUM_DIR:-$PWD}"
[ -f "$schemium/config/gliver/init.scm" ] || schemium="$SCHEMIUM_STORE"
code=$(dirname "$schemium")
hubert_dir="${HUBERT_DIR:-$code/hubert}"
page_dir="${PAGE_DIR:-$code/page}"

bin="${XDG_RUNTIME_DIR:-/tmp}/schemium-nested/bin"
mkdir -p "$bin"

# Gliver exports its environment with this program and, when that works,
# restarts the outer session's portals with systemctl --user. A failing
# stand-in keeps both inside.
cat > "$bin/dbus-update-activation-environment" <<'EOF'
#!/bin/sh
exit 1
EOF

# Hubert: the one its installer put on PATH (scripts/install.sh, which
# keeps it up to date), else a build in the checkout. That build needs the
# libraries of Hubert's dev shell (GPUI dlopens Vulkan, Wayland, xkb) and
# helix's grammars; they are asked once per session, so every window then
# starts at once.
rm -f "$bin/hubert"
if command -v hubert >/dev/null; then
  echo "schemium-nested: Hubert from $(command -v hubert)" >&2
elif [ -x "$hubert_dir/target/release/hubert" ]; then
  echo "schemium-nested: reading Hubert's dev shell ..." >&2
  # shellcheck disable=SC2016 # expanded inside the dev shell
  env_lines=$(nix develop "$hubert_dir" -c sh -c \
    'printf "%s\n%s\n" "$LD_LIBRARY_PATH" "$HELIX_RUNTIME"')
  ld_path=$(printf '%s\n' "$env_lines" | sed -n 1p)
  helix=$(printf '%s\n' "$env_lines" | sed -n 2p)
  cat > "$bin/hubert" <<EOF
#!/bin/sh
LD_LIBRARY_PATH='$ld_path' HELIX_RUNTIME='$helix' exec '$hubert_dir/target/release/hubert' "\$@"
EOF
  chmod +x "$bin/hubert"
else
  echo "schemium-nested: no Hubert; install it with $hubert_dir/scripts/install.sh" >&2
fi

# page comes with this flake (`page` runs the checkout in PAGE_DIR).
[ -x "$page_dir/bin/page" ] ||
  echo "schemium-nested: no page checkout in $page_dir; Super+B does nothing" >&2
export PAGE_DIR="$page_dir"

# xdg-open as on the machine (home.scm's mimeapps.list): web links and
# HTML files open in page, the rest as the outer desktop would.
real_xdg_open=$(command -v xdg-open)
cat > "$bin/xdg-open" <<EOF
#!/bin/sh
case "\$1" in
  http://*|https://*|*.html|*.htm|*.xhtml|*.HTML|*.HTM) exec page "\$1" ;;
esac
exec '$real_xdg_open' "\$@"
EOF

# foot with the machine's foot.ini (home.scm): the code font from
# (my settings), light paper colours.
real_foot=$(command -v foot)
font=$(GUILE_LOAD_PATH="$schemium" guile -c \
  '(use-modules (my settings)) (format #t "~a:size=~a" font-code font-size)' \
  2>/dev/null || echo "monospace:size=11")
cat > "$bin/foot.ini" <<EOF
[main]
font=$font
initial-color-theme=light

[colors-light]
background=fbfaf5
foreground=2b2a27
EOF
cat > "$bin/foot" <<EOF
#!/bin/sh
exec '$real_foot' -c '$bin/foot.ini' "\$@"
EOF

chmod +x "$bin/dbus-update-activation-environment" "$bin/xdg-open" "$bin/foot"
# `schemium repl` works in here too.
export PATH="$bin:$schemium/bin:$PATH"
# (my settings) from the repository, for fonts and colours.
export GUILE_LOAD_PATH="$schemium${GUILE_LOAD_PATH:+:$GUILE_LOAD_PATH}"
# The rest of home.scm's environment, and its fonts.
export BROWSER=page
export PASSAGE_DIR="$HOME/pass"
export FONTCONFIG_FILE="$SCHEMIUM_FONTS_CONF"
# GTK's light theme: the machine has no dark preference, but the outer
# desktop may announce one through the shared portal.
export GTK_THEME=Adwaita
config="$schemium/config/gliver/init.scm"
# Programs start in the home folder, as after a login.
cd "$HOME"

echo "schemium-nested: Gliver with $config" >&2
# River runs its init command with sh and stays when it ends; ending River
# after Gliver closes the window when Gliver quits or crashes.
exec river -c "gliver --config '$config'; kill \"\$PPID\""
