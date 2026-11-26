# Chester — commandes de développement (détail : docs/TOOLING.md)
VERSION := $(shell sed -n 's/^version = //p' mod.conf)
ifeq ($(VERSION),)
VERSION := dev
endif

.PHONY: help check lint i18n i18n-check knowledge knowledge-check test itest deps server-start server-stop server-restart server-status server-logs ask \
	fake-groq eval dist clean

help:            ## liste des commandes
	@grep -E '^[a-z-]+:.*##' Makefile | sed 's/:.*## /	/'

check: lint i18n-check knowledge-check test ## sans moteur : lint, traductions, fiches à jour, tests simulés

lint:            ## luacheck (ou syntaxe LuaJIT si absent)
	@./tools/lint.sh

i18n:            ## extrait les S("…") et met à jour locale/ (template + entrées manquantes)
	@python3 -I tools/i18n.py

i18n-check:      ## traductions complètes et modèle à jour
	@python3 -I tools/i18n.py --check

knowledge:       ## régénère knowledge/{lore,regles,tutoriels} depuis le wiki (--fetch : tools/build_knowledge.py)
	@python3 -I tools/build_knowledge.py

knowledge-check: ## fiches générées à jour par rapport aux pages du wiki en cache
	@python3 -I tools/build_knowledge.py --check

test:            ## tests simulés (LuaJIT + mock de l'API) ; un seul fichier : luajit tests/run.lua load
	@luajit tests/run.lua

itest:           ## test d'intégration dans un VRAI serveur Luanti headless (faux Groq local)
	@./tests/integration/run.sh

deps:            ## prépare .deps/ (minetest_game, mobs_redo, moteur) — voir tools/fetch_deps.sh
	@./tools/fetch_deps.sh

server-start:    ## démarre le serveur de dev headless (.run/, port 30001, faux Groq)
	@./tools/server.sh start

server-stop:     ## arrête le serveur de dev
	@./tools/server.sh stop

server-restart:  ## redémarre le serveur de dev (recharge le code du mod)
	@./tools/server.sh restart

server-status:   ## état du serveur de dev
	@./tools/server.sh status

server-logs:     ## dernières lignes du journal du serveur de dev
	@./tools/server.sh logs

ask:             ## question au serveur de dev : make ask Q="chester comment faire une torche"
	@./tools/server.sh ask "$(Q)"

eval:            ## mesure la recherche sur tests/questions.txt (serveur de dev démarré, faux Groq)
	@python3 -I tools/eval_questions.py

fake-groq:       ## lance le faux Groq seul au premier plan (port 8099)
	@mkdir -p tests/_tmp
	@python3 -I tools/fake_groq.py --port 8099 --log tests/_tmp/fake_groq.jsonl

dist: check      ## archive du mod seul (sans outils, tests ni docs)
	@./tools/dist.sh $(VERSION)

clean:           ## supprime les fichiers temporaires de test (jamais .run/ ni .deps/)
	@rm -rf dist tests/_tmp
