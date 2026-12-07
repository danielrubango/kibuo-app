---
title: Poids de l'app
milestone: Outillage
labels: [poids]
---

# Poids de l'app

Ce qui pèse dans kibuo, mesuré le 7 décembre 2026 dans le paquet du 4 décembre, pour un téléphone comme le Poco X3 (arm64), avant compression : le code de kibuo et celui de Flutter, 22 Mo ; la base chiffrée (SQLite3 Multiple Ciphers), 2 Mo ; les images de l'aide, 2,3 Mo (depuis le 7 décembre) ; les polices, 1,2 Mo, dont Inter seule 856 Ko. Les icônes Phosphor sont déjà réduites à celles utilisées par la version de publication. Le code ne peut pas se télécharger plus tard.

Pour alléger sans internet, quand le poids gênera :

- **Police Inter allégée** : ne garder que l'alphabet latin et les symboles des devises, environ 300 Ko au lieu de 856, pour tout le monde. Vérifier les symboles des quelque 150 devises proposées ; un caractère absent passe par la police du téléphone.
- **Images de l'aide à la demande par Google Play** (Play Asset Delivery) : elles restent dans le paquet, et Google Play ne les télécharge que la première fois qu'une réponse est ouverte. Plus de code Android, rien pour une installation hors de Google Play (émulateur, versions d'essai), et iOS a son propre système. Jamais depuis notre site : décision du propriétaire du 7 décembre 2026 (PRODUCT, « Aide et support, version 0.5 »).
- **Images moins fines** : 1,9 Mo (585 de large, qualité 70) ou 1,5 Mo (468, floues sur un écran comme celui du Poco X3), au lieu de 2,3 Mo (702, qualité 75), dans `tool/help_images.sh`.
- Refaire les captures de l'aide seulement quand un écran montré change : elles portent les dates du jour où elles sont faites, donc chaque nouvelle série fait retélécharger toutes les images à la mise à jour.
