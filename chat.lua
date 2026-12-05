-- Points d'entrée : « chester <question> » dans le chat, /chester, accueil des joueurs.
-- Réponses aux questions : publiques. Aide, accueil, anti-spam : privés. Messages fixes traduits par S().
local text, config, lang, context, llm = chester.text, chester.config, chester.lang, chester.context, chester.llm
local S = core.get_translator("chester")

local M = {}

local PREFIX = core.colorize("#A020F0", "[Chester]")
local last_question = {}   -- joueur -> horodatage (s) de la dernière question acceptée
local pending = {}         -- joueur -> true pendant qu'une requête est en vol
-- Conversation : joueur -> { at, turns = { { question, answer, asked }, … } }. Les derniers échanges (au plus
-- CONV_TURNS, oubliés CONV_TTL secondes après le dernier) accompagnent la question suivante ; un message court
-- (« amelaye aussi », « et pour le fer ? », « ben oui ») est aussi cherché avec la question précédente. Quand Chester
-- vient de poser une question de précision (asked), il doit répondre sans en reposer une (une seule par question).
local conversation = {}
local CONV_TTL, CONV_TURNS, SHORT_TERMS = 180, 2, 2
local minute_start, minute_count = 0, 0
local storage = core.get_mod_storage()

local function now() return core.get_us_time() / 1e6 end

function M.say_all(msg) core.chat_send_all(PREFIX .. " " .. msg) end
function M.say_to(name, msg) core.chat_send_player(name, PREFIX .. " " .. msg) end

local function show_help(name)
	M.say_to(name, S("Pose-moi une question ! Exemple : chester où trouver des pommes dorées ?"))
	M.say_to(name, S("Tout ce que je sais est aussi dans mon guide : le bouton à ma tête dans ton inventaire."))
end

local function show_list(name)
	local counts = {}
	for _, f in ipairs(chester.knowledge.fiches) do counts[f.category] = (counts[f.category] or 0) + 1 end
	M.say_to(name, S("Je peux t'aider sur les recettes du jeu, les mods du serveur, ses règles et son histoire."))
	M.say_to(name, S("Ma bibliothèque : @1 fiches de lore, @2 de règles, @3 tutoriels, @4 fiches de mods.",
		tostring(counts.lore or 0), tostring(counts.regles or 0), tostring(counts.tutoriels or 0),
		tostring(counts.mods or 0)))
	M.say_to(name, S("Exemple : chester comment faire une torche ?"))
end

--- Réponse sans le modèle : le meilleur paragraphe de la base, ou une excuse.
local function fallback(found)
	local best = found.paragraphs[1]
	if best then
		M.say_all(S("Oups, je n'arrive pas à réfléchir pour le moment. Voici ce que je sais : @1",
			text.clean_answer(best.paragraph.text, config.max_answer)))
	else
		M.say_all(S("Oups, je ne sais pas répondre à ça pour le moment !"))
	end
end

--- Traite une question (déjà débarrassée du préfixe « chester »).
function M.handle(name, raw)
	local question = text.clean_question(raw, config.max_question)
	if question == "" then return show_help(name) end
	local lower = question:lower()
	if lower == "list" or lower == "liste" or lower == "aide" or lower == "help" then return show_list(name) end

	local t = now()
	if pending[name] or (last_question[name] and t - last_question[name] < config.cooldown) then
		return M.say_to(name, S("Attends un peu avant de me reposer une question !"))
	end
	if t - minute_start >= 60 then minute_start, minute_count = t, 0 end
	if minute_count >= config.max_per_minute then
		return M.say_to(name, S("Je reçois trop de questions en ce moment, réessaie dans une minute."))
	end
	last_question[name] = t
	minute_count = minute_count + 1

	local conv = conversation[name]
	if conv and t - conv.at > CONV_TTL then conv, conversation[name] = nil, nil end
	local last = conv and conv.turns[#conv.turns]
	local search = (last and #text.terms(question) <= SHORT_TERMS) and (last.question .. " " .. question) or question
	local history = {}
	for _, turn in ipairs(conv and conv.turns or {}) do
		history[#history + 1] = { role = "user", content = turn.question }
		history[#history + 1] = { role = "assistant", content = turn.answer }
	end
	local followup = last ~= nil and last.asked

	local language = lang.detect(search, name)
	local ctx, found = context.build(search)
	if not llm.available() then return fallback(found) end

	pending[name] = true
	M.say_all(S("Un instant, je réfléchis..."))
	local prompt = context.system_prompt(language, ctx, { followup = followup, conversation = #history > 0 })
	llm.ask(prompt, question, function(ok, answer)
		pending[name] = nil
		if not ok then return fallback(found) end
		M.say_all(answer)
		core.log("action", ("[chester] réponse (%s) à %s"):format(language, name))
		local c = conversation[name] or { turns = {} }
		c.turns[#c.turns + 1] = { question = question, answer = answer,
			asked = not followup and answer:match("%?%s*$") ~= nil }
		if #c.turns > CONV_TURNS then table.remove(c.turns, 1) end
		c.at = now()
		conversation[name] = c
	end, history)
end

-- Chat : « chester <question> », « Chester, … », « chester: … »
core.register_on_chat_message(function(name, message)
	local lower = message:lower()
	if lower == "chester" or lower:match("^chester[%s,:!?]") then
		local question = message:sub(8):gsub("^[%s,:!?]+", "")
		if question == "" then show_help(name) else M.handle(name, question) end
	end
	return false -- la question reste visible de tous
end)

core.register_chatcommand("chester", {
	params = S("<question> | list"),
	description = S("Poser une question à Chester"),
	func = function(name, param)
		M.handle(name, param or "")
		return true
	end,
})

-- Accueil (privé)
core.register_on_joinplayer(function(player)
	local name = player:get_player_name()
	local count = storage:get_int(name .. "_logins") + 1
	storage:set_int(name .. "_logins", count)
	core.after(2, function()
		if count == 1 then
			M.say_to(name, S("Bienvenue sur Amelaye in Minerland ! Va à l'Académie via la cabine verte, découvre les "
				.. "sites majestueux avec la cabine bleue. Construis loin des autres constructions (500 blocs) : "
				.. "utilise le bouton du spawn pour être téléporté dans une zone libre !"))
			M.say_to(name, S("Je suis Chester, ton guide ! Pose-moi tes questions en écrivant « chester » suivi de ta "
				.. "question."))
			show_help(name)
		elseif count == 2 then
			M.say_to(name, S("Bon retour parmi nous !"))
		else
			M.say_to(name, S("Content de te revoir !"))
		end
	end)
end)

core.register_on_leaveplayer(function(player)
	local name = player:get_player_name()
	last_question[name], pending[name], conversation[name] = nil, nil, nil
end)

return M
