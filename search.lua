-- Index inversé générique avec classement BM25, et construction de requêtes tolérantes :
-- mot exact, synonymes et traductions FR <-> EN (lexique), correction des fautes (distance d'édition) et clé
-- phonétique. Utilisé pour la base de connaissances (knowledge.lua) et le registre du jeu (registry_context.lua).
local text = chester.text

local M = {}

local K1, B = 1.2, 0.75
local W_EXACT, W_LEXICON, W_PHONETIC, W_FUZZY = 1.0, 0.9, 0.7, 0.6

-- Lexique normalisé : forme normalisée -> { formes normalisées liées }, dans les deux sens.
local related = {}
local lexicon_fr = {}   -- clés françaises (pour la détection de langue et la correction des fautes)
local lexicon_en = {}   -- mots anglais du lexique
local lexicon_by_len, lexicon_phon   -- vocabulaire du lexique par longueur et par clé phonétique (calculé à la demande)

local function link(a, b)
	if a == b then return end
	related[a] = related[a] or {}
	related[a][b] = true
end

function M.load_lexicon(lex)
	related, lexicon_fr, lexicon_en = {}, {}, {}
	lexicon_by_len, lexicon_phon = nil, nil
	for fr, ens in pairs(lex.fr_en or {}) do
		local f = text.normalize(text.fold(fr))
		lexicon_fr[f] = true
		for _, en in ipairs(ens) do
			for _, e in ipairs(text.tokens(en)) do
				e = text.normalize(e)
				lexicon_en[e] = true
				link(f, e); link(e, f)
			end
		end
	end
	for word, syns in pairs(lex.en_syn or {}) do
		local w = text.normalize(text.fold(word))
		lexicon_en[w] = true
		for _, s in ipairs(syns) do
			s = text.normalize(text.fold(s))
			link(w, s); link(s, w)
		end
	end
	M.lexicon_fr, M.lexicon_en = lexicon_fr, lexicon_en
end

-- Index ------------------------------------------------------------------------------------------------------------
local Index = {}
Index.__index = Index

--- Nouvel index. opts.keep = { mot = true } : mots vides à indexer et chercher quand même (text.CRAFT_WORDS…).
function M.new(opts)
	return setmetatable({ docs = {}, postings = {}, n = 0, total = 0, by_len = {}, phon = {},
		keep = opts and opts.keep }, Index)
end

--- Ajoute un document : `fields` = liste de { texte, poids }. Renvoie l'enregistrement du document.
function Index:add(payload, fields)
	local tf, len = {}, 0
	for _, f in ipairs(fields) do
		for _, w in ipairs(text.terms(f[1] or "", self.keep)) do
			tf[w] = (tf[w] or 0) + f[2]
			len = len + f[2]
		end
	end
	local doc = { payload = payload, len = math.max(len, 1), id = #self.docs + 1 }   -- id : ordre d'ajout (tri)
	self.docs[#self.docs + 1] = doc
	self.n = self.n + 1
	self.total = self.total + doc.len
	for w, c in pairs(tf) do
		local p = self.postings[w]
		if not p then
			p = {}
			self.postings[w] = p
		end
		p[#p + 1] = { doc, c }
	end
	return doc
end

--- À appeler après le dernier ajout : longueur moyenne, vocabulaire par longueur, clés phonétiques.
function Index:finalize()
	self.avg = self.n > 0 and self.total / self.n or 1
	self.by_len, self.phon = {}, {}
	for w in pairs(self.postings) do
		local l = #w
		self.by_len[l] = self.by_len[l] or {}
		table.insert(self.by_len[l], w)
		local k = text.phonetic(w)
		if #k >= 2 then
			self.phon[k] = self.phon[k] or {}
			table.insert(self.phon[k], w)
		end
	end
end

function Index:has(term) return self.postings[term] ~= nil end

-- Empreinte d'un mot : ensemble des lettres présentes (bits). Une faute (substitution, ajout, suppression,
-- inversion) change au plus 2 bits : si les empreintes diffèrent de plus de 2 × max bits, la distance d'édition
-- dépasse forcément max et on évite de la calculer (filtre sans perte ; ~10 fois moins de calculs de distance).
-- Les empreintes du vocabulaire sont gardées (SIG) ; celles des mots des joueurs ne sont jamais mises en cache.
local bit = rawget(_G, "bit")
local SIG = {}

local function signature(w)
	local s = 0
	for i = 1, #w do s = bit.bor(s, bit.lshift(1, w:byte(i) % 31)) end
	return s
end

local function too_far(ws, cand, max)
	if not bit then return false end
	local cs = SIG[cand]
	if not cs then cs = signature(cand); SIG[cand] = cs end
	local x, n = bit.bxor(ws, cs), 0
	while x ~= 0 do
		x = bit.band(x, x - 1)
		n = n + 1
		if n > 2 * max then return true end
	end
	return false
end

local function fuzzy_candidates(vocab_by_len, w, max)
	local out = {}
	local ws = bit and signature(w)
	for l = #w - max, #w + max do
		for _, cand in ipairs(vocab_by_len[l] or {}) do
			if not too_far(ws, cand, max) and text.distance(w, cand, max) <= max then out[#out + 1] = cand end
		end
	end
	return out
end

local function lexicon_vocab()
	if not lexicon_by_len then
		lexicon_by_len, lexicon_phon = {}, {}
		for w in pairs(lexicon_fr) do
			lexicon_by_len[#w] = lexicon_by_len[#w] or {}
			table.insert(lexicon_by_len[#w], w)
			local k = text.phonetic(w)
			lexicon_phon[k] = lexicon_phon[k] or {}
			table.insert(lexicon_phon[k], w)
		end
	end
	return lexicon_by_len, lexicon_phon
end

--- Requête pour CET index : une entrée par mot significatif de la question, avec ses variantes pondérées.
--- { { word = "fer", alts = { ["fer"] = 1, ["iron"] = 0.9, ["steel"] = 0.9 } }, … }
function Index:query(question)
	local groups = {}
	for _, raw in ipairs(text.tokens(question)) do
		if not text.is_stop(raw, self.keep) then
			local w = text.normalize(raw)
			if not text.is_stop(w, self.keep) then
				local alts = {}
				local function add(term, weight)
					if self.postings[term] and (alts[term] or 0) < weight then alts[term] = weight end
				end
				local function add_related(term, weight)
					for r in pairs(related[term] or {}) do add(r, weight) end
				end
				add(w, W_EXACT)
				add_related(w, W_LEXICON)
				local known = self.postings[w] or related[w]
				if not known then
					-- fautes : vocabulaire de l'index puis clés du lexique (français), puis phonétique
					local max = text.tolerance(#w)
					if max > 0 then
						for _, c in ipairs(fuzzy_candidates(self.by_len, w, max)) do add(c, W_FUZZY) end
					end
					local lex_len, lex_phon = lexicon_vocab()
					if #w >= 3 then
						for _, c in ipairs(fuzzy_candidates(lex_len, w, math.max(max, 1))) do
							add_related(c, W_FUZZY * W_LEXICON)
						end
					end
					local k = text.phonetic(w)
					if #k >= 2 then
						for _, c in ipairs(self.phon[k] or {}) do add(c, W_PHONETIC) end
						for _, lw in ipairs(lex_phon[k] or {}) do add_related(lw, W_PHONETIC * W_LEXICON) end
					end
				end
				if next(alts) then groups[#groups + 1] = { word = w, alts = alts } end
			end
		end
	end
	return groups
end

--- Classement BM25. Pour chaque mot de la question, seule la meilleure variante compte (pas de double comptage
--- de « fer » via « iron » ET « steel »). Renvoie { { doc = …, score = …, matched = n }, … } trié.
--- opts.boost(doc) -> multiplicateur facultatif ; opts.min_ratio : voir plus bas.
function Index:search(groups, opts)
	opts = opts or {}
	local scores, matched = {}, {}
	for _, g in ipairs(groups) do
		local best = {}
		for term, weight in pairs(g.alts) do
			local p = self.postings[term]
			local idf = math.log(1 + (self.n - #p + 0.5) / (#p + 0.5))
			for _, e in ipairs(p) do
				local doc, c = e[1], e[2]
				local s = idf * c * (K1 + 1) / (c + K1 * (1 - B + B * doc.len / self.avg)) * weight
				if s > (best[doc] or 0) then best[doc] = s end
			end
		end
		for doc, s in pairs(best) do
			scores[doc] = (scores[doc] or 0) + s
			matched[doc] = (matched[doc] or 0) + 1
		end
	end
	local out, top = {}, 0
	for doc, s in pairs(scores) do
		if opts.boost then s = s * opts.boost(doc) end
		if s > top then top = s end
		out[#out + 1] = { doc = doc, score = s, matched = matched[doc] }
	end
	-- opts.min_ratio : résultats sous min_ratio × meilleur score écartés AVANT le tri (milliers d'objets possibles)
	if (opts.min_ratio or 0) > 0 then
		local kept = {}
		for _, r in ipairs(out) do
			if r.score >= top * opts.min_ratio then kept[#kept + 1] = r end
		end
		out = kept
	end
	-- tri déterministe : score, puis ordre d'ajout
	table.sort(out, function(a, b)
		if math.abs(a.score - b.score) > 1e-9 then return a.score > b.score end
		return a.doc.id < b.doc.id
	end)
	return out
end

return M
