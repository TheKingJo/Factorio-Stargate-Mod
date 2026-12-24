require("constants")
local functions = {}
local dhdSearchRadius = 15
local max = #ringChars -- 39
local opposite = {
    dhd = "stargate",
    stargate = "dhd",
}
local oppositeEntity = {
    dhd = "stargate_entity",
    stargate = "dhd",
}

function functions.shuffleArray(array, seed)
    local hash, result = 0, {}
    for c = 1, #seed do
        hash = (hash * 31 + string.byte(seed, c)) % 2147483647
    end

    local rng = game.create_random_generator(hash)

    for k, v in ipairs(array) do
        result[k] = v
    end

    -- Fisher-Yates Shuffle
    for n = #result, 2, -1 do
        local j = rng(n)
        result[n], result[j] = result[j], result[n]
    end

    return result
end

function functions.stringToArray(str, addon)
    local t = {}
    for i = 1, #str do
        t[i] = str:sub(i, i)
    end

    if addon then table.insert(t, addon) end

    return t
end

function functions.stringToDict(str)
    local table = {}
    for i = 1, #str do
        table[str:sub(i, i)] = true
    end

    return table
end

function functions.glyphFromOrientation(orientation)
    return ringChars[(math.floor((1 - orientation) * 39 + 0.5) % 39) + 1] or "poo"
end

function functions.orientationFromGlyph(glyph)
    return 1 - ((ringCharPos[glyph] - 1) / 39)
end

function functions.getSignalFromChar(input, assembled)
    assert(type(input) == "string", "Expected string")

    if #input == 1 then -- single char
        return "[img=virtual-signal.kj_sg_glyph_"..input.."]"
    else
        local gChars = {}
        local adr, poo = input:match("^(.-)(poo_%d)$")
        adr = adr or input
        poo = poo or nil

        for c in adr:gmatch(".") do
            table.insert(gChars, functions.getSignalFromChar(c))
        end
        if poo ~= nil then
            table.insert(gChars, "[img=virtual-signal.kj_sg_glyph_"..poo.."]")
        end

        if assembled then
            local export = ""

            for _, c in ipairs(gChars) do
                export = export..c
            end

            return export
        else
            return gChars
        end
    end
end

function functions.getDistance(pos1, pos2)
	return math.sqrt((pos2.x - pos1.x)^2 + (pos2.y - pos1.y)^2)
end

function functions.deleteFromITable(t, value)
    for i, v in ipairs(t) do
        if v == value then
            table.remove(t, i)
            return i
        end
    end
end

function functions.getRingGlyphDistance(from, to)
    local a = ringCharPos[from]
    local b = ringCharPos[to]

    local right = (b - a) % max
    local left  = (a - b) % max

    if settings.global["kj_stargate_ring_long"].value == true then
        if right > left then
            --game.print(b.."-"..a.."="..right..": forward (left)")
            return right, 0
        else
            --game.print(a.."-"..b.."="..left..": backward (right)")
            return left, 2
        end
    else
        if right <= left then
            --game.print(b.."-"..a.."="..right..": forward (left)")
            return right, 0
        else
            --game.print(a.."-"..b.."="..left..": backward (right)")
            return left, 2
        end
    end
end

function functions.hashFnv1a(str)
    local hash = 2166136261
    for i = 1, #str do
        hash = bit32.bxor(hash, string.byte(str, i))
        hash = (hash * 16777619) % 4294967296
    end
    return hash
end

function functions.vector2Add(vec1, vec2)
    return {x = ((vec1.x or vec1[1]) + (vec2.x or vec2[1])), y = ((vec1.y or vec1[2]) + (vec2.y or vec2[2]))}
end

