"""Premier lancement qui accompagne (PRODUCT, 30 November 2026): variants of
the accounts step (several accounts, the rate on the spot), of the « Pour
bien démarrer » card on Accueil, and of the end of the first launch.

    python3 tool/boards/lancement.py <canvas project folder> <images folder>

The images folder holds lancement_4.png, the fourth step drawn by
tool/capture_screens_test.dart (780 × 1688), and home.png, the Accueil of
variant DemarrerA rendered at twice its size (see the README of this folder).
"""
import base64
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import C, DISPLAY, ICONS, place, svg, write  # noqa: E402

W, H = 390, 844

ICONS.update({
    'bank': 'M4 10h16M6 10v7M10 10v7M14 10v7M18 10v7M3 20h18M12 4l8 5H4z',
    'coins': 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M14.5 9.3c-.5-.8-1.4-1.3-2.5-1.3-1.4 0-2.5.8-2.5 1.9 0 2.6 5 1.4 5 4.1 0 1.1-1.1 1.9-2.5 1.9-1.1 0-2-.5-2.5-1.3M12 6.5v1.5M12 16v1.5',
    'check': 'M5 12.5l4.5 4.5L19 7.5',
    'x': 'M6 6l12 12M18 6L6 18',
    'hand': 'M3 15h3l4 3h6l4-4-2-1-4 2h-3M6 15V9h3l4 2h3a1.5 1.5 0 0 1 0 3h-4',
    'shield': 'M12 3l7 3v5c0 5-3 8-7 10-4-2-7-5-7-10V6z',
    'target': 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8M12 11.5h.01',
})

ACCENT, INK, INK2, MUTED = C['accent'], C['ink'], C['inkSecondary'], C['inkMuted']


