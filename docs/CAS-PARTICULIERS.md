# Cas particuliers

Les cas limites, ceux que les données réelles finissent par trouver. Chacun renvoie au test qui le couvre, ou porte « à couvrir ». La liste vient de la demande du propriétaire du 29 novembre 2026 : « tester les cas particuliers, afin de s'assurer que tout est dans la logique des choses » (rétro [2026-11-29-cas-particuliers](retros/2026-11-29-cas-particuliers.md)).

**À chaque étape**, dire quels cas elle touche, et les couvrir par un test écrit d'abord. Un cas trouvé en route, sur l'émulateur ou sur le téléphone du propriétaire, s'ajoute ici avec son test.

**Fuseaux horaires** : `tool/check.sh` lance toute la suite à l'heure de Lubumbashi (UTC+2, celle des utilisateurs), puis `test/domain` et `test/data` à l'heure de New York (UTC−5), de l'autre côté du temps universel. Le Mac est, lui, à l'heure de Dubaï (UTC+4) ; l'émulateur, comme le téléphone du propriétaire, à celle de Lubumbashi (`-timezone Africa/Lubumbashi` au lancement, depuis le 29 novembre 2026).

## Catégories

| Cas | Test |
|---|---|
| L'ordre choisi tient, et une nouvelle catégorie vient encore après | `test/data/category_repository_test.dart` « the categories keep the order they are given » |
| Une sous-catégorie déplacée emporte ses dépenses passées dans le budget de sa nouvelle catégorie, et les retire de l'ancienne (propriétaire, 10 décembre 2026) | `test/budgets_screen_test.dart` « a moved subcategory takes its past expenses to its new budget » |
| Une sous-catégorie ne passe que dans une catégorie de son onglet : ni dans les revenus pour une dépense, ni sous une sous-catégorie, ni dans une catégorie retirée ; une catégorie ne devient pas une sous-catégorie | `test/data/category_repository_test.dart` « a subcategory moves only into a category of its own tab » |
| « Annuler » remet la sous-catégorie à sa place d'avant, parmi celles de son ancienne catégorie | `test/data/category_repository_test.dart` « a subcategory moves to the end of another category, with its colour, and goes back to its place » |
| L'ordre et une sous-catégorie déplacée reviennent avec une sauvegarde | `test/data/restore_test.dart` « the order of the categories and a moved subcategory come back » |
| Une sous-catégorie retirée garde ses dépenses dans le budget de sa catégorie, mois passés compris (trouvé le 10 décembre 2026 : elles en sortaient) | `test/budgets_screen_test.dart` « a removed subcategory still counts in its category's budget » |
| Dans l'Aperçu, une sous-catégorie retirée reste sous sa catégorie, et sa page la nomme (elle faisait une ligne « — ») | `test/overview_screen_test.dart` « a removed subcategory stays under its category » |
| Une catégorie retirée garde son nom pour ce qu'elle a déjà dans l'Aperçu, jamais parmi les choix ; les catégories des dettes n'y entrent pas | `test/data/category_repository_test.dart` « every category, removed ones too, names what operations noted » |

## Comptes et soldes

| Cas | Test |
|---|---|
| Un compte créé juste après minuit : son départ tombait à minuit en temps universel (02:00 à Lubumbashi), et ce qui était noté avant n'y comptait pas | `test/data/account_repository_test.dart` « noted just after midnight, the day an account opens: it counts » |
| Une opération datée avant le départ du compte : elle compte, le départ recule jusqu'à elle | `test/data/account_repository_test.dart` « an account's moves add up to its balance » ; `test/data/transaction_repository_test.dart` « the account’s balance follows all its operations » |
| Un transfert daté avant le départ du compte qui le reçoit | `test/data/transaction_repository_test.dart` « before the receiving account’s start, it reaches it all the same » |
| Un brouillon, une opération ignorée ou supprimée : hors du solde | `test/data/account_repository_test.dart` « an account's moves add up to its balance » |
| Des suites d'opérations tirées au hasard, autour de minuit et du départ des comptes : le solde est le départ plus chaque opération | `test/data/balance_scenarios_test.dart` |
| Le solde d'un compte, ses mouvements dans l'Aperçu et sa page : une seule règle | `test/data/account_repository_test.dart` « an account's moves add up to its balance » ; `test/overview_screen_test.dart` « I open Patrimoine… » |