function functions.getRotatedBox(area, rotation)
    local angle = rotation * 2 * math.pi
    local minX = math.min(area.left_top.x, area.right_bottom.x)
    local maxX = math.max(area.left_top.x, area.right_bottom.x)
    local minY = math.min(area.left_top.y, area.right_bottom.y)
    local maxY = math.max(area.left_top.y, area.right_bottom.y)

    --Center
    local cx = (minX + maxX) / 2
    local cy = (minY + maxY) / 2
    --Corners in unrotated box
    local corners = {
        {x = minX, y = minY},
        {x = maxX, y = minY},
        {x = maxX, y = maxY},
        {x = minX, y = maxY},
    }

    local cosA = math.cos(angle)
    local sinA = math.sin(angle)
    local rotated = {}

    for i, p in ipairs(corners) do
        local dx = p.x - cx
        local dy = p.y - cy

        --Rotation clockwise
        local rx = dx * cosA - dy * sinA
        local ry = dx * sinA + dy * cosA

        rotated[i] = {
            x = cx + rx,
            y = cy + ry
        }
    end

    return rotated
end

function functions.pointInAABB(p, area)
    --local minX = math.min(area.left_top.x, area.right_bottom.x)
    --local maxX = math.max(area.left_top.x, area.right_bottom.x)
    --local minY = math.min(area.left_top.y, area.right_bottom.y)
    --local maxY = math.max(area.left_top.y, area.right_bottom.y)
    local minX = area.left_top.x
    local maxX = area.right_bottom.x
    local minY = area.left_top.y
    local maxY = area.right_bottom.y

    return p.x > minX and p.x < maxX and
           p.y > minY and p.y < maxY
end

function functions.rotatedBoxInsideBoundingBox(area1, orientation, area2)
    local rotatedBox = functions.getRotatedBox(area1, orientation)

    for _, p in ipairs(rotatedBox) do
        if functions.pointInAABB(p, area2) then
            return true
        end
    end
    return false
end

function functions.positionInBoundingBox(pos, area)
    --pos = {x = 0, y = 0}
    --area = {{x = -1, y = -1}, {x = 1, y = 1}}

    if pos.x > area.left_top.x and pos.x < area.right_bottom.x then
        if pos.y > area.left_top.y and pos.y < area.right_bottom.y then
            return true
        end
    end

    return false
end

function functions.boundingBoxesCollision(a, b)
    return not (
        a.right_bottom.x <= b.left_top.x or
        a.left_top.x >= b.right_bottom.x or
        a.right_bottom.y <= b.left_top.y or
        a.left_top.y >= b.right_bottom.y
    )
end

---@param name string name of storage table
---@param entName string name of the entity
---@param entity LuaEntity the created entity
---@param excludeEntity? LuaEntity entity to ignore in search
---@return LuaEntity can be nil when nothing found
function functions.findEntity(name, entName, entity, excludeEntity)
    local surface_index
    if excludeEntity then
        surface_index = excludeEntity.surface_index
    else
        if entity.valid then
            surface_index = entity.surface_index
        else
            error("Neither DHD nor Stargate were valid entities - big problem")
        end
    end
    local entities = game.surfaces[surface_index].find_entities_filtered{position = entity.position, radius = dhdSearchRadius, name = "kj_"..entName}
    local distance = 100000
    local shortestEntity
    for _, ent in ipairs(entities) do
        if ent ~= excludeEntity then
            local dist = functions.getDistance(ent.position, entity.position)
            local obj = functions.findInGlobal(name, ent)
            if dist < distance and obj ~= nil and obj[opposite[name]] == nil then
                shortestEntity = ent
                distance = dist
            end
        end
    end
    return shortestEntity
end

function functions.findIDInGlobal(name, surface, id)
    if not surface and not id then return nil, nil end
    if not storage[name][surface] then return nil, nil end

    if id then
        if storage[name][surface][id] then
            return storage[name][surface][id]
        end
    end

    return nil
end

function functions.findInGlobal(name, entity)
    if entity == nil then return nil end
    local sName = entity.surface.name
    if not storage[name][sName] then return nil end

    return storage[name][sName][entity.unit_number], entity.unit_number
