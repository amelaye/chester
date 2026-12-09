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
- 2026-11-26 — Index du registre construit au premier pas du serveur (`core.after(0)`) et non dans
  `register_on_mods_loaded` : les traductions n'y sont pas encore chargées et le moteur met en cache une langue
  demandée trop tôt (découvert par `make itest` : noms français et `chester.en.tr` perdus).
- 2026-12-06 — Langue du client : `lang.client()` (guide et égalité de détection). Le moteur n'a pas de traduction
  anglaise, donc un client anglais envoie un `lang_code` **vide** (ou `LANG_CODE`), jamais `en` : vide = anglais.
  Avant, le guide s'affichait en français pour les anglophones (les messages traduits par le client, eux, étaient bons).
  `lang.for_client()` : français pour un client français (ou joueur inconnu), anglais pour tous les autres
  (allemand, espagnol…) — guide, et réponse quand la question ne trahit pas sa langue.
- 2026-11-26 — Limite globale de questions (30/min par défaut, `chester_max_questions_per_minute`) pour protéger le
  quota Groq ; une seule requête en vol par joueur.
- 2026-11-29 — Fiches de synthèse : champ `poids:` (0,5 à 2) qui multiplie le score des paragraphes d'une fiche ;
  « Les règles en bref » (poids 1,4) passe devant les longues pages du wiki pour « c quoi les règles ».
- 2026-11-29 — Verbes à particule anglais faits de deux mots vides regroupés à la lecture (« get on » → board,
  « get off » → alight) : sinon « how do I get on a train » se réduit à « train ».
- 2026-11-29 — Seuil relatif du registre 0,45 → 0,40 (le seau vide à 0,42 du seau d'eau) : 316/316, prompt +12 car.
- 2026-11-29 — Question de précision : en cas d'ambiguïté réelle (un même nom pour des choses différentes dans
  plusieurs mods : améthyste des géodes, des anneaux, des cavernes), le modèle demande lequel ; Chester garde la
  question 3 min par joueur, et la réponse suivante (« celui des géodes ») relance la recherche sur départ +
  précision, avec l'échange précédent transmis au modèle. Une seule précision par question (pas de boucle), un seul
  appel Groq par message. Contexte : rubrique « AUSSI DANS D'AUTRES FICHES » (une phrase par fiche, 3 au plus, questions
  de 1 ou 2 mots seulement) pour que le modèle voie l'ambiguïté. Le modèle juge : « porte » (même sujet) -> réponse
  directe.
- 2026-11-29 — Chester est installé avant Awards et minerland_quests : aucune fiche ne parle de quête.
- 2026-11-29 — Mods sans source dans l'audit : sources publiques ContentDB (docs/mod_sources.txt,
  tools/fetch_mod_sources.py, .cache/mods_src/) — dernière version publiée, peut différer un peu du serveur.
  Introuvables : DCM, billboard, clubbing, fireworkz, gemalde, industrial_signs, pvp_areas ; locaux : minekart,
  beowulf, radar_atc, moredecorations. `unified_inventory` : fourni par techage_modpack (administratrice, 2026-11-29).
- 2026-11-29 — Mods cachés (`chester_hidden_mods`, défaut friandises,paleocave) : surprises du serveur décrites
  dans un livre à part ; leurs objets, recettes et ingrédients n'entrent jamais dans le contexte.
- 2026-11-29 — Pas de fiche pour les bibliothèques, mods techniques et d'administration (biome_lib, modlib, futil,
  worldedit, xban2, monitoring, minerland_fix_*…) : un joueur débutant n'a pas à les connaître (administratrice).
- 2026-11-29 — Langue : les identifiants « mod:objet » sont ignorés par la détection (« c quoi default:stone_with_iron »
  était vu comme anglais).
- 2026-11-29 — Performance : empreinte de lettres avant la distance d'édition, id de document pour le tri, résultats
  faibles écartés avant le tri, bonus du registre mis en cache : ~4 ms par question (20 ms avant) sur 5 000 objets.
- 2026-11-29 — Lieux : fiches générées depuis la rubrique « Constructions à thèmes » de la barre latérale du wiki
  (Beauvallon, Mini-Toulouse, Nouvelle Rome, San Andrayas, Sakura Country, Tatawine) et les sous-pages de chaque lieu
  (bâtiments de Beauvallon…), catégorie knowledge/lieux/ (pas fiction). Les pages village:* quittent le lore.
  Générateur : « : » sans suite (image, fin de section) remplacé par un point ; images retirées des lignes de tableau.
