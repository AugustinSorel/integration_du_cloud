# ADR 0000 : héberger le projet chez OVHcloud

- **Statut :** accepté (choix imposé par le module).
- **Date :** 2026-12-03.
- **Décideurs :** enseignant pour le fournisseur et le périmètre J1 ; Augustin Sore et Hugo Leyx-valade pour la mise en œuvre. Préfixe technique : `grp6`.

## Contexte

Le projet est une plateforme de partage musical : dépôt de sons, traitement asynchrone, écoute et playlists. Les démonstrations utilisent des comptes fictifs et des sons synthétiques, sans données personnelles réelles ni contenus de tiers. Le module impose OVHcloud, Terraform et une infrastructure recréable ; la disponibilité attendue en J1 est celle d'une démonstration, pas d'un service de production. Le budget doit rester réduit ; l'alerte est active au seuil de 3,00 € HT, sans coupure automatique des ressources, selon la confirmation de l'utilisateur. En J1, seules les pages nginx de validation sont déployées, pas l'application musicale.

## Décision

Utiliser OVHcloud Public Cloud : deux VM privées et leurs volumes à Varsovie (`WAW1`, région 1-AZ), une gateway SNAT et un load balancer Octavia public ; stockage objet S3 applicatif à `WAW` et état Terraform dans un bucket indépendant versionné à Gravelines (`GRA`, France), le tout décrit en Terraform [S1, S2].

## Comparaison

Comparaison fonctionnelle, pas appel d'offres : aucune supériorité tarifaire sur AWS ou Scaleway n'est démontrée. Sources consultées le **03/12/2026**.

| Critère | Poids pour le sujet | OVHcloud | AWS | Scaleway | Sources |
| --- | --- | --- | --- | --- | --- |
| Localisation, droit applicable | Fort si données réelles demain | Fournisseur français ; données du TP en Pologne et France, pas exclusivement en France | Régions UE dont Paris ; groupe américain, analyse juridique à faire | Alternative européenne ; régions UE dont Paris et Varsovie | S1, S4, S5 ; région UE seule ne garantit pas tous les traitements en UE |
| Certifications utiles | Faible pour données synthétiques | Compute/Storage figurent dans le périmètre ISO 27001/27017 publié ; périmètre exact des autres services à vérifier, pas de revendication SecNumCloud | Périmètre du service à vérifier avant données sensibles | Périmètre du service à vérifier avant données sensibles | S3 ; aucune certification de l'application déduite |
| Services nécessaires | Fort | VM, volumes, gateway, Octavia et S3 | EC2, EBS, ELB, S3 ; sortie Internet à configurer | Instances, Block Storage, Public Gateway, Load Balancer, Object Storage | S2, S4, S5 |
| Coût mensuel, 730 h | Fort | Environ 28,10 € HT, hypothèses et tarifs dans `../couts.md` | Non chiffré à périmètre égal | Non chiffré à périmètre égal | S6 ; aucun classement économique |
| Réversibilité | Fort | OpenStack et S3 ; ressources réseau `ovh_cloud_*` spécifiques | API et ressources d'infrastructure AWS à adapter ; export des données nécessaire | S3 compatible ; ressources d'infrastructure Scaleway à adapter | S2, S4, S5 |
| Compétences du groupe | Fort | CLI et Terraform expérimentés pendant J1 | Compétences non évaluées dans ce TP | Compétences non évaluées dans ce TP | Expérience du groupe ; pas d'affirmation externe |

## Si nous avions eu le choix

Nous garderions OVHcloud pour ce prototype pédagogique : environnement déjà accessible, exercice validé et primitives adaptées. Pour une production, nous demanderions des devis comparables, une analyse juridique et des objectifs de restauration avant de confirmer ce choix.

## Conséquences

- **Positives :** automatisation reproductible, VM sans exposition directe, fichiers séparés du calcul et état distant partagé.
- **Négatives :** une seule AZ à Varsovie ; deux VM ne protègent pas contre une panne d'AZ. HTTP sans TLS, pas de sauvegarde des données applicatives ni de verrou Terraform : acceptable en TP, pas en production. Le choix imposé ne prouve pas le meilleur coût.
- **Dépendance au fournisseur :** les données et protocoles S3, HTTP et OpenStack sont exportables ; il faut adapter `network.tf`, `storage.tf`, le bootstrap, les identités/politiques et les endpoints pour partir, ainsi que tester les différences S3. PostgreSQL et RabbitMQ sont seulement prévus, pas encore déployés.
- **À revoir si :** ouverture à des utilisateurs réels, données personnelles, exigence multi-AZ, TLS, restauration garantie, hausse de volume/charge ou service absent du catalogue.

## Sources

Toutes consultées le **03/12/2026** :

- **S1 :** https://www.ovhcloud.com/fr/about-us/global-infrastructure/regions/ ; `WAW1` à Varsovie, 1-AZ, et Gravelines en France.
- **S2 :** https://www.ovhcloud.com/fr/public-cloud/ ; OpenStack, stockage S3 et services Public Cloud.
- **S3 :** https://www.ovhcloud.com/fr/compliance/iso-27001-27017-27018/ ; périmètres publiés, sans assimilation au Public Cloud SecNumCloud.
- **S4 :** https://aws.amazon.com/about-aws/global-infrastructure/regional-product-services/ ; régions et services de base AWS.
- **S5 :** https://www.scaleway.com/en/product-availability-by-region/ ; régions et familles de services disponibles.
- **S6 :** https://www.ovhcloud.com/fr/public-cloud/prices/ ; prix EUR HT, calcul explicité dans `../couts.md`.