def screen(title, body, bottom='', nav=None, h=H, pad=24, top=32):
    """A board without the kit's spacing: [body] as given, [bottom] pinned
    at the foot (a step's button), and the bottom bar when [nav] is set."""
    from kit import _nav
    foot = (f'<div style="position: absolute; left: {pad}px; right: {pad}px; bottom: 24px; display: flex; '
            f'flex-direction: column; gap: 4px">{bottom}</div>') if bottom else ''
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
<style>body{{margin:0}}</style>
</helmet>
<div style="width: {W}px; height: {h}px; position: relative; overflow: hidden; background: {C["background"]}; color: {INK}; font-family: Inter, sans-serif">
<div style="box-sizing: border-box; padding: {top}px {pad}px 120px; display: flex; flex-direction: column">{body}</div>
{foot}
{_nav(nav) if nav else ''}
</div>
</x-dc>
</body>
</html>
'''


def gap(px):
    return f'<div style="height: {px}px; flex: none"></div>'


def step_head(n, title, text):
    return (f'<span style="font-size: 13px; font-weight: 600; color: {ACCENT}">Étape {n} sur 4</span>'
            f'<b style="font-family: {DISPLAY}; font-size: 28px; line-height: 34px; margin-top: 2px">{title}</b>'
            f'<span style="font-size: 15px; line-height: 22px; color: {INK2}; margin-top: 8px">{text}</span>')


def label(text):
    return f'<span style="font-size: 13px; font-weight: 600; padding: 0 0 8px 4px">{text}</span>'


def chips(chosen):
    cells = ''
    for name, icon in [('Espèces', 'cash'), ('Banque', 'bank'), ('Mobile money', 'phone'), ('Épargne', 'coins')]:
        on = name == chosen
        cells += (f'<span style="height: 44px; border-radius: 14px; background: {INK if on else C["surface"]}; '
                  f'color: {C["surface"] if on else INK}; display: flex; align-items: center; gap: 8px; padding: 0 14px; '
                  f'font-size: 15px; font-weight: 500">{svg(icon, 18)}{name}</span>')
    return f'<div style="display: grid; grid-template-columns: 1fr 1fr; gap: 8px">{cells}</div>'


def dashed(text, icon=None):
    mark = svg(icon, 18, ACCENT, 2.2) if icon else ''
    return (f'<span style="height: 44px; border-radius: 14px; border: 1.5px dashed {C["lineStrong"]}; display: flex; '
            f'align-items: center; justify-content: center; gap: 6px; font-size: 15px; font-weight: 600; '
            f'color: {ACCENT}">{mark}{text}</span>')


def field(text):
    return (f'<span style="height: 52px; border-radius: 16px; background: {C["surface"]}; display: flex; '
            f'align-items: center; padding: 0 16px; font-size: 16px">{text}</span>')


def amount(value, code, focused=False):
    border = f'box-shadow: inset 0 0 0 2px {C["accent"]}' if focused else ''
    return (f'<span style="height: 56px; border-radius: 16px; background: {C["surface"]}; display: flex; '
            f'align-items: center; padding: 0 10px 0 16px; {border}">'
            f'<b style="flex: 1; font-family: {DISPLAY}; font-size: 26px">{value}</b>'
            f'<span style="height: 36px; border-radius: 12px; background: {C["fill"]}; display: flex; align-items: center; '
            f'gap: 4px; padding: 0 10px; font-size: 15px; font-weight: 600">{code}{svg("down", 14)}</span></span>')


def rate(one, value, main):
    """The rate on the spot, as the field of « Taux du franc congolais »."""
    return (f'<span style="height: 56px; border-radius: 16px; background: {C["surface"]}; display: flex; '
            f'align-items: center; padding: 0 10px 0 16px; gap: 6px">'
            f'<span style="font-size: 15px; color: {INK2}">{one} =</span>'
            f'<b style="flex: 1; font-family: {DISPLAY}; font-size: 26px">{value}</b>'
            f'<span style="height: 36px; border-radius: 12px; background: {C["fill"]}; display: flex; align-items: center; '
            f'padding: 0 10px; font-size: 15px; font-weight: 600">{main}</span></span>')


def help_text(text):
    return f'<span style="font-size: 12px; line-height: 17px; color: {INK2}; padding: 6px 4px 0">{text}</span>'


def overdraft():
    return (f'<span style="border-radius: 18px; background: {C["surface"]}; display: flex; align-items: center; '
            f'padding: 12px 16px; gap: 12px"><span style="flex: 1; display: flex; flex-direction: column">'
            f'<span style="font-size: 15px; font-weight: 500">Autoriser le découvert</span>'
            f'<span style="font-size: 12px; color: {INK2}">Le solde peut descendre sous zéro</span></span>'
            f'<span style="width: 46px; height: 28px; border-radius: 14px; background: {C["lineStrong"]}; position: relative">'
            f'<span style="position: absolute; left: 4px; top: 4px; width: 20px; height: 20px; border-radius: 10px; '
            f'background: {C["surface"]}"></span></span></span>')


def button(text, kind='mint'):
    bg = {'mint': C['mint'], 'plain': C['surface']}[kind]
    return (f'<span style="height: 54px; border-radius: 18px; background: {bg}; display: flex; align-items: center; '
            f'justify-content: center; font-size: 16px; font-weight: 600; color: {INK}">{text}</span>')


def tile(icon, tint, ink, size=40):
    return (f'<span style="flex: 0 0 {size}px; width: {size}px; height: {size}px; border-radius: {round(size * 0.32)}px; '
            f'background: {tint}; color: {ink}; display: flex; align-items: center; justify-content: center">'
            f'{svg(icon, round(size * 0.55))}</span>')


def account_row(icon, name, sub, money, note=None):
    extra = f'<span style="font-size: 12px; color: {INK2}">{note}</span>' if note else ''
    return (f'<span style="display: flex; align-items: center; gap: 12px; padding: 12px 14px">'
            f'{tile(icon, C["fill"], INK, 36)}<span style="flex: 1; display: flex; flex-direction: column">'
            f'<span style="font-size: 15px; font-weight: 600">{name}</span>'
            f'<span style="font-size: 12px; color: {INK2}">{sub}</span></span>'
            f'<span style="display: flex; flex-direction: column; align-items: flex-end">'
            f'<b style="font-family: {DISPLAY}; font-size: 16px">{money}</b>{extra}</span>'
            f'<span style="color: {MUTED}; margin-right: -4px">{svg("caret", 16)}</span></span>')


def white(*rows, divided=True):
    sep = f'<span style="height: 1px; background: {C["track"]}; margin: 0 14px"></span>' if divided else ''
    return (f'<div style="border-radius: 18px; background: {C["surface"]}; display: flex; flex-direction: column">'
            + sep.join(rows) + '</div>')


def group_title(text):
    return f'<span style="font-size: 13px; font-weight: 600; color: {INK2}; padding: 0 4px 8px">{text}</span>'


RATE_HELP = 'Pour compter M-Pesa dans vos totaux en francs. Facultatif : vous pourrez le donner plus tard.'


# -- The accounts step --------------------------------------------------------

def comptes_a():
    """The account made folds into a line above; a new form opens under it."""
    body = (step_head(3, 'Vos comptes', 'Chaque endroit où vous gardez de l’argent : espèces, mobile money, banque.')
            + gap(20) + white(account_row('cash', 'Poche', 'Espèces · CDF', '150 000 FC'))
            + gap(24) + group_title('Compte 2') + label('Type')
            + chips('Mobile money') + gap(8) + dashed('Créer un autre type')
            + gap(16) + label('Nom du compte') + field('M-Pesa')
            + gap(16) + label('Solde de départ') + amount('120', 'USD')
            + gap(16) + label('Taux du dollar') + rate('1 $', '2 850', 'FC') + help_text(RATE_HELP)
            + gap(16) + overdraft() + gap(16) + dashed('Ajouter un autre compte', 'plus'))
    return screen('Comptes · A', body, button('Continuer'), h=1010)


def comptes_b():
    """The first account as today; the others in a list, each made in its own
    page."""
    body = (step_head(3, 'Votre premier compte', 'Commencez par celui que vous utilisez le plus.')
            + gap(20) + label('Type') + chips('Espèces') + gap(8) + dashed('Créer un autre type')
            + gap(16) + label('Nom du compte') + field('Poche')
            + gap(16) + label('Solde de départ') + amount('150 000', 'CDF')
            + help_text('Franc congolais. Touchez CDF pour changer de devise.')
            + gap(16) + overdraft()
            + gap(24) + group_title('Autres comptes')
            + white(account_row('phone', 'M-Pesa', 'Mobile money · USD', '120 $', '1 $ = 2 850 FC'))
            + gap(12) + dashed('Ajouter un autre compte', 'plus'))
    return screen('Comptes · B', body, button('Continuer'), h=900)


def comptes_b_page():
    """« Ajouter un autre compte » in B: the page of a new account, with the
    rate under the balance."""
    head = (f'<div style="display: flex; align-items: center; height: 44px; margin: 0 -8px 12px">'
            f'<span style="font-size: 15px; font-weight: 600; color: {INK2}; width: 80px">Annuler</span>'
            f'<b style="flex: 1; text-align: center; font-size: 17px">Nouveau compte</b><span style="width: 80px"></span></div>')
    body = (head + label('Type') + chips('Mobile money') + gap(8) + dashed('Créer un autre type')
            + gap(16) + label('Nom du compte') + field('M-Pesa')
            + gap(16) + label('Solde de départ') + amount('120', 'USD')
            + help_text('Dollar américain. Touchez USD pour changer de devise.')
            + gap(16) + label('Taux du dollar') + rate('1 $', '2 850', 'FC') + help_text(RATE_HELP)
            + gap(16) + overdraft())
    return screen('Comptes · B, nouveau compte', body, button('Ajouter le compte'), h=H, pad=16, top=12)


# -- « Pour bien démarrer » on Accueil ---------------------------------------

def home(card):
    """A new app's Accueil: two accounts, nothing spent yet, and [card]."""
    head = (f'<b style="font-family: {DISPLAY}; font-size: 24px">Aujourd’hui</b>'
            f'<span style="font-size: 13px; color: {INK2}; margin-top: 2px">Lundi 30 novembre</span>')
    available = (f'<div style="border-radius: 20px; background: {C["mint"]}; padding: 16px; display: flex; align-items: center; '
                 f'margin-top: 14px"><span style="flex: 1; display: flex; flex-direction: column">'
                 f'<span style="font-size: 13px; font-weight: 500">Disponible</span>'
                 f'<b style="font-family: {DISPLAY}; font-size: 34px; line-height: 42px">492 000 FC</b>'
                 f'<span style="font-size: 13px">à dépenser librement</span></span>{svg("caret", 20)}</div>'
                 f'<div style="border-radius: 14px; background: {C["accentTint"]}; margin-top: 6px; padding: 10px 14px; '
                 f'display: flex; font-size: 13px; color: {C["accentStripInk"]}"><span style="flex: 1">Total <b>492 000 FC</b></span>'
                 f'<b>+ Créer un projet ›</b></div>')
    month = (f'<div style="border-radius: 18px; background: {C["surface"]}; padding: 14px 16px; margin-top: 12px; '
             f'display: flex; flex-direction: column; gap: 6px"><span style="font-size: 14px"><b>Novembre</b>'
             f'<span style="color: {INK2}"> · ce mois-ci</span></span>'
             f'<b style="font-family: {DISPLAY}; font-size: 22px">0 FC <span style="font-family: Inter; font-size: 13px; '
             f'font-weight: 500; color: {INK2}">restants</span></b>'
             f'<span style="display: block; height: 8px; border-radius: 4px; background: {C["track"]}"></span></div>')
    return head + available + card + month


def check(done):
    if done:
        return (f'<span style="flex: 0 0 24px; width: 24px; height: 24px; border-radius: 12px; background: {ACCENT}; color: {C["surface"]}; '
                f'display: flex; align-items: center; justify-content: center">{svg("check", 15, C["surface"], 2.6)}</span>')
    return (f'<span style="flex: 0 0 24px; width: 24px; height: 24px; border-radius: 12px; '
            f'box-shadow: inset 0 0 0 1.8px {C["lineStrong"]}"></span>')


STEPS = [
    ('receipt', 'Noter une première dépense', 'Le + en bas de l’écran', True),
    ('calendar', 'Régler le début du mois', 'Si votre salaire tombe le 25, votre mois peut commencer le 25', False),
    ('arrows', 'Noter une dette ou une créance', 'Ce que vous devez, ce qu’on vous doit', False),
    ('target', 'Créer un premier budget', 'Un plafond pour une catégorie', False),
    ('shield', 'Sauvegarder chaque semaine', 'Une copie de vos données, dans le dossier de votre choix', False),
]


def demarrer_a():
    """The whole list, each step ticking itself once done."""
    rows = ''
    for i, (_, name, help_line, done) in enumerate(STEPS):
        sep = f'border-top: 1px solid {C["track"]};' if i else ''
        tail = '' if done else f'<span style="color: {MUTED}">{svg("caret", 16)}</span>'
        rows += (f'<span style="display: flex; align-items: center; gap: 12px; padding: 11px 0; {sep}">{check(done)}'
                 f'<span style="flex: 1; display: flex; flex-direction: column">'
                 f'<span style="font-size: 15px; font-weight: 500; color: {INK2 if done else INK}">{name}</span>'
                 + ('' if done else f'<span style="font-size: 12px; line-height: 16px; color: {INK2}">{help_line}</span>')
                 + f'</span>{tail}</span>')
    card = (f'<div style="border-radius: 18px; background: {C["surface"]}; padding: 14px 16px 6px; margin-top: 12px">'
            f'<div style="display: flex; align-items: baseline"><b style="flex: 1; font-family: {DISPLAY}; font-size: 17px">'
            f'Pour bien démarrer</b><span style="font-size: 13px; color: {INK2}">1 sur 5</span></div>'
            f'<span style="display: block; height: 6px; border-radius: 3px; background: {C["track"]}; margin: 10px 0 4px">'
            f'<span style="display: block; width: 20%; height: 6px; border-radius: 3px; background: {ACCENT}"></span></span>'
            f'{rows}<span style="display: block; text-align: center; font-size: 14px; font-weight: 600; color: {INK2}; '
            f'padding: 8px 0 6px">Masquer</span></div>')
    return screen('Pour bien démarrer · A', home(card), nav='Accueil', pad=16, top=20)


def demarrer_b():
    """One step at a time: the next one, with its button."""
    dots = ''.join(f'<span style="width: {16 if i == 1 else 6}px; height: 6px; border-radius: 3px; '
                   f'background: {ACCENT if i <= 1 else C["track"]}"></span>' for i in range(5))
    card = (f'<div style="border-radius: 18px; background: {C["surface"]}; padding: 14px 16px 16px; margin-top: 12px; '
            f'display: flex; flex-direction: column; gap: 12px">'
            f'<div style="display: flex; align-items: center; gap: 8px"><span style="flex: 1; font-size: 13px; font-weight: 600; '
            f'color: {INK2}">Pour bien démarrer · 2 sur 5</span><span style="display: flex; gap: 4px">{dots}</span>'
            f'<span style="color: {MUTED}; margin-left: 6px">{svg("x", 18)}</span></div>'
            f'<div style="display: flex; gap: 12px; align-items: flex-start">{tile("calendar", C["accentTint"], ACCENT, 44)}'
            f'<span style="display: flex; flex-direction: column; gap: 2px"><b style="font-size: 16px">Régler le début du mois</b>'
            f'<span style="font-size: 13px; line-height: 18px; color: {INK2}">Si votre salaire tombe le 25, votre mois peut '
            f'commencer le 25 : vos budgets et vos totaux suivront.</span></span></div>'
            f'<div style="display: flex; gap: 8px"><span style="flex: 1; height: 44px; border-radius: 14px; background: {C["mint"]}; '
            f'display: flex; align-items: center; justify-content: center; font-size: 15px; font-weight: 600">Régler</span>'
            f'<span style="flex: 1; height: 44px; border-radius: 14px; background: {C["fill"]}; display: flex; '
            f'align-items: center; justify-content: center; font-size: 15px; font-weight: 600">Plus tard</span></div></div>')
    return screen('Pour bien démarrer · B', home(card), nav='Accueil', pad=16, top=20)


def demarrer_c():
    """The steps as small cards side by side, the first ones done."""
    cells = ''
    for icon, name, _, done in STEPS:
        short = {'Noter une première dépense': 'Une première dépense', 'Régler le début du mois': 'Le début du mois',
                 'Noter une dette ou une créance': 'Une dette ou une créance', 'Créer un premier budget': 'Un premier budget',
                 'Sauvegarder chaque semaine': 'Sauvegarder chaque semaine'}[name]
        action = 'Fait' if done else {'receipt': 'Noter', 'calendar': 'Régler', 'arrows': 'Noter', 'target': 'Créer',
                                       'shield': 'Allumer'}[icon]
        top = check(True) if done else tile(icon, C['accentTint'], ACCENT, 32)
        cells += (f'<span style="flex: 0 0 132px; height: 128px; box-sizing: border-box; border-radius: 18px; '
                  f'background: {C["surface"]}; padding: 12px; display: flex; flex-direction: column; gap: 8px">{top}'
                  f'<span style="flex: 1; font-size: 14px; font-weight: 600; line-height: 18px; '
                  f'color: {INK2 if done else INK}">{short}</span>'
                  f'<span style="font-size: 13px; font-weight: 600; color: {ACCENT}">{action}{"" if done else " ›"}</span></span>')
    card = (f'<div style="margin-top: 16px; display: flex; flex-direction: column; gap: 8px">'
            f'<div style="display: flex; align-items: center; padding: 0 4px"><span style="flex: 1; font-size: 13px; '
            f'font-weight: 600; color: {INK2}">Pour bien démarrer · 1 sur 5</span>'
            f'<span style="font-size: 13px; font-weight: 600; color: {INK2}">Masquer</span></div>'
            f'<div style="display: flex; gap: 8px; margin-right: -16px; overflow: hidden">{cells}</div></div>')
    return screen('Pour bien démarrer · C', home(card), nav='Accueil', pad=16, top=20)


# -- The end of the first launch ----------------------------------------------

BOX = 281.6 * W / 411.43  # the start screen's logo box, as in demarrage.py
CX, CY = W / 2, H / 2
BANDS = [(0, 92), (92, 250), (250, 640), (640, 760), (760, H)]
LOOP = 5.0

# The logo's geometry (lib/ui/brand/kibuo_mark.dart), in its 96 units.
COIN_R, COIN_Y, SLOT_TOP = 10.0, 27.0, 35.0

#: How the coin goes into the slot, which is narrower than the coin with its
#: edge. « etiree »: it narrows and lengthens as it falls (the owner, 30
#: November 2026: it ends up an ellipse); « ouverte »: it keeps its shape
#: and size, and the slot opens to let it in, then closes; « rapetisse »: it
#: stays round and shrinks as it sinks.
WAYS = ('etiree', 'ouverte', 'rapetisse')


def data(path):
    """A PNG as a data URL."""
    return 'data:image/png;base64,' + base64.b64encode(open(path, 'rb').read()).decode()


def fall(t):
    """How far into its fall the coin is, 0 to 1."""
    return min(max((t - 1.55) / .30, 0.0), 1.0)


def smooth(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


def coin_y(t):
    """The coin's centre, t seconds into the loop: at rest as in the logo,
    it lifts 7 units, then falls 29 as under gravity, deep enough that its
    edge is gone into the slot too (the owner, 30 November 2026: the coin
    must really go into the piggy bank)."""
    if t <= 1.30:
        return COIN_Y
    if t <= 1.55:
        x = (t - 1.30) / .25
        return COIN_Y - 7 * (1 - (1 - x) ** 3)
    if t <= 1.85:
        return COIN_Y - 7 + 29 * fall(t) ** 2
    return COIN_Y + 22


def coin_scale(t, way):
    """The coin's width and height scale at t."""
    x = fall(t)
    if way == 'etiree':
        return 1 - .5 * x, 1 + .2 * x
    if way == 'rapetisse':
        return 1 - .45 * x, 1 - .45 * x
    return 1.0, 1.0


def slot_open(t, way):
    """How far each end of the slot moves out (« ouverte »): fully open
    before the coin meets it, closed again once it is in."""
    if way != 'ouverte' or t <= 1.64 or t >= 1.90:
        return 0.0
    if t <= 1.72:
        return 3.5 * (1 - (1 - (t - 1.64) / .08) ** 3)
    if t <= 1.80:
        return 3.5
    return 3.5 * (1 - smooth((t - 1.80) / .10))


def chord(t, way):
    """The coin's width along the top of the slot, where the app draws its
    edge (KibuoMarkPainter, « the coin's edge along the slot »): the slot's
    lip follows the coin, which goes in under it."""
    sx, sy = coin_scale(t, way)
    dy = SLOT_TOP - coin_y(t)
    if abs(dy) >= COIN_R * sy:
        return 0.0
    return 2 * COIN_R * sx * math.sqrt(1 - (dy / (COIN_R * sy)) ** 2)


def lip_width(t, way):
    """The coin's edge along the slot, as the logo draws it at rest: it
    goes as the coin lifts, and is not drawn while the coin goes in, where
    the slot's own top is the coin's edge (the owner, 30 November 2026: the
    lip made « comme une ligne supplémentaire » at the slot)."""
    return chord(t, way) if t < 1.55 else 0.0


def lip_thickness(t, way):
    """The lip is as thick as the coin's edge, which shrinks with the
    shrinking coin: its square ends then stay hidden in the edge."""
    return coin_scale(t, way)[1] if way == 'rapetisse' else 1.0


def lip_hidden(way):
    """Whether the lip's square ends always fall within the coin's edge,
    never on its yellow face nor past its outline."""
    t = 1.30
    while t <= 1.90:
        sx, sy = coin_scale(t, way)
        ex, ey = (1.25, 1.25) if way == 'etiree' else (1.25 * sx, 1.25 * sy)
        half, cy = lip_width(t, way) / 2, coin_y(t)
        if half > 0:
            # The lip's top, where its ends are most exposed.
            dy = SLOT_TOP - 1.25 * lip_thickness(t, way) - cy
            def reach(rx, ry):
                return rx * math.sqrt(1 - (dy / ry) ** 2) if abs(dy) < ry else 0.0
            inner = reach(COIN_R * sx - ex, COIN_R * sy - ey)
            outer = reach(COIN_R * sx + ex, COIN_R * sy + ey)
            if not inner - 1e-6 <= half <= outer + 1e-6:
                return False
        t += .002
    return True


def overhang(way):
    """How far the coin, edge included, reaches past the slot's flat top
    where it meets the slot (y 35 to 36, under the slot's top), at worst:
    below zero, it never touches the round corners."""
    worst, t = -9.0, 1.30
    while t <= 1.90:
        sx, sy = coin_scale(t, way)
        # The stretched coin's edge keeps its width; the shrinking one's
        # shrinks with it.
        ex, ey = (1.25, 1.25) if way == 'etiree' else (1.25 * sx, 1.25 * sy)
        cy, rx, ry = coin_y(t), COIN_R * sx + ex, COIN_R * sy + ey
        flat = 8.5 + slot_open(t, way)
        for k in range(11):
            dy = SLOT_TOP + k / 10 - cy
            if abs(dy) < ry:
                worst = max(worst, rx * math.sqrt(1 - (dy / ry) ** 2) - flat)
        t += .002
    return worst


def squash(t):
    """The piggy bank takes the coin: 3 % wider and 4 % lower from its base,
    then round again, as at the start."""
    if t <= 1.80 or t >= 2.08:
        return 0.0
    if t <= 1.92:
        return smooth((t - 1.80) / .12)
    return 1 - smooth((t - 1.92) / .16)


def keyframes(name, value, start=1.25, end=2.15, step=.025):
    """A keyframe every [step] seconds of the loop from [start] to [end],
    from [value] (a CSS transform), held before and after."""
    times = [0.0] + [start + k * step for k in range(round((end - start) / step) + 1)] + [LOOP]
    return f'@keyframes {name}{{' + ''.join(f'{100 * t / LOOP:.2f}%{{transform:{value(t)}}}' for t in times) + '}'


def mark_svg(way, t=None, size=BOX, view='0 0 96 96', style=None):
    """The logo, animated (t None) or still at t seconds. The slot is drawn
    in three overlapping pieces, so that its ends can move out while it
    keeps its round ends (« ouverte »)."""
    ink, coin, mint = C['ink'], C['coin'], C['mint']
    if t is None:
        body, move, lip = 'class="body loop"', 'class="coin loop"', 'class="lip loop"'
        left, right, middle = 'class="capl loop"', 'class="capr loop"', 'class="mid loop"'
    else:
        s, (sx, sy), w = squash(t), coin_scale(t, way), slot_open(t, way)
        body = f'transform="translate(48 73) scale({1 + .03 * s:.4f} {1 - .04 * s:.4f}) translate(-48 -73)"'
        move = (f'transform="translate(0 {coin_y(t) - COIN_Y:.3f}) translate(48 {COIN_Y:g}) '
                f'scale({sx:.4f} {sy:.4f}) translate(-48 -{COIN_Y:g})"')
        lip = (f'transform="translate(48 {SLOT_TOP:g}) scale({lip_width(t, way) / 20:.4f} {lip_thickness(t, way):.4f}) '
               f'translate(-48 -{SLOT_TOP:g})"')
        left, right = f'transform="translate({-w:.3f} 0)"', f'transform="translate({w:.3f} 0)"'
        middle = f'transform="translate(48 0) scale({(17 + 2 * w) / 17:.4f} 1) translate(-48 0)"'
    if way == 'etiree':
        # The stretched coin's strokes keep their width: given in pixels.
        unit = size / float(view.split()[2])
        edge = f'stroke-width="{2.5 * unit:.2f}" vector-effect="non-scaling-stroke"'
        dash = f'stroke-width="{1.8 * unit:.2f}" vector-effect="non-scaling-stroke"'
    else:
        edge, dash = 'stroke-width="2.5"', 'stroke-width="1.8"'
    place_at = style or (f'position: absolute; left: {CX - BOX / 2:.1f}px; top: {CY - BOX / 2:.1f}px; overflow: visible')
    clip = f'slot{way}{"" if t is None else str(round(t * 1000))}'
    return (f'<svg viewBox="{view}" width="{size:.1f}" height="{size:.1f}" style="{place_at}">'
            f'<circle {body} cx="48" cy="48" r="25" fill="{mint}"/>'
            # One unit under the slot's top, which covers it: no seam.
            f'<clipPath id="{clip}"><rect x="0" y="0" width="96" height="{SLOT_TOP + 1:g}"/></clipPath>'
            f'<g clip-path="url(#{clip})"><g {move}>'
            f'<circle cx="48" cy="{COIN_Y:g}" r="{COIN_R:g}" fill="{coin}"/>'
            f'<circle cx="48" cy="{COIN_Y:g}" r="{COIN_R:g}" fill="none" stroke="{ink}" {edge}/>'
            f'<line x1="45" y1="{COIN_Y + 1.5:g}" x2="51" y2="{COIN_Y + 1.5:g}" stroke="{ink}" stroke-opacity=".45" '
            f'{dash} stroke-linecap="round"/></g>'
            f'<rect {lip} x="38" y="{SLOT_TOP - 1.25:g}" width="20" height="2.5" fill="{ink}"/></g>'
            f'<rect {left} x="37" y="{SLOT_TOP:g}" width="7" height="5" rx="2.5" fill="{ink}"/>'
            f'<rect {right} x="52" y="{SLOT_TOP:g}" width="7" height="5" rx="2.5" fill="{ink}"/>'
            f'<rect {middle} x="39.5" y="{SLOT_TOP:g}" width="17" height="5" fill="{ink}"/></svg>')


def fin(title, step4, home_png, way, words=None):
    """Step 4, « Commencer » touched: its content goes, the coin lifts and
    drops into the piggy bank, which takes it, then Accueil's blocks rise
    (transition A). 5 s, looping."""
    bands = ''.join(
        f'<div class="home rise loop" style="position: absolute; left: 0; top: {t}px; width: {W}px; height: {b - t}px; '
        f'background-position: 0 -{t}px; animation-delay: {i * 80}ms"></div>' for i, (t, b) in enumerate(BANDS))
    line = (f'<b class="words loop" style="position: absolute; left: 0; right: 0; top: {CY + 92:.0f}px; text-align: center; '
            f'font-family: {DISPLAY}; font-size: 22px; color: {INK}">{words}</b>') if words else ''
    moving = 'animation-timing-function:linear;transform-box:view-box'
    css = (f'.home{{background-image:url({home_png});background-size:{W}px {H}px;background-repeat:no-repeat}}'
           '.loop{animation-duration:5s;animation-iteration-count:infinite;animation-fill-mode:both}'
           '@keyframes step{0%,16%{opacity:1}22%,94%{opacity:0}100%{opacity:1}}.step{animation-name:step}'
           '@keyframes mark{0%,18%{opacity:0;transform:scale(.96)}24%,52%{opacity:1;transform:scale(1)}'
           '58%,100%{opacity:0;transform:scale(.94)}}.mark{animation-name:mark}'
           + keyframes('coin', lambda t: f'translate(0px,{coin_y(t) - COIN_Y:.3f}px) '
                                         f'scale({coin_scale(t, way)[0]:.4f},{coin_scale(t, way)[1]:.4f})')
           + f'.coin{{animation-name:coin;{moving};transform-origin:48px 27px}}'
           + keyframes('lip', lambda t: f'scale({lip_width(t, way) / 20:.4f},{lip_thickness(t, way):.4f})')
           + f'.lip{{animation-name:lip;{moving};transform-origin:48px 35px}}'
           + keyframes('capl', lambda t: f'translateX({-slot_open(t, way):.3f}px)')
           + f'.capl{{animation-name:capl;{moving}}}'
           + keyframes('capr', lambda t: f'translateX({slot_open(t, way):.3f}px)')
           + f'.capr{{animation-name:capr;{moving}}}'
           + keyframes('mid', lambda t: f'scaleX({(17 + 2 * slot_open(t, way)) / 17:.4f})')
           + f'.mid{{animation-name:mid;{moving};transform-origin:48px 35px}}'
           + keyframes('body', lambda t: f'scale({1 + .03 * squash(t):.4f},{1 - .04 * squash(t):.4f})')
           + f'.body{{animation-name:body;{moving};transform-origin:48px 73px}}'
           '@keyframes words{0%,41%{opacity:0;transform:translateY(6px)}46%,52%{opacity:1;transform:translateY(0)}'
           '58%,100%{opacity:0}}.words{animation-name:words}'
           '@keyframes rise{0%,55%{opacity:0;transform:translateY(18px)}62%,92%{opacity:1;transform:translateY(0)}'
           '97%,100%{opacity:0}}.rise{animation-name:rise;animation-timing-function:cubic-bezier(.2,.8,.2,1)}')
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
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@700&amp;display=swap">
<style>body{{margin:0}}{css}</style>
</helmet>
<div style="width: {W}px; height: {H}px; position: relative; overflow: hidden; background: {C["background"]}">
<img class="step loop" src="{step4}" style="position: absolute; left: 0; top: 0; width: {W}px; height: {H}px">
<div class="mark loop" style="position: absolute; inset: 0; transform-origin: {CX}px {CY}px">{mark_svg(way)}</div>
{line}
{bands}
</div>
</x-dc>
</body>
</html>
'''


