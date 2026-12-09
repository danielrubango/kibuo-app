"""From the start screen to Accueil (PRODUCT: Démarrage, revu le 29 novembre
2026): three animated transitions, looping every 5 s, and today's start to
compare. They use the real Accueil and the name « kibuo », captured on the
emulator, and draw the logo from its painter (lib/ui/brand/kibuo_mark.dart).

    python3 tool/boards/demarrage.py <canvas project folder> <images folder>

The images folder holds home780.jpg (Accueil, 780 × 1750), name.png (the
name, 209 × 79) and bar.png (the status bar, 780 × 87): see docs/PIEGES.md,
« Filmer un démarrage de kibuo ».
"""
import base64
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import C, place, write  # noqa: E402

W, H = 390, 875
# The start screen's logo box, in board pixels (StartScreen.logoBox, 281.6 dp,
# on a 411 dp wide phone drawn 390 wide), centred on the screen.
BOX = 281.6 * W / 411.43
CX, CY = W / 2, 437.7
UNIT = BOX / 96
R = 25 * UNIT
# Accueil's blocks, measured on the emulator (1080 px wide, × 390 / 1080).
CARD = (15.2, 131.1, 359.6, 106.9, 20.9)  # « Disponible »: left, top, w, h, radius
# Under the status bar, which stays put above everything.
BAR = 44
BANDS = [(BAR, 116), (116, 290), (290, 444), (444, 540), (540, 700), (700, 875)]


UNDER_BAR = (f'position: absolute; left: 0; top: {BAR}px; width: {W}px; height: {H - BAR}px; '
             f'background-position: 0 -{BAR}px')


def data(path, kind):
    return f'data:image/{kind};base64,' + base64.b64encode(open(path, 'rb').read()).decode()


def coin_svg(with_circle):
    """The piggy bank's coin and slot, the coin settled (drop 3), and the
    circle when it moves with them. The coin goes on one unit under the
    slot's top, which covers it: its edge, wider than the slot's flat top,
    meets the round ends with no mint between them (kibuo_mark.dart, 10
    December 2026)."""
    ink, coin, mint = C['ink'], C['coin'], C['mint']
    circle = f'<circle cx="48" cy="48" r="25" fill="{mint}"/>' if with_circle else ''
    return (f'<svg viewBox="0 0 96 96" width="{BOX:.1f}" height="{BOX:.1f}" style="position: absolute; '
            f'left: {CX - BOX / 2:.1f}px; top: {CY - BOX / 2:.1f}px; overflow: visible">{circle}'
            f'<clipPath id="slot"><rect x="0" y="0" width="96" height="36"/></clipPath>'
            f'<g clip-path="url(#slot)"><circle cx="48" cy="30" r="10" fill="{coin}"/>'
            f'<circle cx="48" cy="30" r="10" fill="none" stroke="{ink}" stroke-width="2.5"/>'
            f'<line x1="45" y1="31.5" x2="51" y2="31.5" stroke="{ink}" stroke-opacity=".45" '
            f'stroke-width="1.8" stroke-linecap="round"/></g>'
            f'<line x1="39.34" y1="35" x2="56.66" y2="35" stroke="{ink}" stroke-width="2.5"/>'
            f'<rect x="37" y="35" width="22" height="5" rx="2.5" fill="{ink}"/></svg>')