end

---@param name string name of storage table
---@param entity LuaEntity the entity of the entry to be added
---@param addContent? table additional content to add to the storage entry
function functions.addToGlobal(name, entity, addContent, override)
    local sName = entity.surface.name
    local id = entity.unit_number
    storage[name][sName] = storage[name][sName] or {}

    local content = {
        id = id,
        entity = entity,
        pos = util.vector2Add(entity.position, {x = 0, y = entOffY[name]}),
    }

    local shortestOppEnt, shortestOppEntObj
    if override == nil then
        shortestOppEnt = functions.findEntity(opposite[name], oppositeEntity[name], entity)
        shortestOppEntObj = functions.findInGlobal(opposite[name], shortestOppEnt)
        content[opposite[name]] = shortestOppEntObj
    end

    if addContent then
        for k, v in pairs(addContent) do content[k] = v end
    end

    if name == "stargate" then
        setmetatable(content, {__index = stargate})
    else
        setmetatable(content, {__index = dhd})
    end
	storage[name][sName][id] = content

    if shortestOppEnt ~= nil and shortestOppEntObj ~= nil and shortestOppEntObj[name] == nil then
        shortestOppEntObj[name] = storage[name][sName][id]
        shortestOppEntObj:Initialize()
    else
        --game.print("Couldn't find "..opposite[name].." nearby!")
    end

    return storage[name][sName][id]
end

function functions.removeAllGates()
    if not storage["stargate"] then return end
    for sName, surface in pairs(storage["stargate"]) do
        for id, gate in pairs(surface) do
            local ch = gate.childs
            if gate and gate.oldTiles then
                for i = #gate.oldTiles, 1, -1 do
                    local tile = gate.oldTiles[i]
                    if ch.baseEnt.surface.get_tile(tile.position.x, tile.position.y).name == "nuclear-ground" then
                        table.remove(gate.oldTiles, i)
                    end
                end
                ch.baseEnt.surface.set_tiles(gate.oldTiles)
                for _, tile in ipairs(sg.oldTiles) do
                    tile.name = "refined-concrete"
                end
                ch.baseEnt.surface.set_tiles(gate.oldTiles)
            end

            if ch then
                if ch.poleVisibleRight then
                    storage.electricPoles[ch.poleVisibleRight.unit_number] = nil
                end
                if ch.poleVisibleLeft then
                    storage.electricPoles[ch.poleVisibleLeft.unit_number] = nil
                end
                for _, ent in pairs(ch) do
                    ent.destroy()
                end
            end

            if gate.smokes then
                for _, smk in pairs(gate.smokes) do
                    smk.destroy()
                end
            end

            if gate.chevrons then
                gate.chevrons.destroy()
            end

            if gate.animation then
                gate.animation.destroy()
            end

            if gate.glyphs then
                for _,glyph in pairs(gate.glyphs) do
                    glyph.destroy()
                end
            end

            if gate.entity and gate.entity.valid then gate.entity.destroy() end

            storage.tasks.activeGates[id] = nil
            storage.tasks.busyDhds[id] = nil

            storage["stargate"][sName][id] = nil
        end
    end
end

