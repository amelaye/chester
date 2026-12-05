-- Traitement du texte : normalisation (casse, accents, pluriels, lettres doublées), clé phonétique, distance
-- d'édition, mots vides FR/EN, nettoyage des entrées joueurs et des sorties du modèle. Logique pure, sans moteur.
local M = {}

-- Lettres accentuées UTF-8 (minuscules et majuscules) -> ASCII minuscule.
local ACCENTS = {}
do
	local pairs_list = {
		{ "àâäáãåÀÂÄÁÃÅ", "a" }, { "çÇ", "c" }, { "éèêëÉÈÊË", "e" }, { "îïíìÎÏÍÌ", "i" },
		{ "ôöóòõÔÖÓÒÕ", "o" }, { "ùûüúÙÛÜÚ", "u" }, { "ÿŸ", "y" }, { "ñÑ", "n" }, { "œŒ", "oe" }, { "æÆ", "ae" },
	}
	for _, p in ipairs(pairs_list) do
		for ch in p[1]:gmatch("[\192-\255][\128-\191]*") do ACCENTS[ch] = p[2] end
	end
end

--- Retire les séquences d'échappement du moteur (couleurs, traductions) : « \27(c@#ff0000) », « \27E »…
function M.strip_escapes(s)
	s = tostring(s or ""):gsub("\27%([^)]*%)", ""):gsub("\27.", "")
	return s
end

--- Minuscules ASCII sans accents (les autres caractères non ASCII sont conservés tels quels).
function M.fold(s)
	s = tostring(s or ""):gsub("[\192-\255][\128-\191]*", function(ch) return ACCENTS[ch] or ch end)
	return (s:lower())
end

-- Verbes à particule anglais faits de deux mots vides : sans eux, « how do I get on a train » se réduit à « train ».
local PHRASAL = { get = { on = "board", onto = "board", off = "alight" } }

