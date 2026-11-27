---
titre: Digilines : messages entre contrôleurs et écrans
mots: digilines, digiline, digilignes, digiligne, digilin, digi line, message, messages, canal, channel, envoyer, send, digiline send, digiline_send, ecran, screen, lcd, digiline lcd, afficher, display, texte, text, tableau d affichage, panneau d affichage, fil digiline, digiline wire, wire, horloge, clock, rtc, real time clock, heure, time, capteur de lumiere, light sensor, lightsensor, coffre digiline, digiline chest, chest, luacontroller, lua controller, controleur lua, programmer, program, code, pierre lumineuse, lightstone, led marquee, lettres qui defilent, scrolling
mods: digilines, mesecons_luacontroller, led_marquee
source: ../Awards/docs/audit/ch19.md ; ../Awards/.audit_src/digilines/ (lcd.lua, rtc.lua, lightsensor.lua, inventory.lua) ; wiki spawn_station ; ../Awards/minerland_quests/quests/technology/ch19_automation.lua
---
Digilines fait circuler des messages (un canal et un contenu) entre le contrôleur Lua de Mesecons et des appareils : écran LCD, horloge (Real Time Clock), capteur de lumière et coffre digiline. Tout se relie par du fil digiline, fait de fibres, de fils isolés de mese et d'un lingot d'or. L'écran LCD demande en plus de l'acier, du verre et des pierres lumineuses vertes de Mesecons. Un écran digiline, c'est le tableau d'affichage de tes machines.

## Afficher un message sur l'écran
Chaque écran a un canal, que l'on règle dans son menu. Relie l'écran au contrôleur Lua avec du fil digiline, puis, dans le programme du contrôleur, envoie le texte sur ce canal avec digiline_send, par exemple digiline_send("ecran", "Bonjour !"). L'ancienne Spawn Station avait ainsi un écran de bienvenue à lettres défilantes, fait avec Digilines et Led Marquee. Pour des boutons, un écran tactile ou une lampe réglable, il y a Digistuff.
