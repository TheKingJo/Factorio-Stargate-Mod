local modname = "__kj_stargate__"
local chars = {}

for i = string.byte("A"), string.byte("S") do
    table.insert(chars, string.char(i))
end
for i = string.byte("a"), string.byte("s") do
    table.insert(chars, string.char(i))
end
for i, char in ipairs(chars) do
    data:extend({
        {
            type = "virtual-signal",
            name = "kj_sg_glyph_"..char,
            icon = modname.."/graphics/glyphs/"..string.format("%04d", i+1)..".png",
            icon_size = 128,
            localised_name = {"", {"virtual-signal-name.kj_sg_glyph"}, " ", tostring(i-1)},
            localised_description = {"", {"virtual-signal-description.kj_sg_glyph"}, tostring(i-1)},
            order = tostring(string.format("%03d", i-1)),
            subgroup = "kj_dhd_glyphs",
        },
        {
            type = "sprite",
            name = "kj_sg_glyph_"..char,
            filename = modname.."/graphics/glyphs/"..string.format("%04d", i+1)..".png",
            scale = 0.5,
            size = 128,
        },
        {
            type = "sprite",
            name = "kj_sg_glyph_mask_"..char,
            filename = modname.."/graphics/glyphs/mask/"..string.format("%04d", i+1)..".png",
            scale = 0.25,
            size = 256,
        },
    })
end

data:extend({
    {
        type = "virtual-signal",
        name = "kj_sg_glyph_connect",
        icon = modname.."/graphics/glyphs/connect.png",
        icon_size = 128,
        order = "z-connect",
        subgroup = "kj_dhd_glyphs",
    },
    {
        type = "virtual-signal",
        name = "kj_sg_glyph_poo_1",
        icon = modname.."/graphics/glyphs/0001.png",
        icon_size = 128,
        localised_name = {"", {"virtual-signal-name.kj_sg_glyph_poo"}, " 1"},
        localised_description = {"", {"virtual-signal-description.kj_sg_glyph_poo"}, " 1"},
        order = "poo-1",
        subgroup = "kj_dhd_glyphs",
    },
    {
        type = "virtual-signal",
        name = "kj_sg_glyph_poo_2",
        icon = modname.."/graphics/glyphs/0040.png",
        icon_size = 128,
        localised_name = {"", {"virtual-signal-name.kj_sg_glyph_poo"}, " 2"},
        localised_description = {"", {"virtual-signal-description.kj_sg_glyph_poo"}, " 2"},
        order = "poo-1",
        subgroup = "kj_dhd_glyphs",
    },
    {
        type = "virtual-signal",
        name = "kj_sg_glyph_poo_3",
        icon = modname.."/graphics/glyphs/0041.png",
        icon_size = 128,
        localised_name = {"", {"virtual-signal-name.kj_sg_glyph_poo"}, " 3"},
        localised_description = {"", {"virtual-signal-description.kj_sg_glyph_poo"}, " 3"},
        order = "poo-1",
        subgroup = "kj_dhd_glyphs",
    },
    {
        type = "virtual-signal",
        name = "kj_sg_glyph_poo_4",
        icon = modname.."/graphics/glyphs/0042.png",
        icon_size = 128,
        localised_name = {"", {"virtual-signal-name.kj_sg_glyph_poo"}, " 4"},
        localised_description = {"", {"virtual-signal-description.kj_sg_glyph_poo"}, " 4"},
        order = "poo-1",
        subgroup = "kj_dhd_glyphs",
    },
    {
        type = "virtual-signal",
        name = "kj_sg_glyph_poo_5",
        icon = modname.."/graphics/glyphs/0043.png",
        icon_size = 128,
        localised_name = {"", {"virtual-signal-name.kj_sg_glyph_poo"}, " 5"},
        localised_description = {"", {"virtual-signal-description.kj_sg_glyph_poo"}, " 5"},
        order = "poo-1",
        subgroup = "kj_dhd_glyphs",
    },

    {
        type = "virtual-signal",
        name = "kj_sg_gate_on",
        icon = modname.."/graphics/gate_front_on.png",
        icon_size = 128,
        order = "gate-on",
        subgroup = "kj_stargate",
    },
    {
        type = "virtual-signal",
        name = "kj_sg_gate_off",
        icon = modname.."/graphics/gate_front.png",
        icon_size = 128,
        order = "gate-off",
        subgroup = "kj_stargate",
    },
    {
        type = "virtual-signal",
        name = "kj_sg_gate_iris",
        icon = modname.."/graphics/gate_front_iris.png",
        icon_size = 128,
        order = "gate-iris",
        subgroup = "kj_stargate",
    },
})
data:extend({
    {
        type = "sprite",
        name = "kj_sg_gate_on",
        filename = modname.."/graphics/gate_front_on.png",
        scale = 0.3,
        size = 128,
    },
    {
        type = "sprite",
        name = "kj_sg_gate_iris",
        filename = modname.."/graphics/gate_front_iris.png",
        scale = 0.3,
        size = 128,
    },
    {
        type = "sprite",
        name = "kj_sg_glyph_poo_1",
        filename = modname.."/graphics/glyphs/0001.png",
        size = 128,
    },
    {
        type = "sprite",
        name = "kj_sg_glyph_poo_2",
        filename = modname.."/graphics/glyphs/0040.png",
        size = 128,
    },
    {
        type = "sprite",
        name = "kj_sg_glyph_poo_3",
        filename = modname.."/graphics/glyphs/0041.png",
        size = 128,
    },
    {
        type = "sprite",
        name = "kj_sg_glyph_poo_4",
        filename = modname.."/graphics/glyphs/0042.png",
        size = 128,
    },
    {
        type = "sprite",
        name = "kj_sg_glyph_poo_5",
        filename = modname.."/graphics/glyphs/0043.png",
        size = 128,
    },


    {
        type = "sprite",
        name = "kj_sg_glyph_connect",
        filename = modname.."/graphics/glyphs/connect.png",
        size = 128,
    },
})