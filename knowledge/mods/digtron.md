---
titre: Digtron, la foreuse de tunnels (et ses règles)
mots: digtron, digitron, digetron, digtrone, dig tron, foreuse, foreuse de tunnel, tunnelier, tunnel boring machine, tunnel, tunnels, creuser, dig, digging, miner, mining, machine a creuser, drill, tete de forage, digger head, digger, soft material digger head, materiaux tendres, coeur, core, digtron core, module de controle, control module, controller, controleur automatique, automatic control module, auto controller, constructeur, builder, builder module, stockage, inventory storage, combustible, fuel, fuel storage, charbon, coal, lumiere, light, caisse, crate, axe de rotation, rotation axle, cristal de mese, mese crystal, diamant, diamond, regle, regles, rule, rules, limite, limit, 10x10, monumental, interdit, forbidden, sous sol, underground
mods: digtron
source: ../Awards/docs/audit/ch19.md ; ../Awards/.audit_src/digtron/ (README.md, settingtypes.txt, nodes/) ; wiki regles:construction et regles:trains ; ../Awards/minerland_quests/quests/technology/ch19_automation.lua
---
Digtron permet de construire une foreuse modulaire (un tunnelier) : des blocs reliés face contre face au module de contrôle. Les têtes de forage creusent devant elles, les constructeurs posent un bloc choisi, le module de stockage reçoit ce qui est creusé, le module de combustible nourrit la machine, et une lumière éclaire le chantier. Un clic droit sur le module de contrôle fait creuser la foreuse et avancer d'un bloc ; le contrôleur automatique répète les cycles tout seul. On peut rester sur sa foreuse pendant qu'elle avance.

## Fabrication et précautions
Tout part du cœur de Digtron (Digtron Core : quatre lingots d'acier et un fragment de mese). Le module de contrôle demande quatre cristaux de mese et un cœur, la tête de forage quatre diamants ; une tête moins chère, en acier, existe pour les matériaux tendres. En principe, la foreuse brûle du combustible (du charbon par exemple) rangé dans son module de combustible. La caisse (crate) range une foreuse assemblée pour la transporter. Attention : les têtes de forage blessent les joueurs qui se trouvent devant.

## Règles du serveur
Digtron sert à creuser des tunnels, pas à ronger les sous-sols : pas de Digtron monumental, la limite est de 10×10 blocs. Ne construis pas avec Digtron, sauf pour les tunnels. Une seule petite foreuse suffit : la Reine veille !
