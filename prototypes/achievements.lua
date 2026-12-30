local modname = "__kj_stargate__"

local function makeAchievement(def, index)
    local achievement = table.deepcopy(def)
    achievement.type = achievement.type or "achievement"
    achievement.order = achievement.order or string.format("z[kj_stargate]-%02d[%s]", index, achievement.name)
    achievement.icon = achievement.icon or (modname.."/graphics/icon.png")
    achievement.icon_size = achievement.icon_size or 128

    return achievement
end

local achievements = {
    {
        --first gate teleportation per player
        name = "kj_sg_ach_first_transit",
        icon = modname.."/graphics/gate_front_on.png",
        icon_size = 128,
    },
    {
        --first successfull sgate dial
        name = "kj_sg_ach_first_sgate_connection",
        icon = modname.."/graphics/s_icon.png",
        icon_size = 128,
    },
    {
        --visited 10 exoplanets
        name = "kj_sg_ach_visit_exoplanets",
        icon = modname.."/graphics/icon.png",
        icon_size = 128,
    },
    {
        --killed 50 entities with iris
        name = "kj_sg_ach_iris_kills",
        icon = modname.."/graphics/gate_front_iris.png",
        icon_size = 128,
    },
}

if #achievements > 0 then
    local prototypesToExtend = {}
    for i, def in ipairs(achievements) do
        prototypesToExtend[i] = makeAchievement(def, i)
    end
    data:extend(prototypesToExtend)
end
