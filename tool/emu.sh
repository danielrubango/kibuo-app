#!/bin/sh
# Drives kibuo on an Android device by what the screen says, not by
# coordinates: Flutter hands its labels to Android, and uiautomator reads them.
#
#   tool/emu.sh start                  open kibuo (already installed)
#   tool/emu.sh texts                  the labels on screen, one per line
#   tool/emu.sh wait <text> [seconds]  until a label contains <text> (default 60 s)
#   tool/emu.sh tap <text>             touch the element whose label contains <text>
#   tool/emu.sh back                   the Android back key
#   tool/emu.sh scroll [up|down]       one screen's swipe
#   tool/emu.sh shot <file.png>        a capture, cut to 900 high to read cheaply
#
# Another device: DEVICE=abe5999d tool/emu.sh texts
set -e
adb="adb -s ${DEVICE:-emulator-5554}"

# The screen's elements as « clickable<TAB>x<TAB>y<TAB>area<TAB>label »,
# their label flattened to one line.
elements() {
  $adb shell uiautomator dump /sdcard/kibuo-ui.xml >/dev/null 2>&1 || true
  $adb shell cat /sdcard/kibuo-ui.xml 2>/dev/null | python3 -c '
import html, re, sys
for node in re.findall(r"<node [^>]*>", sys.stdin.read()):
    label = " ".join(v for v in re.findall(r"(?:text|content-desc)=\"([^\"]*)\"", node) if v)
    label = " | ".join(html.unescape(label).replace(" ", " ").replace("\xa0", " ").splitlines())
    box = re.search(r"bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\"", node)
    if not label or not box:
        continue
    x0, y0, x1, y1 = map(int, box.groups())
    clickable = "1" if "clickable=\"true\"" in node else "0"
    print(clickable, (x0 + x1) // 2, (y0 + y1) // 2, (x1 - x0) * (y1 - y0), label, sep="\t")
'
}

# Where to touch for <text>: an element labelled exactly <text> (« 0 », not
# « 000 »), else the smallest touchable element whose label holds it, else
# the smallest element at all.
spot() {
  elements | awk -F '\t' -v t="$1" '($5 "") == (t "") && !ex { ex = $2; ey = $3 }
  index($5, t) {
    if ($1 == 1 && (!cx || $4 < ca)) { cx = $2; cy = $3; ca = $4 }
    if (!ax || $4 < aa) { ax = $2; ay = $3; aa = $4 }
  } END { if (ex) print ex, ey; else if (cx) print cx, cy; else if (ax) print ax, ay }'
}

case "$1" in
  start)
    $adb shell am start -n app.kibuo/.MainActivity >/dev/null ;;
  texts)
    elements | cut -f 5 ;;
  wait)
    end=$(( $(date +%s) + ${3:-60} ))
    while [ "$(date +%s)" -lt "$end" ]; do
      if [ -n "$(spot "$2")" ]; then echo "seen: $2"; exit 0; fi
      sleep 2
    done
    echo "not seen after ${3:-60} s: $2" >&2; exit 1 ;;
  tap)
    xy=$(spot "$2")
    if [ -z "$xy" ]; then echo "nothing says: $2" >&2; exit 1; fi
    $adb shell input tap $xy
    sleep 1 ;;
  back)
    $adb shell input keyevent KEYCODE_BACK
    sleep 1 ;;
  scroll)
    size=$($adb shell wm size | awk -F '[ x]' '{print $(NF-1), $NF}' | tail -1)
    w=${size% *}; h=${size#* }
    if [ "${2:-down}" = up ]; then
      $adb shell input swipe $((w / 2)) $((h / 4)) $((w / 2)) $((h * 3 / 4)) 300
    else
      $adb shell input swipe $((w / 2)) $((h * 3 / 4)) $((w / 2)) $((h / 4)) 300
    fi
    sleep 1 ;;
  shot)
    $adb exec-out screencap -p > "$2"
    sips -Z 900 "$2" >/dev/null
    echo "$2" ;;
  *)
    sed -n '2,13p' "$0"; exit 1 ;;
esac
