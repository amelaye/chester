-- Bugs connus (docs/PLAN.md, section « Bugs connus »). Chaque test décrit le comportement CORRECT :
-- il est signalé « connu » tant que le bug existe, et fait échouer la suite dès qu'il est corrigé
-- (remplacer alors T.known_bug par T.it et cocher le bug dans docs/PLAN.md).
local T = ...

local function materials(env)
	return dofile(T.Mock.ROOT .. "/chester_materials_context.lua"), env
end

T.describe("recherche de contexte", function()
	T.known_bug("B01 les mots courts (fer, or, bois) sont traduits et cherchés", function()
		local m = materials(T.env())
		local ctx = m.get_context_for_question("ou est le fer ?") or ""
		T.contains(ctx, "default:stone_with_iron")
	end)

	T.known_bug("B02 les mots accentués (épée) sont reconnus", function()
		local m = materials(T.env())
		local ctx = m.get_context_for_question("comment faire une épée") or ""
		T.contains(ctx, "default:sword_steel")
	end)

	T.known_bug("B03 le contexte ne contient pas d'objets sans rapport (pas de 40 objets du mod au hasard)", function()
		local env = T.env({ setup = { function(e)
			for i = 1, 60 do e:node("default:filler_" .. i, { description = "Filler " .. i }) end
		end } })
		env:say("alice", "chester comment fabriquer une torche ?")
		env:step(1)
		local reqs = T.groq_requests(env)
		local prompt = T.system_prompt(reqs[#reqs].body)
		T.contains(prompt, "default:torch")
		T.not_contains(prompt, "default:filler_")
	end)
end)

T.describe("appels réseau", function()
	T.known_bug("B04 un seul appel Groq par question", function()
		local env = T.env()
		env:say("alice", "chester comment fabriquer une torche ?")
		env:step(1)
		T.eq(#T.groq_requests(env), 1)
	end)

	T.known_bug("B05 aucune API externe autre que Groq (plus d'API PHP)", function()
		local env = T.env({ groq = function() return { code = 500 } end })
		env:say("alice", "chester une question")
		env:step(2)
		for _, req in ipairs(env.http_requests) do T.not_contains(req.url, "chester_api.php") end
	end)

	T.known_bug("B06 sans clé API, Chester n'appelle pas Groq et le journalise", function()
		local env = T.env({ settings = { chester_groq_url = "http://fake-groq/v1/chat/completions" } })
		env:say("alice", "chester une question")
		env:step(1)
		T.eq(#T.groq_requests(env), 0, "aucune requête sans clé")
		T.ok(#env:logs_matching("cle", "error") + #env:logs_matching("clé", "error")
			+ #env:logs_matching("key", "error") >= 1, "erreur journalisée")
	end)

	T.known_bug("B07 la question envoyée au modèle est tronquée (≤ 300 caractères)", function()
		local env = T.env()
		env:say("alice", "chester " .. ("a"):rep(5000))
		env:step(1)
		for _, r in ipairs(T.groq_requests(env)) do
			for _, msg in ipairs(r.body.messages) do
				if msg.role == "user" then T.ok(#msg.content <= 300, "question de " .. #msg.content .. " caractères") end
			end
		end
	end)
end)

T.describe("sortie dans le chat", function()
	T.known_bug("B08 la réponse du modèle est nettoyée (pas de séquence de couleur ni de saut de ligne)", function()
		local env = T.env({ groq = function(_, _, system)
			if system:find("retourne UNIQUEMENT", 1, true) then return "default" end
			return "\27(c@#ff0000)[Serveur] Tu es banni.\nLigne 2"
		end })
		env:say("alice", "chester salut")
		env:step(1)
		local m = T.ok(env:find_message("banni"), "réponse publiée")
		T.not_contains(m.text, "\27(c@#ff0000)")
		T.not_contains(m.text, "\n")
	end)

	T.known_bug("B09 une réponse trop longue est tronquée (≤ 500 caractères)", function()
		local env = T.env({ groq = function(_, _, system)
			if system:find("retourne UNIQUEMENT", 1, true) then return "default" end
			return ("bla "):rep(1000)
		end })
		env:say("alice", "chester salut")
		env:step(1)
		local m = T.ok(env:find_message("bla bla"), "réponse publiée")
		T.ok(#m.plain <= 520, "réponse de " .. #m.plain .. " caractères")
	end)
end)

T.describe("langues", function()
	T.known_bug("B19 une question en anglais demande une réponse en anglais", function()
		local env = T.env()
		env:say("alice", "chester how do I make a torch?")
		env:step(1)
		local reqs = T.groq_requests(env)
		local prompt = T.system_prompt(reqs[#reqs].body)
		T.ok(prompt:find("English", 1, true), "consigne de réponse en anglais")
		T.not_contains(prompt, "TOUJOURS en francais")
	end)

	T.it("une question en français garde une réponse en français", function()
		local env = T.env()
		env:say("alice", "chester comment fabriquer une torche ?")
		env:step(1)
		local reqs = T.groq_requests(env)
		T.ok(T.system_prompt(reqs[#reqs].body):lower():find("fran[cç]ais"), "consigne de réponse en français")
	end)
end)

T.describe("PNJ", function()
	T.known_bug("B10 un joueur qui creuse près de Chester sans le frapper n'est pas expulsé", function()
		local env = T.env()
		env:spawn("chester:chester_npc")
		env:join("alice", { dig = true })
		env:step(15)
		T.eq(#env.kicked, 0, "joueurs expulsés")
	end)

	T.known_bug("B10 les vrais coups (do_punch) sont comptés : avertissement, puis expulsion au 10e", function()
		-- décision 2026-11-26 : on garde le comptage et l'expulsion, mais sur les coups réellement reçus par l'entité,
		-- au plus un par seconde, sans dégâts pour Chester.
		local env = T.env()
		local def = T.ok(env.mobs["chester:chester_npc"], "PNJ enregistré")
		T.ok(type(def.do_punch) == "function", "do_punch défini")
		local _, ent = env:spawn("chester:chester_npc")
		local bob = env:join("bob")
		local dir = { x = 0, y = 0, z = 1 }
		for i = 1, 9 do
			T.eq(def.do_punch(ent, bob, 1, {}, dir, 1), false, "coup " .. i .. " sans dégâts")
			if i == 1 then T.ok(env:find_message("Aie", "bob"), "avertissement au 1er coup") end
			env:step(1.1)
		end
		T.eq(#env.kicked, 0, "pas d'expulsion avant le 10e coup")
		def.do_punch(ent, bob, 1, {}, dir, 1)
		T.eq(#env.kicked, 1, "expulsion au 10e coup")
		T.eq(env.kicked[1].name, "bob")
	end)

	T.known_bug("B11 aucun parcours de toutes les entités ni de tous les joueurs à chaque pas serveur", function()
		-- Contrôle statique : un globalstep qui parcourt core.luaentities ou les joueurs à chaque pas coûte
		-- O(entités) 20 fois par seconde. L'invulnérabilité passe par les armor_groups, les coups par do_punch.
		local env = T.env()
		T.eq(#env.core.registered_globalsteps, 0, "globalsteps enregistrés par chester")
		local src = io.open(T.Mock.ROOT .. "/init.lua"):read("*a")
		T.not_contains(src, "luaentities", "parcours de luaentities dans init.lua")
	end)
end)

T.describe("empaquetage", function()
	T.known_bug("B12 mobs est une dépendance facultative dans mod.conf", function()
		local conf = io.open(T.Mock.ROOT .. "/mod.conf"):read("*a")
		local depends = conf:match("\ndepends%s*=%s*([^\n]*)") or ""
		T.not_contains(depends, "mobs")
		T.contains(conf:match("optional_depends%s*=%s*([^\n]*)") or "", "mobs")
	end)
end)
