# État du projet

Photographie au **13 décembre 2026**, branche `main` (dernières fusions, le 13 décembre : `fix/canal-rappels`, les canaux de notification dans la langue de kibuo ; `fix/nom-detail`, le nom d'une opération dans son détail, et d'une récurrence ; `fix/feuilles-115`, les feuilles qui restaient à 115 % ; `fix/espaces-insecables`, les espaces insécables du français ; avant, `chore/v0.1.0-beta-4`, le numéro du paquet de test `v0.1.0-beta-4`, construit le 10 décembre). À tenir à jour à chaque fusion : une ligne datée par livraison, son détail dans [HISTORIQUE.md](HISTORIQUE.md) ; les pièges sont dans [PIEGES.md](PIEGES.md), les cases de la roadmap dans [ROADMAP.md](ROADMAP.md).

## Livré

Toutes les phases sont livrées sur `main` et validées par le propriétaire, phase par phase. Dates de fusion d'après `git log --merges --first-parent main`.

Schéma de la base : **version 15** (`KibuoDatabase.currentSchema`). 744 tests verts à la dernière fusion, toute la suite à l'heure de Lubumbashi et les calculs aussi à celle de New York (`tool/check.sh`) (le tri des tests du 25 novembre les avait ramenés de 766 à 561 ; règle dans AGENTS.md et WORKING.md). Les captures de l'Aperçu avec une année d'opérations fictives : `flutter test --update-goldens tool/capture_screens_test.dart --plain-name 'Aperçu'`.

### Phases 0 à 6

- [avant le 15 nov.][phases] : 0 · Fondations : cadrage, nom, dépôt, documentation
- [avant le 15 nov.][phases] : 1 · Identité et design : logo, icône, direction visuelle, maquettes de la V1 (démarrage animé le 17 nov.)
- [15 nov.][phases] : 2 · Socle technique : thème, navigation, français et anglais, base chiffrée, verrou, code de récupération
- [15 au 17 nov.][phases] : 3 · Cœur : devises, comptes, catégories, opérations, transferts, saisie rapide, accueil
- [17 au 19 nov.][phases] : 4 · Planification : budgets, récurrences et brouillons, rappels, alertes de budget
- [23 et 24 nov.][phases] : 5 · Dettes, créances, projets : dettes et créances en trois livraisons, projets en trois livraisons
- [24 et 25 nov.][phases] : 6 · Données (en partie) : sauvegarde manuelle, restauration, sauvegardes automatiques, mot de passe retenu

### 0.1 · Première publication (en cours)

- [25 nov.][0.1] : page Plus, page Réglages en quatre sections, choix de la langue
- [25 nov.][0.1] : le verrou couvre tous les écrans ; À propos, avec la politique de confidentialité
- [25 nov.][0.1] : mesure d'usage anonyme avec accord, envoyée par kibuo à PostHog Europe (ADR 0013)
- [25 nov.][0.1] : « Enregistrer » dit ce qui manque ; écran d'attente de l'Aperçu ; « Dollar américain »
- [25 nov.][0.1] : clé d'importation du propriétaire, premier paquet AAB, `v0.1.0-alpha-1`
- [26 nov.][0.1] : politique de confidentialité en ligne sur kibuo.app ; contact@kibuo.app reçoit le courrier
- [26 nov.][0.1] : nom `v0.1.0` et note de publication validés ; fiche Google Play : textes, captures, image, icône
- [26 nov.][0.1] : `v0.1.0-alpha-2` : région des statistiques, « ~ », cadre de la visite guidée
- [27 nov.][0.1] : `v0.1.0-alpha-3`, qui corrige l'arrêt au lancement des deux premières (R8)
- [28 nov.][0.2] : `v0.1.0-beta-1`, qui porte l'Aperçu
- [29 nov.][retours] : `v0.1.0-beta-2`, qui porte les retours du propriétaire
- [4 déc.][0.5] : `v0.1.0-beta-3`, qui porte les versions 0.3, 0.4 et 0.5
- [12 déc.][0.5] : `v0.1.0-beta-4`, qui porte la fin de la 0.5 (paquet construit le 10 déc.)

### 0.2 · Aperçu (fini, pas encore publié)

