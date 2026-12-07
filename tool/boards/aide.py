"""Aide et support (PRODUCT, version 0.5; owner, 5 December 2026): the page
of canvas AideSupport with « Nous écrire » by e-mail only, to
contact@kibuo.app, then the three ways to open an answer (A a page, B a
sheet, C unfolded under its question) and « Toutes les questions », sorted
by theme. A retained (owner, 7 December 2026), with « Ouvrir les projets »
as a link and, where it helps, a capture of kibuo or an animation: A1 and A2,
drawn from real captures of the app.

    python3 tool/boards/aide.py <canvas project folder> [<captures folder>]

The captures folder holds the help's French captures (plus.png,
projects.png…), drawn at 390 × 844 by the scenes of tool/help_captures/:

    flutter test --update-goldens tool/help_captures/plus_test.dart

then tool/screens_out/help/fr-clair as the folder.
"""
import base64
import json
import os
import subprocess
import sys
import tempfile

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


# A retained, 7 December 2026: the answer as a page, « Ouvrir les projets ›»
# as a link at its end, and, where it helps, a capture or an animation.

#: A capture of kibuo, shown at 60 % in the answer (234 × 506).
SCALE = 0.6
SHOT_W, SHOT_H = round(390 * SCALE), round(844 * SCALE)
#: Seconds for the three images of an animation, one after the other.
CYCLE = 7.5

#: The animation of « Mettre de côté »: each capture, where the finger goes
#: in the capture's points (390 × 844), and what the step shows. The finger
#: stays beside a label when its row or button leaves room, so it reads.
STEPS = [
    ('plus', (230, 265), 'Plus › Projets'),
    ('projects', (325, 382), '« Mettre de côté » sur la carte'),
    ('project-sheet', (290, 713), 'Le montant, puis « Mettre de côté »'),
]
ANSWER_A1 = [
    'Créez le projet dans Plus › Projets : son nom, son objectif et le compte qui garde l’argent. '
    'La date est facultative.',
    'Puis touchez « Mettre de côté » sur sa carte. L’argent reste sur le compte, mais il est réservé au '
    'projet : il ne compte plus dans Disponible.',
    'Avec une date, kibuo vous propose un plan, une part par semaine, quinzaine ou mois, et vous le rappelle.',
]
QUESTION_A2 = FREQUENT[4]
ANSWER_A2 = [
    'Ouvrez Plus › Réglages › Devises, puis touchez la devise.',
    'Tapez le nouveau taux, puis touchez « Enregistrer le taux ».',
    'Les opérations déjà enregistrées gardent leur taux ; les suivantes prennent le nouveau.',
]


def rgba(color, alpha):
    r, g, b = (int(color[i:i + 2], 16) for i in (1, 3, 5))
    return f'rgba({r},{g},{b},{alpha})'


CSS = (
    f'.shot{{position:relative;width:{SHOT_W}px;height:{SHOT_H}px;flex:0 0 auto;border-radius:20px;'
    f'overflow:hidden;border:1px solid {C["line"]};background:{C["background"]};'
    f'box-shadow:0 6px 18px rgba(14,19,32,.10)}}'
    '.shot img{position:absolute;left:0;top:0;width:100%;height:100%;display:block}'
    '.frame{position:absolute;inset:0}'
    f'.moving .frame{{opacity:0;animation:show {CYCLE}s infinite both}}'
    f'.dot{{position:absolute;width:22px;height:22px;box-sizing:border-box;border-radius:50%;'
    f'background:{rgba(C["accent"], .16)};border:2px solid {C["accent"]}}}'
    f'.ring{{position:absolute;width:36px;height:36px;box-sizing:border-box;border-radius:50%;'
    f'border:2px solid {C["accent"]};animation:pulse 1.25s ease-out infinite}}'
    '.steps{display:flex;gap:6px;justify-content:center}'
    f'.steps i{{width:7px;height:7px;border-radius:50%;background:{C["lineStrong"]};'
    f'animation:step {CYCLE}s infinite both}}'
    '@keyframes show{0%{opacity:0}4%{opacity:1}33%{opacity:1}37%{opacity:0}100%{opacity:0}}'
    f'@keyframes step{{0%{{background:{C["lineStrong"]}}}4%{{background:{C["accent"]}}}'
    f'33%{{background:{C["accent"]}}}37%{{background:{C["lineStrong"]}}}100%{{background:{C["lineStrong"]}}}}}'
    '@keyframes pulse{0%{transform:scale(.6);opacity:.9}100%{transform:scale(1.6);opacity:0}}'
)


