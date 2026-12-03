# Note fournisseur

## C1 - Reseau prive et gateway

- Le reseau prive est porte par Neutron dans le vRack OVHcloud ; la gateway correspond a un routeur Neutron avec SNAT, provisionne ici via l'API OVHcloud.
- La gateway permet aux instances sans IP publique de sortir sur Internet, notamment pour installer nginx : le SNAT traduit leur adresse privee en adresse publique pour les connexions sortantes, sans les exposer directement aux connexions entrantes.
