---
titre: Protéger son terrain par commandes (areas)
mots: areas, area, aire, aires, zone, zones, terrain, parcelle, land, plot, region, proteger, protege, protect, protection, protecion, commande, commandes, command, commands, area_pos, area_pos1, area_pos2, protect, list_areas, add_owner, select_area, area_open, rename_area, change_owner, remove_area, area_info, coin, coins, corner, corners, position, privilege, privileges, priv, privs, fast, partager, share, ami, copain, friend, proprietaire, owner, sous-zone, subarea, ouvrir, open
mods: areas
source: ../Awards/.audit_src/areas (README.md, chatcommands.lua, pos.lua, hud.lua, internal.lua, settingtypes.txt) ; ../Awards/docs/audit/ch01_ch05.md (areas) ; wiki regles:construction, commencer:start ; administratrice, 2026-12-05 (privilèges home, fast et tp donnés à tous)
---
Le mod areas protège un terrain entier avec des commandes de chat : personne d'autre ne peut y casser ou y poser de blocs. Le wiki du serveur le lie au privilège fast, qui est donné à tous les joueurs. La commande /area_info te dit si tu peux protéger, jusqu'à quelle taille et combien de zones. Les blocs de protection restent une autre solution.

## Créer sa zone

D'abord, choisis deux coins opposés : tape /area_pos set puis frappe (clic gauche) les deux coins, ou place-toi sur un coin et tape /area_pos1, puis sur le coin opposé et tape /area_pos2. Les deux coins forment une boîte : pense aussi à la hauteur. Ensuite, tape /protect suivi du nom de ta zone, par exemple /protect Ma maison. La commande refuse une zone trop grande ou qui empiète sur celle d'un autre joueur. Quand tu entres dans une zone, son nom et son propriétaire s'affichent à l'écran.

## Gérer ses zones

/list_areas affiche tes zones et leur numéro (ID). Pour qu'un ami construise avec toi : sélectionne une partie de ta zone (ou toute la zone avec /select_area ID), puis tape /add_owner ID nom_du_joueur nom_de_la_sous_zone. /area_open ID ouvre ou referme ta zone à tout le monde. /rename_area ID nom la renomme, /change_owner ID joueur la donne à quelqu'un, /remove_area ID la supprime.
