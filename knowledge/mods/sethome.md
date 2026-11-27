---
titre: /sethome et /home : retourner chez soi
mots: sethome, set home, /sethome, home, /home, maison, chez moi, chez soi, rentrer, rentrer chez moi, retourner a la maison, go home, teleport home, teleporter, teleportation, teleport, domicile, base, point de retour, privilege home, home privilege, priv home, privilege, privileges, privs, fast, se perdre, perdu, lost
mods: sethome, unified_inventory
source: .deps/games/minetest/mods/sethome (init.lua : commandes et privilège home ; locale/sethome.fr.tr) ; ../Awards/.audit_src/unified_inventory (register.lua, api.lua : boutons maison, privilège home, enregistrement séparé) ; wiki commencer:start (privilèges fast et home, /spawn)
---
Avec le privilège home, tape /sethome chez toi pour enregistrer ton domicile, puis /home pour t'y téléporter de n'importe où. Ce privilège n'est pas donné à l'arrivée : il est accordé, avec fast, aux joueurs qui respectent les règles. Si au bout d'un moment tu ne l'as pas, tu peux le demander poliment. En attendant, la commande /spawn te ramène au point d'arrivée.

## Boutons de l'inventaire

L'inventaire (Unified Inventory) a aussi deux boutons maison, pour fixer ta position et pour y retourner, avec le même privilège home. Ce point est enregistré à part de celui de /sethome.
