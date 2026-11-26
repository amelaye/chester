---
name: chester-testing
description: Écrire et exécuter les tests de chester — tests simulés (LuaJIT + mock de l'API Luanti, faux Groq piloté), bugs connus (known_bug), test d'intégration dans un vrai serveur headless avec faux Groq. À utiliser pour ajouter un test, reproduire un bug, valider une correction ou rédiger un compte rendu de test.
---

# Tests de chester

## Deux niveaux, jamais confondus
1. **Simulés** (`tests/`, `make test`) : `tests/mock_core.lua` imite l'API (registre, chat, commandes, joueurs,
   mod storage, HTTP asynchrone, `core.after`, globalsteps, mobs_redo). Rapides et déterministes. Ils prouvent la
   logique du mod, **pas** le moteur.
2. **Intégration** (`tests/integration/run.sh`, `make itest`) : vrai serveur Luanti headless, monde jetable dans
   `tests/_tmp/itest/`, faux Groq sur 127.0.0.1:8098. Le mod `tests/integration/chester_itest/` pilote chester par
   ses vrais points d'entrée et journalise `[chester_itest] OK|ÉCHEC|CONNU|CORRIGÉ …`. Seul ce niveau autorise
   « testé dans le moteur ». Citer la sortie dans le compte rendu ; ne jamais inventer un résultat.

## Écrire un test simulé
Fichier `tests/test_<sujet>.lua`, reçoit `T` (`tests/harness.lua`) :
```lua
local T = ...
T.describe("questions", function()
	T.it("répond à une question sur la torche", function()
		local env = T.env()                          -- registre « default » minimal + faux Groq + init.lua chargé
		env:say("alice", "chester comment fabriquer une torche ?")
		env:step(1)                                  -- timers, réponses HTTP, globalsteps (pas de 0,1 s)
		T.ok(env:find_message("Reponse factice."))
		local reqs = T.groq_requests(env)            -- corps JSON décodés des requêtes Groq
		T.contains(T.system_prompt(reqs[#reqs].body), "default:torch")
	end)
end)
```
Options de `T.env{…}` : `settings` (réglages ; défaut : URL + clé de test), `mobs = false`, `http = false`,
`mods = { nom = chemin }`, `setup = { function(env) env:node(…) end }` (registre en plus),
`groq = function(req, body, system, user) return "texte" | { code = 500 } end`, `php = function(req) … end`.
Environnement : `env:node|tool|craftitem(nom, def, recette)`, `env:biome`, `env:say(nom, msg)`,
`env:command(nom, cmd, param)`, `env:join(nom, controles)`, `env:spawn("chester:chester_npc")`, `env:step(s)`,
`env:messages(dest)`, `env:find_message(texte, dest)`, `env:logs_matching(texte, niveau)`, `env.http_requests`,
`env.kicked`, `env.storage`. Assertions : `T.eq`, `T.ok`, `T.contains`, `T.not_contains`.
`os.time()` est piloté par `env:step` (anti-spam testable).

Après `T.env()`, l'API interne `chester.*` est chargée : tester les modules directement (ex.
`chester.context.build(q)`, `chester.registry.describe_item(id)`, `chester.lang.detect(q)`, `chester.text.*`) —
voir `tests/test_search.lua`. Le mock exécute le premier pas du serveur après le chargement (`core.after(0, …)`).
Mesure de bout en bout dans le vrai moteur : `make eval` (skill headless-server).

## Bugs connus
`T.known_bug("Bxx description du comportement CORRECT", fn)` : signalé « connu » tant qu'il échoue ; **fait échouer
la suite dès qu'il passe** → remplacer par `T.it` et cocher Bxx dans `docs/PLAN.md`. Vérifier qu'un known_bug échoue
pour la bonne raison : `CHESTER_TEST_VERBOSE=1 luajit tests/run.lua bugs`. Même principe dans `chester_itest`
(`known_bug(still_buggy, label)`). Numérotation Bxx = celle de `docs/PLAN.md`.

## Couverture attendue
- Chargement : avec/sans mobs, avec/sans HTTP, sans clé API, sans minerland_quests.
- Questions : chat et commande, anti-spam, question vide, question très longue, caractères spéciaux/patterns Lua
  (`%`, `(`, `[`), accents, joueur déconnecté avant la réponse, plusieurs joueurs simultanés.
- Groq : 200, 401, 429, 500, délai dépassé, JSON invalide, `choices` vide, réponse vide, réponse hostile
  (séquences `\27`, sauts de ligne, très longue, « /commande »).
- Langues : question FR → réponse FR, question EN → consigne anglaise dans le prompt, question ambiguë → langue du
  client puis FR ; messages fixes traduits (`locale/chester.en.tr` complet, paramètres `@1` cohérents).
- Recherche tolérante : fautes (« minnerai de fére »), mots courts non corrigés (« or »), franglais, anglais.
- Contexte : pertinence (la recette demandée est présente, pas de bruit), taille bornée, déterminisme.
- Connaissances (après refonte) : chargement des fiches, en-têtes invalides, recherche FR (accents, pluriels,
  mots courts), classement, lore marqué fiction.
- PNJ : coups comptés via do_punch, pas d'expulsion sur faux positif, invulnérabilité sans globalstep.

## Intégration : étendre `chester_itest`
Ajouter une étape `step("nom", function(next_step) … next_step() end)` ; attendre une condition asynchrone avec
`wait_for(cond, délai_s, function(résultat) … end)`. Contrôles côté faux Groq (contexte injecté, clé, JSON) :
bloc Python à la fin de `tests/integration/run.sh`. Les `ERROR[CurlFetch]` du moteur sont ignorés (erreurs HTTP
provoquées exprès) ; toute autre erreur mentionnant chester ou une trace Lua fait échouer le test.
