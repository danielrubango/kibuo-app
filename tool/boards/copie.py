"""Sending a copy of a backup (PRODUCT: Envoyer une copie, 29 November
2026): « Sauvegarde faite » offers « Envoyer une copie », which opens the
phone's share menu with the file just made. Three ways to show it, for a
backup without a password (the amber sentence), and one to compare, with a
password.

    python3 tool/boards/copie.py <canvas project folder>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import C, DISPLAY, place, shell, svg, write  # noqa: E402

INK, INK2 = C['ink'], C['inkSecondary']

CHECK = ('<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.4" '
         'stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l5 5 9-10"/></svg>')
CLOSE = ('<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" '
         'stroke-linecap="round"><path d="M6 6l12 12M18 6L6 18"/></svg>')
WARNING = ('<svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2.2" '
           'stroke-linecap="round" stroke-linejoin="round"><path d="M12 4l9 16H3zM12 10v4M12 17h.01"/></svg>')
LOCK = ('<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.9" '
        'stroke-linecap="round" stroke-linejoin="round"><path d="M6 11h12v9H6zM8.5 11V8a3.5 3.5 0 0 1 7 0v3"/></svg>')

SENTENCE = 'Sans mot de passe, quiconque reçoit ce fichier peut le lire.'


def behind(password='Aucun'):
    """Plus › Sauvegarde, the backup just made."""
    line = 'border-top: 1px solid ' + C['background'] + ';'

    def row(label, value, first=False):
        return (f'<div style="display: flex; align-items: center; justify-content: space-between; min-height: 52px; '
                f'{"" if first else line}"><b style="font-size: 15px; font-weight: 600">{label}</b>'
                f'<span style="font-size: 14px; color: {INK2}">{value}</span></div>')

    return (f'<header style="display: flex; align-items: center; gap: 4px; height: 44px">{svg("back", 22)}'
            f'<b style="font-family: {DISPLAY}; font-size: 22px; margin-left: 8px">Sauvegarde</b></header>'
            f'<section style="background: {C["mint"]}; border-radius: 22px; padding: 16px 18px; display: flex; '
            f'flex-direction: column; gap: 4px"><span style="font-size: 14px; font-weight: 500">Dernière sauvegarde</span>'
            f'<b style="font-family: {DISPLAY}; font-size: 26px">Aujourd’hui</b>'
            f'<span style="margin-top: 8px; min-height: 52px; border-radius: 16px; background: {INK}; color: #FFFFFF; '
            f'display: flex; align-items: center; justify-content: center; font-weight: 600; font-size: 16px">'
            f'Sauvegarder maintenant</span></section>'
            f'<section style="background: {C["surface"]}; border-radius: 18px; padding: 0 16px">'
            + row('Sauvegarde automatique', 'Chaque semaine', first=True) + row('Mot de passe', password + ' ›')
            + row('Dossier', 'Documents') + '</section>')


def warning():
    return (f'<div style="display: flex; gap: 6px; padding: 0 4px; font-size: 12px; line-height: 16px; '
            f'color: {C["warningInk"]}"><span style="display: flex; padding-top: 1px">{WARNING}</span>{SENTENCE}</div>')


def saved(locked, link=None, sentence=False):
    """The white card: the mint check, the file, its folder and time, the
    lock when encrypted; for C, the sentence and the green link inside."""
    extra = ''
    if sentence:
        extra += f'<div style="height: 1px; background: {C["background"]}"></div>{warning()}'
    if link:
        extra += (f'<b style="align-self: flex-end; font-size: 13px; font-weight: 700; color: {C["accent"]}">'
                  f'{link} ›</b>')
    return (f'<div style="background: {C["surface"]}; border-radius: 14px; padding: 12px; display: flex; '
            f'flex-direction: column; gap: 10px">'
            f'<div style="display: flex; align-items: center; gap: 12px">'
            f'<span style="flex: 0 0 36px; height: 36px; border-radius: 11px; background: {C["mint"]}; display: flex; '
            f'align-items: center; justify-content: center">{CHECK}</span>'
            f'<span style="flex: 1 1 auto; min-width: 0; display: flex; flex-direction: column">'
            f'<b style="font-size: 16px; font-weight: 600; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">'
            f'kibuo-2026-11-29-1930.kibuo</b>'
            f'<span style="font-size: 12px; color: {INK2}">Documents · aujourd’hui, 19:30</span></span>'
            + (f'<span style="color: {INK2}; display: flex">{LOCK}</span>' if locked else '')
            + '</div>' + extra + '</div>')


def button(label, mint):
    return (f'<span style="min-height: 48px; border-radius: 16px; background: {C["mint"] if mint else C["surface"]}; '
            f'display: flex; align-items: center; justify-content: center; font-size: 15px; font-weight: 600">{label}</span>')


def bar():
    return (f'<div style="height: 4px; border-radius: 2px; background: {C["track"]}; overflow: hidden">'
            f'<div style="width: 55%; height: 4px; background: {C["mint"]}"></div></div>')


def sheet(*children):
    return (f'<div aria-hidden="true" style="position: absolute; inset: 0; background: rgba(14,19,32,0.42)"></div>'
            f'<section style="position: absolute; left: 0; right: 0; bottom: 0; box-sizing: border-box; '
            f'padding: 10px 16px 24px; background: {C["background"]}; border-radius: 26px 26px 0 0; display: flex; '
            f'flex-direction: column; gap: 12px">'
            f'<span style="align-self: center; width: 40px; height: 4px; border-radius: 2px; background: {C["line"]}"></span>'
            f'<div style="display: flex; align-items: center; justify-content: space-between">'
            f'<b style="font-family: {DISPLAY}; font-size: 20px">Sauvegarde faite</b>'
            f'<span style="color: {INK2}; display: flex">{CLOSE}</span></div>'
            + ''.join(children) + bar() + '</section>')


def variant_a(locked=False):
    """A white button under the card, the amber sentence between them."""
    return shell('Copie · A', behind('Retenu' if locked else 'Aucun') + sheet(
        saved(locked), *([] if locked else [warning()]), button('Envoyer une copie', mint=False)))


def variant_b(locked=False):
    """The mint button: the sheet's main action (retained, 29 November
    2026)."""
    return shell('Copie · B', behind('Retenu' if locked else 'Aucun') + sheet(
        saved(locked), *([] if locked else [warning()]), button('Envoyer une copie', mint=True)))


def variant_c():
    """A green link at the end of the card, no button."""
    return shell('Copie · C', behind() + sheet(saved(False, link='Envoyer une copie', sentence=True)))


if __name__ == '__main__':
    project = sys.argv[1]
    boards = [
        ('CopieA', variant_a(),
         'A · « Envoyer une copie » en bouton blanc sous la carte, la phrase ambre entre les deux (non retenue)', 0),
        ('CopieB', variant_b(),
         'B · le même bouton en menthe : l’action principale de la feuille (retenue)', 470),
        ('CopieC', variant_c(),
         'C · un lien vert en fin de carte, la phrase ambre dans la carte, sans bouton (non retenue)', 940),
        ('CopieA-mdp', variant_a(locked=True),
         'Pour comparer · A avec un mot de passe : le cadenas, sans phrase ambre (non retenue)', 1530),
        ('CopieB-mdp', variant_b(locked=True),
         'B avec un mot de passe : le cadenas, sans phrase ambre (retenue)', 2000),
    ]
    for name, html, _, _ in boards:
        write(project, name, html)
    if os.path.exists(os.path.join(project, 'canvas.json')):
        place(project, [(n, t, x) for n, _, t, x in boards], y=12100,
              note=('titreCopie', 'Sauvegarde faite · envoyer une copie · B retenue'))
