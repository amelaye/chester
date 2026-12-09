-- Registre réel du serveur : index des objets (nom anglais, nom français quand le mod est traduit, identifiant
-- découpé), recettes lisibles et origine des objets minés. Construit une fois, quand tous les mods sont chargés.
-- Remplace chester_materials_context.lua (bugs B01-B03, B14).
local text, search = chester.text, chester.search

local M = { items = {}, drops_from = {} }

-- Groupes courants des recettes, en clair (le modèle les traduit).
local GROUPS = {
	wood = "any wood planks", stick = "any stick", tree = "any tree trunk", stone = "any stone",
	sand = "any sand", wool = "any wool", leaves = "any leaves", coal = "any coal", flower = "any flower",
	sapling = "any sapling", glass = "any glass", dye = "any dye", food_wheat = "wheat", food_flour = "flour",
	food_bread = "bread", food_sugar = "sugar", food_egg = "egg", food_milk = "milk", soil = "any soil",
}

local function describe(def, lang)
	local desc = def and def.description or ""
	if desc == "" then return "" end
	if core.get_translated_string then desc = core.get_translated_string(lang, desc) end
	desc = text.strip_escapes(desc):gsub("\n.*", "")
	return (desc:gsub("^%s+", ""):gsub("%s+$", ""))
end

--- Noms anglais et français d'un objet (le français vaut nil s'il n'existe pas de traduction).
function M.names(name)
	local def = core.registered_items[name]
	local en = describe(def, "en")
	if en == "" then en = name end
	local fr = describe(def, "fr")
	if fr == "" or fr == en then fr = nil end
	return en, fr
end

--- Libellé court : « Torche / Torch », ou le nom anglais seul.
function M.label(name)
	local en, fr = M.names(name)
	return fr and (fr .. " / " .. en) or en
end

--- Objet d'un mod caché (chester_hidden_mods) : jamais indexé, jamais cité.
function M.is_secret(name)
	local mod = name:match("^([^:]+):")
	return mod ~= nil and chester.config.hidden_mods[mod] == true
end

local function resolve(name)
	local alias = core.registered_aliases and core.registered_aliases[name]
	return alias or name
end

local function ingredient_label(item)
	if item == nil or item == "" then return "-" end
	local group = item:match("^group:(.+)$")
	if group then return GROUPS[group] or ("any " .. group:gsub(",", " + ")) end
	local name, count = item:match("^(%S+)%s+(%d+)$")
	name = resolve(name or item)
	local label = core.registered_items[name] and M.label(name) or name
	return count and (count .. " × " .. label) or label
end

local function output_count(r)
	return tonumber(tostring(r.output or ""):match("%s(%d+)$")) or 1
end

