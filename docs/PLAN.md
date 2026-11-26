# Plan de refonte de Chester

## Objectif
Chester répond aux questions sur le jeu, les mods installés et le lore **à partir de connaissances gérées dans
Luanti** : registre réel du serveur + base de connaissances livrée avec le mod (`knowledge/`), indexée en mémoire.
Plus d'API PHP ni de PostgreSQL. Groq reste le rédacteur des réponses (un seul appel par question).

## Décisions
- 2026-11-26 — Pas de base de données : quelques centaines de Ko de texte, index inversé en mémoire au démarrage
  (recherche en moins d'une milliseconde). Le mod storage reste réservé à l'état (compteurs d'accueil).
- 2026-11-26 — Fiches en Markdown avec en-tête (`mots:`, `mods:`, `source:`) plutôt qu'en tables Lua : écrites et
  enrichies à la main, diffables. Lore, règles et tutoriels générés depuis le wiki ; fiches de mods rédigées.
- 2026-11-26 — Groq conservé (reformulation, liens entre sources) ; si Groq échoue, repli sur le meilleur passage.
- 2026-11-26 — Le registre réel fait foi pour les recettes ; la base de connaissances pour l'usage, le lore, les règles.
- 2026-11-26 — Les réponses de Chester restent **publiques** (`chat_send_all`), y compris « Un instant je
  réfléchis… » ; les messages d'aide, d'accueil et d'anti-spam restent privés. Vérifié par les tests.
- 2026-11-26 — Les coups au PNJ restent **comptabilisés** (avertissements puis expulsion au 10e), mais comptés de
  façon fiable : `do_punch` de mobs_redo (un vrai coup reçu par l'entité), au plus un coup par seconde, compteur
  remis à zéro à la déconnexion. Plus de détection par globalstep sur `ctrl.dig` (B10).
- 2026-11-26 — Chester est **bilingue français / anglais** : il répond dans la langue de la question (détectée
  sur le texte ; à défaut, langue du client du joueur ; à défaut, français). Messages fixes (accueil, aide,
  anti-spam, erreurs) traduits par le moteur (`core.get_translator` + `locale/chester.en.tr`) : chaque client les
  voit dans sa langue. Base de connaissances rédigée en français, `mots:` bilingues ; Groq rédige dans la langue
  demandée.
- 2026-11-26 — Recherche tolérante : normalisation (casse, accents, pluriels, lettres doublées), correction par
  distance d'édition (0 erreur ≤ 3 lettres, 1 erreur 4–7, 2 erreurs ≥ 8, jamais sur un mot connu, score réduit),
  index du registre en anglais + français (traductions des mods) + nom technique découpé, lexique FR↔EN de secours.
- 2026-11-26 — Outillage : tests simulés (mock LuaJIT) + intégration dans un vrai serveur headless avec faux Groq ;
  serveur de dev headless piloté sans client (`tools/server.sh ask`). Moteur de référence : 5.15.1 (production).

## Mesure (`make eval`, `tests/questions.txt`)
99 questions inventées comme les joueurs les tapent (fautes, franglais, anglais), identifiants vérifiés dans le
registre du vrai serveur ou l'audit Awards, textes attendus tirés du wiki.

| Date | Code | Contexte pertinent | Requêtes Groq / question | Prompt moyen |
|---|---|---|---|---|
| 2026-11-26 | v15 (faux Groq) | 4/92 (4 %) — recettes FR 4/62, courts/accents 0/4, franglais 0/3, anglais 0/13, lore/règles 0/10 | 2,0 | 5 146 car. |

Réserve : avec le faux Groq, la requête de « détection des mods » du code v15 reçoit toujours « default » ; avec le
vrai Groq, v15 ferait un peu mieux sur portes, lits, rails… (mais reste limité par B03). La nouvelle conception ne
dépend plus de cette requête : la mesure au faux Groq est juste pour elle.
Objectifs fin d'étape 1-2 : recettes (FR, fautes, franglais, anglais) ≥ 90 %, consigne de langue 100 %, 1 requête
par question, prompt < 9 000 caractères. Lore/règles ≥ 80 % une fois les fiches générées.

## Étapes
1. [ ] **Index de connaissances** : `knowledge.lua` (chargement de `knowledge/`, normalisation — minuscules,
   accents retirés, mots vides FR et EN, pluriels simples —, index inversé, BM25 simplifié, découpage par
   paragraphe, correction des fautes par distance d'édition) ; index du registre en anglais + français
   (`core.get_translated_string("fr", …)`) + nom technique découpé ; lexique FR↔EN (ex-`chester_translations.lua`
   nettoyé, complété par `tools/build_lexicon.py` à partir des paires d'un mot des fichiers `.fr.tr`, validées à la
   main) ; `tools/build_knowledge.py` (wiki → `knowledge/{lore,regles,tutoriels}/`) — le lore en cache
   (`lore.txt`, « Un peu d'Histoire ») ne fait que 2,9 Ko et s'arrête en 2020 : récupérer aussi les pages qu'il
   et les pages d'accueil citent (`village:start` Beauvallon, `village:academie`, `village:dragon`,
   `village:mine_publique`, `utilisateurs:amelaye:start`, `moderateurs`) ; tests simulés de la recherche
   (fautes, mots courts, franglais, questions en anglais) ; `tests/questions.txt` (≈ 30 questions réelles, dont
   des fautes et de l'anglais, avec la réponse attendue).
2. [ ] **Un seul appel Groq** : brancher l'index dans le flux, supprimer l'API PHP (B05) et la requête de détection
   des mods (B04) ; contexte borné et déterministe (B03) ; client Groq isolé (`llm.lua`) avec clé obligatoire (B06),
   question tronquée (B07), sortie nettoyée et tronquée (B08, B09), repli sans Groq.
2b. [ ] **Bilingue** : détection de la langue de la question (mots outils FR/EN ; égalité → `lang_code` de
   `core.get_player_information` ; sinon FR) ; consigne de langue explicite dans le prompt ; refus hors sujet dans
   les deux langues ; contexte avec noms FR et EN quand ils existent ; quêtes dans la langue de la question
   (traductions de `minerland_quests`) ; tous les messages fixes via `S()` + `locale/chester.en.tr` (+ template) ;
   repli sans Groq pour une question anglaise : paragraphe français précédé d'une phrase d'excuse en anglais.
   Faux Groq : réponse en anglais quand le prompt demande l'anglais (testable sans clé).
3. [ ] **Fiches des mods prioritaires** (15–20, voir skill `knowledge-base`), puis le reste.
4. [ ] **Quêtes** : contexte tiré de `minerland_quests` s'il est présent (`optional_depends`).
5. [ ] **PNJ** : `do_punch` + armor_groups, plus aucun globalstep (B10, B11) ; `optional_depends = mobs` (B12).
6. [ ] **Nettoyage** : découpage en modules (`CLAUDE.md` §4), `core.*`, `settingtypes.txt`, README réécrit,
   `chester_translations.lua` réduit ou supprimé (B13), `/chester list` généré depuis la base (B16).

## Bugs connus
Numéros utilisés par `tests/test_bugs.lua` (simulé) et `tests/integration/chester_itest` (moteur réel).
Cocher quand le test correspondant est passé de `known_bug` à `it`.

| | Bug | Où | Test |
|---|---|---|---|
| [ ] B01 | Les mots de moins de 5 lettres sont ignorés : « fer », « or », « bois » ne sont jamais traduits ni cherchés alors que le dictionnaire les contient. | `chester_materials_context.lua:235` | simulé |
| [ ] B02 | `[%w_]+` ne reconnaît pas les lettres accentuées : « épée » devient « p », « e »… ; recherche FR cassée. | `chester_materials_context.lua:234` | simulé |
| [ ] B03 | `get_nodes_by_mod` prend les 40 premiers objets dans l'ordre de `pairs()` (non déterministe) : contexte bruité, l'objet demandé manque souvent (vu en jeu : torche absente, coffres et coraux présents). | `chester_materials_context.lua:39-87` | simulé + intégration |
| [ ] B04 | Deux appels Groq par question (détection des mods puis réponse) : latence et coût doublés ; si le modèle répond en phrase, chaque mot est pris pour un nom de mod. | `init.lua:189-249` | simulé |
| [ ] B05 | Repli sur l'API PHP `http://localhost/chester_api.php` (absente en local, URL différente du README) ; en cas d'erreur Groq le joueur reçoit « problème de mémoire ». | `init.lua:11, 151-185` | simulé |
| [ ] B06 | Sans clé API, Chester appelle quand même Groq (« Bearer » vide → 401) au lieu de se désactiver avec un message clair au démarrage. | `init.lua:16, 128-133` | simulé |
| [ ] B07 | Question non bornée : 5 000 caractères partent tels quels au modèle (coût, injection de prompt). | `init.lua:325, 196` | simulé |
| [ ] B08 | Réponse du modèle publiée sans nettoyage : séquences de couleur (faux message « [Serveur] »), sauts de ligne. | `init.lua:141` | simulé + intégration |
| [ ] B09 | Réponse non tronquée (seul `max_tokens` borne, et peut être ignoré). | `init.lua:141` | simulé |
| [ ] B10 | Comptage des coups par globalstep sur `ctrl.dig` à 2 blocs du regard : un joueur qui creuse près de Chester est compté, puis **expulsé** au 10e « coup » ; compteur jamais remis à zéro hors expulsion. Correction : compter dans `do_punch` (voir Décisions). | `init.lua:405-441` | simulé (2 tests) |
| [ ] B11 | Deux globalsteps à chaque pas serveur : parcours de tous les joueurs (+ `get_objects_inside_radius`) et de **toutes** les entités du serveur pour remettre les PV à 100. | `init.lua:405-450` | simulé |
| [ ] B12 | `mod.conf` : `depends = default, mobs` alors que le code traite mobs comme facultatif. | `mod.conf` | simulé |
| [ ] B13 | Dictionnaire : entrées écrasées plus bas (`train`, `voiture`, `avion`). | `chester_translations.lua:129-135, 249-252` | luacheck |
| [ ] B14 | Recette : seule la 1re recette est prise, sans forme ni quantités, groupes bruts (`group:stick`) ; ex. bloc d'or présenté comme « dalle + dalle ». | `chester_materials_context.lua:25-36` | vu en jeu |
| [ ] B15 | `JSON + gsub("}$", …)` pour ajouter `max_tokens` : fragile ; mettre `max_tokens` dans la table. | `init.lua:122, 198` | — |
| [ ] B16 | `/chester list` codé en dur et obsolète (5 mods de l'époque PostgreSQL). | `init.lua:262-272` | — |
| [ ] B17 | README obsolète (v12, PostgreSQL, PHP) et conseille `secure.trusted_mods = chester` (inutile et dangereux). | `README.md` | — |
| [ ] B19 | Monolingue : le prompt impose « Tu reponds TOUJOURS en francais » ; une question en anglais reçoit une réponse en français ; messages fixes en dur, sans `S()` ni `locale/`. | `init.lua:19-20` | simulé |
| [ ] B18 | Divers : `CHESTER_SPAWN` inutilisé, `last_response` jamais nettoyé (`on_leaveplayer`), `textures/chester_npc.png.old` livré, `minetest.*` au lieu de `core.*`. | `init.lua:6-8` | luacheck |
