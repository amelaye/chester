---
titre: Bornes de paiement et portillons (farebox)
mots: farebox, faregate, borne de paiement, borne, guichet, guichet de gare, ticket office, billet, ticket, titre de transport, fare, entrance fee, droit d entree, payer l entree, paiement, payment, pay, peage, toll, portillon, portique, tourniquet, turnstile, gate, barriere, porte payante, gare, station, metro, mesecon, mesecons, signal, plaque de pression, pressure plate, owner wants, payment accepted
mods: farebox, mesecons, doors
source: ../Awards/docs/MOD_AUDIT.md (farebox, ch09 et ch11) ; ../Awards/docs/audit/ch11_ch12_ch15.md (farebox) ; ../Awards/.audit_src/farebox (README, init.lua, faregate.lua) ; ../Awards/minerland_quests/quests/transport/ch11_railways.lua (ch11.ticket_office)
---
Le mod Farebox ajoute une borne de paiement (Farebox) et un portillon payant (Faregate), pratiques pour le guichet d'une gare ou l'entrée d'un lieu. Celui qui pose la borne en est le propriétaire : clic droit pour choisir le prix d'entrée (Entrance fee), c'est-à-dire l'objet et la quantité demandés, et récupérer les paiements reçus. La borne se fabrique avec sept lingots d'acier et un fil de mesecon ; le portillon avec une borne et une porte en acier.

## Payer pour entrer

Fais un clic droit sur la borne ou le portillon : l'objet demandé par le propriétaire s'affiche (« Owner Wants »). Clique dessus pour payer ; il est retiré de ton inventaire et le message « Payment accepted » confirme. Si tu n'as pas assez de cet objet, ou si la caisse du propriétaire est pleine, le paiement est refusé. Le propriétaire, lui, entre sans payer avec le bouton « Open ».

## Brancher avec des mesecons

Après un paiement, la borne envoie une courte impulsion mesecons (environ une seconde), à deux blocs au-dessus ou au-dessous d'elle : de quoi ouvrir une porte ou actionner un mécanisme. Le portillon, lui, s'ouvre directement au paiement et se referme quand il reçoit un signal mesecons, par exemple d'une plaque de pression posée juste derrière lui. Seul le propriétaire peut retirer une borne ou un portillon, et seulement une fois vide.