- [27 nov.][0.2] : livraison 1 : l'onglet Évolution et la feuille « Période » ; le bilan du mois ouvre l'Aperçu
- [27 nov.][0.2] : livraison 2 : les points suivis et la feuille « Suivre »
- [27 nov.][0.2] : livraison 3 : la tuile agrandie, la carte « Affichage », le voile partagé `PageVeil`
- [27 nov.][0.2] : livraison 4 : l'onglet Catégories, la page d'une catégorie, la couleur des catégories
- [28 nov.][0.2] : livraison 5 : l'onglet Patrimoine et la page d'un compte
- [28 nov.][0.2] : Patrimoine sans ce qui précède l'ouverture d'un compte ; la règle du solde en un seul endroit

### 0.3 · Vos données, ailleurs (finie, pas encore publiée)

- [29 nov.][0.3] : l'export CSV, depuis l'écran Sauvegarde ou Réglages › Données (planche `ExportCSV`)
- [29 nov.][0.3] : « Envoyer une copie » d'une sauvegarde, depuis « Sauvegarde faite » (planche `CopieB`)

### 0.4 · Thème sombre (finie, pas encore publiée)

- [29 nov.][0.4] : le démarrage revu : l'accueil se prépare sous le logo, puis ses blocs montent
- [30 nov.][0.4] : la palette Nuit et le logo actuel pour les deux thèmes
- [30 nov.][0.4] : toute l'app en Nuit, et Réglages › Apparence : Système, Clair ou Sombre

### 0.5 · Accompagner (finie, pas encore publiée)

- [2 déc.][0.5] : premier lancement qui accompagne, livraison 1 : les autres comptes et le taux d'une autre devise
- [3 déc.][0.5] : livraison 2 : la carte « Pour bien démarrer » sur l'accueil d'une app neuve
- [4 déc.][0.5] : livraison 3 : la pièce tombe dans la tirelire, « Tout est prêt », puis l'accueil monte
- [7 déc.][0.5] : Aide et support, livraison 1 : la ligne dans Plus, seize réponses, « E-mail »
- [7 déc.][0.5] : Aide et support, livraison 2 : captures et animations dans onze réponses
- [7 déc.][0.5] : les questions nées de l'aide : la feuille du mot de passe des sauvegardes, « transaction » en anglais
- [9 déc.][0.5] : le guide des notifications, « Recevoir les rappels », générique pour Android
- [10 déc.][0.5] : l'icône des notifications remplit sa case ; derrière elle, un rond vert kibuo (Android 12 à 15)
- [10 déc.][0.5] : au démarrage, la pièce rejoint les bouts de la fente sans creux vert
- [10 déc.][0.5] : l'ordre des catégories : appui long puis glisser, « Dans », « Annuler » (variante A)
- [10 déc.][0.5] : une sous-catégorie retirée compte toujours avec sa catégorie (budget, Aperçu)
- [13 déc.][0.5] : les canaux de notification, Rappels et Sauvegardes, dans la langue de kibuo

### Hors plan

- [28 nov.][note vocale] : note vocale du propriétaire, livraison 1 : le taux qui manque se montre, le montant reste
- [28 nov.][note vocale] : livraison 2 : le compte proposé, et les comptes les plus utilisés en premier
- [29 nov.][note vocale] : livraison 3 : la première ligne de la note devient le nom de l'opération
- [29 nov.][retours] : retours du propriétaire, livraison 1 : Disponible rose sous zéro, l'heure à part, 12:00 pour un autre jour
- [29 nov.][retours] : livraison 2 : tout ce qui est enregistré sur un compte compte dans son solde
- [29 nov.][retours] : la liste des cas particuliers, les tests à l'heure des utilisateurs, `tool/emu.sh`
- [29 nov.][retours] : l'heure d'une opération de dette se change seule ; toute horloge par `showKibuoClock`
- [4 déc.][taille] : taille du téléphone : le plafond à 115 %, puis les mises en page qui s'adaptent
- [4 déc.][faux échec] : fin du faux échec de la sauvegarde automatique
- [9 déc.][rétro] : les outils de la rétro du 9 décembre
- [9 déc.][rétro] : les liens de carte deviennent de vrais boutons du kit (`CardLink`)
- [9 déc.][rétro] : les vieux tests de phrases retirés ; un message se vérifie par sa clé
- [9 déc.][rétro] : STATE en photo courte ; le détail dans HISTORIQUE, les pièges dans PIEGES
- [13 déc.][note vocale] : le nom d'une opération en titre de son détail et dans « Supprimer » ; une récurrence et un brouillon, par la première ligne de leur note
- [13 déc.][taille] : à 115 %, les projets et leurs feuilles, Budgets avec des budgets, la sauvegarde et la restauration, « Mobile money »
- [13 déc.][taille] : en français, une espace insécable avant ? ! : ; » et %, et après «

