"""Ordre des catégories (PRODUCT, « Comptes et opérations »; owner, 10
December 2026): change the order of categories and subcategories by a long
press then a drag, and move a subcategory to another category. Three ways to
drag (A in place, B a « Ranger » mode, C each subcategory in its own
category), then, for all three, the « Dans » field of a subcategory, its
sheet, and the hint of the first visit.

Measures from the app (lib/ui/categories/categories_screen.dart): rows of
52, subcategories of 45 at 52 from the card's edge, the tile of 28, the
chevron of 28 in its 44, the card 18 round; the example moves « Marché »
from Repas to Courses.

    python3 tool/boards/ordre.py <canvas project folder>
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import C, DISPLAY, place, write  # noqa: E402

W, H = 390, 844
INK, INK2, MUTED = C['ink'], C['inkSecondary'], C['inkMuted']
HUE = {  # categoryHue, lib/ui/categories/category_labels.dart
    'peach': '#E8A878', 'apricot': '#F2C48D', 'sand': '#DCC79A', 'coral': '#EE9F92', 'rose': '#D9A0C4',
    'lavender': '#B9A8E2', 'blue': '#9DB4E0', 'sky': '#8ED0E6', 'mint': '#5EEAB5', 'green': '#7FCBA8',
    'grey': '#C9CFDB',
}
PATHS = {
    'fork': 'M7 3v8a2 2 0 0 0 4 0V3M9 11v10M17 3c-2 2-2 6 0 8v10',
    'car': 'M3 13l2-5h14l2 5v5H3zM7 18v2M17 18v2M6.5 15h.01M17.5 15h.01',
    'moto': 'M5 17a3 3 0 1 0 0-.01M19 17a3 3 0 1 0 0-.01M5 17l4-7h5l3 7M12 10l-1-3h-3',
    'bus': 'M5 4h14v13H5zM5 11h14M8 20v-3M16 20v-3M8 14h.01M16 14h.01',
    'fuel': 'M5 21V5a2 2 0 0 1 2-2h6a2 2 0 0 1 2 2v16M5 11h10M15 8l3 3v6a2 2 0 0 0 4 0V9',
    'basket': 'M4 9h16l-2 11H6zM9 9l3-6 3 6',
    'cart': 'M4 4h2l2 12h11l2-8H7M10 20h.01M17 20h.01',
    'heart': 'M12 21s-7-4.5-7-10a4 4 0 0 1 7-2.5A4 4 0 0 1 19 11c0 5.5-7 10-7 10z',
    'house': 'M3 10l9-7 9 7v10H3zM9 20v-6h6v6',
    'bolt': 'M13 2L4 14h7l-1 8 9-12h-7z',
    'drop': 'M12 3s6 7 6 11a6 6 0 0 1-12 0c0-4 6-11 6-11z',
    'tag': 'M3 12V4h8l10 10-8 8zM7.5 7.5h.01',
    'phone': 'M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2z',
    'cross': 'M9 4h6v5h5v6h-5v5H9v-5H4V9h5z',
    'cap': 'M2 9l10-5 10 5-10 5zM6 11v5c3 2 9 2 12 0v-5M22 9v5',
    'users': 'M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM3 20c0-3 3-5 6-5s6 2 6 5M16 5a3 3 0 0 1 0 6M18 15c2 .5 3 2.5 3 5',
    'popcorn': 'M6 8l2 13h8l2-13zM6 8a3 3 0 0 1 4-3 3 3 0 0 1 4 0 3 3 0 0 1 4 3M10 8l.5 13M14 8l-.5 13',
    'coins': 'M4 14h3l4 3h5a2 2 0 0 0 0-4h-4M4 20h12l5-5M14 5a3 3 0 1 0 0 .01',
    'dots': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM8 12h.01M12 12h.01M16 12h.01',
    'swap': 'M8 4v16M4 16l4 4 4-4M16 20V4M12 8l4-4 4 4',
    'down': 'M6 9l6 6 6-6',
    'up': 'M6 15l6-6 6 6',
    'back': 'M15 6l-6 6 6 6',
    'check': 'M5 12.5l4.5 4.5L19 7.5',
    'close': 'M6 6l12 12M18 6L6 18',
    'search': 'M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14zM20 20l-4-4',
    'grip': 'M9 6h.01M15 6h.01M9 12h.01M15 12h.01M9 18h.01M15 18h.01',
}

#: Dépenses as kibuo provides them (PRODUCT): name, icon, colour, subcategories.
EXPENSES = [
    ('Repas', 'fork', 'rose', ['Restaurant', 'Marché']),
    ('Transport', 'car', 'blue', ['Taxi', 'Moto-taxi', 'Bus', 'Carburant', 'Péage']),
    ('Courses', 'cart', 'apricot', []),
    ('Logement', 'house', 'peach', ['Loyer', 'Électricité', 'Eau']),
    ('Communication', 'phone', 'sky', ['Crédit', 'Internet']),
    ('Santé', 'cross', 'coral', ['Pharmacie']),
    ('École', 'cap', 'lavender', []),
    ('Famille', 'users', 'sand', []),
    ('Sorties', 'popcorn', 'mint', []),
    ('Cotisations', 'coins', 'green', []),
    ('Autres', 'dots', 'grey', []),
    ('Régularisation', 'swap', 'grey', []),
]
CAT = {name: (name, icon, color, subs) for name, icon, color, subs in EXPENSES}

#: Where the list ends: above « Ajouter une catégorie » (16 + 54 + 8).
LIST_END = H - 78
TOP = 138  # the card: 16 + 44 (the bar) + 14 + 52 (the tabs) + 12

LIFT = 'box-shadow: 0 14px 34px rgba(14,19,32,0.24); transform: scale(1.03)'
SPLIT = f'height: 1px; margin: 0 14px; background: {C["background"]}'


def icon(name, size=20, color='currentColor', width=1.9):
    return (f'<svg viewBox="0 0 24 24" width="{size}" height="{size}" fill="none" stroke="{color}" '
            f'stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'
            f'<path d="{PATHS[name]}"></path></svg>')


def cat_tile(name, size=28):
    _, ic, color, _ = CAT[name]
    return (f'<span style="flex: 0 0 {size}px; width: {size}px; height: {size}px; border-radius: {round(size * 0.32)}px; '
            f'background: {HUE[color]}; display: flex; align-items: center; justify-content: center; color: {INK}">'
            f'{icon(ic, round(size * 0.6), width=1.8)}</span>')


def count(n):
    return f'{n} sous-catégorie' if n == 1 else f'{n} sous-catégories'


def chevron(open_):
    return (f'<span style="flex: 0 0 44px; height: 44px; display: flex; align-items: center; justify-content: center">'
            f'<span style="width: 28px; height: 28px; border-radius: 14px; display: flex; align-items: center; '
            f'justify-content: center; background: {C["accentTintOpen"] if open_ else C["background"]}; '
            f'color: {C["accent"] if open_ else INK}">{icon("up" if open_ else "down", 16, width=2.2)}</span></span>')


def grip():
    return (f'<span style="flex: 0 0 44px; height: 44px; display: flex; align-items: center; justify-content: center; '
            f'color: {MUTED}">{icon("grip", 22, width=2.8)}</span>')


def cat_row(name, subs=None, open_=False, mode=False, style=''):
    """A category: its tile, its name, « 2 sous-catégories » and the chevron;
    in the « Ranger » mode, a grip in place of both."""
    n = len(CAT[name][3]) if subs is None else subs
    weight = 600 if open_ or mode else 500
    tail = grip() if mode else (
        (f'<span style="font-size: 13px; color: {INK2}; margin-left: 4px; white-space: nowrap">{count(n)}</span>'
         if n else '') + chevron(open_))
    return (f'<div style="height: 52px; box-sizing: border-box; padding: 0 8px 0 16px; display: flex; align-items: center; '
            f'background: {C["fillSoft"] if open_ else "transparent"}; {style}">{cat_tile(name)}'
            f'<span style="flex: 1; margin-left: 8px; font-size: 15px; font-weight: {weight}">{name}</span>{tail}</div>')


def sub_row(name, mode=False, style=''):
    h = 44 if mode else 45
    return (f'<div style="height: {h}px; box-sizing: border-box; padding: 0 8px 0 52px; display: flex; align-items: center; '
            f'font-size: 15px; font-weight: 500; {style}"><span style="flex: 1">{name}</span>'
            f'{grip() if mode else ""}</div>')


def add_sub():
    return (f'<div style="height: 44px; padding-left: 52px; display: flex; align-items: center; color: {C["accent"]}; '
            f'font-size: 15px; font-weight: 600">Ajouter une sous-catégorie</div>')


def slot(h):
    """Where the lifted row will land: the others make room, a dashed edge."""
    return (f'<div style="height: {h}px; box-sizing: border-box; padding: 4px 8px"><div style="height: 100%; '
            f'box-sizing: border-box; border-radius: 12px; border: 1.5px dashed {C["accentDash"]}; '
            f'background: {C["accentTint"]}"></div></div>')


def split():
    return f'<div style="{SPLIT}"></div>'


def opened(name, subs, extra=''):
    """An open category: its subcategories on the soft fill, then « Ajouter »."""
    return (f'<div style="background: {C["fillSoft"]}">{cat_row(name, subs=len(subs), open_=True)}'
            + ''.join(subs) + extra + add_sub() + '</div>')


def card(*rows):
    return (f'<div style="position: absolute; left: 16px; right: 16px; top: {TOP}px; max-height: {LIST_END - TOP}px; '
            f'overflow: hidden; background: {C["surface"]}; border-radius: 18px">' + ''.join(rows) + '</div>')


def closed(names, dim=()):
    """Closed categories, one line apart; those in [dim] pale."""
    out = []
    for i, n in enumerate(names):
        if i:
            out.append(split())
        out.append(cat_row(n, style='opacity: 0.4' if n in dim else ''))
    return ''.join(out)


def head(title='Catégories', action=None):
    act = (f'<span style="margin-left: auto; color: {C["accent"]}; font-size: 15px; font-weight: 600; '
           f'padding: 12px 0 12px 12px">{action}</span>' if action else '')
    return (f'<header style="position: absolute; left: 16px; right: 16px; top: 16px; height: 44px; display: flex; '
            f'align-items: center; gap: 4px"><span style="width: 44px; height: 44px; flex: 0 0 44px; margin-left: -10px; '
            f'display: flex; align-items: center; justify-content: center">{icon("back", 24)}</span>'
            f'<b style="font-family: {DISPLAY}; font-size: 22px; font-weight: 700">{title}</b>{act}</header>')


def tabs():
    return (f'<div style="position: absolute; left: 16px; right: 16px; top: 74px; height: 52px; box-sizing: border-box; '
            f'padding: 4px; border-radius: 18px; background: {C["surface"]}; display: flex">'
            f'<span style="flex: 1; border-radius: 14px; background: {INK}; color: {C["surface"]}; display: flex; '
            f'align-items: center; justify-content: center; font-size: 14px; font-weight: 600">Dépenses</span>'
            f'<span style="flex: 1; display: flex; align-items: center; justify-content: center; font-size: 14px; '
            f'font-weight: 600">Revenus</span></div>')


def button(label):
    return (f'<div style="position: absolute; left: 16px; right: 16px; bottom: 16px; height: 54px; border-radius: 18px; '
            f'background: {C["mint"]}; display: flex; align-items: center; justify-content: center; font-size: 16px; '
            f'font-weight: 600">{label}</div>')


def toast(text):
    """« Marché est maintenant dans Courses » and « Annuler » (lib/ui/kit/toast.dart)."""
    return (f'<div style="position: absolute; left: 16px; right: 16px; bottom: 96px; min-height: 52px; box-sizing: border-box; '
            f'padding: 0 6px 0 14px; border-radius: 14px; background: {INK}; box-shadow: 0 10px 30px rgba(14,19,32,0.25); '
            f'display: flex; align-items: center; gap: 10px; color: {C["surface"]}">'
            f'{icon("check", 20, C["accentOnInk"], 2.4)}<span style="flex: 1; font-size: 14px">{text}</span>'
            f'<span style="color: {C["accentOnInk"]}; font-size: 15px; font-weight: 600; padding: 0 10px">Annuler</span></div>')


def touch(x, y):
    """Where the finger is."""
    return (f'<span style="position: absolute; left: {x - 19}px; top: {y - 19}px; width: 38px; height: 38px; '
            f'box-sizing: border-box; border-radius: 19px; background: rgba(14,19,32,0.12); '
            f'border: 2px solid rgba(14,19,32,0.22)"></span>')


def lifted(row, top, left=16, width=W - 32, radius=14):
    return (f'<div style="position: absolute; left: {left}px; top: {top}px; width: {width}px; overflow: hidden; '
            f'background: {C["surface"]}; border-radius: {radius}px; {LIFT}">{row}</div>')


def board(title, body, css=''):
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
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&amp;family=Plus+Jakarta+Sans:wght@600;700;800&amp;display=swap">
<style>body{{margin:0}}{css}</style>
</helmet>
<div style="width: {W}px; height: {H}px; position: relative; overflow: hidden; background: {C["background"]}; color: {INK}; font-family: Inter, sans-serif">
{body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{W},"height":{H}}}}}'>
class Component extends DCLogic {{
  renderVals() {{
    return {{}};
  }}
}}
</script>
</body>
</html>
'''


def screen(*parts, action=None, bottom='Ajouter une catégorie', title='Catégories'):
    return head(title, action) + tabs() + ''.join(parts) + button(bottom)


ALL = [n for n, *_ in EXPENSES]


# A · in place ---------------------------------------------------------------

def a1():
    """Courses held, lifted, on its way up; Transport has made room."""
    rows = cat_row('Repas') + split() + slot(52) + split() + closed(['Transport'] + ALL[3:])
    top = TOP + 53 + 26  # half over the room it will take
    return screen(card(rows), lifted(cat_row('Courses'), top), touch(150, top + 26))


def a2():
    """Marché held over Courses: Courses is outlined in green, Marché's place
    in Repas stays pale."""
    target = (f'<div style="padding: 4px 6px"><div style="border-radius: 14px; outline: 2px solid {C["accent"]}; '
              f'outline-offset: -2px; background: {C["accentTint"]}">{cat_row("Courses", style="height: 44px")}</div></div>')
    rows = (opened('Repas', [sub_row('Restaurant'), sub_row('Marché', style='opacity: 0.3')])
            + cat_row('Transport') + split() + target + split() + closed(ALL[3:]))
    top = TOP + 52 + 45 + 45 + 44 + 52 + 1 + 40  # under Courses' name
    lift = lifted(sub_row('Marché'), top, left=40, width=W - 56)
    return screen(card(rows), lift, touch(140, top + 22))


def a3():
    """Let go on Courses: Courses opens on Marché; the message offers
    « Annuler »."""
    rows = (closed(['Repas']).replace(count(2), count(1)) + split() + cat_row('Transport')
            + opened('Courses', [sub_row('Marché', style=f'background: {C["accentTint"]}')])
            + closed(ALL[3:]))
    return screen(card(rows), toast('Marché est maintenant dans Courses'))


# B · a « Ranger » mode -------------------------------------------------------

def b1():
    """At rest, « Ranger » at the top; a long press on a line leads there too."""
    return screen(card(closed(ALL)), action='Ranger')


def block(name, subs, mode_extra=''):
    return cat_row(name, mode=True) + ''.join(sub_row(s, mode=True) for s in subs) + mode_extra


def b2():
    """Everything open, a grip on each line; Marché lands under Courses."""
    rows = (block('Repas', ['Restaurant']) + split() + block('Transport', CAT['Transport'][3]) + split()
            + block('Courses', [], slot(44)) + split() + block('Logement', CAT['Logement'][3]))
    top = TOP + 52 + 44 + 1 + 52 + 5 * 44 + 1 + 52 + 24
    lift = lifted(sub_row('Marché', mode=True), top)
    return screen(card(rows), lift, touch(300, top + 22), title='Ranger', bottom='Terminé')


def b3():
    rows = (block('Repas', ['Restaurant']) + split() + block('Transport', CAT['Transport'][3]) + split()
            + block('Courses', []) + sub_row('Marché', mode=True, style=f'background: {C["accentTint"]}') + split()
            + block('Logement', CAT['Logement'][3]))
    return screen(card(rows), toast('Marché est maintenant dans Courses'), title='Ranger', bottom='Terminé')


# C · each subcategory in its own category ------------------------------------

def c1():
    """Bus moves up within Transport; the other categories pale: it cannot
    leave. Another category: « Dans », in its form."""
    rows = (closed(['Repas'], dim=['Repas']) + split()
            + opened('Transport', [sub_row('Taxi'), slot(45), sub_row('Moto-taxi'), sub_row('Carburant'),
                                   sub_row('Péage')])
            + closed(ALL[2:], dim=ALL[2:]))
    top = TOP + 53 + 52 + 45 + 22
    lift = lifted(sub_row('Bus'), top)
    return screen(card(rows), lift, touch(120, top + 22))


# For all: « Dans », its sheet, the hint --------------------------------------

FORM_ICONS = ['car', 'moto', 'bus', 'fuel', 'fork', 'basket', 'cart', 'heart', 'house', 'bolt', 'drop', 'tag']


def field_label(text):
    return f'<div style="font-size: 13px; font-weight: 600; margin: 0 0 -6px 2px">{text}</div>'


def form():
    """« Modifier la sous-catégorie »: « Dans » now opens the categories."""
    grid = ''.join(
        f'<div style="aspect-ratio: 1; border-radius: 14px; background: {INK if i == "basket" else C["surface"]}; '
        f'color: {C["surface"] if i == "basket" else INK}; display: flex; align-items: center; justify-content: center">'
        f'{icon(i, 22, width=1.8)}</div>' for i in FORM_ICONS)
    return (f'<div style="box-sizing: border-box; height: {H}px; padding: 8px 16px 16px; display: flex; '
            f'flex-direction: column; gap: 14px">'
            f'<div style="display: flex; align-items: center; height: 44px"><span style="width: 72px; color: {INK2}; '
            f'font-size: 15px; font-weight: 500">Annuler</span><span style="flex: 1; text-align: center; font-size: 16px; '
            f'font-weight: 600">Modifier la sous-catégorie</span><span style="width: 72px"></span></div>'
            + field_label('Dans')
            + f'<div style="height: 52px; border-radius: 14px; background: {C["surface"]}; display: flex; align-items: center; '
              f'gap: 8px; padding: 0 12px 0 16px">{cat_tile("Repas")}<span style="flex: 1; font-size: 16px">Repas</span>'
              f'<span style="color: {INK2}">{icon("down", 20, width=2)}</span></div>'
            + field_label('Nom')
            + f'<div style="height: 52px; border-radius: 14px; background: {C["surface"]}; display: flex; align-items: center; '
              f'padding: 0 16px; font-size: 16px">Marché</div>'
            + field_label('Icône')
            + f'<div style="display: grid; grid-template-columns: repeat(6, 1fr); gap: 8px">{grid}</div>'
            + f'<div style="height: 48px; border-radius: 18px; background: {C["surface"]}; display: flex; align-items: center; '
              f'padding: 0 14px; margin-top: 10px; color: {C["danger"]}; font-size: 15px; font-weight: 500">'
              f'Retirer la sous-catégorie</div>'
            + f'<div style="font-size: 12px; color: {INK2}; margin: -8px 2px 0">Elle disparaît des choix ; ses opérations '
              f'la gardent.</div></div>' + button('Enregistrer'))


def radio(on):
    return (f'<span style="flex: 0 0 22px; width: 22px; height: 22px; box-sizing: border-box; border-radius: 11px; '
            f'border: 2px solid {C["accent"] if on else C["lineStrong"]}; display: flex; align-items: center; '
            f'justify-content: center; color: {C["accent"]}">{icon("check", 14, width=2.6) if on else ""}</span>')


def sheet():
    """The sheet « Dans » opens: the categories of its tab, Repas chosen."""
    rows = ''.join(
        f'<div style="padding: 12px 16px 8px; display: flex; align-items: center; gap: 0">{radio(n == "Repas")}'
        f'<span style="width: 12px"></span>{cat_tile(n)}<span style="margin-left: 8px; font-size: 15px; font-weight: 600">'
        f'{n}</span></div>' for n in ALL[:9])
    return (form() + '<div style="position: absolute; inset: 0; background: rgba(14,19,32,0.42)"></div>'
            + f'<div style="position: absolute; left: 0; right: 0; top: 214px; bottom: 0; background: {C["background"]}; '
              f'border-radius: 26px 26px 0 0; padding: 8px 16px 0; box-sizing: border-box; overflow: hidden">'
              f'<div style="width: 36px; height: 4px; border-radius: 2px; background: {C["track"]}; margin: 0 auto 14px"></div>'
              f'<div style="display: flex; align-items: center; margin-bottom: 14px"><b style="flex: 1; font-family: {DISPLAY}; '
              f'font-size: 20px">Catégorie</b>{icon("close", 22, width=2)}</div>'
              f'<div style="height: 52px; border-radius: 16px; background: {C["surface"]}; display: flex; align-items: center; '
              f'gap: 10px; padding: 0 16px; color: {MUTED}; font-size: 16px">{icon("search", 20)}Chercher une catégorie</div>'
              f'<div style="margin-top: 12px; border-radius: 18px; background: {C["surface"]}; padding-bottom: 4px">{rows}</div>'
              f'</div>')


#: The hint's loop (3.2 s, like the months' one): Courses is held and lifted,
#: goes up past Transport and is let go; then the way back.
HINT_CSS = (
    '.loop{animation-duration:3.2s;animation-iteration-count:infinite;animation-timing-function:ease-in-out}'
    '@keyframes held{0%,6%{transform:translateY(0) scale(1);box-shadow:none}'
    '12%{transform:translateY(0) scale(1.04);box-shadow:0 10px 24px rgba(14,19,32,.22)}'
    '36%{transform:translateY(-45px) scale(1.04);box-shadow:0 10px 24px rgba(14,19,32,.22)}'
    '42%,50%{transform:translateY(-45px) scale(1);box-shadow:none}'
    '56%{transform:translateY(-45px) scale(1.04);box-shadow:0 10px 24px rgba(14,19,32,.22)}'
    '80%{transform:translateY(0) scale(1.04);box-shadow:0 10px 24px rgba(14,19,32,.22)}'
    '86%,100%{transform:translateY(0) scale(1);box-shadow:none}}'
    '@keyframes room{0%,12%{transform:translateY(0)}36%,56%{transform:translateY(45px)}80%,100%{transform:translateY(0)}}'
    '@keyframes finger{0%,4%{opacity:0;transform:translateY(0)}10%{opacity:1;transform:translateY(0)}'
    '36%{opacity:1;transform:translateY(-45px)}42%,48%{opacity:0;transform:translateY(-45px)}'
    '54%{opacity:1;transform:translateY(-45px)}80%{opacity:1;transform:translateY(0)}86%,100%{opacity:0;transform:translateY(0)}}'
    '.held{animation-name:held;position:relative;z-index:2;background:#FFFFFF;border-radius:12px}'
    '.room{animation-name:room}.finger{animation-name:finger}'
)


def mini_row(name, cls=''):
    return (f'<div class="{cls}" style="height: 44px; box-sizing: border-box; padding: 0 14px; display: flex; '
            f'align-items: center; gap: 8px">{cat_tile(name, 24)}<span style="font-size: 14px; font-weight: 500">'
            f'{name}</span></div>')


def hint():
    """The first visit of Plus › Catégories (A and C): under the veil, the
    card of a hidden gesture (DIRECTION), its loop, « Compris »."""
    demo = (f'<div style="height: 190px; border-radius: 16px; background: {C["background"]}; position: relative; '
            f'overflow: hidden"><div style="position: absolute; left: 34px; right: 34px; top: 26px; border-radius: 14px; '
            f'background: {C["surface"]}; padding: 4px 0">'
            + mini_row('Repas') + mini_row('Transport', 'room loop') + mini_row('Courses', 'held loop')
            + '</div><span class="finger loop" style="position: absolute; left: 150px; top: 120px; width: 40px; '
              'height: 40px; border-radius: 20px; background: rgba(14,19,32,0.18); border: 2px solid rgba(255,255,255,.85)">'
              '</span></div>')
    tip = (f'<div style="position: absolute; left: 16px; right: 16px; bottom: 96px; background: {C["surface"]}; '
           f'border-radius: 24px; padding: 14px; box-shadow: 0 20px 50px rgba(14,19,32,0.35); display: flex; '
           f'flex-direction: column; gap: 14px">{demo}<div style="padding: 0 4px"><b style="font-family: {DISPLAY}; '
           f'font-size: 17px">Rangez vos catégories</b><div style="margin-top: 4px; font-size: 14px; line-height: 20px; '
           f'color: {INK2}">Maintenez une catégorie, puis glissez-la à sa place. Une sous-catégorie aussi.</div></div>'
           f'<div style="height: 54px; border-radius: 18px; background: {C["mint"]}; display: flex; align-items: center; '
           f'justify-content: center; font-size: 16px; font-weight: 600">Compris</div></div>')
    return (screen(card(closed(ALL)))
            + '<div style="position: absolute; inset: 0; background: rgba(14,19,32,0.42)"></div>' + tip)


BOARDS = [
    # (file, title, body, css, row, column)
    ('OrdreA1', 'A1 · Ranger une catégorie : maintenue, elle se soulève ; les autres s’écartent, un cadre en pointillé '
     'montre où elle arrivera (retenue)', a1, '', 0, 0),
    ('OrdreA2', 'A2 · Déplacer une sous-catégorie : posée sur une autre catégorie, celle-ci s’entoure de vert ; sa place '
     'dans Repas reste pâle (retenue)', a2, '', 0, 1),
    ('OrdreA3', 'A3 · Lâchée sur Courses : Courses s’ouvre sur Marché, et « Annuler » pendant 6 secondes '
     '(retenue)', a3, '', 0, 2),
    ('OrdreB1', 'B1 · « Ranger » en haut à droite ; un appui long sur une ligne y mène aussi (non retenue)', b1,
     '', 1, 0),
    ('OrdreB2', 'B2 · Le mode « Ranger » : tout est déplié, une poignée par ligne ; Marché glisse sous Courses '
     '(non retenue)',
     b2, '', 1, 1),
    ('OrdreB3', 'B3 · Lâchée : Marché est sous Courses ; « Terminé » quitte le mode (non retenue)', b3, '', 1, 2),
    ('OrdreC1', 'C1 · Une sous-catégorie glisse dans sa catégorie seulement, les autres pâlissent ; une catégorie '
     'glisse comme en A1. Pour changer de catégorie : « Dans », dans sa fiche (non retenue)', c1, '', 2, 0),
    ('OrdreDans', 'Pour toutes · « Modifier la sous-catégorie » : « Dans » se touche (˅) ; le reste du formulaire '
     'comme aujourd’hui (retenue)', form, '', 3, 0),
    ('OrdreDansFeuille', 'Pour toutes · « Dans » ouvre la feuille des catégories de la saisie, sans les '
     'sous-catégories ; toucher Courses y range Marché (retenue)', sheet, '', 3, 1),
    ('OrdreAstuce', 'A et C · L’astuce à la première visite : Courses se soulève et monte, puis redescend, en boucle '
     '(3,2 s) ; « Compris » (retenue)', hint, HINT_CSS, 3, 2),
]

ROWS = [
    ('ordreA', 'Ordre des catégories · A · sur place : maintenir, glisser ; une sous-catégorie posée sur une autre '
     'catégorie y passe · A retenue (10 décembre 2026)'),
    ('ordreB', 'B · un mode « Ranger » : tout se déplie, une poignée par ligne, « Terminé » pour finir'),
    ('ordreC', 'C · glisser dans sa catégorie seulement ; changer de catégorie par « Dans »'),
    ('ordreTous', 'Pour toutes : « Dans » se touche dans la fiche d’une sous-catégorie ; l’astuce (A et C)'),
]


def main(project):
    for name, title, body, css, _, _ in BOARDS:
        write(project, name, board(title, body(), css))
    for r, note in enumerate(ROWS):
        y = 260 + r * 1376
        place(project, [(n, t, c * 470) for n, t, _, _, row, c in BOARDS if row == r], y=y, note=note)
    # Each title as wide as three boards, the row of one board too.
    path = os.path.join(project, 'canvas.json')
    canvas = json.load(open(path))
    for key, _ in ROWS:
        canvas['notes'][key]['maxW'] = 2 * 470 + W
    json.dump(canvas, open(path, 'w'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    main(sys.argv[1])
