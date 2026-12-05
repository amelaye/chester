---
titre: Chair Lift — Télésièges
mots: chair, lift, telesieges, ensemble, elements, recettes, craft, construire, telesiege, etape, poser, cable, acier, alimenter, roue, motrice, utiliser, cabines, conseils, problemes, courants, tutoriel, tuto, tutorial, guide, aide, help, chairlift, remontee, teleski, ski
mods: chair_lift
source: wiki tutoriels:telesieges ; reformulé le 2026-12-05
---

Le mod Chair Lift permet de construire un télésiège qui fonctionne dans Luanti (anciennement Minetest). Les cabines circulent toutes seules le long d'un câble en acier, entraîné par une roue motrice.

## 1. Vue d'ensemble

Un télésiège a trois parties : la station basse, les pylônes intermédiaires et la station haute. La roue motrice est à une station (en général la basse). Les pylônes, avec leurs bras, guident le câble d'un bout à l'autre.

- La roue motrice est le seul élément actif : elle reçoit de l'énergie mécanique par un arbre (shaft) et met le câble en mouvement.

- Les pylônes sont passifs : ils soutiennent et guident le câble.
- Les câbles relient tout le circuit. Une cabine posée sur le câble va automatiquement de la roue motrice vers les extrémités, puis revient.

- Les cabines (les sièges) se posent à la main sur le câble et peuvent transporter un joueur.

## 2. Les éléments du mod

Pour les structures, il y a le corps de pylône (le fût vertical), le bras de pylône (bras horizontal qui guide le câble), le bras de pylône avec arbre (traversé par un arbre mécanique), l'extrémité de bras (une tête avec une petite poulie de guidage) et la roue motrice (la station motrice, qui reçoit l'énergie).

Il y a trois câbles : le câble droit (segment horizontal), le câble vertical (montée ou descente) et le câble horizontal courbé (virage à 90°). Le jeu pose automatiquement la bonne variante selon l'endroit où tu poses : tu fabriques seulement le câble en acier.

Deux pièces intermédiaires servent aux assemblages : la demi-roue et la petite poulie de renvoi. Enfin, le siège est la cabine qu'on pose sur le câble pour transporter un joueur.

## 3. Les recettes

- Câble en acier (donne 2 câbles) : 6 fils d'acier, sur 3 lignes de 2. Chaque fil utilisé rend une bobine vide.

- Corps de pylône (donne 9) : 6 blocs d'acier, sur 3 lignes de 2.
- Bras de pylône (donne 9) : 3 blocs d'acier en colonne.

- Bras de pylône avec arbre : un bras de pylône et un arbre (shaft).
- Demi-roue : 4 lingots de roue disposés en losange, le centre vide.

- Petite poulie : une demi-roue, un lingot de roue, puis une demi-roue, en colonne.
- Extrémité de bras : un bras de pylône en haut au centre ; en dessous, une petite poulie, un arbre et une petite poulie.

- Roue motrice : un bras de pylône en haut au centre ; au milieu, un engrenage d'acier, un arbre et un engrenage d'acier ; en bas au centre, une petite poulie.
- Siège (cabine) : en haut une petite poulie, un lingot de siège, une petite poulie ; au milieu un lingot de siège et un arbre ; en bas un bloc de siège et un verre de siège.

Le détail exact de chaque recette se vérifie en jeu dans le guide d'artisanat.

## 4. Construire pas à pas

**Étape 1 : les pylônes.** Un pylône est une tour de corps de pylône, surmontée d'un bras de pylône, lui-même terminé par une extrémité de bras. La hauteur du fût est libre : adapte-la au terrain. L'extrémité de bras doit être orientée dans l'axe du câble, la tête de la poulie face à la direction où le câble partira.

**Étape 2 : la roue motrice.** Elle remplace l'extrémité de bras à l'une des deux stations (en général la basse) et se pose de la même façon, au sommet d'un pylône ou d'un bâtiment. Elle reçoit l'énergie par l'arrière : prévois l'accès à l'arbre de transmission depuis cette face.

**Étape 3 : tirer le câble.** Prends un câble en acier en main et fais un clic droit sur la roue motrice ou sur une extrémité de bras déjà posée. Le câble se place tout seul dans la bonne direction selon la face où tu cliques : sur le côté, il part en câble droit horizontal ; sur le dessus ou le dessous, en câble vertical (montée ou descente) ; sur la face avant ou arrière, en câble avec virage. Continue de cliquer sur le dernier câble posé pour allonger la ligne jusqu'au pylône suivant, puis jusqu'à son extrémité de bras. À chaque pylône, le câble doit former un circuit fermé ou aboutir sur une extrémité de bras : un câble qui finit dans le vide ne transporte pas bien les cabines.

