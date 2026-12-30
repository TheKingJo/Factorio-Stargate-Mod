stargate = {
    Initialize = function(self)
    end,

	Connect = function(thisGate, otherGate, player)
        if otherGate == nil then return nil end
        if otherGate.destination ~= nil then --other gate has connection
            if thisGate.dhd then
                thisGate.dhd:ResetGlyphs()
                thisGate:Reset()
                GUI.RefreshDHDs(65536, thisGate.dhd)
            end
            util.playSoundOnSurface(thisGate.entity.surface, thisGate.pos, "kj_stargate_fail")
        else
            if thisGate.destination ~= nil then
                thisGate:Disconnect()
            end
            if storage.tasks.signaledGates[otherGate.id] ~= nil then
                otherGate:Reset()
                storage.tasks.signaledGates[otherGate.id] = nil
            end
            Gate.activateGate(thisGate, true)
            Gate.activateGate(otherGate, false)
            otherGate:ThrowAlert(thisGate.childs.tpArea.force ~= otherGate.childs.tpArea.force)
            thisGate.destination = otherGate
            otherGate.destination = thisGate

            Gate.OnGateEstablished(thisGate, otherGate.entity.surface.name, player)

            if settings.global["kj_stargate_twoWayTravel"].value == true then
                otherGate:SetSignalSenderStatus(true)
                local srcAddr = storage.addresses[thisGate.entity.surface.name]
                local addrStr = srcAddr and srcAddr.string or (thisGate.pocketLocation and thisGate.pocketLocation.address and thisGate.pocketLocation.address.string)
                if addrStr then
                    local address = util.stringToArray(addrStr)
                    table.insert(address, "poo")
                    otherGate:RefreshRecentAddressesInSender(address)
                end
            end

            if otherGate.dhd then
                if settings.global["kj_stargate_twoWayTravel"].value == true then
                    otherGate.dhd:FetchAddress(thisGate)
                    otherGate.dhd:SetGlyphs()
                    otherGate.dhd:SetButtonLight(true)
                    otherGate.dhd.entity.minable_flag = false
                end
            end

            storage.tasks.activeGates[thisGate.id] = {tick = game.tick + 20*60, maxTick = game.tick + 60*60, stargate = thisGate}
        end

        return true
	end,

    Disconnect = function(self, override, dying)
        local dest = self.destination
        Gate.deactivateGate(self, override, dying)
        if dest then
            Gate.deactivateGate(dest, override, dying)

            dest:SetSignalSenderStatus()

            storage.tasks.activeGates[self.id] = nil
        end
    end,

    Reset = function(self)
        if self.destination == nil then
            self.chevrons.animation_offset = 0
        end
        self:ResetAddress()
        self:SnapRingToSlot()
        self:SetLastGlyphByRingPos()
        self:TurnSmokes(false)

        if self.childs.rings then
            self.childs.rings.riding_state = {
                acceleration = defines.riding.acceleration.nothing,
                direction = 1,
            }
        end
        if self.childs.ringSound then
            self.childs.ringSound.power_switch_state = false
        end
        if self.childs.signalSender then
            self.childs.signalSender.get_control_behavior().get_section(1).clear_slot(3) --resetting iris deactivation flag
        end
    end,

    SetRotationFromGlyph = function(self, glyph)
        self.childs.rings.orientation = util.orientationFromGlyph(glyph)
        --game.print("Orientation from "..glyph..": "..self.childs.rings.orientation)
    end,

    --snap do glyph frames so it doesnt stop in transition frames
    SnapRingToSlot = function(self)
        local rings = self.childs.rings
        if rings then
            --game.print(util.glyphFromOrientation(rings.orientation).." - Orientation "..rings.orientation)
            rings.orientation = util.orientationFromGlyph(util.glyphFromOrientation(rings.orientation))--math.floor(rings.orientation * 39) / 39
            --game.print(util.glyphFromOrientation(rings.orientation).." - Snapped to "..rings.orientation)
        end
    end,

    SetLastGlyphByRingPos = function(self)
        local rings = self.childs.rings
        if rings then
            self.lastGlyph = util.glyphFromOrientation(rings.orientation)
            --game.print("Last Glyph: "..self.lastGlyph)
        end
    end,

    GetDestAddress = function(self)
        if self.destAddress then
            return table.concat(self.destAddress)
        else
            return nil
        end
    end,

    ResetAddress = function(self)
        if self.destAddress then
            self.destAddress = {}
            self.destAddressLetters = {}
        end
    end,

    RefreshRecentAddressesInSender = function(self, addressOverride)
        if not self.childs.signalSender then return end
        local ssControl = self.childs.signalSender.get_control_behavior()
        table.insert(self.recentAddresses, 1, addressOverride or self.destAddress)

        local hasQuality = script.feature_flags.quality == true
        local maxEntries = hasQuality and #QUALITIES or 1

        if #self.recentAddresses > maxEntries then
            for i = #self.recentAddresses, maxEntries + 1, -1 do
                table.remove(self.recentAddresses, i)
            end
        end
        if ssControl.sections_count > 1 then
            for i = ssControl.sections_count, 2, -1 do
                ssControl.remove_section(i)
            end
        end

        for i, address in ipairs(self.recentAddresses) do
            local quality = hasQuality and QUALITIES[i] or "normal"
            if not prototypes.quality[quality] then break end

            local section = ssControl.add_section()
            for j, char in ipairs(address) do
                if char == "poo" then
                    char = char.."_"..util.getPooForEntity(self.entity)
                end
                section.set_slot(j, {
                    value = {
                        type = "virtual",
                        name = "kj_sg_glyph_"..char,
                        quality = quality,
                        comparator = "=",
                    },
                    min = j,
                })
            end
        end
    end,

    SetIris = function(self, state)
        if not self.childs.iris then return end
        self.childs.iris.power_switch_state = state
        for _, gui in pairs(storage.openGUIs.GDO) do
            if gui and gui.valid then
                GUI.GDOTriggered({
                    prototype_name = "kj_stargate_gdo",
                    player_index = gui.player_index,
                }, true)
            end
        end
    end,

    ReSetSignalSenderStatus = function(self)
        self:SetSignalSenderStatus()
    end,

    SetEnergyStatus = function(self)
        local ssControl = self.childs.signalSender.get_control_behavior()
        ssControl.get_section(1).set_slot(2, {
            value = {
                type = "virtual",
                name = "signal-lightning",
                quality = "normal",
                comparator = "=",
            },
            min = 100 * self.entity.energy / self.entity.electric_buffer_size,
        })
    end,

    SetSignalSenderStatus = function(self, status)
        if not self.childs.signalSender then return end
        local ssControl = self.childs.signalSender.get_control_behavior()
        local value = 0

        if status == false then --must stay "== false" cause nil/true/false differentiation
            value = -1
        elseif status == true then
            value = 1
        end
        ssControl.get_section(1).set_slot(1, {
            value = {
                type = "virtual",
                name = "kj_sg_glyph_connect",
                quality = "normal",
                comparator = "=",
            },
            min = value,
        })
    end,

    TurnSmokes = function(self, status)
        if self.smokes then
            for _, smoke in pairs(self.smokes) do
                smoke.visible = status
            end
        end
    end,

    SetEnergy = function(self, state)
        if state == "high" then
           self.entity.electric_buffer_size = 5 * 10^9
        elseif state == "low" then
            self.entity.electric_buffer_size = 10^8
        end
    end,

    CheckEnergy = function(self, state)
        if state == "high" then
           --return self.entity.energy == 5 * 10^9 --TODO take this one
           return self.entity.energy >= 0
        elseif state == "low" then
           return self.entity.energy >= 10^8
        elseif state == "too low" then
            return self.entity.energy < 10^8
        end
    end,

    ThrowAlert = function(self, forces)
        if self.manual or self.notifications == 0 or self.notifications == 1 and not forces then return end
        local surfaceName = self.entity.surface.name
        local locName = {"space-location-name."..surfaceName}
        if util.isPocketSurface(surfaceName) then
            local location = self.pocketLocation or Pocket.getLocationAt(self.entity.surface, self.entity.position)
            if location and location.address and location.address.name then
                locName = location.address.name
            else
                locName = {"space-location-name."..util.getPocketHostWorld(surfaceName)}
            end
        end
        local message = {"alert_gate_opened", {""}, locName}
        if forces then message = {"alert_gate_opened", {"alert_gate_opened_unsc"}, locName} end

        self.childs.tpArea.force.add_custom_alert(
            self.entity,
            {type = "virtual", name = "kj_sg_gate_on"},
            message,
            true
        )
    end,
}

