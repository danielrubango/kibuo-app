# La note vocale et les outils (28 et 29 novembre 2026)

Bilan de la suite de la séance d'après la [rétro de l'Aperçu](2026-11-28-apercu-et-beta-1.md) : trois améliorations de cette rétro, puis une note vocale du propriétaire transcrite et livrée en trois fois. Tout est fusionné dans `main`, sauf le script de l'émulateur (`chore/emu-par-textes`).

## Ce qui est fait

- **Améliorations de la rétro précédente** :
  - la règle du solde en un seul endroit (`AccountRepository.moves()`), avec un test qui vérifie que les mouvements de chaque compte font son solde ;
  - les outils du canvas dans `tool/boards/` ;
  - `tool/emu.sh`, qui pilote l'émulateur par ce que dit l'écran.
- **La note vocale**, transcrite sur le Mac par la reconnaissance vocale d'Apple, hors ligne. Elle a donné quatre améliorations et cinq décisions, livrées en trois fois :
  1. le taux qui manque déplie le décompte en rouge, et le montant reste quand on change de devise ou de compte ;
  2. le compte proposé et l'ordre des comptes suivent l'utilisation ;
  3. la note nomme l'opération (saisie C et ligne A, choisies sur le canvas).

## Ce qui a bien marché

- **Lire l'écran en texte** plutôt qu'en images : la plupart des parcours se sont faits sans capture. `texts` a aussi lu les fenêtres « isn't responding », et `tap Wait` a souvent évité de redémarrer l'émulateur.
- **Les tests d'abord** : chaque livraison a commencé par un test rouge pour la bonne raison. Un test existant (un brouillon dont la note dit « Internet ») a montré qu'une note qui redit la catégorie ne doit pas la remplacer.
- **Le kit de planches** a servi dès sa première vraie utilisation : quatre planches, puis une cinquième demandée par le propriétaire, en quelques minutes.

## Ses retours

- « On veut simple » : la note seule sert de nom, avec un exemple en grisé, plutôt qu'un champ renommé ou déplacé.
- La ligne A pour une opération nommée (la catégorie sur la ligne grise).

## Leçons

- **Un bouton qui n'en est pas un** : la ligne d'un compte dans Patrimoine n'était pas un bouton à part pour Android. Le toucher allait à tout l'onglet, et TalkBack l'aurait lu d'un bloc. Seule la lecture de l'écran par `uiautomator` l'a montré.
- **Un outil d'essai a ses propres défauts** : `emu.sh` touchait « 000 » pour « 0 », parce qu'awk compare « 000 » et « 0 » comme des nombres. Et `adb shell input text` tapé vite a écrit « NN » pour « Netflix ».

## Améliorations de l'environnement, par gravité

1. **L'émulateur manque de moyens** (fait le 29 novembre : 4 Go et l'accélération graphique ; démarrage en 17 s, l'accueil de kibuo en 25 s environ, le reste étant le démarrage de kibuo lui-même). `Pixel_10_Kibuo` tourne avec 2 Go de mémoire et sans accélération graphique (`hw.ramSize=2G`, `hw.gpu.enabled=no` dans `~/.android/avd/Pixel_10_Kibuo.avd/config.ini`), alors que le Mac a 16 Go et 10 cœurs. Sur la séance : 22 redémarrages de l'émulateur, des écrans blancs d'une à deux minutes après chaque installation, et des fenêtres « isn't responding » pour kibuo comme pour Android lui-même. Passer à 4 Go et à `hw.gpu.mode=host`, avec l'accord du propriétaire : c'est son outil. Puis noter dans WORKING si les blocages cessent.
2. **Les parcours manquent de données.** L'émulateur n'a qu'un compte. Ni le changement de compte (livraison 1), ni l'ordre des comptes (livraison 2) n'ont pu être vus : seuls les tests les ont vérifiés. Pour ne pas toucher aux données du propriétaire, une dépense de test a dû être créée puis supprimée. Or `tool/demo_backup_test.dart` fabrique déjà une sauvegarde de démonstration (plusieurs comptes, un mois d'opérations). Un script `tool/emu_demo.sh` qui crée un utilisateur Android d'essai, y installe kibuo, y restaure cette sauvegarde, puis le supprime en fin de parcours, donnerait des données riches sans rien effacer.
3. **Transcrire une note vocale prend une douzaine d'étapes, et l'outil est dans le dossier temporaire.** Il a fallu :
   - convertir l'audio ;
   - découvrir que macOS refuse la reconnaissance vocale à un script ;
   - fabriquer une petite app qui la demande ;
   - faire activer la dictée ;
   - corriger l'app, qui ne gardait que le premier morceau.

   Le code (`Transcrire.app`, en Swift) est dans le scratchpad, effacé au prochain redémarrage. Le ranger dans `tool/transcribe/` (le code et un script qui construit l'app sur place, sans binaire dans le dépôt), avec un README qui dit d'activer la dictée. Puis un pointeur dans WORKING.
4. **`emu.sh` n'est pas encore dans `main`.** AGENTS.md le cite, mais il n'existe que sur sa branche : à chaque parcours, il a fallu l'en extraire (`git show chore/emu-par-textes:tool/emu.sh`). Le fusionner, et lui ajouter `type <texte>`, qui tape une lettre à la fois, puisque `input text` tapé vite mélange les lettres.
5. **Restent de la rétro précédente** :
   - **Le crochet relance toute la suite pour un commit de documentation** : 8 des 18 commits de cette partie ne touchaient que `docs/`, environ 40 s chacun.
   - **Le nombre de tests dans STATE** : il a été corrigé à la main à chacune des 4 fusions (661, 665, 669, 670).
   - **Le script du contrôle de publication.**
6. **Un piège du shell encore rencontré.** Une commande rangée dans une variable (`D="adb -s emulator-5554 shell"`, puis `$D input …`) échoue sous zsh (« command not found ») : zsh ne découpe pas le contenu d'une variable en mots. Ce piège n'est écrit nulle part. L'ajouter aux deux pièges de la rétro précédente, dans le tableau « Environnement » de WORKING : écrire chaque commande `adb` en entier, ou passer par `tool/emu.sh`.
