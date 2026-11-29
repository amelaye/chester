---
titre: Se téléporter vers un joueur (/tpr, teleport request)
mots: teleporter, teleportation, téléporter, teleporte, se teleporter, tp, teleport, teleport request, tpr, /tpr, tphr, /tphr, tpy, /tpy, tpn, /tpn, tpf, /tpf, tpc, /tpc, tpj, /tpj, tpe, /tpe, tpr_mute, tpr_unmute, demande de teleportation, rejoindre un ami, rejoindre un joueur, aller voir un ami, join a friend, go to a player, accepter, accept, refuser, deny, coordonnees, coordinates, privilege tp
mods: tpr
source: ContentDB Traxie21/tpr 2025-03-23 (dernière version publiée, peut différer du serveur) : README.md, commands.lua, privileges.lua, settingtypes.txt ; privilèges tp et tp_tpc accordés par défaut : administratrice, 2026-11-29
---
Le mod Teleport Request permet de se téléporter vers un autre joueur, avec son accord. Tape /tpr suivi du nom exact du joueur (majuscules comprises) pour lui demander d'aller jusqu'à lui, ou /tphr suivi de son nom pour lui demander de venir jusqu'à toi. Le joueur accepte avec /tpy ou refuse avec /tpn. Par défaut, une demande expire au bout de 60 secondes. /tpf affiche les demandes en cours, et /tpr_mute suivi d'un nom empêche ce joueur de t'envoyer des demandes (/tpr_unmute pour annuler).

## Privilèges nécessaires

Ces commandes demandent le privilège « tp » (et « interact ») : sur ce serveur, les joueurs l'ont par défaut, ainsi que « tp_tpc ». Se téléporter à des coordonnées (/tpc), faire un saut sur un axe (/tpj) ou fuir un danger (/tpe) demandent en plus le privilège « tp_tpc », et la téléportation est refusée vers une zone protégée qui n'est pas à toi. Si une commande est refusée, c'est que tu n'as pas ce privilège sur ce serveur : demande à l'administration.
