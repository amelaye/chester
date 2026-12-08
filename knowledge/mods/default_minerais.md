---
titre: Minerais et profondeurs (default)
mots: minerai, minerais, mineral, ore, ores, miner, mine, mining, creuser, dig, profondeur, profond, profondeurs, depth, deep, hauteur, niveau, level, y, ou trouver, where, find, charbon, coal, coal lump, fer, iron, iron lump, acier, steel, steel ingot, cuivre, copper, etain, tin, bronze, or, gold, gold lump, mese, mese crystal, cristal de mese, bloc de mese, mese block, diamant, diamand, diament, diamond, diamonds, lingot, lingots, ingot, ingots, morceau, lump, fondre, fonte, smelt, smelting, pioche, pickaxe, pick, mine publique, quelle pioche, which pickaxe
mods: default
source: administratrice, 2026-12-08 (sous-sol jusqu'à -5000) ; .deps/games/minetest/mods/default/mapgen.lua (default.register_ores, tous mapgens sauf v6) ; default/tools.lua et nodes.lua (dureté, pioches) ; default/crafting.lua et craftitems.lua (cuisson, bronze) ; ../Awards/docs/audit/ch01_ch05.md ; quêtes ../Awards/minerland_quests/quests/fundamentals/ch04_mining.lua ; wiki commencer:start (mine publique)
---
Les minerais se trouvent dans la pierre, de plus en plus précieux en descendant. Ta hauteur est le chiffre Y de ta position ; 0 correspond à peu près au niveau de la mer. Sur Minerland, le sous-sol s'arrête à -5000 : rien n'existe plus bas. Le charbon se trouve dès la hauteur 64 et partout en dessous. Le cuivre et l'étain apparaissent sous -64, plus abondants sous -128. Le fer apparaît sous -128 ; il est très abondant entre -128 et -255. La mine publique permet aussi de récupérer rapidement des minerais.

## Or, Mese et diamant

L'or se trouve sous -256. Les cristaux de Mese (minerai jaune) apparaissent sous -512. Le diamant se cache très bas, sous -1024, et devient un peu plus fréquent sous -2048, où l'on trouve aussi des blocs de Mese entiers. Prévois beaucoup de torches et une bonne pioche pour descendre aussi profond.

## Quelle pioche ?

Une pioche en bois casse la pierre et le charbon. Pour le fer, le cuivre, l'étain et l'or, il faut au moins une pioche en pierre. Pour la Mese, le diamant et l'obsidienne, il faut une pioche en bronze ou en acier, ou mieux (Mese, diamant). Avec une pioche trop faible, le bloc ne se casse pas.

## Fondre les minerais et faire du bronze

Le fer, le cuivre, l'étain et l'or tombent en morceaux : cuis-les au four pour obtenir des lingots (le fer donne des lingots d'acier). Le bronze se fabrique en mélangeant des lingots de cuivre avec un lingot d'étain. Le charbon, la Mese (cristal) et le diamant s'obtiennent directement en creusant.
