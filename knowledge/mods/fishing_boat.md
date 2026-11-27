---
titre: Le chalutier (bateau de pêche à cinq places)
mots: chalutier, chalutié, bateau de peche, bateau de pecheur, bateau peche, grand bateau, bateau, bato, cabine, coque, pont, equipage, coffre du bateau, partager le bateau, verrouiller le bateau, pecher, peche, poisson, fishing boat, fishingboat, trawler, fishing, fish, boat, boat hull, boat cabin, cabin, deck, crew, share boat, lock boat, boat inventory, fishing boat share, fishing boat lock, fishing boat manual
mods: fishing_boat, airutils, biofuel
source: ../Awards/docs/audit/ch13_ch14.md (fishing_boat, constats 4 et 6) ; ../Awards/.audit_src/ethereal/fishing.lua (canne à pêche) ; ../Awards/.audit_src/fishing_boat (README.md, init.lua, forms.lua, entities.lua, fuel_management.lua) ; quêtes ch14.fishing_boat, ch14.board_boat
---
Le chalutier est un grand bateau pour cinq personnes, avec une cabine et un pont où l'on peut marcher. On fabrique la coque (bois, acier et un bloc de Mese) et la cabine (acier, verre, bois), puis on les place côte à côte pour assembler le bateau. Il faut au moins deux blocs d'eau de profondeur pour le mettre à l'eau. Attention : malgré son nom, il ne permet pas de pêcher ; pour cela, il faut la canne à pêche du mod ethereal. Son réservoir prend 30 unités de biocarburant par défaut.

## Naviguer

Monte par un clic droit ; un clic droit à bord ouvre le menu du capitaine : démarrer le moteur, cocher « Take the Control » pour prendre la barre, lever l'ancre, ouvrir le coffre, réparer contre des lingots d'acier. Avancer et Reculer règlent la puissance, gauche et droite la direction ; E + Reculer fait marche arrière, E + Avancer donne un surcroît de puissance. Pour faire le plein, frappe le bateau avec le carburant en étant à bord. La commande /fishing_boat_manual affiche la notice.

## Équipage et partage

N'importe qui peut monter comme passager, sauf si le bateau est verrouillé avec /fishing_boat_lock true (false pour le rouvrir). Le propriétaire ajoute des co-propriétaires avec /fishing_boat_share suivi d'un nom, les retire avec /fishing_boat_remove et les liste avec /fishing_boat_list ; ils partagent le coffre. Si le chalutier coule, tout le monde peut récupérer son contenu. /fishing_boat_eject te sort si tu es coincé.
