data:extend({
	{
		type = "recipe",
		name = "kj_stargate_signaled_placement",
		enabled = true,
		energy_required = 10,
		ingredients = {
            {type = "item", name = "kj_stargate", amount = 1},
            {type = "item", name = "steel-plate", amount = 50},
            {type = "item", name = "copper-cable",amount = 50},
            {type = "item", name = "small-lamp",  amount = 10},
            {type = "item", name = "refined-concrete",  amount = 59},
        },
		results = {{type = "item", name = "kj_stargate_signaled_placement", amount = 1}},
	},
	{
		type = "recipe",
		name = "kj_stargate_signaled_iris_placement",
		enabled = true,
		energy_required = 10,
		ingredients = {
            {type = "item", name = "kj_stargate_iris",  amount = 1},
            {type = "item", name = "kj_stargate_signaled_placement", amount = 1},
        },
		results = {{type = "item", name = "kj_stargate_signaled_iris_placement", amount = 1}},
	},
	{
		type = "recipe",
		name = "kj_stargate_iris",
		enabled = true,
		energy_required = 10,
		ingredients = {
            {type = "item", name = "steel-plate", amount = 200},
            {type = "item", name = "tungsten-plate", amount = 700},
            {type = "item", name = "holmium-plate", amount = 100},
        },
		results = {{type = "item", name = "kj_stargate_iris", amount = 1}},
	},
	{
		type = "recipe",
		name = "kj_stargate_placement",
		enabled = true,
		energy_required = 5,
		ingredients = {
            {type = "item", name = "kj_stargate", amount = 1},
            {type = "item", name = "stone", amount = 1000},
        },
		results = {{type = "item", name = "kj_stargate_placement", amount = 1}},
	},
	{
		type = "recipe",
		name = "kj_dhd",
		enabled = true,
		energy_required = 0.1,
		ingredients = {
            --{type = "item", name = "iron-plate", amount = 1},
        },
		results = {{type = "item", name = "kj_dhd", amount = 1}},
	},
	{
		type = "recipe",
		name = "kj_observatory",
		enabled = false,
		energy_required = 10,
		ingredients = {
            {type = "item", name = "iron-plate", amount = 30},
            {type = "item", name = "iron-gear-wheel", amount = 20},
            {type = "item", name = "electronic-circuit", amount = 20},
            {type = "item", name = "stone", amount = 50},
		},
		results = {{type = "item", name = "kj_observatory", amount = 1}},
	},
})