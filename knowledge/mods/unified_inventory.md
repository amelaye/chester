---
titre: L'inventaire et le guide de fabrication (Unified Inventory)
mots: inventaire, inventair, invantaire, inventory, sac a dos, guide, guide de fabrication, guide de creation, guide de craft, craft guide, crafting guide, craftguide, recette, recettes, recete, recipe, recipes, comment fabriquer, comment faire, comment on fait, how to craft, how to make, fabriquer, fabrication, crafter, craft, crafting, grille, grille de fabrication, crafting grid, chercher, rechercher, recherche, search, utilisation, a quoi sert, usage, usages, what is it for, sac, sacs, bag, bags, poubelle, trash, point de passage, points de passage, waypoint, waypoints, onglet, onglets, tab, tabs, touche i, sfinv, unified inventory
mods: unified_inventory, sfinv, mtg_craftguide
source: ../Awards/.audit_src/unified_inventory (README.md : fonctions ; init.lua : remplace l'inventaire sfinv ; callbacks.lua : recette puis usages au second clic ; locale/unified_inventory.fr.tr) ; ../Awards/docs/audit/server_mods.txt et MOD_AUDIT.md (unified_inventory sur le serveur) ; quête ../Awards/minerland_quests/quests/fundamentals/ch01_welcome.lua (« La recette s'affiche dans le guide d'Unified Inventory »)
---
Sur le serveur, l'inventaire est celui d'Unified Inventory : il remplace l'inventaire de base du jeu (et son guide de fabrication). On y trouve ta grille de fabrication, la liste de tous les objets du jeu, et des boutons : guide de fabrication, sacs, points de passage, maison…

## Le guide de fabrication

Dans ton inventaire, tape le nom d'un objet dans le champ de recherche, puis clique sur l'objet dans la liste : le guide de création (guide de craft) affiche sa recette (fabrication ou cuisson) et peut la copier dans ta grille. Clique une deuxième fois sur le même objet pour voir à l'inverse ses utilisations, c'est-à-dire les recettes où il sert d'ingrédient. S'il existe plusieurs recettes, des flèches permettent de passer de l'une à l'autre.

## Sacs et points de passage

Les sacs (petit, moyen, grand) agrandissent ton inventaire : jusqu'à quatre sacs. Les points de passage enregistrent des lieux importants et les affichent à l'écran pour retrouver ton chemin.
