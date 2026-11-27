---
titre: Les anneaux magiques (Rings)
mots: anneau, anneaux, anaux, anneaus, bague, bagues, magie, magique, pouvoir, anneau celeste, anneau infernal, anneau abyssal, anneau lumineux, anneau durci, anneau d'activation, anneau aleatoire, gemmes depareillees, gemme, gemmes, rubis, saphir, emeraude, topaze, amethyste, pepite d'argent, pepite d'or, voler, vol, s'envoler, resistance au feu, lave, noyade, respirer sous l'eau, briller, lumiere, poing de fer, mode automatique, recharge, niveau, ring, rings, magic ring, celestial ring, infernal ring, abyssal ring, enlightning ring, enlightening ring, hardening ring, activation ring, random ring, mismatched gems, inferior, superior, supreme, ruby, sapphire, emerald, topaz, amethyst, fly, flying, flight, fire resistance, breath hold, breathe underwater, drowning, shine, shining, iron fist, cooldown, goops
mods: goops_rings, glooptest, 3d_armor, moreores
source: ../Awards/docs/audit/ch01_ch05.md (goops_rings) ; ../Awards/docs/MOD_AUDIT.md (goops_rings) ; ../Awards/minerland_quests/quests/fundamentals/ch05_rings.lua ; ../Awards/.audit_src/rings (README.md, items.lua, activation.lua, effects.lua)
---
Le mod des anneaux ajoute cinq anneaux magiques aux pouvoirs temporaires : l'anneau céleste fait voler, l'anneau infernal protège du feu et de la lave, l'anneau abyssal empêche de se noyer, l'anneau lumineux fait briller l'air autour de toi et l'anneau durci donne le « poing de fer » (l'Anneau d'activation casse alors le bloc que tu frappes). Chaque anneau existe en 4 niveaux : plus le niveau est haut, plus le pouvoir dure longtemps.

## Porter et activer un anneau

Un anneau se porte comme une pièce d'armure : clic droit avec l'anneau en main, ou dépose-le dans l'emplacement d'anneau de l'onglet Armure. Pour réveiller son pouvoir, tiens l'Anneau d'activation et fais un clic gauche ; clic droit pour l'arrêter. Avec les réglages par défaut, le pouvoir dure 15 secondes au niveau 1 (le double à chaque niveau), puis l'anneau se recharge 15 secondes. Accroupi + clic gauche : mode automatique, l'anneau s'active tout seul au besoin si l'Anneau d'activation est dans ton inventaire.

## Fabriquer les anneaux

Les gemmes (rubis, saphirs, émeraudes, topazes, améthystes) se trouvent dans la pierre. Un anneau de niveau 1 demande 5 gemmes du même type, 2 pépites d'argent et 2 pépites d'or : améthyste = céleste, rubis = infernal, saphir = abyssal, topaze = lumineux, émeraude = durci. L'Anneau d'activation : 4 pépites d'or et une gemme de chaque sorte. Cinq gemmes quelconques donnent cinq gemmes dépareillées, pour un anneau aléatoire. Chaque niveau au-dessus demande plusieurs anneaux du niveau précédent.

## Voler avec l'anneau céleste

Porte l'anneau céleste, active-le, puis appuie sur la touche de vol (K par défaut). Le vol n'est prêté que pendant l'effet : il disparaît à la fin du compte à rebours, alors pose-toi avant ! Si tu as déjà le droit de voler en permanence, l'anneau céleste ne s'active pas.
