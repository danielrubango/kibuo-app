"""Real captures of the app as boards, light beside dark (PRODUCT: Thème
sombre; the owner chose on 29 November 2026 to see the screens in « Nuit »
as captures of the app rather than drawings).

    python3 tool/boards/captures.py <canvas project folder> <captures folder> <y>

The captures folder holds clair-<screen>.png and nuit-<screen>.png, taken on
the emulator (1080 × 2424) with `adb exec-out screencap -p`, the phone set
to light then dark mode (`adb shell cmd uimode night yes|no`).
"""
import base64
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import place, write  # noqa: E402

W, H = 390, 875
SCREENS = [('accueil', 'Accueil'), ('operations', 'Opérations'), ('saisie', 'Nouvelle dépense'),
           ('apercu', 'Aperçu'), ('plus', 'Plus')]


def jpeg(png):
    """The capture at twice the board's size, as JPEG, to keep boards light."""
    out = os.path.join(tempfile.mkdtemp(), 'c.jpg')
    subprocess.run(['sips', '-z', str(H * 2), str(W * 2), png, '--out', out + '.png'], check=True,
                   capture_output=True)
    subprocess.run(['sips', '-s', 'format', 'jpeg', '-s', 'formatOptions', '80', out + '.png', '--out', out],
                   check=True, capture_output=True)
    return 'data:image/jpeg;base64,' + base64.b64encode(open(out, 'rb').read()).decode()


def board(title, image):
    return f'''<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<style>body{{margin:0}}</style>
</helmet>
<img src="{image}" alt="{title}" style="display: block; width: {W}px; height: {H}px">
</x-dc>
</body>
</html>
'''


if __name__ == '__main__':
    project, folder, y = sys.argv[1], sys.argv[2], int(sys.argv[3])
    boards = []
    for i, (key, name) in enumerate(SCREENS):
        for j, (theme, label) in enumerate([('clair', 'clair'), ('nuit', 'Nuit')]):
            png = os.path.join(folder, f'{theme}-{key}.png')
            board_name = f'Capture{theme.capitalize()}-{key}'
            write(project, board_name, board(f'{name} · {label}', jpeg(png)))
            boards.append((board_name, f'{name} · {label} (capture de l’app, 29 novembre 2026)', i * 900 + j * 410))
    place(project, boards, y=y, h=H,
          note=('titreCapturesNuit', 'Thème sombre · l’app en Nuit, en vraies captures, à côté du clair'))
