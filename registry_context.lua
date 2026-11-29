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

--- Construit l'index du registre (à appeler dans register_on_mods_loaded).
function M.build()
	M.index, M.items, M.drops_from = search.new(), {}, {}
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
		M.index:add(name, { { en, 2 }, { fr or "", 2 }, { item:gsub("_", " "), 1 }, { mod, 0.3 } })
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

--- Ligne de contexte d'un objet : libellé, identifiant, recettes, origine.
function M.describe_item(name)
	local line = "- " .. M.label(name) .. " (" .. name .. ")"
	local parts = M.recipes(name, 2)
	local from = M.drops_from[name]
	if from then
		local labels = {}
		for i = 1, math.min(2, #from) do labels[i] = M.label(from[i]) end
		parts[#parts + 1] = "s'obtient en minant : " .. table.concat(labels, ", ")
	end
	if #parts > 0 then line = line .. " : " .. table.concat(parts, " | ") end
	return line
end

return M