---@param name string name of storage table
---@param entity LuaEntity the entity of the entry to be deleted
function functions.removeFromGlobal(name, entity)
    local sName = entity.surface.name
    if not storage[name] then return end
    if not storage[name][sName] then return end

    local storObj, id, returnValue = functions.findInGlobal(name, entity)
    if not storObj then return end

    if storObj[opposite[name]] ~= nil then --object to be removed has mapped opposite entity - find new for them or nil it
        local shortestEnt = functions.findEntity(name, oppositeEntity[opposite[name]], storObj[opposite[name]].entity, entity)
        local shortestEntObj = functions.findInGlobal(name, shortestEnt)
        storObj[opposite[name]][name] = shortestEntObj
        storObj[opposite[name]]:Reset() --dhd.stargate / stargate.dhd

        if shortestEntObj ~= nil then
            shortestEntObj[opposite[name]] = storObj[opposite[name]]
            storObj[opposite[name]]:Initialize()
        end

        returnValue = storObj[opposite[name]]
    end

    local ch = storObj.childs
    if ch then
        if ch.poleVisibleRight then
            storage.electricPoles[ch.poleVisibleRight.unit_number] = nil
        end
        if ch.poleVisibleLeft then
            storage.electricPoles[ch.poleVisibleLeft.unit_number] = nil
        end
        for _, ent in pairs(ch) do
            ent.destroy()
        end
    end

    if storObj.smokes then
        for _, smk in pairs(storObj.smokes) do
            smk.destroy()
        end
    end

    if storObj.chevrons then
        storObj.chevrons.destroy()
    end

    if storObj.animation then
        storObj.animation.destroy()
    end

    if storObj.buttonLight then
        storObj.buttonLight.destroy()
    end

    if storObj.glyphs then
        for _,glyph in pairs(storObj.glyphs) do
            glyph.destroy()
        end
    end

    if storObj.CloseGUIs then
        storObj:CloseGUIs()
    end

    storage.tasks.activeGates[id] = nil
    storage.tasks.busyDhds[id] = nil

    storage[name][sName][id] = nil
    return returnValue
end

