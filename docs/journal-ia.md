# Journal IA

## Etape C3 - Groupe de securite

- Generation : `infra/security.tf`, groupe web sans regles par defaut, entree TCP 80 depuis `var.subnet_cidr` et une sortie IPv4 autorisee.
- Controle : `terraform fmt -check` et `terraform validate` reussis ; `tflint` ne signale que cinq variables encore inutilisees dans le starter, attendues a ce stade.
- Scan : `nix shell --inputs-from . nixpkgs#trivy -c trivy config infra/` ; alerte `OPNSTK-0004` sur la sortie Internet, conservee et justifiee dans `infra/README.md` pour l'installation des paquets via la gateway.
- Plan : trois ajouts (groupe et deux regles), aucune modification ni destruction des ressources C2 ; identifiants recharges depuis `openrc.sh` apres un echec initial d'authentification OVHcloud.
- Application : `terraform apply -input=false tfplan` reussi (trois ajouts) ; `openstack security group rule list grp6-web` confirme exactement une entree IPv4 TCP 80 depuis `10.0.1.0/24` et une sortie IPv4 vers `0.0.0.0/0`.

## Etape C4 - Instances privees

- Generation : instances `openstack_compute_instance_v2.web` dans `infra/compute.tf`, noms indexes, image Debian 12, flavor d2-2, groupe de securite web et cloud-init fourni.
- Reseau : une seule interface par instance sur le reseau prive ; dependance explicite sur la gateway et la regle de sortie pour installer nginx au demarrage.
- Controle : `terraform fmt -check` et `terraform validate` reussis ; `tflint` signale seulement `s3_region` et `volume_size`, encore inutilisees avant les etapes suivantes.
- Scan : Trivy execute sur `infra/` ; seule alerte rapportee `OPNSTK-0004`, deja justifiee dans le README pour la sortie Internet.
- Plan : `terraform plan -input=false` confirme deux ajouts, `grp6-web-0` et `grp6-web-1`, chacun avec un seul bloc reseau utilisant l'identifiant de `grp6-net`, sans interface publique ni IP flottante ; aucune modification ni destruction.
- Aucun apply execute : les volumes et attachements de C5 restent a completer avant le premier demarrage.

## Etape C5 - Volumes et application

- Generation : deux volumes `openstack_blockstorage_volume_v3.data` de `var.volume_size` Go et deux attachements indexes dans `infra/compute.tf` ; creation des volumes avant les VM, puis attachement pendant que cloud-init attend le disque.
- Controle : `terraform fmt -check` et `terraform validate` reussis ; seul avertissement TFLint restant : `s3_region`, encore inutilisee avant le stockage objet.
- Scan : Trivy execute sur `infra/` ; seule alerte rapportee `OPNSTK-0004`, deja justifiee dans le README.
- Plan et application : six ajouts (deux VM, deux volumes, deux attachements), aucune modification ni destruction ; `terraform apply -input=false tfplan` reussi.
- Verification OpenStack : `grp6-web-0` ACTIVE sur `10.0.1.66`, `grp6-web-1` ACTIVE sur `10.0.1.174`, chacune avec une seule adresse privee ; `grp6-data-0` et `grp6-data-1` de 10 Go sont `in-use`, chacun attache a sa VM sur `/dev/sdb`.
- Journaux : `openstack console log show grp6-web-0 --lines 30` et la meme commande pour web-1 montrent nginx demarre, le montage EXT4 de sdb et `Cloud-init ... finished` sur les deux VM.
- Verification finale : `terraform plan -input=false -detailed-exitcode` annonce `No changes` (code de sortie 0).

## Etape C6 - Load balancer

