# Note fournisseur : OVHcloud Public Cloud

**Groupe 6, J1, 03/12/2026.** Démonstration nginx recréée puis détruite en C9 ; bootstrap conservé. L'application musicale n'est pas déployée.

## API et provisionnement

CLI et Terraform pilotent des API : Keystone authentifie, Nova gère les instances, Glance les images, Neutron le réseau, Cinder les volumes et Octavia le load balancer. Le provider OVH pilote aussi vRack, gateway et S3. Les ressources Terraform apparaissaient dans les listes OpenStack.

En A4, les listes ont appelé `GET /v2.1/<project_id>/servers/detail` chez Nova et `GET /v3/<project_id>/volumes/detail` chez Cinder. Les extraits montrent Keystone, pas le POST du jeton. La création est asynchrone : retour normalement en `BUILD` (non capturé), puis état `ACTIVE`.

## Calcul et hyperviseur

Deux VM Debian 12 `d2-2` à Varsovie (WAW1) avaient chacune un vCPU, 2 Go de RAM et un disque système de 25 Go. Nova provisionne des VM sur des hyperviseurs KVM : ce ne sont pas deux serveurs physiques dédiés. Leur matériel hôte et leur placement physique ne sont pas connus. OVHcloud gère matériel/virtualisation ; nous gérons Debian, nginx et cloud-init. Deux VM dans une région 1-AZ ne garantissent pas la résilience multi-AZ.

## Réseau et gateway : réponses C1

Le réseau privé est porté par **Neutron dans le vRack**, la gateway par un **routeur Neutron avec SNAT**. Contrairement à A3 (interfaces publique et privée), chaque VM de C avait une seule interface dans `10.0.1.0/24`.

La gateway permet d'installer nginx : le SNAT traduit les IP privées vers l'IPv4 du routeur pour les connexions sortantes. L'entrée passe par une autre IPv4, flottante, associée à la VIP d'Octavia `small` : HTTP:80, round robin, contrôle GET /. Le groupe web limite l'entrée à TCP 80 depuis le sous-réseau, sans SSH public ; le groupe `default` observé en A3 était permissif.

## Stockage et responsabilité des données

Cinder fournit deux volumes **classic de 10 Go**, indépendants des disques système. `/dev/sdb` observé dans `lsblk` correspond à un disque virtuel, pas à un support physique exclusif identifié. En C, les volumes `in-use` étaient montés en ext4 sur `/data`. Leur persistance séparée n'est pas une sauvegarde.

S3 expose des **objets par HTTPS**, pas un disque attaché. Le bucket applicatif WAW était chiffré AES256 : écriture/relecture réussies, autre bucket refusé. L'état Terraform et ses secrets restent dans un bucket GRA indépendant, chiffré et versionné, avec ses clés dédiées. Sans verrou, un seul apply à la fois ; le versioning ne remplace pas une sauvegarde indépendante. Secrets, accès, sauvegardes et destruction restent notre responsabilité.

## Vérifications et sources

Recréation : **169 s**, réponses alternées avec `/data` monté ; listes VM, volumes, LB et IP flottantes vides après nettoyage. Preuves : `notes-cli.md`, `recreation-nettoyage.md`. Architecture KVM/API : énoncé J1. Sources consultées le 03/12/2026 : [OpenStack](https://www.ovhcloud.com/fr/public-cloud/), [régions](https://www.ovhcloud.com/fr/about-us/global-infrastructure/regions/), [IaaS](https://www.ovhcloud.com/fr/learn/what-is-iaas/).
