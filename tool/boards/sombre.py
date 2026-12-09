"""The dark theme's palettes (PRODUCT: Thème sombre, 29 November 2026):
Accueil and the « Ajouter » sheet with its veil, drawn after the app of 29
November, in the light palette to compare and in three dark ones (A Nuit,
B Graphite, C Nuit profonde); then the logo's tints, each on the light
background and on the night one.

    python3 tool/boards/sombre.py <canvas project folder>

A palette names a colour for each role the boards use; the light one comes
from the app's tokens (lib/ui/theme/kibuo_colors.dart), so the dark ones
read as « this light colour, in the dark ».
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import C, DISPLAY, place, write  # noqa: E402

W, H = 390, 875

LIGHT = {
    'name': 'Clair', 'background': C['background'], 'surface': C['surface'], 'bar': C['surface'],
    'barEdge': C['track'], 'ink': C['ink'], 'ink2': C['inkSecondary'], 'muted': C['inkMuted'],
    'line': C['track'], 'track': C['track'], 'spent': '#8E97AB', 'fill': C['fill'], 'mint': C['mint'],
    'onMint': C['ink'], 'accent': C['accent'], 'accentTint': C['accentTint'],
    'accentTintStrong': C['accentTintStrong'], 'stripInk': C['accentStripInk'], 'debtInk': C['debtInk'],
    'debtTint': C['debtTint'], 'danger': C['danger'], 'projectInk': C['projectInk'],
    'projectTint': C['projectTint'], 'coin': C['coin'], 'scrim': 'rgba(14,19,32,.42)',
    'shadow': 'rgba(14,19,32,.16)', 'tileOnMint': C['surface'], 'status': C['ink'],
}

# A · Nuit: the palette noted in docs/backlog/theme-sombre.md, blue night
# like the logo's background.
NUIT = dict(LIGHT, **{
    'name': 'Nuit', 'background': '#0E1320', 'surface': '#181F31', 'bar': '#232C43', 'barEdge': '#2B3550',
    'ink': '#EEF1F7', 'ink2': '#A4AEC2', 'muted': '#7C869B', 'line': '#26304A', 'track': '#2B3550',
    'spent': '#6E7A95', 'fill': '#232C43', 'accent': '#5EEAB5', 'accentTint': '#15302A',
    'accentTintStrong': '#1A3D33', 'stripInk': '#9BF2CF', 'debtInk': '#F5B58A', 'debtTint': '#3A2A22',
    'danger': '#FFB4A2', 'projectInk': '#A9C0EE', 'projectTint': '#22304D', 'scrim': 'rgba(0,0,0,.55)',
    'shadow': 'rgba(0,0,0,.45)', 'tileOnMint': '#0E1320', 'status': '#EEF1F7',
})

# B · Graphite: a neutral grey, as Android's own dark screens.
GRAPHITE = dict(NUIT, **{
    'name': 'Graphite', 'background': '#121212', 'surface': '#1E1E1E', 'bar': '#2A2A2A', 'barEdge': '#333333',
    'ink': '#EDEDED', 'ink2': '#ABABAB', 'muted': '#7F7F7F', 'line': '#2E2E2E', 'track': '#333333',
    'spent': '#777777', 'fill': '#2A2A2A', 'accentTint': '#17302A', 'accentTintStrong': '#1C3B32',
    'debtTint': '#3A2B24', 'projectTint': '#262E3D', 'tileOnMint': '#121212',
})

# C · Nuit profonde: almost black, kind to OLED screens' batteries.
PROFONDE = dict(NUIT, **{
    'name': 'Nuit profonde', 'background': '#05070D', 'surface': '#0F131C', 'bar': '#161B27',
    'barEdge': '#1E2433', 'ink': '#F2F4F8', 'ink2': '#9AA3B5', 'muted': '#6F788B', 'line': '#1C2230',
    'track': '#1E2433', 'spent': '#5D6880', 'fill': '#161B27', 'accentTint': '#0F2620',
    'accentTintStrong': '#13322A', 'debtTint': '#2E2018', 'projectTint': '#18223A', 'tileOnMint': '#05070D',
})

ICON = {
    'caret': 'M9 6l6 6-6 6', 'close': 'M6 6l12 12M18 6L6 18', 'calendar': 'M5 6h14v14H5zM5 10h14M9 4v4M15 4v4',
    'home': 'M4 11l8-7 8 7v9H4z', 'list': 'M5 7h14M5 12h14M5 17h14', 'chart': 'M5 20V10M10 20V5M15 20v-8M20 20H4',
    'grid': 'M5 5h5v5H5zM14 5h5v5h-5zM5 14h5v5H5zM14 14h5v5h-5z', 'plus': 'M12 5v14M5 12h14',
    'down': 'M12 5v14M6 13l6 6 6-6', 'up': 'M12 19V5M6 11l6-6 6 6', 'swap': 'M7 8h12l-3-3M17 16H5l3 3',
    'hand': 'M3 15h4l3 2h5a2 2 0 0 0 0-4h-3M7 15V11h3l4 2M15 6a2 2 0 1 0 4 0 2 2 0 1 0-4 0',
    'target': 'M12 3a9 9 0 1 0 9 9M12 7a5 5 0 1 0 5 5M12 11a1 1 0 1 0 1 1M13 11l6-6M16 5h3v3',
}


def svg(name, size, color, width=1.9, fill='none'):
    return (f'<svg viewBox="0 0 24 24" width="{size}" height="{size}" fill="{fill}" stroke="{color}" '
            f'stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"><path d="{ICON[name]}"/></svg>')


def status(P):
    bars = ''.join(f'<rect x="{2 + i * 4}" y="{10 - i * 2.5}" width="2.6" height="{2 + i * 2.5}" rx="1" '
                   f'fill="{P["status"]}"/>' for i in range(4))
    return (f'<div style="position: absolute; left: 0; right: 0; top: 0; height: 44px; display: flex; '
            f'align-items: center; justify-content: space-between; padding: 0 22px; box-sizing: border-box; '
            f'color: {P["status"]}; font: 600 15px Inter, sans-serif"><span>6:56</span>'
            f'<span style="display: flex; align-items: center; gap: 6px; font-weight: 800; font-size: 13px">5G'
            f'<svg width="18" height="12">{bars}</svg>'
            f'<span style="width: 24px; height: 12px; border-radius: 4px; background: {P["status"]}"></span></span></div>')


def money(text, size, color, weight=700):
    return (f'<b style="font-family: {DISPLAY}; font-size: {size}px; font-weight: {weight}; color: {color}; '
            f'letter-spacing: -0.5px">{text}</b>')


def card(P, inner, top, height, left=15, width=360, radius=17, background=None, extra=''):
    return (f'<div style="position: absolute; left: {left}px; top: {top}px; width: {width}px; height: {height}px; '
            f'box-sizing: border-box; border-radius: {radius}px; background: {background or P["surface"]}; {extra}">'
            f'{inner}</div>')


def accueil(P):
    """Accueil as on the emulator, 29 November 2026."""
    s = status(P)
    s += (f'<div style="position: absolute; left: 18px; top: 66px">'
          f'<div style="font-family: {DISPLAY}; font-size: 23px; font-weight: 800; color: {P["ink"]}">Aujourd’hui</div>'
          f'<div style="font-size: 12.5px; color: {P["ink2"]}; margin-top: 1px">Dimanche 29 novembre</div></div>')
    s += card(P, f'<div style="padding: 15px 14px; color: {P["onMint"]}">'
                 f'<div style="font-size: 13px; font-weight: 500">Disponible</div>'
                 f'<div style="margin-top: 1px">{money("74 000 FC", 31, P["onMint"], 800)}</div>'
                 f'<div style="font-size: 12px; margin-top: 2px">à dépenser librement</div></div>'
                 f'<span style="position: absolute; right: 12px; top: 46px">{svg("caret", 16, P["onMint"])}</span>',
              131, 107, radius=21, background=P['mint'])
    s += card(P, f'<div style="display: flex; align-items: center; justify-content: space-between; height: 100%; '
                 f'padding: 0 12px 0 14px; font-size: 12px; color: {P["stripInk"]}"><span>Total <b>84 000 FC</b></span>'
                 f'<span style="display: flex; align-items: center; gap: 4px">dont projets <b>10 000 FC</b>'
                 f'{svg("caret", 13, P["stripInk"])}</span></div>', 244, 41, radius=16,
              background=P['accentTintStrong'])
    bar = (f'<div style="position: relative; height: 8px; border-radius: 4px; background: {P["track"]}; margin-top: 4px">'
           f'<div style="width: 45%; height: 8px; border-radius: 4px; background: {P["spent"]}"></div>'
           f'<div style="position: absolute; left: 96%; top: -4px; width: 2px; height: 16px; background: {P["ink"]}"></div></div>')
    s += card(P, f'<div style="padding: 13px 14px; font-size: 12.5px; color: {P["ink2"]}">'
                 f'<div style="display: flex; align-items: center; gap: 7px">{svg("calendar", 15, P["accent"])}'
                 f'<b style="color: {P["ink"]}; font-size: 13.5px">Novembre</b> · ce mois-ci'
                 f'<span style="margin-left: auto">{svg("caret", 14, P["muted"])}</span></div>'
                 f'<div style="margin-top: 10px; display: flex; align-items: baseline; gap: 5px">'
                 f'{money("+84 000 FC", 23, P["ink"], 800)}<span>restants</span></div>'
                 f'<div style="text-align: right; font-size: 10px; font-weight: 600; margin-top: 2px">29 nov.</div>{bar}'
                 f'<div style="display: flex; justify-content: space-between; margin-top: 9px; font-size: 12px">'
                 f'<span><b style="color: {P["ink"]}">45 %</b> dépensés</span><span><b style="color: {P["debtInk"]}">'
                 f'−68 000</b> sur <b style="color: {P["accent"]}">+152 000</b></span></div></div>', 300, 141)

    def side(left, title, amount, color, line):
        return card(P, f'<div style="padding: 12px 12px; font-size: 12px; color: {P["ink2"]}">'
                       f'<div style="font-size: 12.5px; font-weight: 500">{title}</div>'
                       f'<div style="margin-top: 2px">{money(amount, 20, color, 800)}</div>'
                       f'<div style="margin-top: 2px">{line}</div></div>'
                       f'<span style="position: absolute; right: 10px; top: 36px">{svg("caret", 14, P["muted"])}</span>',
                    449, 90, left=left, width=176)

    late = f' · <b style="color: {P["danger"]}">1 en retard</b>'
    s += side(15, 'Je dois', '40 000 FC', P['debtInk'], '1 dette' + late)
    s += side(199, 'On me doit', '1 000 FC', P['accent'], '1 créance' + late)
    s += (f'<div style="position: absolute; left: 18px; top: 550px; display: flex; align-items: center; gap: 8px; '
          f'font-size: 12.5px; font-weight: 600; color: {P["ink2"]}"><span style="width: 7px; height: 7px; '
          f'border-radius: 4px; background: {P["danger"]}"></span>À traiter</div>')

    def row(tint, ink, who, what, action, top):
        return (f'<div style="position: absolute; left: 10px; right: 10px; top: {top}px; height: 52px; display: flex; '
                f'align-items: center; gap: 10px"><span style="flex: 0 0 28px; height: 28px; border-radius: 9px; '
                f'background: {tint}; display: flex; align-items: center; justify-content: center">{svg("hand", 16, ink)}</span>'
                f'<span style="flex: 1 1 auto"><div style="font-size: 12.5px; font-weight: 600; color: {P["ink"]}">{who}</div>'
                f'<div style="font-size: 11px; color: {P["danger"]}">{what}</div></span>'
                f'<b style="font-size: 12px; color: {P["danger"]}; display: flex; align-items: center; gap: 3px">{action}'
                f'{svg("caret", 13, P["danger"])}</b></div>')

    s += card(P, row(P['debtTint'], P['debtInk'], 'Patrick · 40 000 FC', 'Dette · en retard de 5 jours', 'Rembourser', 4)
              + f'<div style="position: absolute; left: 10px; right: 10px; top: 57px; height: 1px; background: {P["line"]}"></div>'
              + row(P['accentTintStrong'], P['accent'], 'Grace · 1 000 FC', 'Créance · en retard de 10 jours', 'Réclamer', 60),
              578, 116)
    # The fade above the bar, then the floating bar and its +.
    s += (f'<div style="position: absolute; left: 0; right: 0; bottom: 0; height: 150px; '
          f'background: linear-gradient(rgba(0,0,0,0), {P["background"]} 62%)"></div>')
    tabs = ''
    for label, icon, on in [('Accueil', 'home', True), ('Opérations', 'list', False), (None, None, None),
                            ('Aperçu', 'chart', False), ('Plus', 'grid', False)]:
        if label is None:
            tabs += '<span style="flex: 1 1 0"></span>'
            continue
        tabs += (f'<span style="flex: 1 1 0; display: flex; flex-direction: column; align-items: center; gap: 3px; '
                 f'font-size: 10.5px; color: {P["accent"] if on else P["ink2"]}">'
                 f'<span style="width: 44px; height: 24px; border-radius: 12px; background: {P["mint"] if on else "transparent"}; '
                 f'display: flex; align-items: center; justify-content: center">'
                 f'{svg(icon, 17, P["onMint"] if on else P["ink2"], fill=P["onMint"] if on and icon == "home" else "none")}</span>'
                 f'{label}</span>')
    s += (f'<div style="position: absolute; left: 11px; right: 11px; top: 777px; height: 64px; border-radius: 23px; '
          f'background: {P["bar"]}; border: 1px solid {P["barEdge"]}; box-sizing: border-box; display: flex; '
          f'align-items: center; box-shadow: 0 10px 28px {P["shadow"]}">{tabs}</div>'
          f'<div style="position: absolute; left: 166px; top: 755px; width: 58px; height: 58px; border-radius: 18px; '
          f'background: {P["mint"]}; display: flex; align-items: center; justify-content: center; '
          f'box-shadow: 0 0 0 5px {P["background"]}">{svg("plus", 26, P["onMint"], 2.4)}</div>')
    return s


def ajouter(P):
    """The « Ajouter » sheet over Accueil and its veil (the + touched)."""
    s = accueil(P)
    s += f'<div style="position: absolute; inset: 0; background: {P["scrim"]}"></div>'

    def tile(top, left, width, tint, ink, icon, name, line, height=59):
        return (f'<div style="position: absolute; left: {left}px; top: {top}px; width: {width}px; height: {height}px; '
                f'border-radius: 18px; background: {P["surface"]}; display: flex; align-items: center; gap: 10px; '
                f'padding: 0 12px; box-sizing: border-box"><span style="flex: 0 0 34px; height: 34px; border-radius: 11px; '
                f'background: {tint}; display: flex; align-items: center; justify-content: center">{svg(icon, 17, ink)}</span>'
                f'<span><div style="font-size: 14px; font-weight: 700; color: {P["ink"]}">{name}</div>'
                f'<div style="font-size: 11.5px; color: {P["ink2"]}">{line}</div></span></div>')

    # Measured on the emulator's capture of the sheet, 29 November 2026.
    again = ''.join(
        f'<div style="position: absolute; left: {left}px; top: 751px; width: 132px; height: 78px; border-radius: 17px; '
        f'background: {P["surface"]}; padding: 13px 12px; box-sizing: border-box">'
        f'<div style="font-size: 13.5px; font-weight: 700; color: {P["ink"]}">{name}</div>'
        f'<div style="font-size: 12px; font-weight: 700; color: {color}">{amount}</div>'
        f'<div style="font-size: 11px; color: {P["ink2"]}">CCa</div></div>'
        for left, name, amount, color in [(15, 'Dette', '−10 000 FC', P['debtInk']),
                                          (156, 'Créance', '+1 000 FC', P['accent']),
                                          (296, 'Dette', '−1 000 FC', P['debtInk'])])
    s += (f'<div style="position: absolute; left: 0; right: 0; top: 431px; bottom: 0; border-radius: 26px 26px 0 0; '
          f'background: {P["background"]}; overflow: hidden">'
          f'<span style="position: absolute; left: 175px; top: 10px; width: 40px; height: 4px; border-radius: 2px; '
          f'background: {P["muted"]}"></span>'
          f'<div style="position: absolute; left: 15px; right: 15px; top: 31px; display: flex; align-items: center; '
          f'justify-content: space-between"><b style="font-family: {DISPLAY}; font-size: 20px; color: {P["ink"]}">Ajouter</b>'
          f'{svg("close", 20, P["ink2"])}</div>'
          f'<div style="position: absolute; left: 15px; right: 15px; top: 74px; height: 68px; border-radius: 22px; '
          f'background: {P["mint"]}; display: flex; align-items: center; gap: 12px; padding: 0 12px; box-sizing: border-box">'
          f'<span style="flex: 0 0 37px; height: 37px; border-radius: 11px; background: {P["tileOnMint"]}; display: flex; '
          f'align-items: center; justify-content: center">{svg("down", 18, P["ink"] if P["tileOnMint"] != C["surface"] else C["ink"])}</span>'
          f'<span style="flex: 1 1 auto"><div style="font-size: 15px; font-weight: 700; color: {P["onMint"]}">Dépense</div>'
          f'<div style="font-size: 12px; color: {P["onMint"]}">Le plus fréquent</div></span>{svg("caret", 16, P["onMint"])}</div>'
          '</div>')
    s += tile(581, 15, 176, P['accentTintStrong'], P['accent'], 'up', 'Revenu', 'Salaire, vente')
    s += tile(581, 199, 176, P['fill'], P['ink2'], 'swap', 'Transfert', 'Entre comptes')
    s += tile(650, 15, 176, P['debtTint'], P['debtInk'], 'hand', 'Dette', 'ou créance')
    s += tile(650, 199, 176, P['projectTint'], P['projectInk'], 'target', 'Projet', 'Mettre de côté')
    s += (f'<div style="position: absolute; left: 19px; top: 726px; font-size: 12.5px; font-weight: 600; '
          f'color: {P["ink2"]}">Refaire</div>') + again
    return s


def board(title, P, body, h=H):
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
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&amp;family=Plus+Jakarta+Sans:wght@600;700;800&amp;family=Space+Grotesk:wght@700&amp;display=swap">
<style>body{{margin:0}}</style>
</helmet>
<div style="width: {W}px; height: {h}px; position: relative; overflow: hidden; background: {P["background"]}; color: {P["ink"]}; font-family: Inter, sans-serif">
{body}
</div>
</x-dc>
</body>
</html>
'''


# ---- the logo's tints ------------------------------------------------------

NIGHT = '#0E1320'


def mark(piggy, coin=C['coin'], ring=C['ink'], outline=False, size=150):
    """The piggy bank and its coin, settled in the slot (kibuo_mark.dart): the
    coin goes on one unit under the slot's top, which covers it."""
    body = (f'<circle cx="48" cy="48" r="23.5" fill="none" stroke="{piggy}" stroke-width="3"/>' if outline
            else f'<circle cx="48" cy="48" r="25" fill="{piggy}"/>')
    return (f'<svg viewBox="22 14 52 62" width="{size}" height="{size * 62 / 52:.0f}">{body}'
            f'<clipPath id="s{abs(hash((piggy, ring, outline))) % 9999}"><rect x="0" y="0" width="96" height="36"/></clipPath>'
            f'<g clip-path="url(#s{abs(hash((piggy, ring, outline))) % 9999})"><circle cx="48" cy="30" r="10" fill="{coin}"/>'
            f'<circle cx="48" cy="30" r="10" fill="none" stroke="{ring}" stroke-width="2.5"/>'
            f'<line x1="45" y1="31.5" x2="51" y2="31.5" stroke="{ring}" stroke-opacity=".45" stroke-width="1.8" '
            f'stroke-linecap="round"/></g>'
            f'<line x1="39.34" y1="35" x2="56.66" y2="35" stroke="{ring}" stroke-width="2.5"/>'
            f'<rect x="37" y="35" width="22" height="5" rx="2.5" fill="{ring}"/></svg>')