## Découvert

| Cas | Test |
|---|---|
| Sans découvert, le solde s'arrête à zéro | `test/domain/overdraft_test.dart` « without overdraft, the balance stops at zero » |
| Découvert permis sans limite, ou limite à 0 | `test/domain/overdraft_test.dart` « allowed with no limit, or a limit of 0: no floor » |
| Une opération datée avant le départ du compte compte aussi pour le plancher | `test/overdraft_check_test.dart` « before the account’s start, an operation counts like any other » |
| Un emprunt noté juste après minuit, puis dépensé : le plancher voit les deux | `test/data/account_repository_test.dart` « borrowed just after midnight, then spent: the floor sees both » |
| Une sortie passe exactement quand le solde reste à zéro ou au-dessus | `test/data/balance_scenarios_test.dart` |
| Une récurrence qui passerait sous le plancher devient un brouillon | `test/data/recurring_repository_test.dart` « an expense that would go below the floor becomes a draft » |
| La sortie de −510 $ du téléphone du propriétaire (29 novembre 2026) : notée à 01:07 le 28, avant le départ de Poche (02:00), elle ne comptait ni n'était vérifiée ; sa date changée au 29, l'ancienne règle la refusait (« 0,00 $ disponibles sur Poche », les emprunts ne comptant pas) et ne passait qu'avec le découvert autorisé par « Autoriser » | `test/data/account_repository_test.dart` « a date changed, on either side of the start: the balance stays » |
| Une opération dont on change la date, de part et d'autre du départ d'un compte : le solde ne bouge pas, le plancher ne refuse rien de plus, et avant le départ, le départ recule | `test/data/account_repository_test.dart` « a date changed, on either side of the start: the balance stays » |
| Une opération de dette (« Emprunté à … », « Remboursé à … ») déplacée vers un compte qui ne peut pas la payer : refusée, avec le message de la saisie (« 0 FC disponibles sur Essai ») | `test/debt_operation_test.dart` « a repayment moved to an account that cannot pay: refused » |

## Dates et heures

| Cas | Test |
|---|---|
| « Aujourd'hui » dure jusqu'à minuit ; une opération à minuit va au jour suivant | `test/domain/overview_period_test.dart` « Aujourd’hui is today until midnight; back is the day before » ; `test/domain/overview_totals_test.dart` « an operation at midnight goes to the new day » |
| Un début de mois autre que le 1er, y compris à cheval sur l'année | `test/domain/overview_period_test.dart` « 1 mois is the budget month, from the month start day » ; `test/domain/budget_period_test.dart` « January from the 25th starts in December of the year before » |
| Le 31 dans un mois plus court, pour une récurrence | `test/domain/schedule_test.dart` « the 31st falls on the last day of shorter months, then comes back » |
| Une opération datée plus tard devient prévue ; une opération enregistrée ne passe pas dans le futur | `test/future_entry_test.dart` « dated later: planned, not saved, never refused » |
| Un autre jour propose 12:00 ; l'heure se change seule | `test/entry_screen_test.dart` « the time is touched on its own; another day starts at noon » |
| L'heure d'une opération de dette se change seule, dans sa petite feuille | `test/debt_operation_test.dart` « a debt’s operation: its time changes on its own » |
| Rembourser un autre jour qu'aujourd'hui propose 12:00 ; l'heure se change seule | `test/debt_operation_test.dart` « a repayment on another day starts at noon; its time alone » |
| L'app en français sur un téléphone réglé en 12 heures : l'horloge est en 24 heures, et « 8 » tapé après midi donnait 20:00 (« 14 » était refusé). Toute horloge s'ouvre par `showKibuoClock`, et `tool/check.sh` refuse l'horloge nue de Flutter (29 novembre 2026, vu sur l'émulateur, en anglais) | `test/debt_operation_test.dart` « a repayment on another day starts at noon; its time alone » |
| Des jours comptés sur le calendrier, pas en heures | `test/domain/backup_rules_test.dart` « counts days on the calendar, not hours » |
| Une saisie à cheval sur un changement d'heure (il n'y en a pas en RD Congo, mais à New York) | à couvrir |

## Devises et montants

