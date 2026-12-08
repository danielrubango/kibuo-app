#!/bin/sh
# Drives kibuo on an Android device by what the screen says, not by
# coordinates: Flutter hands its labels to Android, and uiautomator reads them,
# a text field's label and example included (tap "Nom du compte").
#
#   tool/emu.sh start                  open kibuo, until its window has the focus
#   tool/emu.sh texts                  the labels on screen, one per line
#   tool/emu.sh wait <text> [seconds]  until a label contains <text> (default 90 s)
#   tool/emu.sh tap <text>             touch the element whose label contains <text>
#   tool/emu.sh type <text>            type into the focused field, a letter at a time
#   tool/emu.sh back                   the Android back key
#   tool/emu.sh scroll [up|down]       one screen's swipe
#   tool/emu.sh shot <file.png>        a capture, cut to 900 high to read cheaply
#   tool/emu.sh claim                  hold the emulator for this branch (before raw adb)
#   tool/emu.sh release [--force]      free it for another session
#
# One session drives an emulator at a time (retro of 9 December 2026): any
# command holds it for this branch; another branch is refused while the
# hold is younger than 30 minutes. The owner's phone is never held.
#
# kibuo takes up to a minute to start on the emulator. Reading the screen
# over and over slows it, and a touch sent before its window has the focus
# freezes it (« isn't responding »): wait reads every 4 s, only once a
# window has the focus, and tap refuses while that window is up, except
# to touch its own buttons. Another device: DEVICE=abe5999d tool/emu.sh
# texts
set -e
device="${DEVICE:-emulator-5554}"
adb="adb -s $device"
hold="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || echo /tmp)/emulator-$device.hold"
me="$(git rev-parse --abbrev-ref HEAD 2>/dev/null) $(pwd -P)"

# This branch holds the emulator, unless another one used it less than 30
# minutes ago.
claim() {
  case "$device" in emulator-*) ;; *) return 0 ;; esac
  if [ -f "$hold" ]; then
    holder=$(head -n 1 "$hold")
    age=$(( $(date +%s) - $(stat -f %m "$hold") ))
    if [ "$holder" != "$me" ] && [ "$age" -lt 1800 ]; then
      echo "The emulator is driven by: $holder, $((age / 60)) min ago." >&2
      echo "Wait for it, or ask the owner, then: tool/emu.sh release --force" >&2
      exit 4
    fi
  fi
  echo "$me" > "$hold"
}

case "$1" in
  release|""|-h|--help) ;;
  *) claim ;;
esac

# The screen's elements as « clickable<TAB>x<TAB>y<TAB>area<TAB>label »,
# their label flattened to one line.
elements() {
  # The last reading goes first: a failed dump (an app starting) would
  # otherwise give the screen before.
  $adb shell rm -f /data/local/tmp/kibuo-ui.xml >/dev/null 2>&1 || true
  $adb shell uiautomator dump /data/local/tmp/kibuo-ui.xml >/dev/null 2>&1 || true
  $adb shell cat /data/local/tmp/kibuo-ui.xml 2>/dev/null | python3 -c '
import html, re, sys
for node in re.findall(r"<node [^>]*>", sys.stdin.read()):
    label = " ".join(v for v in re.findall(r"(?:text|content-desc|hint)=\"([^\"]*)\"", node) if v)
    label = " | ".join(html.unescape(label).replace(" ", " ").replace("\xa0", " ").splitlines())
    box = re.search(r"bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\"", node)
    if not label or not box:
        continue
    x0, y0, x1, y1 = map(int, box.groups())
    clickable = "1" if "clickable=\"true\"" in node else "0"
    print(clickable, (x0 + x1) // 2, (y0 + y1) // 2, (x1 - x0) * (y1 - y0), label, sep="\t")
'
}

# Which window has the focus: « app.kibuo/… », « Application Not
# Responding: … », or « null » while none has it yet.
focus() {
  $adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus || true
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
    $adb shell am start -n app.kibuo/.MainActivity >/dev/null 2>&1
    end=$(( $(date +%s) + 90 ))
    while [ "$(date +%s)" -lt "$end" ]; do
      case "$(focus)" in
        *"Not Responding"*) echo "kibuo is not responding: tool/emu.sh tap Wait" >&2; exit 2 ;;
        *app.kibuo*) echo "kibuo has the focus"; exit 0 ;;
      esac
      sleep 2
    done
    echo "kibuo never got the focus" >&2; exit 1 ;;
  texts)
    elements | cut -f 5 ;;
  wait)
    end=$(( $(date +%s) + ${3:-90} ))
    while [ "$(date +%s)" -lt "$end" ]; do
      case "$(focus)" in
        *"Not Responding"*) echo "kibuo is not responding: tool/emu.sh tap Wait" >&2; exit 2 ;;
        *"=null"*) sleep 4; continue ;;
      esac
      if [ -n "$(spot "$2")" ]; then echo "seen: $2"; exit 0; fi
      sleep 4
    done
    echo "not seen after ${3:-90} s: $2" >&2; exit 1 ;;
  tap)
    case "$(focus)" in
      *"Not Responding"*)
        case "$2" in
          Wait|"Close app"|Attendre|"Fermer l’application") ;;
          *) echo "kibuo is not responding: touch « Wait » first (tool/emu.sh tap Wait)" >&2; exit 3 ;;
        esac ;;
    esac
    xy=$(spot "$2")
    if [ -z "$xy" ]; then echo "nothing says: $2" >&2; exit 1; fi
    $adb shell input tap $xy
    sleep 1 ;;
  type)
    # One letter at a time: typed fast, letters get lost or doubled. Android
    # types plain ASCII only: no accents.
    python3 -c '
import subprocess, sys, time
device, text = sys.argv[1], sys.argv[2]
for ch in text:
    arg = "%s" if ch == " " else ("\\" + ch if ch in "\x27\"\\`$&|;<>()*~" else ch)
    subprocess.run(["adb", "-s", device, "shell", "input", "text", arg], check=True)
    time.sleep(0.25)
' "${DEVICE:-emulator-5554}" "$2" ;;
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
  claim)
    echo "held by: $me" ;;
  release)
    if [ -f "$hold" ] && [ "$(head -n 1 "$hold")" != "$me" ] && [ "$2" != --force ]; then
      echo "Held by another session: $(head -n 1 "$hold"). tool/emu.sh release --force" >&2
      exit 4
    fi
    rm -f "$hold"
    echo "released" ;;
  *)
    sed -n '2,/^set -e/p' "$0" | sed '$d'; exit 1 ;;
esac
