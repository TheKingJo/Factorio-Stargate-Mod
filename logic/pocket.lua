--pocketDims (exoplanets) hosted on one dedicated hidden clone planet per vanilla planet
--each discovered pocket dimension gets isolated circle zone on host planet's pocket surface
--chunks generate on demand with the planet's native map_gen_settings and are trimmed to out-of-map outside the circle

Pocket = {}

local CHUNK = 32
local RADIUS_CHUNKS = 14
local RADIUS_TILES = RADIUS_CHUNKS * CHUNK
local BUFFER_CHUNKS = 16
local STRIDE_CHUNKS = RADIUS_CHUNKS * 2 + 1 + BUFFER_CHUNKS
local REMOTE_CHART_RADIUS = 64

--planet-specific natural ground tile palettes (ordered for smooth transitions)
local NATURAL_GROUND_TILES = {
    nauvis = {
        {"grass-1", "grass-2", "grass-3", "grass-4", "dirt-4"},
        {"dirt-1", "dirt-2", "dirt-3", "dirt-5", "dry-dirt"},
        {"red-desert-0", "red-desert-1", "red-desert-2", "red-desert-3"},
    },
    vulcanus = {
        {"volcanic-soil-dark", "volcanic-soil-light", "volcanic-ash-soil", "volcanic-ash-dark", "volcanic-ash-flats"},
        {"volcanic-smooth-stone", "volcanic-ash-light", "volcanic-ash-flats", "volcanic-pumice-stones"},
    },
    fulgora = {
        {"fulgoran-sand", "fulgoran-dust", "fulgoran-dunes", "fulgoran-rock"},
    },
    gleba = {
        {"midland-cracked-lichen", "midland-cracked-lichen-dark", "midland-cracked-lichen-dull", "midland-turquoise-bark"},
        {"midland-yellow-crust", "midland-yellow-crust-2", "midland-yellow-crust-3", "midland-cracked-lichen"},
    },
    aquilo = {
        {"snow-flat", "snow-lumpy", "snow-patchy", "snow-crests", "ice-rough", "ice-smooth"},
    },
}

function Pocket.getSurface(hostWorld, create)
    local planetName = pocketNames.byHost[hostWorld]
    if not planetName then return nil end

    local surface = game.surfaces[planetName]
    if surface or not create then return surface end

    local planet = game.planets[planetName]
    if not planet then return nil end

    surface = planet.create_surface()

    --apply host planet's map_gen_settings since hidden clone prototype omits them to stay hidden from new-game map generator sliders
    local basePlanet = game.planets[hostWorld]
    if basePlanet and basePlanet.prototype and basePlanet.prototype.map_gen_settings then
        local mgs = table.deepcopy(basePlanet.prototype.map_gen_settings)
        mgs.seed = surface.map_gen_settings.seed
        surface.map_gen_settings = mgs
    end

    for _, force in pairs(game.forces) do
        force.set_surface_hidden(surface, true)
    end

    return surface
end

local function isTileInLocation(x, y, location)
    local dx = x - location.center.x
    local dy = y - location.center.y

    return (dx * dx + dy * dy) <= (RADIUS_TILES * RADIUS_TILES)
end

local function getLocationForChunk(surfaceName, chunkPos)
    local pocketDim = storage.pocketDims
    if not pocketDim or not pocketDim.locations then return nil end

    local hostWorld = util.getPocketHostWorld(surfaceName)
    local hostLocs = hostWorld and pocketDim.locations[hostWorld]
    if not hostLocs then return nil end

    for _, location in pairs(hostLocs) do
        if math.abs(chunkPos.x - location.chunkCenter.x) <= RADIUS_CHUNKS
            and math.abs(chunkPos.y - location.chunkCenter.y) <= RADIUS_CHUNKS then
            return location
        end
    end

    return nil
end

function Pocket.getLocationAt(surface, position)
    if not surface or not position then return nil end

    local sName = type(surface) == "string" and surface or surface.name
    local px = position.x or position[1]
    local py = position.y or position[2]
    local cx = math.floor(px / CHUNK)
    local cy = math.floor(py / CHUNK)

    return getLocationForChunk(sName, {x = cx, y = cy})
end

function Pocket.getHostWorldAt(surface)
    return util.getPocketHostWorld(surface) or "nauvis"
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
    local pocketDim = storage.pocketDims

    for _, addr in pairs(pocketDim.addresses) do
        if addr.name == name then return true end
    end

    return false
