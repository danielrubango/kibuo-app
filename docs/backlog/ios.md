---
title: Portage sur iOS
milestone: iOS
labels: [plateforme]
---

# Portage sur iOS

Le code Flutter reste compilable pour iOS, mais iOS n'est ni testé ni publié avant la stabilisation d'Android.

## Registre des spécificités Android

À compléter dans le même changement que tout ajout dépendant d'Android.

| Fonction | Élément propre à Android | Équivalent iOS | État |
|---|---|---|---|
| Langue de l'application | Liste des langues dans « Langue de l'application » d'Android 13+ (`res/xml/locales_config.xml`) | Langues déclarées dans le projet iOS, pour le choix de langue par appli des Réglages | À faire |
| Empreinte | `local_auth` sur Android : activité `FlutterFragmentActivity`, thème AppCompat, permission `USE_BIOMETRIC` | Face ID et Touch ID, avec la mention d'usage `NSFaceIDUsageDescription` | À faire |
| Confidentialité | `FLAG_SECURE` contre les captures, `setRecentsScreenshotEnabled` (Android 13+) pour masquer l'aperçu, canal `kibuo/privacy` dans `MainActivity` | Écran de masquage à la sortie de l'appli (iOS ne bloque pas les captures) | À faire |
| Réclamer une créance | Menu de partage d'Android (`Intent.ACTION_SEND`, méthode `shareText` du canal `kibuo/device`) pour envoyer le message par SMS, WhatsApp… | Feuille de partage iOS (`UIActivityViewController`) avec le même texte, ou `share_plus`, déjà dans l'app pour l'export CSV | À faire |
| Copie des données | `KibuoBackupAgent` : copie par Android seulement avec un code de récupération et le réglage actif ; `data_extraction_rules.xml` et `backup_rules.xml` limitent la copie à `kibuo.db`, `kibuo-key.json` et au dossier chiffré `attachments/` | Sauvegarde iCloud et transfert d'iPhone limités aux mêmes fichiers, selon le même réglage ; le reste exclu (`isExcludedFromBackup`) | À faire |
| Coffre de la clé | `flutter_secure_storage` sur le Keystore d'Android | Trousseau iOS sans synchronisation iCloud (option d'accessibilité « cet appareil uniquement ») | À faire |
| Pays du téléphone | Canal `kibuo/device` : pays du réseau ou de la carte SIM (`TelephonyManager`), sinon des réglages du système | Pays de la région des Réglages (`Locale.current.region`) | À faire |
| Apparence | Canal `kibuo/device`, méthode `appNightMode` : `UiModeManager.setApplicationNightMode` (Android 12+), pour que l'écran de démarrage d'Android suive le choix de kibuo ; Android 8 à 11 ouvrent dans le réglage du téléphone | `overrideUserInterfaceStyle` de la fenêtre, et l'écran de lancement dans le style choisi | À faire |
| Langue choisie au premier lancement | Canal `kibuo/device`, méthode `appLanguage` : `LocaleManager.setApplicationLocales` (Android 13+), sinon langue gardée par kibuo | Langue par appli des Réglages iOS (ouvrir les Réglages de l'appli), sinon langue gardée par kibuo | À faire |
| Pièces jointes : photo et galerie | `image_picker` (appareil photo, galerie, réduction à 1 600 px) | Mentions `NSCameraUsageDescription` et `NSPhotoLibraryUsageDescription` dans Info.plist | À faire |
| Pièces jointes : fichiers | `file_picker` (PDF et images) | Sélecteur de documents iOS ; vérifier les PDF venant d'iCloud Drive | À faire |
| Pièces jointes : première page d'un PDF | `pdfx` (PdfRenderer d'Android) | Vérifier le rendu PDFKit sur iOS | À faire |
| Export CSV, copie d'une sauvegarde | `share_plus` (`lib/ui/backup/share_file.dart`) : menu de partage d'Android (`ACTION_SEND`, avec le FileProvider du plugin) ; le fichier passe par le cache privé de kibuo : la copie de kibuo est effacée juste après, celle du plugin (dossier `share_plus`) au partage suivant | Feuille de partage iOS (`UIActivityViewController`) par le même plugin ; sur iPad, donner `sharePositionOrigin` pour ancrer la feuille au bouton | À faire |
| Pièces jointes : « Ouvrir avec… » | `open_filex` (FileProvider ; ses permissions de lecture du stockage sont retirées du manifeste) | Feuille de partage iOS (UIDocumentInteractionController) ; la copie en clair va dans le cache | À faire |
| Pièces jointes : copie Android | Dossier `attachments/` inclus dans la copie Android, chiffré (ADR 0011) | Exclure le dossier de la sauvegarde iCloud, comme la base | À faire |
| Sauvegardes automatiques | `AutoBackupWorker` (WorkManager, `androidx.work`) : chaque jour, batterie pas faible, un moteur Flutter sans écran lance `autoBackupMain` ; canal `kibuo/auto-backup` (`schedule`, `finished`) ; le dossier `kibuo/folder` (`list`, `delete`, remplacement d'un fichier du même nom) marche sans activité ; kibuo à l'écran (`MainActivity.visible`, posé par `onStart` et `onStop`), la vérification ne fait rien : kibuo sauvegarde lui-même, et deux sauvegardes à la fois se heurtaient (2 décembre 2026) | `BGTaskScheduler` (tâche de traitement en arrière-plan, déclarée dans Info.plist), moins régulier qu'Android : la sauvegarde à l'ouverture reste le filet ; dossier choisi par un signet de sécurité ; ne rien faire non plus tant que kibuo est au premier plan | À faire |
| Écran de démarrage | Écran d'Android 12+ (`windowSplashScreenAnimatedIcon`), le logo montré aussi hors de l'écran d'accueil (`windowSplashScreenBehavior` à `icon_preferred`, Android 13+, `values-v33`), retiré sans fondu (`setOnExitAnimationListener` dans `MainActivity`, 29 novembre 2026), sur le fond nuit quand le téléphone est en mode sombre (`values-night/colors.xml`), et fond de lancement d'Android 8 à 11 | Écran de lancement iOS (LaunchScreen) avec le même logo, centré à la même taille que l'écran Kibuo | À faire |
| Sauvegarde manuelle | Choix du dossier par le sélecteur d'Android (`ACTION_OPEN_DOCUMENT_TREE`, droit d'écriture durable) et écriture du fichier par `DocumentsContract`, canal `kibuo/folder` (`BackupFolders.kt`) | Sélecteur de dossier iOS (`UIDocumentPickerViewController` en mode dossier) avec un signet à portée de sécurité pour y réécrire | À faire |
| À propos › Nous écrire | `url_launcher` ouvre un lien `mailto:` ; déclaré dans les `<queries>` du manifeste (Android 11+) | `url_launcher` marche tel quel ; ajouter `mailto` à `LSApplicationQueriesSchemes` seulement si l'on teste avant d'ouvrir | À faire |
| Mesure d'usage (ADR 0013) | Envoi par kibuo lui-même (`HttpClient`), autorisation `INTERNET` ; canal `kibuo/device`, méthode `phone` (`Build.MANUFACTURER`, `Build.MODEL`, `Build.VERSION.RELEASE`) | Même envoi ; fabricant, modèle et version d'iOS par `UIDevice` ; déclaration de confidentialité d'Apple (PrivacyInfo) | À faire |
| Aide et support, « E-mail » | Messagerie ouverte par un lien `mailto:` (`url_launcher`) ; la dernière ligne lit le téléphone par le canal `kibuo/device`, méthode `phone` (`Build.MANUFACTURER`, `Build.MODEL`, `Build.VERSION.RELEASE`) | Même lien `mailto:` ; fabricant, modèle et version d'iOS par `UIDevice` | À faire |
| Guide de réglage des notifications | Un guide générique pour Android (Réglages › Rappels et alertes, Aide et support) : notifications de kibuo, batterie « sans restriction », démarrage automatique, notification d'essai ; canal `kibuo/device`, méthodes `batteryFree` (`PowerManager.isIgnoringBatteryOptimizations`) et `batterySettings` (`Settings.ACTION_APPLICATION_DETAILS_SETTINGS`) | Un guide pour iOS, à écrire quand kibuo y sera (propriétaire, 7 décembre 2026) | À faire |
| Taille du texte et de l'affichage (4 décembre 2026) | La taille d'affichage normale d'Android (`DisplayMetrics.DENSITY_DEVICE_STABLE`, donnée par `MainActivity` dans les arguments de lancement de kibuo, `getDartEntrypointArgs`) : au-delà de 115 %, kibuo se dessine comme à 115 % (`KibuoBinding`, `lib/ui/theme/zoom_cap.dart`) | La taille du texte d'iOS (Dynamic Type, jusqu'à 310 % avec les tailles d'accessibilité) s'arrête déjà par `ZoomCap` ; le zoom de l'écran d'iOS (Luminosité et affichage › Zoom de l'écran) n'a pas de taille normale lue : seul le texte s'arrête, à regarder sur un iPhone | À faire |

