---
titre: CElevator — Pour de beaux ascenseurs !
mots: celevator, beaux, ascenseurs, elements, recettes, craft, construire, ascenseur, guide, complet, controleur, modes, fonctionnement, avances, integrations, optionnelles, commandes, chat, conseils, problemes, courants, tutoriel, tuto, tutorial, aide, help, elevator, lift
mods: celevator
source: wiki tutoriels:celevator ; reformulé le 2026-12-05
---

Le mod CElevator (Luanti, anciennement Minetest) ajoute des ascenseurs réalistes et entièrement fonctionnels. Un ascenseur peut desservir de 2 à 100 étages, se déplacer à vitesse variable, fonctionner en groupe de cabines et se brancher aux mods d'automatisation. Luffy0805 a réalisé un tutoriel visuel à l'Académie pour t'aider à comprendre l'installation des ascenseurs.

## 1. Les éléments du mod

**Le cœur de l'ascenseur.** Le contrôleur est le cerveau de l'ascenseur (il fait 2 blocs de haut). Le variateur de vitesse (drive) est le moteur électronique, posé à côté du contrôleur. La machine de treuil est le mécanisme physique de la machinerie. Le régulateur de vitesse est la sécurité contre la survitesse. Le dispatcher gère des groupes jusqu'à 16 cabines.

**Les cabines.** Il y en a quatre : la cabine standard (paroi avant vitrée), la cabine dos vitré (avant et arrière en verre), la cabine métal (parois métalliques, aspect industriel) et la cabine métal/verre (métal devant, verre derrière).

**Les portes.** Il y a une porte en verre et une porte en métal (acier), utilisables comme porte de palier ou de cabine.

**Le guidage et le positionnement.** Le rail de guidage est un rail vertical dans la gaine ; le rail avec support a une fixation murale intégrée. Le ruban de positionnement est un ruban vertical qui sert de repère ; le ruban avec aimants a des zones magnétiques pour arrêter la cabine avec précision ; le ruban avec support a une fixation murale.

**Boutons et indicateurs.** Les boutons d'appel de palier existent en trois versions : montée et descente, montée seule, descente seule. Les lanternes directionnelles (montée, descente ou double, et leurs variantes verticales) indiquent la direction. L'indicateur de position (PI) affiche l'étage actuel, et il existe des versions combinées avec une lanterne. La borne de destination (kiosk) permet de saisir son étage, pour le dispatching avancé.

**Sécurités et commutateurs.** L'interrupteur pompiers phase I active le service pompiers phase I. L'interrupteur générique se configure pour divers usages.

**Amortisseurs de fosse.** L'amortisseur élastomère est simple et rebondissant. L'amortisseur hydraulique est à huile et fait 2 blocs de haut.

**Modules d'intégration.** Le module Digilines (entrées/sorties) demande le mod digilines. Les modules Mesecons (entrée et sortie) demandent le mod mesecons. La surveillance se fait avec le mod laptop.

## 2. Les recettes