- Generation : `infra/loadbalancer.tf`, load balancer Octavia small, listener HTTP:80, pool ROUND_ROBIN, deux membres prives et moniteur GET / (HTTP 200), IP flottante Ext-Net associee au port VIP ; sorties `app_url` et `instances_private_ips` dans `infra/outputs.tf`.
- Controle : `terraform fmt -check` et `terraform validate` reussis ; seul avertissement TFLint : `s3_region`, encore inutilisee avant C6 bis.
- Scan : Trivy execute sur `infra/`, puis sur les sources en excluant `**/*.tfstate`, `**/*.tfstate.backup`, `**/tfplan` et `**/.terraform` ; seule alerte rapportee `OPNSTK-0004`, deja justifiee dans le README.
- Plan et application : huit ajouts, aucune modification ni destruction ; `terraform apply -input=false tfplan` reussi.
- Verification : load balancer `grp6-lb` ACTIVE et ONLINE ; membres `grp6-web-0` et `grp6-web-1` ACTIVE et ONLINE sur le port 80. Extension Octavia utilisee dans un shell Nix temporaire, sans modification du flake.
- Test HTTP : quatre requetes vers `http://51.77.41.195/` alternent web-1, web-0, web-1, web-0 ; chaque page indique `Volume de donnees : monte sur /data` (texte avec accents dans la reponse reelle).
- Verification finale C6 : `terraform plan -input=false -detailed-exitcode` annonce `No changes` (code de sortie 0).

## Etape C6 bis - Stockage objet

- Generation : `infra/storage.tf`, bucket `grp6-assets-f6e00560` chiffre en AES256, utilisateur `objectstore_operator`, cles S3 et politique limitee au bucket et a ses objets ; sorties S3 dans `infra/outputs.tf`, les deux cles marquees sensibles.
- Region : apres confirmation du groupe, correction de `s3_region` de WAW1 vers WAW ; OpenStack reste en WAW1. Endpoint S3 `https://s3.waw.io.cloud.ovh.net`, commandes AWS avec `--region waw`.
- Controle : `terraform fmt -check -recursive`, `terraform validate` et `tflint` reussis, zero avertissement TFLint.
- Scan : Trivy execute sur les sources en excluant etats, plans et cache Terraform ; seule alerte rapportee `OPNSTK-0004`, deja justifiee dans le README.
- Plan et application : quatre ajouts (bucket, utilisateur, cles, politique), aucune modification ni destruction des ressources existantes ; apply reussi.
- Test positif : `infra/test.txt` contenant `bonjour` charge dans S3, liste du bucket reussie et contenu telecharge sur la sortie standard puis compare a `bonjour`, sans afficher les cles.
- Test negatif : creation d'un bucket vide temporaire `grp6-permission-test-f6e00560` ; sa liste d'objets avec les cles applicatives renvoie `AccessDenied`. La liste globale des buckets affiche pourtant les deux noms : cette operation ne donne pas acces aux contenus. Le bucket de test et son fichier Terraform ont ete supprimes apres verification.
- Correction : OVHcloud renvoie les ressources de la politique comme listes et omet `Version` ; code aligne sur ce format pour eviter une derive permanente, sans elargir les droits.
- Verification finale : `terraform plan -input=false -detailed-exitcode` annonce `No changes` (code de sortie 0), apres suppression du bucket temporaire.

## Etape C7 - Etat distant

- Generation : politique S3 du bootstrap limitee au bucket d'etat, chiffrement AES256, role objectstore_operator et sorties de cles sensibles ; variables locales pour grp6 en GRA, backend S3 dans `infra/versions.tf` et configuration locale ignoree `infra/backend.hcl`.
- Controle initial : fmt recursif, validate et TFLint du bootstrap reussis ; scan Trivy des sources execute, seule alerte reseau `OPNSTK-0004` deja justifiee.
- Application bootstrap : bucket `grp6-tfstate-f6e00560`, utilisateur et cles crees avec etat local separe. La politique initiale echoue : API OVHcloud HTTP 400, action explicite GetObjectVersion non prise en charge. Correction avec GetObject* et DeleteObject*, limites aux objets du bucket d'etat ; plan ne prevoyant que la politique manquante, puis apply reussi sans recreer les ressources.
- Test des versions : deux versions distinctes d'un objet temporaire creees avec les cles du bootstrap, listees, ancienne version lue (chiffrement AES256 confirme), puis deux versions supprimees. Une erreur de citation shell dans le controle final a ete corrigee ; le bucket a ete confirme vide avant migration.
- Migration : `terraform init -backend-config=backend.hcl -migrate-state -force-copy -input=false` avec les cles du bootstrap uniquement ; backend S3 initialise et etat principal copie sans changement de l'infrastructure.
- Verification : objet `tp-j1/terraform.tfstate` present en S3 (38280 octets), chiffre AES256 et versionne ; memes 24 ressources gerees et une source de donnees retrouvees dans `terraform state list` ; plans principal et bootstrap annoncent `No changes` avec code de sortie 0.
- Etats locaux : etat principal absent ou vide ; etat bootstrap local conserve et contenant `ovh_cloud_project_user_s3_policy.tfstate`. Etats, sauvegardes, plans, variables et configuration backend ignores par Git.
- Documentation : commandes de chargement des cles du backend, distinction GRA/WAW, absence de verrou et conservation du bootstrap ajoutees au README ; tests applicatifs corriges pour lire toutes les sorties avant de basculer sur les cles applicatives.

