-- Client Groq (API compatible OpenAI) : une requête asynchrone, délai borné, erreurs gérées, réponse nettoyée.
-- La clé API n'apparaît jamais dans un journal.
local text, config = chester.text, chester.config

local M = {}
local http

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

--- Envoie une question. callback(true, réponse_nettoyée) ou callback(false, raison).
--- history (facultatif) : échange précédent { { role = "user"|"assistant", content = … }, … } placé avant la question
--- (suite d'une question de précision de Chester).
function M.ask(system, question, callback, history)
	if not M.available() then return callback(false, "indisponible") end
	local messages = { { role = "system", content = system } }
	for _, m in ipairs(history or {}) do messages[#messages + 1] = { role = m.role, content = m.content } end
	messages[#messages + 1] = { role = "user", content = question }
	local body = core.write_json({
		model = config.groq_model,
		max_tokens = config.max_tokens,
		temperature = 0.3,
		messages = messages,
	})
	http.fetch({
		url = config.groq_url,
		method = "POST",
		timeout = config.groq_timeout,
		post_data = body,
		extra_headers = { "Content-Type: application/json", "Authorization: Bearer " .. config.groq_api_key },
	}, function(res)
		if not res.succeeded or res.code ~= 200 then
			core.log("warning", ("[chester] Groq : échec (code %s%s)"):format(tostring(res.code),
				res.timeout and ", délai dépassé" or ""))
			return callback(false, "http " .. tostring(res.code))
		end
		local ok, data = pcall(core.parse_json, res.data or "")
		local content = ok and type(data) == "table" and type(data.choices) == "table" and data.choices[1]
			and type(data.choices[1].message) == "table" and data.choices[1].message.content
		if type(content) ~= "string" then
			core.log("warning", "[chester] Groq : réponse illisible")
			return callback(false, "format")
		end
		local answer = text.clean_answer(content, config.max_answer)
		if answer == "" then return callback(false, "vide") end
		callback(true, answer)
	end)
end

return M
