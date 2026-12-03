# Récapitulatif de l'hébergement

**Dernière mise à jour :** 03/12/2026. **Vérifié avec :** `terraform state list`, `terraform -chdir=bootstrap state list`, listes OpenStack des instances, volumes et IP flottantes, et informations du routeur le 03/12/2026.

## État après C9

Au contrôle final du 03/12/2026 à 18:17 +01:00, l'infrastructure principale est détruite et son état distant est vide. Les listes des VM, volumes, load balancers, IP flottantes et routeurs sont vides ; les réseaux privés du groupe et le bucket applicatif sont supprimés. **Seuls le bootstrap GRA, son bucket d'état et ses identifiants dédiés restent en place**, avec leur état local conservé.

Le schéma et l'inventaire ci-dessous conservent la description de l'infrastructure J1 testée avant destruction : les statuts « En place » des ressources principales sont historiques, pas leur statut actuel. Le bootstrap reste actuel et les composants applicatifs « Prévus » ne sont toujours pas déployés. La recréation a été démontrée en 169 s ; voir [les preuves C9](recreation-nettoyage.md).

## 1. Vue d'ensemble

```text
Internet
  -> IP flottante : openstack_networking_floatingip_v2.web
  -> grp6-lb : Octavia small, VIP privée, écoute HTTP:80
  -> pool grp6-web : ROUND_ROBIN, contrôle GET / attendu HTTP 200
       -> grp6-web-0 (nginx) -> grp6-data-0, 10 Go, /data
       -> grp6-web-1 (nginx) -> grp6-data-1, 10 Go, /data
          réseau privé grp6-net : 10.0.1.0/24
          sortie Internet : grp6-gw (SNAT, IPv4 publique propre)

Fichiers applicatifs -> S3 WAW : grp6-assets-f6e00560
État Terraform      -> S3 GRA : grp6-tfstate-f6e00560
Bootstrap           -> état local distinct, à conserver hors Git
```

| Élément | Valeur |
| --- | --- |
| Fournisseur, projet | OVHcloud Public Cloud du TP, identifié par `var.ovh_project_id` ; préfixe `grp6` |
| Région, zones | Calcul/réseau `WAW1`, Varsovie, 1-AZ ; S3 applicatif `WAW` ; bucket d'état `GRA`, Gravelines, 1-AZ. La zone OpenStack des volumes est nommée `nova`, pas une preuve de multi-AZ |
| Environnements | Poste local Nix pour Terraform/CLI ; infrastructure cloud J1 testée puis détruite en C9. Application musicale non déployée |
| Point d'entrée | Aucun point d'entrée actif après C9 ; sortie `app_url` disponible uniquement après recréation, sans IP codée en dur ni DNS personnalisé |
| Code et état | `infra/` ; état principal distant `tp-j1/terraform.tfstate` ; bootstrap indépendant dans `infra/bootstrap/` |

## 2. Où est quoi ?

Les adresses `[0]` et `[1]` désignent chacune une ressource distincte.

