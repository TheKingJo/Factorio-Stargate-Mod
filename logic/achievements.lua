--achievements helper framework
--usage:
---Achievements.unlock("kj_sg_ach_name", target)
---Achievements.progress("kj_sg_ach_name", target, goal, amount)
---Achievements.trackUnique("kj_sg_ach_name", target, itemKey, goal)
--target can be: LuaPlayer, player_index (number), LuaForce, forceName (string), LuaEntity, or nil (all connected players)

Achievements = {}

function Achievements.initStorage()
    storage.achievements = storage.achievements or {}
    storage.achievements.progress = storage.achievements.progress or {}
    storage.achievements.unique = storage.achievements.unique or {}
end

local function ensureStorage()
    if not storage.achievements then Achievements.initStorage() end

    return storage.achievements
end

local function resolvePlayers(target)
    if not target then return game.connected_players end

    local t = type(target)
    if t == "number" then
        local player = game.players[target]
        return (player and player.valid) and {player} or {}
    elseif t == "string" then
        local force = game.forces[target]
        return (force and force.valid) and force.connected_players or {}
    elseif t == "userdata" or t == "table" then
        local objName = target.object_name
        if objName == "LuaPlayer" then
            return target.valid and {target} or {}
        elseif objName == "LuaForce" then
            return target.valid and target.connected_players or {}
        elseif objName == "LuaEntity" then
            if not target.valid then return {} end
            if target.last_user and target.last_user.valid then return {target.last_user} end
            if target.force and target.force.valid then return target.force.connected_players end
        end
    end

    return {}
end

local function resolveScopeKey(target)
    if target == nil then return "global" end

    local t = type(target)
    if t == "number" then
        return "p_"..target
    elseif t == "string" then
        return "f_"..target
    elseif t == "userdata" or t == "table" then
        local objName = target.object_name
        if objName == "LuaPlayer" and target.valid then
            return "p_"..target.index
        elseif objName == "LuaForce" and target.valid then
            return "f_"..target.name
        elseif objName == "LuaEntity" and target.valid then
            if target.last_user and target.last_user.valid then
                return "p_"..target.last_user.index
            elseif target.force and target.force.valid then
                return "f_"..target.force.name
            end
        end
    end

    return "global"
end

function Achievements.unlock(name, target)
    if not name or not prototypes.achievement[name] then return false end

    local unlockedAny = false
    for _, player in pairs(resolvePlayers(target)) do
        if player and player.valid then
            player.unlock_achievement(name)
            unlockedAny = true
        end
    end

    return unlockedAny
end

---increments a counter for (name, target) by amount (default 1) and unlocks once count >= goal
function Achievements.progress(name, target, goal, amount)
    if not name or not goal then return false, 0 end

    local progress = ensureStorage().progress
    local scope = resolveScopeKey(target)
    progress[scope] = progress[scope] or {}

    local count = (progress[scope][name] or 0) + (amount or 1)
    progress[scope][name] = count

    if count >= goal then
        Achievements.unlock(name, target)
        return true, count
    end

    return false, count
end

---records a unique itemKey for (name, target) and unlocks once unique count >= goal
function Achievements.trackUnique(name, target, itemKey, goal)
    if not name or itemKey == nil or not goal then return false, 0 end

    local progress = ensureStorage().unique
    local scope = resolveScopeKey(target)
    progress[scope] = progress[scope] or {}
    progress[scope][name] = progress[scope][name] or {}

    local set = progress[scope][name]
    set[itemKey] = true

    local count = table_size(set)
    if count >= goal then
        Achievements.unlock(name, target)
        return true, count
    end

    return false, count
end


function Achievements.getProgress(name, target)
    local progress = storage.achievements and storage.achievements.progress
    local scope = resolveScopeKey(target)

    return (progress and progress[scope] and progress[scope][name]) or 0
end

function Achievements.getUniqueCount(name, target)
    local progress = storage.achievements and storage.achievements.unique
    local scope = resolveScopeKey(target)
    local set = progress and progress[scope] and progress[scope][name]

    return set and table_size(set) or 0
end
