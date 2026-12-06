-- Mock MINIMAL de l'API Luanti pour charger chester hors moteur (LuaJIT). Il couvre ce que chester utilise :
-- registre d'objets/biomes/recettes, chat, commandes, joueurs, mod storage, réglages, HTTP (asynchrone, piloté par le
-- test), core.after, globalsteps, entités mobs_redo. Ce n'est PAS le moteur : seuls les tests d'intégration
-- (tests/integration/) prouvent le comportement réel.
--
-- Utilisation (voir tests/harness.lua) :
--   local env = Mock.new({ settings = {...}, mobs = true })
--   env:node("default:torch", { description = "Torch" }, { "default:coal_lump", "group:stick" })
--   env.http_handler = function(req) return { succeeded = true, code = 200, data = "..." } end
--   env:load()                       -- exécute init.lua de chester dans ce mock
--   env:say("alice", "chester ...")  -- callbacks de chat ; env:command("alice", "chester", "list")
--   env:step(1)                      -- avance le temps : timers, réponses HTTP, globalsteps
local json = require("tests.json")

local Mock = {}
Mock.__index = Mock
Mock.dir_cache = {}

local ROOT = (arg and arg[0] and arg[0]:match("^(.*)/tests/run%.lua$")) or "."
Mock.ROOT = ROOT

