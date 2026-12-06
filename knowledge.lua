-- Base de connaissances : charge knowledge/<catégorie>/*.md (format : skill knowledge-base), découpe chaque fiche en
-- paragraphes et construit deux index : fiches (titre, mots:, intertitres) et paragraphes (intertitre, texte).
-- Le score d'un paragraphe combine les deux, pour qu'une question en anglais (« rules ») trouve une fiche française
-- par ses mots-clés bilingues.
local search = chester.search

local M = { fiches = {}, paragraphs = {}, players = {} }

local CATEGORY_LABEL = {
	lore = "Lore (fiction)", regles = "Règles", tutoriels = "Tutoriel", mods = "Mod", joueurs = "Joueur",
	lieux = "Lieu", constructions = "Construction",
}

local function parse(path, category)
	local f = io.open(path, "r")
	if not f then return nil end
	local content = f:read("*a")
	f:close()
	local header, body = content:match("^%-%-%-\n(.-)\n%-%-%-\n(.*)$")
	if not header then
		core.log("warning", "[chester] fiche sans en-tête ignorée : " .. path)
		return nil
	end
	local meta = {}
	for line in header:gmatch("[^\n]+") do
		local k, v = line:match("^(%w+):%s*(.-)%s*$")
		if k then meta[k] = v end
	end
	local fiche = {
		path = path, category = category, title = meta.titre or path:match("([^/]+)%.md$"),
		words = meta.mots or "", mods = {}, fiction = meta.fiction == "oui" or category == "lore", paragraphs = {},
		-- « poids: » : une fiche de synthèse (règles en bref…) passe devant les pages détaillées qu'elle résume
		weight = math.min(math.max(tonumber(meta.poids) or 1, 0.5), 2),
	}
	for m in (meta.mods or ""):gmatch("[%w_]+") do fiche.mods[#fiche.mods + 1] = m end
	local heading, headings = "", {}
	for block in (body .. "\n\n"):gmatch("(.-)\n%s*\n") do
		block = block:gsub("^%s+", ""):gsub("%s+$", "")
		-- intertitre seul, ou collé au paragraphe qui le suit (ligne vide oubliée après « ## … »)
		local h, rest = block:match("^##+%s*([^\n]-)%s*\n(.*)$")
		if not h then h = block:match("^##+%s*([^\n]-)%s*$") end
		if h then
			heading = h
			headings[#headings + 1] = h
			block = rest and rest:gsub("^%s+", "") or ""
		end
		if block ~= "" and not block:find("^Ce lore est une fiction") then
			fiche.paragraphs[#fiche.paragraphs + 1] = { fiche = fiche, heading = heading, text = block:gsub("\n", " ") }
		end
	end
	fiche.headings = table.concat(headings, " ")
	return fiche
end

--- Charge toutes les fiches de `dir` (une sous-dossier par catégorie) et construit les index.
function M.load(dir)
	M.fiches, M.paragraphs, M.players = {}, {}, {}
	local keep = chester.text.CRAFT_WORDS
	M.fiche_index, M.par_index = search.new({ keep = keep }), search.new({ keep = keep })
	local categories = core.get_dir_list(dir, true) or {}
	table.sort(categories)
	for _, cat in ipairs(categories) do
		local files = core.get_dir_list(dir .. "/" .. cat, false) or {}
		table.sort(files)
		for _, name in ipairs(files) do
			if name:match("%.md$") then
				local fiche = parse(dir .. "/" .. cat .. "/" .. name, cat)
				local secret = false
				for _, m in ipairs(fiche and fiche.mods or {}) do
					if chester.config.hidden_mods[m] then secret = true end   -- surprise : jamais dévoilée
				end
				if fiche and #fiche.paragraphs > 0 and not secret then
					table.insert(M.fiches, fiche)
					fiche.id = #M.fiches
					if cat == "joueurs" then M.players[name:match("^utilisateurs_(.+)%.md$") or ""] = fiche end
					M.fiche_index:add(fiche, { { fiche.title, 2 }, { fiche.words, 1 }, { fiche.headings, 0.5 } })
					for i, p in ipairs(fiche.paragraphs) do
						p.rank = i
						table.insert(M.paragraphs, p)
						M.par_index:add(p, { { p.heading, 1.5 }, { p.text, 1 } })
					end
				end
			end
		end
	end
	M.fiche_index:finalize()
	M.par_index:finalize()
	core.log("action", ("[chester] base de connaissances : %d fiches, %d paragraphes"):format(#M.fiches,
		#M.paragraphs))
	return #M.fiches
end

--- Meilleurs paragraphes pour une question : { { paragraph = p, score = s }, … } (au plus opts.max, 3 par fiche).
function M.find(question, opts)
	opts = opts or {}
	local max, per_fiche = opts.max or 5, opts.per_fiche or 3
	if not M.par_index then return {} end
	local par_results = M.par_index:search(M.par_index:query(question))
	local fiche_results = M.fiche_index:search(M.fiche_index:query(question))
	-- scores de fiches ramenés à l'échelle des paragraphes : la meilleure fiche vaut le meilleur paragraphe
	local top_par = par_results[1] and par_results[1].score or 0
	local top_fiche = fiche_results[1] and fiche_results[1].score or 0
	local scale = (top_fiche > 0) and (math.max(top_par, top_fiche) / top_fiche) or 0
	local fiche_scores = {}
	for _, r in ipairs(fiche_results) do fiche_scores[r.doc.payload] = r.score * scale end
	-- fiche complète : ses mots-clés couvrent tous les mots de la question (au moins 2 ; un manquant toléré dès 3).
	-- Les autres fiches qui n'en couvrent qu'une partie perdent leur bonus de fiche et doivent atteindre 60 % du
	-- meilleur score ; la fiche complète en tête fournit un paragraphe de plus. « profondeur des dimants » : la fiche
	-- des minerais a les deux mots, celle du sous-marin Nautilus seulement « profondeur » -> le Nautilus n'est plus
	-- ramené.
	local fiche_query = M.fiche_index:query(question)
	local complete = {}
	for _, r in ipairs(fiche_results) do
		-- un mot manquant toléré dès 3 mots
		local need = #fiche_query >= 3 and #fiche_query - 1 or #fiche_query
		if #fiche_query >= 2 and r.matched >= need then complete[r.doc.payload] = true end
	end
	local top = fiche_results[1] and fiche_results[1].doc.payload
	local strict = top and complete[top]
	local function partial(fiche) return strict and not complete[fiche] end
	local scored = {}
	for _, r in ipairs(par_results) do
		local p = r.doc.payload
		local bonus = partial(p.fiche) and 0 or (fiche_scores[p.fiche] or 0)
		scored[p] = r.score + bonus
	end
	-- une fiche trouvée par ses mots-clés seulement : ses premiers paragraphes la présentent
	for fiche, s in pairs(fiche_scores) do
		for i = 1, math.min(2, #fiche.paragraphs) do
			local p = fiche.paragraphs[i]
			scored[p] = math.max(scored[p] or 0, 0.9 * s)
		end
	end
	local list = {}
	for p, s in pairs(scored) do list[#list + 1] = { paragraph = p, score = s * p.fiche.weight } end
	table.sort(list, function(a, b)
		if math.abs(a.score - b.score) > 1e-9 then return a.score > b.score end
		local pa, pb = a.paragraph, b.paragraph
		if pa.fiche.path ~= pb.fiche.path then return pa.fiche.path < pb.fiche.path end
		return pa.rank < pb.rank
	end)
	local out, count = {}, {}
	local best = list[1] and list[1].score or 0
	if best < (opts.min_score or 1.0) then return out end
	local relative = opts.relative or 0.35
	for _, e in ipairs(list) do
		if #out >= max or e.score < best * relative then break end
		local f = e.paragraph.fiche
		if partial(f) and e.score < best * math.max(relative, 0.6) then
			e = nil -- fiche partielle trop faible face à une fiche complète
		end
		if e and (count[f] or 0) < ((strict and f == top) and per_fiche + 1 or per_fiche) then
			count[f] = (count[f] or 0) + 1
			out[#out + 1] = e
		end
	end
	return out
end

-- Un mot de la phrase correspond-il à l'un des termes (à une lettre près : « amethyst » / « améthystes ») ?
local function matches(w, terms)
	if terms[w] then return true end
	for t in pairs(terms) do
		if #t >= 5 and chester.text.distance(w, t, 1) <= 1 then return true end
	end
	return false
end

-- Première phrase d'une fiche qui contient l'un des termes (formes normalisées), ou nil.
local function sentence_with(fiche, terms)
	for _, p in ipairs(fiche.paragraphs) do
		for sentence in (p.text .. " "):gmatch("[^.!?]+[.!?]?%s") do
			for _, w in ipairs(chester.text.terms(sentence, chester.text.CRAFT_WORDS)) do
				if matches(w, terms) then
					sentence = sentence:gsub("^%s+", ""):gsub("%s+$", "")
					return chester.text.utf8_cut(sentence, 260)
				end
			end
		end
	end
end

--- Autres fiches qui parlent du même mot, absentes du contexte : une phrase chacune, pour que le modèle voie qu'un
--- nom désigne plusieurs choses (l'améthyste des géodes, des anneaux, des cavernes) et puisse demander laquelle.
--- Seulement pour les questions courtes (1 ou 2 mots significatifs), où l'ambiguïté se pose.
--- { { fiche = f, text = phrase }, … } (au plus `max`, 3 par défaut).
function M.others(question, found, max)
	if not M.par_index then return {} end
	local groups = M.par_index:query(question)
	local fq = M.fiche_index:query(question)
	if #groups == 0 or #groups > 2 or #fq == 0 then return {} end
	local terms = {}
	for _, g in ipairs(groups) do
		for t in pairs(g.alts) do terms[t] = true end
	end
	local shown, out = {}, {}
	for _, e in ipairs(found) do shown[e.paragraph.fiche] = true end
	for _, r in ipairs(M.fiche_index:search(fq)) do
		if #out >= (max or 3) then break end
		local f = r.doc.payload
		if not shown[f] and r.matched >= #fq and f.category ~= "joueurs"
			and f.category ~= "constructions" then
			local sentence = sentence_with(f, terms)
			if sentence then
				out[#out + 1] = { fiche = f, text = sentence }
				shown[f] = true
			end
		end
	end
	return out
end

--- Fiche principale d'un joueur d'après son pseudo (knowledge/joueurs/utilisateurs_<pseudo>.md), ou nil.
function M.player(name)
	return M.players[name:lower()]
end

--- Libellé d'une catégorie (« Lore (fiction) », « Mod », « Lieu »…).
function M.category_label(cat)
	return CATEGORY_LABEL[cat] or cat
end

--- Étiquette d'un paragraphe pour le contexte : « [Lore (fiction) — Village Beauvallon › Les constructions] ».
function M.label(p)
	local label = (CATEGORY_LABEL[p.fiche.category] or p.fiche.category) .. " — " .. p.fiche.title
	if p.heading ~= "" then label = label .. " › " .. p.heading end
	return "[" .. label .. "]"
end

--- Fiches de mods liées aux paragraphes trouvés (pour relier la question au registre).
--- Seuls les `max` meilleurs paragraphes comptent (2 par défaut) : une fiche vaguement liée ne doit pas faire passer
--- les objets de son mod devant l'objet demandé (vu avec « barrière en bois » -> fiche des portes -> portillons).
function M.linked_mods(found, max)
	local mods = {}
	for i = 1, math.min(max or 2, #found) do
		for _, m in ipairs(found[i].paragraph.fiche.mods) do mods[m] = true end
	end
	return mods
end

return M
