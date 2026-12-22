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

    table.insert(data.raw["simple-entity-with-owner"]["kj_stargate_auto_gen"].resistances, {
        type = dmgType.name,
        decrease = 0,
        percent  = 100
    })
    table.insert(data.raw["simple-entity-with-owner"]["kj_dhd_auto_gen"].resistances, {
        type = dmgType.name,
        decrease = 0,
        percent  = 100
    })
    ::continue::
end

--assign soundtracks of all vanilla planets to the pocket dimension surface
local vanillaPlanets = {nauvis = true, vulcanus = true, fulgora = true, gleba = true, aquilo = true}

for _, track in pairs(data.raw["ambient-sound"] or {}) do
    if (track.track_type == "main-track" or track.track_type == "interlude") and not track.play_on_all_surfaces then
        local match = false

        if track.planets then
            for _, planet in pairs(track.planets) do
                if vanillaPlanets[planet] then match = true break end
            end
        end

        if match then
            track.surface_names = track.surface_names or {}
            table.insert(track.surface_names, "kj_sg_pocket")
        end
    end
end

--allow out-of-map to be selected via map_gen_settings (probability -inf so it never spawns unless explicitly overridden)
if data.raw.tile["out-of-map"] and not data.raw.tile["out-of-map"].autoplace then
    data.raw.tile["out-of-map"].autoplace = {
        probability_expression = "-inf",
    }
end