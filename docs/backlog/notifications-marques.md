---
title: Guide de réglage des notifications selon les marques
milestone: Version 0.5
labels: [notifications]
---

# Guide de réglage des notifications selon les marques

Ce que les téléphones Android font pour retarder ou supprimer les rappels de kibuo, et ce que l'utilisateur doit régler pour qu'ils arrivent à l'heure. Recherche faite les 7 et 8 décembre 2026, en lecture seule sur le code.

Le propriétaire veut **un seul guide pour tout Android** (iOS viendra plus tard). Ce fichier porte donc surtout sur ce qui est commun à tous les téléphones. Les marques n'ont qu'un tableau (section 7) : le nom que chacune donne aux trois mêmes réglages.

Comment lire ce fichier :

- **Sources officielles d'abord** : developer.android.com, le code source d'Android publié par Google (AOSP), l'aide de Google Play et celle des constructeurs. Les pages de developer.android.com et de l'aide Google Play n'affichent pas de date de mise à jour dans la version lue : on note « pas de date affichée ».
- **Source secondaire principale** : dontkillmyapp.com, marquée **secondaire**.
- Ce qui n'a pas pu être confirmé est marqué **non vérifié** et repris en section 9.

**Licence de dontkillmyapp.com.** Le contenu du site est sous licence Creative Commons Attribution 4.0 (CC BY 4.0). On peut le partager et l'adapter, même pour un usage commercial, à condition de citer dontkillmyapp.com ou Urbandroid Team. Le code du site est ouvert, mais pas fait pour être copié en entier. Ce fichier résume avec ses propres mots ; un guide dans kibuo qui reprendrait ses explications devrait le citer. Le pied de page du site dit seulement qu'il s'agit d'un logiciel libre.

Sources :

