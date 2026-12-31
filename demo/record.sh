#!/usr/bin/env bash
# shellcheck disable=SC2329 # the scenes are called by name, at the end
# The films and pictures of Schemium, Hubert, page and the website, all from
# one command:
#
#   nix run .#demo                       # everything, into demo/out/
#   nix run .#demo -- desktop            # only some: desktop, hubert (films),
#                                        # flavours, gaps, drawing, page
#   nix run .#demo -- --install          # copy demo/out/ into the repositories
#
# See demo/README.md. Each scene runs in a compositor without a screen, in a
# sandbox whose home (/home/demo) has only copies of the checkouts and the
# notes in demo/notes: nothing of yours can get into a picture, and your
# own session is left alone.
set -euo pipefail

: "${DEMO_NESTED:?start it with: nix run .#demo}"
here=$(cd "$(dirname "$0")" && pwd)
schemium=$(dirname "$here")
code=${CODE_DIR:-$(dirname "$schemium")}
out=$here/out
real_home=$HOME
hubert_lib=${HUBERT_LIB:-$real_home/.local/lib/hubert}   # Hubert's scripts/install.sh
caches=${XDG_CACHE_HOME:-$real_home/.cache}/schemium-demo
port=18434

# ----- a scene's stage ------------------------------------------------------

copy_repo() { # NAME: its last commits, with the files as they are now
  git clone -q --depth 12 "file://$code/$1" "$home/$1"
  git -C "$code/$1" ls-files -z -co --exclude-standard | (cd "$code/$1" && xargs -0 ls -d 2>/dev/null) |
    tar -C "$code/$1" -c -T - | tar -C "$home/$1" -x
}

set_stage() { # NAME: an empty home and runtime folder
  work=$(mktemp -d "${TMPDIR:-/tmp}/schemium-demo-$1-XXXXXX")
  home=$work/home run=$work/run
  pids=() display="" session_display="" t0=0
  mkdir -p "$home"/{.config,.cache,downloads,marks,.bin} "$home/.guix-home/profile/share"
  mkdir -m 700 "$run"
  trap strike EXIT
  cp -r "$here/notes" "$home/notes"
  cp "$here/shellrc" "$home/.shellrc"
  # What Guile compiled last time (paths and dates are the same).
  [ -d "$caches/guile" ] && cp -rp "$caches/guile" "$home/.cache/guile"
  cat > "$home/.bin/hubert" <<EOF
#!/bin/sh
export LD_LIBRARY_PATH="$(cat "$hubert_lib/ld_library_path")" HELIX_RUNTIME="$(cat "$hubert_lib/helix_runtime")"
exec $hubert_lib/hubert "\$@"
EOF
  chmod +x "$home/.bin/hubert"
}

children() { local c; for c in $(pgrep -P "$1"); do children "$c"; echo "$c"; done; }