## Etape C8 - Validation par outil

- Execution : `terraform fmt -check -recursive`, `terraform validate -no-color`, `tflint --no-color`, puis validate et TFLint du bootstrap ; tous reussis, zero avertissement TFLint.
- Scan : Trivy dans un shell Nix temporaire, sur les sources de `infra/` et `bootstrap/`, en excluant etats, sauvegardes, plans binaires et cache Terraform ; seule alerte `OPNSTK-0004`, severite moyenne, sur la sortie IPv4 vers Internet.
- Decision : conserver la sortie requise par C3 pour l'installation des paquets via la gateway ; justification maintenue dans le README, sans suppression de l'alerte. Le scan utilise `--exit-code 1` et retourne donc 1 tant que cette alerte est presente.
- Rendu : sorties des outils et justification consignees dans `docs/validation.txt`, controle horodate le 03/12/2026 a 17:21:10 +01:00 ; section C8 ajoutee au README.
- Aucune ressource cloud creee, modifiee ou detruite pendant C8.

## Etape C8 bis - Dossier d'hebergement

- Redaction : `docs/adr/0000-hebergeur.md`, `docs/hebergement.md` et `docs/couts.md` a partir des modeles trouves dans `~/Downloads/evaluation/dossier/` ; liens ajoutes aux README principal et infra.
- Verification : listes Terraform principale et bootstrap, instances et volumes OpenStack, type classic des volumes, gateway SNAT avec IPv4 publique distincte de l'IP flottante du load balancer ; distinction entre demonstration nginx J1 et application musicale encore prevue.
- Sources : tarifs officiels Public Cloud OVHcloud et catalogue public Europe FR consultes le 03/12/2026 ; documentation officielle regions, endpoints S3, IaaS, certifications et alternatives AWS/Scaleway. Aucune certification ni superiorite tarifaire des alternatives inventee.
- Calcul : environ 28,10 EUR HT pour 730 h, deux VM d2-2, 20 Go classic, gateway S et son IPv4, LB small et sa floating IP, budget 1 Gio S3 par bucket. Exemple 8 h puis bootstrap conserve : environ 0,32 EUR HT ; pas une depense reelle mesuree.
- Limites : seuil de l'alerte et cout reel non releves, confirme par l'utilisateur ; mentions explicites a completer au Centre de couts. Aucun secret ni contenu d'etat dans le dossier. Fiche sujet existante conservee sans modification.
- Aucune ressource cloud creee, modifiee ou detruite pendant C8 bis ; procedure C9 seulement documentee.

## Complement C8 bis - Releve de consommation

- Donnees transmises par l'utilisateur le 03/12/2026 : seuil d'alerte 3,00 EUR, consommation a la demande en decembre 2026 de 0,13 EUR (13 centimes), renouvellement mensuel 0,00 EUR et estimation de paiement au 1er janvier 2027 de 0,13 EUR.
- Mise a jour de `docs/couts.md`, des README et du contexte budgetaire de l'ADR ; distinction entre consommation cumulee, estimation fournisseur et estimation de 730 h allumees.
- Activation de l'alerte, base HT/TTC et durees facturees restent a confirmer ; aucune verification directe du Centre de couts par l'assistant ni modification des ressources cloud.
- Confirmation ulterieure de l'utilisateur le 03/12/2026 : alerte active et montants HT. Dossier, README et ADR actualises ; seules les durees facturees par ressource restent inconnues pour une comparaison a duree egale.