dhd = {
    Initialize = function(self)
        rendering.draw_animation{
            animation = "kj_stargate_dhd_"..self.entity.direction,
            animation_speed = 40/60,
            time_to_live = 60,
            target = self.pos,
            surface = self.entity.surface,
            render_layer = "object",
        }
        util.playSoundOnSurface(self.entity.surface, self.pos, "kj_stargate_dhd_connect", 1)
        if self.stargate.destination and self.stargate.active and self.stargate.travelDirection == "sender" then
            self:SetButtonLight(true)
            self:FetchAddress(self.stargate.destination)
            self:SetGlyphs()
        end
    end,

    SetButtonLight = function(self, status)
        if status == true then
            self.buttonLight = rendering.draw_sprite{
                sprite = "kj_stargate_dhd_button_"..self.entity.direction,
                target = self.pos,
                surface = self.entity.surface,
                render_layer = "object",
            }
        else
            if self.buttonLight then self.buttonLight.destroy() end
        end
    end,

    FetchAddress = function(self, otherGate)
        local sName = otherGate.entity.surface.name
        local addrStr = (storage.addresses[sName] and storage.addresses[sName].string)
            or (otherGate.pocketLocation and otherGate.pocketLocation.address and otherGate.pocketLocation.address.string)
        if not addrStr then return end
        local otherPoo = util.getPooForEntity(otherGate.entity)
        local selfPoo = util.getPooForEntity(self.entity)
        self.address, self.addressLetters = util.lettersFromAddress(addrStr, "poo_"..otherPoo, "poo_"..selfPoo)
        --we display the address of the contrary gate
    end,

    SetGlyphs = function(self)
        for i, glyph in ipairs(self.glyphs) do
            glyph.animation_offset = charLookup[self.address[i]]
        end
    end,

    ResetGlyphs = function(self)
        for _, glyph in pairs(self.glyphs) do
            glyph.animation_offset = 0
        end
        self.address = {}
        self.addressLetters = {}
    end,

    GetAddress = function(self)
        return table.concat(self.address)
    end,

	Connect = function(self, dhdSurface, player)
        --if string exists, then connect, otherwise empty table and make fail sound
        local selfAddress = self:GetAddress()
        local selfPoo = util.getPooForEntity(self.entity)
        local result = false
        local surface
        for s, address in pairs(storage.addresses) do
            if selfAddress == address.string.."poo_"..selfPoo then
                surface = s
                result = true
            end
        end

        local gate = Gate.findRandomGateOnSurface(surface)
        if gate == nil then result = false end
        if dhdSurface == surface then result = false end --cant connect to same surface
        if not storage.stargate[surface] then result = false end --no gates on that surface
        --i have decided to allow multiple gate connections between surf a and b because it is canon

        --check for pocket dim gates (only if a valid 7-glyph address with matching POO was entered)
        if not result and player and string.sub(selfAddress, 7) == "poo_"..selfPoo then
            local pocketDimGate = Address.findOrMakePocketDimension(string.sub(selfAddress, 1, 6), player.force.name)
            if pocketDimGate and pocketDimGate ~= self.stargate then
                self.stargate:Connect(pocketDimGate, player)
                goto continue
            end
        end

        if result == true then
            self.stargate:Connect(Gate.findRandomGateOnSurface(surface), player)
        else
            if self.stargate then
                if self.stargate.destination == nil then
                    if self.stargate.chevrons.valid then
                        self.stargate.chevrons.animation_offset = 0
                    end
                end
                util.playSoundOnSurface(self.entity.surface, self.stargate.pos, "kj_stargate_fail")
            else
                util.playSoundOnSurface(self.entity.surface, self.pos, "kj_stargate_fail")
            end
            self:ResetGlyphs()
            GUI.RefreshDHDs(65536, self)
        end
        ::continue::
	end,

    Disconnect = function(self)
        self.stargate:Disconnect()
    end,

    TrackIdling = function(self)
        storage.tasks.busyDhds[self.id] = {tick = game.tick + 20*60, dhd = self}
    end,

    OpenGUI = function(self, dhdGUI)
        self.openedGUIs = self.openedGUIs or {}
        table.insert(self.openedGUIs, dhdGUI)
    end,

    CloseGUIs = function(self)
        if not self.openedGUIs then return end
        for i = #self.openedGUIs, 1, -1 do
            local gui = self.openedGUIs[i]
            if gui.valid then
                gui.destroy()
            else
                table.remove(self.openedGUIs, i)
            end
        end
    end,

    Reset = function(self)
        self.entity.minable_flag = true
        self:SetButtonLight(false)
        self:CloseGUIs()
        if self.address then
            self:ResetGlyphs()
        end
    end,
}

