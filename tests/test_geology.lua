-- Profondeurs et biomes : génération des blocs (core.registered_ores), biomes du registre, anciens noms (alias),
-- règle « ne jamais inventer d'altitude » et fiche darkage.
local T = ...

local function ctx(q) return (chester.context.build(q)) end

-- Grès rouge ancien de darkage (mapgen.lua) et sa brique, autrefois « ors_cobble » (aliases.lua).
local function darkage(e)
	e:node("default:stone", { description = "Stone" })
	e:node("default:dirt", { description = "Dirt" })
	e:node("default:desert_stone", { description = "Desert Stone" })
	e:node("darkage:ors", { description = "Old Red Sandstone", drop = "darkage:ors_rubble" })
	e:node("darkage:ors_rubble", { description = "Old Red Sandstone Rubble" })
	e:node("darkage:ors_brick", { description = "Old Red Sandstone Brick" })
	e.core.registered_aliases["darkage:ors_cobble"] = "darkage:ors_brick"
	e.core.crafts["darkage:ors_brick"] = { { method = "cooking", output = "darkage:ors_brick",
		items = { "default:desert_stone" } } }
	e.core.registered_ores = {
		{ ore_type = "sheet", ore = "darkage:ors", wherein = { "default:stone", "default:dirt" },
			y_min = -200, y_max = 500 },
	}
end

T.describe("profondeurs des blocs (registre réel)", function()
	T.it("plage d'altitude, forme et roche d'un bloc généré", function()
		T.env({ setup = { darkage } })
		local line = chester.registry.describe_item("darkage:ors")
		T.contains(line, "généré naturellement en nappes, entre Y = -200 et Y = 500 seulement")
		T.contains(line, "dans : Stone, Dirt")
	end)

	T.it("objet miné : l'altitude du bloc d'origine suit", function()
		T.env({ setup = { darkage } })
		T.contains(chester.registry.describe_item("darkage:ors_rubble"),
			"s'obtient en minant : Old Red Sandstone (généré en nappes, entre Y = -200 et Y = 500 seulement")
	end)

	T.it("limites de la carte dites « sans limite » ; déclarations identiques regroupées, tranches fusionnées", function()
		T.env({ setup = { function(e)
			e:node("default:stone", { description = "Stone" })
			e:node("default:stone_with_diamond", { description = "Diamond Ore" })
			e.core.registered_ores = {
				{ ore = "default:stone_with_diamond", wherein = "default:stone", y_min = -2047, y_max = -1024 },
				{ ore = "default:stone_with_diamond", wherein = "default:stone", y_min = -31000, y_max = -2048 },
				{ ore = "default:stone_with_diamond", wherein = "default:stone", y_min = 1025, y_max = 31000 },
			}
		end } })
		local line = chester.registry.describe_item("default:stone_with_diamond")
		T.contains(line, "en petits amas, de Y = 1025 jusqu'en haut, sans limite et de Y = -1024 jusqu'au fond")
		T.not_contains(line, "31000")
	end)

	T.it("biomes imposés par le mod : cités", function()
		T.env({ setup = { function(e)
			e:node("everness:pyrite_ore", { description = "Pyrite Ore" })
			e.core.registered_ores = { { ore = "everness:pyrite_ore", biomes = { "everness:forsaken_desert_under" },
				y_min = -31000, y_max = -256 } }
		end } })
		T.contains(chester.registry.describe_item("everness:pyrite_ore"),
			"seulement dans les biomes : forsaken desert under (everness)")
	end)

	T.it("mod caché : sa génération n'est jamais citée", function()
		local function fossil(e)
			e:node("paleocave:fossil", { description = "Fossil" })
			e.core.registered_ores = { { ore = "paleocave:fossil", y_min = -500, y_max = -100 } }
		end
		T.env({ setup = { fossil } })   -- paleocave est caché par défaut
		T.eq(chester.registry.spawns["paleocave:fossil"], nil)
		T.env({ settings = { chester_groq_api_key = "k", chester_hidden_mods = "friandises" }, setup = { fossil } })
		T.ok(chester.registry.spawns["paleocave:fossil"] ~= nil, "témoin : non caché, il est indexé")
	end)

	T.it("ancien nom (alias) : cherchable et cité ; la cuisson de la pierre du désert est donnée", function()
		T.env({ setup = { darkage } })
		local found = chester.registry.find("old red sandstone cobble")
		T.eq(found[1].name, "darkage:ors_brick")
		local line = chester.registry.describe_item("darkage:ors_brick")
		T.contains(line, "[ancien nom : ors cobble]")
		T.contains(line, "cuisson au four de Desert Stone")
	end)
end)

