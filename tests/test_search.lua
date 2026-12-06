-- Recherche : normalisation, fautes, phonétique, bilingue, base de connaissances, détection de langue, nettoyage.
local T = ...

local function ctx(q) return (chester.context.build(q)) end

T.describe("texte", function()
	T.it("replie casse et accents, réduit lettres doublées et pluriels", function()
		T.env()
		local t = chester.text
		T.eq(t.fold("ÉPÉE Château Œuf"), "epee chateau oeuf")
		T.eq(t.normalize("verrouille"), t.normalize("verouille"))
		T.eq(t.normalize("pioches"), "pioche")
		T.eq(t.normalize(t.fold("commencer")), t.normalize(t.fold("commencé")), "infinitif = participe")
		T.eq(t.normalize("commencer"), t.normalize("commence"), "infinitif = présent")
		T.eq(t.normalize("acier"), "acier", "mot court en -er inchangé")
		T.eq(t.normalize("or"), "or")
	end)

	T.it("clé phonétique : bato/bateau, sot/seau, diamand/diamant, lis/lit", function()
		T.env()
		local t = chester.text
		local function same(a, b) T.eq(t.phonetic(t.normalize(a)), t.phonetic(t.normalize(b)), a .. " / " .. b) end
		same("bato", "bateau"); same("sot", "seau"); same("diamand", "diamant"); same("lis", "lit")
	end)

	T.it("pluriel en x seulement pour -aux/-eux/-oux (« trex » n'est pas « tre » = « très »)", function()
		T.env()
		local t = chester.text
		T.eq(t.normalize("trex"), "trex")
		T.eq(t.normalize("chevaux"), "chevau")
		T.eq(t.normalize("box"), "box")
	end)

	T.it("phonétique : « protej » / « protéger » (g devant e, i se prononce j)", function()
		T.env()
		local t = chester.text
		T.eq(t.phonetic(t.normalize("protej")), t.phonetic(t.normalize(t.fold("protéger"))))
	end)

	T.it("verbes à particule : « get on » devient « board », « get » seul reste un mot vide", function()
		T.env()
		local t = chester.text
		T.eq(table.concat(t.tokens("how do I get on a train"), " "), "how do i board a train")
		T.eq(table.concat(t.tokens("get off"), " "), "alight")
		T.eq(table.concat(t.tokens("get iron"), " "), "get iron")
	end)

	T.it("distance d'édition avec transposition et seuil", function()
		T.env()
		local t = chester.text
		T.eq(t.distance("pioshe", "pioche", 1), 1)
		T.eq(t.distance("torhc", "torch", 1), 1)
		T.eq(t.distance("abc", "xyz", 1), 2)
	end)

	T.it("nettoyage : question bornée sans couper l'UTF-8, réponse sur une ligne", function()
		T.env()
		local t = chester.text
		local q = t.clean_question(("é"):rep(400), 301)
		T.ok(#q <= 301 and q:sub(-2) == "é", "coupure propre")
		T.eq(t.clean_answer("  /cmd \27(c@#f00)rouge\nligne  "), "cmd rouge ligne")
		local long = t.clean_answer(("Une phrase. "):rep(100), 100)
		T.ok(#long <= 100 and long:sub(-1) == ".", "coupure en fin de phrase : " .. long)
	end)
end)

T.describe("registre", function()
	T.it("fautes d'orthographe : « torhc », « pioshe en fer », « minnerai de fére »", function()
		T.env({ setup = { function(e)
			e:tool("default:pick_steel", { description = "Steel Pickaxe" })
		end } })
		T.contains(ctx("torhc"), "default:torch")
		T.contains(ctx("c koi la recete de la pioshe en fer"), "default:pick_steel")
		T.contains(ctx("minnerai de fére"), "default:stone_with_iron")
	end)

	T.it("phonétique : « bato » trouve le bateau", function()
		T.env({ setup = { function(e) e:craftitem("boats:boat", { description = "Boat" }) end } })
		T.contains(ctx("chester bato"), "boats:boat")
	end)

	T.it("« or » n'est pas corrigé en un autre mot et trouve l'or", function()
		T.env({ setup = { function(e) e:node("default:stone_with_gold", { description = "Gold Ore" }) end } })
		local c = ctx("or ?")
		T.contains(c, "default:stone_with_gold")
		T.not_contains(c, "default:torch")
	end)

	T.it("anglais et synonymes : « iron pickaxe » trouve « Steel Pickaxe »", function()
		T.env({ setup = { function(e) e:tool("default:pick_steel", { description = "Steel Pickaxe" }) end } })
		T.contains(ctx("how to craft iron pickaxe"), "default:pick_steel")
	end)

	T.it("noms français des mods traduits : « torche » trouve la torche par sa traduction", function()
		T.env({ setup = { function(e)
			e.translations.fr = { ["Strange Lamp"] = "Lampe étrange" }
			e:node("weird:lamp", { description = "Strange Lamp" })
		end } })
		local c = ctx("lampe étrange")
		T.contains(c, "weird:lamp")
		T.contains(c, "Lampe étrange / Strange Lamp")
	end)

	T.it("recette lisible : forme de l'atelier et quantité produite", function()
		local env = T.env()
		env.core.crafts["default:torch"] = { { method = "normal", width = 1, output = "default:torch 4",
			items = { "default:coal_lump", "group:stick" } } }
		local line = chester.registry.describe_item("default:torch")
		T.contains(line, "ligne 1 = Coal Lump")
		T.contains(line, "ligne 2 = any stick")
		T.contains(line, "donne 4")
	end)

	T.it("origine d'un objet miné", function()
		T.env({ setup = { function(e)
			e:craftitem("default:iron_lump", { description = "Iron Lump" })
			e.core.registered_nodes["default:stone_with_iron"].drop = "default:iron_lump"
		end } })
		T.contains(chester.registry.describe_item("default:iron_lump"), "s'obtient en minant : Iron Ore")
	end)

	T.it("identifiant exact « mod:objet » (ou alias) : toujours en tête, même caché ou noyé parmi d'autres", function()
		local env = T.env({ setup = { function(e)
			e:node("default:stone_with_iron_dense", { description = "Dense Iron Ore Stone" })
			e:node("hidden:thing", { description = "Iron Stone Thing", groups = { not_in_creative_inventory = 1 } })
		end } })
		env.core.registered_aliases["old:ore"] = "default:stone_with_iron"
		T.eq(chester.registry.find("c quoi default:stone_with_iron")[1].name, "default:stone_with_iron")
		T.eq(chester.registry.find("et old:ore ?")[1].name, "default:stone_with_iron")
		T.eq(chester.registry.find("hidden:thing")[1].name, "hidden:thing")
		T.eq(#chester.registry.find("rien:du_tout"), 0, "identifiant inconnu : rien d'inventé")
		T.contains(ctx("qu'est-ce que default:torch"), "default:torch")
	end)

	T.it("mods cachés (friandises, paleocave) : ni objet, ni recette, ni identifiant exact", function()
		local env = T.env({ setup = { function(e)
			e:craftitem("friandises:caramel", { description = "Caramel" })
			e:node("paleocave:secret_stone", { description = "Secret Cave Stone" })
			e:craftitem("default:candy_box", { description = "Candy Box" })
		end } })
		env.core.crafts["default:candy_box"] = { { method = "normal", width = 1, output = "default:candy_box",
			items = { "friandises:caramel" } } }
		T.not_contains(ctx("caramel"), "friandises:caramel")
		T.not_contains(ctx("secret cave stone"), "paleocave:")
		T.eq(#chester.registry.find("friandises:caramel"), 0)
		T.not_contains(chester.registry.describe_item("default:candy_box"), "Caramel")
	end)

	T.it("contexte déterministe (même question, même contexte)", function()
		T.env()
		T.eq(ctx("comment faire une torche"), ctx("comment faire une torche"))
	end)
end)

T.describe("base de connaissances (fiches du dépôt)", function()
	T.it("charge les fiches générées et les fiches de mods", function()
		T.env()
		T.ok(#chester.knowledge.fiches >= 80, #chester.knowledge.fiches .. " fiches")
	end)

	T.it("aucun paragraphe ne commence par un intertitre « ## » (intertitre collé reconnu)", function()
		T.env()
		for _, p in ipairs(chester.knowledge.paragraphs) do
			T.ok(not p.text:find("^##"), p.fiche.path .. " : intertitre dans le texte : " .. p.text:sub(1, 40))
		end
	end)

	T.it("« recette » compte dans la base de connaissances mais pas dans le registre", function()
		local env = T.env()
		T.contains(ctx("comment voir les recette"), "Unified Inventory")
		local items = chester.registry.find("recette")
		T.eq(#items, 0, "le mot « recette » seul ne sélectionne aucun objet")
		T.ok(env, "env")
	end)

	T.it("fiches de mods : « trex » trouve les dinosaures, « par ou on comence techage » trouve techage", function()
		T.env()
		T.contains(ctx("chester trex"), "Paleotest")
		T.contains(ctx("par ou on comence techage"), "Techage")
	end)

	T.it("lore : « c quoi la capitale » trouve Beauvallon, marqué fiction", function()
		T.env()
		local c = ctx("c quoi la capitale")
		T.contains(c, "Beauvallon")
		T.contains(c, "fiction")
	end)

	T.it("anglais : « what are the rules » trouve les règles", function()
		T.env()
		T.contains(ctx("what are the rules"), "[Règles")
	end)

	T.it("questions générales sur les règles : la fiche de synthèse (poids:) passe devant, avec les insultes", function()
		T.env()
		for _, q in ipairs({ "c quoi les regles", "what are the rules" }) do
			local found = chester.knowledge.find(q)
			T.eq(found[1].paragraph.fiche.title, "Les règles en bref", q)
			T.contains(ctx(q), "insultes")
		end
	end)

	T.it("« how do I get on a train » trouve la montée à bord, « send money to a friend » les virements", function()
		T.env()
		T.contains(ctx("how do I get on a train"), "clic droit sur une voiture de voyageurs")
		T.contains(ctx("how do i send money to a friend"), "terminal de virement")
	end)

	T.it("fiche complète : « profondeur des dimants » ne ramène ni le Nautilus ni la mine publique", function()
		T.env()
		local found = chester.knowledge.find("à quelle profondeur on trouve les dimants ?")
		T.ok(#found > 0, "rien trouvé")
		for _, e in ipairs(found) do
			T.eq(e.paragraph.fiche.title, "Minerais et profondeurs (default)", chester.knowledge.label(e.paragraph))
		end
		T.contains(ctx("à quelle profondeur on trouve les dimants ?"), "-1024")
	end)

	T.it("joueurs : « qui est luffy » trouve son profil ; aucun joueur banni dans la base", function()
		T.env()
		T.contains(ctx("qui est luffy"), "Ministre de l'Aviation")
		T.contains(ctx("who built laputa"), "Eolink")
		for _, f in ipairs(chester.knowledge.fiches) do
			for _, banned in ipairs({ "rhasi", "milan2018", "jonathan50" }) do
				T.ok(not f.path:lower():find(banned, 1, true), "fiche d'un joueur banni : " .. f.path)
			end
		end
	end)

	T.it("constructions : un bâtiment n'est pas un joueur ; la fiche du joueur résume ses bâtiments", function()
		T.env()
		for _, f in ipairs(chester.knowledge.fiches) do
			if f.category == "joueurs" then
				T.not_contains(f.title, "construction de", "bâtiment rangé dans joueurs : " .. f.path)
			end
		end
		local c = ctx("c'est quoi la prison de luffy")
		T.contains(c, "[Construction — La prison — construction de Luffy0805]")
		T.not_contains(c, "[Joueur — La prison")
		T.contains(ctx("qui est luffy0805"), "[Joueur — Luffy0805 (joueur du serveur) › Constructions] Il a construit "
			.. "le village de Luffy0805 (avec une réplique du pont de Millau)", "résumé des bâtiments sur sa fiche")
		T.eq(chester.knowledge.player("luffy0805_prison"), nil, "un bâtiment n'est pas un pseudo")
	end)

	T.it("lieux : Mini-Toulouse, le village japonais, la gare centrale de Beauvallon", function()
		T.env()
		T.contains(ctx("c quoi mini toulouse"), "[Lieu — Mini-Toulouse")
		T.contains(ctx("il y a un village japonais ?"), "Sakura Country")
		T.contains(ctx("ou est la gare centrale"), "La gare centrale")
	end)

	T.it("le contexte reste dans le budget", function()
		T.env()
		T.ok(#ctx("comment construire une maison loin du spawn avec des trains") <= 6200)
	end)
end)

T.describe("langue", function()
	local cases = {
		{ "comment on fé une torche", "fr" }, { "how do i make a torch", "en" }, { "torh recipe", "en" },
		{ "le furnace ca se craft comment", "fr" }, { "ladder", "en" }, { "bois", "fr" }, { "épée", "fr" },
		{ "boat recipie", "en" }, { "recette du chest", "fr" }, { "tnt", "fr" },
		{ "c quoi default:stone_with_iron", "fr" }, { "what is farming:hoe_steel", "en" },
	}
	for _, c in ipairs(cases) do
		T.it(("« %s » → %s"):format(c[1], c[2]), function()
			T.env()
			T.eq(chester.lang.detect(c[1]), c[2])
		end)
	end

	T.it("égalité : langue du client du joueur (client anglais = lang_code vide, comme le vrai moteur)", function()
		local env = T.env({ player_lang = { bob = "", carl = "LANG_CODE", dora = "de", fred = "fr_CA" } })
		env:join("bob")
		env:join("carl")
		env:join("alice")
		env:join("dora")
		env:join("fred")
		T.eq(chester.lang.detect("tnt", "bob"), "en")
		T.eq(chester.lang.detect("tnt", "carl"), "en")
		T.eq(chester.lang.detect("tnt", "dora"), "en", "client allemand : anglais")
		T.eq(chester.lang.detect("tnt", "fred"), "fr", "client fr_CA : français")
		T.eq(chester.lang.detect("tnt", "alice"), "fr", "client français")
		T.eq(chester.lang.detect("tnt", "nobody"), "fr", "joueur absent")
	end)
end)