[phases]: HISTORIQUE.md#phases-0-à-6
[0.1]: HISTORIQUE.md#version-01--première-publication
[0.2]: HISTORIQUE.md#version-02--aperçu
[0.3]: HISTORIQUE.md#version-03--vos-données-ailleurs
[0.4]: HISTORIQUE.md#version-04--thème-sombre
[0.5]: HISTORIQUE.md#version-05--accompagner
[note vocale]: HISTORIQUE.md#note-vocale-du-propriétaire-28-novembre
[retours]: HISTORIQUE.md#retours-du-propriétaire-du-29-novembre
[taille]: HISTORIQUE.md#taille-du-téléphone
[faux échec]: HISTORIQUE.md#le-faux-échec-de-la-sauvegarde-automatique
[rétro]: HISTORIQUE.md#outils-de-la-rétro-du-9-décembre

## Dessiné mais pas encore construit

Validés sur le canvas, absents de l'app : Noter kibuo (après la publication), et sur À propos, Conditions d'utilisation et Site web (avec le site public). Liste des planches : [design/DIRECTION.md](design/DIRECTION.md#écrans-livrés-et-leur-planche).

## En cours ou non fusionné

- Sur l'émulateur : plus d'utilisateur d'essai (`kibuo-essai` supprimé le 25 novembre, accord du propriétaire, pour libérer l'émulateur ; un utilisateur créé pour chaque livraison du premier lancement, supprimé après, le 2, le 4 et le 10 décembre encore). Le `kibuo-essai` n° 15 vu le 7 décembre n'y était plus le 10 : seul le profil principal reste. Le 10 décembre, un `kibuo-essai` n° 10 pour la sous-catégorie retirée, supprimé après ; l'émulateur a planté à sa suppression, puis attendait la réponse à son rapport de plantage : relancé sans rien envoyer (PIEGES), données intactes. Les 12 et 13 décembre, aucun utilisateur d'essai : le profil principal porte une version de profil du 13 décembre au même code que `main` (les trois corrections et les espaces insécables), kibuo en anglais.

## Ensuite

- **Les captures qui accompagnent**, pour la fiche Google Play : décisions Q1 à Q4 prises le 14 déc. ; le travail attend le moment où l'app pourra passer en production (le propriétaire) ([backlog/fiche-google-play.md](backlog/fiche-google-play.md)).
- **En attendant la fin du test fermé**, les cases suivantes de la ROADMAP sont celles d'avant la 1.0 : la page d'accueil du site kibuo.app et la feuille de route en ligne ; puis la 1.0, avec le site en Laravel et le Compte kibuo dans le cloud ([ROADMAP.md](ROADMAP.md)).
- Le prochain paquet de test est remis à plus tard (le propriétaire, 14 déc.) : il portera les corrections du 13 déc.

Pour publier la 0.1 :

- Point ouvert : une app de budget exige-t-elle un compte d'organisation (« produits et services financiers ») ? À voir dans la Play Console ([détail][0.1]).
- Le test fermé tourne sur Google Play depuis plusieurs jours (le propriétaire, 12 déc.) : la fiche et les formulaires de la Play Console ne le bloquent plus.
- Puis, dans la ROADMAP : la fin du test fermé (12 testeurs pendant 14 jours), la publication.

À faire par le propriétaire :

- Envoyer la `v0.1.0-beta-4` dans la Play Console, avec sa note ([releases/0.1.0.md](releases/0.1.0.md)) : paquet construit le 10 déc., `build/app/outputs/bundle/release/app-release.aab` ; il remplace la beta-3 si celle-ci n'est pas partie ([détail][0.5]).
- Pousser `main` du dépôt du site : la phrase de l'export CSV, fusionnée le 29 nov., part alors en ligne ([détail][0.3]).

À construire ou à corriger :

- Noté pour plus tard après la 0.3 : [backlog/partage-sauvegarde.md](backlog/partage-sauvegarde.md).

