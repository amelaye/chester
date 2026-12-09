-- Lexique de secours pour la recherche (remplace chester_translations.lua).
--   fr_en  : mot français (sans accents) -> mots anglais tels qu'ils apparaissent dans les noms d'objets.
--            L'inverse (anglais -> français) est construit automatiquement par search.lua.
--   en_syn : synonymes anglais (« iron » : les outils en fer s'appellent « Steel … » dans minetest_game).
-- Clés et valeurs sont normalisées au chargement (text.normalize) : écrire les mots simplement, sans accents.
-- Seuls 32 dépôts de mods du serveur sur 112 ont une traduction française : ce lexique couvre le vocabulaire
-- courant ; le vocabulaire propre à un mod va dans les « mots: » de sa fiche (knowledge/mods/).
return {
	fr_en = {
		-- matériaux et blocs
		torche = { "torch" }, bois = { "wood", "wooden" }, planche = { "plank", "wood" }, pierre = { "stone" },
		roche = { "stone", "rock" }, caillou = { "cobble", "cobblestone" }, pave = { "cobble", "cobblestone" },
		fer = { "iron", "steel" }, acier = { "steel" }, ["or"] = { "gold", "golden" }, diamant = { "diamond" },
		charbon = { "coal" }, cuivre = { "copper" }, etain = { "tin" }, bronze = { "bronze" }, mese = { "mese" },
		minerai = { "ore", "lump" }, lingot = { "ingot" }, pepite = { "lump", "nugget" }, bloc = { "block" },
		sable = { "sand" }, gres = { "sandstone" }, verre = { "glass" }, vitre = { "pane", "glass" },
		terre = { "dirt" }, herbe = { "grass" }, gravier = { "gravel" }, obsidienne = { "obsidian" },
		neige = { "snow" }, glace = { "ice" }, eau = { "water" }, lave = { "lava" }, feuille = { "leaves", "leaf" },
		tronc = { "tree", "trunk", "log" }, arbre = { "tree" }, pousse = { "sapling" }, jeune = { "sapling" },
		cactus = { "cactus" }, champignon = { "mushroom" }, fleur = { "flower" }, paille = { "straw" },
		coton = { "cotton" }, laine = { "wool" }, argile = { "clay" }, brique = { "brick" }, marbre = { "marble" },
		granit = { "granite" }, calcaire = { "limestone" }, basalte = { "basalt" }, ardoise = { "slate" },
		schiste = { "schist", "shale" }, tuf = { "tuff" }, craie = { "chalk" }, boue = { "mud" }, limon = { "silt" },
		ponce = { "pumice" }, vieux = { "old" }, vieille = { "old" }, ancien = { "old" }, ancienne = { "old" },
		abandonne = { "forsaken" }, grotte = { "cave", "cavern" }, caverne = { "cave", "cavern" },
		papier = { "paper" }, livre = { "book" }, bibliotheque = { "bookshelf" }, etagere = { "shelf" },
		baton = { "stick" }, ficelle = { "string" }, cuir = { "leather" }, os = { "bone" }, poudre = { "powder" },
		canon = { "gun" }, silex = { "flint" }, cristal = { "crystal" }, fragment = { "fragment", "shard" },
		eclat = { "shard", "fragment" }, rubis = { "ruby" }, saphir = { "sapphire" }, emeraude = { "emerald" },
		topaze = { "topaz" }, amethyste = { "amethyst" }, kalite = { "kalite" }, mithril = { "mithril" },
		colorant = { "dye" }, teinture = { "dye" }, rouge = { "red" }, bleu = { "blue" }, vert = { "green" },
		jaune = { "yellow" }, noir = { "black" }, blanc = { "white" }, violet = { "violet", "purple" },
		-- outils, armes, armures
		pioche = { "pick", "pickaxe" }, hache = { "axe" }, pelle = { "shovel" }, epee = { "sword" },
		houe = { "hoe" }, binette = { "hoe" }, labourer = { "hoe" }, arc = { "bow" }, fleche = { "arrow" },
		bouclier = { "shield" }, armure = { "armor", "armour" }, casque = { "helmet" }, plastron = { "chestplate" },
		jambiere = { "leggings" }, botte = { "boots" }, tournevis = { "screwdriver" }, jumelle = { "binoculars" },
		briquet = { "flint", "steel" }, cle = { "key" }, cisaille = { "shears" }, ciseau = { "shears" },
		tondre = { "shears" }, lasso = { "lasso" }, filet = { "net" }, selle = { "saddle" }, seau = { "bucket" },
		carte = { "map" }, boussole = { "compass" }, canne = { "rod", "cane" }, peche = { "fishing" },
		-- meubles, constructions
		porte = { "door" }, trappe = { "trapdoor" }, portail = { "gate" }, fenetre = { "window" },
		echelle = { "ladder" }, coffre = { "chest" }, verrouille = { "locked" },
		four = { "furnace" }, fourneau = { "furnace" }, etabli = { "workbench" }, chaise = { "chair" },
		lit = { "bed" }, lampe = { "lamp", "light" }, lumiere = { "light", "lamp" }, panneau = { "sign" },
		pancarte = { "sign" }, cloture = { "fence" }, barriere = { "fence" }, muret = { "wall" }, mur = { "wall" },
		dalle = { "slab" }, escalier = { "stair", "stairs" }, marche = { "stair" }, tapis = { "carpet" },
		bouteille = { "bottle" }, flacon = { "bottle", "vial" }, vase = { "vase" },
		-- nourriture, agriculture
		pomme = { "apple" }, pain = { "bread" }, farine = { "flour" }, ble = { "wheat" }, graine = { "seed" },
		carotte = { "carrot" }, patate = { "potato" }, tomate = { "tomato" }, raisin = { "grape", "grapes" },
		banane = { "banana" }, citron = { "lemon" }, fraise = { "strawberry" }, citrouille = { "pumpkin" },
		sucre = { "sugar" }, chocolat = { "chocolate" }, cafe = { "coffee" }, biere = { "beer" }, vin = { "wine" },
		viande = { "meat" }, steak = { "steak", "meat" }, oeuf = { "egg" }, lait = { "milk" }, fromage = { "cheese" },
		miel = { "honey" }, confiture = { "jam" }, barbecue = { "grill", "bbq" }, grill = { "grill" },
		soupe = { "soup" }, gateau = { "cake" }, poisson = { "fish" },
		-- animaux
		cochon = { "pig" }, vache = { "cow" }, mouton = { "sheep" }, poulet = { "chicken" }, poule = { "chicken" },
		cheval = { "horse" }, loup = { "wolf" }, chien = { "dog" }, chat = { "cat" }, squelette = { "skeleton" },
		araignee = { "spider" }, dragon = { "dragon" }, dinosaure = { "dinosaur" }, fossile = { "fossil" },
		-- transports
		rail = { "rail" }, wagon = { "wagon", "cart" }, wagonnet = { "cart", "minecart" }, voiture = { "car" },
		avion = { "plane", "airplane", "aircraft" }, bateau = { "boat" }, barque = { "boat" }, velo = { "bike" },
		accelerateur = { "powered" }, accelere = { "powered" }, aile = { "wing", "wings" },
		deltaplane = { "hang", "glider", "hangglider" }, ascenseur = { "elevator", "lift" },
		telesiege = { "chairlift", "chair" }, parachute = { "parachute" },
		-- mécanismes, technique
		explosif = { "tnt" }, dynamite = { "tnt" }, bombe = { "tnt" }, tuyau = { "pipe", "tube" },
		fil = { "wire" }, interrupteur = { "switch" }, bouton = { "button" }, levier = { "lever" },
		plaque = { "plate" }, minuterie = { "timer" }, ecran = { "display", "screen" }, machine = { "machine" },
		broyeur = { "grinder" }, compresseur = { "compressor" }, extracteur = { "extractor" },
		batterie = { "battery" }, accumulateur = { "battery" }, solaire = { "solar" },
		generateur = { "generator" }, moteur = { "engine", "motor" }, pompe = { "pump" }, reservoir = { "tank" },
		chaudiere = { "boiler" }, vapeur = { "steam" }, petrole = { "oil" }, foreuse = { "drill" },
		poussoir = { "pusher" }, trieur = { "sorter" }, corde = { "rope" }, echafaudage = { "scaffold", "scaffolding" },
		-- serveur, lore, règles (pour les questions en anglais sur les fiches françaises)
		maison = { "house", "home" }, construire = { "build", "building" }, construction = { "building", "build" },
		reparer = { "repair", "fix" }, reparation = { "repair" },
		plein = { "refuel", "tank" }, envoyer = { "send" }, ami = { "friend" }, pote = { "friend" },
		copain = { "friend" }, thune = { "money" },
		fric = { "money" }, virement = { "transfer" }, monter = { "board" },
		souterrain = { "underground" }, londres = { "london" },
		regle = { "rule", "rules" }, reglement = { "rules" }, histoire = { "story", "history" },
		reine = { "queen" }, roi = { "king" }, princesse = { "princess" }, royaume = { "kingdom" },
		capitale = { "capital" }, village = { "village", "town" }, ville = { "town", "city" },
		proteger = { "protect", "protection" }, protection = { "protection", "protect" }, voyager = { "travel" },
		voyage = { "travel", "trip" }, loin = { "far" }, gare = { "station" }, cabine = { "cabin", "booth" },
		teleportation = { "teleport", "teleportation" }, interdit = { "forbidden", "banned" },
		insulte = { "insult" }, voler = { "steal", "fly" }, moderateur = { "moderator" }, aide = { "help" },
		debutant = { "beginner", "newbie" }, commencer = { "start", "begin" }, spawn = { "spawn" },
	},
	en_syn = {
		iron = { "steel" }, wooden = { "wood" }, wood = { "wooden" }, golden = { "gold" }, pickaxe = { "pick" },
		pick = { "pickaxe" }, minecart = { "cart" }, rails = { "rail" }, stairs = { "stair" }, light = { "lamp" },
		lamp = { "light" }, cobblestone = { "cobble" }, planks = { "wood" }, plank = { "wood" }, log = { "tree" },
		trunk = { "tree" }, home = { "house" }, house = { "home" }, glider = { "hangglider" },
		refuel = { "fuel", "tank" }, refill = { "fuel", "tank" },
	},
}
