#!/bin/bash
# Draws the README's pictures from the render mode (demo data, the fixed render moment) and puts
# them in docs/images: <name>-light.png, <name>-dark.png, working.gif, click-a-plan.gif, sky-day.gif and social-card.png.
# Run from anywhere; re-run it after any UI change. No app is launched and nothing is captured from the screen.
# Needs swift, sips (macOS) and ffmpeg (Homebrew: brew install ffmpeg) for the GIFs.
set -euo pipefail
cd "$(dirname "$0")/.."

FFMPEG=${FFMPEG:-$(command -v ffmpeg || echo /opt/homebrew/bin/ffmpeg)}
OUT=docs/images
FEATURES="water working battery details usage week month trends names report notch private"
STEPS="step-download step-not-opened step-open-anyway step-reads step-plan-limits step-widget"
HERO_WIDTH=2560   # pixels: 1280 points at 2x
STEP_WIDTH=1760   # pixels: 880 points at 2x

tmp=$(mktemp -d)
cleanup() { find "$tmp" -mindepth 1 -delete; rmdir "$tmp"; }
trap cleanup EXIT

swift run Tidemark --render "$tmp" >/dev/null

mkdir -p "$OUT"
# copy <render name> <file name> <max width in pixels>
copy() {
  for look in light dark; do
    src="$tmp/readme-$1-$look.png"
    [ -s "$src" ] || { echo "missing $src" >&2; exit 1; }
    dest="$OUT/$2-$look.png"
    cp "$src" "$dest"
    width=$(sips -g pixelWidth "$dest" | awk '/pixelWidth/ {print $2}')
    if [ "$width" -gt "$3" ]; then sips --resampleWidth "$3" "$dest" >/dev/null; fi
  done
}
copy hero hero "$HERO_WIDTH"
copy themes themes "$STEP_WIDTH"
for name in $STEPS; do copy "$name" "$name" "$STEP_WIDTH"; done
for name in $FEATURES; do copy "feature-$name" "feature-$name" "$STEP_WIDTH"; done

# The pace mark's three looks: the widget's own render (Personal under its mark, Harbor Labs over it).
for kind in edges line ghost; do
  for look in light dark; do
    src="$tmp/widget-pace-$kind-clean-$look.png"
    [ -s "$src" ] || { echo "missing $src" >&2; exit 1; }
    cp "$src" "$OUT/pace-$kind-$look.png"
  done
done

# The share card (light only): drawn at 2x, set to 1280 x 640 pixels; GitHub's social preview must stay under 1 MB.
card="$tmp/readme-share-card-light.png"
[ -s "$card" ] || { echo "missing $card" >&2; exit 1; }
cp "$card" "$OUT/social-card.png"
sips --resampleWidth 1280 "$OUT/social-card.png" >/dev/null
size=$(stat -f %z "$OUT/social-card.png")
if [ "$size" -ge 1000000 ]; then echo "social-card.png is $size bytes: GitHub's limit is 1 MB" >&2; exit 1; fi

# The GIFs (light only), each with its own palette, looping forever.
if [ -x "$FFMPEG" ]; then
  # Working: 20 frames of the widget as Claude Code starts on Personal (readme-gif-0 ... 19): the first and the
  # last held a moment longer (the last twice over: concat repeats it), the rest 0.2 seconds each, 900 pixels wide.
  frames=20
  wlist="$tmp/working.txt"
  {
    for i in $(seq 0 $((frames - 1))); do
      case $i in 0) d=1.0 ;; $((frames - 1))) d=0.7 ;; *) d=0.2 ;; esac
      echo "file '$tmp/readme-gif-$i-light.png'"; echo "duration $d"
    done
    echo "file '$tmp/readme-gif-$((frames - 1))-light.png'"   # concat ignores the last entry's duration
  } > "$wlist"
  "$FFMPEG" -y -loglevel error -f concat -safe 0 -i "$wlist" \
    -vf "fps=10,scale=900:-1:flags=lanczos,split[a][b];[a]palettegen=stats_mode=full[p];[b][p]paletteuse=dither=none" \
    -loop 0 "$OUT/working.gif"
  # Click a plan: the widget alone for 1.5 seconds, then its details card open for 2.5, 640 pixels wide.
  list="$tmp/click.txt"
  {
    echo "file '$tmp/readme-click-0-light.png'"; echo "duration 1.5"
    echo "file '$tmp/readme-click-1-light.png'"; echo "duration 1.25"
    echo "file '$tmp/readme-click-1-light.png'"   # concat ignores the last entry's duration: its repeat takes the same, so 2 x 1.25 s
  } > "$list"
  "$FFMPEG" -y -loglevel error -f concat -safe 0 -i "$list" \
    -vf "fps=4,scale=640:-1:flags=lanczos,split[a][b];[a]palettegen=stats_mode=full[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" \
    -loop 0 "$OUT/click-a-plan.gif"
  # A day in the sky: dawn, day, sunset, night and dawn again, each 1.8 s with 0.6 s crossfades, 800 pixels wide, 10 fps.
  # Every clip runs 0.6 s past its turn (the fade into the next); the last, 1.8 s, loops back to the first.
  sky="$tmp/readme-sky"
  for name in dawn day sunset night; do [ -s "$sky-$name-light.png" ] || { echo "missing $sky-$name-light.png" >&2; exit 1; }; done
  "$FFMPEG" -y -loglevel error \
    -loop 1 -t 2.4 -i "$sky-dawn-light.png" -loop 1 -t 2.4 -i "$sky-day-light.png" -loop 1 -t 2.4 -i "$sky-sunset-light.png" \
    -loop 1 -t 2.4 -i "$sky-night-light.png" -loop 1 -t 1.8 -i "$sky-dawn-light.png" \
    -filter_complex "[0][1]xfade=transition=fade:duration=0.6:offset=1.8[a];[a][2]xfade=transition=fade:duration=0.6:offset=3.6[b];[b][3]xfade=transition=fade:duration=0.6:offset=5.4[c];[c][4]xfade=transition=fade:duration=0.6:offset=7.2,fps=10,scale=800:-1:flags=lanczos,split[x][y];[x]palettegen=stats_mode=full[p];[y][p]paletteuse=dither=none" \
    -loop 0 "$OUT/sky-day.gif"
else
  echo "ffmpeg not found: skipped the GIFs" >&2
fi

echo "Wrote the README's pictures to $OUT"
