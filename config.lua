-- Réglages (minetest.conf, documentés dans settingtypes.txt) et limites.
local s = core.settings

local function num(key, default, min, max)
	local v = tonumber(s:get(key) or "") or default
	if min and v < min then v = min end
	if max and v > max then v = max end
	return v
end

-- Mods cachés : leurs objets n'entrent jamais dans le contexte (surprises du serveur, décision du 2026-11-29).
local function set_of(list)
	local out = {}
	for m in list:gmatch("[%w_]+") do out[m] = true end
	return out
end

return {
	hidden_mods = set_of(s:get("chester_hidden_mods") or "friandises,paleocave"),
	groq_url = s:get("chester_groq_url") or "https://api.groq.com/openai/v1/chat/completions",
	groq_model = s:get("chester_groq_model") or "llama-3.3-70b-versatile",
	groq_api_key = s:get("chester_groq_api_key") or "",
	groq_timeout = num("chester_groq_timeout", 15, 3, 60),
	max_tokens = num("chester_max_tokens", 300, 50, 1000),
	max_question = num("chester_max_question_length", 300, 50, 1000),
	max_answer = num("chester_max_answer_length", 500, 100, 2000),
	cooldown = num("chester_cooldown", 2, 0, 60),
	max_per_minute = num("chester_max_questions_per_minute", 30, 1, 600),
	context_budget = num("chester_context_budget", 6000, 1000, 20000),
}