- 2026-11-29 — Joueurs : fiches générées depuis le wiki (liste utilisateurs:start, page de chaque joueur et sous-pages
  de ses constructions), catégorie knowledge/joueurs/. Décision de l'administratrice : profil + description, joueurs
  bannis exclus, pages vides (image seule) ou inexistantes ignorées. Prompt : on peut parler des joueurs d'après les
  fiches, avec bienveillance, sans rien ajouter ; le refus vise les « personnes réelles hors du serveur ».
- 2026-11-29 — Identifiant exact « mod:objet » tapé par le joueur et présent dans le registre (alias compris, même
  caché de l'inventaire créatif) : placé en tête des objets, quel que soit le score ; identifiant inconnu : ignoré.
- 2026-11-29 — Fiche complète : quand les mots-clés de la fiche en tête couvrent tous les mots de la question (un
  manquant toléré dès 3 mots), les fiches qui n'en couvrent qu'une partie perdent leur bonus de fiche et doivent
  atteindre 60 % du meilleur score ; la fiche en tête fournit 4 paragraphes. Bonus de fiche des paragraphes porté de
  0,5 à 1,0. (« profondeur des dimants » ramenait le Nautilus et la mine publique ; un critère par écart de score
  écartait à tort l'agriculture ou l'établi X-Decor.)
- 2026-12-05 — Retours du premier essai réel : (1) Chester suit la conversation : deux derniers échanges du joueur
  transmis au modèle (3 min), message court (≤ 2 mots porteurs de sens) cherché avec la question précédente ;
  (2) « comment on commence » partait sur Techage : `text.normalize` retire le « r » des infinitifs en -er des mots
  de 6 lettres et plus (« commencer » = « commence » = « commencé »), mots-clés débutant ajoutés aux tutoriels.
- 2026-12-05 — Groq : premier essai réel de la v16 par l'administratrice, chaque question échoue (code 400) avec
  `chester_groq_model = groq/compound-mini`, modèle retiré par Groq le 21/09/2026 (llama-3.3-70b-versatile, l'ancien
  défaut, l'est depuis le 16/08/2026). Défaut : `openai/gpt-oss-120b` (remplaçant recommandé par Groq) ; corps de la
  requête : budget en entier (`core.write_json` écrivait `300.0`) sous `max_completion_tokens` (`max_tokens` est
  déprécié) ; gpt-oss : `reasoning_effort` « low » et 500 tokens réservés à la réflexion ; la raison d'un refus
  donnée par Groq est journalisée. Le faux Groq refuse désormais un budget non entier et un `reasoning_effort` non
  pris en charge.
- 2026-12-05 — Guide de Chester (demande de l'administratrice) : plus d'objet donné par le PNJ ; le guide s'ouvre
  **seulement** par un bouton d'Unified Inventory (comme le livre d'animalworld) — ni commande, ni clic sur Chester
  (refusés) — sur une couverture générée (tools/make_textures.py : buste de Chester tiré de son skin, médaillon
  lauré, sans couronne, titre en lettres pixel, version anglaise pour les clients anglais) ; l'icône du guide (livre
  au visage de Chester) ramène à la couverture. L'objet `chester:guide` n'a jamais été livré : retiré sans alias.
- 2026-12-05 — Joueurs (tools/build_knowledge.py) : fiche « Les bâtisseurs de Minerland » tirée de
  utilisateurs:start (repères du wiki : astérisque = plus actifs, gras = remarquables, italique = juste une maison ;
  joueurs sans page compris) ; sous-pages suivies jusqu'au bout, y compris celles en `:start` (Hôtel-Resort Banoï) ;
  pages faites de photos : leurs intertitres deviennent « Constructions présentées en photo » (Onyx, Ted, Naj…) ;
  page d'Amelaye rangée en joueurs (plus en lore) avec le fait confirmé en tête (`CONFIRMED`).
  63 → 85 fiches de joueurs.
- 2026-11-26 — Outillage : tests simulés (mock LuaJIT) + intégration dans un vrai serveur headless avec faux Groq ;
  serveur de dev headless piloté sans client (`tools/server.sh ask`). Moteur de référence : 5.15.1 (production).
- 2026-12-06 — Identité du joueur : le contexte commence par « QUI TE PARLE : le joueur « pseudo » » et le premier
  paragraphe de sa fiche Joueur (ou « aucun titre ni rôle connu »). Le prompt demande de recadrer par une question
  courte un joueur qui s'invente un titre ou un fait (« je suis le roi » → « Tu n'es pas plutôt Ministre de
  l'Aviation ? ») ; pas de roi à Minerland, seule Amelaye a un titre royal, à la fois Reine et Princesse
  (administratrice). Joueurs souvent
  mineurs : aucune allusion romantique ou sexuelle, jamais d'invitation à partager un lit ou une chambre (vu avec
  Luffy0805 : « profite du grand lit royal »).
