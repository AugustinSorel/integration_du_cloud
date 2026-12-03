# Starter : TP J1 · Terraform sur OVHcloud

Suivez la partie C de l'énoncé du TP. Fichiers fournis :

Dossier C8 bis : [ADR hébergeur](../docs/adr/0000-hebergeur.md), [hébergement](../docs/hebergement.md), [coûts et nettoyage](../docs/couts.md). Les tarifs sont des estimations datées, pas une facture ; l'utilisateur confirme une alerte active à 3,00 € HT et un dernier relevé de consommation de 0,17 € HT après C9.

**État après C9, 03/12/2026 à 18:17 : infrastructure principale détruite.** Les listes VM, volumes, LB, floating IP et routeurs sont vides ; l'état principal distant est vide. Le bootstrap reste en place et son état local doit être conservé. Les descriptions et tests des étapes précédentes ci-dessous sont historiques ; `app_url` et les sorties applicatives n'existent plus après destroy.

La recréation complète a réussi en **169 s (2 min 49 s)**, puis les deux VM ont répondu avec leurs volumes montés avant destruction finale. [Preuves et reprise après interruption](../docs/recreation-nettoyage.md). Relancer un plan normal proposera de recréer l'infrastructure ; ne pas faire d'apply si l'objectif est de la garder détruite.

| Fichier | État |
| --- | --- |
| `versions.tf`, `providers.tf`, `variables.tf` | fournis ; backend principal migré vers S3 (C7) |
| `network.tf` | fourni : réseau privé, sous-réseau, gateway (à lire et comprendre) |
| `bootstrap/` | complété et appliqué : bucket d'état chiffré et versionné, clés dédiées et politique limitée ; état local à conserver (C7) |
| `cloud-init.yaml.tftpl` | fourni : installe nginx, monte le volume, génère la page |
| `security.tf` | complété : HTTP depuis le sous-réseau privé et sortie IPv4 autorisée (C3) |
| `compute.tf` | instances privées, volumes de 10 Go et attachements complétés et appliqués (C5) ; cloud-init terminé sur les deux VM |
| `loadbalancer.tf` | complété et appliqué : Octavia small, HTTP:80, round robin, santé HTTP et IP flottante (C6) |
| `outputs.tf` | réseau, URL publique, adresses privées et sorties S3 complétés ; clés S3 sensibles |
| `storage.tf` | complété et appliqué : bucket S3 chiffré, utilisateur et politique limitée au bucket (C6 bis) |
| `terraform.tfvars.example`, `bootstrap/terraform.tfvars.example` | à copier sans le suffixe `.example` (copies ignorées par Git) |
| `backend.hcl.example` | modèle du backend ; copie locale `backend.hcl` configurée pour le bucket d'état en GRA et ignorée par Git |
| `openrc.sh.example` | **à ne pas copier** : modèle des variables `OVH_*` à ajouter à votre `../openrc.sh` |

## Déployer et détruire

