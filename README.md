# Plateforme de partage musical

Projet de module cloud, inspiré de SoundCloud. L'infrastructure J1 (deux VM nginx privées, volumes, gateway, load balancer et S3) a été recréée puis détruite en C9 le 03/12/2026. Seul le bootstrap du bucket d'état reste en place. L'application musicale reste à développer.

## Infrastructure

Le code et les commandes de déploiement, de chargement des identifiants du backend et de vérification sont dans [infra/README.md](infra/README.md). Les identifiants, variables locales, états et plans Terraform sont exclus de Git.

## Dossier d'hébergement

- [ADR 0000 : choix de l'hébergeur](docs/adr/0000-hebergeur.md).
- [Récapitulatif de l'hébergement](docs/hebergement.md).
- [Estimation des coûts et nettoyage](docs/couts.md).
- [Fiche sujet](docs/fiche-sujet.md).
- [Version initiale de la fiche sujet](docs/fiche-sujet-j1-initiale.md), conservée pour la comparaison de J2.
- [Note fournisseur](docs/note-fournisseur.md).
- [Validation par outils](docs/validation.txt).
- [Preuves de recréation et de nettoyage C9](docs/recreation-nettoyage.md).
- [Journal IA](docs/journal-ia.md).

Le dossier décrit l'état J1 et son nettoyage final au 03/12/2026. L'alerte est active au seuil de 3,00 € HT ; le dernier relevé utilisateur après C9 est de 0,17 € HT. Ce cumul affiché peut encore évoluer et n'est pas une facture définitive.
