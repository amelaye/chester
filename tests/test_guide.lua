-- Le Guide de Chester : seul accès, le bouton d'Unified Inventory ; couverture, recherche, onglets.
local T = ...

local function npc_click(env, name)
	local def = env.core.registered_entities["chester:chester_npc"]
	def.on_rightclick({ nametag = "Chester" }, env.players[name])
end

local function spec(env, name)
	return env.formspecs[name] and env.formspecs[name].spec or ""
end

T.describe("guide", function()
	T.it("textures présentes (icône, couvertures fr/en, cadre, page, onglets) ; aucun objet à donner", function()
		local env = T.env()
		for _, tex in ipairs({ "chester_guide.png", "chester_guide_cover.png", "chester_guide_cover_en.png",
				"chester_guide_bg.png", "chester_guide_page.png", "chester_guide_tab.png",
				"chester_guide_tab_active.png" }) do
			local f = io.open(chester.modpath .. "/textures/" .. tex, "rb")
			T.ok(f, "texture " .. tex)
			if f then f:close() end
		end
		T.eq(env.core.registered_items["chester:guide"], nil, "plus d'objet « guide » à mettre dans l'inventaire")
	end)

	T.it("clic droit sur le PNJ : Chester salue seulement (ni guide ouvert, ni objet donné) ; pas de /guide", function()
		local env = T.env()
		env:join("alice")
		npc_click(env, "alice")
		T.eq(env.formspecs.alice, nil, "le guide ne s'ouvre pas")
		T.eq(#env.players.alice._main, 0, "inventaire inchangé")
		T.ok(#env:messages("alice") >= 1, "salutation privée")
		T.eq(env.core.registered_chatcommands["guide"], nil, "aucune commande /guide")
	end)

	T.it("bouton Unified Inventory (si le mod est là) : image du guide, il ouvre le guide", function()
		local env = T.env({ mods = { unified_inventory = "/mock/unified_inventory" } })
		env:join("bob")
		local button
		for _, b in ipairs(env.ui_buttons) do
			if b.name == "chester_guide" then button = b end
		end
		T.ok(button, "bouton chester_guide enregistré")
		T.eq(button.type, "image")
		T.eq(button.image, "chester_guide.png")
		T.contains(button.tooltip, "Le Guide de Chester")
		button.action(env.players.bob)
		T.eq(env.formspecs.bob and env.formspecs.bob.name, "chester:guide", "le bouton ouvre le guide")
		local plain = T.env()
		T.eq(#plain.ui_buttons, 0, "sans Unified Inventory : aucun bouton, aucune erreur")
	end)

	T.it("le guide s'ouvre sur la couverture (anglaise pour un client anglais) et liste toutes les fiches", function()
		-- Client anglais : lang_code vide, comme le vrai moteur (il n'a pas de traduction « en »).
		local env = T.env({ player_lang = { erin = "", dora = "de" },
			translations = { en = { ["Tout"] = "All", ["Le Guide de Chester"] = "Chester's Guide" } } })
		env:join("alice")
		env:join("erin")
		chester.guide.open(env.players.alice)
		local s = spec(env, "alice")
		T.contains(s, "chester_guide_bg.png")
		T.contains(s, "image[9.43,0.85;6,7.5;chester_guide_cover.png]", "couverture française")
		T.contains(s, ("%d fiche(s)"):format(#chester.knowledge.fiches))
		T.contains(s, "image_button[0.75,0.6;1.3,1.3;chester_guide.png;home;;false;false]", "icône cliquable")
		T.contains(s, "tab_all;Tout]", "onglets en français")
		chester.guide.open(env.players.erin)
		s = spec(env, "erin")
		T.contains(s, "chester_guide_cover_en.png", "couverture anglaise")
		T.contains(s, "tab_all;All]", "onglets en anglais")
		T.contains(s, "Chester's Guide", "titre en anglais")
		env:join("dora")
		chester.guide.open(env.players.dora)
		s = spec(env, "dora")
		T.contains(s, "chester_guide_cover_en.png", "client allemand : couverture anglaise")
		T.contains(s, "tab_all;All]", "client allemand : guide en anglais")
	end)

	T.it("recherche tolérante aux fautes, onglets, clic sur une fiche, retour à la couverture", function()
		local env = T.env()
		env:join("alice")
		chester.guide.open(env.players.alice)
		env:fields("alice", "chester:guide", { q = "dinosaure", key_enter_field = "q" })
		local s = spec(env, "alice")
		T.contains(s, "résultat(s) pour « dinosaure »")
		local id = s:match("action name=f(%d+)>Les dinosaures %(Paleotest%)")
		T.ok(id, "Paleotest dans les résultats")
		env:fields("alice", "chester:guide", { q = "dinosaure", list = "action:f" .. id })
		s = spec(env, "alice")
		T.contains(s, "<center><big><b><style color=#6a2391>Les dinosaures (Paleotest)", "la fiche s'affiche")
		T.not_contains(s, "chester_guide_cover.png", "plus de couverture")
		env:fields("alice", "chester:guide", { q = "", tab_lieux = "Lieux" })
		s = spec(env, "alice")
		T.contains(s, "Mini-Toulouse")
		T.not_contains(s, "action name=f" .. id .. ">", "onglet Lieux : pas les fiches de mods")
		env:fields("alice", "chester:guide", { q = "", tab_constructions = "Bâtiments" })
		s = spec(env, "alice")
		T.contains(s, "La prison — construction de Luffy0805", "onglet Bâtiments : les constructions des joueurs")
		T.not_contains(s, "Luffy0805 (joueur du serveur)", "onglet Bâtiments : pas les fiches de joueurs")
		env:fields("alice", "chester:guide", { q = "", home = "" })
		T.contains(spec(env, "alice"), "chester_guide_cover.png", "l'icône ramène à la couverture")
	end)

	T.it("champs hostiles : requête bornée et échappée, fiche inconnue ignorée", function()
		local env = T.env()
		env:join("eve")
		chester.guide.open(env.players.eve)
		env:fields("eve", "chester:guide", { q = "]<b>pirate</b>;" .. ("x"):rep(500), list = "action:f999999" })
		local s = spec(env, "eve")
		local list = s:match(";list;(.-)%]background9")
		T.ok(list, "liste en hypertexte")
		T.not_contains(list, "<b>pirate", "dans l'hypertexte, la balise du joueur est échappée")
		T.contains(list, "\\\\<b\\\\>pirate", "échappé pour l'hypertexte puis pour le formspec")
		T.contains(s, "chester_guide_cover.png", "fiche inconnue : on reste sur la couverture")
		T.ok(#s < 200000)
		T.eq(env:fields("eve", "autre:formulaire", { q = "x" }), false, "autre formulaire : non traité")
	end)
end)