- [README du dépôt urbandroid-team/dont-kill-my-app](https://github.com/urbandroid-team/dont-kill-my-app/blob/master/README.md), section « Licence », consulté le 8 décembre 2026.
- [Fichier LICENCE du même dépôt](https://github.com/urbandroid-team/dont-kill-my-app/blob/master/LICENCE) (texte CC BY 4.0), consulté le 8 décembre 2026.
- [dontkillmyapp.com/tecno](https://dontkillmyapp.com/tecno), pied de page, consulté le 8 décembre 2026, pas de date affichée.

## En bref

### Ce qui retarde ou supprime un rappel

- Les rappels de kibuo sont des **alarmes inexactes** programmées d'avance. Android ne les fait jamais sonner avant l'heure. Depuis Android 12, il les fait sonner dans l'heure qui suit, sauf en veille profonde ou avec l'économiseur de batterie.
- Sur Android 13 et plus, une appli qu'on n'a pas ouverte depuis **8 jours** peut passer dans le seau « restreint » : **une seule alarme par jour**. Le réglage de batterie « Sans restriction » l'en protège.
- Trois choses font perdre les rappels jusqu'à la prochaine ouverture de kibuo :
  - l'**arrêt forcé**, que certaines marques font quand on ferme l'appli depuis les applis récentes ;
  - le réglage de batterie **« Limitée »** ;
  - un **redémarrage**, quand la marque bloque le démarrage automatique.
- Rouvrir kibuo reprogramme tout.
- Chaque marque ajoute ses propres règles. Google écrit lui-même que les restrictions exactes dépendent du constructeur.

### Ce que l'utilisateur règle, sur tout téléphone

1. Autoriser les notifications de kibuo, et sa catégorie « Rappels ».
2. Mettre la batterie de kibuo « Sans restriction ». Selon la marque, le réglage s'appelle aussi « Non optimisée », « Aucune restriction » (Xiaomi) ou « Apps jamais mises en veille auto. » (Samsung).
3. Là où le réglage existe, activer le démarrage automatique de kibuo.
4. Ne pas fermer kibuo depuis les applis récentes, ou l'y verrouiller quand le téléphone le permet. Après un redémarrage ou une fermeture forcée, ouvrir kibuo une fois.

### Ce que kibuo peut faire

- **Ouvrir les écrans standard d'Android** :
  - les notifications de l'appli et la catégorie « Rappels » (Android 8 et plus) ;
  - les infos de l'appli (toutes versions) ;
  - la liste d'optimisation de la batterie (Android 6 et plus).
- **Prévoir un repli** pour chacun : un écran peut manquer sur certains téléphones.
- **Lire son propre état** :
  - notifications permises, pour l'appli et pour la catégorie ;
  - batterie « Sans restriction » ou « Limitée » ;
  - son seau de veille ;
  - économiseur de batterie allumé ;
  - un arrêt forcé passé (Android 15 et plus) ;
  - la marque du téléphone.
- **Ne pas lire** le démarrage automatique ni le verrouillage propres aux marques : aucune interface publique ne les donne.

### Google Play

- **`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`** : ne pas le demander. Google ne permet de demander l'exemption directe que si la fonction principale de l'appli en dépend. Les cas admis ne couvrent pas une appli de budget.
- **`USE_EXACT_ALARM`** : réservé aux applis dont la fonction principale exige l'heure exacte (réveil, minuteur, agenda). kibuo ne peut pas le publier.
- **`SCHEDULE_EXACT_ALARM`** : permis, mais refusé par défaut depuis Android 14, et l'utilisateur doit l'accorder. Il n'aiderait pas contre le seau restreint, qui compte aussi les alarmes exactes : inutile pour kibuo.

## 1. Comment kibuo programme ses rappels

Faits du dépôt, lus le 8 décembre 2026 sur `main` (commit `d68e497`) :

- **Programmation**
  - À chaque ouverture, `lib/ui/reminders/notifier.dart` remplace tout ce qui était programmé par les notifications des 30 prochains jours.
  - Le mode est `AndroidScheduleMode.inexactAllowWhileIdle`.
  - Dans `flutter_local_notifications` 21.0.0 (version verrouillée par `pubspec.lock`), ce mode appelle `AlarmManagerCompat.setAndAllowWhileIdle` avec `RTC_WAKEUP` (`FlutterLocalNotificationsPlugin.java`, méthode `setupAllowWhileIdleAlarm`). Aucune autorisation spéciale n'est demandée.
- **Redémarrage et mise à jour**
  - `android/app/src/main/AndroidManifest.xml` déclare `RECEIVE_BOOT_COMPLETED`.
  - Le récepteur du plugin écoute `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED` et `QUICKBOOT_POWERON`. Il reprogramme les notifications que le plugin a enregistrées sur le téléphone.
- **Sauvegardes automatiques** : elles passent par WorkManager (`AutoBackupWorker.kt`), avec une vérification par jour quand la batterie n'est pas faible.
- **Catégorie des rappels**
  - Son identifiant est `reminders`.
  - Son nom, « Rappels », est écrit en dur en français dans `notifier.dart` : un téléphone en anglais affiche aussi « Rappels ».
- **Bouton de réglage** : « Ouvrir les réglages du téléphone » lance `Settings.ACTION_APP_NOTIFICATION_SETTINGS` (`MainActivity.kt`, méthode `notificationSettings`). Rien n'est prévu si l'écran manque (voir section 4).

## 2. Ce que fait Android, sur tous les téléphones

### Veille profonde (Doze), Android 6 et plus

- **Quand elle s'active** : le téléphone reste débranché, immobile, écran éteint.
- **Ce qu'Android fait alors** :
  - il coupe le réseau et ignore les maintiens d'éveil ;
  - il reporte les alarmes ordinaires et les tâches de fond (JobScheduler, donc WorkManager) à la prochaine fenêtre de maintenance ;
  - ces fenêtres s'espacent avec le temps.
- **Les alarmes `setAndAllowWhileIdle`**, celles de kibuo, sonnent même en veille profonde. Leur rythme est limité, et les sources ne donnent pas les mêmes chiffres :
  - la page Doze : une alarme au plus toutes les neuf minutes, par appli ;
  - le tableau des limites : 7 par heure ;
  - la référence d'`AlarmManager` : environ une par minute en temps normal, jusqu'à 15 minutes d'écart en veille. Les alarmes en attente partent alors ensemble.
- **Une appli exemptée** (liste « non optimisée ») garde le réseau et des maintiens d'éveil partiels pendant la veille profonde. Ses alarmes ordinaires restent pourtant reportées.

### Le retard permis aux alarmes inexactes

- Une alarme posée avec `set` ou `setAndAllowWhileIdle` ne sonne jamais avant l'heure demandée.
- Depuis Android 12, Android la déclenche dans l'heure qui suit, sauf si une économie d'énergie est active (économiseur de batterie, veille profonde).
- Android peut aussi changer l'ordre de ces alarmes, même entre celles d'une même appli.
- Le commentaire du code (« a few minutes late at worst ») est donc plus optimiste que la documentation.

### Les seaux de veille (App Standby Buckets), Android 9 et plus

Android range chaque appli dans un seau selon l'usage qu'on en fait. Le seau fixe combien d'alarmes et de tâches de fond l'appli peut lancer quand le téléphone est sur batterie.

| Seau | Quand | Alarmes | Tâches de fond (WorkManager) |
|---|---|---|---|
| Actif | appli ouverte, ou notification touchée | sans limite | jusqu'à 20 min par heure glissante depuis Android 16 ; sans limite avant |
| Utilisation régulière (« working set ») | ouverte presque chaque jour | 10 par heure | 10 min par 4 h |
| Fréquent | souvent, pas chaque jour | 2 par heure | 10 min par 12 h |
| Rare | peu utilisée | 1 par heure | 10 min par 24 h |
| Restreint (Android 12 et plus) | voir ci-dessous | **1 par jour, exacte ou non** | une fois par jour, 10 min, groupée avec d'autres applis |

- **Qui va dans le seau restreint** (Android 13 et plus) :
  - une appli sans aucune interaction pendant **8 jours** (45 jours sur Android 12 et 12L) ;
  - une appli qui lance trop de diffusions ou de liaisons en 24 heures.
- **Qui y échappe** :
  - les applis que l'utilisateur a réglées sur « sans restriction » ;
  - les applis de la liste d'exemption de la veille profonde, qui échappent même à toutes les limites des seaux.
- **En charge** : les limites des autres seaux sont levées, pas celles du seau restreint.
- **Le constructeur** choisit ses propres règles pour ranger les applis ; certains s'aident d'un apprentissage automatique.
- **Pour kibuo** : ouvrir l'appli ou toucher l'une de ses notifications la remet « active ». Balayer une notification sans la toucher ne compte pas.

### Le réglage de batterie de l'appli

- **Trois choix sur Android d'origine** (Android 12 et plus) : « Sans restriction », « Optimisée » (par défaut) et « Limitée ». La liste des applis affiche « Restreinte » pour ce dernier choix.
- **Ce que chaque choix change**, dans le code des Réglages d'Android :

  | Choix | Liste d'exemption d'énergie | Arrière-plan |
  |---|---|---|
  | Sans restriction | oui | permis |
  | Optimisée | non | permis |
  | Limitée | non | refusé |

- **Avec « Limitée »** (Android 9 et plus, d'après Google) :
  - en arrière-plan, les alarmes ne sonnent pas et les tâches ne s'exécutent pas ;
  - une appli qui cible Android 13 ou plus ne reçoit plus `BOOT_COMPLETED` tant qu'elle n'a pas été lancée. C'est le cas de kibuo, qui cible l'API 36 : après un redémarrage, plus de rappels jusqu'à l'ouverture ;
  - quand l'utilisateur ouvre l'appli, elle est traitée comme sans restriction le temps de l'usage.
- **Proposition d'Android** : une appli qui consomme trop, par exemple un maintien d'éveil d'une heure écran éteint, peut se voir proposer « Limitée » par Android lui-même.
- **Le constructeur** décide des restrictions exactes, précise Google.

### Arrêt forcé et applis récentes

- **« Forcer l'arrêt »** met l'appli dans l'état « arrêtée » :
  - Android retire tout ce qui la concerne, y compris ses alarmes et ses notifications ;
  - tant qu'elle reste arrêtée, elle ne reçoit aucune diffusion, pas même celle du redémarrage ;
  - elle sort de cet état quand l'utilisateur l'ouvre.
- **Depuis Android 15** :
  - Android annule en plus toutes les intentions en attente de l'appli ;
  - à la première ouverture, il lui envoie `BOOT_COMPLETED` pour qu'elle reprogramme ;
  - l'appli peut savoir qu'elle a été arrêtée (`ApplicationStartInfo.wasForceStopped`, API 35).
- **Fermer l'appli depuis les applis récentes**
  - Android compte ce geste comme une demande de l'utilisateur, au même titre que « Forcer l'arrêt ».
  - Sur Android d'origine, ce geste ne ferme pas l'appli de force, d'après dontkillmyapp (**secondaire**). Que ses alarmes restent est **non vérifié** dans une page officielle : à essayer sur l'émulateur.
  - Sur certaines marques, il ferme l'appli de force : OnePlus selon dontkillmyapp, le bouton « Nettoyer » des applis récentes chez Tecno selon Carlcare.

### Redémarrage du téléphone

- **Les alarmes** sont toutes effacées à l'extinction.
- **`BOOT_COMPLETED`** permet de les reprogrammer, mais l'appli ne le reçoit que si l'utilisateur l'a ouverte au moins une fois. kibuo le fait déjà (récepteur du plugin).
- **Certaines marques retiennent ce signal** tant que le démarrage automatique n'est pas permis :
  - chez vivo, une appli qui démarre en arrière-plan a besoin de « Autostart » (dontkillmyapp) ;
  - l'aide Honor dit qu'après un redémarrage une appli peut ne rien recevoir tant qu'on ne l'a pas ouverte ;
  - les pages Xiaomi lues ne le disent pas.
- **Sans ce signal**, les rappels de kibuo reviennent à sa prochaine ouverture.

### Applis inutilisées depuis des mois (Android 11 et plus)

- **L'hibernation** : après « quelques mois » sans usage, Android met l'appli en hibernation.
  - Il retire ses autorisations. Le texte du réglage, dans Android, ajoute qu'il arrête ses notifications.
  - Sur Android 12 et plus, si l'appli cible Android 12 ou plus, elle ne peut plus lancer de tâches ni d'alarmes en arrière-plan.
  - À la sortie, Android ne reprogramme rien. Il envoie seulement `BOOT_COMPLETED`.
- **Ce qui compte comme usage** : ouvrir l'appli, toucher une de ses notifications. Programmer des alarmes ou faire tourner des tâches ne compte pas.
- **Pour kibuo**, qui ne programme que 30 jours d'avance, l'hibernation ne change rien pour qui l'ouvre au moins une fois par mois.

### L'autorisation des notifications (Android 13 et plus)

- **Nouvelle installation** : les notifications sont coupées par défaut, jusqu'à ce que l'utilisateur les accepte. « Ne pas autoriser » bloque toutes les catégories.
- **Une seule catégorie** peut aussi être coupée, par exemple « Rappels ». L'état de l'appli entière et celui de chaque catégorie se lisent séparément (section 5).

Sources (developer.android.com, consultées le 8 décembre 2026, pas de date affichée sauf mention) :

- [Optimize for Doze and App Standby](https://developer.android.com/training/monitoring-device-state/doze-standby).
- [Power management resource limits](https://developer.android.com/topic/performance/power/power-details) : tableaux par état du téléphone, par état de l'appli et par seau.
- [App Standby Buckets](https://developer.android.com/topic/performance/appstandby) : seau restreint, 8 jours, exemptions, critères des constructeurs.
- [Schedule alarms](https://developer.android.com/develop/background-work/services/alarms/schedule) : alarmes inexactes « dans l'heure » sur Android 12 et plus ; alarmes effacées à l'extinction ; `BOOT_COMPLETED` après un premier lancement.
- [AlarmManager](https://developer.android.com/reference/android/app/AlarmManager) : rythme de `setAndAllowWhileIdle`, ordre des alarmes.
- [Background optimization](https://developer.android.com/topic/performance/background-optimization) : les trois choix de batterie, effets de « Limitée », `BOOT_COMPLETED` refusé.
- [Behavior changes: all apps (Android 15)](https://developer.android.com/about/versions/15/behavior-changes-all) : état « arrêtée ».
- [Android 3.1 APIs](https://developer.android.com/about/versions/android-3.1) : applis arrêtées exclues de toutes les diffusions.
- [Intent](https://developer.android.com/reference/android/content/Intent) : `ACTION_PACKAGE_RESTARTED` (alarmes et notifications retirées), `ACTION_BOOT_COMPLETED`.
- [ApplicationExitInfo](https://developer.android.com/reference/android/app/ApplicationExitInfo) : `REASON_USER_REQUESTED` couvre « Forcer l'arrêt » et la fermeture depuis les applis récentes.
- [App hibernation](https://developer.android.com/topic/performance/app-hibernation).
- [Notification runtime permission](https://developer.android.com/develop/ui/views/notifications/notification-permission).
- Code des Réglages d'Android : [BatteryOptimizeUtils.java](https://android.googlesource.com/platform/packages/apps/Settings/+/refs/heads/android17-release/src/com/android/settings/fuelgauge/BatteryOptimizeUtils.java), branche `android17-release`, consulté le 8 décembre 2026.
- Code de kibuo et du plugin : `lib/ui/reminders/notifier.dart`, `android/app/src/main/AndroidManifest.xml`, `AutoBackupWorker.kt`, `MainActivity.kt` ; plugin dans `~/.pub-cache/hosted/pub.dev/flutter_local_notifications-21.0.0/`. Cible API 36 : `targetSdkVersion` par défaut de Flutter 3.47.9 (`FlutterExtension.kt`).
- **Secondaire** : [dontkillmyapp.com/oneplus](https://dontkillmyapp.com/oneplus), [dontkillmyapp.com/vivo](https://dontkillmyapp.com/vivo), lus dans le dépôt GitHub le 8 décembre 2026 (dossiers modifiés le 9 juin 2026 et le 23 juillet 2024).
- Aide Honor : [Unable to receive notifications from third-party apps](https://www.honor.com/uk/support/content/en-us00685514), consultée les 7 et 8 décembre 2026, pas de date affichée.
- Carlcare (service après-vente de Tecno, Infinix et itel) : [FAQ Cameroun](https://www.carlcare.com/cm/faq/), consultée les 7 et 8 décembre 2026, pas de date affichée.

## 3. Les réglages que l'utilisateur change

Noms d'Android d'origine, tirés des textes des Réglages publiés par Google (Android 17 et Android 12). Chaque marque peut les renommer (section 7).

| Réglage | En français | En anglais | Versions | Pourquoi |
|---|---|---|---|---|
| Notifications | Paramètres › « Notifications » › « Notifications des applis » › kibuo › « Toutes les notifications de kibuo », puis la catégorie « Rappels » | « App notifications » › « All kibuo notifications » | catégories depuis Android 8 ; autorisation demandée depuis Android 13 | sans elles, rien ne s'affiche |
| Batterie sans restriction | « Infos sur l'appli » › « Utilisation de la batterie par l'appli » › « Autoriser l'utilisation en arrière-plan » allumé, puis « Sans restriction » | « App info » › « App battery usage » › « Allow background usage » › « Unrestricted » | Android 12 et plus (voir la note sous le tableau) | sort kibuo du seau restreint ; évite « Limitée » ; garde le redémarrage |
| Même réglage, Android 6 à 11 | « Optimisation de la batterie » › toutes les applis › kibuo › « Non optimisée » ; sur Android 9 à 11, laisser éteinte « Restriction en arrière-plan » | « Battery optimization » › « Not optimized » ; « Background restriction » | Android 6 à 11 | même effet |
| Démarrage automatique | n'existe pas sur Android d'origine | | propre aux marques (section 7) | laisse kibuo se relancer après un redémarrage |
| Verrouillage dans les applis récentes | n'existe pas sur Android d'origine ; un cadenas chez Xiaomi, Huawei, Honor, vivo, Tecno, OnePlus, « Keep open » chez Samsung | | propre aux marques | évite la fermeture forcée quand on « nettoie » |
| Économiseur de batterie | « Batterie » › « Économiseur de batterie » | « Battery Saver » | toutes | retarde les alarmes inexactes |
| Appli inutilisée | « Infos sur l'appli » › « Suspendre l'activité si inutilisée », ou « Gérer l'appli si inutilisée » sur les versions récentes ; Android 12 : « Supprimer autorisations et libérer espace » | « Pause app activity if unused », « Manage app if unused », « Remove permissions and free up space » | Android 11 et plus | évite l'hibernation après des mois sans ouvrir kibuo |
| Alarmes et rappels | « Accès spéciaux des applis » › « Alarmes et rappels » › « Autoriser à définir des alarmes et des rappels » | « Special app access » › « Alarms & reminders » › « Allow setting alarms and reminders » | Android 12 et plus | seulement pour des alarmes exactes : kibuo n'en a pas besoin |

Note sur la batterie :

- Android 12 propose directement les trois choix « Sans restriction », « Optimisée » et « Limitée ».
- Sur les versions récentes, l'interrupteur « Autoriser l'utilisation en arrière-plan » vient d'abord.
- Cet interrupteur serait arrivé avec Android 14 QPR2 (mars 2024), d'après une source **secondaire** seulement.

Dans l'ordre où ils comptent pour kibuo :

1. **Les notifications** : sans elles, rien ne s'affiche.
2. **La batterie « Sans restriction »** : c'est le réglage qui protège le plus, sur toutes les marques.
3. **Le démarrage automatique**, là où il existe : Xiaomi, Transsion, Oppo, Realme, OnePlus, vivo, Huawei, Honor.
4. **Ne pas fermer kibuo de force**, la verrouiller si possible, et l'ouvrir une fois après un redémarrage.

Sources :

- Textes des Réglages d'Android, branche `android17-release` : [res/values/strings.xml](https://android.googlesource.com/platform/packages/apps/Settings/+/refs/heads/android17-release/res/values/strings.xml) et [res/values-fr/strings.xml](https://android.googlesource.com/platform/packages/apps/Settings/+/refs/heads/android17-release/res/values-fr/strings.xml), consultés le 8 décembre 2026.
  - Batterie : `app_battery_usage_title`, `battery_details_title`, `manager_battery_usage_*`, `filter_battery_*`, `high_power_*`.
  - Notifications : `app_notifications_title`, `notification_app_switch_label`.
  - Applis inutilisées : `unused_apps_switch`, `unused_apps_switch_v2`.
  - Autres : `battery_saver`, `special_access`, `application_info_label`.
- Mêmes fichiers sur la branche `android12-release` ([values-fr](https://android.googlesource.com/platform/packages/apps/Settings/+/refs/heads/android12-release/res/values-fr/strings.xml)), consultés le 8 décembre 2026 : `background_activity_title`, les trois choix de batterie, `unused_apps_switch`.
- Textes de SettingsLib, branche `android17-release` ([values-fr](https://android.googlesource.com/platform/frameworks/base/+/refs/heads/android17-release/packages/SettingsLib/res/values-fr/strings.xml)), consultés le 8 décembre 2026 : `alarms_and_reminders_*`.
- [App hibernation](https://developer.android.com/topic/performance/app-hibernation) : nom du réglage selon la version d'Android ; consulté le 8 décembre 2026, pas de date affichée.
- Aide Pixel : [Activer les options de batterie adaptative et d'optimisation de la batterie](https://support.google.com/pixelphone/answer/7015477?hl=fr) et [Gérer les applications inutilisées](https://support.google.com/pixelphone/answer/13627979?hl=fr), consultées les 7 et 8 décembre 2026, pas de date affichée.
- **Secondaire** : [Android 14 QPR2 on Pixel redesigns App battery usage settings](https://9to5google.com/2024/03/15/android-14-qpr2-app-battery-usage/), 9to5Google, publié le 15 mars 2024, consulté les 7 et 8 décembre 2026.
- Verrouillage dans les applis récentes : voir les sources de la section 7, et [Manage Recent apps on your Galaxy phone or tablet](https://www.samsung.com/us/support/answer/ANS10001359/) (Samsung, « Keep open »), consulté les 7 et 8 décembre 2026, pas de date affichée.

## 4. Les écrans que kibuo peut ouvrir

Les niveaux d'API viennent du fichier `api-versions.xml` du SDK Android 37 installé sur l'ordinateur du propriétaire.

| Écran | Action | API | À fournir | Remarques |
|---|---|---|---|---|
| Notifications de kibuo | `Settings.ACTION_APP_NOTIFICATION_SETTINGS` | 26 | extra `Settings.EXTRA_APP_PACKAGE` (26) : nom du paquet | ce que kibuo ouvre aujourd'hui ; sur Android 13 et plus, l'utilisateur y rend aussi l'autorisation |
| Catégorie « Rappels » | `Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS` | 26 | `EXTRA_APP_PACKAGE` et `Settings.EXTRA_CHANNEL_ID` (26) : `reminders` | utile quand seule la catégorie est coupée |
| Infos sur l'appli | `Settings.ACTION_APPLICATION_DETAILS_SETTINGS` | 9 | donnée `package:` suivie du nom du paquet | voir les notes sous le tableau |
| Liste d'optimisation de la batterie | `Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS` | 23 | rien | voir les notes sous le tableau |
| Demande directe d'exemption | `Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | 23 | donnée `package:…` et autorisation `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` (23) | une boîte de dialogue ; exclue pour kibuo par Google Play (section 6) |
| Alarmes et rappels | `Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM` | 31 | donnée `package:…` facultative ; avec elle, l'écran répond accordé ou annulé | seulement avec `SCHEDULE_EXACT_ALARM` déclarée ; inutile tant que kibuo garde des alarmes inexactes |
| Économiseur de batterie | `Settings.ACTION_BATTERY_SAVER_SETTINGS` | 22 | rien | la référence prévient que l'écran peut manquer |
| Applis inutilisées | `IntentCompat.createManageUnusedAppRestrictionsIntent` (AndroidX) | toutes, avec AndroidX | nom du paquet | à lancer avec `startActivityForResult`, pas `startActivity`, selon la documentation ; sans AndroidX, la page renvoie vers « Infos sur l'appli » |
| Réglages du téléphone | `Settings.ACTION_SETTINGS` | 1 | rien | dernier repli |

Notes sur deux écrans :

- **Infos sur l'appli**
  - La référence prévient que l'écran peut manquer.
  - De là, l'utilisateur atteint « Batterie », « Notifications » et le réglage des applis inutilisées.
  - Aucune action publique n'ouvre directement la page de batterie d'une appli.
- **Liste d'optimisation de la batterie**
  - Elle ne demande aucune autorisation.
  - L'utilisateur doit souvent choisir d'abord toutes les applis, puis trouver kibuo.
  - « Non optimisée » y met kibuo sur la liste d'exemption, ce que le code d'Android appelle « Sans restriction ».
  - **Non vérifié** : que l'écran s'ouvre encore partout sur Android 12 et plus. Selon dontkillmyapp, Samsung a retiré l'entrée de ses menus sous Android 13.

Le repli :

- **Lancer, puis attraper l'erreur.** Google conseille de lancer l'intention et d'attraper `ActivityNotFoundException`. `startActivity` n'a pas besoin de déclarer `<queries>`. Vérifier d'avance avec `resolveActivity`, en revanche, en demanderait une.
- **Ordre conseillé** : l'écran précis, puis « Infos sur l'appli », puis « Réglages ».
- **Sur `main`** (`d68e497`), la méthode `notificationSettings` de `MainActivity.kt` n'attrape pas cette erreur.
- **Le guide en cours** (`feat/guide-notifications`, pas encore commité le 8 décembre 2026) ouvre « Infos sur l'appli » de la même façon : à revoir avant la fusion.

Les écrans propres aux marques :

- **Samsung**, le seul à en documenter un :
  - action `com.samsung.android.sm.ACTION_OPEN_CHECKABLE_LISTACTIVITY`, paquet `com.samsung.android.lool` ;
  - extra entier `activity_type` : 0 pour les applis en veille, 1 pour la veille profonde, 2 pour les applis jamais en veille ;
  - l'écran ouvre la liste, mais l'utilisateur ajoute kibuo lui-même : aucune appli ne peut s'exempter seule.
- **Xiaomi** : dontkillmyapp écrit qu'il n'existe ni interface ni documentation pour ses réglages propres.
- **Tecno, Oppo, Realme, OnePlus, vivo** : dontkillmyapp ne connaît aucune solution du côté du développeur.
- **Listes de la communauté** : des bibliothèques recensent les noms d'écrans privés, par exemple AutoStarter, dont la dernière modification date du 10 juillet 2021. Ces noms ne viennent pas des constructeurs et changent d'une version à l'autre. Il vaut mieux écrire les étapes en texte et ouvrir « Infos sur l'appli ».

Sources :

- [Settings](https://developer.android.com/reference/android/provider/Settings), référence, consultée le 8 décembre 2026, pas de date affichée : entrées et mises en garde de chaque action.
- `~/Library/Android/sdk/platforms/android-37.0/data/api-versions.xml` (SDK Android, fourni par Google), lu le 8 décembre 2026 : niveaux d'API.
- [Fulfill common use cases while having limited package visibility](https://developer.android.com/training/package-visibility/use-cases), consulté le 8 décembre 2026, pas de date affichée : lancer puis attraper `ActivityNotFoundException`.
- [App hibernation](https://developer.android.com/topic/performance/app-hibernation), consulté le 8 décembre 2026, pas de date affichée.
- [Schedule exact alarms are denied by default (Android 14)](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms), consulté le 8 décembre 2026, pas de date affichée.
- [Samsung Application Management](https://developer.samsung.com/mobile/app-management.html), Samsung Developers, consulté le 8 décembre 2026, pas de date affichée.
- **Secondaire** : dontkillmyapp.com, pages développeur de [xiaomi](https://dontkillmyapp.com/xiaomi), [tecno](https://dontkillmyapp.com/tecno), [oppo](https://dontkillmyapp.com/oppo), [realme](https://dontkillmyapp.com/realme), [oneplus](https://dontkillmyapp.com/oneplus), [vivo](https://dontkillmyapp.com/vivo) et [samsung](https://dontkillmyapp.com/samsung), lues dans le dépôt GitHub le 8 décembre 2026.
- Communauté : [judemanutd/AutoStarter](https://github.com/judemanutd/AutoStarter), licence MIT, dernier commit le 10 juillet 2021, consulté le 8 décembre 2026.

## 5. Ce que kibuo peut lire de son propre état

| Question | Interface | Depuis | Remarque |
|---|---|---|---|
| Notifications permises pour kibuo ? | `NotificationManagerCompat.areNotificationsEnabled()` ; plateforme : `NotificationManager.areNotificationsEnabled()` (24) | toutes, avec AndroidX | kibuo s'en sert déjà (`allowed()`, par le plugin) ; couvre aussi le refus de l'autorisation d'Android 13 |
| Catégorie « Rappels » coupée ? | `NotificationManager.getNotificationChannel("reminders")`, puis `getImportance() == IMPORTANCE_NONE` | 26 | le plugin le donne déjà (`getNotificationChannels()`, champ `importance`) |
| Batterie « Sans restriction » ou « Non optimisée » ? | `PowerManager.isIgnoringBatteryOptimizations(nom du paquet)` | 23 | vrai quand kibuo est sur la liste d'exemption |
| Batterie « Limitée » ? | `ActivityManager.isBackgroundRestricted()` | 28 | vrai quand l'utilisateur a limité l'arrière-plan |
| Seau de veille ? | `UsageStatsManager.getAppStandbyBucket()` | 28 ; valeur `STANDBY_BUCKET_RESTRICTED` : 30 | donne le seau de l'appli elle-même ; les règles de rangement varient selon le constructeur |
| Économiseur de batterie allumé ? | `PowerManager.isPowerSaveMode()` | 21 | |
| Protection contre l'hibernation coupée ? | `PackageManagerCompat.getUnusedAppRestrictionsStatus()` (AndroidX) ; plateforme : `PackageManager.isAutoRevokeWhitelisted()` (30) | toutes, avec AndroidX | Google déconseille l'interface de la plateforme |
| Alarmes exactes permises ? | `AlarmManager.canScheduleExactAlarms()` | 31 | seulement avec des alarmes exactes ; le plugin le donne (`canScheduleExactNotifications`) |
| kibuo a-t-elle été arrêtée de force ? | `ApplicationStartInfo.wasForceStopped()`, par `ActivityManager.getHistoricalProcessStartReasons()` | 35 | voir la note sous le tableau |
| Quelle marque ? | `Build.MANUFACTURER` | 4 | kibuo le lit déjà (`MainActivity.kt`, méthode `phone`) : de quoi montrer la bonne ligne de la section 7 |

Notes :

- **Batterie, dans le code d'Android** : « Sans restriction » met kibuo sur la liste d'exemption, et `isIgnoringBatteryOptimizations` répond oui. « Limitée » refuse l'arrière-plan, et `isBackgroundRestricted` répond oui.
- **Arrêt forcé, avant Android 15** : `getHistoricalProcessExitReasons()` (API 30) donne `REASON_USER_REQUESTED`. Cette raison mêle « Forcer l'arrêt » et la fermeture depuis les applis récentes.

Ce qu'aucune interface publique ne dit :

- **Le démarrage automatique et le verrouillage dans les applis récentes** des marques (Xiaomi, Transsion, Oppo, vivo, Huawei, Honor…).
- **Xiaomi (MIUI)** : la bibliothèque [MIUI-autostart](https://github.com/XomaDev/MIUI-autostart) lit le démarrage automatique par des interfaces cachées de MIUI.
  - Elle a été essayée de MIUI 10 à 14.
  - Android limite l'usage de ces interfaces depuis Android 9.
  - Son propre mode d'emploi prévient qu'une appli qui l'utilise risque d'être refusée par Google Play.
  - À écarter pour kibuo.
- **Samsung** : il ne documente que l'écran de ses listes. Il dit que les applis « en veille » subissent les restrictions d'un seau d'Android. `getAppStandbyBucket` reflète-t-il ces listes ? **Non vérifié.**
- **Tecno** : dontkillmyapp ne connaît aucune solution du côté du développeur.

Sources :

- `api-versions.xml` du SDK Android 37 (voir section 4) : niveaux d'API.
- [PowerManager](https://developer.android.com/reference/android/os/PowerManager), [ActivityManager](https://developer.android.com/reference/android/app/ActivityManager), [UsageStatsManager](https://developer.android.com/reference/android/app/usage/UsageStatsManager), [NotificationManager](https://developer.android.com/reference/android/app/NotificationManager), [ApplicationExitInfo](https://developer.android.com/reference/android/app/ApplicationExitInfo), références, consultées le 8 décembre 2026, pas de date affichée.
- [App Standby Buckets](https://developer.android.com/topic/performance/appstandby) et [Behavior changes: all apps (Android 15)](https://developer.android.com/about/versions/15/behavior-changes-all), consultés le 8 décembre 2026, pas de date affichée.
- [App hibernation](https://developer.android.com/topic/performance/app-hibernation), consulté le 8 décembre 2026 : `getUnusedAppRestrictionsStatus`, interface de la plateforme déconseillée.
- [Restrictions on non-SDK interfaces](https://developer.android.com/guide/app-compatibility/restrictions-non-sdk-interfaces), consulté le 8 décembre 2026, pas de date affichée.
- [BatteryOptimizeUtils.java](https://android.googlesource.com/platform/packages/apps/Settings/+/refs/heads/android17-release/src/com/android/settings/fuelgauge/BatteryOptimizeUtils.java), consulté le 8 décembre 2026.
- Plugin `flutter_local_notifications` 21.0.0 : `areNotificationsEnabled` par `NotificationManagerCompat`, `getNotificationChannels`, `canScheduleExactNotifications` (sources dans `~/.pub-cache`), lus le 8 décembre 2026.
- Communauté : [XomaDev/MIUI-autostart](https://github.com/XomaDev/MIUI-autostart), mode d'emploi, licence MIT, dernière modification le 23 septembre 2025, consulté le 8 décembre 2026.
- [Samsung Application Management](https://developer.samsung.com/mobile/app-management.html), consulté le 8 décembre 2026, pas de date affichée.

## 6. Politique de Google Play

### `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` (API 23)

- **Ce que dit Google**
  - La documentation Android rappelle que les règles de Google Play interdisent de demander l'exemption directe de la veille profonde et des seaux de veille. Seule exception : quand cela casse la fonction principale de l'appli.
  - La référence de `Settings` ajoute que la plupart des applis ne devraient pas s'en servir.
  - La page actuelle de la politique « Permissions and APIs that Access Sensitive Information » ne nomme pas cette autorisation. Nous n'avons trouvé aucune déclaration à remplir dans la Play Console.
- **Les cas que Google accepte**
  - messagerie ou appels qui ne peuvent pas passer par les messages de Firebase (FCM) ;
  - applis de sécurité des personnes ;
  - applis dont la fonction principale est d'automatiser des actions ;
  - compagnon d'un appareil qui doit garder une connexion permanente pour lui donner accès à Internet.
- **Les cas refusés** : messagerie qui peut utiliser FCM ; compagnon qui se synchronise de temps en temps.
- **Pour kibuo** : une appli de budget n'entre dans aucun cas admis, à notre lecture.
  - Ne pas déclarer cette autorisation.
  - Envoyer l'utilisateur vers la liste d'optimisation ou vers « Infos sur l'appli », qui ne demandent aucune autorisation.

### `USE_EXACT_ALARM` (API 33)

- **Ce que fait l'autorisation** : accordée à l'installation, l'utilisateur ne peut pas la retirer.
- **La politique de Google Play**
  - Une appli ne la déclare que si sa fonction principale, visible de l'utilisateur, exige des actions à l'heure précise. Exemples donnés : un réveil ou un minuteur ; un agenda qui notifie ses événements.
  - Les applis qui la demandent sont examinées. Celles qui ne remplissent pas les conditions ne peuvent pas être publiées.
  - Les autres doivent voir si `SCHEDULE_EXACT_ALARM` convient.
  - La règle a été annoncée le 27 juillet 2022.
- **Côté Android** : la page d'Android 14 confirme qu'une version qui la déclare sans y avoir droit ne peut pas être publiée.
- **Pour kibuo** : non.

### `SCHEDULE_EXACT_ALARM` (API 31)

- **Ce que fait l'autorisation**
  - C'est l'accès spécial « Alarmes et rappels », que l'utilisateur accorde lui-même.
  - L'utilisateur ou le système peut le retirer : l'appli s'arrête alors, et ses alarmes exactes à venir sont annulées.
- **Depuis Android 14** : l'autorisation est refusée par défaut aux nouvelles installations d'applis qui ciblent Android 13 ou plus, et aussi après une restauration de sauvegarde. Une appli qui l'avait déjà la garde à la mise à jour d'Android.
- **La politique de Google Play** : c'est l'alternative à `USE_EXACT_ALARM`, avec les mêmes fonctions, mais l'utilisateur doit l'accorder.
  - Une déclaration Play Console est-elle exigée pour cette autorisation ? **Non vérifié.** La politique demande une déclaration, sans dire clairement pour laquelle des deux autorisations.
- **Le conseil de Google** : n'utiliser des alarmes exactes que pour une fonction visible qui exige l'heure précise. Pour une action choisie par l'utilisateur qui doit arriver même en veille, Google conseille `setAndAllowWhileIdle`, ce que fait kibuo.
- **Ses limites** : le seau restreint ne permet qu'une alarme par jour, exacte ou non. En veille profonde, `setExactAndAllowWhileIdle` a la même limite de rythme que `setAndAllowWhileIdle`.

### Pour kibuo

- Garder les alarmes inexactes.
- N'ajouter aucune autorisation.
- Demander « Sans restriction » à l'utilisateur, par les écrans standard.

Sources :

- [Optimize for Doze and App Standby](https://developer.android.com/training/monitoring-device-state/doze-standby), sections « Support for other use cases » et « Acceptable use cases for exemption », consulté le 8 décembre 2026, pas de date affichée.
- [Settings](https://developer.android.com/reference/android/provider/Settings), `ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, consulté le 8 décembre 2026, pas de date affichée.
- [Permissions and APIs that Access Sensitive Information](https://support.google.com/googleplay/android-developer/answer/16558241?hl=en), aide Play Console, section « Exact Alarm Permission », consultée le 8 décembre 2026.
  - Pas de date affichée pour l'article. Ses changements à venir (27 janvier, 14 avril et 25 août 2027) ne touchent ni les alarmes ni la batterie.
  - Même titre et même contenu à l'adresse [answer/9888170](https://support.google.com/googleplay/android-developer/answer/9888170?hl=en).
- [Policy announcement: July 27, 2022](https://support.google.com/googleplay/android-developer/answer/14554661?hl=en), aide Play Console, consultée le 8 décembre 2026.
- [Schedule alarms](https://developer.android.com/develop/background-work/services/alarms/schedule) et [Schedule exact alarms are denied by default (Android 14)](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms), consultés le 8 décembre 2026, pas de date affichée.
- [App Standby Buckets](https://developer.android.com/topic/performance/appstandby), consulté le 8 décembre 2026, pas de date affichée.

## 7. Les marques en un tableau

Les noms tels que les montrent les pages des constructeurs : en français quand elles existent, sinon en anglais. Le chiffre renvoie à la liste des sources sous le tableau.

| Marques | Notifications | Batterie sans restriction | Démarrage automatique |
|---|---|---|---|
| Android d'origine : Pixel, Motorola, Nokia | « Notifications des applis » › kibuo [1][2] | « Utilisation de la batterie par l'appli » › « Autoriser l'utilisation en arrière-plan » › « Sans restriction » [1][3] ; Motorola : « Gérer les applis en arrière-plan » › « Toujours autoriser » [4] | n'existe pas |
| Samsung (One UI) | Paramètres › Notifications › « Notifications de l'application » [5] | Paramètres › Batterie › « Limites utilisation arrière-plan » › « Apps jamais mises en veille auto. » [6][7] ; anglais : « Never auto sleeping apps » [8] ; par appli « Unrestricted », source **secondaire** [9] | aucun réglage de ce nom trouvé ; c'est la liste « jamais en veille » qui compte |
| Xiaomi, Redmi, POCO (MIUI, HyperOS) | Paramètres › « Notifications & Centre de contrôle » › « Notifications d'applications » › « Afficher les notifications » [10][11] | Paramètres › Batterie › kibuo › « Aucune restriction » ; anglais : « No restrictions » [12] | Paramètres › Applications › Autorisations › « Démarrage automatique en arrière-plan » ; anglais : « Background autostart » [13] ; plus ancien, en anglais : Security › Permissions › « Auto-start » [14] |
| Tecno, Infinix, itel (HiOS, XOS, itel OS) | **non vérifié** ; Carlcare ne donne que l'entrée « App & notifications » › « Voir toutes les apps » [15] | **non vérifié** côté constructeur ; Tecno, en anglais : « Battery Lab » › « Battery Saving Settings » › couper « Power Saving Management For Apps » [16] | Phone Master › « Boîte à outils » › « Gestion du démarrage automatique », ou Paramètres › Sécurité › même nom [15] ; anglais : « Auto-start management » [16] |
| Oppo, Realme, OnePlus (ColorOS, realme UI, OxygenOS) | **non vérifié** | Realme : Battery › Power saving settings › App battery management › « Allow background activity » ; Oppo (F1S) : App info › Battery usage › « Run in background » ; OnePlus : « Battery optimization » › « Don't optimize » [17] ; noms français **non vérifiés** | Realme : « Allow auto-launch » ; Oppo sous ColorOS 6 : App info › « Allow Auto Start-up » [17] ; noms français **non vérifiés** |
| vivo (Funtouch OS, OriginOS) | **non vérifié** | Paramètres › Batterie › « Background power consumption management » ou « High background power consumption » [18] | Settings › More settings › Applications › « Autostart » ; Funtouch OS 2.6 et avant : « i Manager » › « App manager » › « Autostart manager » [18] |
| Huawei, Honor (EMUI, Magic UI, MagicOS) | Paramètres › Notifications › kibuo [19] ; Honor, en anglais : « Allow notifications » [20] | « Respecter les optimisations batterie » › « Toutes les applications » › kibuo › « Ne pas autoriser » [21][22] | « Lancement d'application » › couper « Gérée automatiquement » › allumer « Lancement automatique », « Lancement secondaire », « Exécution en arrière-plan » [21][22][23] |

Notes :

- **Xiaomi** : les pages françaises de mi.com sont des traductions automatiques de l'anglais ; le téléphone peut dire autrement. Pour les notifications, la FAQ du Redmi Note 11 écrit « Centre de notifications et de contrôle ». Le guide MIUI 14 en français écrit « Notifications & Centre de contrôle ». Les FAQ visent un modèle et ne nomment jamais la version de MIUI ou d'HyperOS.
- **Oppo, Realme, OnePlus et vivo** : les pages d'aide des constructeurs n'ont pas pu être lues sans navigateur. Les noms viennent de dontkillmyapp, source **secondaire**.
- **Huawei** : les téléphones vendus avec les services de Huawei (HMS) n'ont pas les services Google préinstallés, Google Play compris [24]. kibuo, distribué par Google Play, ne s'y installe donc pas par cette voie.

Sources (pages des constructeurs consultées les 7 et 8 décembre 2026 ; dontkillmyapp lu dans son dépôt GitHub le 8 décembre 2026) :

1. Textes des Réglages d'Android, branche `android17-release` ([values-fr](https://android.googlesource.com/platform/packages/apps/Settings/+/refs/heads/android17-release/res/values-fr/strings.xml)).
2. Aide Android : [Contrôler les notifications sur Android](https://support.google.com/android/answer/9079661?hl=fr), pas de date affichée.
3. Aide Pixel : [Activer les options de batterie adaptative et d'optimisation de la batterie](https://support.google.com/pixelphone/answer/7015477?hl=fr), pas de date affichée.
4. Aide Motorola : [Prolongation de l'autonomie de la batterie (moto g77 power, Android 16)](https://help.motorola.com/hc/3736/16/global/fr-fr/CGd0e521.html), pas de date affichée.
5. Samsung Afrique : [Que faire si les notifications ne s'affichent pas…](https://www.samsung.com/africa_fr/support/mobile-devices/what-to-do-if-notifications-are-not-showing-or-there-is-no-sound-on-your-samsung-galaxy-device/), datée du 25 mai 2026.
6. Samsung France : [Optimisation de l'autonomie de la batterie](https://www.samsung.com/fr/support/galaxy-battery/optimisation-de-la-batterie/), pas de date affichée.
7. Samsung Canada : [Activer et utiliser le mode Économie d'énergie](https://www.samsung.com/ca_fr/support/mobile-devices/power-saving-mode-on-your-samsung-galaxy/), datée du 27 mai 2026.
8. Samsung États-Unis : [Get the most out of your Galaxy phone or tablet battery](https://www.samsung.com/us/support/answer/ANS10002534) (One UI 7), pas de date affichée.
9. **Secondaire** : [Some apps not working on your Galaxy phone?](https://9to5google.com/2023/02/17/galaxy-phone-unrestricted-access/), 9to5Google, 17 février 2023.
10. Xiaomi : [Impossible de recevoir des notifications sur le Redmi Note 11](https://www.mi.com/fr/support/faq/details/KA-446751/), pas de date affichée.
11. Xiaomi : [Manuel de l'utilisateur générique pour MIUI 14](https://alsgp0.fds.api.xiaomi.com/gl123/Generic%20User%20Guide%20for%20MIUI%2014/Generic%20User%20Guide%20for%20MIUI%2014%20fr.pdf) (PDF), pages 35 et 36, pas de date affichée.
12. Xiaomi : [Pourquoi certaines applications ne peuvent-elles pas accéder à Internet… Xiaomi 15](https://www.mi.com/fr/support/faq/details/KA-781958/), pas de date affichée.
13. Xiaomi : [Démarrage automatique en arrière-plan, Xiaomi 14T](https://www.mi.com/fr/support/faq/details/KA-731928/) et [Redmi 13C 5G](https://www.mi.com/fr/support/faq/details/KA-713279/), pas de date affichée.
14. **Secondaire** : [dontkillmyapp.com/xiaomi](https://dontkillmyapp.com/xiaomi), dossier modifié le 1er août 2024.
15. Carlcare (service après-vente de Transsion) : [FAQ Cameroun, en français](https://www.carlcare.com/cm/faq/), commune à itel, Tecno et Infinix, pas de date affichée.
16. **Secondaire** : [dontkillmyapp.com/tecno](https://dontkillmyapp.com/tecno), dossier modifié le 19 juillet 2024. Pas de page pour Infinix ni itel.
17. **Secondaire** : [dontkillmyapp.com/oppo](https://dontkillmyapp.com/oppo) (24 juillet 2024), [/realme](https://dontkillmyapp.com/realme) (10 février 2026), [/oneplus](https://dontkillmyapp.com/oneplus) (9 juin 2026).
18. **Secondaire** : [dontkillmyapp.com/vivo](https://dontkillmyapp.com/vivo), dossier modifié le 23 juillet 2024 ; le chemin « Autostart » y est donné « d'après vivo ».
19. Huawei : [Autres paramètres de notifications d'applications](https://consumer.huawei.com/ch-fr/support/content/fr-fr15777539) (page d'une tablette), pas de date affichée.
20. Honor : [Unable to receive notifications from third-party apps](https://www.honor.com/uk/support/content/en-us00685514), pas de date affichée.
21. Huawei : [Impossible d'exécuter les applications en arrière-plan sur mon téléphone/ma tablette HUAWEI](https://consumer.huawei.com/fr/support/content/fr-fr00428704/), relue le 8 décembre 2026, pas de date affichée ; et [L'alarme ne se déclenche pas comme prévu](https://consumer.huawei.com/fr/support/content/fr-fr00409667/), pas de date affichée.
22. Honor : [Une application qui s'exécute en arrière-plan redémarre…](https://www.honor.com/fr/support/content/fr-fr00406916/), pas de date affichée.
23. Honor Belgique : [Une alarme ne se déclenche pas comme prévu](https://www.honor.com/be-fr/support/content/fr-fr00409667/), pas de date affichée.
24. Huawei : [page sur AppGallery et les téléphones sans services Google](https://consumer.huawei.com/fr/campaign/mate30-pro-answer/), pas de date affichée.

## 8. Pour les essais

Commandes données par Google pour l'émulateur :

- **Veille profonde** : `adb shell dumpsys deviceidle force-idle`, puis `adb shell dumpsys deviceidle unforce` et `adb shell dumpsys battery reset`.
- **Seau de veille**
  - D'abord `adb shell dumpsys battery unplug`.
  - Puis `adb shell am set-standby-bucket app.kibuo rare`. La page cite `active`, `working_set`, `frequent` et `rare`, pas `restricted`.
  - Pour lire le seau : `adb shell am get-standby-bucket app.kibuo`.
- **Batterie « Limitée »** : `adb shell cmd appops set app.kibuo RUN_ANY_IN_BACKGROUND ignore`, puis `allow` pour revenir.
- **Économiseur de batterie** : `adb shell settings put global low_power 1`, puis `adb shell dumpsys battery reset`.
- **Hibernation** : les commandes sont sur la page [App hibernation](https://developer.android.com/topic/performance/app-hibernation).

Le téléphone du propriétaire :

- `docs/WORKING.md` note un Poco X3 NFC (M2007J20CG) sous Android 15.
- La page de téléchargement de Xiaomi ne propose pour ce modèle que MIUI 14, au plus (codes `V14.0.x.0.SJG…`). Les noms des fichiers finissent par `_12.0.zip`, ce qui indique Android 12.
- La liste de fin de suivi de Xiaomi, mise à jour le 4 décembre 2026, contient les versions russe, indonésienne et turque du POCO X3 NFC, pas la version mondiale.
- Ce téléphone porte donc probablement un système non officiel, qui ne montre pas forcément les réglages de MIUI. **Non vérifié** : le numéro de version dans « À propos du téléphone » le dira.

Sources :

- [Test power-related issues](https://developer.android.com/topic/performance/power/test-power) et [Optimize for Doze and App Standby](https://developer.android.com/training/monitoring-device-state/doze-standby), consultés le 8 décembre 2026, pas de date affichée.
- Xiaomi Community : [téléchargement des ROM du POCO X3 NFC](https://c.mi.com/global/miuidownload/detail/device/1900385), signée « MIUI Official Team », consultée les 7 et 8 décembre 2026, pas de date affichée.
- Xiaomi Security Center : [liste des téléphones en fin de suivi](https://trust.mi.com/misrc/updates/phone), données mises à jour le 4 décembre 2026, consultée les 7 et 8 décembre 2026.

## 9. Non vérifié ou contradictoire

- **Pages des constructeurs**
  - Oppo, Realme, OnePlus et vivo : leurs pages d'aide n'ont pas pu être lues sans navigateur, par exemple la FAQ realme « Why I cannot receive notifications of third-party apps? ». Leurs noms de menus viennent de dontkillmyapp seulement.
  - Tecno, Infinix et itel : ni le constructeur ni Carlcare ne donnent les chemins des notifications et de la batterie. La FAQ française de tecno.com ne se lit pas sans navigateur.
  - Samsung : le nom français du choix par appli, « Unrestricted » en anglais, n'apparaît sur aucune page de Samsung lue.
- **Versions**
  - Xiaomi : les différences entre MIUI 12 à 14 et HyperOS ne sont pas confirmées ; les FAQ ne citent aucune version.
  - Android d'origine : la version exacte où l'interrupteur « Autoriser l'utilisation en arrière-plan » est arrivé ne vient que d'une source secondaire.
- **Comportements**
  - Sur Android d'origine, fermer l'appli depuis les applis récentes laisse-t-il ses alarmes en place ? À essayer sur l'émulateur.
  - Qu'un démarrage automatique coupé bloque `BOOT_COMPLETED` chez Xiaomi : aucune page Xiaomi lue ne le dit ; dontkillmyapp le dit pour vivo et l'aide Honor le laisse entendre.
- **Interfaces**
  - `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS` ouvre-t-il encore un écran sur chaque marque en Android 12 et plus ?
  - `getAppStandbyBucket` reflète-t-il les listes « en veille » de Samsung ?
- **Google Play**
  - Une déclaration Play Console est-elle exigée pour `SCHEDULE_EXACT_ALARM` ?
  - Aucune page de politique de Google Play ne nomme `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` : la règle écrite est la note de la documentation Android.
- **Chiffres contradictoires** sur le rythme des alarmes en veille profonde : une toutes les neuf minutes (page Doze), 7 par heure (tableau des limites), jusqu'à 15 minutes d'écart (référence d'`AlarmManager`).
