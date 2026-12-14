---
title: Fiche Google Play
milestone: Version 0.1
---

# Fiche Google Play

Textes et images de la fiche de kibuo dans la Play Console. On avance point par point, parce que certains choix en entraînent d'autres (décidé le 26 novembre 2026).

## Décidé le 26 novembre 2026

- **Nom** : « kibuo : budget et épargne » (25 caractères), en anglais « kibuo: budget & savings » (variante D parmi cinq, choisie par le propriétaire). « kibuo : budget, projets, épargne » dépasse les 30 caractères permis (32) ; sans virgules, il tiendrait mais se lirait comme une liste de mots-clés. Le mot « projets » est dans la brève description, juste sous le nom.
- **Brève description** (80 caractères au plus), le slogan :
  - fr : « Votre compagnon, des dépenses quotidiennes à vos projets, hors ligne. » (68)
  - en : « Your companion, from everyday spending to your plans, offline. »
- **Description complète** : les textes ci-dessous, sans annoncer ce qui viendra plus tard (Google refuse qu'une fiche promette ce que l'appli ne fait pas encore).
- **Icône** : celle de l'appli, en 512 × 512.
- **Données des captures** : un jeu de démonstration fait pour l'occasion (montants en francs congolais et en dollars, noms inventés), dans un utilisateur Android d'essai créé puis supprimé ; le profil de l'émulateur n'est pas touché.
- **Langues** : textes en français et en anglais dès la 0.1 ; captures en français d'abord, en anglais avant la publication.
- **Captures et image de présentation** : on commence simplement pour le test fermé ; trois styles de captures (A fond nuit, B fond clair, C écran seul) et des variantes de l'image de présentation sont à montrer sur le canvas, un point après l'autre.
- **Style des captures** : A, fond nuit, une phrase en haut, l'écran dans un cadre de téléphone (choisi parmi A, B, C). La barre d'état du téléphone est retirée et redessinée en tirets gris, pour ne montrer ni Android ni iPhone ; sinon, on remettrait la vraie barre de chaque système. Un petit rond sombre au milieu figure la caméra (propriétaire, 26 novembre 2026).
- **Série du test fermé** (validée le 26 novembre 2026) : six captures, accueil, saisie d'une dépense, opérations du mois, budgets, dettes, projets, avec ces phrases :
  1. Ce que vous pouvez dépenser, d'un coup d'œil. / Votre disponible, le mois en cours et ce qui attend.
  2. Une dépense notée en quelques touches. / Le bouton + est toujours là, même sans connexion.
  3. Tout votre mois, jour après jour. / Entrées, sorties et ce qui reste.
  4. Des budgets qui vous préviennent à temps. / Une alerte quand une catégorie approche de sa limite.
  5. Ce que vous devez, ce qu'on vous doit. / Les échéances, les retards et les remboursements.
  6. Mettez de côté pour vos projets. / Voyage, moto, rentrée : voyez où vous en êtes.
