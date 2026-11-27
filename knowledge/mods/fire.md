---
titre: Le feu et le briquet (fire)
mots: feu, feux, fire, flamme, flammes, flame, flames, bruler, brule, burn, burning, incendie, incendier, allumer, allumer un feu, light a fire, ignite, briquet, briquet a silex, flint and steel, lighter, silex, flint, feu permanent, permanent fire, feu de camp, campfire, cheminee, fireplace, bloc de charbon, coal block, propagation, se propage, spread, eteindre, extinguish, put out
mods: fire
source: .deps/games/minetest/mods/fire/init.lua (réglage enable_fire « auto » = désactivé hors partie solo, briquet, flamme permanente sur bloc de charbon, flamme éteinte après 30 à 60 s, protection) ; locale/fire.fr.tr ; default/crafting.lua (silex)
---
Le briquet à silex se fabrique avec un silex (trouvé en creusant le gravier) et un lingot d'acier. Clic gauche avec sur un bloc qui brûle (bois, feuilles…) pour allumer une flamme au-dessus ; il s'use à chaque utilisation et ne marche pas dans une zone protégée par quelqu'un d'autre. Une flamme sans rien d'inflammable à côté s'éteint au bout d'une minute environ. Le feu brûle les joueurs : n'entre pas dedans.

## Feu permanent et propagation

Allumé sur un bloc de charbon, le feu devient permanent : idéal pour une cheminée. Par défaut, sur un serveur multijoueur, le feu ne se propage pas et ne détruit pas les blocs autour.
