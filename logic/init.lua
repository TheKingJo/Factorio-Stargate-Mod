function InitStorage()
    local properties = {
        dhd = true,
        stargate = true,
        tasks = true,
        addresses = true,
        pocketDimAddresses = {addresses = {}, locations = {}},
        ignoredEntities = true, --vehicles that were just teleported are ignored for some ticks so they dont teleport constantly back and forth
        autoGenGates = true,
        illegalCars = true,
        electricPoles = true,
        corpses = true,
        irisedGates = true,
        openGUIs = {DHD = {}, GDO = {}, GDOIris = {}, AddBk = {}},
        addressBook = true,
    }
    local tasks = {
        activeGates = true,
        busyDhds = true, -- tracks the resets of dhd after x time
        eventHorizons = true,
        vehicles = true,
        players = true,
        units = true,
        delayedSounds = true,
        delayedTurnOffs = true,
        signaledGates = true,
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

    Sky.initStorage()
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

function OnInit(e)
    InitStorage()
    for _, surface in pairs(game.surfaces) do
        Address.addAddressToGlobal(surface, Address.generateAddress(surface))
    end

    for _, force in pairs(game.forces) do
        storage.addressBook[force.name] = storage.addressBook[force.name] or {}
        for _, surface in pairs(game.surfaces) do
            util.forceSurfaceSetup(force, surface)
        end
    end
    Sky.initStorage()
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
    pocketDimAddresses = {
        addresses = {
            {
                name = "Saas",
                hostWorld = "nauvis",
                location = location,
                string = "ABCDEF",
                table = {A = true, B = true, ...},
                attempts = {"ABCDEF", "ACBDEF"}
            },
        }
        locations = {
            {
                address =  address,
                gate = gateData
            }
        }
    }
}
]]