| Cas | Test |
|---|---|
| Une devise sans centimes : 12,50 $ devient 12 FC | `test/keypad_typing_test.dart` « another currency keeps the digits, cut to its decimals » ; `test/entry_screen_test.dart` « another currency keeps the digits, without its cents » |
| Pas encore de taux : « Enregistrer » déplie le décompte sur le taux | `test/entry_screen_test.dart` « no rate yet: saving opens the details on the rate » |
| Changer de compte garde le montant et sa devise | `test/entry_screen_test.dart` « another account keeps the amount and its currency » |
| Un montant sans taux reste hors des totaux, et le total le dit | `test/domain/overview_totals_test.dart` « an amount without a rate is left out, and the total says so » |
| Un compte créé dans une autre devise avec son taux compte dans « Disponible » (150 000 FC et 120 $ à 2 850 FC font 492 000 FC), et ce taux devient celui de la devise | `test/first_launch_test.dart` « step 3: other accounts, each with its rate, all count in Disponible » |
| Un compte dans la devise principale ne demande pas de taux ; un autre compte dans une devise qui en a déjà un le montre rempli, et le laisser tel quel n'en enregistre pas de nouveau ; laissé vide, le compte reste hors des totaux (« Pas de taux ») | vu sur l'émulateur le 2 décembre 2026 (livraison 1 du premier lancement) |

## Dettes

| Cas | Test |
|---|---|
| Une dette ancienne, sans compte : aucune opération | `test/data/debt_repository_test.dart` « an old debt, without an account: no operation » |
| Un emprunt propose le compte où de l'argent est entré en dernier | `test/debts_screen_test.dart` « a borrowing proposes the account money last came into » |
| Deux dettes envers la même personne, notées la même minute | à couvrir |

## Export CSV

Décidé le 29 novembre 2026 (PRODUCT, Export CSV). Les tests du fichier sont dans `test/domain/csv_export_test.dart`, sauf mention contraire.

| Cas | Test |
|---|---|
| Tout exporter : les lignes de chaque compte retombent sur son solde (son départ, les frais, un transfert entre devises, une dette et son remboursement, une opération datée avant le départ, un compte archivé), sans opération ignorée ni supprimée | `test/data/export_source_test.dart` « everything exported: each account's lines add up to its balance » ; `test/export_screen_test.dart` |
| Un transfert fait deux lignes, une par compte, et compte pour une opération ; un seul compte choisi garde sa ligne | « a transfer makes two lines, one per account, and one operation » ; « the chosen accounts only: a transfer keeps the chosen side's line, and still counts » |
| Le départ d'un compte ouvre ses lignes quand il tombe dans la période ; un départ à zéro n'a pas de ligne, et un départ n'est pas une opération | « each account's start opens its lines in the period, unless it is zero; with everything, the lines add up to the balance » |
| Une opération à minuit va au jour suivant ; la période s'arrête à aujourd'hui | « the period runs to midnight; an operation at midnight goes to the next day » |
| « Ce mois-ci » et « Cette année » avec un début de mois autre que le 1er, à cheval sur l'année | « this month and this year follow the month start, across the year » |
| Un brouillon qui attend son taux n'a pas encore de montant : ses deux montants restent vides | « drafts only when asked; a draft waiting for its rate has no amount » ; « drafts marked « Brouillon »; a draft waiting for its rate shows no amount » |
| Un montant avec des centimes dans une devise affichée sans (le franc) : les centimes restent | « amounts: their cents when the currency shows them, or when they have some; never a space or a symbol » |
| Pas de taux vers la devise principale : « Montant en CDF » vide | « in English: « , » and a decimal point; no rate, no main amount » |
| Une note ou un nom qui commence par =, +, - ou @ prend une apostrophe, pour qu'un tableur ne le lise pas comme une formule ; un « ; », des guillemets ou un retour à la ligne restent dans leur case | « a text a spreadsheet would run gets an apostrophe; separators, quotes and new lines stay inside quotes » |

## Sauvegardes

