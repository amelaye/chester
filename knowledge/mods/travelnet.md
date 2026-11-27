---
titre: Travelnet — cabines de téléportation et ascenseurs
mots: travelnet, travel net, travelnet box, travelnet-box, travelbox, travelnette, cabine, cabine de teleportation, teleporteur, teleporter, teleport, teleportation, teleportasion, se teleporter, voyager vite, fast travel, reseau, network, station, nom de station, station name, ascenseur, ascenceur, elevator, lift, etage, floor, porte d'ascenseur, elevator door, steel door, glass door, tin door, boite a teleporter, couleur, colour, color, teinture, dye, travelnet_attach, travelnet_remove, nether
mods: travelnet
source: ../Awards/docs/MOD_AUDIT.md (audit ch15 : travelnet) ; ../Awards/.audit_src/travelnet (README.md, doc/crafting.md, config.lua, travelnet.lua, register_travelnet.lua, elevator.lua, locale/travelnet.fr.tr) ; ../Awards/.audit_src/xcompat/src/materials/minetest.lua ; ../Awards/minerland_quests/quests/transport/ch15_heights.lua ; wiki biomes:nether
---
Travelnet ajoute des cabines de téléportation (Travelnet-Box) : on entre dans une cabine et on choisit sa destination parmi les autres cabines du même réseau, pour voyager en un clin d'œil. Une cabine se fabrique avec six blocs de verre (colonnes de gauche et de droite) et, dans la colonne du milieu, un lingot d'acier, un bloc de mese et un lingot d'acier. Elle mesure deux blocs de haut : il faut de la place au-dessus pour la poser. N'utilise pas de travelnet pour aller dans le Nether : le jeu ne le considère pas comme faisant partie du monde normal.

## Configurer et utiliser une cabine

Après la pose, fais un clic droit : donne un nom à la station (« ma maison ») et un nom de réseau (« mes bâtiments »), puis enregistre. Toutes tes cabines qui portent le même nom de réseau sont reliées (24 stations au plus par réseau, par défaut). Frappe la cabine pour mettre à jour la liste des stations, puis clic droit pour voyager. Une cabine mal configurée se casse et se repose. Seul son propriétaire peut la casser ; rattacher une cabine au réseau d'un autre joueur demande un privilège spécial.

## Ascenseur, portes et couleurs

L'ascenseur Travelnet (Elevator) ne va que vers le haut ou le bas : six lingots d'acier et deux blocs de verre. Pose d'autres ascenseurs exactement au-dessus ou en dessous (mêmes coordonnées x et z) : ils se relient tout seuls. Donne un nom à chaque étage, ou frappe l'ascenseur pour lui donner sa hauteur comme nom. Des portes d'ascenseur en acier, en verre ou en étain se fabriquent aussi. Une cabine Travelnet se teint : cabine + teinture donne l'une des 15 couleurs.
