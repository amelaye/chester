-- Configuration luacheck (https://github.com/lunarmodules/luacheck)
std = "luajit"
max_line_length = 120
unused_args = false
allow_defined_top = false

read_globals = {
	"core", "minetest", "vector", "dump", "ItemStack",
	string = { fields = { "split", "trim" } },
	table = { fields = { "copy", "indexof" } },
	-- mods tiers (lecture seule)
	"mobs", "minerland_quests",
}
-- Le prompt système et les messages joueurs sont de longues chaînes : pas de limite de longueur sur les chaînes.
max_string_line_length = false
files["tests/"] = { globals = { "core", "minetest", "mobs", "vector", "dump", "os" } }
files["tools/chester_dev/"] = { globals = { "core", "minetest" } }
files["tests/integration/chester_itest/"] = { globals = { "core", "minetest" } }
exclude_files = { ".deps/", ".run/", "tests/_tmp/", "dist/" }
