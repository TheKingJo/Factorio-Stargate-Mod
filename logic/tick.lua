--forces teleported players to move down
--forces teleported vehicles to move down
--handles delayed (teleport) sounds
--handles delayed eventhorizon animations and woosh dmg areas
--handles delayed gate turnoffs
function OnTick(e)
    local players = storage.tasks.players
    local vehicles = storage.tasks.vehicles
    local sounds = storage.tasks.delayedSounds
    local eventHorizons = storage.tasks.eventHorizons
    local delayedTurnOffs = storage.tasks.delayedTurnOffs

    if players and #players > 0 then
        for i = #players, 1, -1 do
            local player = players[i]
            if game.tick < player.tick then
                player.player.walking_state = {
                    walking = true,
                    direction = 8
                }
            else
                table.remove(storage.tasks.players, i)
            end
        end
    end
    if vehicles and #vehicles > 0 then
        for i = #vehicles, 1, -1 do
            local vehicle = vehicles[i]
            if vehicle.vehicle.valid then
                if game.tick < vehicle.tick then
                    local driver = vehicle.vehicle.get_driver()
                    if driver then
                        driver.riding_state = {acceleration = defines.riding.acceleration.nothing, direction = defines.riding.direction.straight}
                    end
                else
                    table.remove(storage.tasks.vehicles, i)
                end
            else
                table.remove(storage.tasks.vehicles, i)
            end
        end
    end

    if sounds then
        for i = #sounds, 1, -1 do
            local sound = sounds[i]
            if game.tick > sound.tick then
                util.playSoundOnSurface(sound.surface, sound.position, sound.sound)
                table.remove(storage.tasks.delayedSounds, i)
            end
        end
    end
    if next(eventHorizons) then
        for id, eH in pairs(eventHorizons) do
            if game.tick > eH.tick then
                local effectPos1 = util.vector2Add(eH.gate.pos, {x = 0, y = entOffY.eff1})
                local effectPos2 = util.vector2Add(eH.gate.pos, {x = 0, y = entOffY.eff2})

                eH.gate.animation = rendering.draw_animation{
                    animation = "kj_stargate_eventHorizon",
                    target = util.vector2Add(eH.gate.pos, {x = 0, y = (eH.gate.manual and -0.19 or -0.215)}),
                    surface = eH.gate.entity.surface,
                    render_layer = "object",
                }
                if not eH.gate.childs.iris or (eH.gate.childs.iris and not eH.gate.childs.iris.power_switch_state) then
                    eH.gate.childs.dmg1 = eH.gate.entity.surface.create_entity {
                        name = "kj_stargate_woosh_dmg",
                        position = effectPos1,
                        force = "enemy",
                        target = effectPos1,
                        speed = 1,
                    }
                    eH.gate.childs.dmg2 = eH.gate.entity.surface.create_entity {
                        name = "kj_stargate_woosh_dmg",
                        position = effectPos2,
                        force = "enemy",
                        target = effectPos2,
                        speed = 1,
                    }
                end
                eH.gate.safeToTravel = true
                storage.tasks.eventHorizons[id] = nil
            end
        end
    end
    if next(delayedTurnOffs) then
        for id, dTO in pairs(delayedTurnOffs) do
            if game.tick > dTO.tick then
                dTO.gate.safeToTravel = false
                dTO.gate.destination = nil
                dTO.gate.travelDirection = ""
                storage.tasks.delayedTurnOffs[id] = nil
            end
        end
    end
end

