---
titre: Digistuff : boutons, écran tactile et autres appareils digilines
mots: digistuff, digi stuff, digistuf, digistof, digilines, digiline, bouton digiline, digilines button, button, ecran tactile, touchscreen, touch screen, panneau de controle, control panel, panel, lampe reglable, lampe variable, dimmable light, light, buzzer, bip, piezo, beeper, detecteur de joueur, player detector, detector, minuterie, timer, chrono, memoire, memory, ram, sram, eeprom, lecteur de carte, card reader, carte magnetique, magnetic card, gpu, carte graphique, graphics, manette, game controller, controller, digimese, mese, canal, channel, message, luacontroller, lua controller, controleur lua, programmer, program, interface
mods: digistuff, digilines, mesecons_luacontroller
source: ../Awards/docs/audit/ch19.md ; ../Awards/.audit_src/digistuff/ (README.md, docs/button.txt, docs/dimmable-light.txt, docs/detector.md, docs/timer.txt, docs/touchscreen.md, docs/conductors.txt)
---
Digistuff ajoute des appareils pour Digilines (il demande Digilines et Mesecons) : bouton, écran tactile, panneau de contrôle, lampe réglable, buzzer (piezo), détecteur de joueurs, minuterie, mémoire, lecteur de cartes magnétiques, carte graphique (GPU), manette de jeu, et le digimese, un bloc qui conduit les messages digilines dans toutes les directions. La plupart se règlent sur un canal et se commandent depuis un contrôleur Lua.

## Quelques appareils
Le bouton digiline se règle au clic droit (canal et message) : quand on le presse, il envoie ce message ; pour changer ses réglages, il faut le casser et le reposer. La lampe réglable reçoit un nombre de 0 à 14 pour son niveau de lumière. Le détecteur de joueurs envoie chaque seconde la liste des joueurs dans un rayon de 1 à 10 blocs. La minuterie renvoie « done » une fois le temps écoulé (0,5 à 3600 secondes). L'écran tactile, fait avec un contrôleur Lua, un écran LCD et du verre, affiche une interface programmée par le contrôleur.