| Cas | Test |
|---|---|
| « Envoyer une copie » remet au menu de partage le fichier même que le dossier a reçu (chiffré quand la sauvegarde l'est), puis kibuo efface sa copie | `test/backup_sheet_test.dart` « a copy sent: the share menu gets the file the folder got, then kibuo keeps none » |
| Sauvegarde automatique allumée sans dossier : au retour du sélecteur d'Android, kibuo et l'écran Sauvegarde en demandent chacun une ; une seule se fait, et aucun échec n'est dit ni gardé (vu sur l'émulateur le 2 décembre 2026) | `test/auto_backup_test.dart` « two asked at once: one backup, and no failure said or kept » |
| Une sauvegarde manuelle, ou la copie d'avant restauration, faite pendant une automatique : les deux fichiers sont entiers | `test/data/backup_file_test.dart` « two backups written at once both come out whole » |
| L'interrupteur lance aussitôt la vérification de fond d'Android : kibuo à l'écran, elle ne fait rien | à l'œil sur l'émulateur, dans `adb logcat`, 2 décembre 2026 |

## Démarrage

| Cas | Test |
|---|---|
| Le logo reste tant que le premier écran n'a pas ses chiffres : l'accueil ne se montre jamais vide (sur l'émulateur, ses chiffres arrivaient 2,5 s après lui) | `test/start_gate_test.dart` « the logo stays until the first screen has its figures » |
| Un premier écran qui ne dirait jamais qu'il est prêt ne garde pas le logo plus de 8 s | `test/start_gate_test.dart` « a first screen that never says it is ready holds the logo 8 s at most » |
| La fin de la transition ne reconstruit pas l'accueil (vu sur l'émulateur : un écran vide, puis l'accueil sans cartes) | à l'œil sur l'émulateur, 29 novembre 2026 |
| Fin du premier lancement : le premier lancement est fini dès « Commencer », si bien que kibuo quitté ou arrêté pendant la chute rouvre sur l'accueil ; l'accueil se prépare sous le logo une fois la pièce entrée, n'est construit qu'une fois et ne paraît qu'avec ses chiffres | `test/first_launch_test.dart` « the first launch is over at once; Accueil comes in once the coin has fallen and it shows its figures, built only once » |
| Fin du premier lancement : le retour d'Android pendant la chute ne fait rien, et ne ramène pas l'étape 4 à l'étape 3 pendant qu'elle s'efface ; animations supprimées, pas de chute, l'étape 4 reste jusqu'aux chiffres de l'accueil ; la question « Aider à améliorer kibuo ? » n'arrive qu'une fois l'accueil en place | à l'œil sur l'émulateur, 4 décembre 2026 |

## Pour bien démarrer

| Cas | Test |
|---|---|
| Une correction de solde (« Solde actuel ») ou l'argent prêté, emprunté ou remboursé ne coche pas « Noter une première dépense » | `test/first_steps_test.dart` « each step ticks itself once done, and stays ticked » |
| Un pas reste coché quand on supprime la dépense, la dette ou le budget, ou qu'on éteint la sauvegarde | `test/first_steps_test.dart` « each step ticks itself once done, and stays ticked » |
| « Enregistrer » sur le 1er, le jour déjà réglé, coche « Régler le début du mois » | `test/first_steps_test.dart` « a step touched leads to its place; the month's day saved, even the 1st as it was, ticks its step » |
| La liste se fixe à « Commencer » : quatre pas si la sauvegarde automatique a été allumée à l'étape 4 | `test/first_launch_test.dart` « a folder chosen: on, kept at « Commencer » » |
| Une app restaurée n'a jamais la carte, même si la sauvegarde l'avait | `test/data/restore_test.dart` « a restored app is one already in use: no « Pour bien démarrer » » |
| Toute cochée, la carte reste tant que kibuo est ouvert, puis part quand on le rouvre ; trouvée toute cochée au démarrage, elle part aussitôt | `test/first_steps_test.dart` « every step ticked: … » et « found fully ticked as kibuo starts: it leaves at once » |
| Revenir du sélecteur de dossier d'Android compte comme rouvrir kibuo : la carte que ce retour complète se montre d'abord toute cochée | `test/first_steps_test.dart` « back from Android's folder picker with the last step done: the card is seen fully ticked before it leaves » |

## Noms et notes

| Cas | Test |
|---|---|
| La première ligne de la note nomme l'opération ; sans note, la catégorie | `test/operations_list_test.dart` « a note names its operation: its first line is the title » |
| Une note qui redit la catégorie ne nomme rien | couvert en passant par `test/drafts_list_test.dart` « a draft: its card, out of the month’s totals » ; à couvrir pour lui-même |
