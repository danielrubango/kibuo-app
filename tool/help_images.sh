#!/bin/sh
# Remakes the help's images (PRODUCT: Aide et support, 7 December 2026):
# every scene of tool/help_captures/ in French and English, light and Nuit;
# each capture in WebP for the app, 702 across (three times the 234 points
# it is shown at); and where the finger goes, for both languages, in
# lib/ui/help/help_fingers.g.dart. Run it when a screen shown in the help
# changes. Needs cwebp (brew install webp).
#
#   tool/help_images.sh
set -e
cd "$(dirname "$0")/.."
command -v cwebp >/dev/null || { echo "cwebp is missing: brew install webp" >&2; exit 1; }
rm -rf tool/screens_out/help
for language in fr en; do
  for night in 0 1; do
    KIBUO_LANGUE=$language KIBUO_NUIT=$night \
      flutter test --update-goldens tool/help_captures/
  done
done
rm -rf assets/help
for folder in tool/screens_out/help/*-clair tool/screens_out/help/*-nuit; do
  name=$(basename "$folder")
  mkdir -p "assets/help/$name"
  for png in "$folder"/*.png; do
    cwebp -quiet -q 75 -resize 702 0 "$png" \
      -o "assets/help/$name/$(basename "$png" .png).webp"
  done
done
dart run tool/help_fingers.dart
dart format lib/ui/help/help_fingers.g.dart >/dev/null
du -sh assets/help