def wordmark(color):
    """« kibuo », the coin as the i's dot (BRAND)."""
    dot = (f'<span style="position: absolute; left: 50%; top: 5px; width: 9px; height: 9px; margin-left: -4.5px; '
           f'border-radius: 50%; background: {C["coin"]}; box-shadow: 0 0 0 1.6px {color}"></span>')
    return (f'<div style="font-family: \'Space Grotesk\', sans-serif; font-weight: 700; font-size: 40px; '
            f'letter-spacing: -0.5px; color: {color}">k<span style="position: relative">&#305;{dot}</span>buo</div>')


def tints(letter, light, night, note):
    """One tint: the logo on the light background, then on the night one."""
    def half(top, bg, logo, ink, label):
        return (f'<div style="position: absolute; left: 0; right: 0; top: {top}px; height: 422px; background: {bg}; '
                f'display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 14px">'
                f'{logo}{wordmark(ink)}<span style="position: absolute; left: 16px; top: 14px; font-size: 12px; '
                f'font-weight: 600; color: {ink}; opacity: .7">{label}</span></div>')
    body = half(0, C['background'], light, C['ink'], 'Fond clair') + half(422, NIGHT, night, '#EEF1F7', 'Fond nuit')
    body += (f'<div style="position: absolute; left: 0; right: 0; bottom: 0; padding: 12px 16px; font-size: 12px; '
             f'color: #A4AEC2">{note}</div>')
    return board(f'Logo · teinte {letter}', LIGHT, body, h=844)


