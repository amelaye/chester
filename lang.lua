-- Détection de la langue d'une question (français / anglais). Chester répond dans la langue de la question.
-- Ordre : mots outils et accents du texte, puis mots du lexique, puis langue du client du joueur, puis français.
local text, search = chester.text, chester.search

local M = {}

local FR = {}
for w in ([[le la les un une des du de au aux est sont je tu comment coment komen commant koment pourquoi quoi koi
kwa quel quelle ou avec pour dans c ca cest stp svp merci recette recete faire fait fais fai fe peux peut mon ma mes
ton ta qui que trouver jai pas il elle nous vous quand combien sil plait bonjour salut]]):gmatch("%S+") do
	FR[w] = true
end
local EN = {}
for w in ([[the how what whats where why which is are do does i you make get recipe recipie recipy please pls plz can
my your of to with this have has hello hi tell who when much many]]):gmatch("%S+") do
	EN[w] = true
end

-- Mots identiques dans les deux langues : aucun indice.
local NEUTRAL = { tnt = true, ok = true, mese = true, lol = true, chester = true }

--- Scores (français, anglais) d'un texte.
function M.scores(question)
	local fr, en = 0, 0
	question = tostring(question):gsub("[%w_]+:[%w_]+", " ")   -- identifiants « mod:objet » : anglais, pas la langue
	if question:find("[\195][\160-\191]") then fr = fr + 2 end   -- lettres accentuées (à … ÿ)
	for _, w in ipairs(text.tokens(question)) do
		if NEUTRAL[w] then -- luacheck: ignore 542
		elseif FR[w] then fr = fr + 1 elseif EN[w] then en = en + 1
		else
			local n = text.normalize(w)
			local in_fr = search.lexicon_fr and search.lexicon_fr[n]
			local in_en = search.lexicon_en and search.lexicon_en[n]
			if in_fr and not in_en then fr = fr + 1 elseif in_en and not in_fr then en = en + 1 end
		end
	end
	return fr, en
end

--- Langue du client d'un joueur connecté ("fr", "en", "de"…), nil s'il n'est pas connecté.
--- Le moteur n'a pas de traduction anglaise (l'anglais est sa langue source) : un client en anglais envoie un
--- `lang_code` vide (ou "LANG_CODE"), jamais "en".
function M.client(player_name)
	local info = player_name and core.get_player_information and core.get_player_information(player_name)
	if not info then return nil end
	local code = info.lang_code or ""
	if code == "" or code == "LANG_CODE" then return "en" end
	return code
end

--- "fr" ou "en" selon la langue du client : français pour un client français (ou un joueur inconnu), anglais pour
--- tous les autres (Chester ne parle que ces deux langues).
function M.for_client(player_name)
	local code = M.client(player_name)
	if not code or code:sub(1, 2) == "fr" then return "fr" end
	return "en"
end

--- "fr" ou "en". `player_name` (facultatif) : langue du client en cas d'égalité.
function M.detect(question, player_name)
	local fr, en = M.scores(question)
	if fr > en then return "fr" elseif en > fr then return "en" end
	return M.for_client(player_name)
end

return M
