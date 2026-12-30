local modname = "__kj_stargate__"

for _,instrument in pairs(data.raw["programmable-speaker"]["programmable-speaker"].instruments) do
	if instrument.name == "alarms" then
		table.insert(instrument.notes, {name = "kj_sg_alarm",  sound = {filename = modname.."/sounds/alarm.ogg"}})
		table.insert(instrument.notes, {name = "kj_sg_code9",  sound = {filename = modname.."/sounds/code9.ogg"}})
	end
end

data:extend({
	{
		type = "sound",
		name = "kj_stargate_found_glyph",
		filename = modname.."/sounds/glyphFound.ogg",
		volume = 1,
		category = "environment",
		audible_distance_modifier = 3,
	},
	{
		type = "sound",
		name = "kj_stargate_found_address",
		filename = modname.."/sounds/addressFound.ogg",
		volume = 1,
		category = "environment",
		audible_distance_modifier = 3,
	},
})

data:extend({
	{
		type = "sound",
		name = "kj_stargate_dhd_connect",
		filename = modname.."/sounds/dhd_connect.ogg",
		volume = 1,
		category = "environment",
		audible_distance_modifier = 1,
	},
	{
		type = "sound",
		name = "kj_stargate_open",
		filename = modname.."/sounds/gate_open.ogg",
		volume = 1,
		category = "environment",
		audible_distance_modifier = 1,
	},
	{
		type = "sound",
		name = "kj_stargate_close",
		filename = modname.."/sounds/gate_close.ogg",
		volume = 1,
		category = "environment",
		audible_distance_modifier = 1,
	},
	{
		type = "sound",
		name = "kj_stargate_fail",
		filename = modname.."/sounds/gate_fail.ogg",
		volume = 0.75,
		category = "environment",
		audible_distance_modifier = 0.75,
	},
	{
		type = "sound",
		name = "kj_stargate_s_fail",
		filename = modname.."/sounds/s_gate_fail.ogg",
		volume = 0.65,
		category = "environment",
		audible_distance_modifier = 0.75,
	},
	{
		type = "sound",
		name = "kj_stargate_enter",
		variations = sound_variations(modname.."/sounds/gate_enter", 3, 0.75),
		category = "environment",
		audible_distance_modifier = 0.75,
		aggregation = {max_count = 5, remove = false, count_already_playing = true, volume_reduction_rate = 0.3},
	},
})

data:extend({
	{
		type = "sound",
		name = "kj_stargate_iris_hit",
		variations = sound_variations(modname.."/sounds/iris_hit", 3, 0.75),
		category = "environment",
		audible_distance_modifier = 1,
		aggregation = {max_count = 5, remove = false, count_already_playing = true, volume_reduction_rate = 0.3},
	},
})

data:extend({
	{
		type = "sound",
		name = "kj_stargate_dhd",
		variations = sound_variations(modname.."/sounds/dhd", 7, 1),
		category = "environment",
		audible_distance_modifier = 0.75,
	},
	{
		type = "sound",
		name = "kj_stargate_dhdc",
		filename = modname.."/sounds/dhd_c.ogg",
		volume = 1,
		category = "environment",
		audible_distance_modifier = 0.75,
	},
})