--2
--checks if players, cars, unity, projectiles are in transfer areas
--first by distance, then by collision box overlap
function OnNthTickPlayer(e)
    if not storage.stargate then return end
    for _, player in pairs(game.players) do
        if not storage.stargate[player.surface.name] then goto continuePlayer end
        local isRemote = player.controller_type == defines.controllers.remote
        local vehicle = isRemote and player.vehicle or player.physical_vehicle
        if isRemote and not vehicle then goto continuePlayer end
        local checkPos = isRemote and player.position or player.physical_position

        for gID, gate in pairs(storage.stargate[player.surface.name]) do
            if gate.safeToTravel == true and gate.destination then
                if gate.valid == true and gate.entity and gate.entity.valid then
                    if not gate.childs.iris or (gate.childs.iris and not gate.childs.iris.power_switch_state) then
                        if (vehicle and vehicle.prototype.type == "spider-vehicle") then goto continueGate end
                        if util.getDistance(checkPos, gate.childs.tpArea.position) > 13 then goto continueGate end

                        if vehicle == nil then --player not in vehicle
                            if player.character and util.boundingBoxesCollision(player.character.bounding_box, gate.childs.tpArea.bounding_box) then

                                if gate.travelDirection == "sender" then
                                    Gate.gateTransit(gate.destination, player, vehicle)
                                else
                                    player.character.die("neutral", player.character)
                                end
                            end
                        else --player in vehicle (physically or remote driving)
                            if storage.illegalCars[vehicle.name] then goto continueGate end
                            local iE = storage.ignoredEntities and storage.ignoredEntities[vehicle.unit_number]
                            if not iE or (iE and iE < game.tick) then
                                if util.rotatedBoxInsideBoundingBox(vehicle.bounding_box, vehicle.orientation, gate.childs.tpArea.bounding_box) == true then

                                    if gate.travelDirection == "sender" then
                                        Gate.gateTransit(gate.destination, player, vehicle, isRemote)
                                    else
                                        if not isRemote and player.character then
                                            player.character.die("neutral", player.character)
                                        end
                                        vehicle.die("neutral", player.character or vehicle)
                                    end
                                    iE = nil
                                end
                            end
                        end
                    end
                else
                    storage.stargate[player.surface.name][gID] = nil
                end
            end
            ::continueGate::
        end
        ::continuePlayer::
    end
    local pendingProjectiles = {}
    for sName, surface in pairs(storage.stargate) do
        for _, gate in pairs(surface) do
            if gate.detailedCheckup == true and gate.valid == true and gate.entity and gate.entity.valid and gate.safeToTravel == true and gate.destination then
                if not gate.childs.iris or (gate.childs.iris and not gate.childs.iris.power_switch_state) then
                    --search near area for cars, units, projectiles
                    local surf = game.surfaces[sName]
                    local cars = surf.find_entities_filtered({position = gate.pos, radius = 5, type = "car"})
                    local units = surf.find_entities_filtered({position = gate.pos, radius = 5, type = "unit"})
                    local projectiles = surf.find_entities_filtered({position = gate.pos, radius = 12, type = "projectile"})

                    for _, car in pairs(cars) do
                        if storage.illegalCars[car.name] or car.name == "kj_stargate_ring" then goto continue end
                            local iE = storage.ignoredEntities and storage.ignoredEntities[car.unit_number]
                            if not iE or (iE and iE < game.tick) then
                                if util.rotatedBoxInsideBoundingBox(car.bounding_box, car.orientation, gate.childs.tpArea.bounding_box) == true then

                                    if gate.travelDirection == "sender" then
                                        Gate.gateTransit(gate.destination, nil, car)
                                    else
                                        car.die("neutral", car)
                                    end
                                    iE = nil
                                end
                            end
                        ::continue::
                    end
                    for _, unit in pairs(units) do
                        if storage.illegalUnits and storage.illegalUnits[unit.name] then goto continueUnit end
                        local iE = storage.ignoredEntities and storage.ignoredEntities[unit.unit_number]
                        if not iE or (iE and iE < game.tick) then
                            if util.rotatedBoxInsideBoundingBox(unit.bounding_box, unit.orientation, gate.childs.tpArea.bounding_box) == true then

                                if gate.travelDirection == "sender" then
                                    Gate.gateTransitUnit(gate.destination, unit)
                                else
                                    unit.die("neutral", unit)
                                end
                                iE = nil
                            end
                        end
                        ::continueUnit::
                    end
                    local tpPos = gate.childs.tpArea.position
                    local tx, ty = tpPos.x, tpPos.y
                    for _, proj in pairs(projectiles) do
                        if not proj.valid or proj.name == "kj_stargate_woosh_dmg" then
                            goto continueProj
                        end
                        local isAtomicSub = string.find(proj.name, "^atomic%-bomb%-") ~= nil
                        local pos = proj.position
                        local speed = proj.speed or 0
                        local angle = proj.orientation * 2 * math.pi
                        local dx = math.sin(angle)
                        local dy = -math.cos(angle)
                        local prevX = pos.x - dx * speed * 2
                        local prevY = pos.y - dy * speed * 2
                        local nextX = pos.x + dx * speed * 2
                        local nextY = pos.y + dy * speed * 2

                        local hit, fromFront, crossX = false, false, pos.x
                        if prevY > ty and pos.y <= ty then
                            local t = (ty - prevY) / (pos.y - prevY)
                            crossX = prevX + t * (pos.x - prevX)
                            if math.abs(crossX - tx) <= 1.5 then
                                hit, fromFront = true, true
                            end
                        elseif not isAtomicSub and pos.y > ty and nextY <= ty then
                            --lookahead catches direction_only projectiles (shotgun/cannon) before they hit colliderH11 behind tpArea
                            local t = (ty - pos.y) / (nextY - pos.y)
                            crossX = pos.x + t * (nextX - pos.x)
                            if math.abs(crossX - tx) <= 1.5 then
                                hit, fromFront = true, true
                            end
                        elseif not isAtomicSub and prevY < ty - 0.1 and pos.y >= ty then
                            local t = (ty - prevY) / (pos.y - prevY)
                            crossX = prevX + t * (pos.x - prevX)
                            if math.abs(crossX - tx) <= 1.5 then
                                hit, fromFront = true, false
                            end
                        elseif not isAtomicSub and math.abs(pos.y - ty) <= 0.3 and math.abs(pos.x - tx) <= 1.5 then
                            hit = true
                            fromFront = dy <= 0
                            crossX = pos.x
                        end

                        if hit then
                            pendingProjectiles[#pendingProjectiles + 1] = {
                                gate = gate,
                                proj = proj,
                                fromFront = fromFront,
                                duplicate = isAtomicSub,
                                offsetX = crossX - tx,
                                dx = dx,
                                dy = dy,
                            }
                        end
                        ::continueProj::
                    end
                end
            end
        end
    end

    for _, entry in ipairs(pendingProjectiles) do
        local proj = entry.proj
        if proj.valid then
            if entry.duplicate then
                --nuke shockwave/radiation washes back through the gate without deleting the original
                Gate.gateTransitProjectile(entry.gate.destination, proj, entry.offsetX, entry.dx, entry.dy, true)
            elseif entry.fromFront and entry.gate.travelDirection == "sender" then
                Gate.gateTransitProjectile(entry.gate.destination, proj, entry.offsetX, entry.dx, entry.dy, false)
            else
                util.playSoundOnSurface(proj.surface, proj.position, "kj_stargate_enter")
                proj.destroy()
            end
        end
    end
