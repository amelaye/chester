# Outillage de chester

Tout s'exécute depuis la racine du dépôt. Aucun outil n'écrit hors du dépôt ; les dossiers générés sont `.deps/`,
`.run/`, `tests/_tmp/` et `dist/` (tous ignorés par git).

## 1. Configuration Claude Code

| Élément | Rôle |
|---|---|
| `CLAUDE.md` | Référence permanente : contexte, sécurité, architecture cible, conventions, commandes, critères. |
| `.claude/skills/*/SKILL.md` | 6 skills : `luanti-api`, `headless-server`, `chester-testing`, `knowledge-base`, `llm-groq`, `release-deploy`. |
| `.claude/agents/*.md` | 4 sous-agents : `luanti-developer`, `knowledge-writer`, `qa-tester`, `security-reviewer` (chacun précharge ses skills). |
| `.claude/hooks/check_edit.py` | Contrôle après chaque Edit/Write : syntaxe Lua (LuaJIT + luacheck), Python, JSON, shell ; en-tête des fiches `knowledge/` ; frontmatter des agents/skills ; refuse toute écriture dans `.deps/` ou `.run/`. |
| `.claude/settings.json` | Permissions du projet et branchement du hook `check_edit.py` (validés et installés par l'utilisatrice). |

Permissions : autorisé sans demande `make`, `luajit`, `luacheck`, `tools/*`, `make itest`,
`git status/diff/log/show`, lecture de `../Awards` ; confirmation pour `ssh`/`scp`/`rsync`, `git commit/push` et le
vrai Groq ; interdit d'écrire dans `.deps/`, `.run/`, `../Awards`, `rm -rf`, `git reset --hard`, `git clean`.

| Agent | Quand |
|---|---|
| `luanti-developer` | corriger un bug Bxx, réaliser une étape de `docs/PLAN.md` |
| `knowledge-writer` | rédiger / vérifier des fiches `knowledge/` |
| `qa-tester` | après chaque étape, avant livraison ; chasse aux abus |
| `security-reviewer` | avant livraison, après un changement chat / HTTP / prompt / PNJ |

## 2. Commandes (`Makefile`)

| Commande | Effet |
|---|---|
| `make check` | lint + traductions (`i18n-check`) + fiches générées à jour (`knowledge-check`) + tests simulés |
| `make lint` | `tools/lint.sh` : luacheck (`.luacheckrc`) ou, à défaut, syntaxe LuaJIT |
| `make test` | `luajit tests/run.lua` (un fichier : `luajit tests/run.lua bugs`) |
| `make itest` | `tests/integration/run.sh` : vrai serveur headless + faux Groq, monde jetable |
| `make deps` | `tools/fetch_deps.sh` : prépare `.deps/` |
| `make server-start` / `server-stop` / `server-restart` / `server-status` / `server-logs` | serveur de dev |
| `make ask Q="…"` | question au serveur de dev sans client |
| `make i18n` | `tools/i18n.py` : extrait les `S("…")`, met à jour `locale/template.txt` et ajoute les entrées manquantes aux `.tr` |
| `make knowledge` | `tools/build_knowledge.py` : régénère les fiches générées depuis le wiki en cache |
| `make eval` | `tools/eval_questions.py` : mesure la recherche sur `tests/questions.txt` (serveur de dev démarré) |
| `make fake-groq` | faux Groq seul au premier plan |
| `make dist` | `make check` puis `dist/chester-<version>.zip` (mod seul) |
| `make clean` | supprime `dist/` et `tests/_tmp/` |

## 3. Scripts (`tools/`)

| Script | Rôle |
|---|---|
| `fetch_deps.sh` | `.deps/games/minetest` (minetest_game), `.deps/mods/mobs` (mobs_redo), mods en plus, moteur. `CHESTER_DEPS_FROM=../Awards/.audit_src` : copie de sources existantes (sans réseau) ; sinon `git clone --depth 1`. `CHESTER_EXTRA_MODS="ethereal rings"`, `LUANTI_APP=…` (copie du moteur), `CHESTER_DEPS_LINK=1` (liens au lieu de copies). |
| `luanti_bin.sh` | Choisit le moteur : `$LUANTI_BIN`, `.deps/luanti`, `luantiserver` du PATH, `/Applications/luanti.app`. |
| `server.sh` | Serveur de dev headless dans `.run/` : `start`, `stop`, `restart`, `status`, `logs [-f]`, `ask "…"`, `groq [N] [--full]`, `items [motif]`, `reset`. Variables : `CHESTER_GROQ=fake|real`, `CHESTER_PORT`, `CHESTER_LAN`, `CHESTER_PLAYER`, `CHESTER_ASK_TIMEOUT`. |
| `chester_dev/` | Mod de dev (jamais livré, actif seulement si `chester_dev.enabled`) : exécute les messages de `<monde>/chester_inbox.txt` par les vrais callbacks et écrit le chat produit dans `chester_outbox.txt` ; écrit au démarrage `registered_items.txt` (objets réellement enregistrés) ; commande `/chester_find <question>` (`tools/server.sh ask "/chester_find …"`) : scores bruts du registre (sans seuil) et de la base de connaissances, pour comprendre pourquoi un objet n'entre pas dans le contexte. |
| `fake_groq.py` | Faux Groq compatible OpenAI sur 127.0.0.1 : réponses déterministes, journal JSON Lines des requêtes (contexte injecté), mots magiques `FAKE_ERROR_500`, `FAKE_ERROR_429`, `FAKE_TIMEOUT`, `FAKE_INJECTION`, 401 si clé vide. |
| `build_knowledge.py` | Wiki DokuWiki → `knowledge/{lore,regles,tutoriels,joueurs,lieux}/*.md` (liste `PAGES` : catégorie, mots-clés FR+EN, mods liés ; joueurs découverts depuis `utilisateurs:start`, bannis exclus, lieux depuis la rubrique « Constructions à thèmes » de `sidebar`, puis leurs sous-pages). `--fetch` télécharge les pages dans `.cache/wiki/` (ignoré par git), `--check` vérifie que les fiches sont à jour. |
| `fetch_mod_sources.py` | Sources publiques (dernière version ContentDB) des mods du serveur absents de l'audit d'Awards, d'après `docs/mod_sources.txt` → `.cache/mods_src/<dossier>/` + `MANIFEST.txt` ; empreinte sha256 vérifiée, chemins d'archive contrôlés, rien n'est exécuté. `--force`, ou une liste de dossiers. |
| `i18n.py` | Traductions des messages fixes (`S()`), voir `make i18n` ; `--check` dans `make check`. |
| `eval_questions.py` | Pose chaque question de `tests/questions.txt` au serveur de dev (un joueur par question), lit la dernière requête du faux Groq et vérifie que le contexte contient les éléments attendus et la consigne de langue. Score par section, requêtes Groq par question, taille moyenne du prompt ; `--only fr|en`, `--grep`, `-v`, `--json`, `--min-score`. Mesure, pas test bloquant. |
| `kb_search.lua` | `luajit tools/kb_search.lua "question" …` : paragraphes de la base de connaissances retenus pour une question (hors moteur, sans serveur) ; sert à vérifier qu'une fiche est trouvée. |
| `groq_log.py` | Lecture du journal du faux Groq (`tools/server.sh groq`). |
| `lint.sh`, `dist.sh` | Voir `make lint`, `make dist`. |

## 4. Tests

- **Simulés** (`tests/`) : `mock_core.lua` (mock minimal de l'API Luanti), `json.lua`, `harness.lua`
  (describe/it/known_bug, `T.env` = registre minimal + faux Groq + chargement de `init.lua`), `run.lua`.
  - `test_load.lua` : comportement de base à préserver pendant la refonte.
  - `test_bugs.lua` : non-régression des bugs B01–B19 de `docs/PLAN.md` (`T.known_bug` pour un bug encore ouvert).
  - `test_search.lua` : normalisation, fautes, phonétique, bilingue, recettes, base de connaissances, langue.
  - `CHESTER_TEST_VERBOSE=1` affiche pourquoi chaque bug connu échoue encore.
- **Intégration** (`tests/integration/`) : `run.sh` crée `tests/_tmp/itest/` (jeu, chester, `chester_itest`,
  mobs), lance le faux Groq (port 8098) puis le serveur (port 30998), attend la fin (garde-fou 180 s), puis vérifie
  le journal (`[chester_itest] …`, erreurs Lua) et les requêtes reçues par le faux Groq.

## 5. État au 2026-11-26 (v16)

- `.deps/` : copies locales de Luanti 5.15.1 (version de production), minetest_game, mobs_redo, et des mods bbq,
  canned_food, hangglider, xcompat, airutils, supercub, biofuel (pour `make eval`) ; LuaJIT 2.1 et luacheck présents.
- `make check` : lint OK, 27 messages traduits, fiches générées à jour, 63 tests simulés réussis, 0 bug connu ouvert.
- Base de connaissances : 121 fiches (34 générées depuis le wiki, 87 fiches de mods rédigées) — voir `knowledge/`.
- `make itest` (moteur 5.15.1) : OK — traductions chargées, noms français, une requête par question, sortie nettoyée.
- `make eval` (316 questions) : contexte pertinent 311/316 (98 %), langue 316/316, 1 requête par question, prompt
  moyen 3 579 caractères (v15 sur 92 questions : 4 %, 2 requêtes, 5 146 caractères).