def styled(html):
    """The board with the styles of captures and animations."""
    return html.replace('<style>body{margin:0}</style>', '<style>body{margin:0}' + CSS + '</style>')


def jpeg(png):
    """The capture at twice its size in the answer, as JPEG, to keep the
    boards light."""
    out = os.path.join(tempfile.mkdtemp(), 'c.jpg')
    subprocess.run(['sips', '-z', str(SHOT_H * 2), str(SHOT_W * 2), png, '--out', out + '.png'], check=True,
                   capture_output=True)
    subprocess.run(['sips', '-s', 'format', 'jpeg', '-s', 'formatOptions', '80', out + '.png', '--out', out],
                   check=True, capture_output=True)
    return 'data:image/jpeg;base64,' + base64.b64encode(open(out, 'rb').read()).decode()


def finger(x, y):
    """Where to touch: a green dot, and a ring that widens from it."""
    cx, cy = x * SCALE, y * SCALE
    return (f'<span class="ring" style="left: {cx - 18:.0f}px; top: {cy - 18:.0f}px"></span>'
            f'<span class="dot" style="left: {cx - 11:.0f}px; top: {cy - 11:.0f}px"></span>')


def delay(i, n):
    """Image i of n shows in turn; the first already there when the page
    opens."""
    return f'animation-delay: {i * CYCLE / n - 0.4:.2f}s'


def shot(folder, frames):
    """One capture, still; or several, an animation that loops, each with
    the finger where to touch and a dot per step under it."""
    moving = len(frames) > 1
    images = ''.join(
        f'<span class="frame" style="{delay(i, len(frames)) if moving else ""}">'
        f'<img src="{jpeg(os.path.join(folder, name + ".png"))}" alt="">{finger(*at) if at else ""}</span>'
        for i, (name, at, _) in enumerate(frames))
    steps = ('<span class="steps">' + ''.join(f'<i style="{delay(i, len(frames))}"></i>'
                                              for i in range(len(frames))) + '</span>') if moving else ''
    return (f'<span style="display: flex; flex-direction: column; align-items: center; gap: 10px; '
            f'padding: 4px 0">'
            f'<span class="shot{" moving" if moving else ""}">{images}</span>{steps}</span>')


def fr(text):
    """French spacing: no line break inside « », nor before : ; ?"""
    for a, b in [('« ', '«\u00a0'), (' »', '\u00a0»'), (' :', '\u00a0:'), (' ;', '\u00a0;'), (' ?', '\u00a0?')]:
        text = text.replace(a, b)
    return text


def answer(paragraphs, figure, after, link):
    """The answer in its card, the figure after the paragraph it shows, and
    the link to the right screen at its end."""
    parts = ''
    for i, text in enumerate(paragraphs):
        parts += f'<span>{fr(text)}</span>' + (figure if i == after else '')
    parts += (f'<b style="display: flex; align-items: center; min-height: 44px; margin: -4px 0 -10px; '
              f'font-size: 15px; font-weight: 600; color: {C["accent"]}">{link} ›</b>')
    return (f'<div style="background: {C["surface"]}; border-radius: 18px; padding: 16px; display: flex; '
            f'flex-direction: column; gap: 10px; font-size: 15px; line-height: 22px">{parts}</div>')


def answer_page(question_text, card):
    return (head()
            + f'<b style="font-family: {DISPLAY}; font-size: 22px; line-height: 28px; font-weight: 700; '
              f'padding: 0 4px">{fr(question_text)}</b>'
            + card + note(fr('Une autre question ? Écrivez-nous à contact@kibuo.app.')))


def variant_a1(folder, h):
    """A1: the answer with an animation, three captures one after the
    other, the finger where to touch."""
    return styled(shell('Aide · A1', answer_page(
        QUESTION, answer(ANSWER_A1, shot(folder, STEPS), 1, 'Ouvrir les projets')), h=h))


