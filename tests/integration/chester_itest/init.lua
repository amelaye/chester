-- Mod de vérification exécuté dans un VRAI serveur Luanti headless (tests/integration/run.sh), avec un faux Groq.
-- Il pilote chester par ses vrais points d'entrée (callbacks de chat, commande /chester, entité) et capture le chat.
--
-- Journal : « [chester_itest] OK … », « [chester_itest] ÉCHEC … », « [chester_itest] CONNU … » (bug connu, attendu,
-- non bloquant ; s'il disparaît : « [chester_itest] CORRIGÉ … », à retirer de la liste des bugs connus).
-- Dernière ligne : « [chester_itest] FIN : <n> échec(s) », puis arrêt du serveur.

local failures = 0
local captured = {} -- { to = "*" | nom, text = brut }

local function log(kind, label)
	core.log(kind == "ÉCHEC" and "error" or "action", "[chester_itest] " .. kind .. " " .. label)
end

local function check(ok, label)
	if ok then log("OK", label) else failures = failures + 1; log("ÉCHEC", label) end
end

-- Bug connu : `still_buggy` vrai = le bug est toujours là (attendu). Faux = corrigé → le signaler pour mise à jour.
local function known_bug(still_buggy, label)
	if still_buggy then log("CONNU", label) else log("CORRIGÉ", label .. " — retirer ce bug connu du test") end
end

local real_send_all, real_send_player = core.chat_send_all, core.chat_send_player
core.chat_send_all = function(text, ...)
	captured[#captured + 1] = { to = "*", text = text }
	return real_send_all(text, ...)
end
core.chat_send_player = function(name, text, ...)
	captured[#captured + 1] = { to = name, text = text }
	return real_send_player(name, text, ...)
end

local function plain(text)
	return (tostring(text):gsub("\27%([^)]*%)", ""):gsub("\27.", ""))
end

local function chester_messages(from_index, to)
	local list = {}
	for i = from_index, #captured do
		local m = captured[i]
		if (to == nil or m.to == to) and plain(m.text):find("[Chester]", 1, true) then list[#list + 1] = m end
	end
	return list
end

local function say(name, message)
	for _, f in ipairs(core.registered_on_chat_messages) do
		if f(name, message) then return true end
	end
	return false
end

-- Scénarios séquentiels : chaque étape peut attendre une condition (poll toutes les 0,25 s, délai maximal).
local steps = {}
local function step(label, fn) steps[#steps + 1] = { label = label, fn = fn } end

local function wait_for(cond, timeout, done)
	local elapsed = 0
	local function poll()
		local r = cond()
		if r or elapsed >= timeout then return done(r) end
		elapsed = elapsed + 0.25
		core.after(0.25, poll)
	end
	poll()
end

-- 1. Enregistrements
step("enregistrements", function(next_step)
	check(core.registered_chatcommands["chester"] ~= nil, "commande /chester enregistrée")
	check(#core.registered_on_chat_messages > 0, "callback de chat enregistré")
	if core.get_modpath("mobs") then
		check(core.registered_entities["chester:chester_npc"] ~= nil, "entité chester:chester_npc enregistrée")
		check(core.registered_items["chester:chester_npc"] ~= nil, "œuf chester:chester_npc enregistré")
		check(core.registered_chatcommands["giveme_chester"] ~= nil, "commande /giveme_chester enregistrée")
	end
	next_step()
end)

-- 2. Question dans le chat → réponse publique venant du faux Groq
step("question dans le chat", function(next_step)
	local start = #captured + 1
	local ok, err = pcall(say, "itest_alice", "chester comment fabriquer une torche ?")
	check(ok, "le callback de chat ne lève pas d'erreur" .. (ok and "" or (" : " .. tostring(err))))
	wait_for(function()
		for _, m in ipairs(chester_messages(start)) do
			if plain(m.text):find("fake_groq #", 1, true) then return m end
		end
	end, 20, function(m)
		check(m ~= nil, "réponse de Chester issue de Groq reçue")
		if m then check(m.to == "*", "réponse publique (décision du 2026-11-26)") end
		next_step()
	end)
end)

-- 3. Anti-spam : même joueur, immédiatement
step("anti-spam", function(next_step)
	local start = #captured + 1
	say("itest_alice", "chester encore une question")
	local found = false
	for _, m in ipairs(chester_messages(start, "itest_alice")) do
		if plain(m.text):find("Attends un peu", 1, true) then found = true end
	end
	check(found, "anti-spam : deuxième question immédiate refusée")
	next_step()
end)

-- 4. Commande /chester
step("commande /chester", function(next_step)
	local def = core.registered_chatcommands["chester"]
	local start = #captured + 1
	local ok, success = pcall(def.func, "itest_bob", "list")
	check(ok and success == true, "/chester list s'exécute")
	check(#chester_messages(start, "itest_bob") >= 1, "/chester list répond en privé")
	core.after(2.1, function()
		start = #captured + 1
		ok = pcall(def.func, "itest_bob", "")
		check(ok and #chester_messages(start, "itest_bob") >= 1, "/chester sans paramètre affiche l'aide")
		next_step()
	end)
end)

-- 5. Erreur HTTP 500 de Groq : un message d'excuse, pas d'erreur Lua
step("erreur Groq", function(next_step)
	local start = #captured + 1
	say("itest_carol", "chester FAKE_ERROR_500")
	wait_for(function()
		for _, m in ipairs(chester_messages(start)) do
			if plain(m.text):find("Oups", 1, true) then return m end
		end
	end, 40, function(m)
		check(m ~= nil, "erreur Groq : message d'excuse au joueur")
		next_step()
	end)
end)

-- 6. Bug connu : la réponse du modèle est publiée sans nettoyage (couleurs, sauts de ligne)
step("injection", function(next_step)
	local start = #captured + 1
	say("itest_dave", "chester FAKE_INJECTION")
	wait_for(function()
		for _, m in ipairs(chester_messages(start)) do
			if plain(m.text):find("banni", 1, true) then return m end
		end
	end, 20, function(m)
		local raw = m and m.text or ""
		local _, escapes = raw:gsub("\27", "")
		-- chester_say ajoute lui-même 2 séquences (colorize du préfixe) : au-delà, elles viennent du modèle
		known_bug(m ~= nil and (escapes > 2 or raw:find("\n", 1, true) ~= nil),
			"réponse du modèle publiée sans nettoyage (séquences de couleur / sauts de ligne)")
		next_step()
	end)
end)

-- 7. PNJ : apparition dans un bloc chargé
step("PNJ", function(next_step)
	if not core.get_modpath("mobs") then return next_step() end
	local pos = { x = 0, y = 10, z = 0 }
	core.emerge_area(pos, pos, function(_, _, remaining)
		if remaining > 0 then return end
		core.load_area(pos)
		local obj = core.add_entity(pos, "chester:chester_npc")
		local ent = obj and obj:get_luaentity()
		check(ent ~= nil and ent.name == "chester:chester_npc", "le PNJ Chester apparaît")
		if obj then obj:remove() end
		next_step()
	end)
end)

local function run(i)
	local s = steps[i]
	if not s then
		core.log(failures == 0 and "action" or "error", ("[chester_itest] FIN : %d échec(s)"):format(failures))
		core.request_shutdown("fin des tests chester_itest", false, 0)
		return
	end
	log("--", "étape " .. i .. " : " .. s.label)
	local ok, err = pcall(s.fn, function() core.after(0, run, i + 1) end)
	if not ok then
		check(false, "étape « " .. s.label .. " » : erreur " .. tostring(err))
		core.after(0, run, i + 1)
	end
end

core.register_on_mods_loaded(function()
	core.after(1, run, 1)
end)