--- Mots bruts (repliés), dans l'ordre, sans filtrage (verbes à particule regroupés en un mot).
function M.tokens(s)
	local out, prev = {}, nil
	for w in M.fold(M.strip_escapes(s)):gmatch("[a-z0-9]+") do
		local merged = prev and PHRASAL[prev] and PHRASAL[prev][w]
		if merged then out[#out] = merged else out[#out + 1] = w end
		prev = not merged and w or nil
	end
	return out
end

-- Réduit les lettres répétées (« verrouille » -> « verouile ») ; les motifs Lua n'ont pas de « %1+ ».
local function squeeze(w)
	local prev
	repeat
		prev = w
		w = w:gsub("(%a)%1", "%1")
	until w == prev
	return w
end
M.squeeze = squeeze

--- Forme normalisée d'un mot replié : lettres doublées réduites, pluriel simple retiré.
function M.normalize(w)
	w = squeeze(w)
	-- pluriel : « s » final, ou « x » des pluriels en -aux / -eux / -oux (pas « trex », « box »…)
	if #w > 3 and (w:sub(-1) == "s" or w:match("[aeo]ux$")) then w = w:sub(1, -2) end
	-- infinitif en -er des mots longs : « commencer » = « commence » = « commencé » (accents déjà repliés),
	-- « pecher » = « peche » ; pas les mots courts (« fer », « mer », « acier », « hiver »)
	if #w >= 6 and w:sub(-2) == "er" then w = w:sub(1, -2) end
	return w
end

--- Clé phonétique (approximative, surtout pour le français) d'un mot normalisé : « bateau » et « bato », « seau »
--- et « sot », « diamant » et « diamand » ont la même clé.
function M.phonetic(w)
	w = w:gsub("ph", "f"):gsub("sh", "ch"):gsub("eau", "o"):gsub("au", "o"):gsub("qu", "k"):gsub("ck", "k")
	w = w:gsub("c([aou])", "k%1"):gsub("g([ei])", "j%1"):gsub("ai", "e"):gsub("ei", "e"):gsub("y", "i")
	w = w:gsub("e[rz]$", "e"):gsub("et$", "e")
	if #w > 2 then w = w:gsub("[estdx]$", "") end
	return squeeze(w)
end

--- Distance d'édition (Damerau-Levenshtein restreinte) ; s'arrête dès que `max` est dépassé (renvoie max + 1).
function M.distance(a, b, max)
	local la, lb = #a, #b
	if math.abs(la - lb) > max then return max + 1 end
	local prev2, prev = {}, {}
	for j = 0, lb do prev[j] = j end
	for i = 1, la do
		local cur = { [0] = i }
		local row_min = i
		local ca = a:byte(i)
		for j = 1, lb do
			local cb = b:byte(j)
			local cost = (ca == cb) and 0 or 1
			local v = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
			if i > 1 and j > 1 and ca == b:byte(j - 1) and a:byte(i - 1) == cb then
				v = math.min(v, prev2[j - 2] + 1)
			end
			cur[j] = v
			if v < row_min then row_min = v end
		end
		if row_min > max then return max + 1 end
		prev2, prev = prev, cur
	end
	return prev[lb]
end

--- Nombre d'erreurs tolérées pour un mot de cette longueur.
function M.tolerance(len)
	if len <= 3 then return 0 elseif len <= 7 then return 1 end
	return 2
end

-- Mots vides (français, anglais, langage SMS) : ignorés par la recherche.
local STOP_LIST = [[
le la les l un une des du de d et ou a au aux en dans sur sous pour par avec sans ce c ca cet cette ces se sa son
ses mon ma mes ton ta tes leur leurs qui que qu quoi koi kwa quel quelle quels quelles comment coment komen commant
koment combien pourquoi quand est es sont suis etre ai as avoir fait fais fai fe faire fair faut peut peux pouvoir
il elle on je j jai tu t nous vous ils elles y lui moi toi me m te ne n pas plus tres bien tout tous toute toutes
stp svp sil plait merci alors donc mais trouver trouve obtenir obtien recette recete recettes craft crafter crafte
fabriquer fabrique avoir veux voudrais dire sais connais chester ya il y serveur jeu
the a an of and to in on at for with without is are was be been do does did done i you he she it we they me my
your how what whats where when why which who can could should would please pls plz make made craft crafting recipe
recipes recipie recipy get got need want this that these those there here from by about some any one just tell
server game
]]
local STOP = {}
for w in STOP_LIST:gmatch("%S+") do STOP[w] = true; STOP[M.normalize(w)] = true end
M.STOP = STOP

--- Mot vide ? `keep` (facultatif) : mots vides à conserver quand même (ex. « recette » pour la base de connaissances).
function M.is_stop(w, keep)
	return STOP[w] == true and not (keep and keep[w])
end

--- Termes indexables d'un texte : mots repliés, sans mots vides (sauf `keep`), normalisés.
function M.terms(s, keep)
	local out = {}
	for _, w in ipairs(M.tokens(s)) do
		if not M.is_stop(w, keep) then
			local n = M.normalize(w)
			if not M.is_stop(n, keep) and #n > 0 then out[#out + 1] = n end
		end
	end
	return out
end

-- Vocabulaire de la fabrication : bruit pour le registre (toutes les recettes répondraient), mais vrai sujet pour la
-- base de connaissances (« comment voir les recettes » -> guide de fabrication).
M.CRAFT_WORDS = {}
for w in ("recette recete recettes recipe recipes recipie recipy craft crafter crafte crafting fabriquer fabrique")
		:gmatch("%S+") do
	M.CRAFT_WORDS[w] = true
	M.CRAFT_WORDS[M.normalize(w)] = true
end

--- Coupe une chaîne UTF-8 à `n` octets au plus sans casser de caractère.
function M.utf8_cut(s, n)
	if #s <= n then return s end
	local cut = s:sub(1, n)
	local i = #cut
	while i > 0 do
		local b = cut:byte(i)
		if b < 0x80 then break end
		if b >= 0xC0 then
			local need = b >= 0xF0 and 4 or (b >= 0xE0 and 3 or 2)
			if #cut - i + 1 < need then cut = cut:sub(1, i - 1) end
			break
		end
		i = i - 1
	end
	return cut
end

local function squash(s)
	s = M.strip_escapes(s)
	s = s:gsub("[%z\1-\31\127]", " ")
	s = s:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
	return s
end

--- Question d'un joueur : séquences et caractères de contrôle retirés, espaces réduits, longueur bornée.
function M.clean_question(s, max)
	return M.utf8_cut(squash(s), max or 300)
end

--- Réponse du modèle avant publication : une seule ligne, sans séquences ni caractères de contrôle, ne commence pas
--- par « / », longueur bornée (coupure en fin de phrase si possible).
function M.clean_answer(s, max)
	max = max or 500
	s = squash(s):gsub("^[/%s]+", "")
	if #s <= max then return s end
	local cut = M.utf8_cut(s, max)
	local last = 0
	for pos in cut:gmatch("()[%.!?]%s") do last = pos end
	if last > max * 0.5 then return cut:sub(1, last) end
	local space = cut:match(".*()%s")
	if space and space > max * 0.5 then cut = cut:sub(1, space - 1) end
	return cut .. "…"
end

return M