def variant_a2(folder, h):
    """A2: the answer with one capture, still: the screen as it will be
    seen, no finger."""
    return styled(shell('Aide · A2', answer_page(
        QUESTION_A2, answer(ANSWER_A2, shot(folder, [('rate-sheet', None, '')]), 1, 'Ouvrir les devises')),
        h=h))


def steps_board(folder, w, h):
    """The three images of A1's animation side by side, with their step."""
    columns = ''.join(
        f'<div style="display: flex; flex-direction: column; align-items: center; gap: 12px; width: {SHOT_W}px">'
        f'{shot(folder, [(name, at, text)])}'
        f'<span style="font-size: 13px; line-height: 18px; color: {INK2}; text-align: center">'
        f'<b style="color: {INK}">{i + 1}</b> · {text}</span></div>'
        for i, (name, at, text) in enumerate(STEPS))
    return styled(shell('Aide · A1, les étapes',
                        f'<div style="display: flex; gap: 28px; justify-content: center; padding-top: 8px">'
                        f'{columns}</div>', w=w, h=h))


if __name__ == '__main__':
    project = sys.argv[1]
    folder = sys.argv[2] if len(sys.argv) > 2 else None
    # Heights measured with render.sh: C and the whole list are taller than
    # a phone screen, drawn whole rather than cut.
    boards = [
        ('AidePage', shell('Aide et support', page()),
         'Aide et support · « Nous écrire » par e-mail seul, contact@kibuo.app (5 décembre) ; sans barre du bas, '
         'comme À propos (validée le 7 décembre)', 0, 844),
        ('AideA', variant_a(), 'A · la réponse en page : la question en titre, le bouton vers le bon écran '
         '(retenue le 7 décembre, avec un lien à la place du bouton : voir A1 et A2)', 470, 844),
        ('AideB', variant_b(), 'B · la réponse en feuille, par-dessus la page (non retenue)', 940, 844),
        ('AideC', variant_c(h=900), 'C · la réponse dépliée sous sa question, sans quitter la page (non retenue)',
         1410, 900),
        ('AideToutes', shell('Toutes les questions', every_question(), h=1320),
         'Toutes les questions · rangées par thème (liste proposée le 5 décembre, validée le 7)', 1880, 1320),
    ]
    retained = [
        ('AideA1', lambda h: variant_a1(folder, h),
         'A1 · une réponse avec une animation : de vraies captures de kibuo l’une après l’autre, un rond vert où '
         'toucher ; « Ouvrir les projets › » en lien (retenue, validée le 7 décembre)', 2350, 390, 1060),
        ('AideA2', lambda h: variant_a2(folder, h),
         'A2 · une réponse avec une capture : l’écran tel qu’on le verra, sans rond (retenue, validée le 7 décembre)', 2820, 390, 980),
        ('AideA1-etapes', lambda h: steps_board(folder, 830, h),
         'A1 · les trois images de l’animation, 2,5 s chacune, en boucle (validée le 7 décembre)', 3290, 830, 600),
    ] if folder else []
    for name, html, _, _, _ in boards:
        write(project, name, html)
    for name, draw, _, _, _, h in retained:
        write(project, name, draw(h))
    if os.path.exists(os.path.join(project, 'canvas.json')):
        place(project, [(n, t, x) for n, _, t, x, _ in boards], y=25400,
              note=('titreAide', 'Aide et support · la page, puis une réponse : A page, B feuille, C dépliée · '
                                 'A retenue, avec un lien, une capture ou une animation (A1, A2)'))
        for name, _, title, x, h in boards:
            if h != 844:
                place(project, [(name, title, x)], y=25400, h=h)
        for name, _, title, x, w, h in retained:
            place(project, [(name, title, x)], y=25400, w=w, h=h)
        # The title spans the whole row, A1 and its steps included.
        if retained:
            canvas_path = os.path.join(project, 'canvas.json')
            canvas = json.load(open(canvas_path))
            canvas['notes']['titreAide']['maxW'] = max(x + w for _, _, _, x, w, _ in retained)
            json.dump(canvas, open(canvas_path, 'w'), ensure_ascii=False, indent=1)