strike() { # end what this scene started, and nothing else
  local all=() p
  for p in "${pids[@]}"; do mapfile -t -O "${#all[@]}" all < <(children "$p"; echo "$p"); done
  if [ ${#all[@]} -gt 0 ]; then
    kill "${all[@]}" 2>/dev/null || true
    sleep .7
    kill -9 "${all[@]}" 2>/dev/null || true
  fi
  if [ -n "${KEEP:-}" ]; then echo "kept: $work" >&2; else rm -rf "$work"; fi
}

screen() { # WIDTH HEIGHT SCALE
  cat > "$work/sway.conf" <<EOF
output HEADLESS-1 mode ${1}x${2}@60Hz scale $3 position 0 0
output * bg #0b0d0e solid_color
default_border none
default_floating_border none
seat * hide_cursor 100
input * xkb_layout us
xwayland disable
EOF
  env -u DISPLAY -u WAYLAND_DISPLAY -u SWAYSOCK XDG_RUNTIME_DIR="$run" \
    WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 \
    sway -c "$work/sway.conf" > "$work/sway.log" 2>&1 &
  pids+=($!)
  wait_for 10 "the screen" compgen -G "$run/wayland-*.lock"
  display=$(basename "$(compgen -G "$run/wayland-*.lock" | head -1)" .lock)
  keys hold & pids+=($!)
  sleep .5
}

wait_for() { # SECONDS WHAT COMMAND...
  local n=$(($1 * 5)) what=$2; shift 2
  until "$@" >/dev/null 2>&1; do
    n=$((n - 1))
    if [ "$n" -le 0 ]; then echo "gave up waiting for $what; see KEEP=1" >&2; exit 1; fi
    sleep .2
  done
}

on_screen() { env -u DISPLAY XDG_RUNTIME_DIR="$run" WAYLAND_DISPLAY="$display" "$@"; }

inside() { # COMMAND... in the sandbox
  bwrap --dev-bind / / --tmpfs /home --tmpfs /tmp --dir /tmp/.X11-unix \
    --bind "$home" /home/demo --ro-bind "$hubert_lib" "$hubert_lib" \
    --bind "$run" "/run/user/$(id -u)" --chdir /home/demo --die-with-parent \
    --unsetenv DISPLAY --unsetenv DBUS_SESSION_BUS_ADDRESS --unsetenv XDG_CONFIG_HOME \
    --unsetenv XDG_DATA_HOME --unsetenv XDG_CACHE_HOME --unsetenv XDG_STATE_HOME \
    --unsetenv HYPRLAND_INSTANCE_SIGNATURE \
    --setenv HOME /home/demo --setenv USER demo --setenv LOGNAME demo \
    --setenv PATH "/home/demo/.bin:$PATH" --setenv LC_ALL C.UTF-8 --setenv HISTFILE /dev/null \
    --setenv XDG_RUNTIME_DIR "/run/user/$(id -u)" --setenv WAYLAND_DISPLAY "$display" \
    --setenv FONTCONFIG_FILE "$DEMO_FONTS" \
    --setenv SCHEMIUM_DIR /home/demo/schemium --setenv PAGE_DIR /home/demo/page \
    --setenv OLLAMA_BASE_URL "http://127.0.0.1:$port/v1" "$@"
}

session() { # Schemium, nested; config of the copies
  copy_repo schemium; copy_repo page
  ln -s /home/demo/schemium/config/hubert "$home/.config/hubert"
  ln -s /home/demo/schemium/config/page "$home/.config/page"
  [ -z "${settings:-}" ] || { mkdir -p "$home/schemium/private"; echo "$settings" > "$home/schemium/private/settings.scm"; }
  [ -z "${hubert_config:-}" ] || echo "$hubert_config" > "$home/schemium/config/hubert/private.scm"
  # Compile page before the clock runs.
  inside "$DEMO_PAGE" --help > "$work/page.log" 2>&1
  inside dbus-run-session -- "$DEMO_NESTED" > "$work/session.log" 2>&1 &
  pids+=($!)
  wait_for 40 "Hubert" compgen -G "$run/hubert-*.sock"
  session_display=$(basename "$(compgen -G "$run/hubert-*.sock" | head -1)" .sock)
  session_display=${session_display#hubert-}
  wait_for 20 "Gliver" compgen -G "$home/.local/state/gliver/*/repl.sock"
  sleep 3
}

keys() { on_screen env T0="$t0" PYTHONPATH="$DEMO_KEYBOARD" DEMO_KEYMAP="$DEMO_KEYBOARD/us.xkb" python3 "$here/keyboard.py" "$@"; }
gliver() { inside env WAYLAND_DISPLAY="$session_display" /home/demo/schemium/bin/schemium repl gliver "$1" >> "$work/gliver.log" 2>&1; }
page_asks() { # is page's prompt for an address open?
  inside env WAYLAND_DISPLAY="$session_display" /home/demo/schemium/bin/schemium repl page \
    "((@@ (page browser) prompt-open?) (car (all-pages)))" 2>&1 | grep -q '#t'
}
start() { gliver "(command-run-by-name 'exec \"$1\")"; sleep "${2:-2}"; }
picture() { on_screen grim "$work/$1.png"; } # NAME
# 256 colours are enough for a screen, and a third of the size.
save() { magick "$work/$1.png" -strip -colors 256 "PNG8:$out/$1.png"; echo "$1.png"; }

record() {
  on_screen wf-recorder -y -D -r 30 -c libx264rgb -p crf=10 -p preset=ultrafast -x bgr0 \
    -f "$work/film.mkv" > "$work/record.log" 2>&1 &
  recorder=$!; pids+=("$recorder")
  sleep 1
  t0=$(date +%s%3N)
}
end_record() { # so that it finishes the file
  mapfile -t all < <(children "$recorder")
  kill -INT "${all[@]:-$recorder}"
  wait "$recorder" || true
}

develop() { # NAME SPEED [FRAMES]: the film as MP4 and GIF
  ffmpeg -v error -y -i "$work/film.mkv" -an -vf "fps=30,select='${3:-1}',setpts=N/30/TB/$2,fps=30,crop=trunc(iw/2)*2:trunc(ih/2)*2,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" \
    -c:v libx264 -preset slow -crf 16 -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
    -map_metadata -1 -movflags +faststart "$out/$1.mp4" </dev/null
  mkdir "$work/frames"
  ffmpeg -v error -y -i "$out/$1.mp4" -vf "fps=15,scale=1200:-2:flags=lanczos" "$work/frames/%04d.png" </dev/null
  gifski -q --fps 15 -W 1200 --quality 90 -o "$out/$1.gif" "$work"/frames/*.png
  # For a look at all of it at once.
  ffmpeg -v error -y -i "$out/$1.mp4" -vf "fps=1,scale=480:-1,tile=6x5" -frames:v 1 "$out/$1-sheet.png" </dev/null
  echo "$1.mp4, $1.gif"
}

# A film of the series: the picture, below it a strip with what is said and
# the keys (captions.py). Its steps end with mark:end.
strip=140
teach() { # STEP...
  # wait:$work/asks waits for page's prompt for an address.
  ( until page_asks; do sleep .2; done; touch "$work/asks" ) & pids+=($!)
  record
  EVENTS="$work/events" keys "$@" sleep:.1 > /dev/null
  end_record
}
develop_series() { # NAME
  local w h
  IFS=, read -r w h < <(ffprobe -v error -select_streams v -show_entries stream=width,height -of csv=p=0 "$work/film.mkv")
  python3 "$here/captions.py" "$work/events" \
    "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$work/film.mkv")" "$w" "$h" "$strip" "$work/film.voice" "$work/film.pictures" > "$work/film.ass"
  local inputs=() filter="[0:v]fps=30[p0]" n=0 pictures=0 mix="" ms file from to
  # Pictures laid over it (a cut to something else).
  while read -r from to file; do
    n=$((n + 1)); inputs+=(-i "$file")
    filter+=";[p$pictures][$n:v]overlay=0:0:enable='between(t,$from,$to)'[p$((pictures + 1))]"
    pictures=$((pictures + 1))
  done < "$work/film.pictures"
  filter+=";[p$pictures]pad=1920:1080:0:0:color=0xEFE9DC,ass=$work/film.ass,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p[film]"
  # The voice, each sentence at its time, at the loudness of the web.
  while read -r ms file; do
    n=$((n + 1)); inputs+=(-i "$file"); mix+="[v$n]"
    filter+=";[$n:a]aresample=48000,aformat=channel_layouts=mono,adelay=$ms[v$n]"
  done < "$work/film.voice"
  filter+=";${mix}amix=inputs=$((n - pictures)):normalize=0,loudnorm=I=-16:TP=-1.5:LRA=11,aresample=48000,apad[voice]"
  FONTCONFIG_FILE="$DEMO_FONTS" ffmpeg -v error -y -i "$work/film.mkv" "${inputs[@]}" -filter_complex "$filter" \
    -map "[film]" -map "[voice]" -c:a aac -b:a 160k -shortest \
    -c:v libx264 -preset slow -crf 17 -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
    -map_metadata -1 -movflags +faststart "$out/$1.mp4" </dev/null
  ffmpeg -v error -y -i "$out/$1.mp4" -vf "fps=1/${SHEET:-3},scale=640:-1,tile=4x9" -frames:v 1 "$out/$1-sheet.png" </dev/null
  echo "$1.mp4"
}

# ----- the scenes -----------------------------------------------------------

# Open a paper in Hubert, split, start page, ask the assistant to check a
# table, accept its correction.
scene_desktop() {
  set_stage desktop
  local schemer; schemer=$(nix build --no-link --print-out-paths "$code/schemer")
  printf '#!/bin/sh\nexec %s/bin/agent "$@"\n' "$schemer" > "$home/.bin/schemer"; chmod +x "$home/.bin/schemer"
  copy_repo schemer; mv "$home/schemer" "$home/.guix-home/profile/share/schemer"
  python3 "$here/model.py" "$here/answers.json" "$port" & pids+=($!)
  screen 1440 900 1
  hubert_config="(set-option! 'agent-model \"ollama/demo\")"
  session
  start "page about:blank" 6; keys super+q sleep:.8   # so that it starts fast in the film
  record
  keys sleep:.6 type:notes sleep:.3 enter sleep:.4 type:cyl sleep:.3 enter sleep:2.4 ctrl+end sleep:.8 \
    super+v sleep:.5 super+b mark:page > "$work/marks"
  wait_for 20 "page" page_asks
  keys mark:open sleep:1 type:schemium.dev sleep:.3 enter sleep:6 mark:loaded \
    super+left sleep:.4 alt+a sleep:.5 "type:Check the table against the formula." sleep:.3 ctrl+enter sleep:8 mark:answered \
    alt+left sleep:1.8 '8*up' sleep:1.1 mark:accept ctrl+enter sleep:.9 ctrl+s sleep:2.2 mark:end >> "$work/marks"
  end_record
  grep -q '1.73 | -2.00' "$home/notes/cylinder.org" || { echo "desktop: the correction is not in the file" >&2; exit 1; }
  local speed=1.22 frames still
  { read -r frames; read -r still; } < <(python3 "$here/cuts.py" "$work/marks" \
    "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$work/film.mkv")" "$speed")
  develop schemium-demo "$speed" "$frames"
  ffmpeg -v error -y -ss "$still" -i "$out/schemium-demo.mp4" -frames:v 1 "$work/still.png" </dev/null
  magick "$work/still.png" -quality 82 "$out/schemium-demo.webp"; echo schemium-demo.webp
  mkdir -p "$caches"; rm -rf "$caches/guile"; cp -rp "$home/.cache/guile" "$caches/guile"
}

# Hubert alone, in its paper flavour: the source under the cursor.
scene_hubert() {
  set_stage hubert
  mkdir "$home/.config/hubert"; echo "(set-option! 'flavour 'paper)" > "$home/.config/hubert/init.scm"
  sed -i '/^|    60 /d' "$home/notes/cylinder.org"
  screen 1600 1200 1.45
  inside hubert --size 1103x827 notes/cylinder.org > "$work/hubert.log" 2>&1 & pids+=($!)
  wait_for 20 "Hubert" compgen -G "$run/hubert-*.sock"
  sleep 3; keys down sleep:.5
  record
  # shellcheck disable=SC2016 # Typst, not the shell
  keys sleep:.8 '10*down' sleep:1.6 down sleep:.6 down sleep:1.4 '9*down' sleep:1.8 '9*down' sleep:.6 '7*up' \
    sleep:1.6 ctrl+end sleep:.3 enter enter 'type:$$ D = -integral_0^(2 pi) p(theta) cos(theta) R dif theta = 0 $$' \
    sleep:.6 enter enter sleep:2.2
  sleep .5; end_record
  develop paper-org-edit 1.17
}

# A flavour on the whole desktop: Hubert, page, a terminal.
flavour_picture() { # NAME
  screen 1920 1080 1
  session
  # The configuration without its opening comment.
  mkdir "$home/gliver"; sed -n '/^;; Arrows and Tab/,$p' "$home/schemium/config/gliver/init.scm" > "$home/gliver/init.scm"
  local first=/home/demo/gliver/init.scm; [ "$1" = flavour-paper ] && first=/home/demo/notes/walk.md
  only() { start "$1" "${2:-2}"; gliver "(command-run-by-name 'window-focus-prev)"; sleep .4; keys super+q sleep:.7; }
  only "hubert $first"
  gliver "(command-run-by-name 'container-split-vertical)"; sleep 2
  gliver "(command-run-by-name 'container-split-horizontal)"; sleep 2
  only "foot bash --rcfile /home/demo/.shellrc"
  gliver "(command-run-by-name 'container-focus-up)"
  start "page https://schemium.dev" 9
  picture "$1"; save "$1"
}
scene_flavour() { set_stage "$1"; settings="((flavour . $1))"; flavour_picture "flavour-$1"; }
# The example of a flavour of your own in the docs, as it is written there.
scene_gaps() {
  set_stage gaps
  settings=$(sed -n '/^((flavour \. mine)/,/^```/p' "$schemium/docs/flavours.md" | sed '$d')
  [ -n "$settings" ] || { echo "gaps: no example in docs/flavours.md" >&2; exit 1; }
  flavour_picture example-gaps
}

# A page with its drawing, for Hubert's README.
scene_drawing() {
  set_stage drawing; screen 1920 1080 1; session
  start "hubert /home/demo/notes/walk.md"
  gliver "(command-run-by-name 'window-focus-prev)"; sleep .4; keys super+q sleep:1
  picture page-drawing; save page-drawing
}

# page with its command list, for its README.
scene_page() {
  set_stage page; screen 1600 1000 1.25; session
  start "page https://schemium.dev" 8
  gliver "(command-run-by-name 'window-focus-prev)"; sleep .4; keys super+q sleep:1
  keys ctrl+shift+p sleep:3 type:find sleep:1
  picture page; magick "$work/page.png" -strip "$out/page.png"; echo page.png
}

# ----- the series -----------------------------------------------------------

# A whole desktop for a film of the series. The strip is below it.
series_stage() { # NAME [FLAVOUR]
  set_stage "$1"
  local colours="#fffff8 #26241f #77756c"; [ "${2:-}" = nord ] && colours="#2e3440 #d8dee9 #8f9bb0"
  cp "$here"/series/walk.md "$here"/series/harbour.md "$home/notes/"
  # shellcheck disable=SC2086 # three colours
  python3 "$here/series/charts.py" "$home/notes/fig" $colours
  magick "$schemium/art/cottage.png" -trim -resize 1400x "$home/notes/fig/barn.png"
  mkdir -p "$home"/{pictures,projects,music}
  [ -z "${2:-}" ] || local settings="((flavour . $2))"
  screen 1920 940 "${SCALE:-1.25}"
  session
}
# The films on it: their steps are in series/NAME.sh.
scene_what() {
  # The same desktop in nord, to cut to.
  ( series_stage what-nord nord
    keys type:no enter sleep:.8 type:wa enter sleep:2 super+v sleep:2 super+b sleep:6 type:schemium.dev enter sleep:7
    mkdir -p "$caches"; picture nord; cp "$work/nord.png" "$caches/nord.png" )
  settings="((flavour . paper)
 (font-size . 12))"
  # No question about the tools of ~/schemium when its settings open.
  hubert_config="(set-option! 'project-environments '())"
  film what
}
scene_keys() { film keys; }
scene_windows() { film windows; }
film() { # NAME
  series_stage "$1"
  start "page about:blank" 6; keys super+q sleep:1   # so that it starts fast in the film
  # shellcheck source=/dev/null
  . "$here/series/$1.sh"
  develop_series "series-$1"
}
# To try steps: nix run .#demo -- try, with $TRY a file of lines of steps (or Scheme for Gliver);
# a picture after each line, demo/out/NAME-N.png (NAME: the name of $TRY).
scene_try() {
  series_stage try "${TRY_FLAVOUR:-}"
  local line n=0
  while read -r line; do
    n=$((n + 1))
    case $line in "("*) gliver "$line" ;; *) eval "keys $line" > /dev/null ;; esac
    sleep .4
    picture "$n"; cp "$work/$n.png" "$out/$(basename "$TRY")-$n.png"
  done < "$TRY"
}

# Moving without walking: F2, seek, Ctrl+F, back.
scene_jump() {
  set_stage jump
  mkdir "$home/.config/hubert"; echo "(set-option! 'flavour 'paper)" > "$home/.config/hubert/init.scm"
  cp "$here/series/harbour.md" "$home/notes/"
  screen 1920 940 1.3
  inside hubert --size 1477x723 notes/harbour.md > "$work/hubert.log" 2>&1 & pids+=($!)
  wait_for 20 "Hubert" compgen -G "$run/hubert-*.sock"
  sleep 4
  # shellcheck source=/dev/null
  . "$here/series/jump.sh"
  develop_series series-jump
}

# ----- all of it ------------------------------------------------------------

install_out() {
  local media=$schemium/docs/media site=$code/schemium-site/public
  put() { if [ -e "$out/$1" ] && [ -d "$2" ]; then cp -v "$out/$1" "$2/"; fi; }
  local f; for f in schemium-demo.mp4 schemium-demo.gif flavour-{paper,nord,catppuccin,gruvbox}.png example-gaps.png; do put "$f" "$media"; done
  for f in paper-org-edit.mp4 paper-org-edit.gif; do put "$f" "$code/hubert/docs/media"; done
  put page-drawing.png "$code/hubert/docs/img"
  put page.png "$code/page/docs/img"
  for f in schemium-demo.mp4 schemium-demo.webp; do put "$f" "$site"; done
}

{ # Read as a whole, so the script can be edited while it runs.
[ "${1:-}" != --install ] || { install_out; exit; }
[ -x "$hubert_lib/hubert" ] || { echo "no Hubert in $hubert_lib: run its scripts/install.sh" >&2; exit 1; }
mkdir -p "$out"
[ $# -gt 0 ] || set -- desktop hubert flavours gaps drawing page
scenes=()
for s in "$@"; do
  case $s in
    flavours) scenes+=("flavour paper" "flavour nord" "flavour catppuccin" "flavour gruvbox") ;;
    desktop|hubert|gaps|drawing|page|jump|what|keys|windows|try) scenes+=("$s") ;;
    paper|nord|catppuccin|gruvbox) scenes+=("flavour $s") ;;
    *) echo "no scene $s" >&2; exit 2 ;;
  esac
done
# Three at a time; more would make the films stutter.
failed=0
for j in "${scenes[@]}"; do
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-3}" ]; do wait -n || failed=1; done
  # shellcheck disable=SC2086 # a scene and its argument
  ( scene_$j ) &
done
while [ -n "$(jobs -rp)" ]; do wait -n || failed=1; done
echo "in $out"
exit $failed
}
