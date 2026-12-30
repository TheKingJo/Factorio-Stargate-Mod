if script.active_mods["gvv"] then require("__gvv__.gvv")() end
util = require("utils")
require("constants")
require("util")
require("logic.data")
require("logic.events")
require("logic.GUI")
require("logic.tick")
require("logic.init")
require("logic.sky")
require("logic.pocket")
require("logic.achievements")
starPositions = require("logic.starPositions")
sg_guis = require("logic.guis")
mod_gui = require("mod-gui")
glib = require("__glib__/glib")

if script.active_mods["kj_vehicles"] then
    kj_compat = require("__kj_vehicles__.utils")
end
--seed: 163867536

commands.add_command("pdFix", nil, function()
    storage.pocketDims = table.deepcopy(storage.pocketDimAddresses)
end)

commands.add_command("pdChance", nil, function(command)
    local chance = tonumber(command.parameter)
    if type(chance) == "number" then
        pocketDimChance = chance
    end
end)

commands.add_command("forcesPD", nil, function(command)
    for _, address in pairs(storage.pocketDimAddresses.addresses) do
        if not address.forces then
            if command.parameter then
                address.forces = {[command.parameter] = true}
            else
                address.forces = {}
            end
        end
    end
end)

commands.add_command("wipePD", nil, function()
    storage.pocketDimAddresses = nil
    InitStorage()
end)

commands.add_command("updateAddressBooks", nil, function(command)
    if command.parameter == nil then return end
    local state = tonumber(command.parameter)
    if type(state) ~= "number" or state < 0 or state > 3 then return end

    for force, surfaces in pairs(storage.addressBook) do
        for surface, _ in pairs(surfaces) do
            storage.addressBook[force][surface].status = state
            GUI.RefreshAllAddBks(force, surface, storage.addressBook[force][surface])
        end
    end
end)

--/printAddress surface?
commands.add_command("printAddress", nil, function(command)
    local surface = command.parameter

    if surface ~= nil then
        if storage.addresses[surface] ~= nil then
            game.print("Address of "..surface..": "..util.getSignalFromChar(storage.addresses[surface].string, true))
        end
    else
        for surface, address in pairs(storage.addresses) do
            game.print("Address of "..surface..": "..util.getSignalFromChar(address.string, true))
        end
    end
end)

commands.add_command("deleteGates", nil, function()
    util.removeAllGates()
end)

commands.add_command("instantDial", nil, function(command)
    local state = strToBool[command.parameter]
    if state == nil then
        state = not storage.instantDial
    end
    storage.instantDial = state
    game.print("Instant Dialing: "..tostring(state))
end)

commands.add_command("infCon", nil, function(command)
    local state = strToBool[command.parameter]
    if state == nil then
        state = storage.instantDial
    end
    storage.infCon = state
    game.print("Infinite connections: "..tostring(state))
end)

commands.add_command("rotate", nil, function(command)
    local rotation = command.parameter
    if rotation == nil then return end
    if type(tonumber(rotation)) == "number" then
        rotation = ringChars[tonumber(rotation)]
    end
    for _, surface in pairs(storage.stargate) do
        for _, gate in pairs(surface) do
            if not gate.manual then
                gate.childs.rings.orientation = util.orientationFromGlyph(rotation)
                gate.lastGlyph = util.glyphFromOrientation(gate.childs.rings.orientation)
            end
        end
    end
    game.print("Rings rotated to: "..rotation)
end)

commands.add_command("stargateAchievementProgress", nil, function(command)
    local player = command.player_index and game.players[command.player_index]
    if not player or not player.valid then return end

    local exo = Achievements.getUniqueCount("kj_sg_ach_visit_exoplanets", player)
    local iris = Achievements.getProgress("kj_sg_ach_iris_kills", player.force)

    player.print({"", {"achievement-name.kj_sg_ach_visit_exoplanets"}, ": ", exo, " / 10"})
    player.print({"", {"achievement-name.kj_sg_ach_iris_kills"}, ": ", iris, " / 50"})
end)

script.on_load(OnLoad)
script.on_configuration_changed(OnConfigurationChanged)
script.on_event(defines.events.on_runtime_mod_setting_changed, OnConfig)

script.on_event(defines.events.on_built_entity, OnBuilt)
script.on_event(defines.events.on_robot_built_entity, OnBuilt)

script.on_event(defines.events.on_player_mined_entity, OnRemoved)
script.on_event(defines.events.on_robot_mined_entity, OnRemoved)
script.on_event(defines.events.on_entity_died, OnRemoved)

script.on_event(defines.events.on_entity_damaged , OnDamaged)
script.on_event(defines.events.on_post_entity_died, OnCorpsed)

script.on_event(defines.events.on_player_changed_surface, OnPlayerChangedSurface)
script.on_event(defines.events.on_player_driving_changed_state, OnPlayerEnteredVehicle)
script.on_event(defines.events.on_player_changed_position, OnPlayerChangedPos)
script.on_event(defines.events.on_player_controller_changed, OnPlayerControllerChanged)
script.on_event(defines.events.on_player_left_game, OnPlayerGone)
script.on_event(defines.events.on_player_kicked, OnPlayerGone)
script.on_event(defines.events.on_player_banned, OnPlayerGone)
script.on_event(defines.events.on_player_died, OnPlayerDied)
script.on_event(defines.events.on_player_respawned, OnPlayerRespawned)
script.on_event(defines.events.on_player_changed_force, OnPlayerChangedForce)
script.on_event(defines.events.on_selected_entity_changed, Sky.OnSelectedEntityChanged)

script.on_event(defines.events.on_tick, OnTick)
script.on_nth_tick(2.5*60*60, OnNthTickLong)
script.on_nth_tick(30*60, OnNthTickCleanup)
script.on_nth_tick(60, OnNthTickTasks)
script.on_nth_tick(15, OnNthTickTasks2)
script.on_nth_tick(10, OnNthTickSGates)
script.on_nth_tick( 4, OnNthTickSGateDialing)
script.on_nth_tick( 2, OnNthTickPlayer)

script.on_event(defines.events.on_surface_created, OnSurfaceCreated)
script.on_event(defines.events.on_pre_surface_deleted, OnPreSurfaceDeleted)

script.on_event(defines.events.on_force_created, OnForceCreated)
script.on_event(defines.events.on_forces_merged, OnForceMerged)

script.on_event(defines.events.on_gui_opened, GuiOpened)

script.on_event(defines.events.on_chunk_generated, Chunk)

script.on_init(OnInit)

script.on_event(defines.events.on_lua_shortcut, LuaShortCut)
script.on_event("kj_stargate_addressBook", LuaShortCut)
script.on_event("kj_stargate_gdo", LuaShortCut)

Sky.registerCommands()