if __name__ == '__main__':
    project = sys.argv[1]
    palettes = [('Clair', LIGHT), ('A', NUIT), ('B', GRAPHITE), ('C', PROFONDE)]
    titles = {
        'Clair': 'Pour comparer · l’app d’aujourd’hui, en clair',
        'A': 'A · Nuit : fond bleu nuit #0E1320, cartes #181F31, la palette notée au backlog (retenue)',
        'B': 'B · Graphite : gris neutre #121212, cartes #1E1E1E, à la manière d’Android (non retenue)',
        'C': 'C · Nuit profonde : presque noir #05070D, cartes #0F131C, pour les écrans OLED (non retenue)',
    }
    boards = []
    for i, (key, P) in enumerate(palettes):
        x = i * 470
        name = 'Sombre' + ('Clair' if key == 'Clair' else key)
        write(project, name + '-accueil', board(f'Thème sombre · {P["name"]} · accueil', P, accueil(P)))
        write(project, name + '-ajouter', board(f'Thème sombre · {P["name"]} · Ajouter', P, ajouter(P)))
        boards.append((name + '-accueil', titles[key] + ' · accueil', x, 14900))
        boards.append((name + '-ajouter', titles[key] + ' · la feuille « Ajouter » et son voile', x, 16100))
    logos = [
        ('A', mark(C['mint']), mark(C['mint']),
         'A · l’actuel : tirelire menthe, pièce ambre cerclée d’encre. Sur la nuit, l’encre de la pièce et de la fente se fond dans le fond. (retenue pour les deux thèmes)'),
        ('B', mark(C['accent']), mark(C['accent']),
         'B · tirelire vert foncé #0A7355 : plus sobre sur le clair, peu visible sur la nuit. (non retenue)'),
        ('C', mark('#FFFFFF'), mark('#FFFFFF'),
         'C · tirelire blanche : faite pour la nuit ; sur le clair, elle se perd. (non retenue)'),
        ('D', mark(C['mint'], outline=True), mark(C['mint'], outline=True),
         'D · la tirelire en contour menthe, la pièce pleine. (non retenue)'),
    ]
    for i, (letter, light, night, note) in enumerate(logos):
        write(project, f'LogoTeinte{letter}', tints(letter, light, night, note))
    place(project, [(n, t, x) for n, t, x, y in boards if y == 14900], y=14900, h=H,
          note=('titreSombre', 'Thème sombre · trois palettes sur l’accueil · A · Nuit retenue'))
    place(project, [(n, t, x) for n, t, x, y in boards if y == 16100], y=16100, h=H,
          note=('titreSombreFeuille', 'Thème sombre · la feuille « Ajouter » et son voile, dans chaque palette'))
    place(project, [(f'LogoTeinte{letter}', note, i * 470) for i, (letter, _, _, note) in enumerate(logos)],
          y=17300,
          note=('titreLogoTeintes', 'Logo · quatre teintes, sur fond clair et fond nuit · A retenue pour les deux thèmes'))
