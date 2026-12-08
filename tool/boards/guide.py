"""Guide de réglage des notifications (PRODUCT, « Rappels et alertes »;
owner, 7 December 2026): one generic guide for Android, reached from
Rappels et alertes and Aide et support, with the phone's state, three
steps and a test notification. Three ways to show the guide (A a page of
steps, B a list of settings with their state, C a sheet over Rappels et
alertes), then the way in and the test notification.

    python3 tool/boards/guide.py <canvas project folder>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import C, DISPLAY, place, shell, svg, write  # noqa: E402

INK, INK2 = C['ink'], C['inkSecondary']
LINE = 'border-top: 1px solid ' + C['background'] + ';'

BELL = ('<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.9" '
        'stroke-linecap="round" stroke-linejoin="round"><path d="M6 9a6 6 0 1 1 12 0c0 6 2.5 7.5 2.5 7.5h-17S6 15 6 9z'
        'M10 20a2 2 0 0 0 4 0"/></svg>')
BATTERY = ('<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.9" '
           'stroke-linecap="round" stroke-linejoin="round"><path d="M3 8h15v8H3zM21 11v2M6 11v2"/></svg>')
POWER = ('<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.9" '
         'stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v8M7.5 6.5a7 7 0 1 0 9 0"/></svg>')
CHECK = ('<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2.4" '
         'stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>')
WARN = ('<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2.2" '
        'stroke-linecap="round" stroke-linejoin="round"><path d="M12 8v5M12 16.5v.5M12 3l10 18H2z"/></svg>')
CLOSE = ('<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" '
         'stroke-linecap="round"><path d="M6 6l12 12M18 6L6 18"/></svg>')

#: The words of the guide (proposed 7 December 2026).
TITLE = 'Recevoir les rappels'
INTRO = ('Pour économiser la batterie, certains téléphones retardent les rappels de kibuo, ou les arrêtent. '
         'Ces trois réglages les laissent passer.')
STEPS = [
    ('Autoriser les notifications', 'Elles doivent être allumées pour kibuo.', 'Ouvrir les notifications de kibuo'),
    ('Batterie sans restriction',
     'Pour kibuo, choisissez « Sans restriction » ou « Ne pas optimiser ».', 'Ouvrir la batterie'),
    ('Démarrage automatique',
     'Si votre téléphone a ce réglage (Xiaomi, Tecno, Infinix, Oppo, Vivo, Huawei…), autorisez-y kibuo. '
     'Il est souvent dans l’appli Sécurité ou Gestionnaire du téléphone.', None),
]
TEST = 'M’envoyer une notification d’essai'
TEST_NOTE = 'Elle arrive dans une minute. Verrouillez le téléphone : si elle sonne, vos rappels passeront aussi.'
WAY_IN = 'Les rappels n’arrivent pas ?'
CARD = 'Certains téléphones retardent les rappels pour économiser la batterie.'
CARD_LINK = 'Voir comment régler'


def head(title=None):
    """The top of a page pushed from Plus: back, then its title."""
    name = (f'<b style="font-family: {DISPLAY}; font-size: 22px; font-weight: 700">{title}</b>' if title else '')
    return (f'<header style="display: flex; align-items: center; gap: 4px; min-height: 44px">'
            f'<span style="width: 44px; height: 44px; flex: 0 0 44px; margin-left: -10px; display: flex; '
            f'align-items: center; justify-content: center">{svg("back", 24)}</span>{name}</header>')


def section(title):
    return f'<span style="font-size: 13px; font-weight: 600; color: {INK2}; padding: 0 4px">{title}</span>'


def note(text, color=None):
    return (f'<span style="font-size: 13px; line-height: 18px; color: {color or INK2}; padding: 0 4px">'
            f'{text}</span>')


def white(*rows, pad='2px 14px', gap=0):
    return (f'<div style="background: {C["surface"]}; border-radius: 18px; padding: {pad}; display: flex; '
            f'flex-direction: column; gap: {gap}px">' + ''.join(rows) + '</div>')


def tile(icon, tint, ink):
    return (f'<span style="width: 36px; height: 36px; flex: 0 0 36px; border-radius: 12px; background: {tint}; '
            f'color: {ink}; display: flex; align-items: center; justify-content: center">{icon}</span>')


def state(text, kind):
    """« Autorisées » in green, « Peut retenir kibuo » in amber."""
    color, icon = {'ok': (C['accent'], CHECK), 'warn': (C['warningInk'], WARN),
                   'muted': (INK2, '')}[kind]
    return (f'<span style="display: flex; align-items: center; gap: 4px; font-size: 13px; font-weight: 600; '
            f'color: {color}; white-space: nowrap">{icon}{text}</span>')


def phone_state():
    """« Sur ce téléphone »: what kibuo can read."""
    def line(icon, label, value, first=False):
        return (f'<span style="display: flex; align-items: center; gap: 12px; min-height: 52px; '
                f'{"" if first else LINE}">{tile(icon, C["background"], INK2)}'
                f'<span style="flex: 1 1 auto; font-size: 15px; font-weight: 500">{label}</span>{value}</span>')
    return white(line(BELL, 'Notifications', state('Autorisées', 'ok'), True),
                 line(BATTERY, 'Batterie', state('Peut retenir kibuo', 'warn')))


def button(label, kind='white'):
    bg, ink = (C['mint'], C['onMint']) if kind == 'mint' else (C['surface'], INK)
    return (f'<span style="min-height: 48px; border-radius: 16px; background: {bg}; color: {ink}; display: flex; '
            f'align-items: center; justify-content: center; font-size: 15px; font-weight: 600; padding: 0 12px; '
            f'text-align: center">{label}</span>')


def small_button(label):
    return (f'<span style="align-self: flex-start; min-height: 40px; border-radius: 14px; background: '
            f'{C["background"]}; display: flex; align-items: center; padding: 0 14px; font-size: 14px; '
            f'font-weight: 600; color: {C["accent"]}">{label} ›</span>')


def number(n, done=False):
    bg, ink = (C['mint'], C['onMint']) if done else (C['background'], INK)
    inner = CHECK if done else str(n)
    return (f'<span style="width: 28px; height: 28px; flex: 0 0 28px; border-radius: 14px; background: {bg}; '
            f'color: {ink}; display: flex; align-items: center; justify-content: center; font-size: 14px; '
            f'font-weight: 700">{inner}</span>')


def step_card(n, title, text, action, done=False):
    body = (f'<span style="display: flex; gap: 12px; align-items: flex-start">{number(n, done)}'
            f'<span style="flex: 1 1 auto; display: flex; flex-direction: column; gap: 4px">'
            f'<b style="font-size: 15px; line-height: 20px">{title}</b>'
            f'<span style="font-size: 14px; line-height: 20px; color: {INK2}">{text}</span></span></span>')
    if done:
        body += f'<span style="padding-left: 40px">{state("Fait", "ok")}</span>'
    elif action:
        body += f'<span style="padding-left: 40px; display: flex">{small_button(action)}</span>'
    return white(body, pad='14px 16px', gap=10)


def intro():
    return note(INTRO, INK2)


def test_part():
    return section('Vérifier') + button(TEST) + note(TEST_NOTE)


def variant_a():
    """A: a page; the phone's state, then three numbered steps, each with
    its button, then the test notification."""
    steps = ''.join(step_card(i + 1, t, x, a, done=(i == 0)) for i, (t, x, a) in enumerate(STEPS))
    return shell('Guide · A', head(TITLE) + intro() + section('Sur ce téléphone') + phone_state()
                 + section('Trois réglages') + steps + test_part(), h=1120)


def variant_b():
    """B: one list of the three settings with their state, each line
    opening its screen; what to choose, in grey under it."""
    def line(icon, label, value, first=False, arrow=True):
        caret = svg('caret', 18, C['lineStrong'], 2) if arrow else ''
        return (f'<span style="display: flex; align-items: center; gap: 12px; min-height: 56px; '
                f'{"" if first else LINE}">{tile(icon, C["background"], INK2)}'
                f'<span style="flex: 1 1 auto; font-size: 15px; font-weight: 500">{label}</span>{value}'
                f'<span style="display: flex">{caret}</span></span>')
    settings = white(line(BELL, 'Notifications', state('Autorisées', 'ok'), True),
                     line(BATTERY, 'Batterie', state('Peut retenir kibuo', 'warn')),
                     line(POWER, 'Démarrage automatique', state('Selon le téléphone', 'muted'), arrow=False))
    explain = note('Dans Batterie, choisissez « Sans restriction » ou « Ne pas optimiser » pour kibuo. Le démarrage '
                   'automatique n’existe que sur certains téléphones (Xiaomi, Tecno, Infinix, Oppo, Vivo, Huawei…) : '
                   'autorisez-y kibuo, souvent dans l’appli Sécurité ou Gestionnaire du téléphone.')
    return shell('Guide · B', head(TITLE) + intro() + section('Sur ce téléphone') + settings + explain
                 + test_part(), h=844)


def reminders(card=False, h=844):
    """Plus › Réglages › Rappels et alertes as in the app, with the card
    shown once under the first switch turned on, and the way to the guide
    at the bottom."""
    def switch(on=True):
        track = C['accent'] if on else C['lineStrong']
        side = 'flex-end' if on else 'flex-start'
        return (f'<span style="width: 51px; height: 31px; flex: 0 0 51px; border-radius: 16px; background: {track}; '
                f'display: flex; justify-content: {side}; align-items: center; padding: 2px; box-sizing: border-box">'
                f'<span style="width: 27px; height: 27px; border-radius: 14px; background: #FFFFFF"></span></span>')

    def row_switch(label, help_text, on=True, first=True):
        return (f'<span style="display: flex; align-items: center; gap: 12px; min-height: 64px; '
                f'{"" if first else LINE}"><span style="flex: 1 1 auto; display: flex; flex-direction: column; '
                f'gap: 2px"><span style="font-size: 15px; font-weight: 500">{label}</span>'
                f'<span style="font-size: 13px; color: {INK2}">{help_text}</span></span>{switch(on)}</span>')

    def row_value(label, value):
        return (f'<span style="display: flex; align-items: center; gap: 12px; min-height: 52px; {LINE}">'
                f'<span style="flex: 1 1 auto; font-size: 15px; font-weight: 500">{label}</span>'
                f'<span style="font-size: 15px; color: {INK2}">{value}</span>'
                f'<span style="display: flex">{svg("caret", 18, C["lineStrong"], 2)}</span></span>')

    once = ''
    if card:
        once = (f'<div style="background: {C["warningTint"]}; border-radius: 18px; padding: 12px 14px; '
                f'display: flex; gap: 10px; align-items: flex-start">'
                f'<span style="color: {C["warningInk"]}; display: flex; padding-top: 1px">{WARN}</span>'
                f'<span style="flex: 1 1 auto; display: flex; flex-direction: column; gap: 6px">'
                f'<span style="font-size: 14px; line-height: 20px">{CARD}</span>'
                f'<b style="font-size: 14px; color: {C["accent"]}">{CARD_LINK} ›</b></span>'
                f'<span style="color: {INK2}; display: flex">{CLOSE}</span></div>')
    body = (head('Rappels et alertes')
            + section('Saisie') + white(row_switch('Noter mes opérations', 'Chaque jour à 20:00'),
                                        row_value('Heure', '20:00'))
            + once
            + section('Échéances') + white(row_switch('Rappeler avant une échéance', '3 jours avant chaque échéance'),
                                           row_value('Délai', '3 jours'))
            + section('Budgets') + white(row_switch('À 80 % du budget', 'Une alerte par catégorie'),
                                         row_switch('À 100 % du budget', 'Une alerte par catégorie', first=False))
            + note('Chaque récurrence peut avoir son propre rappel, réglé dans sa fiche.')
            + f'<b style="min-height: 44px; display: flex; align-items: center; padding: 0 4px; font-size: 14px; '
              f'color: {C["accent"]}">{WAY_IN} ›</b>')
    return shell('Rappels et alertes', body, h=h)


def variant_c():
    """C: the guide in a sheet over Rappels et alertes: the state, the
    steps as lines, the test."""
    def line(icon, label, text, value, first=False):
        return (f'<span style="display: flex; align-items: center; gap: 12px; min-height: 64px; '
                f'{"" if first else LINE}">{tile(icon, C["background"], INK2)}'
                f'<span style="flex: 1 1 auto; display: flex; flex-direction: column; gap: 2px">'
                f'<span style="font-size: 15px; font-weight: 500">{label}</span>'
                f'<span style="font-size: 12px; line-height: 16px; color: {INK2}">{text}</span></span>{value}</span>')
    lines = white(line(BELL, 'Notifications', 'Allumées pour kibuo', state('Autorisées', 'ok'), True),
                  line(BATTERY, 'Batterie', '« Sans restriction » pour kibuo', state('À régler', 'warn')),
                  line(POWER, 'Démarrage automatique', 'Sur certains téléphones, dans Sécurité',
                       state('À vérifier', 'muted')))
    sheet = (f'<div aria-hidden="true" style="position: absolute; inset: 0; background: rgba(14,19,32,0.42)"></div>'
             f'<section style="position: absolute; left: 0; right: 0; bottom: 0; box-sizing: border-box; '
             f'padding: 10px 16px 24px; background: {C["background"]}; border-radius: 26px 26px 0 0; display: flex; '
             f'flex-direction: column; gap: 12px">'
             f'<span style="align-self: center; width: 40px; height: 4px; border-radius: 2px; background: {C["line"]}">'
             f'</span><div style="display: flex; align-items: flex-start; justify-content: space-between; gap: 12px">'
             f'<b style="font-family: {DISPLAY}; font-size: 20px; line-height: 26px">{TITLE}</b>'
             f'<span style="color: {INK2}; display: flex; padding-top: 2px">{CLOSE}</span></div>'
             + note(INTRO) + lines + button(TEST) + note(TEST_NOTE) + '</section>')
    inner = reminders()
    return inner.replace('</div>\n\n</div>\n</x-dc>', sheet + '</div>\n\n</div>\n</x-dc>', 1)


def test_notification():
    """The test notification, on the locked phone."""
    notif = (f'<div style="background: rgba(255,255,255,0.92); border-radius: 22px; padding: 14px 16px; display: flex; '
             f'gap: 12px; align-items: flex-start; color: {INK}">'
             f'<span style="width: 34px; height: 34px; flex: 0 0 34px; border-radius: 10px; background: '
             f'{C["accent"]}; color: #FFFFFF; display: flex; align-items: center; justify-content: center">{BELL}</span>'
             f'<span style="flex: 1 1 auto; display: flex; flex-direction: column; gap: 2px">'
             f'<span style="font-size: 12px; color: {INK2}">kibuo · maintenant</span>'
             f'<b style="font-size: 15px">Notification d’essai</b>'
             f'<span style="font-size: 14px; line-height: 19px">Vos rappels arrivent bien sur ce téléphone.</span>'
             f'</span></div>')
    clock = (f'<span style="font-family: {DISPLAY}; font-size: 64px; font-weight: 600; color: #FFFFFF; '
             f'text-align: center; margin-top: 60px">20:01</span>'
             f'<span style="font-size: 15px; color: rgba(255,255,255,0.8); text-align: center">Lundi 7 décembre</span>')
    html = shell('Notification d’essai', clock + '<span style="height: 40px"></span>' + notif)
    return html.replace(f'background: {C["background"]}; color: {C["ink"]}', 'background: #1B2438; color: #FFFFFF', 1)


if __name__ == '__main__':
    project = sys.argv[1]
    boards = [
        ('GuideA', variant_a(), 'A · une page : l’état du téléphone, trois étapes numérotées avec leur bouton, '
         'puis la notification d’essai (retenue le 8 décembre)', 0, 1120),
        ('GuideB', variant_b(), 'B · une seule liste des trois réglages et de leur état, chaque ligne ouvre son écran (non retenue)',
         470, 844),
        ('GuideC', variant_c(), 'C · le guide dans une feuille, par-dessus Rappels et alertes (non retenue)', 940, 844),
        ('GuideEntree', reminders(card=True, h=900), 'Rappels et alertes : la carte, une seule fois sous le premier '
         'rappel allumé, et « Les rappels n’arrivent pas ? » en bas (avec A, 8 décembre)', 1410, 900),
        ('GuideEssai', test_notification(), 'La notification d’essai, téléphone verrouillé (avec A, 8 décembre)', 1880, 844),
    ]
    for name, html, _, _, _ in boards:
        write(project, name, html)
    if os.path.exists(os.path.join(project, 'canvas.json')):
        place(project, [(n, t, x) for n, _, t, x, _ in boards], y=30720,
              note=('titreGuideNotif', 'Guide de réglage des notifications · A page, B liste, C feuille · A retenue'))
        for name, _, title, x, h in boards:
            if h != 844:
                place(project, [(name, title, x)], y=30720, h=h)
