---
titre: Les panneaux de métro et de gare (metrosigns)
mots: metrosigns, metro signs, panneau, panneaux, panneau de metro, panneau de gare, sign, signs, metro sign, subway sign, signalisation, signage, signaletique, plan de ligne, plan du metro, map sign, line sign, numero de ligne, ligne, line, quai, numero de quai, platform sign, platform, caisson lumineux, lightbox, station, nom de station, machine a panneaux, imprimante, imprimerie, sign writer, sign writer machine, sign writing machine, cartouche, cartouches, cartouche d encre, ink cartridge, red ink cartridge, green ink cartridge, blue ink cartridge, encre, ink, recharger, refill, recyclage, recycling, plastique, plastic sheet, feuille de plastique, londres, london underground, paris, metro, subway, underground, tube
mods: metrosigns, basic_materials, dye
source: ../Awards/docs/MOD_AUDIT.md et ../Awards/docs/audit/ch11_ch12_ch15.md (metrosigns) ; ../Awards/.audit_src/metrosigns (mod.conf, README.rst, init.lua, machine.lua) ; ../Awards/minerland_quests/quests/transport/ch12_metro.lua (ch12.sign_writer)
---
Le mod Metrosigns ajoute une très grande collection de panneaux pour les gares et les métros : caissons lumineux, plans de lignes, numéros de ligne et de quai, dans le style de réseaux de grandes villes (le métro de Londres, de Paris, de New York…). Les styles proposés dépendent des réglages du serveur. Ces panneaux ne se fabriquent pas dans la grille : ils sortent d'une machine, l'imprimante à panneaux (Sign Writer Machine).

## Fabriquer la machine et les cartouches

L'imprimante à panneaux de Metrosigns se fabrique avec des lingots d'acier, des feuilles de plastique, deux petits moteurs et un cristal d'énergie simple (des matériaux de base, basic_materials). Il lui faut trois cartouches d'encre, une rouge, une verte et une bleue (Red, Green, Blue Ink Cartridge) : chacune se fabrique avec des feuilles de plastique et une teinture de sa couleur. Une cartouche vide se recharge dans la grille avec une teinture de la même couleur.

## Imprimer un panneau

Pose l'imprimante à panneaux, fais un clic droit, puis mets les trois cartouches d'encre et des feuilles de plastique dans leurs cases. Choisis une catégorie de panneaux dans la liste déroulante à gauche, puis fais glisser le panneau voulu dans ton inventaire pour l'imprimer. Chaque panneau consomme de l'encre : un jeu de cartouches pleines suffit pour environ 4 caissons lumineux, 10 plans ou 20 panneaux de ligne ou de quai. Un panneau (sauf un caisson lumineux) posé dans la case de recyclage rend un peu d'encre, et parfois une feuille de plastique.
