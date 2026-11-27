---
titre: Elevator — ascenseur en temps réel (moteur, gaine, cabine)
mots: elevator, ascenseur, ascenceur, asenseur, assenseur, lift, realtime elevator, ascenseur temps reel, elevator motor, moteur d'ascenseur, moteur, motor, elevator shaft, gaine, cage d'ascenseur, shaft, cabine, booth, etage, etages, floor, floors, monter, descendre, label, set label, nom d'etage, inactive, inactif, elevator off, fonte, cast iron, acier inoxydable, stainless steel, chaine, chain, unite de controle logique, control logic unit, technic
mods: elevator
source: ../Awards/docs/MOD_AUDIT.md (audit ch15 : elevator) ; ../Awards/.audit_src/elevator (README.md, mod.conf, crafts.lua, components.lua, formspecs.lua) ; ../Awards/docs/audit/server_mods.txt (technic, basic_materials) ; wiki tutoriels:celevator
---
Le mod Elevator ajoute un ascenseur en temps réel : une vraie cabine monte et descend dans une gaine, avec toi dedans. Ne le confonds pas avec les deux autres ascenseurs du serveur : celui de Travelnet téléporte d'un étage à l'autre, et CElevator fait des ascenseurs réalistes très complets (il a son propre tutoriel).

## Construire l'ascenseur

Tout en haut, pose le moteur (Elevator Motor) ; en dessous, empile des blocs de gaine (Elevator Shaft) et, à chaque étage, un ascenseur (Elevator), haut de deux blocs. La gaine doit être continue entre le moteur et les étages : un ascenseur coupé du moteur reste inactif. Avec les mods du serveur (technic et basic_materials), les recettes demandent de la fonte, de l'acier inoxydable, des chaînes en acier, du verre et du cristal de mese ; le moteur demande des diamants, des blocs d'acier, un moteur et une unité de contrôle logique de technic.

## Utiliser l'ascenseur

Entre dans la cabine, puis fais un clic droit dessus : la liste des étages s'affiche, un seul clic suffit pour partir. Si tu n'es pas bien à l'intérieur, l'ascenseur refuse (You are not inside the booth). Sur ton terrain, le champ en bas de la liste sert à nommer l'étage (Set label). Une seule personne à la fois peut utiliser une même gaine.
