function InitStorage()
    local properties = {
        dhd = true,      --id:dhd collection of dhds
        stargate = true, --id:gate collection of gates
        tasks = true,    --collection of task collections for various tasks (:
        addresses = true, --holds all existing addresses, sorted by surface
        pocketDims = {addresses = {}, locations = {}, respawns = {}}, --holds all pocketDim addresses + locations + respawn corrections
        ignoredEntities = true, --vehicles that were just teleported are ignored for some ticks so they dont teleport constantly back and forth
        autoGenGates = true,  --keeps track if planet already has auto generated gate,dhd
        illegalCars = true,   --collection of cars  to ignore for teleportation
        illegalUnits = true,  --collection of units to ignore for teleportation
        electricPoles = true, --id:ent collection for direct access
        corpses = true,      --notes down any corpsed created by iris death for possible deletion
        irisedGates = true,  --id:gate collection for direct access
        openGUIs = {DHD = {}, GDO = {}, GDOIris = {}, AddBk = {}}, --keeps track of all opened GUIs
        addressBook = true,  --logs all noted addresses per force
        damageWindow = true, --tracks damage per gate/DHD entity over X ticks
    }
    local tasks = {
        activeGates = true,  --holds all active gates for deactivation after x time (extendable by travels)
        busyDhds = true,     --tracks the resets of dhd after x time
        eventHorizons = true,--delayed eH animation + woosh dmg area creation
        vehicles = true, --tracks all vehicles in transit for forced downward motion
        players = true,  --^same but with players
        delayedSounds = true,   --delayed (transition) sounds so player hears them when arriving
        delayedTurnOffs = true, --turns off gate's function delayed so it matches vanishing EH animation
        signaledGates = true, --sGate dialing task
        syncDHDGates = true,  --dhd gate syncing gimmic task
    }
    for prop, value in pairs(properties) do
        if value == true then
            storage[prop] = storage[prop] or {}
        else
            storage[prop] = storage[prop] or value
        end
    end
    for task, _ in pairs(tasks) do
        storage.tasks[task] = storage.tasks[task] or {}
    end

    local cars = prototypes.get_entity_filtered({{filter = "type", type = "car"}})
    for name, car in pairs(cars) do
        local collBox = car.collision_box
        if math.abs(collBox.left_top.x) + math.abs(collBox.right_bottom.x) > 3 then
            storage.illegalCars[name] = true
        end
    end
    if kj_compat and kj_compat.wideCars then
        for _, name in pairs(kj_compat.wideCars) do
            storage.illegalCars[name] = true
        end
    end
    storage.illegalCars["heli-entity-_-"] = true
    storage.illegalCars["scout-heli-entity-_-"] = true

    local units = prototypes.get_entity_filtered({{filter = "type", type = "unit"}})
    for name, unit in pairs(units) do
        local collBox = unit.collision_box
        if math.abs(collBox.left_top.x) + math.abs(collBox.right_bottom.x) > 3 then
            storage.illegalUnits[name] = true
        end
    end

    Sky.initStorage()
    Achievements.initStorage()
end

function OnLoad(e)
	if storage.stargate then
		for _, surface in pairs(storage.stargate) do
            for _, gate in pairs(surface) do
                setmetatable(gate, {__index = stargate})
            end
		end
	end
	if storage.dhd then
		for _, surface in pairs(storage.dhd) do
            for _, device in pairs(surface) do
                setmetatable(device, {__index = dhd})
            end
		end
	end

	util.mtMgr.OnLoad()
end

function OnConfig(e)
    if e.setting == "kj_stargate_manualGates_detailedCheckup" then
        if storage.stargate ~= nil then
            for _, surface in pairs(storage.stargate) do
                for _, gate in pairs(surface) do
                    if gate.manual == true then
                        gate.detailedCheckup = settings.global["kj_stargate_manualGates_detailedCheckup"].value
                    end
                end
            end
        end
    end
    if e.setting == "kj_stargate_twoWayTravel" then
        if storage.stargate ~= nil then
            for _, surface in pairs(storage.stargate) do
                for _, gate in pairs(surface) do
                    if settings.global["kj_stargate_twoWayTravel"].value == true then
                        gate.travelDirection = "sender"
                    end
                end
            end
        end
    end
end

function OnConfigurationChanged(e)
    game.print("<OnConfigurationChanged>")
    InitStorage()
    storage.tasks.pocketGen = nil --TODO delete this later
    Address.syncPlanets()
end

function OnInit(e)
    game.print("<OnInit>")
    InitStorage()
    Address.syncPlanets()
end
--[[table models = {
    stargate = {
        planetName = {
            unit_number = {
                stargateData
            }
        }
    },
    dhd = {
        planetName = {
            unit_number = {
                dhdData
            }
        }
    },
    addresses = {
        planetName = {
            string = "ABCDEF",
            table = {A = true, B = true, ...}
        }
    },
    pocketDims = {
        addresses = {
            {
                name = "Saas",
                hostWorld = "nauvis",
                location = location,
                string = "ABCDEF",
                table = {A = true, B = true, ...},
                attempts = {"ABCDEF", "ACBDEF"},
                forces = {player = true},
            },
        }
        locations = {
            hostWorld = {
                {
                    address = address,
                    gate = gateData
                }
            }
        }
    }
}
]]