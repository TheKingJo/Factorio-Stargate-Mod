--pocket dimensions (exoplanets) on one shared hidden surface
--each discovered pocket dimension gets an isolated rounded island
--generated with the map_gen_settings of a random vanilla host planet, surrounded by out-of-map buffer chunks

Pocket = {}

local CHUNK = 32
local RADIUS_CHUNKS = 14
local RADIUS_TILES = RADIUS_CHUNKS * CHUNK
local BUFFER_CHUNKS = 10
local STRIDE_CHUNKS = RADIUS_CHUNKS * 2 + 1 + BUFFER_CHUNKS
local CHUNKS_PER_TICK = 4

local VOID_MAP_GEN_SETTINGS = {
    default_enable_all_autoplace_controls = false,
    property_expression_names = {
        ["tile:out-of-map:probability"] = "1",
    },
    autoplace_settings = {
        tile = {
            treat_missing_as_default = false,
            settings = {
                ["out-of-map"] = {},
            },
        },
        entity = {treat_missing_as_default = false, settings = {}},
        decorative = {treat_missing_as_default = false, settings = {}},
    },
    cliff_settings = {richness = 0},
    no_enemies_mode = true,
}

function Pocket.getSurface(create)
    local surface = game.surfaces[pocketNames.surface]
    if surface or not create then return surface end

    surface = game.create_surface(pocketNames.surface, VOID_MAP_GEN_SETTINGS)

    for _, force in pairs(game.forces) do
        force.set_surface_hidden(surface, true)
    end

    return surface
end

local function isTileInLocation(x, y, loc)
    local dx = x - loc.center.x
    local dy = y - loc.center.y

    return (dx * dx + dy * dy) <= (RADIUS_TILES * RADIUS_TILES)
end

local function getLocationForChunk(chunkPos)
    local pd = storage.pocketDimAddresses
    if not pd or not pd.locations then return nil end

    for _, loc in pairs(pd.locations) do
        if math.abs(chunkPos.x - loc.chunkCenter.x) <= RADIUS_CHUNKS
            and math.abs(chunkPos.y - loc.chunkCenter.y) <= RADIUS_CHUNKS then
            return loc
        end
    end

    return nil
end

function Pocket.getLocationAt(position)
    local pd = storage.pocketDimAddresses
    if not pd or not pd.locations or not position then return nil end

    local px = position.x or position[1]
    local py = position.y or position[2]
    local cx = math.floor(px / CHUNK)
    local cy = math.floor(py / CHUNK)

    return getLocationForChunk({x = cx, y = cy})
end

function Pocket.getHostWorldAt(position)
    local loc = Pocket.getLocationAt(position)

    return (loc and loc.hostWorld) or "nauvis"
end

local NAME_SYLLABLES = {
    nauvis = {
        prefix = {"Al", "Bel", "Cor", "Dar", "El", "Kel", "Lor", "Mar", "Nor", "Or", "Sar", "Tal", "Val", "Ver"},
        middle = {"a", "e", "en", "er", "il", "in", "or", "ul", "an", "ar"},
        suffix = {"is", "on", "ia", "or", "an", "en", "os", "um", "ar", "a"},
    },
    vulcanus = {
        prefix = {"Drak", "Gor", "Ign", "Krag", "Mag", "Mor", "Ruk", "Skar", "Tor", "Vulk", "Zar", "Bruk", "Khor"},
        middle = {"ak", "ar", "gr", "or", "uk", "ur", "az", "ok", "ash"},
        suffix = {"ath", "or", "ok", "ar", "us", "ash", "urn", "ak", "on"},
    },
    fulgora = {
        prefix = {"Ex", "Fulg", "Kel", "Lux", "Nex", "Syl", "Vex", "Vol", "Xel", "Zeph", "Crys", "Stry"},
        middle = {"ar", "el", "en", "il", "ir", "is", "ol", "yr", "ex"},
        suffix = {"ix", "is", "ys", "a", "ion", "ex", "il", "or", "es"},
    },
    gleba = {
        prefix = {"Bel", "Flo", "Gleb", "Lum", "Myr", "Nol", "Olu", "Shal", "Sol", "Umb", "Vel", "Yul"},
        middle = {"ab", "el", "im", "ol", "um", "un", "al", "ob", "ul"},
        suffix = {"a", "u", "ia", "oa", "um", "is", "or", "ea", "bo"},
    },
    aquilo = {
        prefix = {"Aqu", "Crys", "Eis", "Fros", "Glac", "Is", "Niv", "Pol", "Ser", "Thal", "Vyr", "Zir"},
        middle = {"al", "el", "en", "il", "in", "ir", "is", "ul", "yr"},
        suffix = {"is", "ia", "ith", "ol", "on", "ar", "en", "os", "a"},
    },
}