local function format_recipe(r)
	local method = r.method or r.type or "normal"
	local items, last = r.items or {}, 0
	for k in pairs(items) do if type(k) == "number" and k > last then last = k end end
	local n = output_count(r)
	local yields = n > 1 and (" → donne " .. n) or ""
	if method == "cooking" then
		return "cuisson au four de " .. ingredient_label(items[1]) .. yields
	elseif method == "fuel" then
		return nil
	end
	local width = r.width or 0
	if width == 0 then
		local counts, order = {}, {}
		for i = 1, last do
			local it = items[i]
			if it and it ~= "" then
				if not counts[it] then order[#order + 1] = it end
				counts[it] = (counts[it] or 0) + 1
			end
		end
		local parts = {}
		for _, it in ipairs(order) do
			parts[#parts + 1] = (counts[it] > 1 and (counts[it] .. " × ") or "") .. ingredient_label(it)
		end
		return "atelier, sans forme : " .. table.concat(parts, " + ") .. yields
	end
	local rows = {}
	for row = 1, math.ceil(last / width) do
		local cells = {}
		for col = 1, width do cells[col] = ingredient_label(items[(row - 1) * width + col]) end
		rows[row] = "ligne " .. row .. " = " .. table.concat(cells, ", ")
	end
	return "atelier : " .. table.concat(rows, " ; ") .. yields
end

--- Recettes lisibles d'un objet (au plus `max`). Les recettes « inverses » (bloc d'or à partir de ses dalles…) sont
--- écartées quand il en existe d'autres (bug B14).
function M.recipes(name, max)
	local list = core.get_all_craft_recipes(name) or {}
	local base = name:match(":(.+)$") or name
	local direct, reverse = {}, {}
	for _, r in ipairs(list) do
		local is_reverse, secret = false, false
		for _, it in pairs(r.items or {}) do
			if type(it) == "string" and M.is_secret(resolve((it:match("^(%S+)")))) then secret = true end
			if type(it) == "string" and it:find(base, 1, true) and not it:find("^group:") then is_reverse = true end
		end
		local f = not secret and format_recipe(r)
		if f then table.insert(is_reverse and reverse or direct, f) end
	end
	if #direct == 0 then direct = reverse end
	local out = {}
	for i = 1, math.min(max or 2, #direct) do out[i] = direct[i] end
	return out
end

local function drop_names(drop)
	local out = {}
	if type(drop) == "string" then
		local n = drop:match("^(%S+)")
		if n then out[#out + 1] = n end
	elseif type(drop) == "table" then
		for _, entry in ipairs(drop.items or {}) do
			for _, it in ipairs(entry.items or {}) do
				local n = tostring(it):match("^(%S+)")
				if n then out[#out + 1] = n end
			end
		end
	end
	return out
end

local function list_of(v)
	if type(v) == "string" then return { v } end
	return type(v) == "table" and v or {}
end

--- Altitudes en clair : les limites de la carte (±31000, valeur par défaut des mods) se disent « sans limite ».
local function y_range(lo, hi)
	lo, hi = tonumber(lo) or -31000, tonumber(hi) or 31000
	if lo <= -30000 and hi >= 30000 then return "à toutes les altitudes" end
	if lo <= -30000 then return ("de Y = %d jusqu'au fond, sans limite vers le bas"):format(hi) end
	if hi >= 30000 then return ("de Y = %d jusqu'en haut, sans limite"):format(lo) end
	return ("entre Y = %d et Y = %d seulement"):format(lo, hi)
end

-- Forme du gisement selon ore_type (lua_api : register_ore).
local ORE_FORM = { scatter = "en petits amas", sheet = "en nappes", puff = "en nappes", blob = "en poches",
	vein = "en veines", stratum = "en strates" }

-- Biome lisible : « forsaken desert under (everness) ».
local function biome_label(name)
	local mod, b = tostring(name):match("^([^:]+):(.+)$")
	local words = (b or tostring(name)):gsub("_", " ")
	return mod and (words .. " (" .. mod .. ")") or words
end

local function labels(list, max)
	local out = {}
	for i = 1, math.min(max, #list) do out[i] = ingredient_label(list[i]) end
	if #list > max then out[#out + 1] = "…" end
	return table.concat(out, ", ")
end

--- Génération naturelle des blocs (core.registered_ores) : M.spawns[bloc] = { "en nappes, entre Y = … dans …", … }.
--- Les déclarations identiques sauf l'altitude (même forme, même roche, mêmes biomes) sont regroupées.
local function index_ores()
	M.spawns = {}
	local groups = {}
	for _, def in pairs(core.registered_ores or {}) do
		local ore = type(def.ore) == "string" and resolve(def.ore)
		if ore and core.registered_items[ore] and not M.is_secret(ore) then
			local wherein, biomes = list_of(def.wherein), {}
			for _, b in ipairs(list_of(def.biomes)) do biomes[#biomes + 1] = biome_label(b) end
			table.sort(biomes)
			local form = ORE_FORM[def.ore_type or "scatter"] or "en amas"
			local tail = (#wherein > 0 and (", dans : " .. labels(wherein, 4)) or "")
				.. (#biomes > 0 and (" ; seulement dans les biomes : " .. table.concat(biomes, ", ", 1,
					math.min(4, #biomes)) .. (#biomes > 4 and ", …" or "")) or "")
			local key = form .. "|" .. tail
			groups[ore] = groups[ore] or {}
			local g = groups[ore][key]
			if not g then
				g = { form = form, tail = tail, ranges = {} }
				groups[ore][key] = g
			end
			g.ranges[#g.ranges + 1] = { tonumber(def.y_min) or -31000, tonumber(def.y_max) or 31000 }
		end
	end
	for ore, by_head in pairs(groups) do
		local list = {}
		for _, g in pairs(by_head) do
			table.sort(g.ranges, function(a, b) return a[2] > b[2] end)
			local merged = {}   -- tranches contiguës (diamant : -2047..-1024 puis -31000..-2048) fusionnées
			for _, range in ipairs(g.ranges) do
				local last = merged[#merged]
				if last and range[2] >= last[1] - 1 then
					last[1] = math.min(last[1], range[1])
				else
					merged[#merged + 1] = { range[1], range[2] }
				end
			end
			local r = {}
			for i, range in ipairs(merged) do r[i] = y_range(range[1], range[2]) end
			list[#list + 1] = { top = g.ranges[1][2], text = g.form .. ", " .. table.concat(r, " et ") .. g.tail }
		end
		table.sort(list, function(a, b)
			if a.top ~= b.top then return a.top > b.top end
			return a.text < b.text
		end)
		M.spawns[ore] = {}
		for i = 1, math.min(3, #list) do M.spawns[ore][i] = list[i].text end
	end
end

--- Biomes du serveur (core.registered_biomes) : altitudes, sol et roche, index de recherche par nom.
local function index_biomes()
	M.biomes, M.biome_index = {}, search.new()
	local names = {}
	for key, def in pairs(core.registered_biomes or {}) do
		local name = tostring(def.name or key)
		local nodes = { def.node_top, def.node_filler, def.node_stone }
		local secret = M.is_secret(name)
		for _, n in ipairs(nodes) do
			if type(n) == "string" and M.is_secret(resolve(n)) then secret = true end
		end
		if not secret then names[#names + 1] = name end
		M.biomes[name] = def
	end
	table.sort(names)
	for _, name in ipairs(names) do
		local mod, b = name:match("^([^:]+):(.+)$")
		M.biome_index:add(name, { { (b or name):gsub("_", " "), 2 }, { mod or "", 0.5 } })
	end
	M.biome_index:finalize()
end

--- Construit l'index du registre (à appeler dans register_on_mods_loaded).
function M.build()
	M.index, M.items, M.drops_from, M.old_names = search.new(), {}, {}, {}
	-- anciens noms (alias) : « darkage:ors_cobble » -> brique de grès rouge ; cherchables et cités
	local aliases = {}
	for alias in pairs(core.registered_aliases or {}) do aliases[#aliases + 1] = alias end
	table.sort(aliases)
	for _, alias in ipairs(aliases) do
		local target, item = resolve(alias), alias:match(":(.+)$")
		if item and target ~= alias then
			M.old_names[target] = M.old_names[target] or {}
			table.insert(M.old_names[target], (item:gsub("_", " ")))
		end
	end
	local names = {}
	for name, def in pairs(core.registered_items) do
		if name ~= "" and name:find(":", 1, true) and name ~= "air" and name ~= "ignore" then
			local hidden = def.groups and (def.groups.not_in_creative_inventory or 0) > 0
			if not M.is_secret(name) and (not hidden or core.get_all_craft_recipes(name)) then
				names[#names + 1] = name
			end
		end
	end
	table.sort(names)
	for _, name in ipairs(names) do
		local def = core.registered_items[name]
		local en, fr = M.names(name)
		local mod, item = name:match("^([^:]+):(.+)$")
		local old = table.concat(M.old_names[name] or {}, " ", 1, math.min(2, #(M.old_names[name] or {})))
		M.index:add(name, { { en, 2 }, { fr or "", 2 }, { item:gsub("_", " "), 1 }, { old, 1 }, { mod, 0.3 } })
		M.items[#M.items + 1] = name
		for _, d in ipairs(drop_names(def.drop)) do
			d = resolve(d)
			if d ~= name and not M.is_secret(d) then
				M.drops_from[d] = M.drops_from[d] or {}
				table.insert(M.drops_from[d], name)
			end
		end
	end
	M.index:finalize()
	index_ores()
	index_biomes()
	core.log("action", ("[chester] registre indexé : %d objets"):format(#M.items))
	return #M.items
end

--- Objets les plus pertinents : { { name = …, score = … }, … }. opts.boost_mods = { mod = true } (fiches trouvées).
function M.find(question, opts)
	opts = opts or {}
	if not M.index then return {} end
	local boost_mods = opts.boost_mods or {}
	local groups = M.index:query(question)
	local exact = {}   -- termes cherchés : un objet dont l'identifiant est exactement l'un d'eux passe devant
	for _, g in ipairs(groups) do
		for term, w in pairs(g.alts) do if w >= 0.9 then exact[term] = true end end
	end
	local relative = opts.relative or 0.4
	local results = M.index:search(groups, {
		min_ratio = relative,
		boost = function(doc)
			if not doc.mod then   -- calculé une fois par objet, pas à chaque question
				local mod, item = doc.payload:match("^([^:]+):(.+)$")
				doc.mod, doc.item_norm = mod, chester.text.normalize(item)
			end
			local b = boost_mods[doc.mod] and 1.2 or 1
			if exact[doc.item_norm] then b = b * 1.5 end
			return b
		end,
	})
	local out, seen = {}, {}
	local best = results[1] and results[1].score or 0
	-- identifiants exacts « mod:objet » tapés par le joueur (alias compris) : en tête, quel que soit le score
	for id in question:lower():gmatch("[%w_]+:[%w_]+") do
		id = resolve(id)
		if core.registered_items[id] and not M.is_secret(id) and not seen[id] and #out < (opts.max or 6) then
			seen[id] = true
			out[#out + 1] = { name = id, score = math.max(best, 1) }
		end
	end
	if best < (opts.min_score or 0.5) then return out end
	for _, r in ipairs(results) do
		if #out >= (opts.max or 6) or r.score < best * relative then break end
		if not seen[r.doc.payload] then out[#out + 1] = { name = r.doc.payload, score = r.score } end
	end
	return out
end

--- Ligne de contexte d'un objet : libellé, identifiant, ancien nom, recettes, origine (bloc miné, génération).
function M.describe_item(name)
	local line = "- " .. M.label(name) .. " (" .. name .. ")"
	local old = M.old_names[name]
	if old then line = line .. " [ancien nom : " .. table.concat(old, ", ", 1, math.min(2, #old)) .. "]" end
	local parts = M.recipes(name, 2)
	local spawns = M.spawns and M.spawns[name]
	if spawns then parts[#parts + 1] = "généré naturellement " .. table.concat(spawns, " ; ") end
	local from = M.drops_from[name]
	if from then
		local list = {}
		for i = 1, math.min(2, #from) do
			local where = M.spawns and M.spawns[from[i]]
			list[i] = M.label(from[i]) .. (where and (" (généré " .. where[1] .. ")") or "")
		end
		parts[#parts + 1] = "s'obtient en minant : " .. table.concat(list, ", ")
	end
	if #parts > 0 then line = line .. " : " .. table.concat(parts, " | ") end
	return line
end

-- Mots qui annoncent une question de lieu ou de profondeur : seuls ceux-là font citer des biomes.
local PLACE_WORDS = {}
for w in ("biome biomes couche couches strate strates profondeur profondeurs profond profonde niveau niveaux "
		.. "souterrain souterraine caverne cavernes grotte grottes altitude layer layers depth deep underground "
		.. "cave caves cavern caverns level"):gmatch("%S+") do
	PLACE_WORDS[w] = true
end

--- Altitudes citées dans la question (« -4000 », « - 3000 », « 10 000 ») : liste de nombres.
local function altitudes(question)
	local out = {}
	for sign, num in question:gsub("(%d) (%d%d%d)", "%1%2"):gmatch("(%-?)%s*(%d+)") do
		local n = tonumber(num)
		if n and n >= 10 and n <= 31000 then out[#out + 1] = sign == "-" and -n or n end
	end
	return out
end

--- Biomes pertinents pour une question de lieu ou de profondeur : { "- forsaken desert under (everness) : …", … }.
--- Un biome dont les altitudes contiennent celle de la question passe devant.
function M.find_biomes(question, max)
	if not M.biome_index then return {} end
	local asks_place = false
	for _, w in ipairs(text.tokens(question)) do
		if PLACE_WORDS[w] then asks_place = true end
	end
	local ys = altitudes(question)
	if not asks_place and #ys == 0 then return {} end
	local results = M.biome_index:search(M.biome_index:query(question), {
		min_ratio = 0.5,
		boost = function(doc)
			local def = M.biomes[doc.payload]
			for _, y in ipairs(ys) do
				if y >= (tonumber(def.y_min) or -31000) and y <= (tonumber(def.y_max) or 31000) then return 1.5 end
			end
			return 1
		end,
	})
	local out = {}
	for i = 1, math.min(max or 4, #results) do
		local name = results[i].doc.payload
		local def = M.biomes[name]
		local soil = type(def.node_top) == "string" and core.registered_items[resolve(def.node_top)]
			and ("sol : " .. M.label(resolve(def.node_top)) .. " ; ") or ""
		local stone = resolve(def.node_stone or "mapgen_stone")
		stone = core.registered_items[stone] and M.label(stone) or "Stone"
		out[i] = "- " .. biome_label(name) .. " : " .. y_range(def.y_min, def.y_max) .. " ; " .. soil
			.. "roche : " .. stone
	end
	return out
end

return M