T.describe("biomes (registre réel)", function()
	local function biomes(e)
		e:node("default:stone", { description = "Stone" })
		e:node("default:sand", { description = "Sand" })
		e:node("everness:forsaken_desert_stone", { description = "Forsaken Desert Stone" })
		e:biome("desert", { node_top = "default:sand", node_stone = "default:desert_stone", y_min = 4, y_max = 31000 })
		e:biome("everness:forsaken_desert", { node_stone = "everness:forsaken_desert_stone", y_min = 1, y_max = 256 })
		e:biome("everness:forsaken_desert_under", { node_stone = "everness:forsaken_desert_stone",
			y_min = -31000, y_max = -256 })
		e:biome("paleocave:secret_desert", { y_min = -5000, y_max = -1000 })
	end

	T.it("question de lieu : altitudes et roche du biome", function()
		T.env({ setup = { biomes } })
		local list = chester.registry.find_biomes("le biome forsaken desert under il est où ?")
		T.contains(list[1], "forsaken desert under (everness) : de Y = -256 jusqu'au fond")
		T.contains(list[1], "roche : Forsaken Desert Stone")
	end)

	T.it("altitude dans la question : le biome qui la contient passe devant", function()
		T.env({ setup = { biomes } })
		local list = chester.registry.find_biomes("je suis en -4000 dans un désert abandonné")
		T.contains(list[1], "forsaken desert under")
		local c = ctx("je suis à - 4 000 dans un biome du désert, il y a du grès rouge ?")
		T.contains(c, "BIOMES DU SERVEUR (registre réel) :")
	end)

	T.it("sans mot de lieu ni altitude : aucun biome (pas de bruit)", function()
		T.env({ setup = { biomes } })
		T.eq(#chester.registry.find_biomes("comment faire du sable du désert"), 0)
		T.not_contains(ctx("comment faire du sable du désert"), "BIOMES DU SERVEUR")
	end)

	T.it("biome d'un mod caché : jamais cité (cité dès que le mod n'est plus caché)", function()
		T.env({ setup = { biomes } })   -- paleocave est caché par défaut
		T.eq(#chester.registry.find_biomes("biome secret en -2000"), 0)
		T.env({ settings = { chester_groq_api_key = "k", chester_hidden_mods = "friandises" }, setup = { biomes } })
		T.contains(chester.registry.find_biomes("biome secret en -2000")[1], "secret desert (paleocave)")
	end)
end)

T.describe("profondeurs : prompt et fiche", function()
	T.it("le prompt interdit d'inventer une altitude et explique les Y négatifs", function()
		T.env()
		local p = chester.context.system_prompt("fr", "<contexte></contexte>")
		T.contains(p, "N'invente jamais une profondeur, une altitude ni un biome")
		T.contains(p, "-3000 est PLUS BAS que -200")
	end)

	T.it("fiche darkage : profondeur du grès rouge ancien et des autres couches", function()
		T.env()
		local c = ctx("à quelle profondeur on trouve la vieille pierre de sable rouge ?")
		T.contains(c, "entre Y = -200 et Y = 500")
		T.contains(c, "serpentine dès -350")
	end)
end)