| Composant | Rôle | Service OVHcloud | Région / zone | Réseau | Managé ou auto-hébergé | Décrit dans | Statut |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `ovh_cloud_network_private_vrack.net` | Réseau `grp6-net` | Neutron/vRack | WAW1 | Privé | Réseau fournisseur | `infra/network.tf` | En place |
| `ovh_cloud_network_private_vrack_subnet.subnet` | `10.0.1.0/24`, DHCP | Neutron | WAW1 | Privé | Réseau fournisseur | `infra/network.tf` | En place |
| `ovh_cloud_gateway.gw` | Sortie SNAT, modèle S ; IPv4 publique propre | Gateway/routeur Neutron | WAW1 | Privé vers public | Fournisseur | `infra/network.tf` | En place |
| `openstack_networking_secgroup_v2.web` | Groupe `grp6-web` | Neutron | WAW1 | Privé | Règles choisies par le groupe | `infra/security.tf` | En place |
| `openstack_networking_secgroup_rule_v2.http` et `.egress` | Entrée TCP 80 depuis le sous-réseau, sortie IPv4 | Neutron | WAW1 | Privé et sortie | Règles choisies par le groupe | `infra/security.tf` | En place |
| `openstack_compute_instance_v2.web[0]`, `openstack_compute_instance_v2.web[1]` | `grp6-web-0`/`grp6-web-1`, nginx | Nova, d2-2, Debian 12 | WAW1 | Une interface privée chacune | VM IaaS ; OS/nginx administrés par le groupe | `infra/compute.tf`, cloud-init | En place, ACTIVE |
| `openstack_blockstorage_volume_v3.data[0]`, `openstack_blockstorage_volume_v3.data[1]` | Disques classic de 10 Go | Cinder | WAW1, zone `nova` | Attachement privé | Stockage fournisseur, format/montage par le groupe | `infra/compute.tf` | En place, in-use |
| `openstack_compute_volume_attach_v2.data[0]`, `openstack_compute_volume_attach_v2.data[1]` | Un volume `/dev/sdb` par VM, monté `/data` | Nova/Cinder | WAW1 | Privé | Attachement fournisseur | `infra/compute.tf`, cloud-init | En place |
| `data.openstack_lb_flavor_v2.small` | Recherche du gabarit ; pas une ressource créée | Octavia | WAW1 | API | Source de données Terraform | `infra/loadbalancer.tf` | Utilisée |
| `openstack_lb_loadbalancer_v2.web` | `grp6-lb`, gabarit small, VIP privée | Octavia | WAW1 | Entrée publique via IP flottante | Fournisseur | `infra/loadbalancer.tf` | En place |
| `openstack_lb_listener_v2.http`, `openstack_lb_pool_v2.web` | HTTP:80 et ROUND_ROBIN | Octavia | WAW1 | Public vers privé | Fournisseur, configuration du groupe | `infra/loadbalancer.tf` | En place |
| `openstack_lb_member_v2.web[0]`, `openstack_lb_member_v2.web[1]` | Cibles : les deux IP privées | Octavia | WAW1 | Privé | Fournisseur | `infra/loadbalancer.tf` | En place, ONLINE vérifié en C6 |
| `openstack_lb_monitor_v2.http` | GET /, attendu 200, délai 5 s | Octavia | WAW1 | Privé | Fournisseur | `infra/loadbalancer.tf` | En place |
| `openstack_networking_floatingip_v2.web`, `openstack_networking_floatingip_associate_v2.web` | IPv4 publique associée au port VIP du LB | Neutron | WAW1 | Public | Fournisseur | `infra/loadbalancer.tf` | En place |
| `ovh_cloud_storage_object_bucket.assets` | `grp6-assets-f6e00560`, chiffré AES256 | Object Storage S3 | WAW | Endpoint HTTPS public, accès authentifié | Fournisseur | `infra/storage.tf` | En place |
| `ovh_cloud_project_user.assets`, `ovh_cloud_project_user_s3_credential.assets`, `ovh_cloud_project_user_s3_policy.assets` | Identité et droits limités au bucket applicatif | Identité Public Cloud/S3 | Projet, usage WAW | API HTTPS | Fournisseur, politique du groupe | `infra/storage.tf` | En place |
| `bootstrap: ovh_cloud_storage_object_bucket.tfstate` | `grp6-tfstate-f6e00560`, versionné et AES256 | Object Storage S3 | GRA | Endpoint HTTPS public, accès authentifié | Fournisseur | `infra/bootstrap/main.tf` | En place |
| `bootstrap: ovh_cloud_project_user.tfstate`, `ovh_cloud_project_user_s3_credential.tfstate`, `ovh_cloud_project_user_s3_policy.tfstate` | Clés dédiées à l'état, droits sur les versions | Identité Public Cloud/S3 | Projet, usage GRA | API HTTPS | Fournisseur, politique du groupe | `infra/bootstrap/main.tf` | En place |
| État local du bootstrap, anciennes sauvegardes locales | Gestion du bucket et accès au backend | Aucun : poste du groupe | Poste local | Local | Groupe | `infra/bootstrap/terraform.tfstate`, fichiers ignorés | En place ; sauvegarde externe sécurisée non vérifiée |
| Images et configuration au démarrage | Debian 12 du catalogue ; installation nginx | Glance, dépôts Debian | WAW1 et Internet | API/dépôts publics | Image fournisseur ; configuration du groupe | `image_name`, `cloud-init.yaml.tftpl` | En place |
| Secrets de déploiement et applicatifs | Authentification OpenStack/OVH/S3 | Identités et état Terraform | Poste local, état S3 GRA | Hors Git, environnement et état | Groupe | `openrc.sh`, sorties sensibles, état | En place ; aucune valeur dans ce dossier |
| Journaux | Cloud-init, nginx, `/data/boots.log` | Console Nova et disques des VM | WAW1 | Privé/API authentifiée | Groupe | Cloud-init et fichiers système | En place ; pas de centralisation |
| Sauvegardes applicatives, DNS personnalisé, TLS, registry | Protection, nom de service et livraison applicative | Aucun service provisionné en J1 | Non défini | Non défini | À décider | Aucun fichier J1 | Prévu ou à décider, pas facturé actuellement |
| Catalogue, Traitement audio, Bibliothèque, React | Parcours musical cible | Non déployés | Non défini | À concevoir | Groupe | `docs/fiche-sujet.md` | Prévu |
| PostgreSQL et RabbitMQ | Métadonnées et événements | Non déployés | Non défini | Privé envisagé | Mode d'hébergement à décider | `docs/fiche-sujet.md` | Prévu |