## Etape C9 - Recreation et nettoyage final

- Preparation : verification des deux etats ; bucket applicatif vide avec ses cles, sans remplacer les cles du backend. Controle adapte a l'absence de KeyCount dans la reponse S3, via Contents[].Key. Chargement d'openrc avant activation du mode shell strict pour permettre sa demande de mot de passe sans entree interactive, en conservant le mot de passe deja charge.
- Premiere destruction : plan de 24 suppressions puis apply reussi ; etat principal confirme vide. Les sorties de plan JSON ont ete filtrees pour ne pas afficher les valeurs sensibles.
- Recreation : nouveau plan de 24 ajouts, sans import ni modification du code ; apply de 17:55:40 a 17:58:29 +01:00, duree mesuree 169 s. Nouvelle IP flottante observee, deux VM privees ACTIVE et volumes de 10 Go in-use.
- Test : quatre reponses HTTP alternent web-0/web-1, toutes avec le volume monte sur /data ; membres du pool ONLINE. Plan de controle interrompu par des connexions reinitialisees aux API OpenStack, puis relance reussie avec parallelism=2 et aucun changement prevu.
- Nettoyage final : bucket recree vide ; premier apply de destruction interrompu apres dix minutes d'attente. CLI confirme volume deja detache et moniteur deja supprime ; aucun apply encore actif. Nouveau plan resynchronisant l'etat, puis suppression des 20 ressources restantes avec parallelism=1, sans edition manuelle de l'etat. Cause exacte de l'attente non isolee.
- Verification finale le 03/12/2026 a 18:17 : VM, volumes, load balancers, floating IP et routeurs absents ; reseaux publics fournisseur seuls restants ; etat principal vide. Les quatre ressources bootstrap sont conservees et son plan ne prevoit aucun changement.
- Documentation : `docs/recreation-nettoyage.md` cree avec chronometrage, tests et controles ; README, hebergement et couts mis a jour pour distinguer inventaire J1 historique et etat actuel detruit. Le relevé de consommation avant C9 reste a actualiser dans le Centre de couts.
- Releve ulterieur communique par l'utilisateur apres C9 : 0,17 EUR HT, contre 0,13 EUR HT auparavant. Tableau des couts, README et preuves C9 actualises ; ancien releve conserve pour la chronologie. Le montant est un cumul affiche, pas une facture definitive ni un cout isole de C9.

## Finalisation du rendu J1

- Note fournisseur completee : API observees, provisionnement asynchrone, VM/KVM, responsabilites IaaS, Neutron/vRack/SNAT, Octavia, volumes Cinder et S3 ; distinction entre faits observes et architecture expliquee par l'enonce. References aux notes CLI, aux preuves C9 et aux sources officielles datees.
- Corrections confirmees par l'utilisateur : groupe 6 et Java Spring Boot. La fiche initiale deja validee, qui mentionnait groupe 2 et Go, est conservee sans modification dans `docs/fiche-sujet-j1-initiale.md`. La fiche corrigee ne revendique pas de nouvelle validation de l'enseignant.
- Notes CLI identifiees comme observations historiques, sans masquer l'absence du POST de jeton dans les extraits A4. Aucune ressource cloud recreee.
- Commit local du rendu autorise par l'utilisateur ; publication impossible sans depot distant configure. Les etats, identifiants et plans doivent rester hors commit.
- Relecture : note fournisseur raccourcie pour le format une page ; sequence autonome de deploiement et destruction ajoutee a `infra/README.md`, sans execution ni recreation de ressources.
- Verification finale : fmt recursif, validate et TFLint reussis ; `git diff --check` sans erreur ; copie initiale comparee a la version Git precedente, identique. Aucun fichier de credentials, etat, plan ou variables locales suivi par Git.
