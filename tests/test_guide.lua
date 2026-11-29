-- Le Guide de Chester : offert par le PNJ s'il n'est pas dans l'inventaire, formspec avec recherche et onglets.
local T = ...

local function npc_click(env, name)
	local def = env.core.registered_entities["chester:chester_npc"]
	def.on_rightclick({ nametag = "Chester" }, env.players[name])
end

local function spec(env, name)
	return env.formspecs[name] and env.formspecs[name].spec or ""
end

T.describe("guide", function()
	T.it("l'objet existe, avec sa texture, et s'empile à 1", function()
		local env = T.env()
		local def = env.core.registered_items["chester:guide"]
		T.ok(def, "chester:guide enregistré")
		T.eq(def.inventory_image, "chester_guide.png")
		T.eq(def.stack_max, 1)
		for _, tex in ipairs({ "chester_guide.png", "chester_guide_bg.png", "chester_guide_page.png",
				"chester_guide_tab.png", "chester_guide_tab_active.png" }) do
			local f = io.open(chester.modpath .. "/textures/" .. tex, "rb")
			T.ok(f, "texture " .. tex)
			if f then f:close() end
		end
	end)

	T.it("clic droit sur le PNJ : guide offert s'il manque, puis ouvert au clic suivant", function()
		local env = T.env()
		env:join("alice")
		npc_click(env, "alice")
		T.ok(env.players.alice.get_inventory():contains_item("main", "chester:guide"), "guide dans l'inventaire")
		T.ok(env:find_message("voici mon guide", "alice"), "message privé")
		T.eq(env.formspecs.alice, nil, "pas encore ouvert")
		npc_click(env, "alice")
		T.eq(env.formspecs.alice.name, "chester:guide", "déjà possédé : le guide s'ouvre")
		local n = 0
		for _, it in ipairs(env.players.alice._main) do if it == "chester:guide" then n = n + 1 end end
		T.eq(n, 1, "pas de second exemplaire")
	end)

	T.it("inventaire plein : pas de guide, un message l'explique", function()
		local env = T.env()
		env.inv_size = 0
		env:join("bob")
		npc_click(env, "bob")
		T.ok(not env.players.bob.get_inventory():contains_item("main", "chester:guide"))
		T.ok(env:find_message("inventaire est plein", "bob"))
	end)

	T.it("le guide s'ouvre sur l'accueil et liste toutes les fiches", function()
		local env = T.env()
		env:join("alice")
		chester.guide.open(env.players.alice)
		local s = spec(env, "alice")
		T.contains(s, "chester_guide_bg.png")
		T.contains(s, "Bienvenue dans mon guide")
		T.contains(s, ("%d fiche(s)"):format(#chester.knowledge.fiches))
	end)

	T.it("recherche tolérante aux fautes, onglets, et clic sur une fiche", function()
		local env = T.env()
		env:join("alice")
		chester.guide.open(env.players.alice)
		env:fields("alice", "chester:guide", { q = "dinosaure", key_enter_field = "q" })
		local s = spec(env, "alice")
		T.contains(s, "résultat(s) pour « dinosaure »")
		local id = s:match("action name=f(%d+)>Les dinosaures %(Paleotest%)")
		T.ok(id, "Paleotest dans les résultats")
		env:fields("alice", "chester:guide", { q = "dinosaure", list = "action:f" .. id })
		T.contains(spec(env, "alice"), "<center><big><b><style color=#6a2391>Les dinosaures (Paleotest)",
			"la fiche s'affiche")
		env:fields("alice", "chester:guide", { q = "", tab_lieux = "Lieux" })
		s = spec(env, "alice")
		T.contains(s, "Mini-Toulouse")
		T.not_contains(s, "action name=f" .. id .. ">", "onglet Lieux : pas les fiches de mods")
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
		T.contains(s, "Bienvenue dans mon guide", "fiche inconnue : on reste sur l'accueil")
		T.ok(#s < 200000)
		T.eq(env:fields("eve", "autre:formulaire", { q = "x" }), false, "autre formulaire : non traité")
	end)
end)