- 2026-12-06 — Constructions des joueurs : les sous-pages utilisateurs:<joueur>:<page> du wiki sont des bâtiments,
  pas des joueurs. Elles passent de knowledge/joueurs/ à knowledge/constructions/ (étiquette « Construction »,
  onglet « Bâtiments » du Guide, sans les mots-clés joueur/player/qui/who) ; la fiche du joueur garde un court
  résumé de chaque bâtiment. Comme les joueurs, elles restent hors de la liste « AUSSI DANS D'AUTRES FICHES ».
- 2026-12-09 — Profondeurs et biomes : Chester inventait des altitudes (grès rouge de darkage « entre -2000 et
  -3000 », vrai : -200 à 500). Le registre réel fait foi : `core.registered_ores` donne, pour chaque bloc généré
  (et pour ce qu'il donne quand on le mine), forme, plage Y (±31000 = « sans limite », tranches contiguës
  fusionnées), roche remplacée et biomes imposés ; `core.registered_biomes` donne altitudes, sol et roche des
  biomes, cités seulement si la question parle de lieu (biome, couche, profondeur…) ou contient une altitude (le
  biome qui la contient passe devant). Les anciens noms (alias, ex. ors_cobble → brique) sont cherchables et cités.
  Les couches générées par `on_generated` (darkage : ardoise, schiste, marbre…) n'apparaissent pas dans le
  registre : leurs profondeurs sont dans la fiche. Prompt : ne jamais inventer d'altitude, Y négatif = sous terre.

## Mesure (`make eval`, `tests/questions.txt`)
99 questions inventées comme les joueurs les tapent (fautes, franglais, anglais), identifiants vérifiés dans le
registre du vrai serveur ou l'audit Awards, textes attendus tirés du wiki.

| Date | Code | Contexte pertinent | Requêtes Groq / question | Prompt moyen |
|---|---|---|---|---|
| 2026-11-26 | v15 (faux Groq) | 4/92 (4 %) — recettes FR 4/62, courts/accents 0/4, franglais 0/3, anglais 0/13, lore/règles 0/10 | 2,0 | 5 146 car. |
| 2026-11-26 | v16 (faux Groq, + bbq, canned_food, hangglider, airutils, supercub) | **96/99 (97 %)** — recettes FR 61/62, courts/accents 4/4, franglais 3/3, anglais 13/13, mods du serveur 7/7, lore/règles 8/10 ; langue 99/99 | 1,0 | 2 594 car. |

| 2026-11-27 | v16 + 58 fiches de mods (255 questions) | **249/255 (98 %)** — questions d'origine 96/99 (inchangé), fiches de mods 153/156 ; langue 255/255 | 1,0 | 3 631 car. |
| 2026-11-27 | v16 + 87 fiches de mods dont jeu de base (316 questions) | **311/316 (98 %)** — jeu de base 61/61 ; langue 316/316 | 1,0 | 3 579 car. |
| 2026-11-29 | v16 + règles en bref, `poids:`, « get on », seuil registre 0,40 | **316/316 (100 %)** ; langue 316/316 | 1,0 | 3 602 car. |
| 2026-11-29 | + fiches metrosigns, farebox, tsm_railcorridors (325 questions) | **325/325 (100 %)** ; langue 325/325 | 1,0 | 3 611 car. |
| 2026-12-06 | + identité du joueur, catégorie constructions/ (444 questions) | **444/444 (100 %)** ; langue 444/444 | 1,0 | 4 840 car. |