## Différences déjà connues

| Sujet | À prévoir sur iOS |
|---|---|
| Biométrie | Face ID et Touch ID, avec la mention d'usage requise |
| Stockage de la clé | Trousseau iOS, en excluant la synchronisation iCloud |
| Rappels | `flutter_local_notifications` (récepteurs Android, désucrage Java) : sur iOS, autorisation à demander via `DarwinInitializationSettings`, limite de 64 notifications programmées, à vérifier ; fuseau via `flutter_timezone` ; la petite icône des notifications (`res/drawable/ic_notification.xml`) et leur vert sont propres à Android : iOS montre l'icône de l'app ; les canaux « Rappels » et « Sauvegardes » aussi (`AndroidNotificationChannel`, renommés dans la langue de kibuo par `createNotificationChannel`) : iOS range les notifications par app, sans canaux |
| Sauvegardes | Sélecteur de fichiers et dossier iCloud ou local |
| Serveur web local | Fonctionne uniquement application ouverte, comme accepté |
| Modèle d'IA système | iPhone 15 Pro ou plus récent, si l'IA embarquée est retenue |

## Étapes

1. Relire le registre et vérifier chaque dépendance sur iOS.
2. Compiler et lancer sur le simulateur.
3. Adapter les permissions et la mise en page.
4. Tester sauvegarde, restauration et transfert depuis Android.
5. Tester sur un iPhone réel, puis publier via TestFlight et l'App Store.
| Restauration | Choix du fichier par le sélecteur d'Android (`ACTION_OPEN_DOCUMENT`) et ouverture de kibuo par un fichier `.kibuo` (filtre `VIEW`), canal `kibuo/backup-file` (`BackupFiles.kt`) | `UIDocumentPickerViewController` pour le fichier, et type de document `.kibuo` déclaré (`CFBundleDocumentTypes`, `UTImportedTypeDeclarations`) avec ouverture par `application(_:open:)` | À faire |
- Politique de confidentialité (site et app) : ajouter la ligne « Sur iOS : … » à « La copie par le système » (sauvegarde iCloud, nouvel iPhone) et à « Effacer vos données » ([backlog/site-public.md](site-public.md), 26 novembre 2026).
