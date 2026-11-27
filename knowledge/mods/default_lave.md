---
titre: Lave, eau et obsidienne (default)
mots: lave, lava, lave en fusion, magma, eau, water, eau de riviere, river water, source, source d'eau, water source, lava source, obsidienne, obsidiene, obsidian, obsidian shard, tesson, verre d'obsidienne, obsidian glass, refroidir, cool, cooling, transformer, bruler, brule, burn, burning, mort dans la lave, died in lava, noyade, noyer, drown, drowning, respirer, respiration, breath, air, nager, swim, eau infinie, infinite water
mods: default
source: .deps/games/minetest/mods/default/functions.lua (refroidissement de la lave, réglage enable_lavacooling actif par défaut), nodes.lua (dégâts de la lave, noyade, liquid_renewable), tools.lua (pioche pour l'obsidienne), crafting.lua et craftitems.lua (tessons, verre d'obsidienne) ; wiki commencer:start (jauge de respiration) et regles:comportement (puits de lave)
---
La lave brûle très fort (environ quatre cœurs par seconde) et éclaire : ne marche jamais dedans. Sous l'eau, ta jauge de respiration baisse ; à zéro, tu perds de la vie. Attention : creuser tout droit vers le bas peut te faire tomber dans une poche de lave.

## Obsidienne

Par défaut, quand de l'eau touche une source de lave, la lave devient de l'obsidienne ; quand elle touche de la lave qui coule, elle devient de la pierre. L'obsidienne est très dure : il faut une pioche en bronze, en acier ou meilleure. Un bloc d'obsidienne se découpe en tessons, qui donnent du verre d'obsidienne au four.

## Eau infinie

L'eau ordinaire se renouvelle : avec deux sources d'eau séparées par une case, la case du milieu devient elle aussi une source, ce qui donne de l'eau sans fin. L'eau de rivière et la lave ne se renouvellent pas. Sur le serveur, faire des puits de lave pour gêner les autres est considéré comme de la dégradation.