Pas encore vu sur un vrai téléphone (celui du propriétaire porte la version de Google Play, qui refuse une version d'essai) :

- Le démarrage : le passage depuis l'écran d'Android, l'écran noir filmé une fois (29 nov., cause non établie), Android 8 à 11 ([détail][0.4]) ; la pièce sans creux aux bouts de la fente (10 déc.) ([détail][0.5]).
- Le premier lancement, sur une app neuve : « Pour bien démarrer », et la fin animée, aussi avec TalkBack ([détail][0.5]).
- L'ordre des catégories : l'appui long et le glissement, l'astuce de la première visite ; « Monter » et « Descendre » avec TalkBack, vus seulement par un test (10 déc.) ([détail][0.5]).
- Aide et support, et son e-mail dans une vraie messagerie ([détail][0.5]).
- Le guide des notifications, sur un téléphone de marque (Xiaomi, Tecno…) ([détail][0.5]).
- L'icône des notifications ; le rond vert qui l'entoure dans le volet d'Android 12 à 15 n'a été vu nulle part, les essais se faisant sur l'Android le plus récent ([détail][0.5]).
- La fin du faux échec de la sauvegarde automatique ([détail][faux échec]).
- Les canaux de notification dans la langue de kibuo ; celui des sauvegardes n'a été vu nulle part, il naît au premier échec ([détail][0.5]).
- Poche, sur le téléphone du propriétaire : de −510 $ à +20 $ dès la beta-2 (noté le 29 nov.) ([détail][retours]).

## Décisions récentes

Toutes les décisions prises avec le propriétaire jusqu'au 24 novembre sont écrites à leur place : [PRODUCT.md](PRODUCT.md) (comportements, avec leur date), [design/DIRECTION.md](design/DIRECTION.md) (règles visuelles), [adr/](adr/) (décisions structurantes). Les dernières :

- Restauration : PRODUCT, sections « Restauration » et « Au départ » ; bouton de fin « Voir mes données ».
- La langue voyage dans le fichier de sauvegarde : [ADR 0012](adr/0012-format-du-fichier-de-sauvegarde.md).
- Lignes de réglages, barres dans une carte, actions sous une carte, liens en fin de carte, confirmations des mouvements d'argent : DIRECTION.
- Les planches du canvas sont désormais aussi dans le dépôt ([design/boards/](design/boards/)), le 24 novembre (le choix du matin même était de les garder dans le canvas seulement).
- Les règles des agents vivent dans `AGENTS.md`, que `CLAUDE.md` importe.
- Le plan de publication (0.1 sur Google Play, 0.2 à 0.5, puis 1.0 stable) : [ROADMAP.md](ROADMAP.md), 25 novembre.
- Plus, Réglages (Comptes et Catégories restés dans Plus), À propos et sa politique de confidentialité : PRODUCT, 25 novembre.
- La mesure d'usage anonyme et les erreurs, avec accord, dans la 0.1 : [ADR 0013](adr/0013-mesure-d-usage-anonyme.md), 25 novembre.
- Clavier kibuo : un montant déjà là quand il s'ouvre est sélectionné (le premier chiffre le remplace, ← l'efface), un double toucher ou un appui long le resélectionne ; une dette ouverte ne dit plus ses montants qu'une fois (la barre seule, puis la phrase) : PRODUCT et DIRECTION, 27 novembre.
- Couleur des catégories : une couleur par catégorie, gardée par son nom dans la base, donnée aux catégories existantes par la migration vers la version 15 ([ADR 0014](adr/0014-couleur-des-categories.md)) ; visible dans l'Aperçu et Plus › Catégories seulement, pour l'instant : PRODUCT, 27 novembre.
- Patrimoine : la page d'un compte (variante B), le jour marqué sur la courbe d'un trait léger et d'un point (J3, sur l'onglet comme sur la page), une › sur les comptes de la période : PRODUCT et DIRECTION, 27 et 28 novembre.
- Derrière ce qui passe devant : le flou derrière une tuile agrandie, le voile de la feuille du + derrière une ligne ouverte, une astuce, un guide (`PageVeil` dans le kit) ; sur une tuile agrandie, les points seuls dans une pastille en bas, sans phrase d'aide : DIRECTION, 27 novembre.
- Taille du téléphone : kibuo suit la police et l'affichage d'Android jusqu'à 115 % au total, plus petit il suit le téléphone ; ailleurs il réarrange au lieu de couper (serrer d'abord, puis réarranger ; côte à côte, toujours les mêmes lignes ; toutes les lignes d'une carte à la fois) : DIRECTION et PRODUCT, 4 décembre.
- Ordre des catégories (10 décembre) : Q1 à Q6 « comme recommandé », puis la variante A sur place : PRODUCT, « Comptes et opérations » ; DIRECTION, « Ranger les catégories » ; la ligne soulevée en Nuit dans SYSTEM. Retirée, une sous-catégorie compte toujours avec sa catégorie : PRODUCT, même section.
- Les corrections du 12 et du 13 décembre (Q1 à Q9, « comme recommandé ») : PRODUCT, « Rappels et alertes » (les canaux) et « Comptes et opérations » (le nom d'une opération, d'un brouillon, d'une récurrence) ; DIRECTION, « Relevé le 12 décembre 2026 ». Q10 : une espace insécable avant ? ! : ; » et %, et après « ; SYSTEM, « Le ton des textes », et AGENTS.md, « Languages ».
- La fenêtre des guides garde la même marge de 8 de chaque côté et entoure toute la carte du groupe montré ; la fenêtre et la carte du guide sont dans le kit (`GuideSpotlight`, `GuideCard`) : DIRECTION, « Guides », 26 novembre.
- Domaine et marque : on reste sur `kibuo.app`, `kibuo.com` n'est pas réservé pour l'instant ; « kibuo » est libre en RDC, confirmé : BRAND, 14 décembre.
- Captures qui accompagnent : trois thèmes, une ouverture par thème, des écrans clairs avec une capture en Nuit, des chiffres vrais seulement ; repoussées au passage en production : backlog/fiche-google-play.md, 14 décembre.

## Questions ouvertes (attendent le propriétaire)

- Les précisions de mise en œuvre de la tuile agrandie, notées « à confirmer » dans PRODUCT (27 novembre).
- Les précisions de mise en œuvre des livraisons 1 et 2 de l'Aperçu, notées « à confirmer » dans PRODUCT, et les écarts de la livraison 2 notés dans DIRECTION (ordre des tuiles, couleur de Catégorie n° 1, budget sur une semaine).

## Défauts connus et dettes

- **Pas vu sur un vrai téléphone** : ouvrir kibuo en touchant un `.kibuo` dans Fichiers ou WhatsApp (simulé sur l'émulateur par une intention `VIEW`, à vérifier sur le Poco X3) ; le plafond à 115 % et les mises en page qui s'adaptent (fusionnés sans essai à la demande du propriétaire, le 4 décembre : à regarder sur le Poco X3 avec la police et l'affichage au plus grand), et les feuilles relevées le 13 décembre, avec les espaces insécables du français.
- **Vu seulement par les tests** : le code des actions importantes pour changer ou retirer le mot de passe des sauvegardes ; une restauration qui ouvre une sauvegarde chiffrée avec le mot de passe retenu sans le demander, et la copie d'avant chiffrée ; la langue rendue par une restauration ; la feuille de départ avec une sauvegarde chiffrée ; « J'ai une sauvegarde » sur l'écran des données illisibles ; une sauvegarde automatique due faite kibuo fermé (la sauvegarde à l'ouverture a, elle, été vue le 25 novembre sur le profil d'essai), et sa notification d'échec (l'émulateur refuse d'avancer l'horloge par adb ; le moteur de fond a été lancé et s'arrête proprement quand rien n'est dû) ; deux sauvegardes à la fois, l'une manuelle ou la copie d'avant restauration, l'autre automatique (2 décembre).
- **À surveiller sur le Poco X3** : que la tâche de fond de Xiaomi produise bien un `kibuo-auto-…` au bout d'une semaine sans ouvrir kibuo (installé le 24 novembre).
- **À confirmer par le propriétaire** : le texte de la politique de confidentialité (rédigé le 25 novembre, à relire), et l'aide de la langue réduite à « Les nombres et les dates suivent la langue. ».
- Le message en bas de l'écran garde la coche menthe même pour un échec (sauvegarde manuelle et automatique) : une icône d'alerte serait plus juste, écart au kit à proposer.
- Les sauvegardes faites avant le 24 novembre (soir) ne portent pas la langue.
- Si kibuo est fermé pendant que le code de récupération est affiché, le code n'a jamais été confirmé.
- Les groupes de comptes repliés ne sont pas retenus ; un compte archivé ne peut pas être rétabli.
- 36 des 258 planches du canvas ne sont rattachées à aucune page : variantes écartées, classées dans [DIRECTION.md](design/DIRECTION.md#variantes-écartées-et-pourquoi), souvent sans raison écrite.
- La planche P1 du chiffrement de sauvegarde (`sauvegarde-variantes.html`) n'est ni dans le canvas exporté ni dans le dépôt.
- iOS : chaque API propre à Android est notée dans [backlog/ios.md](backlog/ios.md) ; rien n'est porté.

Les pièges déjà rencontrés et leur solution sont dans [PIEGES.md](PIEGES.md).