- **Image de présentation** (1024 × 500) : variante B, choisie le 26 novembre 2026 parmi trois (A nuit centrée, B nuit avec l'accueil, C menthe) : fond nuit, le logo et « kibuo » écrit avec la pièce en point du i, le slogan en grand, quatre badges menthe sur une ligne (Dépenses, Budgets, Dettes, Projets), et l'accueil de kibuo dans un téléphone à droite.
- **Icône** (512 × 512) : le logo de l'appli sur un carré nuit plein ; Google Play arrondit les coins lui-même.
- **Comment refaire l'image et l'icône** : `python3 tool/play_graphics.py <1-accueil.png> <sortie>`, avec la capture de l'accueil prise pour la série.
- **Comment refaire les captures** : `flutter test tool/demo_backup_test.dart` écrit la sauvegarde de démonstration ; on la restaure sur un utilisateur Android d'essai neuf ([PIEGES.md](../PIEGES.md#émulateur-et-android)) ; on prend les six écrans ; `python3 tool/play_screens.py <captures> <sortie>` compose les images en 1080 × 1920.
- **Plus tard, avant la production** (vers fin décembre 2026) : des captures qui accompagnent l'utilisateur, reliées entre elles par des flèches, avec des parties d'écran mises en avant, des textes et des chiffres ; trois propositions de huit captures selon ce qu'on veut mettre en avant. Elles suivront les nouveautés qui arrivent (ROADMAP).

Contraintes de Google Play pour les captures : 2 à 8 par appareil, et le grand côté ne peut pas dépasser deux fois le petit. Les captures brutes de l'émulateur (1080 × 2424) sont refusées : il faut composer des images, par exemple en 1080 × 1920.

## Décidé le 14 décembre 2026

Les captures qui accompagnent l'utilisateur : questions Q1 à Q4, « comme recommandé ». Le propriétaire les **repousse au moment où l'app pourra passer en production**.

- **Trois propositions de huit captures**, chacune avec son thème :
  - A, « Votre argent au quotidien » : le disponible, une dépense notée, le mois jour par jour, l'Aperçu, les budgets, les rappels, les dettes, les projets ;
  - B, « Vos données restent chez vous » : sans compte, sans connexion, base chiffrée, verrou par code ou empreinte, sauvegarde et restauration, export CSV, thème sombre ;
  - C, « Pensée pour la vie d'ici » : francs et dollars avec vos propres taux, des comptes comme Poche ou M-Pesa, les dettes entre proches et le message pour réclamer, les projets comme la rentrée ou une moto, l'aide en français.
- **Première capture** : propre à chaque thème. Google Play montre d'abord les deux ou trois premières : c'est là que les propositions doivent différer.
- **Écrans** : en clair partout, plus une capture du thème sombre, côte à côte avec le clair, dans B.
- **Chiffres** : seulement des chiffres vrais et visibles dans l'app, comme « 0 compte à créer » et « 0 publicité ». Jamais « n° 1 » ni « le meilleur », que Google refuse. Pas non plus « 3 touches pour une dépense », qui en demande plus. Deux exemples proposés sont corrigés ici : « francs et dollars, vos taux » plutôt que « 2 devises », car kibuo en gère plus de deux ; « tout marche sans connexion » plutôt que « 100 % hors ligne », car les statistiques, si on les accepte, partent par Internet.
- Restent comme décidé le 26 novembre : le style A, les données de démonstration, le français d'abord puis l'anglais avant la publication, les flèches qui relient les captures. À faire le moment venu : de vraies captures de kibuo, et les trois propositions côte à côte sur la page « En cours » du canvas.

## Réponses pour la Play Console (validées le 26 novembre 2026)

Tirées de ce que kibuo fait vraiment (manifeste fusionné de la version 0.1.0, `lib/domain/usage/`, ADR 0013) et des règles relevées dans [google-play.md](google-play.md). Les intitulés de la Play Console peuvent varier un peu.

### Contenu de l'application

| Rubrique | Réponse |
|---|---|
| Politique de confidentialité | `https://kibuo.app/fr/confidentialite/` |
| Annonces | Non, l'appli ne contient pas d'annonces |
| Accès à l'appli | Toutes les fonctionnalités sont disponibles sans accès particulier (pas de compte ; le code de verrouillage est facultatif et créé par l'utilisateur) |
| Public cible | 16 ans et plus (16-17 ans et 18 ans et plus), réglé par le propriétaire dans la Play Console le 26 novembre 2026 ; hors des règles « Familles », qui visent les moins de 13 ans |
| Applis d'actualités | Non |
| Applis gouvernementales | Non |
| Fonctionnalités financières | Lire les choix dans la Play Console ; sans case pour le budget personnel, « Mon appli ne propose aucune fonctionnalité financière » (kibuo ne déplace pas d'argent) |
| Applis de santé | Aucune fonction de santé |
| Identifiant publicitaire | Non : le manifeste fusionné ne contient pas l'autorisation `AD_ID` (vérifié le 26 novembre 2026) |
| Service au premier plan | Aucun type déclaré : `SystemForegroundService` de WorkManager est dans le manifeste sans type, et kibuo ne le lance pas |

### Sécurité des données

- **Collecte ou partage de données** : oui (les statistiques, seulement après « Oui, partager »).
- **Chiffrement en transit** : oui (HTTPS vers le serveur d'analyse en Europe).
- **Comptes** : l'appli ne permet pas de créer de compte.
- **Demande de suppression** : non. Les données ne sont reliées à personne ; arrêter les statistiques oublie le numéro tiré au sort et ce qui attendait ; le reste est effacé au bout d'un an environ.
- **Partage** : non. Le service d'analyse traite les données pour le compte de kibuo (prestataire) ; à condition que le contrat de sous-traitance de PostHog soit signé (ADR 0013).
- **Types de données collectés**, tous facultatifs, non partagés, non éphémères, finalité « Analyse » :
  - Activité dans l'appli › Interactions avec l'appli (écrans ouverts, actions faites, sans leur contenu) ;
  - Infos et performances de l'appli › Journaux de plantage (type d'erreur et endroit du code) ;
  - Identifiants de l'appareil ou autres (le numéro tiré au sort à l'installation) ;
  - Pas de position : depuis le 26 novembre 2026, le pays envoyé est la région choisie dans les réglages du téléphone, plus celle du réseau ou de la carte SIM (qui ne sert plus qu'à proposer une devise au premier lancement, sur le téléphone).
- **Non collectés** (tout reste sur le téléphone) : informations personnelles, informations financières, photos et vidéos, fichiers, contacts, messages, position précise, santé, historique web, audio, agenda. Diagnostics de performance : non, kibuo n'en envoie pas.

### Classification du contenu (questionnaire IARC)

- **Adresse e-mail** : contact@kibuo.app.
- **Catégorie** : toutes les autres applis (ni jeu, ni réseau social, ni divertissement).
- **Violence, peur, sexualité, langage grossier, drogues, alcool, tabac, jeux d'argent réels ou simulés, humour cru, discrimination** : non à tout.
- **Les utilisateurs peuvent-ils interagir ou partager du contenu entre eux** : non (le message pour réclamer un remboursement s'ouvre dans l'appli de messagerie de l'utilisateur, hors de kibuo).
- **Partage de la position de l'utilisateur** : non.
- **Achats numériques** : non.
- **Accès libre à Internet (navigateur)** : non.
- Classification attendue : tout public (PEGI 3, 3+).

## Description complète, français

```
kibuo tient vos comptes sur votre téléphone : vos dépenses du quotidien, vos budgets, ce que vous devez, ce qu’on vous doit et vos projets d’épargne. Sans compte à créer, et même sans connexion.

Suivez votre argent
• Comptes en plusieurs devises, francs congolais, dollars et autres, avec vos propres taux
• Dépenses, revenus et transferts, notés en quelques touches avec le bouton +
• Photo d’un reçu ou d’une facture jointe à l’opération
• Recherche et filtres par mois, compte ou catégorie

Prévoyez
• Budgets par catégorie, avec une alerte quand vous approchez de la limite
• Opérations qui reviennent (loyer, salaire, abonnements) et rappels
• Une alerte trois jours avant qu’un solde ne manque

Dettes, créances et projets
• Ce que vous devez et ce qu’on vous doit, avec les remboursements partiels
• Un message prêt à envoyer pour réclamer un remboursement
• Des projets d’épargne et leurs versements

Vos données restent chez vous
• Tout reste sur votre téléphone, dans une base chiffrée
• Verrou par code ou par empreinte
• Sauvegarde dans un fichier, protégée par mot de passe si vous le voulez, et restauration sur un autre téléphone
• Pas de compte, pas de publicité, rien n’est vendu

Une question, une idée ? Écrivez-nous à contact@kibuo.app.
```

## Description complète, anglais (validée le 26 novembre 2026)

```
kibuo keeps your accounts on your phone: your everyday spending, your budgets, what you owe, what you are owed and your savings projects. No account to create, and it works offline.

Track your money
• Accounts in several currencies, Congolese francs, dollars and more, with your own rates
• Expenses, income and transfers, entered in a few taps with the + button
• Attach a photo of a receipt or an invoice
• Search and filter by month, account or category

Plan ahead
• Budgets by category, with an alert when you get close to the limit
• Recurring transactions (rent, salary, subscriptions) with reminders
• An alert three days before a balance runs short

Debts and savings projects
• What you owe and what you are owed, with partial repayments
• A message ready to send to ask for a repayment
• Savings projects and their deposits

Your data stays with you
• Everything stays on your phone, in an encrypted database
• Lock it with a PIN or your fingerprint
• Back up to a file, password-protected if you like, and restore it on another phone
• No account, no ads, nothing is sold

A question or an idea? Write to us at contact@kibuo.app.
```
