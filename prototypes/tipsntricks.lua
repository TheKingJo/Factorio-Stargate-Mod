local simulations = require("prototypes.simulations")

data:extend({
    {
        type = "tips-and-tricks-item-category",
        name = "kj_stargate",
        order = "stargate",

    },
    {
        type = "tips-and-tricks-item",
        name = "kj_sg_observatory",
        tag = "[item=kj_stargate_placement]",
        category = "kj_stargate",
        simulation = simulations.observatory,
        is_title = true,
        order = "a",
        trigger = {
            type = "and",
            triggers = {
                {
                    type = "build-entity",
                    entity = "kj_stargate_placement",
                    count = 1,
                },
                {
                    type = "build-entity",
                    entity = "kj_dhd",
                    count = 1,
                },
            },
        },
    },
    {
        type = "tips-and-tricks-item",
        name = "kj_sg_sky",
        tag = "[tile=empty-space]",
        category = "kj_stargate",
        simulation = simulations.sky,
        is_title = false,
        order = "b",
        dependencies = {"kj_sg_observatory"},
        trigger = {
            type = "and",
            triggers = {
                {
                    type = "dependencies-met",
                },
                {
                    type = "research",
                    technology = "kj_sg_sky_activation",
                },
            },
        },
    },
})