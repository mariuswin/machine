#!/bin/sh
# Tests of `schemium check`, with a stand-in for Hubert that loads nothing:
# which files it is given, and what its answer does. With a real one,
# HUBERT=/path/to/hubert tests/check.sh also loads the public files.
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failed=0
ok() { if eval "$2"; then echo "ok: $1"; else echo "FAILED: $1"; failed=1; fi; }

# A checkout with an overlay.
mkdir -p "$tmp/m/bin" "$tmp/m/private/config/hubert" "$tmp/bin"
cp "$here/bin/schemium" "$tmp/m/bin/"
cp -r "$here/config" "$here/my" "$here/art" "$tmp/m/"
echo '(mine)' > "$tmp/m/private/config/hubert/private.scm"
echo '(my programs)' > "$tmp/m/private/config/hubert/programs.scm"
cat > "$tmp/bin/hubert" <<EOF
#!/bin/sh
case \$1 in
  --help) echo "usage: hubert \$OPTIONS" ;;
  --check-config)
    ls "\$XDG_CONFIG_HOME/hubert" > "$tmp/files"
    cat "\$XDG_CONFIG_HOME/hubert/private.scm" "\$XDG_CONFIG_HOME/hubert/programs.scm" > "$tmp/mine"
    echo "\$XDG_CONFIG_HOME" > "$tmp/conf"
    exit \$ANSWER ;;
esac
EOF
chmod +x "$tmp/bin/hubert"
check() { PATH="$tmp/bin:$PATH" "$tmp/m/bin/schemium" check > "$tmp/out" 2>&1; }

export OPTIONS=--check-config ANSWER=0
ok "files that load" check
ok "init.scm is given" 'grep -qx init.scm "$tmp/files"'
ok "and the overlay's files, which win" 'grep -qx "(mine)" "$tmp/mine" && grep -qx "(my programs)" "$tmp/mine"'
ok "nothing is left behind" '[ ! -e "$(cat "$tmp/conf")" ]'
ANSWER=1
ok "an error is an error" '! check'
OPTIONS=--font
ok "an older Hubert is not asked" 'check && grep -q "not checked" "$tmp/out"'

if [ -n "${HUBERT:-}" ]; then
  ln -sf "$HUBERT" "$tmp/bin/hubert"
  rm "$tmp/m/private/config/hubert/"*
  ok "the public files load in $HUBERT" 'check || { cat "$tmp/out"; false; }'
  echo "(set-option! 'measure (no-such-thing))" > "$tmp/m/private/config/hubert/private.scm"
  ok "a mistake in private.scm is found" '! check && grep -q no-such-thing "$tmp/out"'
fi
exit $failed