def board(title, css, body, images):
    home, name, bar = images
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
<style>body{{margin:0}}
.home{{background-image: url({home}); background-size: {W}px {H}px; background-repeat: no-repeat}}
.loop{{animation-duration: 5s; animation-iteration-count: infinite; animation-fill-mode: both}}
{css}</style>
</helmet>
<div style="width: {W}px; height: {H}px; position: relative; overflow: hidden; background: {C["background"]}">
{body}
<img src="{name}" class="name loop" style="position: absolute; left: 142.6px; top: 533.7px; width: 104.5px; height: 39.5px">
<img src="{bar}" style="position: absolute; left: 0; top: 0; width: {W}px; height: 43.5px">
</div>
</x-dc>
</body>
</html>
'''


def band(i, top, bottom, cls, step=80):
    return (f'<div class="home {cls} loop" style="position: absolute; left: 0; top: {top}px; width: {W}px; '
            f'height: {bottom - top}px; background-position: 0 -{top}px; animation-delay: {i * step}ms"></div>')


def variant_a(images):
    """The logo fades and shrinks a little; Accueil's blocks rise one after
    the other, 80 ms apart."""
    css = (f'@keyframes logo{{0%,30%{{opacity:1;transform:scale(1)}}35%,90%{{opacity:0;transform:scale(.94)}}'
           f'100%{{opacity:1;transform:scale(1)}}}}'
           f'.logo,.name{{animation-name:logo}}.logo{{transform-origin:{CX}px {CY}px}}'
           f'@keyframes rise{{0%,31%{{opacity:0;transform:translateY(18px)}}'
           f'38%,90%{{opacity:1;transform:translateY(0)}}96%,100%{{opacity:0;transform:translateY(0)}}}}'
           f'.rise{{animation-name:rise;animation-timing-function:cubic-bezier(.2,.8,.2,1)}}')
    body = ''.join(band(i, t, b, 'rise') for i, (t, b) in enumerate(BANDS))
    body += f'<div class="logo loop" style="position: absolute; inset: 0">{coin_svg(True)}</div>'
    return board('Démarrage · transition A', css, body, images)


def variant_b(images):
    """The logo leaves upward; Accueil slides up from below."""
    css = ('@keyframes logo{0%,30%{opacity:1;transform:translateY(0)}34%,90%{opacity:0;transform:translateY(-90px)}'
           '100%{opacity:1;transform:translateY(0)}}'
           '.logo,.name{animation-name:logo;animation-timing-function:cubic-bezier(.4,0,1,1)}'
           '@keyframes slide{0%,31%{opacity:0;transform:translateY(70px)}42%,90%{opacity:1;transform:translateY(0)}'
           '96%,100%{opacity:0;transform:translateY(0)}}'
           '.slide{animation-name:slide;animation-timing-function:cubic-bezier(.2,.8,.2,1)}')
    body = (f'<div class="home slide loop" style="{UNDER_BAR}"></div>'
            f'<div class="logo loop" style="position: absolute; inset: 0">{coin_svg(True)}</div>')
    return board('Démarrage · transition B', css, body, images)


def variant_c(images):
    """The piggy bank's mint circle stretches into the « Disponible » card;
    the coin and the name go first, Accueil appears around the card."""
    left, top, w, h, r = CARD
    circle = (f'left:{CX - R:.1f}px;top:{CY - R:.1f}px;width:{2 * R:.1f}px;height:{2 * R:.1f}px;'
              f'border-radius:{R:.1f}px')
    card = f'left:{left}px;top:{top}px;width:{w}px;height:{h}px;border-radius:{r}px'
    css = (f'@keyframes fade{{0%,30%{{opacity:1}}33%,94%{{opacity:0}}100%{{opacity:1}}}}'
           f'.logo,.name{{animation-name:fade}}'
           f'@keyframes morph{{0%,31%{{{circle};opacity:1}}41%{{{card};opacity:1}}44%,90%{{{card};opacity:0}}'
           f'95%{{{circle};opacity:0}}100%{{{circle};opacity:1}}}}'
           f'.morph{{animation-name:morph;animation-timing-function:cubic-bezier(.3,0,.2,1)}}'
           f'@keyframes appear{{0%,36%{{opacity:0;transform:translateY(8px)}}43%,90%{{opacity:1;transform:translateY(0)}}'
           f'96%,100%{{opacity:0;transform:translateY(0)}}}}'
           f'.appear{{animation-name:appear;animation-timing-function:ease-out}}')
    body = (f'<div class="home appear loop" style="{UNDER_BAR}"></div>'
            f'<div class="morph loop" style="position: absolute; background: {C["mint"]}; {circle}"></div>'
            f'<div class="logo loop" style="position: absolute; inset: 0">{coin_svg(False)}</div>')
    return board('Démarrage · transition C', css, body, images)


def today(images):
    """Today: a 0.2 s fade to an empty Accueil, then its cards all at once."""
    css = ('@keyframes logo{0%,30%{opacity:1}34%,94%{opacity:0}100%{opacity:1}}.logo,.name{animation-name:logo}'
           '@keyframes frame{0%,30%{opacity:0}34%,92%{opacity:1}96%,100%{opacity:0}}.frame{animation-name:frame}'
           '@keyframes pop{0%,54%{opacity:0}54.1%,92%{opacity:1}96%,100%{opacity:0}}.pop{animation-name:pop}')
    body = ''.join(band(i, t, b, 'frame' if i in (0, len(BANDS) - 1) else 'pop', step=0)
                   for i, (t, b) in enumerate(BANDS))
    body += f'<div class="logo loop" style="position: absolute; inset: 0">{coin_svg(True)}</div>'
    return board('Démarrage · aujourd’hui', css, body, images)


if __name__ == '__main__':
    project, folder = sys.argv[1], sys.argv[2]
    images = (data(os.path.join(folder, 'home780.jpg'), 'jpeg'),
              data(os.path.join(folder, 'name.png'), 'png'),
              data(os.path.join(folder, 'bar.png'), 'png'))
    boards = [
        ('DemarrageTA', variant_a(images),
         'A · le logo s’efface, les blocs de l’accueil montent l’un après l’autre (0,6 s) (retenue)', 0),
        ('DemarrageTB', variant_b(images),
         'B · le logo part vers le haut, l’accueil glisse du bas (0,6 s) (non retenue)', 470),
        ('DemarrageTC', variant_c(images),
         'C · la tirelire s’étire jusqu’à devenir la carte « Disponible », l’accueil apparaît autour (0,7 s) (non retenue)', 940),
        ('DemarrageAujourdhui', today(images),
         'Pour comparer · aujourd’hui : un fondu de 0,2 s, l’accueil vide, puis ses cartes d’un coup', 1530),
    ]
    for name, html, _, _ in boards:
        write(project, name, html)
    if os.path.exists(os.path.join(project, 'canvas.json')):
        place(project, [(n, t, x) for n, _, t, x in boards], y=13400, h=H,
              note=('titreDemarrage', 'Démarrage · du logo à l’accueil · A retenue (animées, en boucle toutes les 5 s)'))
