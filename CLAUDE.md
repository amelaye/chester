# CLAUDE.md — Chester (`chester`)

Référence permanente pour l'agent principal et les sous-agents. À lire avant toute modification.

## 1. Le projet

Mod Luanti **`chester`** pour le serveur pacifique et semi-roleplay *Amelaye in Minerland* : un PNJ guide (mobs_redo)
et un chatbot qui répond dans le chat (« chester <question> » ou `/chester <question>`) sur **le jeu, les mods
installés et le lore** du serveur. Les réponses sont rédigées par un modèle (Groq, API compatible OpenAI) à partir
d'un **contexte construit dans Luanti** : registre réel des objets et recettes + base de connaissances livrée avec le mod.

État : le mod fonctionne mais doit être **sérieusement corrigé**. Feuille de route, décisions et bugs connus :
`docs/PLAN.md`. Outillage : `docs/TOOLING.md`.

## 2. Environnement et compatibilité

- Production : **Luanti 5.15.1**, serveur Linux, `/home/minetest/luanti5_15_1/mods/` (non accessible depuis le poste).
  Développement : moteur 5.15.1 de préférence (`.deps/luanti`), sinon `/Applications/luanti.app` (5.18).
- Jeu : minetest_game. Dépendances : `default` ; `mobs` (mobs_redo) pour le PNJ ; `minerland_quests` facultatif.
- Liste réelle des mods du serveur et fiches techniques : dépôt voisin `../Awards` (`docs/MOD_AUDIT.md`,
  `docs/audit/server_mods.txt`), pages du wiki dans `../Awards/.wiki_cache/`. **Lecture seule.**
- Nom de mod = celui de `mod.conf` (`name = …`), pas celui du dossier (ex. dossier `rings` → mod `goops_rings`).
- API : `core.*` pour le nouveau code (`minetest.*` est l'alias historique, encore présent dans l'existant).
- Lua 5.1 / LuaJIT : pas de `goto`, pas d'opérateurs 5.3, `unpack` (pas `table.unpack`).
- HTTP : `core.request_http_api()` **au chargement**, dans le corps principal du mod ; nécessite
  `secure.http_mods = chester`. **Jamais** `secure.trusted_mods` (inutile et dangereux).
- Fichiers du mod : `io.open(core.get_modpath("chester") .. "/…")` est autorisé par la sécurité des mods.

## 3. Règles de sécurité (impératives)

1. Ne jamais modifier un mod tiers, `../Awards`, `.deps/` (dépendances liées) ni `.run/` (serveur de dev généré).
2. Ne jamais toucher aux mondes, sauvegardes ni à l'installation locale de l'utilisatrice.
3. Aucune action sur le serveur de production sans autorisation explicite écrite (ssh/scp/rsync : toujours demander).
4. Aucune commande destructive (`rm -rf` hors dossiers générés du projet, `git reset --hard`, `git clean`).
5. **Clé API** : jamais dans le dépôt, jamais dans un journal, jamais dans un message. Elle vient de
   `chester_groq_api_key` (minetest.conf). Les tests utilisent le faux Groq (`tools/fake_groq.py`).
   Le vrai Groq (`CHESTER_GROQ=real`) consomme du quota : seulement à la demande de l'utilisatrice.
6. Le texte des joueurs est **hostile par défaut** : longueur bornée, jamais interprété comme pattern Lua sans
   échappement, jamais injecté dans une formspec sans `core.formspec_escape`.
7. La sortie du modèle est **hostile par défaut** : retirer séquences d'échappement (`\27…`) et sauts de ligne,
   tronquer, ne jamais l'exécuter ni l'utiliser comme commande, identifiant ou pattern.
8. Pas de privilège accordé. L'expulsion après 10 coups au PNJ est voulue, mais uniquement sur des coups réellement
   reçus par l'entité (`do_punch`), jamais sur une détection approximative (bug B10).
9. Un appel réseau ne bloque jamais le serveur : `http.fetch` asynchrone, délai borné, pas de boucle d'attente.

## 4. Architecture

v16 (étapes et reste à faire : `docs/PLAN.md`) :
```
chester/
  init.lua              -- chargement ordonné, rien d'autre ; index du registre au 1er pas (core.after(0))
  config.lua            -- réglages (core.settings, settingtypes.txt), limites
  text.lua              -- normalisation FR/EN, phonétique, distance d'édition, mots vides, nettoyage entrée/sortie
  lexicon.lua           -- lexique FR<->EN de secours (données)
  search.lua            -- index inversé BM25 + requêtes tolérantes (exact, lexique, fautes, phonétique)
  knowledge.lua         -- fiches knowledge/ : index fiches + paragraphes, recherche
  registry_context.lua  -- objets réels (noms EN/FR, recettes lisibles, origine des minerais)
  lang.lua              -- langue de la question (texte -> langue du client -> français)
  context.lua           -- contexte borné et encadré + prompt système bilingue
  llm.lua               -- client Groq : requête, délai, erreurs, nettoyage de la réponse
  chat.lua              -- chat et /chester, anti-spam, requête en vol, limite globale, accueil, repli
  npc.lua               -- PNJ mobs_redo (do_punch ; aucun globalstep)
  guide.lua             -- Guide de Chester (couverture, recherche, fiches), ouvert par un bouton Unified Inventory
  locale/               -- chester.en.tr (+ template.txt, tools/i18n.py)
  knowledge/{mods,lore,regles,tutoriels,joueurs,constructions,lieux}/*.md   -- base de connaissances (skill knowledge-base)
  quests_context.lua    -- À FAIRE (étape 4) : quêtes de minerland_quests si présent
```
- **Pas de base de données, pas d'API PHP** : la connaissance est livrée avec le mod et indexée en mémoire au démarrage.
- **Un seul appel Groq par question** ; si Groq échoue, réponse de repli avec le meilleur passage trouvé.
- Le registre réel fait foi pour les recettes ; la base de connaissances pour le lore, les règles et l'usage des mods.
- Modules : `local M = {}` … `return M`, chargés par `dofile` depuis `init.lua`. Une seule globale : `chester`
  (API interne exposée pour les tests et `minerland_quests`). Tout le reste en `local`.