function functions.lettersFromAddress(name, suffix1, suffix2)
    local address, addressLetters = {}, {}
    for i = 1, #name do
        address[i] = name:sub(i, i)
        addressLetters[name:sub(i, i)] = true
    end
    if suffix1 and suffix2 then
        address[#address+1] = suffix1
        addressLetters[suffix2] = true
    end

    return address, addressLetters
end

---@param surface LuaSurface surface the sound is to be played on
---@param position MapPosition position the sound is to be played at
---@param sound string name of the sound
---@param volume? number volume
function functions.playSoundOnSurface(surface, position, sound, volume)
	surface.play_sound {
		path = sound,
		position = position,
		volume_modifier = volume or 1
	}
end

function functions.register_handlers(handlers, namespace)
    glib.register_handlers(handlers, function(event, handler)
        handler(event.element, storage.refs[event.player_index], event)
    end, namespace)
end

function functions.setMetatablesInGlobal(name, mt)
	if storage[name] then
		for k, v in pairs(storage[name]) do
			setmetatable(v, mt)
		end
	end
end

function functions.randomSound(name, number)
    return name..math.random(1, number)
end

function functions.forceSurfaceSetup(force, sName, state, letter)
    if functions.isSkySurface(sName) or functions.isPocketSurface(sName) then return end
    if not prototypes.space_location[sName] then return end
    storage.addressBook[force.name] = storage.addressBook[force.name] or {}
    storage.addressBook[force.name][sName] = storage.addressBook[force.name][sName] or {status = 0}
    --[[{
        status = x,
            0 = locked
            1 = unlocked
            2 = unlocked, address known
            3 = unlocked, address known, address order known
        address = {A, B, ...},
    }]]
    if force.is_space_location_unlocked(sName) then
        local address = storage.addressBook[force.name][sName].address or {}
        if letter then table.insert(address, letter) end

        storage.addressBook[force.name][sName] = {
            status = math.max(state or 1, storage.addressBook[force.name][sName].status),
            address = address,
        }
    end
end

function functions.isSkySurface(surface)
    if surface.name then
        return surface.name == skyNames.surface
    end
    return surface == skyNames.surface
end

function functions.isPocketSurface(surface)
    if not surface then return false end
    if surface.name then
        return pocketNames.hostBySurface[surface.name] ~= nil
    end
    return pocketNames.hostBySurface[surface] ~= nil
end

function functions.getPocketHostWorld(surface)
    if not surface then return nil end
    if surface.name then
        return pocketNames.hostBySurface[surface.name]
    end
    return pocketNames.hostBySurface[surface]
end

function functions.getPooForEntity(entity)
    if not entity or not entity.valid then return 1 end --TODO is check neccessary?
    local sName = entity.surface.name
    local host = functions.getPocketHostWorld(sName)
    if host then
        return POO[host] or 1
    end
    return POO[sName] or 1
end

function functions.rndFloat(min, max)
    return min + math.random() * (max - min)
end

--Poisson Disk Sampling (Bridson)
--area = {left_top = {x, y}, right_bottom = {x, y}}
--min_distance = minimal distance between 2 points
--border_distance = minimal distance from border
--attempts = attempts per point
--thx chagtgpt
function functions.poissonDiskSampling(area, min_distance, border_distance, attempts)
    attempts = attempts or 30
    border_distance = border_distance or min_distance

    local x_min = area.left_top.x + border_distance
    local y_min = area.left_top.y + border_distance
    local x_max = area.right_bottom.x - border_distance
    local y_max = area.right_bottom.y - border_distance

    if x_min >= x_max or y_min >= y_max then
        return {}
    end

    local cell_size = min_distance / math.sqrt(2)
    local grid, active, points = {}, {}, {}
    local grid_width = math.ceil((x_max - x_min) / cell_size)
    local grid_height = math.ceil((y_max - y_min) / cell_size)

    local function grid_index(x, y)
        return math.floor((x - x_min) / cell_size),
               math.floor((y - y_min) / cell_size)
    end

    local function is_valid(point)
        if point.x < x_min or point.x > x_max
        or point.y < y_min or point.y > y_max then
            return false
        end

        local gx, gy = grid_index(point.x, point.y)

        --Check neighbors
        for ix = math.max(0, gx - 2), math.min(grid_width, gx + 2) do
            for iy = math.max(0, gy - 2), math.min(grid_height, gy + 2) do
                local other = grid[ix .. ":" .. iy]

                if other then
                    local dx = point.x - other.x
                    local dy = point.y - other.y

                    if dx * dx + dy * dy < min_distance * min_distance then
                        return false
                    end
                end
            end
        end

        return true
    end

    local function add_point(point)
        local gx, gy = grid_index(point.x, point.y)

        grid[gx .. ":" .. gy] = point

        points[#points + 1] = point
        active[#active + 1] = point
    end

    --Startpoint
    add_point({
        x = x_min + math.random() * (x_max - x_min),
        y = y_min + math.random() * (y_max - y_min)
    })

    --Bridson Algorithm
    while #active > 0 do
        local index = math.random(#active)
        local origin = active[index]
        local found = false

        for i = 1, attempts do
            local angle = math.random() * math.pi * 2

            --Uniformly within the annular region between r and 2r
            local radius = min_distance * math.sqrt(1 + 3 * math.random())

            local candidate = {
                x = origin.x + math.cos(angle) * radius,
                y = origin.y + math.sin(angle) * radius
            }

            if is_valid(candidate) then
                add_point(candidate)
                found = true
                break
            end
        end

        if not found then
            table.remove(active, index)
        end
    end

    return points
end

functions.mtMgr =
{
    assignments = {},

    assign = function(strType, metatable)
        functions.mtMgr.assignments[strType] = metatable
    end,

    set = function(obj, strType)
        obj.__mtMgr_type = strType
        return setmetatable(obj, functions.mtMgr.assignments[strType])
    end,

    crawl = function(t, f, lookup)
        if not lookup then
            lookup = {}
        end

        lookup[t] = true

        if not t.__self then
            f(t)

            for _, v in pairs(t) do
                if type(v) == "table" and not lookup[v] then
                    functions.mtMgr.crawl(v, f, lookup)
                end
            end
        end
    end,

    OnLoad = function(t)
        t = t or storage

        functions.mtMgr.crawl(storage, function(t)
            local mt = functions.mtMgr.assignments[t.__mtMgr_type]
            if mt then
                setmetatable(t, mt)
            end
        end)
    end,
}
return functions