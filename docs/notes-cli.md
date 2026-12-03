# Notes CLI - Partie A3

Observations historiques de la partie A, avant destruction ; les ressources ont ensuite été recréées et nettoyées en C9. Le statut actuel est décrit dans `recreation-nettoyage.md`.

- Juste apres `server create`, la VM est normalement en `BUILD` (statut initial non observe directement) : la creation est asynchrone, la commande rend la main avant la fin du provisionnement ; elle est maintenant `ACTIVE`.
- Le volume apparait dans `lsblk` comme `/dev/sdb`, un disque de 10 Go non monte : c'est un disque virtuel fourni par Cinder, adosse au stockage de l'infrastructure OVHcloud et independant du disque systeme.
- La VM utilise le groupe de securite `default` : ses regles actuelles autorisent tout le trafic entrant et sortant en IPv4 et IPv6, sans restriction de protocole ni de port.

## Partie A4 - API derriere la CLI

| Commande | Service appele en premier | Service qui repond a la demande | Methode HTTP et chemin |
| --- | --- | --- | --- |
| `server list` | Keystone (`auth.cloud.ovh.net`) | Nova (`compute.waw1.cloud.ovh.net`) | `GET /v2.1/<project_id>/servers/detail` |
| `volume list` | Keystone (`auth.cloud.ovh.net`) | Cinder (`volume.compute.waw1.cloud.ovh.net`) | `GET /v3/<project_id>/volumes/detail` |

Les autres appels servent notamment a decouvrir les versions des API et a enrichir l'affichage : Glance fournit les informations sur les images, Nova celles sur les flavors et les instances attachees aux volumes.
