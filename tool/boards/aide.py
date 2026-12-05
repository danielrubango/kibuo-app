"""Aide et support (PRODUCT, version 0.5; owner, 5 December 2026): the page
of canvas AideSupport with « Nous écrire » by e-mail only, to
contact@kibuo.app, then the three ways to open an answer (A a page, B a
sheet, C unfolded under its question) and « Toutes les questions », sorted
by theme.

    python3 tool/boards/aide.py <canvas project folder>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import C, DISPLAY, place, shell, svg, write  # noqa: E402

INK, INK2 = C['ink'], C['inkSecondary']
LINE = 'border-top: 1px solid ' + C['background'] + ';'

MAIL = ('<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.9" '
        'stroke-linecap="round" stroke-linejoin="round"><path d="M3 6h18v12H3zM3 7l9 6 9-6"/></svg>')
CLOSE = ('<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" '
         'stroke-linecap="round"><path d="M6 6l12 12M18 6L6 18"/></svg>')

#: The five questions of the page, in the order of canvas AideSupport; the
#: last one for every currency, not only the franc (proposed 5 December).
FREQUENT = [
    'Que veut dire « Disponible » ?',
    'Comment mettre de l’argent de côté pour un projet ?',
    'Mes données sont-elles envoyées quelque part ?',
    'J’ai oublié mon code : que faire ?',
    'Comment changer un taux de change ?',
]

#: Every question, by theme (proposed to the owner on 5 December 2026).
ALL = [
    ('Pour commencer', [
        'Que veut dire « Disponible » ?',
        'Faut-il internet pour utiliser kibuo ?',
        'Mes données sont-elles envoyées quelque part ?',
    ]),
    ('Comptes et taux', [
        'Mon solde n’est pas juste : comment le corriger ?',
        'Comment changer un taux de change ?',
    ]),
    ('Opérations et budgets', [
        'Comment répéter une opération chaque mois ?',
        'Qu’est-ce qu’un brouillon ?',
        'Comment marche un budget ?',
        'Comment changer le début du mois ?',
    ]),
    ('Dettes et projets', [
        'Comment noter une dette, ou l’argent qu’on me doit ?',
        'Comment mettre de l’argent de côté pour un projet ?',
    ]),
    ('Sauvegarde', [
        'Comment changer de téléphone sans rien perdre ?',
        'J’ai changé le mot de passe des sauvegardes : et les anciennes ?',
        'Que se passe-t-il si je désinstalle kibuo ?',
        'Comment exporter mes opérations vers un tableur ?',
    ]),
    ('Code et sécurité', [
        'J’ai oublié mon code : que faire ?',
    ]),
]

#: The answer drawn in A, B and C (PRODUCT, Projets).
QUESTION = FREQUENT[1]
ANSWER = [
    'Créez le projet dans Plus › Projets : son nom, son objectif et le compte qui garde l’argent. '
    'La date est facultative.',
    'Puis, sur sa fiche, touchez « Mettre de côté ». L’argent reste sur le compte, mais il est réservé '
    'au projet : il ne compte plus dans Disponible.',
    'Avec une date, kibuo vous propose un plan, une part par semaine, quinzaine ou mois, et vous le rappelle.',
]
ACTION = 'Ouvrir les projets'

FOOT = ('Votre message part depuis votre téléphone. kibuo n’envoie aucune de vos données ; '
        'joignez une capture si elle aide.')


def head(title=None):
    """The top of a page pushed from Plus: back, then its title."""
    name = (f'<b style="font-family: {DISPLAY}; font-size: 22px; font-weight: 700">{title}</b>' if title else '')
    return (f'<header style="display: flex; align-items: center; gap: 4px; min-height: 44px">'
            f'<span style="width: 44px; height: 44px; flex: 0 0 44px; margin-left: -10px; display: flex; '
            f'align-items: center; justify-content: center">{svg("back", 24)}</span>{name}</header>')


def section(title):
    return f'<span style="font-size: 13px; font-weight: 600; color: {INK2}; padding: 0 4px">{title}</span>'


def question(text, first, opened=False):
    """One question of a card; [opened] unfolds its answer under it (C)."""
    caret = svg('up' if opened else 'caret', 18, C['lineStrong'], 2)
    line = (f'<span style="display: flex; align-items: center; gap: 12px; min-height: 56px">'
            f'<span style="flex: 1 1 auto; min-width: 0; padding: 10px 0; font-size: 15px; line-height: 20px; '
            f'font-weight: {600 if opened else 500}">{text}</span>'
            f'<span style="display: flex">{caret}</span></span>')
    if opened:
        words = ''.join(f'<span>{p}</span>' for p in ANSWER)
        line += (f'<span style="display: flex; flex-direction: column; gap: 8px; padding: 0 30px 4px 0; '
                 f'font-size: 14px; line-height: 20px; color: {INK2}">{words}</span>'
                 f'<b style="display: flex; align-items: center; min-height: 44px; font-size: 14px; font-weight: 600; '
                 f'color: {C["accent"]}">{ACTION} ›</b>')
    return f'<span style="display: flex; flex-direction: column; {"" if first else LINE}">{line}</span>'


def questions(texts, opened=None):
    return (f'<div style="background: {C["surface"]}; border-radius: 18px; padding: 2px 14px; display: flex; '
            f'flex-direction: column">'
            + ''.join(question(t, i == 0, t == opened) for i, t in enumerate(texts)) + '</div>')


def all_link():
    return (f'<span style="min-height: 44px; display: flex; align-items: center; justify-content: center; '
            f'font-size: 14px; font-weight: 600; color: {C["accent"]}">Toutes les questions</span>')


def mail():
    """« Nous écrire »: the e-mail alone, no WhatsApp for now (owner,
    5 December 2026)."""
    return (f'<div style="background: {C["surface"]}; border-radius: 18px; padding: 2px 14px">'
            f'<span style="min-height: 56px; display: flex; align-items: center; gap: 12px">'
            f'<span style="width: 36px; height: 36px; flex: 0 0 36px; border-radius: 12px; background: {C["background"]}; '
            f'color: {INK2}; display: flex; align-items: center; justify-content: center">{MAIL}</span>'
            f'<span style="flex: 1 1 auto; display: flex; flex-direction: column; gap: 1px">'
            f'<span style="font-size: 15px; font-weight: 500">E-mail</span>'
            f'<span style="font-size: 12px; color: {INK2}">contact@kibuo.app</span></span>'
            f'<span style="display: flex">{svg("caret", 18, C["lineStrong"], 2)}</span></span></div>')


def note(text):
    return f'<span style="font-size: 12px; line-height: 17px; color: {INK2}; padding: 0 4px">{text}</span>'


def page(opened=None):
    """Plus › Aide et support, without the bottom bar, as À propos."""
    return (head('Aide et support') + section('Questions fréquentes') + questions(FREQUENT, opened)
            + all_link() + section('Nous écrire') + mail() + note(FOOT))


def answer_card():
    words = ''.join(f'<span>{p}</span>' for p in ANSWER)
    return (f'<div style="background: {C["surface"]}; border-radius: 18px; padding: 16px; display: flex; '
            f'flex-direction: column; gap: 10px; font-size: 15px; line-height: 22px">{words}</div>')


def button(label):
    return (f'<span style="min-height: 48px; border-radius: 16px; background: {C["surface"]}; display: flex; '
            f'align-items: center; justify-content: center; font-size: 15px; font-weight: 600">{label}</span>')


def variant_a():
    """A: a page; the question as its title, the answer in a white card, the
    button to the right screen, and where to write."""
    return shell('Aide · A', head()
                 + f'<b style="font-family: {DISPLAY}; font-size: 22px; line-height: 28px; font-weight: 700; '
                   f'padding: 0 4px">{QUESTION}</b>'
                 + answer_card() + button(ACTION)
                 + note('Une autre question ? Écrivez-nous à contact@kibuo.app.'))


def variant_b():
    """B: a sheet over the page, the same answer and button."""
    sheet = (f'<div aria-hidden="true" style="position: absolute; inset: 0; background: rgba(14,19,32,0.42)"></div>'
             f'<section style="position: absolute; left: 0; right: 0; bottom: 0; box-sizing: border-box; '
             f'padding: 10px 16px 24px; background: {C["background"]}; border-radius: 26px 26px 0 0; display: flex; '
             f'flex-direction: column; gap: 12px">'
             f'<span style="align-self: center; width: 40px; height: 4px; border-radius: 2px; background: {C["line"]}"></span>'
             f'<div style="display: flex; align-items: flex-start; justify-content: space-between; gap: 12px">'
             f'<b style="font-family: {DISPLAY}; font-size: 20px; line-height: 26px">{QUESTION}</b>'
             f'<span style="color: {INK2}; display: flex; padding-top: 2px">{CLOSE}</span></div>'
             + answer_card() + button(ACTION) + '</section>')
    return shell('Aide · B', page() + sheet)


def variant_c(h=844):
    """C: the answer unfolds under its question, on the page itself."""
    return shell('Aide · C', page(opened=QUESTION), h=h)


def every_question():
    """« Toutes les questions », by theme, each opening as the variant
    chosen."""
    groups = ''.join(
        f'<div style="display: flex; flex-direction: column; gap: 8px; margin-top: 6px">{section(title)}'
        f'{questions(texts)}</div>'
        for title, texts in ALL)
    return head('Toutes les questions') + groups


if __name__ == '__main__':
    project = sys.argv[1]
    # Heights measured with render.sh: C and the whole list are taller than
    # a phone screen, drawn whole rather than cut.
    boards = [
        ('AidePage', shell('Aide et support', page()),
         'Aide et support · « Nous écrire » par e-mail seul, contact@kibuo.app (5 décembre) ; sans barre du bas, '
         'comme À propos', 0, 844),
        ('AideA', variant_a(), 'A · la réponse en page : la question en titre, le bouton vers le bon écran', 470, 844),
        ('AideB', variant_b(), 'B · la réponse en feuille, par-dessus la page', 940, 844),
        ('AideC', variant_c(h=900), 'C · la réponse dépliée sous sa question, sans quitter la page', 1410, 900),
        ('AideToutes', shell('Toutes les questions', every_question(), h=1320),
         'Toutes les questions · rangées par thème (liste proposée le 5 décembre)', 1880, 1320),
    ]
    for name, html, _, _, _ in boards:
        write(project, name, html)
    if os.path.exists(os.path.join(project, 'canvas.json')):
        place(project, [(n, t, x) for n, _, t, x, _ in boards], y=25400,
              note=('titreAide', 'Aide et support · la page, puis une réponse : A page, B feuille, C dépliée'))
        for name, _, title, x, h in boards:
            if h != 844:
                place(project, [(name, title, x)], y=25400, h=h)
