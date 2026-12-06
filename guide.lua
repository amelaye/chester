-- Le Guide de Chester : toute la base de connaissances (knowledge/*.md) avec une recherche tolérante aux fautes et des
-- onglets par catégorie. Il s'ouvre par son bouton dans l'inventaire (Unified Inventory), sur sa couverture (Chester
-- en buste) ; l'icône en haut à gauche y ramène.
-- Textures : tools/make_textures.py. Texte des fiches : échappé (hypertexte puis formspec) ; saisie du joueur :
-- bornée, jamais interprétée.
local text, knowledge = chester.text, chester.knowledge
local S = core.get_translator("chester")

local M = {}
local FORMNAME = "chester:guide"
local MAX_QUERY = 60
local MAX_RESULTS = 120

-- Onglets : identifiant de catégorie (knowledge/<catégorie>/), clé du bouton, libellé.
local TABS = {
	{ cat = "", key = "all", label = S("Tout") },
	{ cat = "mods", key = "mods", label = S("Mods") },
	{ cat = "lieux", key = "lieux", label = S("Lieux") },
	{ cat = "constructions", key = "constructions", label = S("Bâtiments") },
	{ cat = "joueurs", key = "joueurs", label = S("Joueurs") },
	{ cat = "lore", key = "lore", label = S("Lore") },
	{ cat = "regles", key = "regles", label = S("Règles") },
	{ cat = "tutoriels", key = "tutoriels", label = S("Tutos") },
}

-- Boutons au style d'onglet de cuir (pas l'icône : sans style, elle reste une simple image cliquable).
local TAB_BUTTONS = { "search" }
for _, t in ipairs(TABS) do TAB_BUTTONS[#TAB_BUTTONS + 1] = "tab_" .. t.key end

-- Couleurs (parchemin) : encre brune, violet de Chester, or.
local INK, PURPLE, SEPIA, GOLD = "#3b2410", "#6a2391", "#8a6a3a", "#b98a25"

local state = {}   -- joueur -> { cat, query, results = { index de fiche }, sel }

local function lang_of(name)
	local info = core.get_player_information and core.get_player_information(name)
	return info and info.lang_code or ""
end

-- Texte traduit côté serveur dans la langue du client (le texte entre ensuite dans de l'hypertexte).
local function tr(name, s)
	local lang = lang_of(name)
	if core.get_translated_string then return core.get_translated_string(lang ~= "" and lang or "fr", s) end
	return s
end

local function ht_escape(s)
	s = tostring(s or "")
	if core.hypertext_escape then return core.hypertext_escape(s) end
	return (s:gsub("[\\<>]", { ["\\"] = "\\\\", ["<"] = "\\<", [">"] = "\\>" }))
end

-- Texte brut -> hypertexte -> élément de formspec.
local function esc(s) return core.formspec_escape(ht_escape(s)) end

--- Fiches à afficher : toutes celles de la catégorie (ordre alphabétique) ou, avec une recherche, les plus
--- pertinentes (titre et mots-clés de la fiche + meilleur paragraphe).
function M.results(query, cat)
	local fiches = knowledge.fiches
	local out = {}
	if query == "" then
		for i, f in ipairs(fiches) do
			if cat == "" or f.category == cat then out[#out + 1] = i end
		end
		table.sort(out, function(a, b)
			return text.fold(fiches[a].title) < text.fold(fiches[b].title)
		end)
		return out
	end
	if not knowledge.fiche_index then return out end
	local score = {}
	for _, r in ipairs(knowledge.fiche_index:search(knowledge.fiche_index:query(query))) do
		score[r.doc.payload] = r.score
	end
	local best_par = {}
	for _, r in ipairs(knowledge.par_index:search(knowledge.par_index:query(query))) do
		local f = r.doc.payload.fiche
		if r.score > (best_par[f] or 0) then best_par[f] = r.score end
	end
	for f, s in pairs(best_par) do score[f] = (score[f] or 0) + 0.5 * s end
	local list = {}
	for f, s in pairs(score) do
		if cat == "" or f.category == cat then list[#list + 1] = { f = f, s = s } end
	end
	table.sort(list, function(a, b)
		if math.abs(a.s - b.s) > 1e-9 then return a.s > b.s end
		return a.f.id < b.f.id
	end)
	for i = 1, math.min(MAX_RESULTS, #list) do out[i] = list[i].f.id end
	return out
end

--- Texture de la couverture : en anglais pour un client anglais, sinon en français (comme les textes du guide).
function M.cover_texture(name)
	return lang_of(name):sub(1, 2) == "en" and "chester_guide_cover_en.png" or "chester_guide_cover.png"
end

-- Page de droite sans fiche choisie : la couverture, et deux lignes pour s'en servir.
local function cover(name)
	local caption = ("<global halign=center valign=middle color=%s>%s\n<i><style color=%s>%s</style></i>"):format(
		INK, esc(tr(name, S("Écris un mot dans la recherche (les fautes ne me font pas peur), ou choisis un onglet, puis "
			.. "clique sur une fiche dans la liste."))),
		SEPIA, esc(tr(name, S("Une question précise ? Écris « chester » suivi de ta question dans le chat."))))
	return "image[9.43,0.85;6,7.5;" .. M.cover_texture(name) .. "]"
		.. "hypertext[7.75,8.5;9.35,1.8;cover;" .. caption .. "]"
end

-- Page d'une fiche : titre, catégorie, intertitres et paragraphes.
local function fiche_page(name, f)
	local lines = {
		("<global margin=14 color=%s valign=top>"):format(INK),
		("<center><big><b><style color=%s>%s</style></b></big></center>"):format(PURPLE, esc(f.title)),
		("<center><i><style color=%s>%s</style></i></center>"):format(SEPIA,
			esc(knowledge.category_label(f.category))),
	}
	if f.category == "lore" then
		lines[#lines + 1] = ("<center><i><style color=%s>%s</style></i></center>"):format(SEPIA,
			esc(tr(name, S("Ce lore est une fiction : les personnages ne sont pas les vraies personnes."))))
	end
	local heading = ""
	for _, p in ipairs(f.paragraphs) do
		if p.heading ~= heading and p.heading ~= "" then
			lines[#lines + 1] = ""
			lines[#lines + 1] = ("<b><style color=%s>%s</style></b>"):format(PURPLE, esc(p.heading))
		end
		heading = p.heading
		lines[#lines + 1] = ""
		lines[#lines + 1] = esc(p.text)
	end
	return table.concat(lines, "\n")
end

-- Liste cliquable des fiches (liens hypertexte « f<index> »).
local function list_page(name, st)
	local lines = {
		("<global margin=8 color=%s valign=top>"):format(INK),
		("<tag name=action color=%s hovercolor=%s>"):format(PURPLE, GOLD),
	}
	if st.query ~= "" then
		lines[#lines + 1] = ("<i><style color=%s>%s</style></i>"):format(SEPIA,
			esc(tr(name, S("@1 résultat(s) pour « @2 »", tostring(#st.results), st.query))))
	else
		lines[#lines + 1] = ("<i><style color=%s>%s</style></i>"):format(SEPIA,
			esc(tr(name, S("@1 fiche(s)", tostring(#st.results)))))
	end
	if #st.results == 0 then
		lines[#lines + 1] = ""
		lines[#lines + 1] = esc(tr(name, S("Rien trouvé… Essaie un autre mot ou l'onglet « Tout ».")))
	end
	for _, id in ipairs(st.results) do
		local f = knowledge.fiches[id]
		local title = esc(f.title)
		if id == st.sel then
			lines[#lines + 1] = ("<style color=%s>▸</style> <b><action name=f%d>%s</action></b>"):format(GOLD, id, title)
		else
			lines[#lines + 1] = ("<style color=%s>•</style> <action name=f%d>%s</action>"):format(GOLD, id, title)
		end
	end
	return table.concat(lines, "\n")
end

--- Formspec complet du guide pour ce joueur.
function M.formspec(name)
	local st = state[name]
	local fs = {
		"formspec_version[6]",
		"size[18,11]",
		"no_prepend[]",
		"bgcolor[#00000099;true]",
		"background9[0,0;18,11;chester_guide_bg.png;false;24]",
		"style[" .. table.concat(TAB_BUTTONS, ",") .. ";border=false;textcolor=#f6e7c1;bgimg=chester_guide_tab.png;"
			.. "bgimg_middle=4;bgimg_pressed=chester_guide_tab_active.png]",
		"image_button[0.75,0.6;1.3,1.3;chester_guide.png;home;;false;false]",
		"tooltip[home;" .. core.formspec_escape(tr(name, S("Retour à la couverture"))) .. "]",
		("hypertext[2.2,0.62;5.2,1.3;title;<global valign=middle color=%s><big><b>%s</b></big>\n"
			.. "<style color=%s>%s</style>]"):format(INK, esc(tr(name, S("Le Guide de Chester"))), SEPIA,
			esc(tr(name, S("@1 fiches pour tout savoir", tostring(#knowledge.fiches))))),
		"background9[0.75,2.05;4.7,0.8;chester_guide_page.png;false;10]",
		"style[q;border=false;textcolor=" .. INK .. "]",
		"field[0.85,2.05;4.55,0.8;q;;" .. core.formspec_escape(st.query) .. "]",
		"field_close_on_enter[q;false]",
		"button[5.55,2.05;1.6,0.8;search;" .. core.formspec_escape(tr(name, S("Chercher"))) .. "]",
	}
	for i, t in ipairs(TABS) do
		local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
		local field = "tab_" .. t.key
		if st.cat == t.cat then
			fs[#fs + 1] = "style[" .. field .. ";bgimg=chester_guide_tab_active.png;textcolor=" .. INK .. "]"
		end
		fs[#fs + 1] = ("button[%.2f,%.2f;1.55,0.6;%s;%s]"):format(0.75 + col * 1.6, 3.05 + row * 0.7, field,
			core.formspec_escape(tr(name, t.label)))
	end
	fs[#fs + 1] = "background9[0.75,4.6;6.4,5.85;chester_guide_page.png;false;10]"
	fs[#fs + 1] = "hypertext[0.9,4.7;6.1,5.65;list;" .. list_page(name, st) .. "]"
	fs[#fs + 1] = "background9[7.5,0.6;9.85,9.85;chester_guide_page.png;false;10]"
	local f = st.sel and knowledge.fiches[st.sel]
	fs[#fs + 1] = f and ("hypertext[7.7,0.8;9.45,9.45;page;" .. fiche_page(name, f) .. "]") or cover(name)
	return table.concat(fs)
end

local function refresh(st)
	st.results = M.results(st.query, st.cat)
end

--- Ouvre le guide (état gardé d'une ouverture à l'autre pendant la session).
function M.open(player)
	if not (player and player.is_player and player:is_player()) then return end
	local name = player:get_player_name()
	if not state[name] then
		state[name] = { cat = "", query = "", results = {} }
		refresh(state[name])
	end
	core.show_formspec(name, FORMNAME, M.formspec(name))
end

core.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= FORMNAME then return false end
	local name = player:get_player_name()
	local st = state[name]
	if not st or fields.quit then return true end
	if type(fields.q) == "string" then
		local q = text.utf8_cut((fields.q:gsub("%c", " ")), MAX_QUERY)
		st.query = q:gsub("^%s+", ""):gsub("%s+$", "")
	end
	for _, t in ipairs(TABS) do
		if fields["tab_" .. t.key] then st.cat = t.cat end
	end
	local id = type(fields.list) == "string" and tonumber(fields.list:match("^action:f(%d+)$"))
	if id and knowledge.fiches[id] then st.sel = id end
	if fields.home then st.sel = nil end
	refresh(st)
	core.show_formspec(name, FORMNAME, M.formspec(name))
	return true
end)

core.register_on_leaveplayer(function(player)
	state[player:get_player_name()] = nil
end)

-- Bouton dans l'inventaire (Unified Inventory), comme le livre des animaux d'animalworld.
local ui = core.get_modpath("unified_inventory") and rawget(_G, "unified_inventory")
if ui and ui.register_button then
	ui.register_button("chester_guide", {
		type = "image",
		image = "chester_guide.png",
		tooltip = S("Le Guide de Chester"),
		action = function(player) M.open(player) end,
	})
end

return M
