# Notes CLI - Partie A3

- Juste apres `server create`, la VM est normalement en `BUILD` (statut initial non observe directement) : la creation est asynchrone, la commande rend la main avant la fin du provisionnement ; elle est maintenant `ACTIVE`.
- Le volume apparait dans `lsblk` comme `/dev/sdb`, un disque de 10 Go non monte : c'est un disque virtuel fourni par Cinder, adosse au stockage de l'infrastructure OVHcloud et independant du disque systeme.
- La VM utilise le groupe de securite `default` : ses regles actuelles autorisent tout le trafic entrant et sortant en IPv4 et IPv6, sans restriction de protocole ni de port.

