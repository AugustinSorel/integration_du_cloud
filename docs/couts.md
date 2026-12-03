# Estimation des coûts

**Prix relevés le :** 03/12/2026. **Devise :** EUR HT. **Base :** 730 h/mois, facturation à l'usage, sans remise ni forfait mensuel activé. Sources officielles P1 à P4 ci-dessous.

## 1. Hypothèses

- Deux VM d2-2 Linux en WAW1, sans autoscaling ; disques système 25 Go inclus dans leur flavor.
- Deux volumes **classic** de 10 Go : type et taille vérifiés avec `openstack volume show grp6-data-0` et la liste des volumes le 03/12/2026.
- Une gateway S, une IPv4 publique de gateway et une IP flottante de LB distinctes : le routeur a une adresse externe propre, différente de la floating IP, vérifié avec la CLI.
- Un load balancer Octavia small. Pas de base managée, broker, registry, DNS payant, cluster ni composant IA provisionnés en J1.
- S3 Standard One Zone : bucket applicatif WAW et bucket d'état GRA, endpoint `io`. Provision de budget de **1 Gio par bucket**, anciennes versions comprises pour l'état ; il s'agit d'une hypothèse de coût, pas du volume réellement stocké (objet applicatif de 8 octets et état d'environ 38 Ko lors des tests).
- Trafic des instances européennes et trafic S3 interne/externe, requêtes S3 et extraction : inclus/gratuits dans les tarifs consultés [P1, P3]. Pas de coût par requête LB identifié dans le catalogue ; la capacité du gabarit reste une limite.
- Dernière consommation à la demande de décembre 2026 affichée au Centre de coûts : 0,17 € HT, relevé communiqué par l'utilisateur après C9 le 03/12/2026 ; le relevé précédent était de 0,13 € HT. Les durées réellement facturées restent à relever. `h_VM`, `h_vol`, `h_GW`, `h_IP`, `h_LB` et `h_bucket` désignent ces durées par ressource. Une session de 8 h sert uniquement d'exemple, pas de mesure.

## 2. Détail

Les lignes incluent les ressources principales et celles du bootstrap. Les composants associés sans poste tarifaire distinct ne sont pas facturés une deuxième fois. Les prix S3 sont par **Gio utilisé et par heure**, les volumes par **Go provisionné et par heure** [P1].

| Ressource (adresse Terraform)                                                                                                                                 | Quantité                                        | Prix unitaire horaire HT                  | Mois de 730 h HT                  | Pendant le module                                                         |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------- | ----------------------------------------- | --------------------------------- | ------------------------------------------------------------------------- |
| `openstack_compute_instance_v2.web[0]`, `openstack_compute_instance_v2.web[1]`                                                                                | 2 d2-2                                          | 0,0104 €/VM/h                             | 15,184 €                          | 0,0104 × somme des heures des VM                                          |
| `openstack_blockstorage_volume_v3.data[0]`, `openstack_blockstorage_volume_v3.data[1]`                                                                        | 2 × 10 Go classic                               | 0,000059 €/Go/h                           | 0,8614 €                          | 0,000059 × 10 × somme des heures des volumes                              |
| `ovh_cloud_gateway.gw` : modèle S                                                                                                                             | 1                                               | 0,0028 €/h                                | 2,044 €                           | 0,0028 × h_GW                                                             |
| IPv4 publique de la gateway, implicite dans `ovh_cloud_gateway.gw`                                                                                            | 1, distincte de la floating IP                  | 0,0027 €/IP/h                             | 1,971 €                           | 0,0027 × h_IP_gateway ; facturation réelle à confirmer au Centre de coûts |
| `openstack_lb_loadbalancer_v2.web` : small                                                                                                                    | 1                                               | 0,0083 €/h                                | 6,059 €                           | 0,0083 × h_LB                                                             |
| `openstack_networking_floatingip_v2.web`                                                                                                                      | 1                                               | 0,0027 €/IP/h                             | 1,971 €                           | 0,0027 × h_IP_flottante, même si non associée                             |
| `ovh_cloud_storage_object_bucket.assets`                                                                                                                      | Budget 1 Gio Standard WAW                       | 0,00000972 €/Gio/h                        | 0,0070956 €                       | 0,00000972 × Gio-heures utilisés                                          |
| `bootstrap: ovh_cloud_storage_object_bucket.tfstate`                                                                                                          | Budget 1 Gio Standard GRA, versions incluses    | 0,00000972 €/Gio/h                        | 0,0070956 €                       | 0,00000972 × Gio-heures, jusqu'à la fin du module                         |
| `ovh_cloud_network_private_vrack.net`, `ovh_cloud_network_private_vrack_subnet.subnet`                                                                        | 1 réseau, 1 sous-réseau                         | Pas de poste distinct facturé retenu [P1] | 0 € additionnel                   | Ne pas compter à nouveau la gateway                                       |
| `openstack_networking_secgroup_v2.web`, `openstack_networking_secgroup_rule_v2.http`, `openstack_networking_secgroup_rule_v2.egress`                          | 1 groupe, 2 règles                              | Pas de poste distinct au catalogue [P1]   | 0 € additionnel                   | Configuration réseau                                                      |
| `openstack_compute_volume_attach_v2.data[0]`, `openstack_compute_volume_attach_v2.data[1]`                                                                    | 2 attachements                                  | Pas de poste distinct [P1]                | 0 € additionnel                   | Volumes déjà comptés                                                      |
| `openstack_lb_listener_v2.http`, `openstack_lb_pool_v2.web`, `openstack_lb_member_v2.web[0]`, `openstack_lb_member_v2.web[1]`, `openstack_lb_monitor_v2.http` | 1 listener, 1 pool, 2 membres, 1 moniteur       | Inclus dans le poste LB retenu [P1, P4]   | 0 € additionnel                   | Ne pas multiplier le prix du LB                                           |
| `openstack_networking_floatingip_associate_v2.web`                                                                                                            | 1 association                                   | Pas de poste distinct [P1]                | 0 € additionnel                   | IP déjà comptée                                                           |
| `ovh_cloud_project_user.assets`, `ovh_cloud_project_user_s3_credential.assets`, `ovh_cloud_project_user_s3_policy.assets`                                     | Identité, clés, politique                       | Pas de poste distinct [P1]                | 0 € additionnel                   | Bucket déjà compté                                                        |
| `bootstrap: ovh_cloud_project_user.tfstate`, `ovh_cloud_project_user_s3_credential.tfstate`, `ovh_cloud_project_user_s3_policy.tfstate`                       | Identité, clés, politique                       | Pas de poste distinct [P1]                | 0 € additionnel                   | Bucket d'état déjà compté                                                 |
| `data.openstack_lb_flavor_v2.small`                                                                                                                           | 1 lecture de catalogue, pas une ressource créée | Aucun service supplémentaire provisionné  | 0 €                               | Non facturé comme LB                                                      |
| **Total estimé**                                                                                                                                              | Périmètre J1 + budget S3 2 Gio                  | **0,03849944 €/h**                        | **28,1045912 €, soit 28,10 € HT** | **À calculer avec les heures réelles**                                    |

Calcul : 730 × (2 × 0,0104 + 20 × 0,000059 + 0,0028 + 0,0027 + 0,0083 + 0,0027 + 2 × 0,00000972). Hors S3 : 0,03848 €/h, soit 28,0904 €/730 h. Le prix mensuel commercial d2-2 de 5,71 € n'est **pas** substitué au tarif horaire du déploiement actuel.

### Sources tarifaires

Toutes consultées le **03/12/2026**, prix Europe en EUR HT :

- **P1 :** https://www.ovhcloud.com/fr/public-cloud/prices/ ; d2-2 0,0104 €/h, Classic 0,000059 €/Go/h, Gateway S 0,0028 €/h, Public IPv4 et Floating IPv4 0,0027 €/h chacune, LB S 0,0083 €/h, S3 Standard One Zone 0,00000972 €/Gio/h ; trafic et requêtes S3 gratuits. Disponibilité WAW1 vérifiée dans les données régionales publiées de la page.
- **P2 :** https://eu.api.ovh.com/1.0/order/catalog/public/cloud?ovhSubsidiary=FR ; catalogue public Europe FR, EUR, identifiant 9940 lors de consultation ; références `volume.classic.consumption`, `gateway.s.hour.consumption`, `publicip.ip.hour.consumption`, `floatingip.floatingip.hour.consumption`, `octavia-loadbalancer.loadbalancer-s.hour.consumption`, `storage-standard.consumption`.
- **P3 :** https://www.ovhcloud.com/fr/public-cloud/gateway/ et https://docs.ovhcloud.com/fr/guides/storage-and-backup/object-storage/s3-location ; gateway avec trafic inclus, endpoint S3 `io` utilisant Standard par défaut, WAW/GRA en 1-AZ.
- **P4 :** https://www.ovhcloud.com/fr/public-cloud/load-balancer/ ; produit Octavia, gabarit S. Ces prix ne constituent pas une facture du projet ni une garantie de prix futur.

## 3. Scénarios

| Scénario                                                       | Coût HT                                                | Ce qui change                                                                                                                       |
| -------------------------------------------------------------- | ------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------- |
| Détruit après une session de 8 h ; bootstrap conservé 730 h    | Environ 0,32 € sur ce mois                             | 8 h de l'infra et du bucket applicatif ; bucket d'état conservé, budget 1 Gio                                                       |
| Oublié pendant 730 h                                           | Environ 28,10 €/mois                                   | Toutes les ressources restent facturées, hypothèses du tableau                                                                      |
| Charge maximale, autoscaling au plafond                        | Même base de 28,10 €/mois pour le provisionnement fixe | Pas d'autoscaling ; minimum = maximum = 2 VM. Hausse des objets/versions augmente S3 ; saturation ne crée pas automatiquement de VM |
| Production : multi-AZ, base managée et sauvegardes hors région | Non chiffré : devis et dimensionnement requis          | Nouveau périmètre, non provisionné ; ne pas présenter le coût J1 comme coût de production                                           |

Le scénario 8 h vaut 8 × 0,03848 + 8 × 0,00000972 + 730 × 0,00000972 = 0,31501336 €. Plusieurs sessions s'additionnent ; les anciennes versions du state comptent dans l'espace utilisé.

## 4. Estimé et réel

| Date       | Estimé                                                      | Relevé au Centre de coûts                                                               | Écart et explication                                                                                                                                           |
| ---------- | ----------------------------------------------------------- | --------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 03/12/2026 | 28,10 € HT pour 730 h ; exemple 8 h + bootstrap : 0,32 € HT | Consommation à la demande en décembre 2026 : **0,13 € HT**, selon le relevé utilisateur | Périodes différentes : consommation cumulée affichée à ce jour, pas 730 h de fonctionnement continu. Écart comparable non calculable sans durées par ressource |
| 03/12/2026, après C9 | Infrastructure principale détruite ; bootstrap seul conservé | Dernier relevé utilisateur de consommation : **0,17 € HT** | Hausse affichée de 0,04 € HT depuis le relevé précédent ; ce cumul n'est pas une facture définitive ni une mesure isolée du coût de C9 |

Autres montants affichés avant C9, transmis par l'utilisateur le 03/12/2026 ; leur mise à jour après C9 n'a pas été fournie :

| Libellé du Centre de coûts                                                                    | Montant affiché HT |
| --------------------------------------------------------------------------------------------- | ------------------ |
| Estimation pour janvier : paiement prévu au 1er janvier 2027 si la consommation reste la même | 0,13 €             |
| Renouvellement mensuel                                                                        | 0,00 €             |
| Consommation à la demande en décembre 2026                                                    | 0,13 €             |

0,13 € HT correspond à **13 centimes hors taxes**. L'estimation de paiement en janvier n'est pas une facture définitive ni notre estimation d'un mois complet allumé. Les montants du Centre de coûts peuvent être mis à jour avec un délai ; leur mention HT a été confirmée par l'utilisateur.

Ne pas déduire une dépense réelle de l'heure de génération des documents ou de la durée affichée par `terraform apply`.

## 5. Optimisations

| Piste                                                               | Gain chiffré                                                | Ce qu'on perd                                       | Retenue ?                                              |
| ------------------------------------------------------------------- | ----------------------------------------------------------- | --------------------------------------------------- | ------------------------------------------------------ |
| Détruire après 8 h au lieu de laisser 730 h, conserver le bootstrap | Environ 27,79 € HT sur le mois avec les hypothèses retenues | Application indisponible jusqu'à recréation         | Oui, C9 obligatoire                                    |
| Volumes classic plutôt que High Speed, 20 Go                        | 20 × (0,000119 - 0,000059) × 730 = 0,876 € HT/mois [P1]     | Performances de la gamme supérieure                 | Oui, classic constaté et suffisant pour le TP          |
| Forfait mensuel d2-2 si utilisation continue justifiée              | Théorique : 15,184 - 2 × 5,71 = 3,764 € HT/mois [P1]        | Conditions et flexibilité de facturation à vérifier | Non pour le TP court ; ne pas basculer automatiquement |
| Ne garder que le bootstrap après C9                                 | Budget 0,0071 € HT/mois pour 1 Gio, versions comprises      | Plus d'application déployée                         | Oui jusqu'à fin du module                              |

## 6. Alerte et teardown

**Alerte de budget active : seuil de 3,00 € HT**, activation, seuil et mention HT confirmés par l'utilisateur le 03/12/2026 dans le Centre de coûts > Estimation de ma prochaine facture > Alerte de consommation à la demande. L'enseignant la pose ; son dépassement avertit mais ne coupe pas les ressources et n'est pas un plafond. Le dernier relevé de consommation après C9 est de 0,17 € HT ; actualiser ce relevé avant le rendu si nécessaire.

Procédure de nettoyage, **à exécuter en C9, pas pendant la rédaction de ce dossier**, depuis `infra/` :

```bash
source ../openrc.sh
export AWS_ACCESS_KEY_ID=$(terraform -chdir=bootstrap output -raw aws_access_key_id)
export AWS_SECRET_ACCESS_KEY=$(terraform -chdir=bootstrap output -raw aws_secret_access_key)
unset AWS_SESSION_TOKEN AWS_SECURITY_TOKEN

# Lire les sorties avec les cles du backend avant toute bascule applicative.
EP=$(terraform output -raw s3_endpoint)
B=$(terraform output -raw s3_bucket)
KEY=$(terraform output -raw s3_access_key_id)
SECRET=$(terraform output -raw s3_secret_access_key)
AWS_ACCESS_KEY_ID="$KEY" AWS_SECRET_ACCESS_KEY="$SECRET" aws --endpoint-url "$EP" --region waw s3 rm "s3://$B/" --recursive

# Detruit l'infrastructure principale ; le bootstrap a un autre etat.
terraform destroy

openstack server list
openstack volume list
openstack loadbalancer list
openstack floating ip list
openstack router list
```

Charger auparavant une CLI incluant Octavia, comme indiqué dans `../infra/README.md`. Résultat attendu : aucune VM, aucun volume, aucun LB ni floating IP du TP ; `grp6-gw` absent des routeurs. Vérifier aussi `terraform state list` et le Centre de coûts : listes vides ne prouvent pas seules l'absence de toute facturation. Les réseaux publics du fournisseur restent normaux.

Le bootstrap n'est **pas** détruit en C9. En fin de module seulement : détruire d'abord l'infra, vider toutes les versions et marqueurs du bucket d'état avec les clés du bootstrap (`--region gra`), puis détruire le bootstrap. Ne jamais supprimer ses clés ou son état local avant ce nettoyage. Les sauvegardes locales contiennent des secrets, pas un service cloud facturé.

## 7. Situation après C9

Le 03/12/2026, l'infrastructure principale a été détruite, recréée en 169 s et testée, puis détruite définitivement pour la fin du TP. Le contrôle final de 18:17 +01:00 confirme les listes VM, volumes, LB, floating IP et routeurs vides et l'état principal vide. Le bucket applicatif et ses identifiants sont également supprimés ; voir [les preuves de nettoyage](recreation-nettoyage.md).

Le total de 28,10 € HT reste une estimation du scénario « oublié pendant 730 h », pas le coût mensuel courant après nettoyage. Seul le bucket du bootstrap, avec les anciennes versions de l'état, reste volontairement facturable : budget de 0,0071 € HT/mois pour 1 Gio, selon le tarif relevé. Après C9, l'utilisateur a communiqué un nouveau relevé de **0,17 € HT**, contre 0,13 € HT auparavant. Il s'agit du cumul affiché à ce jour, pas d'une facture définitive ; les mises à jour de facturation et le stockage du bootstrap peuvent encore le faire évoluer.
