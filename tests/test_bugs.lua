-- Non-régression des bugs de docs/PLAN.md (Bxx). Un bug encore ouvert s'écrit T.known_bug (comportement correct
-- attendu) ; une fois corrigé, il devient T.it et reste ici pour qu'il ne revienne pas.
local T = ...

local function prompt_of_last(env)
	local reqs = T.groq_requests(env)
	return T.system_prompt(reqs[#reqs].body), reqs
end

T.describe("recherche de contexte", function()
	T.it("B01 les mots courts (fer, or, bois) sont traduits et cherchés", function()
		T.env()
		T.contains(chester.context.build("ou est le fer ?"), "default:stone_with_iron")
		T.contains(chester.context.build("bois"), "default:wood")
	end)

	T.it("B02 les mots accentués (épée) sont reconnus", function()
		T.env()
		T.contains(chester.context.build("comment faire une épée"), "default:sword_steel")
	end)

	T.it("B03 le contexte ne contient pas d'objets sans rapport (pas de 40 objets du mod au hasard)", function()
		local env = T.env({ setup = { function(e)
			for i = 1, 60 do e:node("default:filler_" .. i, { description = "Filler " .. i }) end
		end } })
		env:say("alice", "chester comment fabriquer une torche ?")
		env:step(1)
		local prompt = prompt_of_last(env)
		T.contains(prompt, "default:torch")
		T.not_contains(prompt, "default:filler_")
	end)

	T.it("B14 la recette « inverse » (bloc d'or à partir de dalles) n'est pas présentée en premier", function()
		local env = T.env({ setup = { function(e)
			e:craftitem("default:gold_ingot", { description = "Gold Ingot" })
			e:node("stairs:slab_goldblock", { description = "Gold Block Slab" })
			e:node("default:goldblock", { description = "Gold Block" })
			e.core.crafts["default:goldblock"] = {
				{ method = "normal", width = 1, items = { "stairs:slab_goldblock", "stairs:slab_goldblock" },
					output = "default:goldblock" },
				{ method = "normal", width = 3, output = "default:goldblock", items = {
					"default:gold_ingot", "default:gold_ingot", "default:gold_ingot", "default:gold_ingot",
					"default:gold_ingot", "default:gold_ingot", "default:gold_ingot", "default:gold_ingot",
					"default:gold_ingot" } },
			}
		end } })
		local line = chester.registry.describe_item("default:goldblock")
		T.contains(line, "Gold Ingot")
		T.not_contains(line, "Gold Block Slab")
		T.ok(env, "env")
	end)
end)

T.describe("appels réseau", function()
	T.it("B04 un seul appel Groq par question", function()
		local env = T.env()
		env:say("alice", "chester comment fabriquer une torche ?")
		env:step(1)
		T.eq(#T.groq_requests(env), 1)
	end)

	T.it("B05 aucune API externe autre que Groq (plus d'API PHP)", function()
		local env = T.env({ groq = function() return { code = 500 } end })
		env:say("alice", "chester une question")
		env:step(2)
		for _, req in ipairs(env.http_requests) do T.not_contains(req.url, "chester_api.php") end
	end)

	T.it("B06 sans clé API, Chester n'appelle pas Groq et le journalise", function()
		local env = T.env({ settings = { chester_groq_url = "http://fake-groq/v1/chat/completions" } })
		env:say("alice", "chester une question")
		env:step(1)
		T.eq(#T.groq_requests(env), 0, "aucune requête sans clé")
		T.ok(#env:logs_matching("clé", "error") >= 1, "erreur journalisée")
		T.ok(env:find_message("Oups"), "le joueur reçoit une réponse de repli")
	end)

	T.it("B07 la question envoyée au modèle est tronquée (≤ 300 caractères)", function()
		local env = T.env()
		env:say("alice", "chester " .. ("a"):rep(5000))
		env:step(1)
		for _, r in ipairs(T.groq_requests(env)) do
			for _, msg in ipairs(r.body.messages) do
				if msg.role == "user" then T.ok(#msg.content <= 300, "question de " .. #msg.content .. " caractères") end
			end
		end
	end)

	T.it("B15 budget de tokens écrit en entier (core.write_json écrirait 300.0), réflexion courte pour gpt-oss", function()
		local env = T.env()
		env:say("alice", "chester torche")
		env:step(1)
		local _, reqs = prompt_of_last(env)
		local raw = reqs[1].req.post_data
		T.contains(raw, '"max_completion_tokens":800,', "300 pour la réponse + 500 pour la réflexion, entier")
		T.contains(raw, '"reasoning_effort":"low"', "modèle gpt-oss : réflexion courte")
		T.eq(reqs[1].body.max_tokens, nil, "max_tokens (déprécié) n'est plus envoyé")
		local llama = T.env({ settings = { chester_groq_url = "http://fake-groq/v1/chat/completions",
			chester_groq_api_key = "test-key", chester_groq_model = "llama-3.3-70b-versatile" } })
		llama:say("alice", "chester torche")
		llama:step(1)
		local _, lreqs = prompt_of_last(llama)
		T.contains(lreqs[1].req.post_data, '"max_completion_tokens":300,', "autre modèle : pas de marge")
		T.not_contains(lreqs[1].req.post_data, "reasoning_effort", "autre modèle : pas d'effort de réflexion")
	end)
end)

T.describe("sortie dans le chat", function()
	T.it("B08 la réponse du modèle est nettoyée (pas de séquence de couleur ni de saut de ligne)", function()
		local env = T.env({ groq = function() return "\27(c@#ff0000)[Serveur] Tu es banni.\nLigne 2" end })
		env:say("alice", "chester salut")
		env:step(1)
		local m = T.ok(env:find_message("banni"), "réponse publiée")
		T.not_contains(m.text, "\27(c@#ff0000)")
		T.not_contains(m.text, "\n")
	end)

	T.it("B09 une réponse trop longue est tronquée (≤ 500 caractères)", function()
		local env = T.env({ groq = function() return ("bla "):rep(1000) end })
		env:say("alice", "chester salut")
		env:step(1)
		local m = T.ok(env:find_message("bla bla"), "réponse publiée")
		T.ok(#m.plain <= 520, "réponse de " .. #m.plain .. " caractères")
	end)

	T.it("une réponse qui commence par « / » ne ressemble pas à une commande", function()
		local env = T.env({ groq = function() return "/grant alice privs" end })
		env:say("alice", "chester salut")
		env:step(1)
		local m = T.ok(env:find_message("grant"), "réponse publiée")
		T.not_contains(m.plain, "] /grant")
	end)
end)

T.describe("langues", function()
	T.it("B19 une question en anglais demande une réponse en anglais", function()
		local env = T.env()
		env:say("alice", "chester how do I make a torch?")
		env:step(1)
		local prompt = prompt_of_last(env)
		T.contains(prompt, "English")
		T.not_contains(prompt, "TOUJOURS en francais")
	end)

	T.it("une question en français garde une réponse en français", function()
		local env = T.env()
		env:say("alice", "chester comment fabriquer une torche ?")
		env:step(1)
		T.contains(prompt_of_last(env), "Réponds en français.")
	end)
end)

T.describe("PNJ", function()
	T.it("B10 un joueur qui creuse près de Chester sans le frapper n'est pas expulsé", function()
		local env = T.env()
		env:spawn("chester:chester_npc")
		env:join("alice", { dig = true })
		env:step(15)
		T.eq(#env.kicked, 0, "joueurs expulsés")
	end)

	T.it("B10 les vrais coups (do_punch) sont comptés : avertissement, puis expulsion au 10e", function()
		local env = T.env()
		local def = T.ok(env.mobs["chester:chester_npc"], "PNJ enregistré")
		T.ok(type(def.do_punch) == "function", "do_punch défini")
		local _, ent = env:spawn("chester:chester_npc")
		local bob = env:join("bob")
		local dir = { x = 0, y = 0, z = 1 }
		for i = 1, 9 do
			T.eq(def.do_punch(ent, bob, 1, {}, dir, 1), false, "coup " .. i .. " sans dégâts")
			if i == 1 then T.ok(env:find_message("Arrête de me taper", "bob"), "avertissement au 1er coup") end
			env:step(1.1)
		end
		T.eq(#env.kicked, 0, "pas d'expulsion avant le 10e coup")
		def.do_punch(ent, bob, 1, {}, dir, 1)
		T.eq(#env.kicked, 1, "expulsion au 10e coup")
		T.eq(env.kicked[1].name, "bob")
	end)

	T.it("B10 des coups en rafale (même seconde) ne comptent qu'une fois", function()
		local env = T.env()
		local def = env.mobs["chester:chester_npc"]
		local _, ent = env:spawn("chester:chester_npc")
		local bob = env:join("bob")
		for _ = 1, 20 do def.do_punch(ent, bob, 1, {}, {}, 1) end
		T.eq(#env.kicked, 0)
		T.eq(chester.npc.hits.bob, 1)
	end)

	T.it("B11 aucun parcours de toutes les entités ni de tous les joueurs à chaque pas serveur", function()
		local env = T.env()
		T.eq(#env.core.registered_globalsteps, 0, "globalsteps enregistrés par chester")
		for _, f in ipairs({ "init.lua", "npc.lua", "chat.lua" }) do
			local src = io.open(T.Mock.ROOT .. "/" .. f):read("*a")
			T.not_contains(src, "luaentities", "parcours de luaentities dans " .. f)
		end
	end)
end)

T.describe("empaquetage", function()
	T.it("B12 mobs est une dépendance facultative dans mod.conf", function()
		local conf = io.open(T.Mock.ROOT .. "/mod.conf"):read("*a")
		local depends = conf:match("\ndepends%s*=%s*([^\n]*)") or ""
		T.not_contains(depends, "mobs")
		T.contains(conf:match("optional_depends%s*=%s*([^\n]*)") or "", "mobs")
	end)
end)