end

--4
--handles the s gate dialing jobs
  --first assigning each chevron, moving the rings
  --then making the call once its done
function OnNthTickSGateDialing(e)
    local signaledGates = storage.tasks.signaledGates
    if not signaledGates then return end

    for id, task in pairs(signaledGates) do
        if not task.gate.entity.valid then
            signaledGates[id] = nil
            goto continue
        end

        local childs = task.gate.childs
        if #task.glyphs > 0 then --still chevrons left to encode
            local glyph = task.glyphs[1]

            if game.tick >= glyph.tick then
                if glyph.letter then
                    --game.print("Locked Chevron "..glyph.letter)
                    local temp = "2"
                    table.insert(task.gate.destAddress, glyph.letter)
                    task.gate:SetRotationFromGlyph(glyph.letter)
                    task.gate.lastGlyph = glyph.letter
                    if #task.glyphs > 1 then
                        task.gate.chevrons.animation_offset = task.gate.chevrons.animation_offset + 1
                        temp = ""
                    end

                    task.gate.sAnim1 = task.gate.entity.surface.create_entity {
                        name = "kj_stargate_chevron_s_anim"..temp,
                        position = util.vector2Add(task.gate.pos, {x = 0, y = 1.5}),
                    }
                    task.gate.sAnim2 = task.gate.entity.surface.create_entity {
                        name = "kj_stargate_chevron_s_anim_sound2",
                        position = util.vector2Add(task.gate.pos, {x = 0, y = 1.5}),
                    }
                end
                childs.ringSound.power_switch_state = not childs.ringSound.power_switch_state

                childs.rings.riding_state = {
                    acceleration = defines.riding.acceleration.nothing,
                    direction = glyph.direction or 1,
                }

                table.remove(task.glyphs, 1)
            end
        else --all chevrons encoded, establish connection
            if game.tick < task.lastChevronTick then goto continue end
            task.gate.chevrons.animation_offset = task.gate.chevrons.animation_offset + 1
            childs.rings.riding_state = {
                acceleration = defines.riding.acceleration.nothing,
                direction = defines.riding.direction.straight,
            }
            local success = false
            if task.gate:CheckEnergy("high") then
                --game.print("Address dialing: "..task.gate:GetDestAddress().." "..util.getSignalFromChar(task.gate:GetDestAddress().."_"..POO[task.gate.entity.surface.name], true))

                if task.pooID == util.getPooForEntity(task.gate.entity) then --is poo glyph correct one (momentarily obsolete though)
                    for surf, address in pairs(storage.addresses) do --check all normal planet addresses
                        if surf ~= task.gate.entity.surface.name then --is not on same surface
                            if address.string.."poo" == task.gate:GetDestAddress() then
                                if task.gate:Connect(Gate.findRandomGateOnSurface(surf)) then
                                    success = true
                                end
                            end
                        end
                    end

                    --check pocket dimension addresses
                    if not success then
                        local pocketDimGate = Address.findOrMakePocketDimension(string.sub(task.gate:GetDestAddress(), 1, 6), task.gate.childs.tpArea.force.name)
                        if pocketDimGate and pocketDimGate ~= task.gate then
                            if task.gate:Connect(pocketDimGate) then
                                success = true
                            end
                        end
                    end
                end

                task.gate.entity.energy = 0
                task.gate:SetEnergyStatus()
            else
                --game.print("Not enough electricity")
                task.gate.entity.surface.create_entity {
                    name = "kj_stargate_electricFailure",
                    position = util.vector2Add(task.gate.pos, {x = 0, y = entOffY.eF}),
                }
                task.gate.entity.surface.create_entity {
                    name = "kj_stargate_electricFailure_damage",
                    position = task.gate.childs.tpArea.position,
                }
            end

            if success == true then
                task.gate:SetSignalSenderStatus(true)
                task.gate:SetEnergy("low")
                Achievements.unlock("kj_sg_ach_first_sgate_connection", task.gate.childs.tpArea.force)
            else
                task.gate:SetSignalSenderStatus(false)
                task.gate.entity.minable_flag = true
                task.gate.chevrons.animation_offset = 0
                util.playSoundOnSurface(task.gate.entity.surface, task.gate.pos, "kj_stargate_fail")
            end
            task.gate:RefreshRecentAddressesInSender()
            task.gate:Reset()
            signaledGates[id] = nil
            task.gate.senderLastTick = game.tick
        end
        ::continue::
    end
