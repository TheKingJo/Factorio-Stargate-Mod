--hidden techs
data:extend({
	{
		type = "technology",
		name = "kj_sg_sky_activation",
        icon = "__kj_stargate__/graphics/dhd_icon.png",
        icon_size = 128,
		effects = {},
		hidden = true,
		unit = {count = 1, ingredients = {{"automation-science-pack", 1}}, time = 1},
	},
	{
		type = "technology",
		name = "kj_sg_first_connection",
        icon = "__kj_stargate__/graphics/dhd_icon.png",
        icon_size = 128,
		effects = {},
		hidden = true,
		unit = {count = 1, ingredients = {{"automation-science-pack", 1}}, time = 1},
	},

})

data:extend({
	{
		type = "technology",
		name = "kj_dhd",
        icon = "__kj_stargate__/graphics/dhd_icon.png",
        icon_size = 128,
		effects = {},
		research_trigger = {
			type = "mine-entity",
			entities = {
                "kj_dhd_auto_gen",
            }
		},
	},
	{
		type = "technology",
		name = "kj_stargate",
        icon = "__kj_stargate__/graphics/stargate_icon.png",
        icon_size = 128,
		effects = {},
		research_trigger = {
			type = "mine-entity",
			entities = {
                "kj_stargate_auto_gen",
            }
		},
	},
	{
		type = "technology",
		name = "kj_observatory",
        icon = "__space-exploration-graphics__/graphics/icons/telescope-xray.png",
        icon_size = 64,
		effects = {
			{
				type = "unlock-recipe",
				recipe = "kj_observatory",
			},
			{
				type = "unlock-recipe",
				recipe = "kj_stargate_placement",
			},
		},
		unit = {
			count = 100,
			ingredients = {
				{"automation-science-pack", 1},
				{"logistic-science-pack", 1},
			},
			time = 30
		},
		prerequisites = {"kj_stargate", "kj_dhd"},
	},



	{
		type = "technology",
		name = "kj_stargate_s",
        icon = "__kj_stargate__/graphics/s_icon.png",
        icon_size = 128,
		effects = {
			{
				type = "unlock-recipe",
				recipe = "kj_stargate_signaled_placement",
			},
		},
		research_trigger = {
			type = "build-entity",
			entity = "kj_stargate_placement",
		},
		prerequisites = {"kj_observatory", "circuit-network", "lamp", "concrete"},
	},
	{
		type = "technology",
		name = "kj_stargate_iris",
        icon = "__kj_stargate__/graphics/s_gate_iris_icon.png",
        icon_size = 128,
		effects = {
			{
				type = "unlock-recipe",
				recipe = "kj_stargate_signaled_iris_placement",
			},
			{
				type = "unlock-recipe",
				recipe = "kj_stargate_iris",
			},
		},
		research_trigger = {
			type = "craft-item",
			item = "tungsten-plate",
			count = 1000,
		},
		prerequisites = {"kj_stargate_s", "tungsten-steel", "holmium-processing"},
	},
})