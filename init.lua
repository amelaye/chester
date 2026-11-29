-- Chester — guide et chatbot du serveur Amelaye in Minerland (architecture : CLAUDE.md §4, plan : docs/PLAN.md).
-- Ce fichier ne fait que charger les modules, dans l'ordre. Seule globale : `chester`.
local modpath = core.get_modpath("chester")

chester = { version = "16.0.0", modpath = modpath }

-- core.request_http_api() n'est utilisable qu'au chargement, depuis le mod lui-même.
local http = core.request_http_api()

local function load(name) return dofile(modpath .. "/" .. name .. ".lua") end

chester.config = load("config")
chester.text = load("text")
chester.lexicon = load("lexicon")
chester.search = load("search")
chester.search.load_lexicon(chester.lexicon)
chester.knowledge = load("knowledge")
chester.registry = load("registry_context")
chester.lang = load("lang")
chester.context = load("context")
chester.llm = load("llm")
chester.llm.init(http)
chester.chat = load("chat")
chester.guide = load("guide")
chester.npc = load("npc")

chester.knowledge.load(modpath .. "/knowledge")
-- Index du registre au PREMIER pas du serveur, pas dans register_on_mods_loaded : les fichiers de traduction ne sont
-- chargés qu'après, et le moteur garde en cache une langue demandée trop tôt (noms français alors perdus pour toute
-- la session — vérifié dans le moteur 5.15.1, voir skill luanti-api).
core.register_on_mods_loaded(function()
	core.after(0, chester.registry.build)
end)

core.log("action", "[chester] v" .. chester.version .. " chargé (Groq : " .. chester.config.groq_model
	.. (chester.llm.available() and "" or ", indisponible : réponses de repli") .. ")")