**Étape 4 : relier le câble à la roue.** Pose le dernier segment en faisant un clic droit directement sur la roue motrice : elle se transforme en version avec câble, ce qui montre que la connexion est faite. Pareil pour une extrémité de bras que le câble atteint : clic droit dessus, et elle devient une extrémité de bras avec câble.

**Étape 5 : alimenter la roue.** La roue a besoin d'énergie mécanique, fournie par le mod power_generators. Relie un arbre de transmission à sa face arrière, branché à un moteur ou un générateur. Elle consomme 25 EU et peut fournir jusqu'à 150 unités d'énergie en sortie. Frappe la roue motrice (clic gauche) pour la démarrer ou l'arrêter.

**Étape 6 : poser les cabines.** Prends un siège en main et fais un clic droit sur un segment de câble. La cabine apparaît suspendue au câble et se met en route dès que la roue tourne.

## 5. Poser le câble en acier

Quand tu cliques sur un câble déjà posé, le résultat dépend de la face : l'avant ou l'arrière prolonge le câble tout droit ; le dessus ou le dessous pose un câble vertical (une pente) ; le côté pose un virage horizontal. Un clic directement sur une roue ou une extrémité de bras connecte le câble à cet élément.

Le câble ne se tourne pas à la main avec la visseuse : son orientation est calculée automatiquement.

Règles importantes : on ne peut pas poser un câble dans le vide, il doit partir d'un élément existant (câble, roue ou bras). La montée se fait avec des câbles verticaux, posés automatiquement quand tu cliques en haut ou en bas d'un câble. Quand tu casses un câble, tu récupères un câble en acier simple, quelle que soit sa variante.

## 6. Alimenter la roue motrice

La roue motrice s'intègre au système d'énergie mécanique de power_generators :

1. Place un moteur ou un générateur à portée.
2. Relie-le à la roue par des arbres. Si besoin, passe par des bras de pylône avec arbre, qui font traverser l'arbre dans la structure du pylône.
3. Ajoute un boîtier de vitesse (gearbox) pour régler la vitesse ou la direction de l'arbre.
4. Graisse les pièces mécaniques avec de l'huile de chanvre si le mod le demande (vérifie avec l'outil d'inspection).
5. Frappe la roue pour la démarrer : un son de fonctionnement confirme qu'elle tourne.

La vitesse des cabines dépend directement du régime de l'arbre en entrée. Si elle est trop faible, les cabines s'arrêtent.

## 7. Utiliser les cabines

Pour monter, approche-toi d'une cabine (en mouvement ou à l'arrêt) et fais un clic droit dessus : ton personnage s'assoit automatiquement. Pour descendre, refais un clic droit sur la cabine depuis l'intérieur.

Pour récupérer une cabine, elle doit être vide et à l'arrêt : frappe-la (clic gauche) pour la reprendre sous forme de siège. Les cabines ne se posent que sur un segment de câble, pas n'importe où dans le monde.

## 8. Conseils et problèmes courants

**La cabine part dans le mauvais sens.** Son sens de départ dépend de la direction du câble sous elle. Récupère-la et repose-la ailleurs sur le câble, ou vérifie que le câble est bien orienté de la roue motrice vers les extrémités de bras.

**La cabine tombe ou s'arrête en route.** La cause probable est un segment de câble manquant, ou une zone du monde pas encore chargée quand la cabine la traverse. Sur un long trajet, attends que la zone soit bien chargée avant de démarrer.

**La roue motrice ne démarre pas.** Vérifie que l'arbre de transmission est bien connecté à la face arrière de la roue, que le moteur tourne et produit de l'énergie, et frappe la roue pour basculer son état (marche ou arrêt). Si les pièces mécaniques le demandent, graisse-les.

**La roue motrice ne réagit pas quand je la frappe.** Vérifie que le câble est bien connecté : la roue doit être dans sa variante avec câble. Si elle est encore sans câble, pose un segment de câble directement dessus par un clic droit.

**Le câble ne se pose pas.** Il faut cliquer sur un élément existant du circuit (câble, roue, extrémité de bras), pas dans le vide, et l'espace de destination doit être libre. Comme le câble ne se tourne pas à la main, essaie de cliquer sur une autre face de l'élément de départ si l'orientation ne convient pas.
