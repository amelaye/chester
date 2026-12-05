-- Conversation et question de précision : les derniers échanges du joueur (3 minutes) accompagnent sa question
-- suivante ; un message court est cherché avec la question précédente ; après une question de précision de Chester,
-- il répond sans en reposer une.
local T = ...

-- Faux Groq scripté : renvoie les réponses dans l'ordre.
local function scripted(replies)
	local i = 0
	return function()
		i = i + 1
		return replies[i] or "Reponse factice."
	end
end

local function messages_of(env, n)
	return T.groq_requests(env)[n].body.messages
end

T.describe("question de précision", function()
	T.it("ambiguïté : la précision du joueur est envoyée avec l'échange précédent et la question de départ", function()
		local env = T.env({ groq = scripted({
			"J'ai trouvé l'améthyste dans plusieurs mods : les géodes, les anneaux ou les cavernes. Lequel ?",
			"Les géodes d'améthyste se trouvent sous terre.",
		}) })
		env:say("alice", "chester comment on trouve amthyst")
		env:step(3)
		T.ok(env:find_message("Lequel ?"), "la question de précision est publiée")
		env:say("alice", "chester celui des geodes")
		env:step(3)
		local msgs = messages_of(env, 2)
		T.eq(#msgs, 4, "système, question de départ, précision de Chester, réponse du joueur")
		T.eq(msgs[2].role, "user")
		T.contains(msgs[2].content, "amthyst")
		T.eq(msgs[3].role, "assistant")
		T.contains(msgs[3].content, "Lequel ?")
		T.eq(msgs[4].content, "celui des geodes")
		T.contains(msgs[1].content, "Réponds maintenant à sa question de départ")
		T.contains(msgs[1].content, "Les géodes d'améthyste", "la recherche combine départ + précision")
	end)

	T.it("une seule précision : après la réponse à une précision, plus de consigne de précision", function()
		local env = T.env({ groq = scripted({ "De quel mod parles-tu ?", "Tu veux dire lequel ?", "Ok." }) })
		env:say("alice", "chester amethyste")
		env:step(3)
		env:say("alice", "chester les anneaux")
		env:step(3)
		env:say("alice", "chester comment faire une torche")
		env:step(3)
		local msgs = messages_of(env, 3)
		T.not_contains(msgs[1].content, "Réponds maintenant à sa question de départ")
		T.contains(msgs[1].content, "Tes derniers échanges avec ce joueur", "simple conversation")
		T.eq(#msgs, 6, "système, deux échanges gardés, nouvelle question")
	end)

	T.it("conversation : l'échange précédent accompagne la question suivante, oublié après 3 minutes", function()
		local env = T.env({ groq = scripted({ "Une torche se fait avec du charbon.", "Lequel ?", "Ok." }) })
		env:say("alice", "chester comment faire une torche")
		env:step(3)
		env:say("alice", "chester et une epee")
		env:step(3)
		local msgs = messages_of(env, 2)
		T.eq(#msgs, 4, "système, échange précédent, nouvelle question")
		T.eq(msgs[3].content, "Une torche se fait avec du charbon.")
		T.not_contains(msgs[1].content, "Réponds maintenant", "Chester n'avait pas posé de question")
		env:step(200)
		env:say("alice", "chester les geodes")
		env:step(3)
		T.eq(#messages_of(env, 3), 2, "conversation oubliée après 3 minutes")
	end)

	T.it("message court (« amelaye aussi ») : cherché avec la question précédente", function()
		local env = T.env({ groq = scripted({ "Les plus actifs sont Eolink, Goops…", "Oui, amelaye aussi." }) })
		env:say("alice", "chester qui sont les batisseurs les plus actifs")
		env:step(3)
		env:say("alice", "chester amelaye aussi")
		env:step(3)
		local msgs = messages_of(env, 2)
		T.contains(msgs[1].content, "Les bâtisseurs de Minerland", "contexte de la question précédente")
		T.contains(msgs[1].content, "Reine de Minerland", "et celui du message court")
		T.eq(msgs[#msgs].content, "amelaye aussi", "la question envoyée reste celle du joueur")
	end)

	T.it("la précision est propre à chaque joueur et oubliée à la déconnexion", function()
		local env = T.env({ groq = scripted({ "Lequel ?", "Ok.", "Ok." }) })
		env:join("alice")
		env:join("bob")
		env:say("alice", "chester amethyste")
		env:step(3)
		env:say("bob", "chester les geodes")
		env:step(3)
		T.eq(#messages_of(env, 2), 2, "bob n'hérite pas de la précision d'alice")
		env:leave("alice")
		env:join("alice")
		env:say("alice", "chester les geodes")
		env:step(3)
		T.eq(#messages_of(env, 3), 2, "oubliée à la déconnexion")
	end)

	T.it("contexte : les autres fiches qui parlent du même mot sont signalées (une phrase chacune)", function()
		T.env()
		local c = chester.context.build("comment on trouve amthyst")
		T.contains(c, "AUSSI DANS D'AUTRES FICHES")
		T.contains(c, "[Mod — Les anneaux magiques (Rings)]")
		T.contains(c, "[Mod — Les grandes cavernes (Caverealms)]")
		T.not_contains(chester.context.build("comment on trouve amthyst celui des geodes"), "AUSSI DANS D'AUTRES",
			"après la précision : seulement les géodes")
		T.not_contains(chester.context.build("comment construire une maison loin du spawn avec des trains"),
			"AUSSI DANS D'AUTRES", "question longue : pas de liste d'alternatives")
	end)

	T.it("le prompt autorise une question seulement pour lever une ambiguïté", function()
		T.env()
		local p = chester.context.system_prompt("fr", "<contexte></contexte>")
		T.contains(p, "plusieurs choses DIFFÉRENTES")
		T.not_contains(p, "Réponds maintenant à sa question de départ")
	end)
end)
