---
titre: Les distributeurs de billets et la banque (atm)
mots: atm, atm model 2, atm model 3, distributeur, distributeurs, distributeur de billets, guichet, cash machine, cashpoint, banque, bank, banking, compte, compte en banque, account, bank account, solde, balance, deposer, depot, deposit, retirer, retrait, withdraw, money input, money output, interet, interets, interest, virement, virements, transfer, wire transfer, wire transfer terminal, terminal de virement, envoyer de l argent, send money, payer, pay, minegeld, argent, money, billet, billets, banknote, mesecon
mods: atm, currency
source: ../Awards/docs/audit/ch06_ch09.md (atm) ; ../Awards/.audit_src/atm (README.md, init.lua, interest.lua, forms.lua, nodes.lua, crafts.lua)
---
Les distributeurs (ATM) gardent ton argent sur un compte en banque : tu y déposes tes billets de Minegeld et tu les retires quand tu veux, depuis n'importe quel distributeur. Clic droit pour l'ouvrir : « Money input » pour déposer, « Money output » pour retirer, et ton solde s'affiche en haut. Avec les réglages du mod, un compte démarre à 30 Minegeld et gagne 5 Minegeld d'intérêts toutes les 1000 secondes (environ 17 minutes) pendant que tu es connecté.

## Les trois modèles

Le distributeur gris (ATM) ne traite qu'un billet à la fois, le vert (ATM model 2) des paquets de 10 billets, le jaune (ATM model 3) des centaines ; chaque modèle sait aussi faire ce que font les plus simples. Ils se fabriquent avec de l'acier, du verre, du fil de mesecon et un billet (de 1, 5 ou 10 Minegeld) ; les modèles 2 et 3 demandent en plus des cristaux de mese.

## Virements : envoyer de l'argent à un autre joueur

Le terminal de virement (Wire Transfer Terminal : acier, verre, cristaux de mese et mesecon) envoie de l'argent (une somme en nombre entier) de ton compte vers celui d'un autre joueur, à condition qu'il ait déjà un compte en banque. Il montre aussi les virements reçus ; tu peux effacer cet historique quand il ne te sert plus.
