---
titre: Portes, trappes, portillons et clés (doors, keys)
mots: porte, portes, prote, door, doors, porte en bois, wooden door, porte en verre, glass door, porte en verre d'obsidienne, obsidian glass door, porte en acier, steel door, porte verrouillee, porte verouillee, locked door, trappe, trappes, trapdoor, trap door, trappe en acier, steel trapdoor, portillon, portail, porte de cloture, barriere, fence gate, gate, ouvrir, open, fermer, close, cle, clef, key, keys, passe-partout, skeleton key, partager, share, verrou, lock
mods: doors, keys
source: .deps/games/minetest/mods/doors/init.lua (portes, trappes, portes de clôture, protected = true pour l'acier, clés) ; keys (crafting.lua, craftitems.lua) ; default/functions.lua (can_interact_with_node) ; locale doors.fr.tr et keys.fr.tr ; quête ../Awards/minerland_quests/quests/fundamentals/ch02_home.lua
---
Une porte s'ouvre et se ferme d'un clic droit. Il existe des portes en bois, en verre, en verre d'obsidienne et en acier, des trappes en bois et en acier, et des portes de clôture (portillons) pour chaque bois. La porte en bois se fabrique avec six planches en deux colonnes. La porte et la trappe en acier sont verrouillées : seul celui qui les a posées peut les ouvrir.

## Partager avec une clé

Pour qu'un ami ouvre ta porte en acier, ta trappe en acier ou ton coffre verrouillé, fabrique un passe-partout (un lingot d'or), puis fais un clic gauche avec sur ta porte : il devient une clé de cette porte. Celui qui tient la clé en main ouvre la porte d'un clic droit. Une clé inutile se refond en lingot d'or au four.