end

--unique procedural planet name styled after given hostWorld (2-4 syllables)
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
        local pocketName = pocketNames.byHost[name]
        if pocketName and game.planets[pocketName] then
            available[#available + 1] = name
        end
    end
    if #available == 0 then return "nauvis" end

    return available[math.random(#available)]
end

local function isTileLiquidOrUnbuildable(tile)
    return tile.collides_with("player")
        or tile.collides_with("object")
        or tile.collides_with("water_tile")
end

--picks a coherent natural tile palette for hostWorld, preferring the local biome if nearby solid ground exists
local function pickGroundPalette(surface, center, hostWorld)
    local palettes = NATURAL_GROUND_TILES[hostWorld] or NATURAL_GROUND_TILES.nauvis
    local chosen = palettes[math.random(#palettes)]

    if #palettes > 1 then
        local counts = {}
        local bestTile, bestCount = nil, 0
        for dx = -24, 24, 4 do
            for dy = -24, 24, 4 do
                local tile = surface.get_tile(math.floor(center.x + dx), math.floor(center.y + dy))
                if tile and tile.valid and not isTileLiquidOrUnbuildable(tile) then
                    local c = (counts[tile.name] or 0) + 1
                    counts[tile.name] = c
                    if c > bestCount then
                        bestCount = c
                        bestTile = tile.name
                    end
                end
            end
        end

        if bestTile then
            for _, pal in ipairs(palettes) do
                for _, tName in ipairs(pal) do
                    if tName == bestTile then
                        chosen = pal
                        break
                    end
                end
            end
        end
    end

    local valid = {}
    for _, tName in ipairs(chosen) do
        if prototypes.tile[tName] then
            valid[#valid + 1] = tName
        end
    end
    if #valid == 0 then
        valid[1] = "landfill"
    end

    return valid
end

--smooth organic blend across a natural tile palette with slight per-tile randomness
local function pickNaturalTile(palette, x, y, phaseX, phaseY)
    if #palette == 1 then return palette[1] end

    local n = (math.sin(x * 0.28 + phaseX) + math.cos(y * 0.28 + phaseY) + math.sin((x + y) * 0.17 + phaseX)) / 3
    local t = (n + 1) * 0.5 + (math.random() - 0.5) * 0.22
    local idx = math.max(1, math.min(#palette, math.floor(t * #palette) + 1))

    return palette[idx]
end

--clears blocking entities and fills liquid/unbuildable tiles in area with natural planet terrain
--when organic is true, adds a softly rounded natural shoreline around the required rectangle
local function ensureSolidGround(surface, area, palette, phaseX, phaseY, organic)
    for _, ent in pairs(surface.find_entities_filtered{area = area}) do
        if ent.valid
                and ent.type ~= "character"
                and ent.name ~= SGNAMES.dhdName
                and not string.find(ent.name, "^kj_stargate") then
            ent.destroy()
        end
    end

    local pad = organic and 2 or 0
    local coreMinX, coreMaxX = math.floor(area.left_top.x), math.ceil(area.right_bottom.x) - 1
    local coreMinY, coreMaxY = math.floor(area.left_top.y), math.ceil(area.right_bottom.y) - 1
    local minX, maxX = coreMinX - pad, coreMaxX + pad
    local minY, maxY = coreMinY - pad, coreMaxY + pad
    local cx = (area.left_top.x + area.right_bottom.x) * 0.5
    local cy = (area.left_top.y + area.right_bottom.y) * 0.5
    local rx = (area.right_bottom.x - area.left_top.x) * 0.5 + 1.5
    local ry = (area.right_bottom.y - area.left_top.y) * 0.5 + 1.5

    local tiles = {}
    for x = minX, maxX do
        for y = minY, maxY do
            local insideCore = x >= coreMinX and x <= coreMaxX
                and y >= coreMinY and y <= coreMaxY
            local shouldCheck = insideCore

            if not shouldCheck and organic then
                local dx = (x + 0.5 - cx) / rx
                local dy = (y + 0.5 - cy) / ry
                local angle = math.atan2(dy, dx)
                local wobble = 1 + 0.18 * math.sin(angle * 3 + phaseX) + 0.10 * math.cos(angle * 5 + phaseY)
                shouldCheck = (dx * dx + dy * dy) <= (wobble * wobble)
            end

            if shouldCheck then
                local tile = surface.get_tile(x, y)
                if isTileLiquidOrUnbuildable(tile) then
                    tiles[#tiles + 1] = {
                        name = pickNaturalTile(palette, x, y, phaseX, phaseY),
                        position = {x, y},
                    }
                end
            end
        end
    end

    if #tiles > 0 then
        surface.set_tiles(tiles, true)
    end
end

--ensures a walkable 2-tile-wide L-shaped path between two positions (fills unwalkable tiles & clears cliffs)
local function ensureWalkway(surface, fromPos, toPos, palette, phaseX, phaseY)
    local x1, y1 = math.floor(fromPos.x), math.floor(fromPos.y)
    local x2, y2 = math.floor(toPos.x), math.floor(toPos.y)

    local segments = {
        {
            left_top = {x = math.min(x1, x2), y = y1},
            right_bottom = {x = math.max(x1, x2) + 1, y = y1 + 2},
        },
        {
            left_top = {x = x2, y = math.min(y1, y2)},
            right_bottom = {x = x2 + 2, y = math.max(y1, y2) + 1},
        },
    }

    local tiles, seen = {}, {}
    for _, seg in ipairs(segments) do
        for _, cliff in pairs(surface.find_entities_filtered{area = seg, type = "cliff"}) do
            if cliff.valid then
                cliff.destroy()
            end
        end

        for x = seg.left_top.x, seg.right_bottom.x - 1 do
            for y = seg.left_top.y, seg.right_bottom.y - 1 do
                local key = x .. ":" .. y
                if not seen[key] then
                    seen[key] = true
                    local tile = surface.get_tile(x, y)
                    if tile.collides_with("player") then
                        tiles[#tiles + 1] = {
                            name = pickNaturalTile(palette, x, y, phaseX, phaseY),
                            position = {x, y},
                        }
                    end
                end
            end
        end
    end

    if #tiles > 0 then
        surface.set_tiles(tiles, true)
    end
end

--creates a new circular pocket dimension zone on the host planet's dedicated pocket planet,
--spawns an unminable manual gate + DHD, and returns the gate object
function Pocket.createArea(pocketAddress)
    local pocketDim = storage.pocketDims
    local hostWorld = pickRandomHostWorld()
    pocketDim.locations[hostWorld] = pocketDim.locations[hostWorld] or {}
    local hostLocs = pocketDim.locations[hostWorld]
    local slot = #hostLocs + 1
    local chunkCenter = {x = slot * STRIDE_CHUNKS, y = 0}
    local center = {
        x = chunkCenter.x * CHUNK + CHUNK / 2,
        y = chunkCenter.y * CHUNK + CHUNK / 2,
    }

    local surface = Pocket.getSurface(hostWorld, true)
    if not surface then return nil end

    local location = {
        address = pocketAddress,
        hostWorld = hostWorld,
        surfaceName = surface.name,
        center = center,
        chunkCenter = chunkCenter,
        gate = nil,
        dhd = nil,
    }
    hostLocs[slot] = location

    --generate only the 3x3 chunks around center so the gate and DHD can be placed immediately
    --all remaining interior and border chunks generate on demand as the player explores
    surface.request_to_generate_chunks(center, 1)
    surface.force_generate_chunk_requests()

    local palette = pickGroundPalette(surface, center, hostWorld)
    local phaseX, phaseY = math.random() * math.pi * 2, math.random() * math.pi * 2

    --find or prepare safe ground for the manual stargate (no 0,0 starting area spawn protection)
    local gatePos = surface.find_non_colliding_position(SGNAMES.placement, center, 24, 1)
    if not gatePos then
        gatePos = center
        ensureSolidGround(surface, {
            left_top = {x = gatePos.x - 6, y = gatePos.y - 5},
            right_bottom = {x = gatePos.x + 6, y = gatePos.y + 6},
        }, palette, phaseX, phaseY, true)
    else
        --ensure the teleport exit directly in front of the gate is clear and walkable
        ensureSolidGround(surface, {
            left_top = {x = gatePos.x - 3, y = gatePos.y + 2},
            right_bottom = {x = gatePos.x + 3, y = gatePos.y + 5},
        }, palette, phaseX, phaseY, false)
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
        dhdPos = dhdDesiredPos
        ensureSolidGround(surface, {
            left_top = {x = dhdPos.x - 2, y = dhdPos.y - 2},
            right_bottom = {x = dhdPos.x + 2, y = dhdPos.y + 2},
        }, palette, phaseX, phaseY, true)
    end

    --ensure walkable connection between the gate front exit and the DHD
    ensureWalkway(surface, {x = gatePos.x, y = gatePos.y + 3}, dhdPos, palette, phaseX, phaseY)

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

--------------------------------------------------------------------------------
--Events
--------------------------------------------------------------------------------

function Pocket.OnChunkGenerated(e)
    local surface = e.surface
    local area = e.area
    local lt = area.left_top
    local location = getLocationForChunk(surface.name, e.position)

    if not location then
        --outside any registered pocket dimension -> wipe to out-of-map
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
    local cx, cy = location.center.x, location.center.y
    local c1 = (lt.x - cx)^2 + (lt.y - cy)^2
    local c2 = (lt.x + CHUNK - cx)^2 + (lt.y - cy)^2
    local c3 = (lt.x - cx)^2 + (lt.y + CHUNK - cy)^2
    local c4 = (lt.x + CHUNK - cx)^2 + (lt.y + CHUNK - cy)^2

    if c1 <= r2 and c2 <= r2 and c3 <= r2 and c4 <= r2 then
        return
    end

    --edge chunk: trim tiles outside the circle to out-of-map with transitions
    local tiles, i = {}, 0
    for x = lt.x, lt.x + CHUNK - 1 do
        for y = lt.y, lt.y + CHUNK - 1 do
            if not isTileInLocation(x + 0.5, y + 0.5, location) then
                i = i + 1
                tiles[i] = {name = "out-of-map", position = {x, y}}
            end
        end
    end

    if i > 0 then
        for _, ent in pairs(surface.find_entities_filtered{area = area}) do
            if ent.valid and ent.type ~= "character" and not isTileInLocation(ent.position.x, ent.position.y, location) then
                ent.destroy()
            end
        end
        for _, decoration in pairs(surface.find_decoratives_filtered{area = area}) do
            if not isTileInLocation(decoration.position.x + 0.5, decoration.position.y + 0.5, location) then
                surface.destroy_decoratives{position = decoration.position}
            end
        end
        surface.set_tiles(tiles, true)
    end
end

local function unchartLocation(force, location, surface)
    local pad = math.floor(BUFFER_CHUNKS / 2)
    local minX = location.chunkCenter.x - RADIUS_CHUNKS - pad
    local maxX = location.chunkCenter.x + RADIUS_CHUNKS + pad
    local minY = location.chunkCenter.y - RADIUS_CHUNKS - pad
    local maxY = location.chunkCenter.y + RADIUS_CHUNKS + pad

    for cx = minX, maxX do
        for cy = minY, maxY do
            local pos = {x = cx, y = cy}
            if force.is_chunk_charted(surface, pos) then
                force.unchart_chunk(pos, surface)
            end
        end
    end
end

--charts a live area around a position on a pocket surface (e.g. for remote-driven vehicles)
function Pocket.chartAround(force, surface, position)
    if not force or not force.valid or not surface or not surface.valid or not position then return end

    local px = position.x or position[1]
    local py = position.y or position[2]
    force.chart(surface, {
        {px - REMOTE_CHART_RADIUS, py - REMOTE_CHART_RADIUS},
        {px + REMOTE_CHART_RADIUS, py + REMOTE_CHART_RADIUS},
    })
end

--keeps the area around actively remote-driven vehicles on pocket surfaces charted
function Pocket.chartRemoteDrivers()
    for _, player in pairs(game.connected_players) do
        if player.valid
                and player.controller_type == defines.controllers.remote
                and player.vehicle and player.vehicle.valid
                and util.isPocketSurface(player.surface) then
            Pocket.chartAround(player.force, player.surface, player.vehicle.position)
        end
    end
end

--uncharts all pocket dimension zones that currently have no player of this force on them (physically or in remote view)
function Pocket.unchartUnusedAreas(force)
    if not force or not force.valid then return end
    local pocketDim = storage.pocketDims
    if not pocketDim or not pocketDim.locations then return end

    local occupied = {}
    for _, player in pairs(force.connected_players) do
        if player.valid then
            if util.isPocketSurface(player.physical_surface) then
                local location = Pocket.getLocationAt(player.physical_surface, player.physical_position)
                if location then occupied[location] = true end
            end
            if player.controller_type == defines.controllers.remote and util.isPocketSurface(player.surface) then
                local pos = (player.vehicle and player.vehicle.valid) and player.vehicle.position or player.position
                local location = Pocket.getLocationAt(player.surface, pos)
                if location then occupied[location] = true end
            end
        end
    end

    for _, hostWorld in ipairs(POCKET_HOST_WORLDS) do
        local surface = Pocket.getSurface(hostWorld, false)
        local hostLocs = pocketDim.locations[hostWorld]
        if surface and hostLocs then
            for _, location in pairs(hostLocs) do
                if not occupied[location] then
                    unchartLocation(force, location, surface)
                end
            end
        end
    end
end

--prevents building radars (and radar ghosts) on pocket dimension surfaces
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

function Pocket.OnPlayerControllerChanged(e)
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

function Pocket.OnPlayerDied(e)
    local player = game.players[e.player_index]
    if not player or not player.valid then return end

    if util.isPocketSurface(player.physical_surface) then
        local location = Pocket.getLocationAt(player.physical_surface, player.physical_position)
        if location then
            local pocketDim = storage.pocketDims
            pocketDim.respawns = pocketDim.respawns or {}
            pocketDim.respawns[player.index] = location

            --keep the force spawn point off (0,0) out-of-map so respawn happens on solid ground
            local spawnPos = location.center
            if location.gate and location.gate.entity and location.gate.entity.valid then
                spawnPos = util.vector2Add(location.gate.pos, {x = 0, y = entOffY.sg})
            end
            player.force.set_spawn_position(spawnPos, player.physical_surface)
        end
    end

    Pocket.unchartUnusedAreas(player.force)
end

function Pocket.OnPlayerRespawned(e)
    local player = game.players[e.player_index]
    if not player or not player.valid then return end

    local pocketDim = storage.pocketDims
    local location = pocketDim and pocketDim.respawns and pocketDim.respawns[player.index]
    if pocketDim and pocketDim.respawns then
        pocketDim.respawns[player.index] = nil
    end

    if not util.isPocketSurface(player.physical_surface) then return end

    if location then
        local surface = Pocket.getSurface(location.hostWorld, false)
        if surface and surface.valid then
            local targetPos = location.center
            if location.gate and location.gate.entity and location.gate.entity.valid then
                local exitPos = util.vector2Add(location.gate.pos, {x = 0, y = entOffY.sg})
                if player.character then
                    targetPos = Gate.findFreeTeleportArea(location.gate, player.character.name, exitPos)
                else
                    targetPos = exitPos
                end
            elseif player.character then
                targetPos = surface.find_non_colliding_position(player.character.name, location.center, 16, 0.5) or location.center
            end

            player.teleport(targetPos, surface)
            Pocket.unchartUnusedAreas(player.force)
            return
        end
    end

    --fallback: if respawned on a pocket surface outside any valid zone, return to nauvis spawn
    if not Pocket.getLocationAt(player.physical_surface, player.physical_position) then
        local fallbackSurface = game.surfaces["nauvis"]
        if fallbackSurface then
            player.teleport(player.force.get_spawn_position(fallbackSurface), fallbackSurface)
        end
    end
end

function Pocket.OnForceCreated(e)
    for _, hostWorld in ipairs(POCKET_HOST_WORLDS) do
        local surface = Pocket.getSurface(hostWorld, false)
        if surface then
            e.force.set_surface_hidden(surface, true)
        end
    end
end

function Pocket.OnPreSurfaceDeleted(e)
    local surface = game.surfaces[e.surface_index]
    local hostWorld = util.getPocketHostWorld(surface)
    if not hostWorld then return end

    local pocketDim = storage.pocketDims
    if not pocketDim then return end

    if pocketDim.locations then
        pocketDim.locations[hostWorld] = nil
    end
    if pocketDim.respawns then
        for playerIndex, location in pairs(pocketDim.respawns) do
            if location.hostWorld == hostWorld then
                pocketDim.respawns[playerIndex] = nil
            end
        end
    end
    if pocketDim.addresses then
        for i = #pocketDim.addresses, 1, -1 do
            if pocketDim.addresses[i].hostWorld == hostWorld then
                table.remove(pocketDim.addresses, i)
            end
        end
    end
end
