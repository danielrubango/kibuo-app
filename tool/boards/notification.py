"""Icône des notifications (BRAND; owner, 8 December 2026, on the canvas:
the icon looked too small in the notification shade). Today's icon, three
variants (A the logo as it is, B its cuts widened for small sizes, C a
bigger coin) and the colour of the circle behind it on Android 12 to 15.
B and kibuo green retained on 9 December 2026.

The status bar pictures are real captures from the emulator (Android 17):
each variant was posted as a notification from the computer with
`adb shell cmd notification post -i file:///data/local/tmp/kB.png ...`,
then uploaded to the canvas, hence their /_blob/ addresses. The circle
of Android 12 to 15 is drawn from AOSP (core/res/res/values/dimens.xml:
a 24 dp circle, 4 dp padding, 16 dp from the edge), not captured.

    python3 tool/boards/notification.py <canvas project folder>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import C, place, write  # noqa: E402

OUT = sys.argv[1]
INK, INK2, BG = C['ink'], C['inkSecondary'], C['background']
BLOB = {
  'accueil-Now': '/_blob/fe7031ceb49082bb66dadf734394834c',
  'accueil-A': '/_blob/148f1bf20d6339fb0395453f3e0ec84f',
  'accueil-B': '/_blob/c5c551e9f3a15f8dfd24ea75c33a415e',
  'accueil-C': '/_blob/de0592c82599fa0b27e4e076e7952aa7',
  'kibuo-Now': '/_blob/339ed8b4968ca0b20c748ed0a8bc7f37',
  'kibuo-A': '/_blob/0408243854c9affc6ada716045709338',
  'kibuo-B': '/_blob/e325b400324ff329f37c59c2863a87da',
  'kibuo-C': '/_blob/7690fc68f8e06582afc664f645e3b0b1',
  'volet17': '/_blob/94c46a4e879ad84a6e0efd318c5d83d6',
}
V = {
  # coin centre y, coin fill r, band outer r, slot x, slot w, slot h
  'A': (27.0, 8.75, 11.25, 37.0, 22.0, 5.0),
  'B': (27.0, 8.75, 12.75, 35.5, 25.0, 6.5),
  'C': (25.5, 10.5, 14.5, 35.0, 26.0, 6.5),
}
uid = [0]
def chord(cy, r, y):
    h = math.sqrt(r * r - (y - cy) ** 2)
    return 48 - h, 48 + h
def glyph(name, px, fill='#FFFFFF'):
    """The 24-dp icon square, drawn px wide."""
    uid[0] += 1
    m = f'n{name}{uid[0]}'
    if name == 'Now':
        return (f'<svg viewBox="0 0 108 108" width="{px}" height="{px}" aria-hidden="true">'
                f'<defs><mask id="{m}" maskUnits="userSpaceOnUse" x="-6" y="-6" width="108" height="108">'
                f'<rect x="-6" y="-6" width="108" height="108" fill="#FFFFFF"/>'
                f'<path d="M42 35A10 10 0 1 1 54 35Z" fill="none" stroke="#000000" stroke-width="2.5"/>'
                f'<rect x="37" y="35" width="22" height="5" rx="2.5" fill="#000000"/></mask></defs>'
                f'<g transform="translate(6 6)" mask="url(#{m})" fill="{fill}"><circle cx="48" cy="48" r="25"/>'
                f'<path d="M42 35A10 10 0 1 1 54 35Z"/></g></svg>')
    cy, rc, ro, sx, sw, sh = V[name]
    top = cy - rc
    size = (73 - top) * 24 / 22
    x0, y0 = 48 - size / 2, (top + 73) / 2 - size / 2
    bx1, bx2 = chord(cy, ro, 35)
    cx1, cx2 = chord(cy, rc, 33.75)
    return (f'<svg viewBox="{x0:.3f} {y0:.3f} {size:.3f} {size:.3f}" width="{px}" height="{px}" aria-hidden="true">'
            f'<defs><mask id="{m}" maskUnits="userSpaceOnUse" x="0" y="0" width="96" height="96">'
            f'<rect x="0" y="0" width="96" height="96" fill="#FFFFFF"/>'
            f'<path d="M{bx1:.3f} 35A{ro} {ro} 0 1 1 {bx2:.3f} 35Z" fill="#000000"/>'
            f'<rect x="{sx}" y="35" width="{sw}" height="{sh}" rx="{sh / 2}" fill="#000000"/></mask></defs>'
            f'<circle cx="48" cy="48" r="25" fill="{fill}" mask="url(#{m})"/>'
            f'<path d="M{cx1:.3f} 33.75A{rc} {rc} 0 1 1 {cx2:.3f} 33.75Z" fill="{fill}"/></svg>')

def boxed(name, px):
    return (f'<span style="display: block; width: {px}px; height: {px}px; outline: 1px dashed rgba(255,255,255,0.35)">'
            f'{glyph(name, px)}</span>')

def specimen(name, label):
    sizes = ''.join(
        f'<span style="display: flex; flex-direction: column; align-items: center; gap: 8px">{boxed(name, s)}'
        f'<span style="font-size: 11px; color: #A4AEC2">{t}</span></span>'
        for s, t in [(48, '48'), (24, '24'), (15, '15')])
    return (f'<div style="background: #0E1320; padding: 16px 20px 18px; display: flex; flex-direction: column; gap: 14px">'
            f'<span style="font-size: 15px; font-weight: 700; color: #FFFFFF">{label}</span>'
            f'<div style="display: flex; align-items: center; gap: 28px">{boxed(name, 112)}'
            f'<div style="display: flex; align-items: flex-end; gap: 18px">{sizes}</div></div>'
            f'<span style="font-size: 11px; color: #A4AEC2">En pointillé, la case de 24 dp que donne Android ; 15, sa taille dans la barre d’état.</span></div>')

def section(title, body):
    return (f'<div style="display: flex; flex-direction: column; gap: 8px">'
            f'<span style="font-size: 12px; font-weight: 600; color: {INK2}">{title}</span>{body}</div>')

def shot(key, w=320, h=80):
    return f'<img src="{BLOB[key]}" alt="" style="display: block; width: {w}px; height: {h}px; border-radius: 10px">'

def card(name, colour):
    return (f'<div style="background: #DCE0EA; border-radius: 16px; padding: 12px">'
            f'<div style="background: #FFFFFF; border-radius: 24px; padding: 16px 16px 14px; display: flex; gap: 12px; align-items: flex-start; font-family: Roboto, sans-serif">'
            f'<span style="flex: 0 0 24px; width: 24px; height: 24px; border-radius: 50%; background: {colour}; display: flex; align-items: center; justify-content: center">{glyph(name, 16)}</span>'
            f'<span style="display: flex; flex-direction: column; gap: 2px">'
            f'<span style="font-size: 12px; line-height: 24px; color: #5F6368">kibuo · maintenant</span>'
            f'<span style="font-size: 14px; line-height: 20px; font-weight: 500; color: #1F1F1F">Notification d’essai</span>'
            f'<span style="font-size: 14px; line-height: 20px; color: #444746">Vos rappels arrivent bien sur ce téléphone.</span></span></div></div>')

def page(title, h, parts, caption):
    body = ''.join(parts)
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
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&amp;family=Roboto:wght@400;500&amp;display=swap">
<style>body{{margin:0}}</style>
</helmet>
<div style="width: 390px; height: {h}px; position: relative; overflow: hidden; background: {BG}; color: {INK}; font-family: Inter, sans-serif; display: flex; flex-direction: column">
{parts[0]}
<div style="padding: 18px 16px 0; display: flex; flex-direction: column; gap: 18px">{''.join(parts[1:])}</div>
<p style="margin: 0; padding: 16px; font-size: 12px; line-height: 17px; color: {INK2}">{caption}</p>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":390,"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
'''

GREEN, GREY = C['accent'], '#56627A'
files = {}
files['NotifIconeAvant.dc.html'] = page('Icône des notifications · aujourd’hui', 920, [
    specimen('Now', 'Aujourd’hui · la version à une couleur de l’icône de l’app'),
    section('Barre d’état, sur l’accueil d’Android (capture de l’émulateur, agrandie)', shot('accueil-Now')),
    section('Barre d’état, par-dessus kibuo', shot('kibuo-Now')),
    section('Volet d’Android 16 et plus : l’icône de l’app en couleur, qui ne change pas (capture)',
            f'<img src="{BLOB["volet17"]}" alt="" style="display: block; width: 358px; height: 100px; border-radius: 10px">'),
    section('Volet des Android 12 à 15 : la même petite icône dans un rond (dessin, taille réelle)', card('Now', GREY)),
], 'Le logo n’occupe que la moitié de sa case : il garde la grande marge de l’icône de l’app. Dans la barre d’état, il fait 20 pixels de haut, contre 34 pour l’icône d’Android.')

for n, label, cap in [
    ('A', 'A · le logo tel quel, qui remplit sa case',
     'Le dessin de l’icône à une couleur, sans aucun changement, agrandi : 36 pixels de haut dans la barre d’état. Le trait autour de la pièce y devient très fin.'),
    ('B', 'B · le même logo, coupes élargies pour le petit',
     'Comme A, mais le trait autour de la pièce passe de 2,5 à 4 unités du logo et la fente de 5 à 6,5 : la pièce reste détachée même en tout petit. Les proportions du logo ne changent pas.'),
    ('C', 'C · comme B, avec une pièce plus grande',
     'La pièce grandit d’un cinquième et dépasse davantage du cercle : elle se lit mieux en petit, mais s’écarte du logo validé le 14 novembre, où elle ne dépasse que d’un tiers.'),
]:
    files[f'NotifIcone{n}.dc.html'] = page(f'Icône des notifications · {n}', 740, [
        specimen(n, label),
        section('Barre d’état, sur l’accueil d’Android (capture de l’émulateur, agrandie)', shot(f'accueil-{n}')),
        section('Barre d’état, par-dessus kibuo', shot(f'kibuo-{n}')),
        section('Volet des Android 12 à 15 (dessin, taille réelle), rond vert kibuo', card(n, GREEN)),
    ], cap)

def colour_head():
    return ('<div style="background: #0E1320; padding: 16px 20px 18px; display: flex; flex-direction: column; gap: 6px">'
            '<span style="font-size: 15px; font-weight: 700; color: #FFFFFF">Couleur du rond, sur les Android 12 à 15</span>'
            '<span style="font-size: 12px; line-height: 17px; color: #A4AEC2">Dessiné avec B. Le rond ne paraît que dans le volet de ces Android ; la barre d’état reste toujours en blanc ou en noir.</span></div>')
files['NotifCouleur.dc.html'] = page('Icône des notifications · couleur', 520, [
    colour_head(),
    section('Sans couleur : Android choisit, selon le téléphone (ici un gris-bleu)', card('B', GREY)),
    section('Vert kibuo #0A7355, comme le carré de la planche «&#160;Notification d’essai&#160;»', card('B', GREEN)),
], 'Aujourd’hui kibuo ne donne pas de couleur à ses notifications.')

for k, v in files.items():
    write(OUT, k[:-len('.dc.html')], v)
place(OUT, [('NotifIconeAvant', 'Aujourd’hui · la version à une couleur de l’icône de l’app, avec sa grande marge '
             '(captures de l’émulateur, Android 17, 9 décembre)', 0)], y=260, h=920)
place(OUT, [('NotifIconeA', 'A · le logo tel quel, qui remplit sa case (non retenue)', 470),
            ('NotifIconeB', 'B · le même logo, coupes élargies pour le petit (retenue le 9 décembre)', 940),
            ('NotifIconeC', 'C · comme B, avec une pièce plus grande (non retenue)', 1410)], y=260, h=740)
place(OUT, [('NotifCouleur', 'Couleur du rond, sur les Android 12 à 15 : sans couleur, ou vert kibuo '
             '(vert kibuo retenu le 9 décembre)', 1880)], y=260, h=520,
      # The title spans the row: place measures it from this call's boards.
      note=('titreNotifIcone', 'Icône des notifications · A tel quel, B coupes élargies, C pièce agrandie ; '
            'la couleur du rond · B et le vert kibuo retenus le 9 décembre'))