Les ingrédients exacts varient selon le jeu de base installé. Sans le mod basic_materials, certaines pièces (engrenage, barre d'acier, plastique…) sont remplacées par des équivalents plus simples (bloc d'or, bloc d'étain…). Voici les ingrédients principaux, avec les noms génériques.

- Contrôleur : barres d'acier, deux circuits intégrés et un lingot d'acier.

- Variateur de vitesse : silicium, deux barres d'acier et un circuit intégré.
- Machine de treuil : un engrenage d'acier, du fil de cuivre, des barres d'acier, un moteur et des lingots d'acier.

- Dispatcher : sept barres d'acier et deux circuits intégrés.
- Régulateur de vitesse : barres d'acier, un engrenage d'acier et un bouton.

- Cabine standard : des lingots d'acier, un bouton, une porte en verre et un interrupteur.
- Cabine dos vitré : comme la cabine standard, en remplaçant le dernier lingot de la deuxième rangée par du verre.

- Cabine métal : une cabine standard entourée de quatre barres d'acier.
- Porte en verre : des barres d'acier et deux verres. Porte en métal : des barres d'acier et deux bandes d'acier.

- Rail de guidage (10 pièces) : six bandes d'acier et trois lingots d'acier. Rail avec support : un rail et une bande d'acier, sans forme imposée.
- Ruban de positionnement (15 pièces) : sept bandes d'acier. Ruban avec aimants : un ruban, du minerai de fer et une feuille de plastique. Ruban avec support : un ruban et une bande d'acier.

- Boutons d'appel et lanternes : des bandes d'acier, de la lightstone extra, de la lightstone bleue pour les boutons, verte pour la montée, rouge pour la descente, et des boutons pour les boutons d'appel. Les variantes verticales des lanternes s'obtiennent en les combinant, sans forme imposée, avec la lanterne horizontale correspondante (et inversement).
- Indicateur de position : des bandes d'acier, de la lightstone extra, de la lightstone rouge et un écran LCD. La version PI + lanterne combine, sans forme imposée, la lanterne et le PI.

- Amortisseur élastomère : deux feuilles de plastique, une teinture noire et des lingots d'acier. Amortisseur hydraulique : une barre d'acier, un seau vide et des lingots d'acier.
- Interrupteur pompiers phase I : des bandes d'acier, de la lightstone rouge et extra, un interrupteur et une teinture rouge. Interrupteur générique : des bandes d'acier, un interrupteur et une teinture noire.

- Borne de destination : des bandes d'acier, un circuit intégré, de la lightstone blanche et trois verres.
- Module Digilines : un circuit intégré, une bande d'acier et deux fils digilines. Modules Mesecons : un circuit intégré, deux bandes d'acier et un fil mesecons.

## 3. Construire un ascenseur étape par étape

**Étape 1 : la gaine.** Creuse un puits vertical d'au moins 3×3 blocs de large. Sa hauteur doit couvrir tous les étages à desservir, plus la fosse en bas (au moins 2 blocs sous le premier palier) et la salle des machines en haut.

**Étape 2 : les amortisseurs.** Au fond de la gaine, pose un ou deux amortisseurs (élastomère ou hydraulique). L'amortisseur hydraulique fait 2 blocs de haut : vérifie la place disponible.

**Étape 3 : les rails.** Pose les rails de guidage en colonne verticale, un par bloc de hauteur. Tous les quelques blocs, utilise la variante avec support pour fixer les rails au mur.

**Étape 4 : le ruban de positionnement.** À côté des rails, pose le ruban sur toute la hauteur de la gaine. Aux niveaux des paliers d'arrêt, remplace le ruban par le ruban avec aimants : c'est lui qui indique au système à quel étage s'arrêter précisément.

**Étape 5 : les portes de palier.** À chaque étage, installe une porte de palier (en verre ou en métal) dans le mur de la gaine. Les portes s'ouvrent automatiquement quand la cabine arrive.

**Étape 6 : les boutons d'appel.** À côté de chaque porte de palier, pose le bon bouton. Pour un palier intermédiaire, le bouton double montée et descente. Pour le dernier palier du bas, le bouton montée seule. Pour le dernier palier du haut, le bouton descente seule.

**Étape 7 : la cabine.** Place la cabine dans la gaine, face aux rails et au ruban.

**Étape 8 : le contrôleur.** Dans la salle des machines (en général en haut de la gaine), pose le contrôleur. Il fait 2 blocs de haut : vérifie l'espace. Il doit être orienté face à la gaine. Pour le retirer, maintiens la touche Sneak (Maj) en cassant le bloc, sinon la destruction est bloquée : cela évite les suppressions accidentelles.

**Étape 9 : le variateur.** Pose le variateur à côté du contrôleur, un peu en hauteur (au niveau du bloc supérieur du contrôleur, sur le côté). Le contrôleur détecte tout seul le variateur placé à côté, à 90°.

**Étape 10 : la configuration.** Frappe le contrôleur (clic gauche) pour ouvrir son panneau, et refrappe-le pour le refermer. Tu peux y nommer les étages, régler la vitesse (jusqu'à 20 m/s, mais au-delà de 7,5 m/s c'est déconseillé en multijoueur), configurer les niveaux de sécurité d'accès, régler les temporisateurs de portes (dwell, nudging) et activer les modes spéciaux (service indépendant, pompiers, inspection).

**Étape 11 : associer les composants.** Dans l'interface du contrôleur, associe les composants posés dans la gaine : boutons d'appel, lanternes, indicateurs de position. Chaque composant doit être lié à l'identifiant de la cabine correspondante.

## 4. Le contrôleur

Quand le panneau est ouvert (la porte du boîtier est visible), une animation différente s'affiche selon que la cabine bouge ou est à l'arrêt : c'est la LED d'état. L'interface montre l'état général de la cabine (position, vitesse, mode actuel), la configuration des étages (noms, accès), les réglages de vitesse et de portes, et un diagnostic en temps réel.

Il y a plusieurs modes de service :
- Normal : le fonctionnement standard, collectif sélectif.

- Service indépendant : la cabine ne répond qu'aux appels de l'intérieur (un opérateur dédié).
- Service pompiers phase I : la cabine rejoint le palier de rappel et y attend.

- Service pompiers phase II : les pompiers contrôlent la cabine à la main depuis l'intérieur.
- Inspection cabine : déplacement lent depuis le toit de la cabine.

- Inspection salle des machines : déplacement lent depuis le contrôleur.

## 5. Les modes avancés

**Dispatching de groupe.** Le dispatcher gère jusqu'à 16 cabines avec un algorithme basé sur l'heure d'arrivée estimée réelle (ETA). Les boutons d'appel sont partagés entre toutes les cabines du groupe. Pour l'activer, associe un dispatcher aux contrôleurs concernés dans leurs interfaces.

**Dispatching par destination.** La borne de destination permet aux passagers de saisir leur étage avant de monter ; le système leur assigne alors la meilleure cabine. Il faut avoir activé le dispatching de groupe.

**Mode swing.** Une cabine en mode swing alterne entre le service du groupe et le service individuel selon la charge et l'heure. Cela se règle dans l'interface du contrôleur.

**Surveillance mView.** Avec le mod laptop, le logiciel de surveillance à distance mView permet de suivre l'état de toutes les cabines depuis n'importe où dans le monde.

## 6. Les intégrations facultatives

Le module d'entrée Mesecons déclenche des actions sur le contrôleur (appel de cabine, changement de mode) à partir de signaux Mesecons. Le module de sortie Mesecons émet un signal selon les événements de l'ascenseur (arrivée à un étage, ouverture de porte…).

Le module Digilines permet la communication dans les deux sens avec des Luacontrollers par le réseau Digilines, par exemple pour afficher l'étage courant sur un écran externe ou déclencher une action à l'arrivée d'une cabine.

Avec le mod xcompat, les recettes s'adaptent aux ingrédients de n'importe quel jeu de base pris en charge. Avec basic_materials, elles utilisent des composants plus réalistes : barres et bandes d'acier, circuit intégré, moteur, fil de cuivre, feuille de plastique, silicium.

## 7. Les commandes de chat

- /carcall <ID cabine> <numéro d'étage> : envoie un appel depuis l'intérieur de la cabine indiquée.

- /upcall <ID cabine> <numéro d'étage> : envoie un appel de palier pour monter.
- /downcall <ID cabine> <numéro d'étage> : envoie un appel de palier pour descendre.

- /elevstatus <ID cabine> : affiche l'état de la cabine (position, vitesse, mode).

L'ID cabine est un numéro attribué automatiquement à la pose du contrôleur. Tu le vois dans l'interface du contrôleur et dans le texte d'information du bloc.

## 8. Conseils et problèmes courants

**Le contrôleur ne détecte pas le variateur.** Le variateur doit être exactement à côté et un peu en hauteur du contrôleur, à 90° par rapport à sa face avant. Vérifie l'orientation du contrôleur (face avant vers la gaine) et repositionne le variateur si besoin.

**La cabine ne s'arrête pas précisément aux étages.** Vérifie que le ruban avec aimants est posé au niveau exact de chaque palier d'arrêt. Sans aimants, la cabine ne détecte pas la zone de nivellement et s'arrête approximativement.

**Les portes ne s'ouvrent pas.** Vérifie que les portes de palier sont associées à la bonne cabine dans l'interface du contrôleur, et que la cabine est bien alignée verticalement avec la porte.

**Vitesse déconseillée en multijoueur.** Au-delà de 7,5 m/s, la synchronisation entre clients peut causer des problèmes visuels ou de position. Limite la vitesse à 7,5 m/s maximum sur un serveur multijoueur.

**Impossible de retirer le contrôleur.** Maintiens la touche Sneak (Maj) pendant que tu le casses : cette protection évite les suppressions accidentelles.