FRAMES = {
    'etiree': [(1.30, 'au repos, comme le logo'), (1.47, 'elle se soulève'), (1.64, 'elle tombe et s’affine'),
               (1.71, 'elle touche la fente'), (1.76, 'elle entre sous son bord'), (1.81, 'presque dedans'),
               (1.90, 'dedans : la tirelire s’aplatit'), (2.08, 'ronde à nouveau')],
    'ouverte': [(1.30, 'au repos, comme le logo'), (1.47, 'elle se soulève'), (1.66, 'elle tombe ; la fente s’ouvre'),
                (1.71, 'elle touche la fente'), (1.76, 'elle entre, ronde et de sa taille'), (1.81, 'presque dedans'),
                (1.90, 'la fente se referme ; la tirelire s’aplatit'), (2.08, 'comme le logo')],
    'rapetisse': [(1.30, 'au repos, comme le logo'), (1.47, 'elle se soulève'), (1.64, 'elle tombe et rapetisse'),
                  (1.71, 'elle touche la fente'), (1.75, 'elle entre, ronde'), (1.79, 'presque dedans'),
                  (1.90, 'dedans : la tirelire s’aplatit'), (2.08, 'ronde à nouveau')],
}
FRAME_W, STRIP_H = 150, 270


def chute(way, title):
    """The coin's fall, frame by frame, the top of the piggy bank enlarged."""
    cells = ''.join(
        f'<div style="width: {FRAME_W}px; display: flex; flex-direction: column; align-items: center; gap: 8px">'
        f'<div style="flex: none; width: {FRAME_W}px; height: {FRAME_W}px; border-radius: 18px; background: {C["background"]}; '
        f'overflow: hidden">{mark_svg(way, t, FRAME_W, "22 2 52 52", "display: block")}</div>'
        f'<span style="font-size: 13px; font-weight: 600">{t - 1.30:.2f} s</span>'
        f'<span style="font-size: 12px; line-height: 16px; color: {INK2}; text-align: center">{what}</span></div>'
        for t, what in FRAMES[way])
    width = len(FRAMES[way]) * (FRAME_W + 12) + 28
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
<div style="width: {width}px; height: {STRIP_H}px; box-sizing: border-box; padding: 20px; display: flex; gap: 12px; background: {C["surface"]}; color: {INK}; font-family: Inter, sans-serif">{cells}</div>
</x-dc>
</body>
</html>
''', width


BOARDS = [
    ('LancementComptesA', 'A · le compte fait se range en ligne au-dessus, un nouveau formulaire s’ouvre dessous ; '
                          'le taux sous le solde quand la devise n’est pas la principale (non retenue)', 0),
    ('LancementComptesB', 'B · le premier compte comme aujourd’hui ; les autres en lignes, chacun fait dans sa page '
                          '(retenue)', 470),
    ('LancementComptesBPage', 'B · « Ajouter un autre compte » : la page du nouveau compte, le taux sous le solde '
                              '(retenue)', 900),
    ('DemarrerA', 'A · toute la liste, chaque pas se coche seul ; « Masquer » en bas (retenue)', 0),
    ('DemarrerB', 'B · un pas à la fois, avec son bouton ; « Plus tard » passe au suivant, ✕ masque (non retenue)', 470),
    ('DemarrerC', 'C · les pas en petites cartes côte à côte, qui défilent (non retenue)', 940),
    ('LancementFinA', 'A · la pièce tombe dans la tirelire, puis les blocs de l’accueil montent (non retenue)', 0),
    ('LancementFinB', 'B · avec « Tout est prêt » quand la pièce est tombée (retenue) ; chute étirée : la pièce finit '
                      'en ellipse (écartée, remplacée par C1)', 470),
    ('LancementFinB1', 'C1 · la pièce garde sa forme et sa taille ; la fente s’ouvre pour la laisser entrer, '
                       'puis se referme (retenue)', 0),
    ('LancementFinB2', 'C2 · la pièce reste ronde et rapetisse en s’enfonçant (non retenue)', 470),
]

if __name__ == '__main__':
    project, folder = sys.argv[1], sys.argv[2]
    step4 = data(os.path.join(folder, 'lancement_4.png'))
    home_png = data(os.path.join(folder, 'home.png'))
    for way in WAYS:
        assert overhang(way) <= -.5, f'{way}: the coin would overhang the slot’s round corners'
        assert lip_hidden(way), f'{way}: the lip’s ends would show'
    strips = {name: chute(way, title) for name, way, title in [
        ('LancementChute', 'etiree', 'La chute étirée, image par image'),
        ('LancementChuteC1', 'ouverte', 'C1 · la fente s’ouvre, image par image'),
        ('LancementChuteC2', 'rapetisse', 'C2 · la pièce rapetisse, image par image')]}
    html = {
        'LancementComptesA': comptes_a(), 'LancementComptesB': comptes_b(), 'LancementComptesBPage': comptes_b_page(),
        'DemarrerA': demarrer_a(), 'DemarrerB': demarrer_b(), 'DemarrerC': demarrer_c(),
        'LancementFinA': fin('Fin du premier lancement · A', step4, home_png, 'etiree'),
        'LancementFinB': fin('Fin du premier lancement · B', step4, home_png, 'etiree', 'Tout est prêt'),
        'LancementFinB1': fin('Fin du premier lancement · C1', step4, home_png, 'ouverte', 'Tout est prêt'),
        'LancementFinB2': fin('Fin du premier lancement · C2', step4, home_png, 'rapetisse', 'Tout est prêt'),
        **{name: page for name, (page, _) in strips.items()},
    }
    for name, page in html.items():
        write(project, name, page)
    if os.path.exists(os.path.join(project, 'canvas.json')):
        # The two long accounts boards show the whole step, scrolled.
        heights = {'LancementComptesA': 1010, 'LancementComptesB': 900}
        rows = [(BOARDS[0:3], 20000, ('titreLancementComptes',
                                       'Premier lancement · plusieurs comptes et leur taux (étape 3) · B retenue')),
                (BOARDS[3:6], 21600, ('titreDemarrer',
                                       'Accueil · « Pour bien démarrer », la carte des premiers pas · A retenue')),
                (BOARDS[6:8], 22900, ('titreLancementFin',
                                       'Premier lancement · la fin, à « Commencer » · B retenue '
                                       '(animées, en boucle toutes les 5 s)')),
                (BOARDS[8:10], 24100, ('titreLancementChute',
                                        'Premier lancement · la chute, la pièce toujours ronde : '
                                        'C1 la fente s’ouvre, C2 la pièce rapetisse · C1 retenue'))]
        for boards, y, note in rows:
            place(project, boards, y=y, note=note)
            for name, title, x in boards:
                if name in heights:
                    place(project, [(name, title, x)], y=y, h=heights[name])
        for name, title, x, y in [
                ('LancementChute', 'Chute étirée, image par image : la pièce finit en ellipse (écartée)', 940, 22900),
                ('LancementChuteC1', 'C1 · la fente s’ouvre, image par image (retenue)', 940, 24100),
                ('LancementChuteC2', 'C2 · la pièce rapetisse, image par image (non retenue)', 940, 24500)]:
            place(project, [(name, title, x)], y=y, w=strips[name][1], h=STRIP_H)