end

--10
--checks all s gates if they got signal input
  --creating dial job
  --canceling dial jobs
  --checking if dial signal is still there during dialing
function OnNthTickSGates(e)
    if not storage.stargate then return end

    for _, surface in pairs(storage.stargate) do
        for _, gate in pairs(surface) do
            if gate.manual == true then goto continue end
            gate:SetEnergyStatus()
            local receiver = gate.childs.signalReceiver

            if not gate.active and storage.tasks.signaledGates[gate.id] == nil then --gate is inactive and also not dialing
                local signals = receiver.get_signals(1)
                if not gate.safeToTravel and signals and game.tick > (gate.senderLastTick or 0) and gate:CheckEnergy("low") then
                    if receiver.get_signals_changed(1, game.tick - 10) == true then
                        local address, pooGlyphID = "", ""
                        local addressLetters = {}
                        local letterIndex, disConnect = 1, 0
                        local successful = false

                        table.sort(signals, function(a, b) --sort ascending
                            return a.count < b.count
                        end)

                        local signal = receiver.get_signal({type = "virtual", name = "signal-speed"}, 1)
                        if signal then
                            if signal == -1 then
                                gate.detailedCheckup = false
                            else
                                gate.detailedCheckup = true
                            end
                        else
                            gate.detailedCheckup = true
                        end
                        signal = receiver.get_signal({type = "virtual", name = "signal-alarm"}, 1)
                        if signal then
                            gate.notifications = math.max(0, math.min(signal, 2))
                        else
                            gate.notifications = 0
                        end

                        local surfacePoo = util.getPooForEntity(gate.entity)

                        for _, signal in ipairs(signals) do
                            local glyph = signal.signal.name:match("^kj_sg_glyph_(.+)$")

                            if charLookup[glyph] then --signal is a glyph
                                if letterIndex == signal.count then --glyph has correct count
                                    if string.sub(glyph, 1, 4) == "poo_" then
                                        if glyph == "poo_"..surfacePoo then
                                            if letterIndex == 7 and tonumber(glyph:match("_(%d+)$")) == surfacePoo then --is poo glyph same as surface
                                                pooGlyphID = surfacePoo
                                                table.insert(addressLetters, "poo")
                                                successful = true
                                            end
                                        else
                                            break --other poo glyph inside address
                                        end
                                    else --glyph is a letter, gets concat to address
                                        table.insert(addressLetters, glyph)
                                        address = address..glyph
                                    end

                                    letterIndex = letterIndex + 1
                                else
                                    break --letter sequence broken, abort
                                end
                            else
                                if glyph == "connect" then --signal is connection command
                                    if signal.count == 1 then
                                        disConnect = 1
                                    else
                                        disConnect = -1
                                        break
                                    end
                                end
                            end
                        end

                        if successful == true and disConnect == 1 then
                            local task = {gate = gate, glyphs = {}, pooID = pooGlyphID, lastChevronTick = game.tick}
                            local prevLetter = gate.lastGlyph or "poo"
                            local offset = 0

                            --game.print("Tick: "..game.tick)
                            for i, letter in ipairs(addressLetters) do
                                table.insert(task.glyphs, {tick = game.tick + offset})

                                local distance, dir = util.getRingGlyphDistance(prevLetter, letter)
                                localOffset = math.floor(3*60*(distance / 19)) --3s per half cycle
                                if storage.instantDial and storage.instantDial == true then
                                    offset = 0
                                else
                                    offset = offset + localOffset
                                end

                                --game.print("Distance: "..prevLetter.." -> "..letter.." - "..distance.." around "..direction[dir+1].." with offset "..localOffset)
                                table.insert(task.glyphs, {letter = letter, tick = game.tick + offset})

                                task.glyphs[#task.glyphs - 1].direction = dir
                                prevLetter = letter
                                gate.destAddressLetters[letter] = i

                                if storage.instantDial and storage.instantDial == true then
                                    offset = 0
                                else
                                    offset = offset + 120 --offset for the stop sound and animation
                                end
                            end
                            task.lastChevronTick = offset + game.tick

                            gate.entity.minable_flag = false
                            storage.tasks.signaledGates[gate.id] = task
                            gate:TurnSmokes(true)
                            gate:ReSetSignalSenderStatus()
                        end
                        --game.print("Address entered: "..address.." "..util.getSignalFromChar(address, true))
                    end
                end
            else --gate is connected or dialing
                local success = true

                if not gate.active then --gate is dialing
                    if storage.tasks.signaledGates[gate.id] then
                        if receiver.get_signals_changed(1, game.tick - 10) == true then
                            local pooLookup = {[7] = "_"..storage.tasks.signaledGates[gate.id].pooID}
                            for letter, index in pairs(gate.destAddressLetters) do
                                if receiver.get_signal({type = "virtual", name = "kj_sg_glyph_"..letter..(pooLookup[index] or "")}, 1) ~= index then
                                    success = false
                                    break
                                end
                            end
                            game.print("it changed")
                        end
                    end
                    --abort while dialing
                    if gate:CheckEnergy("too low") or receiver.get_signal({type = "virtual", name = "kj_sg_glyph_connect"}, 1) == -1 then
                        success = false
                    end
                end

                --signal changed while dialing
                if not success then
                    if gate.sAnim1 then gate.sAnim1.destroy() end
                    if gate.sAnim2 then gate.sAnim2.destroy() end
                    util.playSoundOnSurface(gate.entity.surface, gate.pos, "kj_stargate_s_fail")
                end

                if receiver.get_signals_changed(1, game.tick - 10) == true then
                    local signal = receiver.get_signal({type = "virtual", name = "signal-speed"}, 1)
                    if signal then
                        if signal == -1 then
                            gate.detailedCheckup = false
                        else
                            gate.detailedCheckup = true
                        end
                    else
                        gate.detailedCheckup = true
                    end

                    signal = receiver.get_signal({type = "virtual", name = "signal-alarm"}, 1)
                    if signal then
                        gate.notifications = math.max(0, math.min(signal, 2))
                    else
                        gate.notifications = 0
                    end
                end

                --either address is false, signals changed, or energy too low
                if not success or (gate.travelDirection == "sender" and receiver.get_signal({type = "virtual", name = "kj_sg_glyph_connect"}, 1) == -1) then
                    gate.childs.ringSound.power_switch_state = false
                    gate.entity.minable_flag = true

                    gate:Disconnect()
                    gate:Reset()
                    storage.tasks.signaledGates[gate.id] = nil
                end
            end
            ::continue::
        end
    end
end

--60
--tracks:
---gate connection timeouts
---open dhd interfaces afk timeouts
--handles dhd gate syncing gimmic tasks
function OnNthTickTasks(e)
    local gates = storage.tasks.activeGates
    local dhds = storage.tasks.busyDhds
    local gateSyncs = storage.tasks.syncDHDGates

    if not storage.infCon then
        for id, gate in pairs(gates) do
            if game.tick > gate.tick then
                gate.stargate:Disconnect()
                storage.tasks.activeGates[id] = nil
            end
        end
    end

    for id, dhd in pairs(dhds) do
        if game.tick > dhd.tick then
            local foundDHD = false
            if storage.openGUIs.DHD and #storage.openGUIs.DHD > 0 then
                for i = #storage.openGUIs.DHD, 1, -1 do
                    local gui = storage.openGUIs.DHD[i]
                    if gui.valid then
                        if gui.tags.id and gui.tags.id == id then
                            dhd.tick = dhd.tick + 5 * 60
                            foundDHD = true
                            break
                        end
                    else
                        table.remove(storage.openGUIs.DHD, i)
                    end
                end
            end
            if not foundDHD then
                if #dhd.dhd.address > 0 then
                    dhd.dhd:Connect("deineMom")
                end
                storage.tasks.busyDhds[id] = nil
            end
        end
    end

    if gateSyncs then
        for i = #gateSyncs, 1, -1 do
            local sync = gateSyncs[i]
            local gate = sync.gate
            local dhd = gate.dhd

            if #sync.address == 0 then
                gate.dhd.operable = true
                gateSyncs[i] = nil
                gate.dhd:Reset()
                gate:Reset()
                goto continue

            elseif #sync.address > 1 then
                local letter = sync.address[1]

                util.playSoundOnSurface(gate.entity.surface, gate.pos, "kj_stargate_dhd")
                dhd.glyphs[(#dhd.address or 0) + 1].animation_offset = charLookup[letter]
                gate.chevrons.animation_offset = gate.chevrons.animation_offset + 1
            elseif #sync.address == 1 then
                util.playSoundOnSurface(gate.entity.surface, gate.pos, "kj_stargate_dhdc")
                Gate.activateGate(gate, true)
                gate.active = false
                storage.tasks.activeGates[gate.id] = {tick = game.tick + 180, maxTick = game.tick + 180, stargate = gate}
            end

            table.remove(sync.address, 1)
            ::continue::
        end
    end
end

--2,5 min
--lets manual stargates dial sync themselfs (just a gimmic)
function OnNthTickLong(e)
    for _, planet in pairs(storage.stargate) do
        for _, gate in pairs(planet) do
            if gate.manual and gate.dhd and not gate.active then
                if math.random(1, 4) > 1 then return end --25% chance aka every 10 min on avg
                gate.dhd:Reset()
                gate:Reset()
                gate.dhd.operable = false
                table.insert(storage.tasks.syncDHDGates, {
                    gate = gate,
                    address = util.stringToArray("KINGJO", "poo_"..util.getPooForEntity(gate.dhd.entity))
                })
            end
        end
    end
end

--15
--tracks:
---refreshes GDO GUIs
--handles invalid GUI cleanup
function OnNthTickTasks2(e)
    Sky.checkDirtyAreas()
    Pocket.chartRemoteDrivers()

    for _, guis in pairs(storage.openGUIs) do
        for i = #guis, 1, -1 do
            if not guis[i].valid then
                table.remove(guis, i)
            end
        end
    end

    if #storage.openGUIs.GDO == 0 then return end
    for i = #storage.openGUIs.GDO, 1, -1 do
        local root = storage.openGUIs.GDO[i]
        if not root.visible then goto continue end

        GUI.GDOTriggered({
            prototype_name = "kj_stargate_gdo",
            player_index = root.player_index,
        }, true)
        ::continue::
    end
end

--30*60
--for cleanup
---ignoredEntities can stack endlessly otherwise
function OnNthTickCleanup(e)
    if storage.ignoredEntities then
        for iD, entity in pairs(storage.ignoredEntities) do
            if entity < game.tick + 10 then
                storage.ignoredEntities[iD] = nil
            end
        end
    end

    if storage.damageWindow then
        local cutoff = game.tick - GATE_DAMAGE_WINDOW
        for unitNumber, window in pairs(storage.damageWindow) do
            local anyLeft = false
            for dmgType, log in pairs(window) do
                for i = #log, 1, -1 do
                    if log[i].tick < cutoff then
                        table.remove(log, i)
                    end
                end
                if #log == 0 then
                    window[dmgType] = nil
                else
                    anyLeft = true
                end
            end
            if not anyLeft then
                storage.damageWindow[unitNumber] = nil
            end
        end
    end
end