## 5. Conventions

- Indentation : tabulations pour le nouveau code (l'existant est en 4 espaces : convertir au fil de la refonte).
- Lignes ≤ 120 colonnes (sauf longues chaînes), `local` partout, fonctions courtes, pas de code mort.
- **Bilingue FR/EN** : Chester répond dans la langue de la question (français par défaut). Ton de Chester dans les
  deux langues : conseiller de la Reine, sérieux et bienveillant, tutoiement / « you » familier.
- Messages fixes (accueil, aide, anti-spam, erreurs) : écrits en français dans le code via
  `local S = core.get_translator("chester")`, traduits dans `locale/chester.en.tr` ; jamais de texte joueur en dur
  sans `S()`.
- Réponses aux questions : **publiques** (`chat_send_all`) ; aide, accueil et anti-spam : privés.
- Conversation : les deux derniers échanges du joueur (oubliés 3 minutes après le dernier) accompagnent sa
  question suivante ; un message court (« amelaye aussi », « ben oui ») est cherché avec la question précédente.
  Ambiguïté : le modèle peut répondre par une question de précision (publique), une seule par question.
  Un seul appel Groq par message.
- Coups au PNJ : comptés via `do_punch` (un par seconde au plus), avertissements puis expulsion au 10e.
- Journaux : `core.log("action"|"warning"|"error", "[chester] …")`. Ne jamais journaliser la clé API.
- Réglages : préfixe `chester_` (ex. `chester_groq_model`), documentés dans `settingtypes.txt`.

## 6. Base de connaissances (détail : skill `knowledge-base`)

- Une fiche = un fichier Markdown court, en-tête `mots:` / `mods:` / `source:`, texte pour joueurs, en français.
  `mots:` est **bilingue** (termes français ET anglais, y compris les noms anglais des objets du mod) : c'est le
  pont pour les questions en anglais et pour les mods non traduits.
- Aucune information inventée : chaque fait vient de `../Awards` (audit, wiki, quêtes) ou du registre du jeu.
  Pas d'identifiant technique `mod:item` dans le texte destiné au joueur (ils vont dans `mods:`).
- Lore : c'est de la **fiction** ; les personnages ne sont pas les vraies personnes. Le dire si on le demande.
- Lore, règles, tutoriels, lieux, joueurs (bannis exclus) et leurs constructions sont **générés** depuis le wiki (`tools/build_knowledge.py`) ;
  les fiches de mods sont **rédigées** puis maintenues à la main.

## 7. Commandes

```sh
make check          # lint, traductions, fiches à jour, tests simulés — à lancer après chaque modification
make test           # tests simulés seuls ; un fichier : luajit tests/run.lua load
make itest          # test d'intégration dans un VRAI serveur headless (faux Groq), ~20 s
make deps           # prépare .deps/ (CHESTER_DEPS_FROM=../Awards/.audit_src pour éviter le réseau)
make server-start   # serveur de dev headless (.run/, 127.0.0.1:30001) ; server-stop / server-restart
make ask Q="comment faire une torche ?"     # question sans client, réponse affichée
tools/server.sh groq 2      # contexte réellement envoyé au modèle (2 dernières requêtes)
tools/server.sh logs -f     # journal du serveur de dev
make eval           # mesure la recherche sur tests/questions.txt (serveur de dev démarré)
make i18n           # après ajout/modification d'un S("…") : met à jour locale/ (puis traduire)
make knowledge      # régénère les fiches générées (tools/build_knowledge.py --fetch pour rafraîchir le wiki)
```

## 8. Tests (détail : skill `chester-testing`)

- **Simulés** (`tests/`, LuaJIT + `tests/mock_core.lua`) : logique, rapides. Ils ne prouvent pas le moteur.
- **Intégration** (`tests/integration/run.sh`) : vrai serveur Luanti, monde jetable dans `tests/_tmp/`.
  Seuls ces tests autorisent à écrire « testé dans le moteur ». Ne jamais annoncer un résultat non exécuté.
- **Bugs connus** : `T.known_bug` (simulé) et `known_bug` (intégration) décrivent le comportement correct ; ils
  basculent en échec quand le bug est corrigé → remplacer par un test normal et cocher le bug dans `docs/PLAN.md`.

## 9. Critères de validation d'un changement

- `make check` passe ; pas de nouvel avertissement luacheck dans le code modifié.
- Tout changement de comportement : test simulé ajouté ou mis à jour.
- Tout changement touchant chat, HTTP, PNJ ou chargement : `make itest` passe (sortie citée dans le compte rendu).
- Tout changement du prompt, du contexte, de la recherche ou du lexique : `make eval` ne régresse pas (score cité),
  et `tools/server.sh groq` pour la taille du prompt.
- Décision technique non triviale : une ligne dans `docs/PLAN.md` (section Décisions).

## 10. Livraison

- `make dist` → `dist/chester-<version>.zip` (le mod seul : ni tools/, ni tests/, ni docs/).
- Installation et réglages en production (`secure.http_mods`, clé API) : **par l'administratrice**, jamais par un
  agent. Procédure : skill `release-deploy`.