## 3. Données

| Donnée | Stockage | Nature | Sauvegarde | Conservation |
| --- | --- | --- | --- | --- |
| Pages nginx et configuration OS | Disque système 25 Go de chaque VM | Démonstration, sans données réelles | Recréation par code/cloud-init, pas de sauvegarde disque | Jusqu'au destroy |
| Historique de démarrage `/data/boots.log` | Deux volumes classic, 10 Go chacun | Technique | Aucune sauvegarde Cinder ; volume persistant n'est pas une sauvegarde | Jusqu'au destroy des volumes |
| Objet `test.txt` contenant `bonjour` | Bucket applicatif WAW | Synthétique, 8 octets lors du test | Pas de sauvegarde ni versioning applicatif demandé | Suppression avant C9 |
| Sons, métadonnées, comptes et playlists | S3 et PostgreSQL envisagés, pas encore présents | Comptes fictifs et sons synthétiques ; personnelles si ouverture future | À définir en J2/J3 | À définir avant données réelles |
| État principal et anciennes versions | Bucket d'état GRA | Sensible : ressources et clés applicatives | Versioning, sans garantie contre suppression volontaire de toutes les versions | Jusqu'à la fin du module, puis suppression contrôlée |
| État du bootstrap et identifiants locaux | Poste du groupe, hors Git | Secrets | Copie sécurisée hors poste requise, non vérifiée | Jusqu'au teardown final du bootstrap |

## 4. Qui gère quoi ?

| Couche | OVHcloud | Nous |
| --- | --- | --- |
| Matériel, hyperviseur | Matériel, virtualisation, API et infrastructure réseau/stockage | Choix des ressources et contrôle des accès |
| Système, nœuds, control plane | Hôte physique et services OpenStack/Octavia ; pas notre OS invité | Debian, nginx, mises à jour, montage et configuration ; aucun Kubernetes en J1 |
| Base, broker | Aucun service de base/broker provisionné en J1 | Choix, administration et sauvegardes à définir |
| Application, données, accès | Exécution des primitives IaaS et S3 | Code, droits de diffusion des sons, secrets, politiques, coûts, sauvegardes, tests et destruction |

Répartition IaaS : source https://www.ovhcloud.com/fr/learn/what-is-iaas/, consultée le 03/12/2026.

