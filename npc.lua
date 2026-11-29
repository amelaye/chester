-- PNJ Chester (mobs_redo, facultatif). Les coups sont comptés dans do_punch : uniquement les vrais coups reçus par
-- l'entité, au plus un par seconde ; avertissements puis expulsion au 10e (décision du 2026-11-26). Aucun dégât,
-- aucun globalstep (bugs B10, B11).
local S = core.get_translator("chester")

local M = { hits = {} }
local last_hit = {}
local WARNINGS = {
	[1] = S("Aïe ! Arrête de me taper !"),
	[3] = S("Sérieux, arrête !"),
	[5] = S("STOP !"),
	[8] = S("DERNIER avertissement !"),
}
local KICK_AT = 10

local function say_to(name, msg) chester.chat.say_to(name, msg) end

--- Coup reçu (do_punch de mobs_redo). Renvoie false : mobs_redo n'applique ni dégâts ni recul.
function M.on_punch(_, hitter)
	if not (hitter and hitter.is_player and hitter:is_player()) then return false end
	local name = hitter:get_player_name()
	local t = core.get_us_time() / 1e6
	if last_hit[name] and t - last_hit[name] < 1 then return false end
	last_hit[name] = t
	local count = (M.hits[name] or 0) + 1
	M.hits[name] = count
	if count >= KICK_AT then
		M.hits[name] = 0
		core.log("action", "[chester] " .. name .. " expulsé : " .. KICK_AT .. " coups au PNJ")
		core.kick_player(name, S("Violence envers Chester !"))
	elseif WARNINGS[count] then
		say_to(name, WARNINGS[count])
	end
	return false
end

local GREETINGS = {
	S("Bonjour ! Tu peux me poser des questions en écrivant « chester » suivi de ta question !"),
	S("Salut ! Essaie : chester où trouver des pommes dorées ?"),
	S("Coucou ! Je connais plein de choses sur le serveur ! Tape « chester list »."),
	S("Hello ! Besoin d'aide ? Tape « chester » suivi de ta question dans le chat !"),
}

if core.get_modpath("mobs") and mobs and mobs.register_mob then
	mobs:register_mob("chester:chester_npc", {
		type = "npc",
		nametag = "Chester",
		passive = true,
		hp_min = 100,
		hp_max = 100,
		armor = 100,
		collisionbox = { -0.35, 0, -0.35, 0.35, 1.8, 0.35 },
		physical = true,
		visual = "mesh",
		mesh = "character.b3d",
		textures = { { "chester_npc.png" } },
		makes_footstep_sound = false,
		walk_velocity = 0,
		run_velocity = 0,
		jump = false,
		stepheight = 0,
		walk_chance = 0,
		stand_chance = 100,
		floats = 0,
		drops = {},
		water_damage = 0,
		lava_damage = 0,
		light_damage = 0,
		fall_damage = 0,
		fear_height = 0,
		view_range = 15,
		order = "stand",
		animation = {
			speed_normal = 0, speed_run = 0,
			stand_start = 0, stand_end = 79,
			walk_start = 0, walk_end = 79,
			run_start = 0, run_end = 79,
			punch_start = 200, punch_end = 219,
		},
		do_punch = M.on_punch,
		on_rightclick = function(self, clicker)
			if not (clicker and clicker.is_player and clicker:is_player()) then return end
			if self.nametag ~= "Chester" then
				self.nametag = "Chester"
				if self.object and self.object.set_properties then
					self.object:set_properties({ nametag = "Chester" })
				end
			end
			-- le guide : offert s'il n'est pas dans l'inventaire, sinon ouvert
			if chester.guide.offer(clicker) == "opened" then return end
			say_to(clicker:get_player_name(), GREETINGS[math.random(#GREETINGS)])
		end,
	})
	mobs:register_egg("chester:chester_npc", S("PNJ Chester"), "chester_npc.png", 0)

	core.register_chatcommand("giveme_chester", {
		params = "",
		description = S("Donne l'œuf de spawn de Chester (admin)"),
		privs = { server = true },
		func = function(name)
			local player = core.get_player_by_name(name)
			if not player then return false end
			player:get_inventory():add_item("main", "chester:chester_npc")
			return true, S("Œuf de Chester donné ! Place-le au spawn.")
		end,
	})
end

core.register_on_leaveplayer(function(player)
	local name = player:get_player_name()
	M.hits[name], last_hit[name] = nil, nil
end)

return M