Prérequis : CLI OpenStack avec Octavia, Terraform, TFLint et AWS CLI ; identifiants `OS_*` et `OVH_*` dans `../openrc.sh`. Renseigner les fichiers locaux ignorés par Git : `terraform.tfvars` (projet OVHcloud, préfixe `grp6`, OpenStack `WAW1`, S3 applicatif `WAW`) et `backend.hcl` (bucket d'état, endpoint GRA et région `gra`). Le bootstrap existe déjà : conserver ou récupérer son état local de manière sécurisée, **ne pas créer un nouveau bootstrap pour remplacer un état perdu**.

Depuis `infra/`, pour recréer l'infrastructure principale à partir de son état vide :

```bash
source ../openrc.sh
export AWS_ACCESS_KEY_ID=$(terraform -chdir=bootstrap output -raw aws_access_key_id)
export AWS_SECRET_ACCESS_KEY=$(terraform -chdir=bootstrap output -raw aws_secret_access_key)
unset AWS_SESSION_TOKEN AWS_SECURITY_TOKEN
terraform init -backend-config=backend.hcl
terraform fmt -check -recursive
terraform validate
tflint
terraform plan -out=tfplan
terraform apply tfplan
curl --fail --show-error "$(terraform output -raw app_url)"
```

Cette procédure crée des ressources facturables ; elle est documentée mais n'a pas été relancée après C9. Inspecter le plan avant apply et attendre le démarrage de nginx si nécessaire.

Après un déploiement, pour tout nettoyer sauf le bootstrap, dans le même terminal avec les clés du backend encore chargées :

```bash
EP=$(terraform output -raw s3_endpoint)
B=$(terraform output -raw s3_bucket)
KEY=$(terraform output -raw s3_access_key_id)
SECRET=$(terraform output -raw s3_secret_access_key)
AWS_ACCESS_KEY_ID="$KEY" AWS_SECRET_ACCESS_KEY="$SECRET" aws --endpoint-url "$EP" --region waw s3 rm "s3://$B/" --recursive
terraform plan -destroy -out=tfplan
terraform apply tfplan
openstack server list
openstack volume list
openstack loadbalancer list
openstack floating ip list
openstack router list
terraform state list
```

Les listes du TP doivent être vides ; le bootstrap et son bucket restent. Cette procédure suppose que les sorties applicatives existent encore : après le nettoyage C9 déjà effectué, ne pas chercher à les lire. En cas d'interruption, vérifier qu'aucun apply ne tourne, contrôler les ressources réelles et recalculer un plan de destruction avant de reprendre ; la reprise C9 avec `-parallelism=1` est documentée dans les preuves.

## Justification du scan C3

Trivy `OPNSTK-0004` : la sortie IPv4 vers `0.0.0.0/0` est volontaire pour les installations de paquets via la gateway (exigence C3) ; l'entrée reste limitée à TCP 80 depuis `10.0.1.0/24`.

## Validation C8

Le 03/12/2026, `terraform fmt -check -recursive`, `terraform validate` et `tflint` passent ; le bootstrap est aussi validé et linté, sans avertissement. Les sorties sont conservées dans `../docs/validation.txt`.

Trivy rapporte uniquement `OPNSTK-0004`, justifiée ci-dessus et non masquée. Avec `--exit-code 1`, le scan retourne donc 1 : la validation C8 repose sur la justification de cette alerte, pas sur un scan sans alerte. Les états, sauvegardes, plans et caches sont exclus du scan des sources ; tous les fichiers Terraform, y compris le bootstrap, restent inclus.

## Vérifications C6

Depuis `infra/`, `terraform output -raw app_url` fournit l'URL publique. Quatre requêtes ont alterné entre web-1 et web-0, avec le volume monté sur `/data`. Le load balancer et les deux membres sont `ONLINE` ; le plan final annonce `No changes`.

La CLI du shell actuel n'inclut pas Octavia. Depuis la racine du dépôt, utiliser ce shell temporaire sans modifier le flake :

```bash
nix shell --impure --expr 'let flake = builtins.getFlake (toString ./.); pkgs = import flake.inputs.nixpkgs { system = "x86_64-linux"; }; in pkgs.python3.withPackages (ps: [ ps.python-openstackclient ps.python-octaviaclient ])'
openstack loadbalancer list
openstack loadbalancer member list grp6-web
```

## Stockage objet C6 bis

Le groupe utilise Varsovie : `region = "WAW1"` pour OpenStack, mais `s3_region = "WAW"` pour S3. L'endpoint est `https://s3.waw.io.cloud.ovh.net` ; remplacer `--region gra` des exemples du TP par `--region waw` pour le bucket applicatif.

Depuis `infra/`, charger les clés du backend (voir C7 ci-dessous), puis lancer les tests dans un sous-shell pour ne pas les remplacer durablement. Lire toutes les sorties Terraform avant de passer aux clés applicatives :

```bash
(
  set -e
  EP=$(terraform output -raw s3_endpoint)
  B=$(terraform output -raw s3_bucket)
  KEY=$(terraform output -raw s3_access_key_id)
  SECRET=$(terraform output -raw s3_secret_access_key)
  export AWS_ACCESS_KEY_ID="$KEY" AWS_SECRET_ACCESS_KEY="$SECRET"
  unset AWS_SESSION_TOKEN AWS_SECURITY_TOKEN
  aws --endpoint-url "$EP" --region waw s3 cp test.txt "s3://$B/test.txt"
  aws --endpoint-url "$EP" --region waw s3 ls "s3://$B/"
  aws --endpoint-url "$EP" --region waw s3 cp "s3://$B/test.txt" -
  aws --endpoint-url "$EP" --region waw s3 ls
)
```

L'objet `test.txt` a été écrit et relu (`bonjour`). Un autre bucket réel, vide et temporaire, a été créé pour vérifier les droits : la lecture de sa liste d'objets renvoie `AccessDenied`, alors que son nom apparaît dans la liste globale des buckets. Voir un nom de bucket n'autorise donc pas l'accès à son contenu. Ce bucket temporaire a ensuite été détruit ; seul le bucket applicatif reste.

OVHcloud normalise la politique S3 : les champs `Resource` sont des listes et le champ `Version` est omis pour conserver un plan stable. Les droits portent uniquement sur le bucket applicatif et ses objets.

Les clés sont masquées dans les sorties normales, mais restent dans l'état Terraform : ne jamais versionner l'état. Avant C9, vider le bucket applicatif avec ses clés et `--region waw`. Le bootstrap C7 reste indépendant, en GRA ; ses commandes S3 utilisent `gra`.

## État distant C7

L'état principal est stocké dans `s3://grp6-tfstate-f6e00560/tp-j1/terraform.tfstate`, sur `https://s3.gra.io.cloud.ovh.net` (`region = "gra"`). Le bucket est chiffré AES256 et versionné ; ses clés dédiées ne sont pas celles du bucket applicatif en WAW.

Dans chaque nouveau terminal, depuis `infra/` :

```bash
source ../openrc.sh
export AWS_ACCESS_KEY_ID=$(terraform -chdir=bootstrap output -raw aws_access_key_id)
export AWS_SECRET_ACCESS_KEY=$(terraform -chdir=bootstrap output -raw aws_secret_access_key)
unset AWS_SESSION_TOKEN AWS_SECURITY_TOKEN
terraform plan
```

Le bootstrap a été appliqué une fois, avec son propre état local. Ne pas recréer ni détruire ses ressources pendant les étapes suivantes. Conserver et sauvegarder de manière sécurisée `bootstrap/terraform.tfstate` et son éventuelle sauvegarde : ils contiennent les clés nécessaires au backend et ne doivent jamais être commités. Pour un autre poste, partager ces accès par un canal sécurisé et configurer son `backend.hcl`, puis lancer `terraform init -backend-config=backend.hcl`.

La migration initiale a été effectuée avec `terraform init -backend-config=backend.hcl -migrate-state -force-copy -input=false` : copie automatique de l'état local vers le bucket, sans modifier les ressources. L'état distant retrouve les 24 ressources gérées et la source de données ; les plans principal et bootstrap annoncent `No changes`. Aucun état principal local actif ne subsiste ; une ancienne sauvegarde locale peut rester et contient des secrets.

**Aucun verrou de backend : un seul membre du groupe lance `apply` ou `destroy` à la fois.** Conserver le bucket d'état jusqu'à la fin du module, même après la destruction de l'infrastructure principale.

L'API OVHcloud rejette actuellement les actions explicites `s3:GetObjectVersion` et `s3:DeleteObjectVersion` demandées dans l'énoncé. La politique utilise donc `s3:GetObject*` et `s3:DeleteObject*`, strictement sur les objets du seul bucket d'état, avec `s3:ListBucketVersions` au niveau du bucket. Ces préfixes autorisent aussi d'autres opérations de lecture et suppression sur les objets de ce bucket ; ils n'accordent aucun droit sur un autre bucket. La création, la lecture et la suppression de deux versions d'un objet temporaire ont été testées avant migration, puis toutes ses versions supprimées.
