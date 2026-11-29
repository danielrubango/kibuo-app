# Les cas particuliers (29 novembre 2026)

Rétro demandée après la lecture du téléphone du propriétaire. Sa remarque : « on va devoir commencer à tester les cas particuliers, afin de s'assurer que tout est dans la logique des choses ».

## Ce qui s'est passé

Sur le téléphone (Lubumbashi, UTC+2), Poche était à −510 $ alors que les deux emprunts de 255 $ y étaient bien enregistrés. Le propriétaire avait créé Poche et emprunté juste après minuit (01:06). Or le formulaire de compte fixe le départ à minuit **en temps universel** (`DateTime.utc(now.year, now.month, now.day)` dans `account_form_screen.dart`), soit 02:00 à Lubumbashi. Les emprunts tombaient donc avant le départ du compte, et son solde les ignorait.

Les +20 $ du 25 novembre, datés avant le jour de départ, étaient ignorés de même, sans que rien ne le dise. Une sortie de −510 $ est passée alors que le découvert de Poche est fermé : ce point reste à reproduire.

Aucun test ne l'a vu : tous tournent à l'heure du Mac (Dubaï, UTC+4), sur des heures de journée, et jamais juste après minuit.

## Ce qui a bien marché

- **Lire le téléphone** du propriétaire, avec son accord et sans rien toucher (`DEVICE=abe5999d tool/emu.sh texts`). La cause a été trouvée en quelques minutes, chiffres à l'appui.
- **La règle du solde en un seul endroit** (`AccountRepository.moves()`) : le défaut est dans une seule requête, donc il se corrige à un seul endroit.

## Améliorations de l'environnement, par gravité

1. **Les tests ne tournent jamais à l'heure des utilisateurs** (fait le 29 novembre : `tool/check.sh` lance tout à l'heure de Lubumbashi, et les calculs à celle de New York ; l'émulateur est à l'heure de Lubumbashi depuis le même jour, avec l'accord du propriétaire).
   - Constat : le Mac et l'émulateur sont à Dubaï (UTC+4), le propriétaire et les testeurs en RD Congo (UTC+1 et UTC+2). Les tests ne voient donc pas les écarts entre l'heure locale et le temps universel.
   - Ce qui le rend possible : Dart suit la variable `TZ` (vérifié : `TZ=Africa/Lubumbashi` donne UTC+2, `TZ=America/New_York` UTC−5).
   - À faire : que `tool/check.sh` relance `test/domain` et `test/data` à Lubumbashi et à New York, un décalage de chaque côté du temps universel ; et régler l'émulateur sur `Africa/Lubumbashi`, comme le téléphone.
2. **Aucune liste des cas particuliers** (fait le 29 novembre : [CAS-PARTICULIERS.md](../CAS-PARTICULIERS.md), et une ligne dans `/next-step`).
   - Constat : les tests suivent le chemin normal, et ce sont les données réelles qui trouvent les cas limites, sur le téléphone du propriétaire.
   - À faire : une liste écrite, `docs/CAS-PARTICULIERS.md`, rangée par domaine :
     - un compte ouvert juste après minuit ;
     - une opération datée avant le départ d'un compte ;
     - un solde pile au plancher du découvert ;
     - une devise sans centimes ;
     - un début de mois autre que le 1er ;
     - une dette sans compte ;
     - deux dettes à la même minute ;
     - une opération modifiée de part et d'autre du départ d'un compte ;
     - une récurrence en fin de mois…

     Chaque cas renvoie au test qui le couvre, ou porte « à couvrir ». Le skill `/next-step` demande, à chaque étape, quels cas elle touche, et ce point fait partie de la revue.
3. **Pas de test de vérité sur les soldes** (fait le 29 novembre : `test/data/balance_scenarios_test.dart`, qui échoue sur l'ancienne règle ; le patrimoine n'y est pas encore).
   - Constat : les tests vérifient des exemples choisis.
   - À faire : un test de scénarios tirés au hasard, mais reproductibles (graine fixe). Il enchaîne des opérations sur plusieurs comptes, à des heures proches de minuit et autour du départ des comptes, puis vérifie trois règles :
     - le solde vaut le départ plus les mouvements ;
     - aucune sortie acceptée ne passe sous le plancher ;
     - le patrimoine vaut les comptes, plus les créances, moins les dettes.

     Il tourne dans les trois fuseaux.
4. **Lire le téléphone du propriétaire n'est écrit nulle part** (fait le 29 novembre : WORKING, « Lire le téléphone du propriétaire »).
   - À faire : écrire dans WORKING comment le lire pour comprendre un chiffre : avec son accord, en lecture seule, sans jamais taper ses codes (il déverrouille lui-même), et en remettant l'écran où on l'a trouvé.
5. **La sortie passée malgré le découvert fermé** devient le premier cas de la liste. Il faut d'abord le reproduire, à l'heure de Lubumbashi.
