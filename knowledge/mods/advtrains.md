---
titre: Advanced Trains (advtrains) — trains, rails et gares
mots: train, trains, advtrains, advanced trains, tren, trin, rail, rails, rai, voie, voies, voie ferree, chemin de fer, railway, railroad, track, tracks, poser des rails, place track, aiguillage, aiguilage, eguillage, turnout, switch, croisement, crossing, rampe, slope, heurtoir, bumper, signal, signaux, signal ferroviaire, railway signal, roue, wheel, chaudiere, boiler, cheminee, chimney, cabine de pilotage, driver cab, wagon, wagons, locomotive, loco, locomotiv, engine, quai, quais, platform, gare, station, monter, embarquer, descendre, debarquer, get on, get off, board, ride, passager, passenger, voyager, travel, conduire, drive, privilege, track_builder, train_operator, railway_operator, passage a niveau, level crossing, demo trains
mods: advtrains, advtrains_train_track, advtrains_line_automation, advtrains_interlocking, advtrains_signals_ks, advtrains_platform
source: ../Awards/docs/MOD_AUDIT.md (audit ch11_ch12_ch15 : advtrains, advtrains_platform) ; ../Awards/.audit_src/advtrains (description.txt, privilege_guide.txt, advtrains/crafting.lua, advtrains/misc_nodes.lua, advtrains/wagons.lua, advtrains/locale/advtrains.fr.po, advtrains_train_track/init.lua) ; ../Awards/.audit_src/advtrains_platform (README.md, init.lua) ; ../Awards/minerland_quests/quests/transport/ch11_railways.lua ; wiki regles:trains, train:start, village:academie
---
Advanced Trains (advtrains) ajoute des trains réalistes et des voies ferrées. Sans privilège, tu peux fabriquer rails et pièces et voyager comme passager : clic droit sur une voiture de voyageurs arrêtée en gare. Poser des rails demande le privilège de poseur de voies (track_builder), manœuvrer aiguillages et signaux celui d'aiguilleur (railway_operator), poser ou conduire un train celui de conducteur (train_operator) : l'administratrice les accorde pour les circuits convenus avec elle.

## Monter et descendre du train

Pour monter à bord, fais un clic droit sur une voiture de voyageurs (Passenger Wagon) arrêtée en gare ; si les portes sont fermées, garde la touche Maj (discrétion) enfoncée pendant le clic. Pour descendre, refais un clic droit et choisis « Débarquer » (Get off) si un menu s'affiche ; avec Maj, tu peux débarquer même portes fermées. Le poste de conduite est réservé au propriétaire du train et aux joueurs qu'il autorise. Les lignes du serveur (Ch'Nord, Zoo, Zugspitzbahn…) sont dans le tutoriel des lignes de train.

## Fabriquer rails et pièces

Tout se fabrique sans privilège. Six lingots d'acier et trois bâtons donnent 50 rails (Track) ; avec des rails, on fabrique les aiguillages (turnout), croisements, rampes et heurtoirs. La roue (Wheel : quatre lingots d'acier autour d'un bâton), la chaudière (Boiler), la cheminée (Chimney) et la cabine de pilotage (Driver's cab) servent à assembler les locomotives. Les signaux demandent de l'acier et des teintures rouge et vert foncé. Les wagons viennent des mods de trains. Confie tes rails à un poseur de voies pour un chantier approuvé.

## Quais, gares et zone protégée

Un quai se fabrique avec de la teinture jaune et des briques de pierre (quai bas, haut ou à 45°) ; le mod Advtrains Platform en propose dans beaucoup d'autres matériaux, ainsi que des passages à niveau (fabriqués avec un rail, qui t'est rendu). Autour des rails, la zone est protégée : seul un poseur de voies peut y construire ou creuser. Sans ce privilège, construis à au moins deux blocs des rails, ou demande à un poseur de voies. À l'Académie, l'espace Demo Trains aide à comprendre le fonctionnement d'Advanced Trains.
