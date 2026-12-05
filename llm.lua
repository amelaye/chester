-- Client Groq (API compatible OpenAI) : une requête asynchrone, délai borné, erreurs gérées, réponse nettoyée.
-- La clé API n'apparaît jamais dans un journal.
local text, config = chester.text, chester.config

local M = {}
local http

-- Modèles qui « réfléchissent » avant de répondre (gpt-oss) : réflexion courte, et des tokens réservés pour elle,
-- car elle est décomptée de max_completion_tokens (sans marge, la réponse arriverait vide).
local REASONING_TOKENS = 500

local function reasoning_model(model)
	return model:find("gpt-oss", 1, true) ~= nil
end

--- À appeler depuis init.lua avec le résultat de core.request_http_api() (nil si secure.http_mods l'interdit).
function M.init(http_api)
	http = http_api
	if not http then
		core.log("error", "[chester] API HTTP non disponible : ajouter chester à secure.http_mods dans minetest.conf "
			.. "(réponses de repli uniquement)")
	elseif config.groq_api_key == "" then
		core.log("error", "[chester] clé API Groq absente (réglage chester_groq_api_key) : réponses de repli "
			.. "uniquement (key missing)")
	end
end

function M.available()
	return http ~= nil and config.groq_api_key ~= ""
end

--- Corps JSON de la requête. core.write_json écrit tout nombre Lua en décimal (« 300.0 ») alors que l'API attend des
--- entiers : les champs numériques sont écrits à la main, le texte (modèle, messages) par core.write_json.
function M.body(messages)
	local model = config.groq_model
	local reasoning = reasoning_model(model)
	local fields = {
		'"model":' .. core.write_json(model),
		('"max_completion_tokens":%d'):format(math.floor(config.max_tokens) + (reasoning and REASONING_TOKENS or 0)),
		'"temperature":0.3',
		'"messages":' .. core.write_json(messages),
	}
	if reasoning then fields[#fields + 1] = '"reasoning_effort":"low"' end
	return "{" .. table.concat(fields, ",") .. "}"
end

-- Raison donnée par l'API quand elle refuse une requête (modèle retiré, paramètre invalide…) : nettoyée et tronquée.
local function api_error(data)
	if type(data) ~= "string" or data:sub(1, 1) ~= "{" then return "" end
	local ok, parsed = pcall(core.parse_json, data)
	local msg = ok and type(parsed) == "table" and type(parsed.error) == "table" and parsed.error.message
	if type(msg) ~= "string" then return "" end
	return " : " .. text.clean_answer(msg, 200)
end

--- Envoie une question. callback(true, réponse_nettoyée) ou callback(false, raison).
--- history (facultatif) : échange précédent { { role = "user"|"assistant", content = … }, … } placé avant la question
--- (suite d'une question de précision de Chester).
function M.ask(system, question, callback, history)
	if not M.available() then return callback(false, "indisponible") end
	local messages = { { role = "system", content = system } }
	for _, m in ipairs(history or {}) do messages[#messages + 1] = { role = m.role, content = m.content } end
	messages[#messages + 1] = { role = "user", content = question }
	http.fetch({
		url = config.groq_url,
		method = "POST",
		timeout = config.groq_timeout,
		post_data = M.body(messages),
		extra_headers = { "Content-Type: application/json", "Authorization: Bearer " .. config.groq_api_key },
	}, function(res)
		if not res.succeeded or res.code ~= 200 then
			core.log("warning", ("[chester] Groq : échec (code %s%s)%s"):format(tostring(res.code),
				res.timeout and ", délai dépassé" or "", api_error(res.data)))
			return callback(false, "http " .. tostring(res.code))
		end
		local ok, data = pcall(core.parse_json, res.data or "")
		local choice = ok and type(data) == "table" and type(data.choices) == "table" and data.choices[1]
		local content = type(choice) == "table" and type(choice.message) == "table" and choice.message.content
		if type(content) ~= "string" then
			core.log("warning", "[chester] Groq : réponse illisible")
			return callback(false, "format")
		end
		local answer = text.clean_answer(content, config.max_answer)
		if answer == "" then
			core.log("warning", "[chester] Groq : réponse vide" .. (choice.finish_reason == "length"
				and " (tokens épuisés : augmenter chester_max_tokens)" or ""))
			return callback(false, "vide")
		end
		callback(true, answer)
	end)
end

return M
