#!/bin/sh
# Runs every automatic check: formatting, static analysis and tests.
set -e
cd "$(dirname "$0")/.."

echo "Formatting…"
dart format --output=none --set-exit-if-changed lib test

echo "Analysis…"
flutter analyze --fatal-infos

# In the users' time zone (Lubumbashi, UTC+2), not the Mac's: an account's
# start once fell at 02:00 there and nobody saw it (docs/CAS-PARTICULIERS.md).
echo "Tests, Lubumbashi time…"
TZ=Africa/Lubumbashi flutter test

# The calculations again on the other side of universal time.
echo "Calculations, New York time…"
TZ=America/New_York flutter test --reporter failures-only test/domain test/data

echo "All checks passed."
