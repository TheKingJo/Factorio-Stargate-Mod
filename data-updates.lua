require("constants")

for _, dmgType in pairs(data.raw["damage-type"]) do
    if dmgType.name == "explosion" or dmgType.name == "physical" then goto continue end

    table.insert(data.raw["electric-pole"]["kj_stargate_pole_visible_right"].resistances, {
        type = dmgType.name,
        decrease = 0,
        percent  = 100
    })
    table.insert(data.raw["electric-pole"]["kj_stargate_pole_visible_left"].resistances, {
        type = dmgType.name,
        decrease = 0,
        percent  = 100
    })

    table.insert(data.raw["simple-entity-with-owner"]["kj_stargate_entity"].resistances, {
        type = dmgType.name,
        decrease = 0,
        percent  = 100
    })
    table.insert(data.raw["electric-energy-interface"]["kj_stargate_entity_signaled"].resistances, {
        type = dmgType.name,
        decrease = 0,
        percent  = 100
    })
    table.insert(data.raw["assembling-machine"]["kj_dhd"].resistances, {
        type = dmgType.name,
        decrease = 0,
        percent  = 100
    })

    table.insert(data.raw["simple-entity"]["kj_stargate_auto_gen"].resistances, {
        type = dmgType.name,
        decrease = 0,
        percent  = 100
    })
    table.insert(data.raw["simple-entity"]["kj_dhd_auto_gen"].resistances, {
        type = dmgType.name,
        decrease = 0,
        percent  = 100
    })

    for _, colliderName in ipairs({"kj_stargate_colliderVert", "kj_stargate_colliderHoriShort", "kj_stargate_colliderHoriBig"}) do
        table.insert(data.raw["simple-entity"][colliderName].resistances, {
            type = dmgType.name,
            decrease = 0,
            percent  = 100
        })
    end
    for _, colliderName in ipairs({"kj_stargate_colliderHoriLong", "kj_stargate_colliderHoriLonger", "kj_stargate_colliderDiag"}) do
        table.insert(data.raw["simple-entity-with-force"][colliderName].resistances, {
            type = dmgType.name,
            decrease = 0,
            percent  = 100
        })
    end
    ::continue::
end

--create hidden clone planets for all vanilla planets to host pocketDims
local pocketPlanetByVanilla = {}
for i, name in ipairs(POCKET_HOST_WORLDS) do
    local basePlanet = data.raw.planet and data.raw.planet[name]
    if basePlanet then
        local pocketName = pocketNames.byHost[name]
        local clone = table.deepcopy(basePlanet)
        clone.name = pocketName
        clone.hidden = true
        clone.hidden_in_factoriopedia = true
        clone.draw_orbit = false
        clone.auto_save_on_first_trip = false
        clone.map_gen_settings = nil
        clone.map_seed_offset = (clone.map_seed_offset or 0) + 10000 + i * 1000
        clone.localised_name = {"", basePlanet.localised_name or {"space-location-name."..name}, " (Pocket Dim)"}
        clone.localised_description = basePlanet.localised_description or {"space-location-description."..name}
        data:extend({clone})
        pocketPlanetByVanilla[name] = pocketName
    end
end

--assign each vanilla planet's soundtracks to its corresponding pocketDim planet
for _, track in pairs(data.raw["ambient-sound"] or {}) do
    if (track.track_type == "main-track" or track.track_type == "interlude") and not track.play_on_all_surfaces then
        if track.planets then
            local toAdd = {}
            for _, planet in pairs(track.planets) do
                local pocketName = pocketPlanetByVanilla[planet]
                if pocketName then
                    toAdd[#toAdd + 1] = pocketName
                end
            end
            for _, pocketName in ipairs(toAdd) do
                table.insert(track.planets, pocketName)
            end
        end
    end
end