Gate = {}
Address = {}

function Address.addAddressToGlobal(planetName, address)
    if not game.planets[planetName] or util.isPocketSurface(planetName) then return end
    storage.addresses[planetName] = storage.addresses[planetName] or {string = address, table = util.stringToDict(address)}
end

function Address.checkForAddressInGlobal(address)
    for _, entry in pairs(storage.addresses) do
        if entry.string == address then
            return true
        end
    end

    return Address.checkForPocketDimAddressInGlobal(address)
end

function Address.findOrMakePocketDimension(address, forceN)
    local addFound, pocketAddress = Address.checkForPocketDimAddressInGlobal(address)

    if addFound and pocketAddress then --pocket dim area with that address exist
        if pocketAddress.location and pocketAddress.location.gate then
            pocketAddress.forces[forceN] = true
            return pocketAddress.location.gate
        else --only attempts have been made
            local found = false

            for _, attempt in ipairs(pocketAddress.attempts) do
                if address == attempt then
                    found = true
                end
            end

            if not found then --a new address order has been tried, roll dice and log
                local chance = math.random(1000)
                --game.print("Chance: "..chance)
                if chance <= pocketDimChance then --1.4% chance of success
                    pocketAddress.string = address
                    pocketAddress.attempts = #pocketAddress.attempts
                    pocketAddress.forces[forceN] = true
                    local gate = Pocket.createArea(pocketAddress)

                    return gate
                else
                    table.insert(pocketAddress.attempts, address) --just register a new attempt ("the attempt on my life, has left me scarred")
                end
            end
        end
    else --pocket dim adds doesnt exist at all, initiate and roll dice for existing
        local addresses = storage.pocketDims.addresses
        table.insert(addresses, {
            table = util.stringToDict(address),
            attempts = {address},
            forces = {[forceN] = true},
            name = "PD-"..(#storage.pocketDims.addresses + 1)
        })
        local add = addresses[#addresses]

        local chance = math.random(1000)
        --game.print("Chance: "..chance)
        if chance <= pocketDimChance then --1.4% chance of success
            add.string = address
            add.attempts = #add.attempts
            local gate = Pocket.createArea(add)

            return gate
        end
    end

    return nil
end

function Address.checkForPocketDimAddressInGlobal(address)
    local addressTable = util.stringToArray(address)

    for _, pDAddress in pairs(storage.pocketDims.addresses) do
        if pDAddress.string and pDAddress.string == address then
            return true, pDAddress --gate actually existing because string is set
        end

        local j = 0
        for _, letter in ipairs(addressTable) do
            if pDAddress.table[letter] then j = j + 1 end
        end
        if j == 6 then return true, pDAddress end --gate doesn't exist yet, only attempts have been made
    end

    return false, nil
end

function Address.generateAddress(planetName)
    --setting up rng
    local mapSeed = game.default_map_gen_settings.seed
    local hash, resultString = "", ""
    local generator
    local result, used = {}, {}

    repeat
        hash = util.hashFnv1a(mapSeed..planetName..hash)
        generator = game.create_random_generator(hash)
        game.print(planetName.. " - Game Seed: "..mapSeed.." - Custom Seed: "..hash)

        for i = 1, 6 do
            local char
            repeat
                local index = generator(1, #chevronChars)
                char = chevronChars[index]
            until not used[char]

            result[i] = char
            used[char] = true
        end
        resultString = table.concat(result)
    until not Address.checkForAddressInGlobal(resultString)

    game.print("Address: "..resultString..util.getSignalFromChar(resultString, true))
    return resultString
end

--syncs storage.addresses, addressBooks with all currently existing game.planets
--removes addresses/connections of planets that no longer exist, and generates addresses for newly added planets
function Address.syncPlanets()
    --remove addresses, abort active connections for planets/surfaces that no longer exist
    local removedAny = {}
    for planetName, _ in pairs(storage.addresses) do
        if not game.planets[planetName] then
            if storage.stargate and storage.stargate[planetName] then
                for id, gate in pairs(storage.stargate[planetName]) do
                    if gate.destination then
                        local destId = gate.destination.id
                        gate:Disconnect(true, true)
                        storage.tasks.activeGates[destId] = nil
                    end
                    storage.tasks.activeGates[id] = nil
                    storage.tasks.eventHorizons[id] = nil
                    storage.tasks.delayedTurnOffs[id] = nil
                    storage.tasks.signaledGates[id] = nil
                end
                storage.stargate[planetName] = nil
            end

            if storage.dhd and storage.dhd[planetName] then
                for id, device in pairs(storage.dhd[planetName]) do
                    device:CloseGUIs()
                    storage.tasks.busyDhds[id] = nil
                end
                storage.dhd[planetName] = nil
            end

            if storage.autoGenGates then
                storage.autoGenGates[planetName] = nil
            end

            storage.addresses[planetName] = nil
            removedAny[planetName] = true
        end
    end

    --clean removed planets from addressBooks
    if next(removedAny) and storage.addressBook then
        for force, book in pairs(storage.addressBook) do
            local changed = false
            for planetName, _ in pairs(removedAny) do
                if book[planetName] ~= nil then
                    book[planetName] = nil
                    changed = true
                end
            end
            if changed then
                GUI.RefreshAllAddBks(force)
            end
        end
    end

    --generate addresses for all planets that don't have one yet
    for planetName, _ in pairs(game.planets) do
        if not util.isPocketSurface(planetName) then
            local isNew = storage.addresses[planetName] == nil
            if isNew then
                Address.addAddressToGlobal(planetName, Address.generateAddress(planetName))
            end

            for _, force in pairs(game.forces) do
                util.forceSurfaceSetup(force, planetName)
                if isNew then
                    GUI.RefreshAllAddBks(force.name)
                end
            end
        end
    end
end

function Gate.deactivateGate(gate, override, dying)
    if gate.dhd then
        gate.dhd:Reset()
    end
    gate.chevrons.animation_offset = 0
    if gate.childs.soundEnt then
        gate.childs.soundEnt.destroy()
    end
    if gate.animation then
        gate.animation.destroy()
    end
    if not gate.manual then
        gate:SetEnergy("high")
    end
    storage.tasks.eventHorizons[gate.id] = nil

    if gate.childs.eHwoosh then
        gate.childs.eHwoosh.destroy()
    end
    if gate.childs.woosh then
        gate.childs.woosh.destroy()
    end
    if gate.childs.wooshGlow then
        gate.childs.wooshGlow.destroy()
    end

    if override or not gate.active then
        gate.safeToTravel = false
        gate.destination = nil
    end
    if gate.entity and gate.entity.valid then
        if not gate.unminable then
            gate.entity.minable_flag = true
        end

        if gate.active and not dying then
            util.playSoundOnSurface(gate.entity.surface, gate.pos, "kj_stargate_close")

            gate.childs.eHShort = gate.entity.surface.create_entity {
                name = "kj_stargate_eventHorizon_short",
                position = util.vector2Add(gate.pos, {x = 0, y = (gate.manual and 0.5 or 0.45)}),
            }
            gate.childs.wooshBckw = gate.entity.surface.create_entity {
                name = "kj_stargate_eventHorizon_woosh_backward",
                position = util.vector2Add(gate.pos, {x = 0, y = (gate.manual and 0.5 or 0.45)}),
            }

            --check for already existing turnoffs, so it doesn't get edged to eternity in case of an error
            local tick = game.tick
            if storage.tasks.delayedTurnOffs[gate.id] == nil then
                tick = tick + 105
            else
                tick = math.min(tick + 105, storage.tasks.delayedTurnOffs[gate.id].tick)
            end
            storage.tasks.delayedTurnOffs[gate.id] = {tick = tick, gate = gate}
        end
    end
    gate.active = false
end

function Gate.activateGate(gate, pov)
    if gate.dhd then
        GUI.RefreshDHDs(65536, gate.dhd, true)
        if storage.tasks.busyDhds and storage.tasks.busyDhds[gate.dhd.id] then
            storage.tasks.busyDhds[gate.dhd.id] = nil
        end
    end
    if pov or settings.global["kj_stargate_twoWayTravel"].value == true then
        gate.travelDirection = "sender"
    else
        gate.travelDirection = "receiver"
    end
    gate.active = true
    gate.childs.soundEnt = gate.entity.surface.create_entity{
        name = SGNAMES.sound,
        position = gate.pos,
    }
    gate.childs.soundEnt.destructible = false
    gate.entity.minable_flag = false
    gate.chevrons.animation_offset = 7

    storage.tasks.eventHorizons[gate.id] = {tick = game.tick + 1.5*60-5, gate = gate}

    util.playSoundOnSurface(gate.entity.surface, gate.pos, "kj_stargate_open")

    gate.childs.eHwoosh = gate.entity.surface.create_entity {
        name = "kj_stargate_eventHorizon_woosh",
        position = util.vector2Add(gate.pos, {x = 0, y = (gate.manual and 0.5 or 0.45)}),
    }
    if not gate.childs.iris or (gate.childs.iris and not gate.childs.iris.power_switch_state) then
        gate.childs.woosh = gate.entity.surface.create_entity {
            name = "kj_stargate_woosh",
            position = util.vector2Add(gate.pos, {x = 0, y = entOffY.w}),
        }
        gate.childs.wooshGlow = gate.entity.surface.create_entity {
            name = "kj_stargate_woosh_glow"..(gate.manual and "" or "_s"),
            position = util.vector2Add(gate.pos, {x = 0, y = entOffY.wg}),
        }
    end
end

function Gate.findRandomGateOnSurface(surface)
    local gates = {}
    if not storage.stargate[surface] then return nil end
    for _, gate in pairs(storage.stargate[surface]) do
        if not gate.active then
            table.insert(gates, gate)
        end
    end

    if #gates ~= 0 then
        return gates[math.random(#gates)]
    else
        return nil
    end
end

function Gate.findFreeTeleportArea(gate, name, pos)
    local teleportSpaces = {
        {
            {{0, 0}, {0, 0}},
            {{-2, -0.5}, {2, 1}},
            {{-1, 1}, {1, 3}},
            {{-4, 1}, {4, 3}},
            3
        },
        {
            {{0, 0}, {0, 0}},
            {{-1, -0.5}, {1, 1}},
            {{-1, 1}, {1, 5}},
            {{-5, 0}, {5, 6}},
            4
        },
    }
    local type = 1
    local surface = gate.entity.surface
    if not gate.manual then
        type = 2
    end
    local teleportPosition
    local i = 0

    repeat
        i = i + 1
        teleportPosition = surface.find_non_colliding_position_in_box(name,
            {util.vector2Add(pos, teleportSpaces[type][i][1]), util.vector2Add(pos, teleportSpaces[type][i][2])}, 0.01)
    until teleportPosition ~= nil or i == 4

    if teleportPosition == nil then
        teleportPosition = surface.find_non_colliding_position(name, util.vector2Add(pos, {0, teleportSpaces[type][5]}), teleportSpaces[type][5] + 0.5, 0.01)
    end
    if teleportPosition == nil then
        teleportPosition = pos
    end

    return teleportPosition
end

function Gate.gateTransit(gate, player, vehicle, isRemote)
    local pos = util.vector2Add(gate.pos, {x = 0, y = entOffY.sg})
    local surface = gate.entity.surface
    if not player or (isRemote and vehicle) then
        util.playSoundOnSurface(vehicle.surface, vehicle.position, "kj_stargate_enter")
    else
        util.playSoundOnSurface(player.surface, player.position, "kj_stargate_enter")
    end

    if gate.childs.iris ~= nil and gate.childs.iris.power_switch_state == true then
        if player ~= nil and not isRemote and player.character then player.character.die(gate.childs.iris.force, gate.childs.iris) end
        if vehicle ~= nil then vehicle.die(gate.childs.iris.force, gate.childs.iris) end

        util.playSoundOnSurface(gate.entity.surface, gate.pos, "kj_stargate_iris_hit")
    else
        local fromSurface = (vehicle and vehicle.surface) or (player and player.physical_surface)

        if player ~= nil and not isRemote then
            player.teleport(
                Gate.findFreeTeleportArea(gate, player.character.name, pos),
                surface
            )
            player.opened = nil
            Achievements.unlock("kj_sg_ach_first_transit", player)
            if util.isPocketSurface(surface) then
                local location = gate.pocketLocation or Pocket.getLocationAt(surface, gate.pos)
                local key = location and location.address and location.address.string
                if key then
                    Achievements.trackUnique("kj_sg_ach_visit_exoplanets", player, key, 10)
                end
            end
            if fromSurface == surface and util.isPocketSurface(surface) then
                Pocket.unchartUnusedAreas(player.force)
            end
        end

        if vehicle ~= nil and vehicle.name ~= "kj_stargate_ring" then
            local speed = vehicle.speed
            local collBox = vehicle.prototype.collision_box
            local extraDistance = (math.abs(collBox.left_top.y) + math.abs(collBox.right_bottom.y)) / 2
            local destPos = Gate.findFreeTeleportArea(gate, vehicle.name, util.vector2Add(pos, {x = 0, y = extraDistance + 0.25}))

            if isRemote then
                vehicle.set_driver(nil)
            end

            vehicle.teleport(destPos, surface)
            --flip car in certain value ranges
            vehicle.orientation = (vehicle.orientation < 0.25 or vehicle.orientation > 0.75) and 0.5 or 0
            vehicle.speed = speed
            if player ~= nil then
                if isRemote then
                    --chart destination before switching remote view so the player has immediate vision
                    if util.isPocketSurface(surface) then
                        Pocket.chartAround(player.force, surface, destPos)
                    else
                        player.force.chart(surface, {
                            {destPos.x - 48, destPos.y - 48},
                            {destPos.x + 48, destPos.y + 48},
                        })
                    end

                    local ok = pcall(player.set_controller, {
                        type = defines.controllers.remote,
                        surface = surface,
                        position = destPos,
                    })
                    if ok then
                        vehicle.set_driver(player)
                        player.riding_state = {acceleration = defines.riding.acceleration.nothing, direction = defines.riding.direction.straight}
                    end

                    if util.isPocketSurface(fromSurface) then
                        Pocket.unchartUnusedAreas(player.force)
                    end
                else
                    vehicle.set_driver(player)
                    player.riding_state = {acceleration = defines.riding.acceleration.nothing, direction = defines.riding.direction.straight}
                end
            end

            local duration = math.max(1, (1 / math.max(math.abs(speed), 0.01)))
            table.insert(storage.tasks.vehicles, {tick = game.tick + duration, vehicle = vehicle})

            storage.ignoredEntities[vehicle.unit_number] = game.tick + 10
        elseif player ~= nil and not isRemote then
            local duration = math.max(5, (1 / player.character_running_speed) * 2.25)
            table.insert(storage.tasks.players, {tick = game.tick + duration, player = player})
        end

        table.insert(storage.tasks.delayedSounds, {
            tick = game.tick + 5,
            surface = surface,
            position = gate.pos,
            sound = "kj_stargate_enter"

        })
    end

    local activeGate = storage.tasks.activeGates[gate.id]
    if activeGate then
        activeGate.tick = math.min(activeGate.tick + 3 * 60, activeGate.maxTick)
    end
end

function Gate.gateTransitUnit(gate, unit)
    if storage.illegalUnits and storage.illegalUnits[unit.name] then return end
    local pos = util.vector2Add(gate.pos, {x = 0, y = entOffY.sg})
    local surface = gate.entity.surface
    util.playSoundOnSurface(unit.surface, unit.position, "kj_stargate_enter")

    if gate.childs.iris ~= nil and gate.childs.iris.power_switch_state == true then
        unit.die(gate.childs.iris.force, gate.childs.iris)

        util.playSoundOnSurface(gate.entity.surface, gate.pos, "kj_stargate_iris_hit")
    else
        local speed = unit.speed
        local collBox = unit.prototype.collision_box
        local extraDistance = (math.abs(collBox.left_top.y) + math.abs(collBox.right_bottom.y)) / 2
        local position = Gate.findFreeTeleportArea(gate, unit.name, util.vector2Add(pos, {x = 0, y = extraDistance + 0.25}))

        local newUnit = surface.create_entity({
            name = unit.name,
            position = position,
            direction = defines.direction.south,
            force = unit.force,
            quality = unit.quality,
        })
        if newUnit and newUnit.valid then
            newUnit.orientation = 0.5
            newUnit.speed = speed
            newUnit.health = unit.health

            local exitTarget = util.vector2Add(position, {0, 6})
            exitTarget = surface.find_non_colliding_position(unit.name, exitTarget, 4, 0.5) or exitTarget
            newUnit.commandable.set_command({
                type = defines.command.go_to_location,
                destination = exitTarget,
                radius = 1,
                distraction = defines.distraction.none,
            })

            storage.ignoredEntities = storage.ignoredEntities or {}
            storage.ignoredEntities[newUnit.unit_number] = game.tick + 10

            unit.destroy()
        end

        table.insert(storage.tasks.delayedSounds, {
            tick = game.tick + 5,
            surface = surface,
            position = gate.pos,
            sound = "kj_stargate_enter"

        })
    end

    local activeGate = storage.tasks.activeGates[gate.id]
    if activeGate then
        activeGate.tick = math.min(activeGate.tick + 3 * 60, activeGate.maxTick)
    end
end

function Gate.gateTransitProjectile(destGate, projectile, offsetX, dx, dy, keepOriginal)
    if not projectile or not projectile.valid then return end

    util.playSoundOnSurface(projectile.surface, projectile.position, "kj_stargate_enter")

    if destGate.childs.iris ~= nil and destGate.childs.iris.power_switch_state == true then
        if not keepOriginal then
            projectile.destroy()
        end
        util.playSoundOnSurface(destGate.entity.surface, destGate.pos, "kj_stargate_iris_hit")
    else
        local destSurface = destGate.entity.surface
        local destTpPos = destGate.childs.tpArea.position
        local exitDx, exitDy = -dx, -dy
        local exitPos = {
            x = destTpPos.x - offsetX,
            y = destTpPos.y + 1.5,
        }

        local isDirectional = projectile.prototype.direction_only == true
        local dist = isDirectional and 50 or (math.random() * 10)
        local exitTarget = {
            x = exitPos.x + exitDx * dist,
            y = exitPos.y + exitDy * dist,
        }

        local newProj = destSurface.create_entity{
            name = projectile.name,
            position = exitPos,
            target = exitTarget,
            speed = projectile.speed,
            max_range = isDirectional and 50 or nil,
            force = projectile.force,
            quality = projectile.quality,
        }
        if newProj and newProj.valid then
            newProj.orientation = (projectile.orientation + 0.5) % 1
        end

        if not keepOriginal then
            projectile.destroy()
        end

        table.insert(storage.tasks.delayedSounds, {
            tick = game.tick + 5,
            surface = destSurface,
            position = destGate.pos,
            sound = "kj_stargate_enter",
        })
    end

    local activeGate = storage.tasks.activeGates[destGate.id]
    if activeGate then
        activeGate.tick = math.min(activeGate.tick + 3 * 60, activeGate.maxTick)
    end
end

function Gate.OnGateEstablished(gate, surface, player)
    if util.isPocketSurface(surface) or not storage.addresses[surface] then return end
    local force

    if not player then
        force = gate.childs.tpArea.force.name
    else
        force = player.force.name
    end

    if force == nil then
        game.print("Error?")
    end
    storage.addressBook[force][surface].status = 3
    storage.addressBook[force][surface].address = util.stringToArray(storage.addresses[surface].string)
    GUI.RefreshAllAddBks(force, surface, storage.addressBook[force][surface])
end
