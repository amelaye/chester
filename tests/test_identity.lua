-- Identité du joueur : le pseudo et sa fiche Joueur accompagnent la question, pour que Chester recadre un joueur
-- qui s'invente un titre (« je suis le roi » alors que Luffy0805 est Ministre de l'Aviation).
local T = ...

T.describe("qui parle à Chester", function()
	T.it("la fiche Joueur de l'auteur est en tête du contexte envoyé au modèle", function()
		local env = T.env()
		env:say("Luffy0805", "chester je suis le roi")
		env:step(1)
		local reqs = T.groq_requests(env)
		local prompt = T.system_prompt(reqs[#reqs].body)
		T.contains(prompt, "QUI TE PARLE : le joueur « Luffy0805 ».")
		T.contains(prompt, "[Joueur — Luffy0805 (joueur du serveur)]")
		T.contains(prompt, "Ministre de l'Aviation")
		T.ok(prompt:find("QUI TE PARLE", 1, true) < prompt:find("CONNAISSANCES DU SERVEUR", 1, true),
			"l'identité passe avant les connaissances")
	end)

	T.it("un joueur sans fiche est signalé sans rôle connu ; le pseudo est assaini", function()
		T.env()
		local c = chester.context.build("je suis le roi", "bob<b>\n")
		T.contains(c, "QUI TE PARLE : le joueur « bobb ».")
		T.contains(c, "aucun titre ni rôle connu")
		T.not_contains(chester.context.build("je suis le roi"), "QUI TE PARLE", "sans auteur : pas d'identité")
	end)

	T.it("le prompt demande de recadrer, rappelle qu'il n'y a pas de roi et protège les mineurs", function()
		T.env()
		local p = chester.context.system_prompt("fr", "<contexte></contexte>")
		T.contains(p, "recadre-le gentiment")
		T.contains(p, "Il n'y a pas de roi à Minerland")
		T.contains(p, "à la fois Reine\n  et Princesse", "« Princesse Amelaye » n'est pas une erreur à recadrer")
		T.contains(p, "joueurs sont mineurs")
	end)

	T.it("juger un joueur (« X est vilain ? ») : ni oui ni non, esquive douce ou humour gentil, sans recadrer", function()
		T.env()
		local p = chester.context.system_prompt("fr", "<contexte></contexte>")
		T.contains(p, "Si on te demande de juger un joueur")
		T.contains(p, "ne réponds ni oui ni non")
		T.contains(p, "trait d'humour gentil (jamais moqueur")
		T.contains(p, "S'il AFFIRME quelque chose", "le recadrage ne vise que les affirmations, pas les questions")
	end)
end)
