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
-- Aucun bug connu ouvert pour l'instant : la fonction reste disponible (skill chester-testing).
local function known_bug(still_buggy, label) -- luacheck: ignore 211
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

-- 6. Réponse hostile du modèle (couleurs, sauts de ligne) : nettoyée avant publication (B08)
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
		-- le préfixe « [Chester] » coloré apporte lui-même 2 séquences : au-delà, elles viendraient du modèle
		check(m ~= nil and escapes <= 2 and not raw:find("\n", 1, true),
			"réponse hostile du modèle nettoyée (ni séquence de couleur ni saut de ligne)")
		next_step()
	end)
end)

-- 7. Question en anglais : réponse en anglais (le faux Groq répond en anglais si le prompt le demande)
step("anglais", function(next_step)
	local start = #captured + 1
	say("itest_erin", "chester how do I make a torch?")
	wait_for(function()
		for _, m in ipairs(chester_messages(start)) do
			if plain(m.text):find("fake answer", 1, true) then return m end
		end
	end, 20, function(m)
		check(m ~= nil, "question en anglais : réponse en anglais")
		next_step()
	end)
end)

-- 8. Ce que seul le vrai moteur prouve : traductions, registre, base de connaissances
step("moteur", function(next_step)
	local S = core.get_translator("chester")
	check(core.get_translated_string("en", S("Bon retour parmi nous !")) == "Welcome back!",
		"locale/chester.en.tr chargé par le moteur")
	local label = chester.registry.label("default:torch")
	check(label == "Torche / Torch", "nom français tiré des traductions de minetest_game : " .. label)
	check(#chester.knowledge.fiches >= 30, #chester.knowledge.fiches .. " fiches de connaissances chargées")
	check(#chester.registry.items > 100, #chester.registry.items .. " objets indexés")
	local ctx = chester.context.build("c koi la recete de la pioshe en fer")
	check(ctx:find("default:pick_steel", 1, true) ~= nil, "fautes : « pioshe en fer » trouve la pioche en acier")
	next_step()
end)

-- 9. PNJ : apparition dans un bloc chargé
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

-- 10. Guide de Chester : vrai bouton d'Unified Inventory (si présent, seul accès au guide), vraies fiches, vraies
-- fonctions d'échappement du moteur. Le joueur est factice (pas de client en headless) : on capture la formspec au
-- lieu de l'afficher.
step("guide", function(next_step)
	check(core.registered_items["chester:guide"] == nil, "plus d'objet chester:guide (le guide n'est plus donné)")
	check(core.registered_chatcommands["guide"] == nil, "pas de commande /guide")
	for _, tex in ipairs({ "chester_guide.png", "chester_guide_cover.png", "chester_guide_cover_en.png" }) do
		local f = io.open(core.get_modpath("chester") .. "/textures/" .. tex, "rb")
		check(f ~= nil, "texture présente : " .. tex)
		if f then f:close() end
	end

	local player = {
		get_player_name = function() return "itest_guide" end,
		is_player = function() return true end,
	}
	local shown = {}
	local real_show = core.show_formspec
	core.show_formspec = function(name, formname, fs)
		if name == "itest_guide" then shown[#shown + 1] = { formname = formname, fs = fs } return end
		return real_show(name, formname, fs)
	end
	local function send(fields)
		for _, f in ipairs(core.registered_on_player_receive_fields) do
			if f(player, "chester:guide", fields) then return end
		end
	end
	local function last() return shown[#shown] and shown[#shown].fs or "" end

	local ok, err = pcall(function()
		local npc = core.registered_entities["chester:chester_npc"]
		if npc then
			npc.on_rightclick({ nametag = "Chester" }, player)
			check(#shown == 0, "clic droit sur le PNJ : il salue, le guide ne s'ouvre pas")
		end
		if core.get_modpath("unified_inventory") then
			local button
			for _, b in ipairs(unified_inventory.buttons or {}) do
				if b.name == "chester_guide" then button = b end
			end
			check(button ~= nil and button.image == "chester_guide.png", "bouton du guide dans Unified Inventory")
			local before = #shown
			if button then button.action(player) end
			check(#shown == before + 1 and last():find("chester_guide_cover.png", 1, true) ~= nil,
				"le bouton d'Unified Inventory ouvre le guide")
		else
			log("--", "Unified Inventory absent de .deps/mods : bouton non vérifié (CHESTER_EXTRA_MODS)")
		end
		chester.guide.open(player)
		send({ q = "pioshe", search = "Chercher" })
		check(last():find("<action name=f", 1, true) ~= nil,
			"recherche « pioshe » : liste de fiches cliquables")
		local bad, longest = 0, 0
		for id in ipairs(chester.knowledge.fiches) do
			local before = #shown
			local ok_f = pcall(send, { list = "action:f" .. id })
			if not ok_f or #shown ~= before + 1 then bad = bad + 1 end
			longest = math.max(longest, #last())
		end
		check(bad == 0, ("les %d fiches s'affichent sans erreur (%d en échec, formspec max %d o)")
			:format(#chester.knowledge.fiches, bad, longest))
		send({ home = "" })
		check(last():find("chester_guide_cover.png", 1, true) ~= nil, "l'icône ramène à la couverture")
		send({ quit = "true" })
	end)
	core.show_formspec = real_show
	check(ok, "guide : aucune erreur Lua" .. (ok and "" or (" : " .. tostring(err))))
	next_step()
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
