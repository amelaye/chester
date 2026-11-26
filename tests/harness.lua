-- Mini-framework de tests simulés : describe / it / assertions / bugs connus.
local Mock = require("tests.mock_core")

local T = { results = { passed = 0, failed = 0, known = 0, failures = {} }, Mock = Mock }
local current = ""

function T.describe(name, fn)
	current = name
	io.write("  ", name, "\n")
	fn()
end

local function run_case(label, fn)
	local ok, err = xpcall(fn, debug.traceback)
	return ok, err
end

function T.it(label, fn)
	local ok, err = run_case(label, fn)
	if ok then
		T.results.passed = T.results.passed + 1
		io.write("    ok      ", label, "\n")
	else
		T.results.failed = T.results.failed + 1
		io.write("    ÉCHEC   ", label, "\n")
		table.insert(T.results.failures, current .. " › " .. label .. "\n" .. tostring(err))
	end
end

-- Bug connu : le test décrit le comportement CORRECT. Tant qu'il échoue, il est signalé « connu » sans faire échouer
-- la suite. S'il passe, le bug est corrigé : la suite échoue pour qu'on remplace known_bug par it.
function T.known_bug(label, fn)
	local ok, err = run_case(label, fn)
	if ok then
		T.results.failed = T.results.failed + 1
		io.write("    CORRIGÉ ", label, "\n")
		table.insert(T.results.failures, current .. " › " .. label
			.. "\nce bug connu est corrigé : remplacer T.known_bug par T.it (et mettre à jour docs/PLAN.md)")
	else
		T.results.known = T.results.known + 1
		io.write("    connu   ", label, "\n")
		if os.getenv("CHESTER_TEST_VERBOSE") then
			io.write("            → ", (tostring(err):match("^[^\n]*")), "\n")
		end
	end
end

local function fmt(v)
	if type(v) == "string" then return ("%q"):format(v) end
	return tostring(v)
end

function T.eq(actual, expected, msg)
	if actual ~= expected then
		error((msg and (msg .. " : ") or "") .. "attendu " .. fmt(expected) .. ", obtenu " .. fmt(actual), 2)
	end
end

function T.ok(v, msg)
	if not v then error(msg or "condition fausse", 2) end
	return v
end

function T.contains(haystack, needle, msg)
	if type(haystack) ~= "string" or not haystack:find(needle, 1, true) then
		error((msg and (msg .. " : ") or "") .. fmt(needle) .. " absent de " .. fmt(haystack), 2)
	end
end

function T.not_contains(haystack, needle, msg)
	if type(haystack) == "string" and haystack:find(needle, 1, true) then
		error((msg and (msg .. " : ") or "") .. fmt(needle) .. " présent dans " .. fmt(haystack), 2)
	end
end

-- Environnement prêt à l'emploi : un petit registre « default » réaliste et un faux Groq.
--   opts.groq(req, body) -> contenu de la réponse (texte) ou { code = 500 } ; par défaut : « default » pour la
--   requête de détection des mods, sinon une réponse fixe.
function T.env(opts)
	opts = opts or {}
	local settings = opts.settings or {
		chester_groq_url = "http://fake-groq/v1/chat/completions",
		chester_groq_api_key = "test-key",
	}
	local env = Mock.new({ settings = settings, mobs = opts.mobs, http = opts.http, mods = opts.mods,
		player_lang = opts.player_lang, translations = opts.translations })
	env:node("default:torch", { description = "Torch" }, { "default:coal_lump", "group:stick" })
	env:node("default:stone_with_iron", { description = "Iron Ore" })
	env:node("default:wood", { description = "Apple Wood Planks" }, { "default:tree" })
	env:node("default:tree", { description = "Apple Tree" })
	env:craftitem("default:coal_lump", { description = "Coal Lump" })
	env:craftitem("default:steel_ingot", { description = "Steel Ingot" })
	env:craftitem("default:stick", { description = "Stick" }, { "group:wood" })
	env:tool("default:sword_steel", { description = "Steel Sword" },
		{ "default:steel_ingot", "default:steel_ingot", "group:stick" })
	for _, f in ipairs(opts.setup or {}) do f(env) end

	env.http_handler = function(req)
		local body = env.core.parse_json(req.post_data or "") or {}
		local system, user = "", ""
		for _, m in ipairs(body.messages or {}) do
			if m.role == "system" then system = system .. m.content end
			if m.role == "user" then user = user .. m.content end
		end
		local reply
		if req.url and req.url:find("chester_api.php", 1, true) then
			reply = opts.php and opts.php(req) or { code = 0, succeeded = false }
		elseif opts.groq then
			reply = opts.groq(req, body, system, user)
		elseif system:find("retourne UNIQUEMENT les noms de mods", 1, true) then
			reply = "default"
		else
			reply = "Reponse factice."
		end
		if type(reply) == "table" then
			return { succeeded = reply.succeeded ~= false and (reply.code or 0) > 0, code = reply.code or 0,
				data = reply.data or "" }
		end
		return { succeeded = true, code = 200, data = Mock.groq_body(reply) }
	end
	env:load()
	return env
end

-- Requêtes Groq envoyées (corps décodés), dans l'ordre.
function T.groq_requests(env)
	local t = {}
	for _, req in ipairs(env.http_requests) do
		if not (req.url or ""):find("chester_api.php", 1, true) then
			t[#t + 1] = { req = req, body = env.core.parse_json(req.post_data or "") or {} }
		end
	end
	return t
end

function T.system_prompt(body)
	for _, m in ipairs(body.messages or {}) do
		if m.role == "system" then return m.content end
	end
	return ""
end

return T
