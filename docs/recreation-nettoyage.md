# C9 - Recréation depuis zéro et nettoyage

**Date :** 03/12/2026. **Contrôle final :** 18:17:43 +01:00. **Préfixe :** `grp6`.

## 1. Première destruction

Le bucket applicatif WAW a été vidé avec les clés applicatives, sans remplacer les clés du backend GRA. L'objet `test.txt` a été supprimé et la liste de ses objets vérifiée vide. Le champ S3 `KeyCount` n'étant pas renseigné dans la réponse, le contrôle utilise la liste `Contents[].Key`.

Un plan de destruction a été enregistré dans `tfplan`, puis appliqué depuis `infra/`. Il ne concernait que l'état principal, pas le bootstrap.

```text
Plan: 0 to add, 0 to change, 24 to destroy.
Apply complete! Resources: 0 added, 0 changed, 24 destroyed.
Etat principal vide avant recreation.
```

## 2. Recréation chronométrée

Sans import, sans modification du code Terraform et sans recréation du bootstrap, un nouveau plan a été calculé à partir de l'état principal vide, puis appliqué. Les identifiants et variables locaux existants restent nécessaires : « depuis le code » ne signifie pas sans accès au fournisseur.

```text
Plan: 24 to add, 0 to change, 0 to destroy.
Debut recreation : 2026-12-03T17:55:40+01:00
Apply complete! Resources: 24 added, 0 changed, 0 destroyed.
Duree recreation Terraform : 169 secondes
Fin recreation : 2026-12-03T17:58:29+01:00
```

Durée de l'apply : **2 min 49 s**, mesurée avec `SECONDS` dans le même processus shell. Les contrôles HTTP suivants ont terminé à 17:58:43 +01:00 ; leur durée n'est pas incluse dans ce chronométrage.

L'ancienne IP flottante était `51.77.41.195` ; la nouvelle était `51.75.63.124`. Ce sont des observations historiques : **aucune de ces URL n'est maintenue en service après le nettoyage final**.

## 3. Test de l'application recréée

Les deux instances étaient ACTIVE et privées, avec leurs nouveaux volumes de 10 Go `in-use`. Les membres du pool étaient ACTIVE/ONLINE.

Quatre requêtes vers la sortie `app_url` ont renvoyé :

```html
<h1>grp6 : grp6-web-0</h1>
<p>IP privée : 10.0.1.215 </p>
<p>Volume de données : monté sur /data (/dev/sdb)</p>
<h1>grp6 : grp6-web-1</h1>
<p>IP privée : 10.0.1.80 </p>
<p>Volume de données : monté sur /data (/dev/sdb)</p>
<h1>grp6 : grp6-web-0</h1>
<p>IP privée : 10.0.1.215 </p>
<p>Volume de données : monté sur /data (/dev/sdb)</p>
<h1>grp6 : grp6-web-1</h1>
<p>IP privée : 10.0.1.80 </p>
<p>Volume de données : monté sur /data (/dev/sdb)</p>
```

Le test vérifie explicitement que les deux noms de VM apparaissent et que chaque réponse mentionne le volume monté. Un contrôle Terraform après recréation a échoué sur des connexions réinitialisées vers les API OpenStack ; sa relance avec `-parallelism=2` a réussi, sans changement prévu.

## 4. Destruction finale et reprise après interruption

Le bucket recréé a été vérifié vide. Le plan final prévoyait 24 suppressions. L'apply a été interrompu par la limite de dix minutes du terminal, pendant l'attente d'un détachement et de la suppression du moniteur HTTP.

Les contrôles CLI ont établi que le volume était déjà `available` sans attachement et que le moniteur avait disparu. Aucun apply ne tournait encore. Un nouveau plan a resynchronisé ces opérations avec les ressources réelles ; l'état n'a pas été modifié à la main. La cause exacte de l'attente côté client/provider n'a pas été isolée.

```text
Plan après resynchronisation: 0 to add, 0 to change, 20 to destroy.
Apply complete! Resources: 0 added, 0 changed, 20 destroyed.
```

Ces 20 suppressions terminent le nettoyage : quatre autres ressources ou attachements avaient déjà disparu pendant la tentative interrompue. La reprise a utilisé `-parallelism=1`, sans modifier le code Terraform.

## 5. Vérifications finales

Les annotations « liste vide » décrivent l'absence de lignes dans la sortie réelle des commandes, pas un message ajouté par OpenStack.

| Commande | Résultat après la destruction finale |
| --- | --- |
| `openstack server list` | Liste vide |
| `openstack volume list` | Liste vide |
| `openstack loadbalancer list` | Liste vide ; CLI incluant Octavia dans un shell Nix temporaire |
| `openstack floating ip list` | Liste vide |
| `openstack router list` | Liste vide ; gateway et son IPv4 publique supprimées |
| `openstack network list` | Seulement `Ext-Net` et `Ext-Net-Baremetal`, réseaux fournisseur |
| `terraform state list` avec les clés du backend | Liste vide |

Le bootstrap reste intact :

```text
$ terraform -chdir=bootstrap state list
ovh_cloud_project_user.tfstate
ovh_cloud_project_user_s3_credential.tfstate
ovh_cloud_project_user_s3_policy.tfstate
ovh_cloud_storage_object_bucket.tfstate
```

Son plan ne prévoit aucun changement. L'état principal vide est toujours conservé dans le bucket GRA, chiffré AES256 ; l'objet courant faisait 307 octets lors du contrôle. Les anciennes versions peuvent contenir des secrets et restent à conserver jusqu'à la fin du module, sans les exposer ni les committer.

**Critère C9 validé : les quatre listes demandées sont vides et la recréation a été démontrée.** Seuls le bootstrap, son bucket et ses identifiants dédiés restent volontairement en place. L'utilisateur a communiqué un nouveau relevé après C9 de **0,17 € HT**, consigné dans `couts.md`. Ce cumul n'est pas une facture définitive ; le stockage conservé et les mises à jour de facturation peuvent encore le faire évoluer.
