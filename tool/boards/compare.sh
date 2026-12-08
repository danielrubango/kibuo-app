#!/bin/sh
# Puts a board and the app's capture of the same screen side by side, at
# the same width, to measure what the app draws against what was validated
# before showing it (retro of 9 December 2026).
#
#   tool/boards/compare.sh <board.dc.html> <capture.png> <out.png> [height]
#
# The capture: a scene of tool/help_captures/ (390 × 844, fonts included),
# or the emulator's screen: adb -s emulator-5554 exec-out screencap -p > app.png
set -e
board="$1"
capture="$2"
out="$3"
height="${4:-844}"
[ -f "$board" ] || { echo "No board: $board (on another branch?)" >&2; exit 1; }
[ -f "$capture" ] || { echo "No capture: $capture" >&2; exit 1; }
dir=$(mktemp -d)
chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
"$chrome" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files \
  --virtual-time-budget=3000 --window-size=390,"$height" --screenshot="$dir/board.png" \
  "file://$(cd "$(dirname "$board")" && pwd)/$(basename "$board")" >/dev/null 2>&1
sips --resampleWidth 390 "$capture" --out "$dir/app.png" >/dev/null
cat > "$dir/side.html" <<HTML
<html><body style="margin:0;display:flex;gap:12px;background:#777;align-items:flex-start">
<img src="board.png" style="width:390px"><img src="app.png" style="width:390px">
</body></html>
HTML
"$chrome" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files \
  --window-size=792,"$height" --screenshot="$out" "file://$dir/side.html" >/dev/null 2>&1
echo "$out"
