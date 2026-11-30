local simulations = require("prototypes.simulations")

data:extend({
    {
        type = "tips-and-tricks-item-category",
        name = "kj_stargate",
        order = "stargate",

    },
    {
        type = "tips-and-tricks-item",
        name = "kj_sg_tips_observatory",
        tag = "[img=kj_sg_gate_on]",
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
        name = "kj_sg_tips_sky",
        tag = "[tile=empty-space]",
        category = "kj_stargate",
        simulation = simulations.sky,
        is_title = false,
        indent = 1,
        order = "b",
        dependencies = {"kj_sg_tips_observatory"},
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
    {
        type = "tips-and-tricks-item",
        name = "kj_sg_tips_gate",
        tag = "[item=kj_dhd]",
        category = "kj_stargate",
        simulation = simulations.gate,
        is_title = false,
        indent = 1,
        order = "c",
        dependencies = {"kj_sg_tips_sky"},
        trigger = {
            type = "and",
            triggers = {
                {
                    type = "dependencies-met",
                },
                {
                    type = "research",
                    technology = "kj_sg_first_address",
                },
            },
        },
    },
    {
        type = "tips-and-tricks-item",
        name = "kj_sg_tips_s_gate",
        tag = "[item=kj_stargate_signaled_placement]",
        category = "kj_stargate",
        simulation = simulations.s_gate,
        is_title = false,
        indent = 1,
        order = "d",
        dependencies = {"kj_sg_tips_gate"},
        trigger = {
            type = "and",
            triggers = {
                {
                    type = "dependencies-met",
                },
                {
                    type = "research",
                    technology = "kj_stargate_s",
                },
            },
        },
    },
    {
        type = "tips-and-tricks-item",
        name = "kj_sg_tips_iris",
        tag = "[item=kj_stargate_iris]",
        category = "kj_stargate",
        simulation = simulations.iris_gate,
        is_title = false,
        indent = 2,
        order = "e",
        dependencies = {"kj_sg_tips_s_gate"},
        trigger = {
            type = "and",
            triggers = {
                {
                    type = "dependencies-met",
                },
                {
                    type = "research",
                    technology = "kj_stargate_iris",
                },
            },
        },
    },
})