Échecs restants : aucun au 2026-11-29 (les 5 derniers — seau vide, règles FR/EN, monter dans un train, virement
d'argent — corrigés par les décisions du 2026-11-29).

Réserve : avec le faux Groq, la requête de « détection des mods » du code v15 reçoit toujours « default » ; avec le
vrai Groq, v15 ferait un peu mieux sur portes, lits, rails… (mais reste limité par B03). La nouvelle conception ne
dépend plus de cette requête : la mesure au faux Groq est juste pour elle.
Objectifs fin d'étape 1-2 (atteints en v16) : recettes ≥ 90 %, consigne de langue 100 %, 1 requête par question,
prompt < 9 000 caractères, lore/règles ≥ 80 %.

## Étapes
1. [x] **Index de connaissances** — `text.lua` (normalisation, phonétique, distance d'édition, nettoyage),
   `lexicon.lua` (remplace `chester_translations.lua`), `search.lua` (index inversé BM25, requêtes tolérantes),
   `knowledge.lua` (fiches + paragraphes), `registry_context.lua` (objets FR/EN, recettes lisibles, origine des
   minerais) ; `tools/build_knowledge.py` (34 fiches générées depuis 36 pages du wiki, dont 6 pages de lore
   récupérées avec `--fetch`). Reporté : `tools/build_lexicon.py` (le lexique écrit à la main suffit pour l'instant).
2. [x] **Un seul appel Groq** — `context.lua` (contexte borné, déterministe, encadré ; prompt), `llm.lua` (clé
   obligatoire, délai, erreurs, sortie nettoyée), `chat.lua` (anti-spam, requête en vol, limite globale, repli).
2b. [x] **Bilingue** — `lang.lua` (détection texte → langue du client → français), consigne de langue et refus
   dans les deux langues, 27 messages fixes via `S()` + `locale/chester.en.tr`, `tools/i18n.py`, faux Groq anglais.
   Reste : quêtes dans la langue de la question (étape 4, reportée).
3. [x] **Fiches des mods prioritaires** — 58 fiches (2026-11-27, agents knowledge-writer) : trains et transports
   guidés (12), véhicules (13), technologie (10), créatures et monde (11), vie quotidienne et commerce (12) ; 156
   questions de test ajoutées ; puis 29 fiches du jeu de base minetest_game (minerais et profondeurs, outils, four,
   coffres, lit, mort, seau, wagonnets, portes et clés, feu, TNT, /sethome, inventaire et guide de fabrication…),
   61 questions. 2026-11-29 : metrosigns, farebox, tsm_railcorridors (6 questions). Reste : demoiselle et minekart
   (aucune source dans Awards : « non audité » — ajouter leurs sources au manifeste d'audit d'abord) et points à
   confirmer par l'administratrice (section « À confirmer » : réglages de metrosigns et tsm_railcorridors aussi).
4. [ ] **Quêtes** — REPORTÉ (décision du 2026-11-26) : à reprendre quand `minerland_quests` sera installé sur le
   serveur (contexte tiré du mod s'il est présent ; `optional_depends` déjà déclaré).
5. [x] **PNJ** — `npc.lua` : `do_punch`, un coup par seconde, aucun globalstep, compteurs nettoyés à la déconnexion.
6. [x] **Nettoyage** — modules (`CLAUDE.md` §4), `core.*`, `settingtypes.txt`, `mod.conf` (v16.0.0), README réécrit,
   `/chester list` généré depuis la base. Reste : `textures/chester_npc.png.old` (exclu de `make dist`, à supprimer
   si inutile).
7. [ ] **Essai avec le vrai Groq** sur `tests/questions.txt` (qualité des réponses rédigées, à la demande de
   l'utilisatrice : consomme du quota), puis installation en production (skill `release-deploy`).

## Bugs connus
Numéros utilisés par `tests/test_bugs.lua` (simulé) et `tests/integration/chester_itest` (moteur réel).
Cocher quand le test correspondant est passé de `known_bug` à `it`. Les lignes citées sont celles du code v15.

| | Bug | Où | Test |
|---|---|---|---|
| [x] B01 | Les mots de moins de 5 lettres sont ignorés : « fer », « or », « bois » ne sont jamais traduits ni cherchés alors que le dictionnaire les contient. | `chester_materials_context.lua:235` | simulé |
| [x] B02 | `[%w_]+` ne reconnaît pas les lettres accentuées : « épée » devient « p », « e »… ; recherche FR cassée. | `chester_materials_context.lua:234` | simulé |
| [x] B03 | `get_nodes_by_mod` prend les 40 premiers objets dans l'ordre de `pairs()` (non déterministe) : contexte bruité, l'objet demandé manque souvent (vu en jeu : torche absente, coffres et coraux présents). | `chester_materials_context.lua:39-87` | simulé + intégration |
| [x] B04 | Deux appels Groq par question (détection des mods puis réponse) : latence et coût doublés ; si le modèle répond en phrase, chaque mot est pris pour un nom de mod. | `init.lua:189-249` | simulé |
| [x] B05 | Repli sur l'API PHP `http://localhost/chester_api.php` (absente en local, URL différente du README) ; en cas d'erreur Groq le joueur reçoit « problème de mémoire ». | `init.lua:11, 151-185` | simulé |
| [x] B06 | Sans clé API, Chester appelle quand même Groq (« Bearer » vide → 401) au lieu de se désactiver avec un message clair au démarrage. | `init.lua:16, 128-133` | simulé |
| [x] B07 | Question non bornée : 5 000 caractères partent tels quels au modèle (coût, injection de prompt). | `init.lua:325, 196` | simulé |
| [x] B08 | Réponse du modèle publiée sans nettoyage : séquences de couleur (faux message « [Serveur] »), sauts de ligne. | `init.lua:141` | simulé + intégration |
| [x] B09 | Réponse non tronquée (seul `max_tokens` borne, et peut être ignoré). | `init.lua:141` | simulé |
| [x] B10 | Comptage des coups par globalstep sur `ctrl.dig` à 2 blocs du regard : un joueur qui creuse près de Chester est compté, puis **expulsé** au 10e « coup » ; compteur jamais remis à zéro hors expulsion. Correction : compter dans `do_punch` (voir Décisions). | `init.lua:405-441` | simulé (2 tests) |
| [x] B11 | Deux globalsteps à chaque pas serveur : parcours de tous les joueurs (+ `get_objects_inside_radius`) et de **toutes** les entités du serveur pour remettre les PV à 100. | `init.lua:405-450` | simulé |
| [x] B12 | `mod.conf` : `depends = default, mobs` alors que le code traite mobs comme facultatif. | `mod.conf` | simulé |
| [x] B13 | Dictionnaire : entrées écrasées plus bas (`train`, `voiture`, `avion`). | `chester_translations.lua:129-135, 249-252` | supprimé (lexicon.lua) |
| [x] B14 | Recette : seule la 1re recette est prise, sans forme ni quantités, groupes bruts (`group:stick`) ; ex. bloc d'or présenté comme « dalle + dalle ». | `chester_materials_context.lua:25-36` | simulé |
| [x] B15 | `JSON + gsub("}$", …)` pour ajouter `max_tokens` : fragile ; mettre `max_tokens` dans la table. | `init.lua:122, 198` | simulé |
| [x] B16 | `/chester list` codé en dur et obsolète (5 mods de l'époque PostgreSQL). | `init.lua:262-272` | — |
| [x] B17 | README obsolète (v12, PostgreSQL, PHP) et conseille `secure.trusted_mods = chester` (inutile et dangereux). | `README.md` | — |
| [x] B19 | Monolingue : le prompt impose « Tu reponds TOUJOURS en francais » ; une question en anglais reçoit une réponse en français ; messages fixes en dur, sans `S()` ni `locale/`. | `init.lua:19-20` | simulé |
| [~] B18 | Divers (reste : le fichier `.old`) : `CHESTER_SPAWN` inutilisé, `last_response` jamais nettoyé (`on_leaveplayer`), `textures/chester_npc.png.old` livré, `minetest.*` au lieu de `core.*`. | `init.lua:6-8` | luacheck |

## Réglages du serveur confirmés (administratrice)
- 2026-11-27 — Brevet de pilote non obligatoire (roleplay, Luffy0805).
- 2026-11-27 — Pas d'os à la mort : le joueur garde son inventaire.
- 2026-11-27 — Météo (mod weather) désactivée : ni pluie ni neige.
- 2026-12-08 — Wyvernes de la jungle (draconis) désactivées : la fiche le dit, sans les décrire.
- 2026-11-27 — TNT désactivée : elle n'explose pas.
- 2026-11-29 — Privilèges `tp` et `tp_tpc` accordés par défaut aux joueurs (/tpr).
- 2026-12-05 — Privilèges `home` et `fast` aussi accordés par défaut (le wiki dit qu'ils se méritent).
- 2026-12-05 — Faim (satiété) désactivée : la nourriture sert seulement à regagner de la santé.
- 2026-11-29 — Poudre à canon disponible malgré la TNT désactivée (munitions de rangedweapons).
- 2026-11-29 — church et everness : tous les sous-mods activés ; plantlife : sans importance pour Chester.
- 2026-11-29 — Boussole de la mort : l'administratrice ne la connaît pas ; ses os viennent de la terre (bonemeal).
- 2026-11-29 — Carte en mapgen v7 : les profondeurs des minerais de minetest_game (tous mapgens sauf v6) valent.
  Revérifié le 2026-12-08 dans `map_meta.txt` du monde : `mg_name = v7`, `mapgen_limit = 10000`.
- 2026-12-08 — Le sous-sol s'arrête à -5000 (administratrice) : aucun minerai plus bas.
- 2026-12-05 — amelaye est la Reine de Minerland et l'administratrice du serveur (fiche joueurs/utilisateurs_amelaye).
- 2026-12-05 — animalworld : version de l'administratrice (`../animalworld`, branche for-aim) avec
  `animalworld.dangerous_animals = animal` : les animaux dangereux s'apprivoisent (4 repas selon leur régime) ;
  sauvages, ils attaquent toujours les joueurs proches. Livre « Les Animaux de Minerland » (/animaux).

## À confirmer (administratrice) — signalé par les fiches de mods du 2026-11-27
- **Wiki à corriger (contradiction avec les réglages confirmés)** : la page commencer:start dit qu'on réapparaît
  « sans le stuff » et regles:comportement qu'on peut tout perdre, alors que le joueur garde son inventaire. Corriger
  le wiki puis `python3 tools/build_knowledge.py --fetch`.
- **Réglages du jeu de base** (valeurs par défaut écrites) : `creative_mode`, `enable_bed_respawn`,
  `enable_bed_night_skip`, `enable_lavacooling`, `enable_fire` (propagation), génération des donjons.
- **Wiki à corriger** : le portail du Nether s'allume avec un **fragment** de mese (audit, quête), pas un cristal
  (page biomes:nether) ; le panda mange du **bambou** (code), pas du papyrus, et le mod petz cité par la page
  tutoriels:capture n'est pas sur le serveur ; l'œuf de dinosaure éclot après ~100 s près d'une torche (audit), pas
  « directement » (tutoriels:dinosaures). Les fiches suivent l'audit ; les fiches générées reprennent le wiki.
- **Réglages du serveur** (les fiches donnent les valeurs par défaut des mods) : zone protégée autour des rails,
  stations travelnet par réseau, construction sur les rails d'autrui, rayon des blocs de protection, revenu en
  Minegeld, solde de départ des distributeurs, réservoirs des véhicules, durée des anneaux, `only_peaceful_mobs`
  (animaux agressifs), recettes modifiées de techage, combustible du digtron, sous-mods actifs de 3d_armor.
  Ajout 2026-11-29 : `metrosigns_create_all` (tous les styles de ville ou Londres seul) ; profondeur et fréquence
  des galeries de tsm_railcorridors (fiche : valeurs par défaut, sous Y = -30).
- **Mods douteux** : moremachines dépend d'un mod homedecor disparu (se charge-t-il ?) ; locked_travelnet (bloc
  peut-être incassable) ; deux wagons de basic_trains ont une recette impossible ; bbq remplace ce que lâchent les
  herbes (graines d'avoine et de riz probablement introuvables) ; correctifs locaux sans source
  (minerland_fix_techage, _powerg, _silicon, _draconis).
- **Fiches du 2026-11-29 (24 mods audités)** : variante de scaffolding installée (fiche : Infinatum) ; effet de
  minerland_fix_npc et minerland_fix_darkage (non audités) ; `mobs_npc_peaceful_igor` ; food se charge-t-il en 5.15
  (API dépréciée) ? ; altitudes d'other_worlds (5000/6000/7000 par défaut) ; longueur des laisses (8 par défaut) ;
  géodes d'améthyste sous -128 (code) alors que le wiki dit « plus de -5000 ».
- **Fiches ContentDB du 2026-11-29 (36 mods)** : valeurs par défaut citées (toolranks, headlamp, hbdrunk, recharge
  de la chaussette de Noël) ; home_workshop : tous les sous-mods activés (« je crois », administratrice).
- **Roleplay** : la « Ford T » est-elle le Roadster ? (Brevet de pilote : non obligatoire — confirmé le 2026-11-27.)
- **Dépôt Awards** (lecture seule ici) : le commentaire de `quests/fundamentals/ch05_rings.lua` annonce 125 anneaux
  pour le niveau 4, le code en demande 200.
