---
titre: Airutils : les avions, l'aérodrome et l'entretien (manche à air, PAPI, réparation, remorqueur)
mots: airutils, avion, avions, lavion, quel avion, premier avion, faire un avion, aerodrome, aeroport, piste, atterrissage, aterrissage, manche a air, girouette, vent, direction du vent, papi, feux de piste, outil de reparation, reparer avion, reparation, remorqueur, remorquer, deplacer avion, pistolet a peinture, peinture avion, peindre avion, repeindre, proprietaire, donner son avion, ejecter, coince, brevet, brevet de pilote, licence, pilote, plane, planes, airplane, aircraft, which plane, first plane, airport, airfield, runway, landing, windsock, wind indicator, wind direction indicator, wind, papi lights, repair tool, repair plane, tug, tug tool for airport, tow, move plane, plane painter, paint plane, transfer ownership, eject from plane, stuck, pilot license
mods: airutils, supercub, pa28, ju52, hidroplane
source: ../Awards/docs/audit/ch13_ch14.md (airutils, constats 5 et 6) ; ../Awards/.audit_src/airutils (README.md, init.lua, painter.lua, airutils_tug.lua, airutils_repair.lua, lib_planes/forms.lua, locale fr) ; wiki moderateurs (brevets d'aviation) ; administratrice, 2026-11-27 (brevet non obligatoire) ; quêtes ch13.windsock, ch13.papi, ch13.repair_kit, ch13.first_plane, ch13.board_plane
---
Airutils est la base commune de plusieurs avions du serveur : le Super Cub (deux places), le PA-28 (quatre places), l'hydravion Super Duck (un Super Cub sur flotteurs, qui se pose aussi sur l'eau) et le Ju 52 (avion de ligne, douze places). Chacun s'assemble à partir de ses ailes et de son fuselage, et vole au biocarburant. Pour un premier avion, le Ju 52 ne demande que de l'étain et de l'acier, alors que le Super Cub et le PA-28 exigent un bloc de diamant et un bloc de Mese.

## Matériel d'aérodrome

La manche à air (six laines blanches et deux lingots d'acier) indique la direction du vent. Le PAPI (quatre blocs de verre, un cristal de Mese, deux lingots d'acier) est une rangée de feux qui guide l'approche à l'atterrissage : on le place à gauche de la piste, et un clic droit inverse l'ordre des feux pour le mettre à droite. Ni l'un ni l'autre ne se pose dans la zone protégée d'un autre joueur.

## Réparer, remorquer, peindre

L'outil de réparation (quatre lingots d'acier) soigne un avion abîmé : frappe l'avion avec, en gardant des lingots d'acier dans ton inventaire, qui sont consommés pour la réparation. Le remorqueur d'aéroport (acier, un bâton, un diamant) déplace un avion sans son pilote, si c'est le tien ou si le terrain n'est pas protégé : clic pour le tirer, Maj + clic pour le tourner vers toi. Le pistolet à peinture (acier et colorants rouge, vert, bleu) ouvre un nuancier quand tu frappes ton avion ; seul le propriétaire peut le repeindre.

## Règles communes aux avions

Seul le propriétaire, celui qui a posé l'avion, peut le piloter. Un passager monte par un clic droit quand le pilote est déjà à bord ; le Ju 52, lui, accepte des passagers même sans pilote. À bord, un clic droit ouvre le menu : moteur, instruments, inventaire, sortie. La commande /transfer_ownership suivie du nom d'un joueur connecté lui donne ton avion ; /eject_from_plane te sort si tu es coincé. Le brevet de pilote n'est pas obligatoire : tout le monde peut voler. Pour le plaisir du roleplay, le mentor Luffy0805 fait passer des brevets d'aviation à ceux qui le souhaitent.
