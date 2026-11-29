-- chester_dev : pilotage de chester dans un serveur headless, SANS client (outil de développement uniquement).
--
-- Boîte d'entrée  <monde>/chester_inbox.txt  : une ligne par message, « joueur<TAB>message ».
--   - « /cmd param » exécute la commande de chat (ex. « /chester list ») ;
--   - tout autre texte passe par les callbacks register_on_chat_message (ex. « chester comment faire une torche »).
-- Boîte de sortie <monde>/chester_outbox.txt : chaque message de chat émis, « horodatage<TAB>destinataire<TAB>texte »
--   (destinataire « * » = tout le monde ; séquences de couleur retirées).
--
-- Écrit par tools/server.sh ask. Ne s'active que si le réglage chester_dev.enabled = true (posé par tools/server.sh).
-- Ce mod vit dans tools/ : il n'est jamais copié sur le serveur de production.

if not core.settings:get_bool("chester_dev.enabled", false) then
	core.log("warning", "[chester_dev] présent mais désactivé (chester_dev.enabled = false)")
	return
end

local world = core.get_worldpath()
local INBOX = world .. "/chester_inbox.txt"
local OUTBOX = world .. "/chester_outbox.txt"

local function strip(text)
	text = tostring(text or "")
	text = text:gsub("\27%([^)]*%)", ""):gsub("\27.", "")
	return text
end

local function out(to, text)
	local f = io.open(OUTBOX, "a")
	if f then
		local line = strip(text):gsub("\n", "\\n")
		f:write(("%d\t%s\t%s\n"):format(os.time(), to, line))
		f:close()
	end
end

-- Capture de tout ce qui part dans le chat (chester appelle core.chat_send_* au moment de l'envoi).
local real_send_all, real_send_player = core.chat_send_all, core.chat_send_player
core.chat_send_all = function(text, ...)
	out("*", text)
	return real_send_all(text, ...)
end
core.chat_send_player = function(name, text, ...)
	out(name, text)
	return real_send_player(name, text, ...)
end

local function run_line(name, message)
	core.log("action", ("[chester_dev] %s> %s"):format(name, message))
	out("<" .. name, message)
	local cmd, param = message:match("^/(%S+)%s*(.*)$")
	if cmd then
		local def = core.registered_chatcommands[cmd]
		if not def then
			out(name, "commande inconnue : /" .. cmd)
			return
		end
		local ok, success, reply = pcall(def.func, name, param)
		if not ok then
			core.log("error", "[chester_dev] erreur dans /" .. cmd .. " : " .. tostring(success))
			out(name, "ERREUR Lua : " .. tostring(success))
		elseif reply then
			out(name, reply)
		end
		return
	end
	for _, f in ipairs(core.registered_on_chat_messages) do
		local ok, consumed = pcall(f, name, message)
		if not ok then
			core.log("error", "[chester_dev] erreur dans un callback de chat : " .. tostring(consumed))
			out(name, "ERREUR Lua : " .. tostring(consumed))
			return
		end
		if consumed then return end
	end
	out("*", "<" .. name .. "> " .. message) -- message non consommé : diffusé comme dans le vrai jeu
end

local acc = 0
core.register_globalstep(function(dtime)
	acc = acc + dtime
	if acc < 0.5 then return end
	acc = 0
	local f = io.open(INBOX, "r")
	if not f then return end
	local data = f:read("*a")
	f:close()
	if data == "" then return end
	local w = io.open(INBOX, "w")
	if w then w:close() end
	for line in data:gmatch("[^\n]+") do
		local name, message = line:match("^([^\t]+)\t(.+)$")
		if name then run_line(name, message) end
	end
end)

-- Liste des objets réellement enregistrés (une ligne « nom<TAB>description »), pour vérifier les identifiants cités
-- dans tests/questions.txt et les fiches (tools/eval_questions.py, tools/server.sh items).
core.register_on_mods_loaded(function()
	local names = {}
	for name in pairs(core.registered_items) do
		if name ~= "" and name ~= "air" and name ~= "ignore" and name ~= "unknown" then names[#names + 1] = name end
	end
	table.sort(names)
	local f = io.open(world .. "/registered_items.txt", "w")
	if not f then return end
	for _, name in ipairs(names) do
		local desc = strip(core.registered_items[name].description or ""):gsub("\n.*", "")
		f:write(name, "\t", desc, "\n")
	end
	f:close()
	core.log("action", ("[chester_dev] %d objets listés dans registered_items.txt"):format(#names))
end)

-- « /chester_find <question> » : scores bruts de la recherche (registre sans seuil, puis base de connaissances),
-- pour comprendre pourquoi un objet ou un paragraphe n'entre pas dans le contexte (tools/server.sh ask).
core.register_chatcommand("chester_find", {
	params = "<question>",
	description = "dev : scores de recherche de chester",
	func = function(_, param)
		local lines = {}
		for _, r in ipairs(chester.registry.find(param, { max = 12, min_score = 0, relative = 0 })) do
			lines[#lines + 1] = ("registre %6.2f %s"):format(r.score, r.name)
		end
		for _, e in ipairs(chester.knowledge.find(param, { max = 8, relative = 0 })) do
			lines[#lines + 1] = ("fiches   %6.2f %s"):format(e.score, chester.knowledge.label(e.paragraph))
		end
		return true, #lines > 0 and table.concat(lines, "\n") or "(rien)"
	end,
})

core.log("action", "[chester_dev] actif : " .. INBOX .. " -> " .. OUTBOX)
