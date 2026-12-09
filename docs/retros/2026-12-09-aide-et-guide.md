# Aide et support, puis le guide des notifications (9 décembre 2026)

Rétro demandée par le propriétaire (« /retro /grill-me ») après Aide et support (livrée en deux fois, le 7 décembre) et le guide de réglage des notifications (8 décembre). Il a retenu les huit recommandations (« Oui, toutes »).

## Ce qui s'est passé

- **Aide et support** : la page, seize réponses en français et en anglais, puis de vraies captures et des animations de kibuo dans les réponses. Trois agents ont écrit en parallèle les scènes de captures, sur un socle commun (`tool/help_captures/harness.dart`) ; une commande refait toutes les images (`tool/help_images.sh`).
- **Le guide des notifications** : dessiné en trois variantes, A retenue, construit et vu sur l'émulateur. Le propriétaire a relevé sur le canvas que la carte de Rappels et alertes n'avait pas les espaces de sa planche, puis demandé de retirer « Fait » et de raccourcir une étape.
- **La recherche sur les marques** a corrigé une affirmation faite au propriétaire : Android ne promet un rappel inexact que « dans l'heure », pas « à quelques minutes près ». Il a gardé son choix en connaissance de cause.

## Ce qui a bien marché

- **Les captures faites par des tests** : de vrais écrans, avec des données d'exemple, dans les deux langues et les deux thèmes, et la place du doigt notée au même moment. Le rond vert suit l'écran quand il change.
- **Trois agents en parallèle**, chacun dans son fichier de scènes, sur un socle commun : aucun conflit.
- **La mesure côte à côte** de la planche et de l'écran de l'app a trouvé tout de suite les écarts de la carte.

## Améliorations de l'environnement, par gravité

1. **Les planches et l'app n'ont pas les mêmes espaces** (fait le 9 décembre : règle de `group()` dans [tool/boards/README.md](../../tool/boards/README.md), et `tool/boards/compare.sh`, cité dans AGENTS).
   - Constat : le `shell` des planches espace tout de 14, l'app met 20 entre deux groupes et 8 entre un titre et sa carte ; `group()`, qui suit la règle de l'app, ne servait qu'à une planche. La carte du guide a été dessinée à 14 et codée au rythme de l'app : le propriétaire l'a vu.
   - À faire : dessiner les groupes avec `group()` ; avant de montrer un écran, poser l'app à côté de sa planche.
2. **Les liens d'une carte ne sont pas de vrais boutons** (fait le 9 décembre : `CardLink` du kit est toujours son propre bouton, et les liens de l'aide et du guide passent par lui).
   - Constat : un lien vert fait d'un `InkWell` dans une carte se fond dans la carte. `tool/emu.sh` ne peut pas le toucher, et TalkBack lit la carte entière. Corrigé deux fois à la main (la réponse d'aide, la carte du guide) ; `CardLink` du kit a sans doute le même défaut.
   - À faire : un lien de carte du kit qui soit toujours son propre bouton (`Semantics(container: true, button: true)`), et y faire passer les liens de l'aide et du guide.
3. **Le contrôle des commits prend 5 à 10 minutes, même pour un document** (fait le 9 décembre : `.githooks/pre-commit` ne lance que la mise en forme quand le commit ne touche que des `.md`, `docs/` ou `tool/boards/`).
   - Constat : une huitaine de commits de documents dans la session, près d'une heure d'attente.
4. **L'anglais mêlait « transaction » et « operation »** (fait le 9 décembre : `tool/check.sh`, « English words »).
   - Constat : 34 textes à corriger, trouvés par la rédaction de l'aide ; la règle est mécanique (GLOSSARY, « Opération »).
5. **L'émulateur partagé entre deux sessions** (fait le 9 décembre : `tool/emu.sh` tient l'émulateur pour une branche, `claim` et `release`, et AGENTS dit de supprimer un utilisateur d'essai avant de finir son tour).
   - Constat : l'autre session et celle-ci ont pris le même émulateur ; un utilisateur d'essai oublié tournait à côté du profil principal, puis l'émulateur est resté noir et a dû être redémarré.
6. **STATE est trop long à tenir** (fait le 9 décembre : STATE en photo courte, une ligne datée par livraison ; le détail dans [HISTORIQUE.md](../HISTORIQUE.md), rangé par version, les pièges dans [PIEGES.md](../PIEGES.md)).
   - Constat : sept paragraphes de plus de 1 500 caractères ; chaque mise à jour est un remplacement fragile et coûteux.
   - À faire : une photo courte, une ligne datée par livraison, l'historique renvoyé au backlog et aux versions.
7. **Deux outils de captures** (noté pour plus tard : [backlog/outillage.md](../backlog/outillage.md)).
8. **De vieux tests lisent des phrases mot pour mot** (fait le 9 décembre : 61 vérifications retirées ; les 17 qui prouvaient seules un message le cherchent par sa clé, `AppLocalizationsFr()`, comme le dit AGENTS).
   - Constat : un test de l'écran Sauvegarde a bloqué un commit quand la feuille du mot de passe a changé ; la règle du 25 novembre l'interdit, ces tests datent d'avant.
   - À faire : un passage sur la suite pour retirer ces vérifications, en gardant celles qui protègent une donnée ou une promesse.
