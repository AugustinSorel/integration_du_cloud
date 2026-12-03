# Fiche sujet (J1, à faire valider par l'enseignant)

> Première intuition de découpage, à confronter au cours et à argumenter dans un ADR en J2. Conserver cette version initiale.

**Projet :** plateforme de partage musical inspirée de SoundCloud
**Groupe :** 2 **Membres :** Augustin Sore, Hugo Leyx-valade

## 1. Contexte

Permettre à des artistes amateurs de publier leurs créations et à des auditeurs de les découvrir, de les écouter et de les organiser en playlists. La première version héberge les fichiers audio, sans paiement, chat ni recommandations. La démonstration utilise des comptes fictifs et de courts sons synthétiques produits par le groupe, sans données personnelles réelles ni musique protégée de tiers.

## 2. Acteurs

| Acteur                   | Ce qu'il fait dans le système                                     |
| ------------------------ | ----------------------------------------------------------------- |
| Artiste (compte fictif)  | Dépose un morceau et renseigne son titre et son genre.            |
| Auditeur (compte fictif) | Consulte le catalogue, écoute les morceaux et crée des playlists. |

## 3. Parcours principal (celui que l'enseignant rejouera)

1. Un artiste dépose un court MP3 de test (maximum 10 Mo), avec un titre et un genre ; le morceau passe en attente de traitement.
2. Le traitement vérifie le format et extrait la durée ; le catalogue publie le morceau si le fichier est valide, sinon affiche un rejet.
3. Un auditeur retrouve le morceau publié, le lit dans le navigateur et l'ajoute à une playlist persistante.

## 4. Services envisagés (au moins 3, provisoire)

| Service          | Rôle (une ligne)                                                                          | Données qu'il possède                                                            |
| ---------------- | ----------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| Catalogue        | Gère le dépôt, la publication et la recherche des morceaux ; stocke les fichiers dans S3. | Morceaux : titre, artiste fictif, genre, clé S3, durée et statut de publication. |
| Traitement audio | Vérifie les fichiers et extrait leur durée en arrière-plan, sans transcodage.             | Tâches : identifiant du morceau, état, durée extraite et motif d'échec.          |
| Bibliothèque     | Gère les playlists et leurs morceaux ; refuse les doublons et contrôle le propriétaire.   | Playlists : nom, propriétaire fictif et références ordonnées des morceaux.       |

## 5. Échange asynchrone envisagé (au moins un)

**Catalogue → `MorceauDepose` → Traitement audio**, puis **Traitement audio → `AudioValide` ou `AudioRejete` → Catalogue**. La vérification du fichier ne bloque pas la requête de dépôt ; le morceau reste en attente jusqu'au résultat. Les événements transportent l'identifiant du morceau et la référence S3, pas le fichier audio.

## 6. Données

- Comptes fictifs, métadonnées de morceaux, fichiers MP3 synthétiques, tâches de traitement et playlists ; fichiers dans S3 et données structurées dans PostgreSQL, séparées par service.
- [x] Données **synthétiques** ou anonymisées uniquement.

## 7. Composant IA (facultatif, valorisé jusqu'à +1)

Aucun composant IA prévu dans la première version : priorité au parcours complet et au traitement asynchrone.

## 8. Stack envisagée

Trois services golang, interface React avec lecteur audio HTML5, PostgreSQL, RabbitMQ et stockage objet S3 OVHcloud ; conteneurs Docker et infrastructure Terraform. Authentification minimale avec comptes de démonstration, sans inscription publique.

---

### Validation enseignant

| Vérification                                                                | OK  |
| --------------------------------------------------------------------------- | --- |
| Au moins 3 services avec de la logique métier et de la persistance (CDC-01) | [x] |
| Au moins un échange asynchrone plausible (CDC-02)                           | [x] |
| Parcours principal réaliste, rejouable en quelques minutes                  | [x] |
| Aucune donnée réelle                                                        | [x] |
| Taille compatible avec les 4 journées                                       | [x] |

Décision : [x] validé [ ] validé avec réserves :**\*\***\_\_\_\_**\*\*** [ ] à revoir