## 5. Flux et accès

| Source | Destination | Port, protocole | Pourquoi | Règle/fichier |
| --- | --- | --- | --- | --- |
| Navigateur | IP flottante, listener LB | TCP 80, HTTP | Pages de démonstration, pas de TLS en J1 | `infra/loadbalancer.tf` |
| LB et moniteur | VM privées | TCP 80, HTTP | Répartition et contrôle GET / | `loadbalancer.tf`, entrée depuis `var.subnet_cidr` dans `security.tf` |
| VM | Internet via gateway | Sortie IPv4 autorisée ; DNS, HTTP/HTTPS pour paquets | Installation nginx | Règle egress, gateway SNAT et dépendances de `compute.tf` |
| Poste du groupe | API OVHcloud et OpenStack | TCP 443, HTTPS | Provisionnement et diagnostics | Providers, `openrc.sh` ; droits des identités |
| Poste du groupe, futur utilisateur applicatif | S3 WAW | TCP 443, HTTPS | Objets du seul bucket applicatif | Politique `assets` dans `storage.tf` |
| Terraform du groupe | S3 GRA | TCP 443, HTTPS | Lire/écrire l'état et ses versions | `backend.hcl`, politique bootstrap |

| Identité | Droits | Utilisée par | Où est le secret, sans valeur | Révocation |
| --- | --- | --- | --- | --- |
| Utilisateur OpenStack du TP | Calcul/réseau/volumes suivant les rôles attribués ; détail des rôles à vérifier | CLI, provider OpenStack | `openrc.sh`, variables OS_* | Console OVHcloud : révoquer/modifier l'utilisateur, renouveler son mot de passe |
| Compte de service API OVHcloud | Périmètre attribué par l'enseignant, non audité ici | Provider OVH | `openrc.sh`, variables OVH_* | Avec l'enseignant, révoquer/renouveler le client OAuth2 |
| Utilisateur S3 applicatif `assets` | Lecture/écriture/suppression sur son seul bucket ; autre bucket refusé en C6 bis | Tests AWS CLI, future application | Sorties sensibles et état distant, variables AWS_* temporaires | Révoquer les credentials S3 via API/console puis remplacer la ressource Terraform |
| Utilisateur S3 d'état `tfstate` | Bucket d'état et versions seulement ; noms d'autres buckets potentiellement visibles | Backend Terraform | État local du bootstrap et variables AWS_* | Rotation coordonnée des clés, mise à jour de tous les postes ; pas de suppression avant fin du module |

## 6. Points de défaillance uniques

| Composant | S'il tombe… | Accepté ou à traiter |
| --- | --- | --- |
| AZ WAW1 | Les deux VM et l'entrée applicative peuvent être indisponibles | Accepté pour TP ; multi-AZ et objectifs PRA nécessaires avant production |
| Gateway / point d'entrée LB | Sortie Internet ou entrée HTTP indisponible ; aucun chemin alternatif provisionné | Accepté pour TP ; aucune redondance applicative supplémentaire revendiquée |
| Bucket d'état GRA | Plan/apply ne peuvent plus accéder à l'état ; les VM déjà créées peuvent continuer de fonctionner | Versioning utile, accès et restauration à tester en PRA |
| Poste contenant l'état bootstrap | Perte des accès au backend si aucune copie sécurisée | Sauvegarde sécurisée à réaliser ; ne pas compter sur Git |
| Volumes et bucket applicatif | Perte ou suppression des données sans copie indépendante | Accepté pour données synthétiques ; politique de sauvegarde à définir |
| Backend sans verrou | Deux apply simultanés peuvent désynchroniser l'état | Une seule personne lance apply/destroy à la fois |

Localisation et endpoints : https://www.ovhcloud.com/fr/about-us/global-infrastructure/regions/ et https://docs.ovhcloud.com/fr/guides/storage-and-backup/object-storage/s3-location, consultés le 03/12/2026. Ce dossier ne promet aucun SLA, RPO ou RTO non vérifié.
