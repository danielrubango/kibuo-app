#!/bin/sh
# Runs every automatic check: formatting, static analysis and tests.
set -e
cd "$(dirname "$0")/.."

echo "Formatting…"
dart format --output=none --set-exit-if-changed lib test

echo "Analysis…"
flutter analyze --fatal-infos

# Flutter's clock reads a typed hour by the phone's 12/24-hour setting, not
# as it shows it: every clock opens through showKibuoClock.
echo "Clocks…"
if grep -rn "showTimePicker(" lib | grep -v "^lib/ui/kit/clock.dart:"; then
  echo "Open the clock with showKibuoClock (lib/ui/kit/clock.dart)." >&2
  exit 1
fi

# The glossary: in English kibuo says « transaction », never « operation »
# (owner, 7 December 2026).
echo "English words…"
if grep -nE '^  "[^@][^"]*": ".*[Oo]peration' lib/l10n/app_en.arb; then
  echo "Say « transaction » in English, not « operation » (GLOSSARY, Opération)." >&2
  exit 1
fi

# French typography: a no-break space before ? ! : ; » % and after «, so
# that a sign never starts a line alone (owner, 13 December 2026). The
# French file writes it \u00A0; the code joins a number to its % the same way.
echo "French spaces…"
if grep -nE '^  "[^@][^"]*": ".*( [?!:;%]| »|« )' lib/l10n/app_fr.arb; then
  printf '%s\n' 'In French, a no-break space (\u00A0) before ? ! : ; » % and after «.' >&2
  exit 1
fi
if grep -rnE "[}a-z] %'" lib --include='*.dart' | grep -v '^lib/l10n/'; then
  printf '%s\n' 'Join a number to its % with a no-break space (\u00A0%).' >&2
  exit 1
fi

# In the users' time zone (Lubumbashi, UTC+2), not the Mac's: an account's
# start once fell at 02:00 there and nobody saw it (docs/CAS-PARTICULIERS.md).
echo "Tests, Lubumbashi time…"
TZ=Africa/Lubumbashi flutter test

# The calculations again on the other side of universal time.
echo "Calculations, New York time…"
TZ=America/New_York flutter test --reporter failures-only test/domain test/data

echo "All checks passed."
