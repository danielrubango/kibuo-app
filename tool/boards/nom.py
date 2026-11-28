"""The name of an operation (owner's voice note, 28 November 2026; PRODUCT:
the first line of its note names it). Two choices, drawn side by side:
where the « Nom ou note » field sits in the entry (A at the bottom, B under
the amount), and how a named row shows its category (A on the grey line,
B in a small chip).

    python3 tool/boards/nom.py <canvas project folder>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import C, DISPLAY, ICONS, place, shell, svg, write  # noqa: E402

INK, INK2, MUTED = C['ink'], C['inkSecondary'], C['inkMuted']


def head():
    return (f'<header style="display: grid; grid-template-columns: 1fr auto 1fr; align-items: center; min-height: 44px">'
            f'<span style="font-size: 15px; color: {INK2}">Annuler</span>'
            f"<b style=\"font-family: {DISPLAY}; font-size: 17px\">Nouvelle dépense</b>"
            f'<span></span></header>')


def tabs():
    cell = lambda t, on: (f'<span style="flex: 1 1 0; min-height: 40px; border-radius: 12px; display: flex; align-items: center; '
                          f'justify-content: center; font-size: 15px; font-weight: 600; '
                          f'background: {INK if on else "transparent"}; color: {"#FFFFFF" if on else INK}">{t}</span>')
    return (f'<div style="display: flex; gap: 4px; background: {C["surface"]}; border-radius: 16px; padding: 4px">'
            + cell('Dépense', True) + cell('Revenu', False) + cell('Transfert', False) + '</div>')


def amount():
    return (f'<section style="background: {C["debtTint"]}; border: 1.5px solid {C["debtEdge"]}; border-radius: 18px">'
            f'<div style="display: flex; align-items: center; padding: 12px 12px 12px 16px">'
            f"<b style=\"flex: 1 1 auto; font-family: {DISPLAY}; font-size: 34px\">−12 000</b>"
            f'<span style="background: {C["debtEdge"]}; color: {C["debtInk"]}; border-radius: 12px; padding: 6px 10px; '
            f'font-weight: 700; display: flex; align-items: center; gap: 4px">FC{svg("down", 14)}</span></div>'
            f'<div style="height: 1px; background: {C["debtEdge"]}; margin: 0 14px"></div>'
            f'<div style="display: flex; align-items: center; padding: 12px 12px 12px 16px; font-size: 14px">'
            f'<span style="flex: 1 1 auto">Retiré du compte</span><b style="font-size: 14px">12 000 FC</b>'
            f'<span style="color: {C["debtInk"]}; display: flex; margin-left: 4px">{svg("down", 14)}</span></div></section>')


def row(icon, label, value, right='', first=False, tint=None, muted=False):
    sep = '' if first else f'border-top: 1px solid {C["background"]};'
    return (f'<div style="display: flex; align-items: center; gap: 12px; min-height: 54px; {sep}">'
            f'<span style="width: 32px; height: 32px; border-radius: 10px; background: {tint or C["background"]}; display: flex; '
            f'align-items: center; justify-content: center; color: {INK2}">{svg(icon, 18)}</span>'
            f'<span style="flex: 1 1 auto; display: flex; flex-direction: column">'
            f'<span style="font-size: 12px; color: {INK2}">{label}</span>'
            f'<span style="font-size: 15px; font-weight: 600; color: {MUTED if muted else INK}">{value}</span></span>'
            f'<span style="font-size: 13px; color: {INK2}">{right}</span>'
            f'<span style="color: {INK2}; display: flex">{svg("caret", 18)}</span></div>')


def form():
    return (f'<section style="background: {C["surface"]}; border-radius: 18px; padding: 0 14px">'
            + row('phone', 'Compte', 'CCa', 'CDF', first=True)
            + row('wifi', 'Catégorie', 'Internet', tint=C['debtTint'])
            + row('calendar', 'Date', 'Aujourd’hui', '13:05')
            + row('receipt', 'Frais', 'Aucun', muted=True)
            + row('repeat', 'Répéter', 'Jamais', muted=True) + '</section>')


def attachments():
    return (f'<section style="background: {C["surface"]}; border-radius: 18px; padding: 12px 14px; display: flex; '
            f'align-items: center; gap: 10px; font-size: 13px; color: {INK2}">{svg("clip", 16)}Pièces jointes'
            f'<span style="flex: 1 1 auto"></span><b style="color: {C["accent"]}; font-size: 14px">+ Ajouter</b></section>')


def name_field():
    """« Nom ou note »: its first line names the expense."""
    return (f'<section style="background: {C["surface"]}; border-radius: 18px; padding: 12px 16px 14px; display: flex; '
            f'flex-direction: column; gap: 6px">'
            f'<span style="display: flex; align-items: center; gap: 8px; font-size: 13px; color: {INK2}">{svg("lines", 16)}Nom ou note</span>'
            f'<span style="font-size: 16px; font-weight: 600; display: flex; align-items: center">Netflix'
            f'<span style="width: 2px; height: 20px; background: {C["accent"]}; margin-left: 1px"></span></span>'
            f'<span style="font-size: 15px; color: {INK2}">Abonnement de décembre</span>'
            f'<span style="font-size: 12px; color: {MUTED}">La première ligne donne son nom à la dépense.</span></section>')


def note_field():
    """The note alone, empty: an example in grey says it can name the
    expense (owner, 28 November 2026)."""
    return (f'<section style="background: {C["surface"]}; border-radius: 18px; padding: 12px 16px 14px; display: flex; '
            f'flex-direction: column; gap: 6px">'
            f'<span style="display: flex; align-items: center; gap: 8px; font-size: 13px; color: {INK2}">{svg("lines", 16)}Note</span>'
            f'<span style="font-size: 16px; color: {MUTED}">Ex. : Netflix, loyer de la maison…</span></section>')


def save():
    return (f'<div style="min-height: 54px; border-radius: 18px; background: {C["mint"]}; display: flex; align-items: center; '
            f'justify-content: center; font-size: 16px; font-weight: 700">Enregistrer</div>')


def entry(title, name_under_amount, field=None):
    field = field or name_field
    body = head() + tabs() + amount()
    body += (field() + form() + attachments()) if name_under_amount else (form() + attachments() + field())
    return shell(title, body + save())


# ---- the list of operations -------------------------------------------------

OPS = [
    ('Aujourd’hui', '−162 000 FC', [
        ('wifi', 'Netflix', 'Internet', 'CCa · 13:05', '−12 000 FC', C['debtTint'], C['debtInk']),
        ('fork', None, 'Repas', 'Poche · 12:30', '−5 000 FC', C['debtTint'], C['debtInk']),
        ('house', 'Loyer maison Lubumbashi', 'Loyer', 'CCa · 09:00', '−145 000 FC', C['debtTint'], C['debtInk']),
    ]),
    ('Hier', '+100 000 FC', [
        ('cash', None, 'Salaire', 'CCa · 08:15', '+100 000 FC', C['accentTint'], C['accent']),
    ]),
]


def op_row(icon, name, category, rest, amount, tint, ink, chip):
    if name is None:
        # No note: the category stays the title, as today.
        title, second = category, rest
    elif chip:
        title = name
        second = (f'<span style="background: {tint}; color: {ink}; border-radius: 7px; padding: 1px 6px; font-size: 11px; '
                  f'font-weight: 600; margin-right: 6px">{category}</span>{rest}')
    else:
        title, second = name, f'{category} · {rest}'
    return (f'<div style="background: {C["surface"]}; border-radius: 16px; min-height: 64px; box-sizing: border-box; '
            f'padding: 10px 14px 10px 10px; display: flex; align-items: center; gap: 12px">'
            f'<span style="flex: 0 0 44px; height: 44px; border-radius: 14px; background: {tint}; display: flex; '
            f'align-items: center; justify-content: center; color: {ink}">{svg(icon, 22)}</span>'
            f'<span style="flex: 1 1 auto; min-width: 0; display: flex; flex-direction: column; gap: 2px">'
            f'<span style="font-size: 15px; font-weight: 500; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">{title}</span>'
            f'<span style="font-size: 13px; color: {INK2}; display: flex; align-items: center; white-space: nowrap">{second}</span></span>'
            f'<b style="font-size: 15px; color: {ink}; white-space: nowrap">{amount}</b></div>')


def listing(title, chip):
    body = (f'<header style="display: flex; align-items: center; justify-content: space-between; min-height: 44px">'
            f"<h1 style=\"margin: 0; font-family: {DISPLAY}; font-size: 24px\">Novembre <span style=\"color: {MUTED}\">2026</span></h1>"
            f'<span style="display: flex; gap: 16px; color: {INK2}">{svg("lines", 22)}</span></header>')
    for day, total, items in OPS:
        rows = ''.join(op_row(*it, chip=chip) for it in items)
        body += (f'<div style="display: flex; flex-direction: column; gap: 8px">'
                 f'<span style="display: flex; justify-content: space-between; font-size: 13px; font-weight: 600; '
                 f'color: {INK2}; padding: 0 4px">{day}<span>{total}</span></span>{rows}</div>')
    return shell(title, body, nav='Opérations')


if __name__ == '__main__':
    project = sys.argv[1]
    boards = [
        ('NomSaisieA', entry('Nom · saisie A', False),
         'Saisie A · « Nom ou note » reste en bas, à la place de Note (non retenue)', 0),
        ('NomSaisieB', entry('Nom · saisie B', True),
         'Saisie B · « Nom ou note » monte sous le montant (non retenue)', 470),
        ('NomSaisieC', entry('Nom · saisie C', False, note_field),
         'Saisie C · la note seule, à sa place ; un exemple en grisé dit qu’elle peut nommer la dépense (retenue)', 2120),
        ('NomLigneA', listing('Nom · ligne A', False),
         'Ligne A · le nom en titre, la catégorie sur la ligne grise (retenue)', 1060),
        ('NomLigneB', listing('Nom · ligne B', True),
         'Ligne B · le nom en titre, la catégorie dans une petite pastille (non retenue)', 1530),
    ]
    for name, html, _, _ in boards:
        write(project, name, html)
    if os.path.exists(os.path.join(project, 'canvas.json')):
        place(project, [(n, t, x) for n, _, t, x in boards], y=10800,
              note=('titreNom', 'Le nom d’une opération · saisie C et ligne A retenues'))
