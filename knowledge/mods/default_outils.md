---
titre: Les outils et leur usure (default)
mots: outil, outils, tool, tools, pioche, pioches, pickaxe, pick, pelle, shovel, spade, hache, axe, epee, sword, bois, wood, wooden, pierre, stone, bronze, acier, steel, fer, iron, mese, diamant, diamond, usure, use, uses, wear, worn, abime, casse, cassé, se casse, broken, break, durabilite, durability, reparer, reparation, repair, fix, user, s'use, s use, combat, fight, frapper, hit, marteau, marteaux, marto, hammer, hammers, scie a main, scie, handsaw, saw, enclume, anvil, ecraser, gravier, gravel
mods: default, glooptest, xdecor, cottages, techage
source: ../Awards/.audit_src : glooptest (tools.lua, tools_api.lua : marteaux et scies), xdecor (src/workbench.lua), cottages (nodes_anvil.lua), techage (iron_age/hammer.lua) ; .deps/games/minetest/mods/default/tools.lua (capacités, usures) et crafting.lua (réparation « toolrepair ») ; locale/default.fr.tr ; wiki commencer:outils ; quête ../Awards/minerland_quests/quests/fundamentals/ch01_welcome.lua
---
Il y a quatre sortes d'outils de base : la pioche (pierre et minerais), la pelle (terre, sable, gravier), la hache (bois, troncs) et l'épée (pour se défendre). Sur le serveur, il existe aussi des marteaux et des scies à main (voir plus bas). Chacun existe en bois, pierre, bronze, acier, Mese et diamant : plus le matériau est bon, plus l'outil va vite et dure longtemps. Les outils s'usent à chaque bloc et finissent par se casser ; une pioche en bois s'use très vite, fais-en plusieurs.

## Réparer un outil

Pour réparer, place deux outils usés identiques (par exemple deux pioches en pierre) dans la grille de fabrication : ils se combinent en un seul outil : leurs durabilités restantes s'additionnent, avec un petit bonus. Les outils plus solides (une pioche en diamant par exemple) s'achètent aussi à la boutique devant le Château Royal.

## Les marteaux

Il existe quatre sortes de marteaux, chacun avec son usage. Le marteau de Glooptest (bois, pierre, acier, bronze, Mese, diamant, alatro, arol) est un outil de minage : il casse vite certains blocs de métal (argent, mithril, alatro, talinite…), et lentement la pierre. Sa cousine, la scie à main, coupe les feuilles et les herbes. Le marteau TA1 de Techage (pierre, bronze, acier, Mese, diamant) écrase la pierre et les pavés en gravier, pour le tamis à gravier. Ces deux marteaux ont la même recette (deux colonnes du matériau de chaque côté d'un manche de trois bâtons) : la grille te donne l'un ou l'autre. Le marteau de xdecor (deux lingots d'acier sur un manche de deux bâtons) répare tes outils abîmés sur l'établi de xdecor. Le marteau des cottages (un lingot d'acier, une enclume et un bâton, l'un sous l'autre) répare tes outils sur l'enclume : pose l'outil sur l'enclume et frappe-la avec ce marteau.