function Mock.new(opts)
	opts = opts or {}
	local env = setmetatable({
		opts = opts,
		time = 0,
		clock_base = 1700000000,
		timers = {},
		http_queue = {},
		http_requests = {},
		chat = {},          -- { to = "*" | nom, text = brut, plain = sans couleurs }
		logs = {},          -- { level, text }
		kicked = {},        -- { name, reason }
		storage = {},
		players = {},
		objects = {},       -- objets renvoyés par get_objects_inside_radius
		settings = opts.settings or {},
		mobs = {},
		eggs = {},
	}, Mock)
	env.http_handler = opts.http_handler

	local core = {
		registered_nodes = {}, registered_tools = {}, registered_craftitems = {}, registered_items = {},
		registered_biomes = {}, registered_chatcommands = {}, registered_on_chat_messages = {},
		registered_on_joinplayers = {}, registered_globalsteps = {}, registered_entities = {},
		luaentities = {}, crafts = {},
	}
	env.core = core
	local modpaths = { chester = ROOT, default = "/mock/default" }
	if opts.mobs ~= false then modpaths.mobs = "/mock/mobs" end
	for name, path in pairs(opts.mods or {}) do modpaths[name] = path end
	env.modpaths = modpaths

	function core.get_modpath(name) return modpaths[name] end
	function core.get_modnames()
		local t = {}
		for k in pairs(modpaths) do t[#t + 1] = k end
		table.sort(t)
		return t
	end
	function core.get_current_modname() return "chester" end
	function core.get_worldpath() return ROOT .. "/tests/_tmp/world" end
	function core.log(level, text)
		if text == nil then level, text = "none", level end
		env.logs[#env.logs + 1] = { level = level, text = tostring(text) }
	end
	function core.colorize(color, text)
		return "\27(c@" .. color .. ")" .. text .. "\27(c@#ffffff)"
	end
	function core.get_color_escape_sequence(color) return "\27(c@" .. color .. ")" end
	core.settings = {
		get = function(_, k) return env.settings[k] end,
		get_bool = function(_, k, default)
			local v = env.settings[k]
			if v == nil then return default end
			return v == true or v == "true"
		end,
		set = function(_, k, v) env.settings[k] = v end,
	}
	function core.get_mod_storage()
		local s = env.storage
		return {
			get_string = function(_, k) return s[k] or "" end,
			set_string = function(_, k, v) s[k] = (v ~= "" and v or nil) end,
			get_int = function(_, k) return tonumber(s[k]) or 0 end,
			set_int = function(_, k, v) s[k] = tostring(v) end,
			contains = function(_, k) return s[k] ~= nil end,
			get_keys = function()
				local t = {}
				for k in pairs(s) do t[#t + 1] = k end
				return t
			end,
		}
	end
	function core.request_http_api()
		if opts.http == false then return nil end
		return {
			fetch = function(req, callback)
				env.http_requests[#env.http_requests + 1] = req
				env.http_queue[#env.http_queue + 1] = { req = req, callback = callback }
			end,
		}
	end
	function core.write_json(v) return json.encode(v) end
	function core.parse_json(s)
		local v, err = json.decode(s)
		if err then core.log("error", "parse_json: " .. err) end
		return v
	end
	local function plain(text) return (tostring(text):gsub("\27%([^)]*%)", ""):gsub("\27.", "")) end
	function core.chat_send_all(text)
		env.chat[#env.chat + 1] = { to = "*", text = text, plain = plain(text) }
	end
	function core.chat_send_player(name, text)
		env.chat[#env.chat + 1] = { to = name, text = text, plain = plain(text) }
	end
	function core.after(delay, fn, ...)
		local t = { at = env.time + delay, fn = fn, args = { ... }, n = select("#", ...) }
		env.timers[#env.timers + 1] = t
		return { cancel = function() t.cancelled = true end }
	end
	function core.register_on_joinplayer(f) table.insert(core.registered_on_joinplayers, f) end
	function core.register_on_chat_message(f) table.insert(core.registered_on_chat_messages, f) end
	function core.register_globalstep(f) table.insert(core.registered_globalsteps, f) end
	function core.register_on_mods_loaded(f)
		env.on_mods_loaded = env.on_mods_loaded or {}
		table.insert(env.on_mods_loaded, f)
	end
	function core.register_chatcommand(name, def) core.registered_chatcommands[name] = def end
	function core.register_entity(name, def) core.registered_entities[name] = def end
	function core.get_all_craft_recipes(name) return core.crafts[name] end
	function core.get_connected_players()
		local t = {}
		for _, p in pairs(env.players) do t[#t + 1] = p end
		return t
	end
	function core.get_player_by_name(name) return env.players[name] end
	function core.get_objects_inside_radius() return env.objects end
	function core.kick_player(name, reason)
		env.kicked[#env.kicked + 1] = { name = name, reason = reason }
		env.players[name] = nil
		return true
	end
	core.registered_aliases = {}
	core.registered_on_leaveplayers = {}
	function core.register_on_leaveplayer(f) table.insert(core.registered_on_leaveplayers, f) end
	-- Dossiers réels du disque (la base de connaissances du dépôt est lue telle quelle).
	-- Un seul processus par appel : « ls -1p » suffixe les dossiers par « / » (pas de « test -d » par fichier, qui
	-- rendait les tests très lents dès que la base de connaissances grossit).
	-- Résultat mémorisé pour toute la durée des tests (les dossiers lus ne changent pas pendant un lancement).
	function core.get_dir_list(path, dirs)
		local entries = Mock.dir_cache[path]
		if not entries then
			entries = {}
			local p = io.popen('ls -1p "' .. path .. '" 2>/dev/null')
			if p then
				for name in p:lines() do entries[#entries + 1] = name end
				p:close()
			end
			Mock.dir_cache[path] = entries
		end
		local out = {}
		for _, name in ipairs(entries) do
			local is_dir = name:sub(-1) == "/"
			if is_dir then name = name:sub(1, -2) end
			if (dirs and is_dir) or (not dirs and not is_dir) then out[#out + 1] = name end
		end
		return out
	end
	-- Traductions : S("texte @1", x) -> séquence de traduction comme le moteur ; get_translated_string résout avec
	-- env.translations[langue][texte source] s'il existe, sinon renvoie le texte source.
	env.translations = opts.translations or {}
	function core.get_translator(domain)
		return function(s, ...)
			local args = { ... }
			s = s:gsub("@(%d)", function(n) return tostring(args[tonumber(n)] or "") end)
			return "\27(T@" .. domain .. ")" .. s .. "\27E"
		end
	end
	function core.get_translated_string(lang, s)
		local src = tostring(s):gsub("\27%([^)]*%)", ""):gsub("\27.", "")
		local t = env.translations[lang]
		return (t and t[src]) or src
	end
	-- Langue du client : "fr" par défaut ; un client en anglais envoie "" comme le vrai moteur (pas de "en").
	env.player_lang = opts.player_lang or {}
	function core.get_player_information(name)
		if not env.players[name] then return nil end
		return { lang_code = env.player_lang[name] or "fr" }
	end
	function core.formspec_escape(s) return (s:gsub("[%[%];,\\]", "\\%0")) end
	function core.hypertext_escape(s) return (s:gsub("[\\<>]", { ["\\"] = "\\\\", ["<"] = "\\<", [">"] = "\\>" })) end
	-- Formspecs : core.show_formspec est mémorisé (env.formspecs[joueur] = { name, spec }) ; env:fields(...) simule
	-- l'envoi de champs par le client.
	env.formspecs = {}
	core.registered_on_player_receive_fields = {}
	function core.show_formspec(name, formname, spec) env.formspecs[name] = { name = formname, spec = spec } end
	function core.register_on_player_receive_fields(f) table.insert(core.registered_on_player_receive_fields, f) end
	function core.register_craftitem(name, def)
		def.name = name
		core.registered_craftitems[name] = def
		core.registered_items[name] = def
	end
	function core.get_node(_) return { name = "air" } end
	function core.get_us_time() return math.floor(env.time * 1e6) end
	return env
end

-- Registre ---------------------------------------------------------------------------------------------------------
local function register(env, kind, name, def, recipe)
	def = def or {}
	def.name = name
	env.core["registered_" .. kind][name] = def
	env.core.registered_items[name] = def
	if recipe then env.core.crafts[name] = { { items = recipe, type = "normal", output = name } } end
end
function Mock:node(name, def, recipe) register(self, "nodes", name, def, recipe) end
function Mock:tool(name, def, recipe) register(self, "tools", name, def, recipe) end
function Mock:craftitem(name, def, recipe) register(self, "craftitems", name, def, recipe) end
function Mock:biome(name, def) def = def or {}; def.name = name; self.core.registered_biomes[name] = def end

-- Chargement de chester ---------------------------------------------------------------------------------------------
function Mock:load()
	local env = self
	_G.core, _G.minetest = self.core, self.core
	_G.vector = {
		add = function(a, b) return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z } end,
		multiply = function(a, s) return { x = a.x * s, y = a.y * s, z = a.z * s } end,
		new = function(x, y, z) return { x = x, y = y, z = z } end,
	}
	_G.dump = function(v) return tostring(v) end
	if self.modpaths.mobs then
		_G.mobs = {
			-- appelées avec « : » (mobs:register_mob) comme dans mobs_redo
			register_mob = function(_, name, def)
				env.mobs[name] = def
				env.core.registered_entities[name] = def
			end,
			register_egg = function(_, name, desc, tex) env.eggs[name] = { desc = desc, tex = tex } end,
		}
	else
		_G.mobs = nil
	end
	-- Unified Inventory (si opts.mods le déclare) : les boutons enregistrés vont dans env.ui_buttons
	self.ui_buttons = {}
	if self.modpaths.unified_inventory then
		_G.unified_inventory = {
			register_button = function(name, def)
				def.name = name
				table.insert(env.ui_buttons, def)
			end,
		}
	else
		_G.unified_inventory = nil
	end
	-- horloge maîtrisée : chester utilise os.time() pour l'anti-spam
	os.time = function(t)
		if t then return Mock.real_os_time(t) end
		return env.clock_base + math.floor(env.time)
	end
	dofile(Mock.ROOT .. "/init.lua")
	for _, f in ipairs(self.on_mods_loaded or {}) do f() end
	self:step(0) -- premier pas du serveur : exécute les core.after(0, …)
	return self
end
Mock.real_os_time = os.time

-- Actions -----------------------------------------------------------------------------------------------------------
function Mock:say(name, message)
	for _, f in ipairs(self.core.registered_on_chat_messages) do
		if f(name, message) then return true end
	end
	return false
end

function Mock:command(name, cmd, param)
	local def = assert(self.core.registered_chatcommands[cmd], "commande inconnue : " .. cmd)
	return def.func(name, param or "")
end

function Mock:join(name, control)
	local env = self
	local player = {
		_control = control or {},
		get_player_name = function() return name end,
		is_player = function() return true end,
		get_player_control = function(p) return p._control end,
		get_pos = function() return { x = 0, y = 0, z = 0 } end,
		get_look_dir = function() return { x = 0, y = 0, z = 1 } end,
	}
	-- inventaire « main » simplifié : liste de noms d'objets, taille env.inv_size (32 par défaut)
	local main = {}
	player._main = main
	player.get_inventory = function()
		return {
			contains_item = function(_, list, item) for _, it in ipairs(main) do if it == item then return true end end
				return false end,
			room_for_item = function() return #main < (env.inv_size or 32) end,
			add_item = function(_, list, item) if #main < (env.inv_size or 32) then main[#main + 1] = item end end,
		}
	end
	self.players[name] = player
	for _, f in ipairs(self.core.registered_on_joinplayers) do f(player, nil) end
	return player, env
end

-- Le client envoie des champs de formspec (ex. { q = "trains", search = "" }).
function Mock:fields(name, formname, fields)
	for _, f in ipairs(self.core.registered_on_player_receive_fields) do
		if f(self.players[name], formname, fields) then return true end
	end
	return false
end

function Mock:leave(name)
	local player = self.players[name]
	if not player then return end
	for _, f in ipairs(self.core.registered_on_leaveplayers) do f(player, false) end
	self.players[name] = nil
end

-- Ajoute une entité Lua visible par get_objects_inside_radius (ex. le PNJ Chester).
function Mock:spawn(entity_name)
	local def = self.core.registered_entities[entity_name] or {}
	local ent = setmetatable({ name = entity_name }, { __index = def })
	local obj = { hp = 100 }
	function obj.get_luaentity() return ent end
	function obj.set_hp(o, hp) o.hp = hp end
	ent.object = obj
	self.objects[#self.objects + 1] = obj
	self.core.luaentities[#self.core.luaentities + 1] = ent
	return obj, ent
end

-- Avance le temps par pas de 0,1 s : timers échus, puis réponses HTTP en attente, puis globalsteps.
function Mock:step(seconds)
	local target = self.time + (seconds or 0.1)
	repeat
		self.time = math.min(self.time + 0.1, target)
		local due = {}
		for i = #self.timers, 1, -1 do
			local t = self.timers[i]
			if t.at <= self.time + 1e-9 then
				table.remove(self.timers, i)
				if not t.cancelled then due[#due + 1] = t end
			end
		end
		table.sort(due, function(a, b) return a.at < b.at end)
		for _, t in ipairs(due) do t.fn(unpack(t.args, 1, t.n)) end
		local queue = self.http_queue
		self.http_queue = {}
		for _, q in ipairs(queue) do
			local result = self.http_handler and self.http_handler(q.req)
				or { succeeded = false, code = 0, data = "", timeout = false }
			result.completed = true
			q.callback(result)
		end
		for _, f in ipairs(self.core.registered_globalsteps) do f(0.1) end
	until self.time >= target - 1e-9
end

-- Lecture -----------------------------------------------------------------------------------------------------------
function Mock:messages(to)
	local t = {}
	for _, m in ipairs(self.chat) do
		if to == nil or m.to == to then t[#t + 1] = m end
	end
	return t
end

function Mock:find_message(pattern, to)
	for _, m in ipairs(self:messages(to)) do
		if m.plain:find(pattern, 1, true) then return m end
	end
end

function Mock:logs_matching(pattern, level)
	local t = {}
	for _, l in ipairs(self.logs) do
		if (level == nil or l.level == level) and l.text:find(pattern, 1, true) then t[#t + 1] = l end
	end
	return t
end

-- Réponse Groq factice (format OpenAI).
function Mock.groq_body(content)
	return json.encode({ choices = { { index = 0, message = { role = "assistant", content = content } } } })
end

return Mock
