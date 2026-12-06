---
name: knowledge-base
description: Format, sources et règles de rédaction de la base de connaissances de chester (knowledge/ — fiches de mods, lore, règles, tutoriels) et procédure de génération depuis le dépôt Awards (audit des mods, wiki, quêtes). À utiliser pour rédiger, corriger ou vérifier une fiche, ou pour régénérer la base.
---

# Base de connaissances

## Rôle
La base répond à ce que le registre du jeu ne sait pas : **à quoi sert un mod, comment on l'utilise, où trouver
quelque chose, les règles du serveur, le lore**. Les recettes exactes viennent du registre réel (au moment de la
question), pas des fiches. Elle est livrée avec le mod, indexée en mémoire au démarrage, sans base de données.

## Arborescence et format
```
knowledge/
  mods/<nom_mod_conf>.md      une fiche par mod (nom = name de mod.conf)
  lore/<sujet>.md             histoire du Minerland (FICTION)
  regles/<sujet>.md           règles du serveur
  joueurs/<page>.md           joueurs du serveur, avec un court résumé de leurs constructions (bannis exclus)
  constructions/<page>.md     bâtiments des joueurs (sous-pages utilisateurs:<joueur>:<page> du wiki)
  lieux/<page>.md             lieux emblématiques et leurs bâtiments (générées, « Constructions à thèmes »)
  tutoriels/<sujet>.md        tutoriels du wiki
```
```markdown
---
titre: Le Super Cub
mots: avion, voler, pilote, aile, carburant, biofuel, aerodrome
mods: supercub, airutils, biofuel
source: ../Awards/docs/audit/ch13_ch14.md ; wiki tutoriels:start
---
Le Super Cub est un petit avion à deux places. On assemble d'abord les ailes (laine, ficelle, bois)…

## Piloter
…
```
- `mots:` (obligatoire, contrôlé par le hook) : termes qu'un joueur taperait, **en français ET en anglais** (Chester
  est bilingue ; seuls 32 dépôts de mods sur 112 ont une traduction française, donc les noms anglais des objets du
  mod y figurent), sans accents ni majuscules requis (l'index normalise), y compris les fautes courantes. `mods:` : noms `mod.conf` concernés
  (servent à relier la fiche au registre). `source:` : d'où vient chaque information.
- `poids:` (facultatif, 0,5 à 2, défaut 1) : multiplie le score des paragraphes de la fiche. Réservé aux fiches de
  synthèse qui doivent passer devant les pages détaillées pour une question générale (ex. `regles/essentiel.md`,
  poids 1,4). Ne pas s'en servir pour « corriger » une fiche mal trouvée : enrichir plutôt `mots:` et les intertitres.
- Corps : paragraphes courts (≤ 600 caractères) séparés par une ligne vide ; un titre `##` par sous-sujet. Chaque
  paragraphe doit se comprendre seul (l'index découpe par paragraphe et n'en injecte que 3 à 5).
- Longueur : une fiche de mod tient en 1 à 4 paragraphes. Mieux vaut court et juste que complet et approximatif.

## Règles de rédaction
1. **Aucune invention.** Chaque fait est sourcé : `../Awards/docs/MOD_AUDIT.md` et `docs/audit/*.md` (sources
   vérifiées des mods), `../Awards/.wiki_cache/*.txt` (wiki officiel), quêtes `../Awards/minerland_quests/quests/`,
   ou le registre du serveur. Mods absents de l'audit : sources publiques ContentDB listées dans
   `docs/mod_sources.txt`, téléchargées par `python3 tools/fetch_mod_sources.py` dans `.cache/mods_src/<dossier>/`
   (dernière version publiée : citer `source: ContentDB <auteur>/<paquet> <version>` et rester prudent sur les
   détails qui changent d'une version à l'autre). En cas de doute : ne pas l'écrire.
1b. **Jamais de quête** (minerland_quests, awards) dans le texte : Chester est installé avant eux (2026-11-29).
   **Jamais** les mods cachés (`chester_hidden_mods` : friandises, paleocave). Pas de fiche pour les bibliothèques,
   mods techniques ou d'administration (un débutant n'en a pas besoin).
2. Écrit **pour les joueurs**, en français naturel, tutoiement possible, sans jargon de développeur : pas de
   `fichier:ligne`, pas de « callback », pas d'identifiant `mod:item` dans le corps (les noms d'objets en clair :
   « les ailes du Super Cub », « un lingot d'acier »).
3. Pas de commandes d'administration (`/give`, `/grant`…), pas de liens externes, pas de mods absents du serveur
   (`../Awards/docs/audit/server_mods.txt` fait foi ; le wiki `doku.php?id=mods` est obsolète).
4. **Lore = fiction** : garder la mention du wiki (« les personnes citées sont des personnages »). Ne pas en tirer
   d'affirmations sur les vraies personnes.
5. Les mécaniques non fiables d'après l'audit (« I », « à confirmer en jeu ») ne sont pas présentées comme sûres.
6. Les recettes : décrire l'idée (« avec du charbon et un bâton ») seulement si elle est sûre ; le détail exact
   est fourni au modèle par le registre.

## Générer lore, règles et tutoriels
`tools/build_knowledge.py` (`make knowledge` ; `--fetch` pour télécharger les pages dans `.cache/wiki/`, `--check`
pour vérifier) convertit les pages DokuWiki listées dans `PAGES` (catégorie, mots-clés FR+EN, mods liés), prises
dans `.cache/wiki/` puis `../Awards/.wiki_cache/` : retire la syntaxe (`====`, `{{image}}`, `[[lien|texte]]` → texte, `<adm>` → texte,
`**gras**` → texte), découpe par section, déduit `mots:` des titres + mots-clés de `PAGES`, écrit
`knowledge/{lore,regles,tutoriels}/`. Ajouter une page du wiki = une entrée dans `PAGES`.
Les fichiers générés portent `genere: oui` dans l'en-tête : ne pas les éditer à la main, corriger le script ou la
page du wiki. Une fiche sans `genere: oui` dans ces dossiers (ex. `regles/essentiel.md`, résumé des règles) est
rédigée à la main : le script ne la touche pas. Après génération : `make check` (fiches à jour) puis `make eval` (pas de régression).

## Rédiger une fiche de mod (procédure)
1. Vérifier que le mod est sur le serveur (`server_mods.txt`) et son vrai nom (`mod.conf`).
2. Lire sa fiche dans `MOD_AUDIT.md` / `docs/audit/chNN*.md` (rôle, objets, limites) et les pages du wiki liées.
3. Lire les quêtes qui l'utilisent (description, indice) : bon ton et cas d'usage concrets.
4. Écrire la fiche, `source:` rempli. Vérifier les objets cités avec `python3 ../Awards/tools/check_ids.py <id>…`.
5. Tester la recherche : `make server-restart` puis `make ask Q="…"` et `tools/server.sh groq 1` (le bon
   paragraphe est-il injecté ?). Ajouter la question à la liste d'évaluation (`tests/questions.txt`).

## Priorités
Transports (trains advtrains, métro, avions, bateaux, télésièges, celevator), ethereal et biomes, techage, dragons
(draconis), dinosaures (paleotest), anneaux (goops_rings), farming/cuisine, commerce (currency, smartshop, atm),
protection (areas, protector), puis le reste.