local function isPocketNameUsed(name)
    local pd = storage.pocketDimAddresses

    for _, addr in pairs(pd.addresses) do
        if addr.name == name then return true end
    end

    return false
end

---unique procedural planet name styled after given hostWorld (2-4 syllables)
function Pocket.generateName(hostWorld)
    local pool, name = NAME_SYLLABLES[hostWorld] or NAME_SYLLABLES.nauvis, nil

    for _ = 1, 30 do
        local parts = {pool.prefix[math.random(#pool.prefix)]}
        local midCount = math.random(0, 2) --2 to 4 syllables in total
        for _ = 1, midCount do
            parts[#parts + 1] = pool.middle[math.random(#pool.middle)]
        end
        parts[#parts + 1] = pool.suffix[math.random(#pool.suffix)]
        name = table.concat(parts)
        if not isPocketNameUsed(name) then
            return name
        end
    end

    return name .. "-" .. math.random(10, 99)
end

local function pickRandomHostWorld()
    local available = {}
    for _, name in ipairs(POCKET_HOST_WORLDS) do
        if game.planets[name] and game.planets[name].prototype and game.planets[name].prototype.map_gen_settings then
            table.insert(available, name)
        end
    end
    if #available == 0 then return "nauvis" end

    return available[math.random(#available)]
end

local function ensureSolidGround(surface, center, halfW, halfH)
    local area = {
        left_top = {x = center.x - halfW, y = center.y - halfH},
        right_bottom = {x = center.x + halfW, y = center.y + halfH},
    }
    for _, ent in pairs(surface.find_entities_filtered{area = area}) do
        if ent.valid and ent.type ~= "character" then
            ent.destroy()
        end
    end

    local tiles = {}
    local minX, maxX = math.floor(area.left_top.x), math.ceil(area.right_bottom.x)
    local minY, maxY = math.floor(area.left_top.y), math.ceil(area.right_bottom.y)

    for x = minX, maxX do
        for y = minY, maxY do
            tiles[#tiles + 1] = {name = "landfill", position = {x, y}}
        end
    end


    surface.set_tiles(tiles, true)
end

---generates new rounded pocket dimension area, spawns unminable manual gate + DHD, returns the gate object
function Pocket.createArea(pocketAddress)
    local pd = storage.pocketDimAddresses
    local hostWorld = pickRandomHostWorld()
    local slot = #pd.locations + 1
    local chunkCenter = {x = slot * STRIDE_CHUNKS, y = 0}
    local center = {
        x = chunkCenter.x * CHUNK + CHUNK / 2,
        y = chunkCenter.y * CHUNK + CHUNK / 2,
    }

    local location = {
        address = pocketAddress,
        hostWorld = hostWorld,
        center = center,
        chunkCenter = chunkCenter,
        gate = nil,
        dhd = nil,
    }
    pd.locations[slot] = location

    local surface = Pocket.getSurface(true)
    local baseMgs = game.planets[hostWorld].prototype.map_gen_settings
    local mgs = table.deepcopy(baseMgs)
    mgs.seed = math.random(1, 2147483647)
    mgs.starting_points = {center}

    --apply host planet's map_gen_settings and generate only the 3x3 center chunks
    --so the gate and DHD can be placed immediately without a lag spike
    surface.map_gen_settings = mgs
    surface.request_to_generate_chunks(center, 1)
    surface.force_generate_chunk_requests()
    --reset back to void until the queued background generator runs
    surface.map_gen_settings = VOID_MAP_GEN_SETTINGS

    --queue all remaining chunks inside the island circle, sorted center-outward
    local remainingChunks = {}
    local r2 = RADIUS_CHUNKS * RADIUS_CHUNKS
    for dx = -RADIUS_CHUNKS, RADIUS_CHUNKS do
        for dy = -RADIUS_CHUNKS, RADIUS_CHUNKS do
            if math.abs(dx) > 1 or math.abs(dy) > 1 then
                local ndx = math.max(0, math.abs(dx) - 0.5)
                local ndy = math.max(0, math.abs(dy) - 0.5)
                if ndx * ndx + ndy * ndy <= r2 then
                    remainingChunks[#remainingChunks + 1] = {
                        x = chunkCenter.x + dx,
                        y = chunkCenter.y + dy,
                        d2 = dx * dx + dy * dy,
                    }
                end
            end
        end
    end
    table.sort(remainingChunks, function(a, b) return a.d2 < b.d2 end)

    storage.tasks.pocketGen = storage.tasks.pocketGen or {} --TODO remove this check later
    local queue = storage.tasks.pocketGen
    --if another PD was mid-generation, force it to re-apply its own map_gen_settings next tick
    if queue[1] then
        queue[1].mgsApplied = false
    end
    queue[#queue + 1] = {
        mgs = mgs,
        chunks = remainingChunks,
        index = 1,
        mgsApplied = false,
    }

    --find or prepare safe ground for the manual stargate
    local gatePos = surface.find_non_colliding_position(SGNAMES.placement, center, 24, 1)
    if not gatePos then
        ensureSolidGround(surface, center, 6, 5)
        gatePos = center
    end

    OnBuilt({entity = surface.create_entity{
        name = SGNAMES.placement,
        position = gatePos,
        force = "neutral",
    }})

    local gateEntity = surface.find_entities_filtered{
        name = SGNAMES.entity,
        position = util.vector2Add(gatePos, {x = 0, y = entOffY.ent}),
        radius = 2,
        limit = 1,
    }[1]
    local gateObj = gateEntity and util.findInGlobal("stargate", gateEntity)
    if gateObj then
        gateObj.unminable = true
        gateObj.entity.minable_flag = false
        gateObj.hostWorld = hostWorld
        gateObj.pocketLocation = location
    end

    local dhdDesiredPos = {x = gatePos.x + 7, y = gatePos.y + 1.5}
    local dhdPos = surface.find_non_colliding_position(SGNAMES.dhdName, dhdDesiredPos, 10, 0.5)
    if not dhdPos then
        ensureSolidGround(surface, dhdDesiredPos, 2, 2)
        dhdPos = dhdDesiredPos
    end

    local dhdEnt = surface.create_entity{
        name = SGNAMES.dhdName,
        position = dhdPos,
        force = "neutral",
    }
    OnBuilt({entity = dhdEnt})
    local dhdObj = util.findInGlobal("dhd", dhdEnt)
    if dhdObj then
        dhdObj.hostWorld = hostWorld
        location.dhd = dhdObj
    end

    location.gate = gateObj
    pocketAddress.location = location
    pocketAddress.hostWorld = hostWorld
    pocketAddress.name = Pocket.generateName(hostWorld)

    return gateObj
end

---processes queued pocket dimension chunk generation spread across ticks
function Pocket.processGenQueue()
    local queue = storage.tasks and storage.tasks.pocketGen
    if not queue or #queue == 0 then return end

    local surface = Pocket.getSurface(false)
    if not surface then
        storage.tasks.pocketGen = {}

        return
    end

    local task = queue[1]
    if not task.mgsApplied then
        surface.map_gen_settings = task.mgs
        task.mgsApplied = true
    end

    local requested = false
    for _ = 1, CHUNKS_PER_TICK do
        local c = task.chunks[task.index]
        if not c then break end
        task.index = task.index + 1

        if not surface.is_chunk_generated(c) then
            surface.request_to_generate_chunks({c.x * CHUNK + 16, c.y * CHUNK + 16}, 0)
            requested = true
        end
    end

    if requested then
        surface.force_generate_chunk_requests()
    end

    if task.index > #task.chunks then
        table.remove(queue, 1)
        if #queue == 0 then
            surface.map_gen_settings = VOID_MAP_GEN_SETTINGS
        end
    end
end

--------------------------------------------------------------------------------
--Events
--------------------------------------------------------------------------------

function Pocket.OnChunkGenerated(e)
    local surface = e.surface
    local area = e.area
    local lt = area.left_top
    local loc = getLocationForChunk(e.position)

    if not loc then
        --if void map_gen_settings already produced out-of-map, nothing to do
        if surface.get_tile(lt.x, lt.y).name == "out-of-map" then
            game.print("s")
            return
        end

        --fallback: outside any registered pocket dimension -> wipe to out-of-map
        for _, ent in pairs(surface.find_entities_filtered{area = area}) do
            if ent.valid and ent.type ~= "character" then
                ent.destroy()
            end
        end
        surface.destroy_decoratives{area = area}

        local tiles, i = {}, 0
        for x = lt.x, lt.x + CHUNK - 1 do
            for y = lt.y, lt.y + CHUNK - 1 do
                i = i + 1
                tiles[i] = {name = "out-of-map", position = {x, y}}
            end
        end
        surface.set_tiles(tiles, true)

        return
    end

    --check if chunk is completely inside the circle
    local r2 = RADIUS_TILES * RADIUS_TILES
    local cx, cy = loc.center.x, loc.center.y
    local c1 = (lt.x - cx)^2 + (lt.y - cy)^2
    local c2 = (lt.x + CHUNK - cx)^2 + (lt.y - cy)^2
    local c3 = (lt.x - cx)^2 + (lt.y + CHUNK - cy)^2
    local c4 = (lt.x + CHUNK - cx)^2 + (lt.y + CHUNK - cy)^2

    if c1 <= r2 and c2 <= r2 and c3 <= r2 and c4 <= r2 then
        return
    end

    --edge chunk: trim tiles outside the circle to out-of-map with cliff transitions
    local tiles, i = {}, 0
    for x = lt.x, lt.x + CHUNK - 1 do
        for y = lt.y, lt.y + CHUNK - 1 do
            if not isTileInLocation(x + 0.5, y + 0.5, loc) then
                i = i + 1
                tiles[i] = {name = "out-of-map", position = {x, y}}
            end
        end
    end

    if i > 0 then
        for _, ent in pairs(surface.find_entities_filtered{area = area}) do
            if ent.valid and ent.type ~= "character" and not isTileInLocation(ent.position.x, ent.position.y, loc) then
                ent.destroy()
            end
        end
        surface.set_tiles(tiles, true)
    end
end

local function unchartLocation(force, loc, surface)
    local minX = loc.chunkCenter.x - RADIUS_CHUNKS - 1
    local maxX = loc.chunkCenter.x + RADIUS_CHUNKS + 1
    local minY = loc.chunkCenter.y - RADIUS_CHUNKS - 1
    local maxY = loc.chunkCenter.y + RADIUS_CHUNKS + 1

    for cx = minX, maxX do
        for cy = minY, maxY do
            force.unchart_chunk({x = cx, y = cy}, surface)
        end
    end
end

--uncharts all pocket dimension islands that currently have no player of this force on them
function Pocket.unchartUnusedAreas(force)
    if not force or not force.valid then return end
    local surface = Pocket.getSurface(false)
    if not surface then return end
    local pd = storage.pocketDimAddresses
    if not pd or not pd.locations then return end

    local occupied = {}
    for _, player in pairs(force.connected_players) do
        if player.valid and player.physical_surface == surface then
            local loc = Pocket.getLocationAt(player.physical_position)
            if loc then occupied[loc] = true end
        end
    end

    for _, loc in pairs(pd.locations) do
        if not occupied[loc] then
            unchartLocation(force, loc, surface)
        end
    end
end

--prevents building radars (and radar ghosts) on the pocket dimension surface
function Pocket.blockRadar(e)
    local ent = e.entity
    if not ent or not ent.valid or not util.isPocketSurface(ent.surface) then return false end

    local isRadar = ent.type == "radar" or (ent.type == "entity-ghost" and ent.ghost_type == "radar")
    if not isRadar then return false end

    local pos = ent.position
    local surface = ent.surface
    local player = e.player_index and game.players[e.player_index]

    if ent.type == "radar" then
        local stack = e.stack
        if not (stack and stack.valid_for_read) then
            local placeBy = ent.prototype.items_to_place_this
            if placeBy and placeBy[1] then
                stack = {name = placeBy[1].name, count = placeBy[1].count or 1, quality = ent.quality}
            end
        end

        if stack then
            if player and player.valid then
                player.insert(stack)
            else
                surface.spill_item_stack{position = pos, stack = stack, enable_looted = true}
            end
        end
    end

    ent.destroy()

    if player and player.valid then
        player.create_local_flying_text{text = {"pocketNoRadar"}, position = pos}
    end

    return true
end

function Pocket.OnPlayerChangedSurface(e)
    local player = game.players[e.player_index]

    if not player or not player.valid then return end
    Pocket.unchartUnusedAreas(player.force)
end

function Pocket.OnPlayerChangedForce(e)
    local player = game.players[e.player_index]

    if e.force and e.force.valid then
        Pocket.unchartUnusedAreas(e.force)
    end
    if player and player.valid then
        Pocket.unchartUnusedAreas(player.force)
    end
end

function Pocket.OnPlayerGone(e)
    local player = game.players[e.player_index]

    if not player or not player.valid then return end
    Pocket.unchartUnusedAreas(player.force)
end

function Pocket.OnForceCreated(e)
    local surface = Pocket.getSurface(false)

    if surface then
        e.force.set_surface_hidden(surface, true)
    end
end

function Pocket.OnPreSurfaceDeleted(e)
    local surface = game.surfaces[e.surface_index]

    if util.isPocketSurface(surface) then
        storage.pocketDimAddresses = nil
        if storage.tasks then
            storage.tasks.pocketGen = {}
        end
    end
end
