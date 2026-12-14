local simulations = {}

simulations.tipsAndTricks = {
    init = [[
        player = game.simulation.create_test_player{name = "Colonel O'Neill"}
        player.teleport({-4, 0.5})
        game.simulation.camera_player = player
        game.simulation.camera_position = {0, 0.5}
        game.simulation.camera_player_cursor_position = player.position
        player.character.direction = defines.direction.east

        step_1 = function()
            biter = game.surfaces[1].create_entity{name = "medium-biter", position = {12 + (math.random() * 2), -4 + (math.random() * 4)}}
            biter.speed = 0.05
            biter.commandable.set_command
            {
                type = defines.command.attack,
                target = player.character
            }

            tree = game.surfaces[1].create_entity{name = "tree-02", position = {4, 2.5}}

            local count = 60
            script.on_nth_tick(1, function()
                if count > 0 then count = count - 1 return end
                step_2()
            end)
        end

        step_2 = function()
            local rand_x = -1.5
            local rand_y = -1
            local position = {0.5 * ((biter.position.x + rand_x) + player.position.x), 0.5 * ((biter.position.y + rand_y) + player.position.y)}
            player.clear_items_inside()
            player.insert("pistol")
            player.insert("piercing-rounds-magazine")
            player.force.set_ammo_damage_modifier("bullet", 0.5)

            script.on_nth_tick(1, function()
                if not biter.valid then
                    step_3()
                    return
                end
                if game.simulation.move_cursor({position = position}) then
                    player.shooting_state = {state  = defines.shooting.shooting_enemies, position = position}
                end
            end)
        end

        step_3 = function()
            local count = 60
            script.on_nth_tick(1, function()
                if count > 0 then count = count - 1 return end

                if game.simulation.move_cursor({position = tree.position}) then
                    step_4()
                end
            end)
        end

        step_4 = function()
            local count = 30
            script.on_nth_tick(1, function()
                if count > 0 then count = count - 1 return end
                if not tree.valid then
                    step_5()
                end
                player.shooting_state = {state  = defines.shooting.shooting_selected, position = game.simulation.camera_player_cursor_position}
            end)
        end

        step_5 = function()
            local count = 30
            script.on_nth_tick(1, function()
                if count > 0 then count = count - 1 return end
                if game.simulation.move_cursor({position = player.position}) then
                    reset()
                end
            end)
        end

        reset = function()
            local count = 30
            script.on_nth_tick(1, function()
                if count > 0 then count = count - 1 return end
                start()
            end)
        end

        start = function()
            local count = 30
            script.on_nth_tick(1, function()
                if count > 0 then count = count - 1 return end
                step_1()
            end)
        end

        start()
    ]]
}
simulations.iris = {
    init = [[
        require("__core__/lualib/story")

        game.simulation.camera_position = {0, -3.5}
        game.simulation.camera_zoom = 1.3
        local surface = game.surfaces[1]

        local iris = surface.create_entity{
            name = "kj_stargate_iris",
            force = "neutral",
            position = {0, -2},
        }
        rendering.draw_sprite{
            sprite = "kj_stargate_base_sprite_s",
            target = {0, -1.9},
            surface = surface,
            render_layer = "object",
        }
        rendering.draw_sprite{
            sprite = "kj_stargate_base_sprite_s_background",
            target = {0, -2.5},
            surface = surface,
            render_layer = "object",
        }

        local steps = {
            --wait briefly before closing
            {
                name = "start",
                condition = story_elapsed_check(0.5),
            },
            --close iris, hold 5s
            {
                init = function()
                    iris.power_switch_state = true
                end,
                condition = story_elapsed_check(5),
            },
            --open iris, wait 5s -> restart
            {
                init = function()
                    iris.power_switch_state = false
                end,
                condition = story_elapsed_check(5),
                action = function(event, story)
                    story.current_story_started_at = event.tick
                    story.init_called_last_on_position = 0
                    story_jump_to(story, "start")
                end,
            },
        }

        tip_story_init({steps})
    ]]
}

simulations.observatory = {
    init = [[
        require("__core__/lualib/story")

        local surface = game.surfaces[1]
        game.simulation.camera_position = {0, 0}
        game.simulation.camera_zoom = 2

        local player = game.simulation.create_test_player{name = "Colonel O'Neill"}
        player.teleport({2, 0})
        game.simulation.camera_player_cursor_position = player.position
        game.simulation.camera_player = player

        rendering.draw_sprite{
            sprite = "kj_stargate_base_sprite_background",
            target = {-4, -1.5},
            surface = surface,
            render_layer = "object",
        }
        rendering.draw_sprite{
            sprite = "kj_stargate_base_sprite",
            target = {-4, -1},
            surface = surface,
            render_layer = "object",
        }
        surface.create_entity{
            name = "kj_dhd",
            force = "neutral",
            position = {0.5, 2.5},
        }
        local observatory = surface.create_entity{
            name = "kj_observatory",
            force = "neutral",
            position = {5, -1},
        }

        local steps = {
            {
                name = "start",
                condition = function()
                    return game.simulation.move_cursor{position = observatory.position, speed = 0.08}
                end,
            },
            {
                condition = story_elapsed_check(3),
            },
            {
                condition = function()
                    return game.simulation.move_cursor{position = player.position, speed = 0.5}
                end,
            },
            {
                condition = story_elapsed_check(1),
                action = function(event, story)
                    player.opened = nil
                    story.current_story_started_at = event.tick
                    story.init_called_last_on_position = 0
                    story_jump_to(story, "start")
                end,
            },
        }

        tip_story_init({steps})
    ]]
}

simulations.sky = {
    init = [[
        require("__core__/lualib/story")

        local starPositions = {
            points = {
                {x = -0.17, y = 0.08},
                {x = 0.14, y = 0.07},
                {x = -0.16, y = 0.45},
                {x = 0.28, y = 0.42},
                {x = -0.29, y = -0.16},
                {x = -0.24, y = -0.43},
                {x = 0.28, y = -0.22},
                {x = 0.27, y = -0.43}
            },
            --sorted order for fluent drawing of glyph A
            edges = {
                {6, 5},
                {5, 1},
                {1, 3},
                {3, 4},
                {4, 2},
                {2, 1},
                {2, 7},
                {7, 8}
            }
        }

        local function rndFloat(min, max)
            return min + math.random() * (max - min)
        end

        local function dist(a, b)
            local dx = b.x - a.x
            local dy = b.y - a.y
            return math.sqrt(dx * dx + dy * dy)
        end

        local surface = game.surfaces[1]
        surface.freeze_daytime = true
        surface.daytime = 0
        surface.show_clouds = false

        local tiles = {}
        for x = -32, 32 do
            for y = -32, 32 do
                tiles[#tiles + 1] = {name = "kj_sg_sky_tile", position = {x, y}}
            end
        end
        surface.set_tiles(tiles, false)

        local player = game.simulation.create_test_player{name = "Colonel O'Neill"}
        local char = player.character
        player.set_controller{type = defines.controllers.god}
        if char and char.valid then char.destroy() end
        player.teleport({0, 0}, surface)

        game.simulation.camera_position = {0, 0}
        game.simulation.camera_zoom = 1
        game.simulation.camera_player = player
        game.simulation.camera_player_cursor_position = {0, 0}

        --spawn glyph A
        local stars = {}
        for nodeIdx, pos in ipairs(starPositions.points) do
            local star = surface.create_entity{
                name = "kj_sg_sky_star",
                position = {20 * pos.x, -20 * pos.y},
                force = player.force,
            }
            star.destructible = false
            local scale = rndFloat(0.5, 1)
            rendering.draw_animation{
                animation = "kj_sg_star",
                orientation = math.random(),
                x_scale = scale,
                y_scale = scale,
                target = star,
                surface = surface,
                render_layer = "object",
                animation_speed = rndFloat(0.15, 0.25),
                tint = {rndFloat(0.75, 1), rndFloat(0.75, 1), rndFloat(0.75, 1), 1},
            }
            stars[nodeIdx] = star
        end

        --hide mask
        local mask = rendering.draw_sprite{
            sprite = "kj_sg_glyph_mask_A",
            x_scale = 11,
            y_scale = 11,
            target = {0, 0},
            surface = surface,
            render_layer = "object-under",
            tint = {0.1, 0.1, 0.1, 0},
            light_mode = "glow",
            visible = false,
        }

        local function clearAllWires()
            for _, star in ipairs(stars) do
                local redConn = star.get_wire_connector(defines.wire_connector_id.circuit_red, false)
                if redConn then redConn.disconnect_all() end
            end
        end

        local function connectEdge(fromIdx, toIdx)
            local connA = stars[fromIdx].get_wire_connector(defines.wire_connector_id.circuit_red, true)
            local connB = stars[toIdx].get_wire_connector(defines.wire_connector_id.circuit_red, true)
            if connA and connB then
                connA.connect_to(connB, false)
            end
        end

        local moveSpeed = 0.2
        local steps = {}

        --Step 1: Start & Reset
        steps[#steps + 1] = {
            name = "start",
            init = function()
                mask.visible = false
                clearAllWires()
                player.cursor_stack.set_stack("red-wire")
            end,
            condition = story_elapsed_check(0.5),
        }

        --Steps to make every edge (0,5s = 30 ticks per star)
        local lastStarIdx = nil
        for _, edge in ipairs(starPositions.edges) do
            local fromIdx, toIdx = edge[1], edge[2]

            --move to start star
            if lastStarIdx ~= fromIdx then
                steps[#steps + 1] = {
                    init = function()
                        local d = dist(game.simulation.camera_player_cursor_position, stars[fromIdx].position)
                        moveSpeed = math.max(0.05, d / 30)
                    end,
                    condition = function()
                        return game.simulation.move_cursor{position = stars[fromIdx].position, speed = moveSpeed}
                    end,
                }
            end

            --start cableing, 0,5s for movement
            steps[#steps + 1] = {
                init = function()
                    player.drag_wire{position = stars[fromIdx].position}
                    local d = dist(stars[fromIdx].position, stars[toIdx].position)
                    moveSpeed = math.max(0.05, d / 30)
                end,
                condition = function()
                    return game.simulation.move_cursor{position = stars[toIdx].position, speed = moveSpeed}
                end,
                action = function()
                    player.drag_wire{position = stars[toIdx].position}
                    --stop cableing, so we don't delete connections
                    player.clear_cursor()
                    player.cursor_stack.set_stack("red-wire")
                    --fallback
                    connectEdge(fromIdx, toIdx)
                end,
            }

            lastStarIdx = toIdx
        end

        --remove cable, show glyph, play sound, wait, restart
        steps[#steps + 1] = {
            init = function()
                player.clear_cursor()
                clearAllWires()
                mask.visible = true
                surface.play_sound{
                    path = "kj_stargate_found_glyph",
                    position = {0, 0},
                    volume_modifier = 1,
                }
            end,
            condition = story_elapsed_check(3),
            action = function(event, story)
                story.current_story_started_at = event.tick
                story.init_called_last_on_position = 0
                story_jump_to(story, "start")
            end,
        }

        tip_story_init({steps})
    ]]
}

simulations.gate = {
    init = [[
        require("__core__/lualib/story")

        local surface = game.surfaces[1]
        game.simulation.camera_position = {0, -0.5}
        game.simulation.camera_zoom = 1.4

        local pos = {x = -2, y = 1}
        local gatePos = {x = pos.x, y = pos.y - 1.8}
        local dhdPos = {x = 4, y = 1}
        local playerStart = {x = 12, y = 1.2}

        local grassTiles = {}
        for x = -24, 24 do
            for y = -20, 20 do
                grassTiles[#grassTiles + 1] = {position = {x, y}, name = "grass-1"}
            end
        end
        surface.set_tiles(grassTiles)

        --stargate base sprites & chevrons
        rendering.draw_sprite{
            sprite = "kj_stargate_base_sprite_background",
            target = {pos.x, pos.y - 2.5},
            surface = surface,
            render_layer = "object",
        }
        rendering.draw_sprite{
            sprite = "kj_stargate_base_sprite",
            target = {pos.x, pos.y - 2},
            surface = surface,
            render_layer = "object",
        }
        local chevrons = rendering.draw_animation{
            animation = "kj_stargate_chevrons",
            target = {pos.x, pos.y - 1.99},
            surface = surface,
            render_layer = "object",
            animation_speed = 0,
            animation_offset = 0,
        }

        --DHD + 7 glyph animations
        local dhd = surface.create_entity{
            name = "kj_dhd",
            force = "neutral",
            position = dhdPos,
        }
        local dhdGlyphs = {}
        for i = 1, 7 do
            dhdGlyphs[i] = rendering.draw_animation{
                animation = "kj_stargate_dhd_" .. dhd.direction,
                animation_speed = 0,
                animation_offset = 0,
                target = dhd.position,
                surface = surface,
                render_layer = "object",
            }
        end

        local player = game.simulation.create_test_player{name = "Colonel O'Neill"}
        player.teleport(playerStart, surface)
        player.character.direction = defines.direction.west
        game.simulation.camera_player = player
        game.simulation.camera_position = {0, -0.5}
        game.simulation.camera_player_cursor_position = playerStart

        local buttonLight, soundEnt, eventHorizon
        local eHwoosh, woosh, wooshGlow, eHShort, wooshBckw
        local dialOffsets = {3, 12, 7, 25, 19, 31, 1}

        local function destroySafe(obj)
            if obj and obj.valid then obj.destroy() end
        end

        local function cleanupEffects()
            chevrons.animation_offset = 0
            for i = 1, 7 do
                dhdGlyphs[i].animation_offset = 0
            end
            destroySafe(buttonLight); buttonLight = nil
            destroySafe(soundEnt);    soundEnt = nil
            destroySafe(eventHorizon); eventHorizon = nil
            destroySafe(eHwoosh);     eHwoosh = nil
            destroySafe(woosh);       woosh = nil
            destroySafe(wooshGlow);   wooshGlow = nil
            destroySafe(eHShort);     eHShort = nil
            destroySafe(wooshBckw);   wooshBckw = nil
        end

        local cursorDone = false
        local steps = {}

        --1. Start: Player runs to DHD & Cursor moves along
        steps[#steps + 1] = {
            name = "start",
            init = function()
                cleanupEffects()
                cursorDone = false
            end,
            update = function()
                local arrived = player.position.x <= dhdPos.x + 1.4
                player.walking_state = {walking = not arrived, direction = defines.direction.west}
                cursorDone = game.simulation.move_cursor{position = dhdPos, speed = 0.15}
            end,
            condition = function()
                return player.position.x <= dhdPos.x + 1.4 and cursorDone
            end,
            action = function()
                player.walking_state = {walking = false, direction = defines.direction.west}
            end,
        }

        --short pause before dialing
        steps[#steps + 1] = {
            condition = story_elapsed_check(0.4),
        }

        --2. code being dialed: 7 glyphs glowing successively + sound
        for i = 1, 7 do
            steps[#steps + 1] = {
                init = function()
                    chevrons.animation_offset = i
                    dhdGlyphs[i].animation_offset = dialOffsets[i]
                    surface.play_sound{
                        path = "kj_stargate_dhd" .. math.random(1, 7),
                        position = gatePos,
                        volume_modifier = 1,
                    }
                end,
                condition = story_elapsed_check(0.5),
            }
        end

        --3. activate "connection": con button, woosh effects, sound
        steps[#steps + 1] = {
            init = function()
                surface.play_sound{path = "kj_stargate_dhdc", position = gatePos, volume_modifier = 1}
                surface.play_sound{path = "kj_stargate_open", position = gatePos, volume_modifier = 1}

                buttonLight = rendering.draw_sprite{
                    sprite = "kj_stargate_dhd_button_" .. dhd.direction,
                    target = dhd.position,
                    surface = surface,
                    render_layer = "object",
                }
                soundEnt = surface.create_entity{
                    name = "kj_stargate_ambientSound",
                    position = gatePos,
                }
                eHwoosh = surface.create_entity{
                    name = "kj_stargate_eventHorizon_woosh",
                    position = {gatePos.x, gatePos.y + 0.5},
                }
                woosh = surface.create_entity{
                    name = "kj_stargate_woosh",
                    position = {gatePos.x, gatePos.y + 0.8},
                }
                wooshGlow = surface.create_entity{
                    name = "kj_stargate_woosh_glow",
                    position = {gatePos.x, gatePos.y + 0.55},
                }
            end,
            --exactly 1.5 * 60 - 5 = 85 until EventHorizon spawns
            condition = story_elapsed_check(85 / 60),
        }

        --4. EventHorizon spawns & wait 5s
        steps[#steps + 1] = {
            init = function()
                eventHorizon = rendering.draw_animation{
                    animation = "kj_stargate_eventHorizon",
                    target = {gatePos.x, gatePos.y - 0.19},
                    surface = surface,
                    render_layer = "object",
                }
            end,
            condition = story_elapsed_check(5),
        }

        --5. close connection: delete EventHorizon & glyphs, endanimation & Sound, wait
        steps[#steps + 1] = {
            init = function()
                chevrons.animation_offset = 0
                for i = 1, 7 do
                    dhdGlyphs[i].animation_offset = 0
                end
                destroySafe(buttonLight);  buttonLight = nil
                destroySafe(soundEnt);     soundEnt = nil
                destroySafe(eventHorizon); eventHorizon = nil
                destroySafe(eHwoosh);      eHwoosh = nil
                destroySafe(woosh);        woosh = nil
                destroySafe(wooshGlow);    wooshGlow = nil

                surface.play_sound{path = "kj_stargate_close", position = gatePos, volume_modifier = 1}
                eHShort = surface.create_entity{
                    name = "kj_stargate_eventHorizon_short",
                    position = {gatePos.x, gatePos.y + 0.5},
                }
                wooshBckw = surface.create_entity{
                    name = "kj_stargate_eventHorizon_woosh_backward",
                    position = {gatePos.x, gatePos.y + 0.5},
                }
            end,
            condition = story_elapsed_check(2.5),
        }

        --6. player and cursor move back -> restart
        steps[#steps + 1] = {
            init = function()
                cursorDone = false
            end,
            update = function()
                local arrived = player.position.x >= playerStart.x
                player.walking_state = {walking = not arrived, direction = defines.direction.east}
                cursorDone = game.simulation.move_cursor{position = playerStart, speed = 0.15}
            end,
            condition = function()
                return player.position.x >= playerStart.x and cursorDone
            end,
            action = function(event, story)
                player.walking_state = {walking = false, direction = defines.direction.west}
                story.current_story_started_at = event.tick
                story.init_called_last_on_position = 0
                story_jump_to(story, "start")
            end,
        }

        tip_story_init({steps})
    ]]
}

simulations.s_gate = {
    init = [[
        require("__core__/lualib/story")

        local surface = game.surfaces[1]
        game.simulation.camera_zoom = 1.25

        local pos = {x = -1.5, y = 1}
        local gatePos = {x = pos.x, y = pos.y - 1.8}
        local combPos = {x = 4, y = 1}
        local playerPos = {x = 5.5, y = 1.2}
        local cursorStart = {x = 6.5, y = 1.2}

        local grassTiles = {}
        for x = -24, 24 do
            for y = -20, 20 do
                grassTiles[#grassTiles + 1] = {position = {x, y}, name = "grass-1"}
            end
        end
        surface.set_tiles(grassTiles)

        local concreteTiles = {}
        for x = -2, 2 do
            for y = -3, 5 do
                concreteTiles[#concreteTiles + 1] = {position = {pos.x + x, pos.y + 0.5 + y}, name = "refined-concrete"}
            end
        end
        for x = -3, 3, 6 do
            for y = -3, 1 do
                concreteTiles[#concreteTiles + 1] = {position = {pos.x + x, pos.y + 0.5 + y}, name = "refined-concrete"}
            end
        end
        for _, x in ipairs({-5, -4, 4, 5}) do
            concreteTiles[#concreteTiles + 1] = {position = {pos.x + x, pos.y - 0.5}, name = "refined-concrete"}
        end
        surface.set_tiles(concreteTiles)

        --s gate entities
        rendering.draw_sprite{
            sprite = "kj_stargate_base_sprite_s_background",
            target = {pos.x, pos.y - 2.5},
            surface = surface,
            render_layer = "object",
        }
        rendering.draw_sprite{
            sprite = "kj_stargate_base_sprite_s",
            target = {pos.x, pos.y - 1.9},
            surface = surface,
            render_layer = "object",
        }
        local chevrons = rendering.draw_animation{
            animation = "kj_stargate_chevrons_s",
            target = {pos.x, pos.y - 0.99},
            surface = surface,
            render_layer = "object",
            animation_speed = 0,
            animation_offset = 0,
        }

        local rings = surface.create_entity{
            name = "kj_stargate_ring",
            position = {pos.x, pos.y - 1.85},
            force = "neutral",
        }
        surface.create_entity{
            name = "kj_stargate_lamps",
            position = pos,
            force = "neutral",
        }
        local ringSound = surface.create_entity{
            name = "kj_stargate_ringSound",
            position = {pos.x, pos.y + 3},
            force = "neutral",
        }
        local poleRight = surface.create_entity{
            name = "kj_stargate_pole_visible_right",
            position = {pos.x + 4.7, pos.y - 0.528},
            force = "neutral",
        }
        surface.create_entity{
            name = "kj_stargate_pole_visible_left",
            position = {pos.x - 4.7, pos.y - 0.527},
            force = "neutral",
        }

        local smokes = {
            rendering.draw_animation{
                animation = "kj_stargate_s_smoke",
                target = {pos.x - 2.3, pos.y - 4},
                surface = surface,
                render_layer = "cargo-hatch",
                orientation = 0.3,
                animation_speed = 1.033,
                visible = false,
            },
            rendering.draw_animation{
                animation = "kj_stargate_s_smoke",
                target = {pos.x + 2.5, pos.y - 3.8},
                surface = surface,
                render_layer = "cargo-hatch",
                orientation = 0.6,
                animation_speed = 0.966,
                visible = false,
            },
            rendering.draw_animation{
                animation = "kj_stargate_s_smoke",
                target = {pos.x - 3.4, pos.y - 2.3},
                surface = surface,
                render_layer = "cargo-hatch",
                orientation = 0.1,
                animation_speed = 0.86,
                x_scale = 1.3,
                y_scale = 1.3,
                tint = {1, 1, 1, 0.4},
                visible = false,
            },
            rendering.draw_animation{
                animation = "kj_stargate_s_smoke",
                target = {pos.x + 3.15, pos.y - 2.15},
                surface = surface,
                render_layer = "cargo-hatch",
                orientation = 0.8,
                animation_speed = 0.75,
                x_scale = 1.5,
                y_scale = 1.5,
                tint = {1, 1, 1, 0.3},
                visible = false,
            },
        }

        --constant combinator with example signals
        local combinator = surface.create_entity{
            name = "constant-combinator",
            position = combPos,
            force = "player",
        }
        local combControl = combinator.get_or_create_control_behavior()
        combControl.enabled = false
        local section = combControl.get_section(1)
        local exampleSignals = {
            {name = "kj_sg_glyph_A",       count = 1},
            {name = "kj_sg_glyph_D",       count = 2},
            {name = "kj_sg_glyph_H",       count = 3},
            {name = "kj_sg_glyph_M",       count = 4},
            {name = "kj_sg_glyph_R",       count = 5},
            {name = "kj_sg_glyph_a",       count = 6},
            {name = "kj_sg_glyph_poo_1",   count = 7},
            {name = "kj_sg_glyph_connect", count = 1},
        }
        for i, sig in ipairs(exampleSignals) do
            section.set_slot(i, {
                value = {type = "virtual", name = sig.name, quality = "normal", comparator = "="},
                min = sig.count,
            })
        end

        --red cable connection
        local combWire = combinator.get_wire_connector(defines.wire_connector_id.circuit_red, true)
        local poleWire = poleRight.get_wire_connector(defines.wire_connector_id.circuit_red, true)
        if combWire and poleWire then
            combWire.connect_to(poleWire, false, defines.wire_origin.player)
        end

        local player = game.simulation.create_test_player{name = "Colonel O'Neill"}
        player.teleport(playerPos, surface)
        player.character.direction = defines.direction.west
        game.simulation.camera_player = player
        game.simulation.camera_position = {0, 1}
        game.simulation.camera_player_cursor_position = cursorStart

        local soundEnt, eventHorizon, eHwoosh, woosh, wooshGlow, eHShort, wooshBckw, sAnim1, sAnim2

        local function destroySafe(obj)
            if obj and obj.valid then obj.destroy() end
        end

        local function setSmokes(visible)
            for _, smk in ipairs(smokes) do
                smk.visible = visible
            end
        end

        local function cleanupEffects()
            chevrons.animation_offset = 0
            setSmokes(false)
            ringSound.power_switch_state = false
            rings.riding_state = {acceleration = defines.riding.acceleration.nothing, direction = defines.riding.direction.straight}
            combControl.enabled = false
            player.opened = nil
            destroySafe(soundEnt);     soundEnt = nil
            destroySafe(eventHorizon); eventHorizon = nil
            destroySafe(eHwoosh);      eHwoosh = nil
            destroySafe(woosh);        woosh = nil
            destroySafe(wooshGlow);    wooshGlow = nil
            destroySafe(eHShort);      eHShort = nil
            destroySafe(wooshBckw);    wooshBckw = nil
            destroySafe(sAnim1);       sAnim1 = nil
            destroySafe(sAnim2);       sAnim2 = nil
        end

        local steps = {}

        --1. Start: short pause, then move cursor onto combinator, open GUI, activate, close again
        steps[#steps + 1] = {
            name = "start",
            init = function()
                cleanupEffects()
            end,
            condition = story_elapsed_check(0.5),
        }
        steps[#steps + 1] = {
            condition = function()
                return game.simulation.move_cursor{position = combPos, speed = 0.12}
            end,
            action = function()
                player.opened = combinator
                surface.play_sound{path = "utility/gui_click", position = combPos, volume_modifier = 1}
            end,
        }
        steps[#steps + 1] = {
            condition = story_elapsed_check(1),
            action = function()
                combControl.enabled = true
                surface.play_sound{path = "utility/gui_click", position = combPos, volume_modifier = 1}
                setSmokes(true)
            end,
        }
        steps[#steps + 1] = {
            condition = story_elapsed_check(0.8),
            action = function()
                player.opened = nil
            end,
        }

        --2. simplified dialing: ring turning left and right alternately and locks chevrons
        for i = 1, 7 do
            --turn rings
            steps[#steps + 1] = {
                init = function()
                    ringSound.power_switch_state = true
                    rings.riding_state = {
                        acceleration = defines.riding.acceleration.nothing,
                        direction = (i % 2 == 1) and 0 or 2,
                    }
                end,
                condition = story_elapsed_check(1),
            }
            --lock chevron
            steps[#steps + 1] = {
                init = function()
                    ringSound.power_switch_state = false
                    rings.riding_state = {
                        acceleration = defines.riding.acceleration.nothing,
                        direction = defines.riding.direction.straight,
                    }
                    if i < 7 then
                        chevrons.animation_offset = i
                    end
                    sAnim1 = surface.create_entity{
                        name = "kj_stargate_chevron_s_anim" .. (i == 7 and "2" or ""),
                        position = {gatePos.x, gatePos.y + 1.5},
                    }
                    sAnim2 = surface.create_entity{
                        name = "kj_stargate_chevron_s_anim_sound2",
                        position = {gatePos.x, gatePos.y + 1.5},
                    }
                end,
                condition = story_elapsed_check(2),
            }
        end

        --3. activate connection
        steps[#steps + 1] = {
            init = function()
                chevrons.animation_offset = 7
                setSmokes(false)
                surface.play_sound{path = "kj_stargate_open", position = gatePos, volume_modifier = 1}

                soundEnt = surface.create_entity{
                    name = "kj_stargate_ambientSound",
                    position = gatePos,
                }
                eHwoosh = surface.create_entity{
                    name = "kj_stargate_eventHorizon_woosh",
                    position = {gatePos.x, gatePos.y + 0.45},
                }
                woosh = surface.create_entity{
                    name = "kj_stargate_woosh",
                    position = {gatePos.x, gatePos.y + 0.8},
                }
                wooshGlow = surface.create_entity{
                    name = "kj_stargate_woosh_glow_s",
                    position = {gatePos.x, gatePos.y + 0.55},
                }
            end,
            condition = story_elapsed_check(85 / 60),
        }

        --4. spawn EventHorizon, wait 5s
        steps[#steps + 1] = {
            init = function()
                eventHorizon = rendering.draw_animation{
                    animation = "kj_stargate_eventHorizon",
                    target = {gatePos.x, gatePos.y - 0.215},
                    surface = surface,
                    render_layer = "object",
                }
            end,
            condition = story_elapsed_check(5),
        }

        --5. close connection, deactivate combinator, wait 3s
        steps[#steps + 1] = {
            init = function()
                chevrons.animation_offset = 0
                combControl.enabled = false
                destroySafe(soundEnt);     soundEnt = nil
                destroySafe(eventHorizon); eventHorizon = nil
                destroySafe(eHwoosh);      eHwoosh = nil
                destroySafe(woosh);        woosh = nil
                destroySafe(wooshGlow);    wooshGlow = nil

                surface.play_sound{path = "kj_stargate_close", position = gatePos, volume_modifier = 1}
                eHShort = surface.create_entity{
                    name = "kj_stargate_eventHorizon_short",
                    position = {gatePos.x, gatePos.y + 0.45},
                }
                wooshBckw = surface.create_entity{
                    name = "kj_stargate_eventHorizon_woosh_backward",
                    position = {gatePos.x, gatePos.y + 0.45},
                }
            end,
            condition = story_elapsed_check(3),
        }

        --6. move cursor back -> restart
        steps[#steps + 1] = {
            condition = function()
                return game.simulation.move_cursor{position = cursorStart, speed = 0.12}
            end,
            action = function(event, story)
                story.current_story_started_at = event.tick
                story.init_called_last_on_position = 0
                story_jump_to(story, "start")
            end,
        }

        tip_story_init({steps})
    ]]
}

simulations.iris_gate = {
    init = [[
        require("__core__/lualib/story")

        local surface = game.surfaces[1]
        game.simulation.camera_zoom = 1.25

        local pos = {x = -1.5, y = 1}
        local gatePos = {x = pos.x, y = pos.y - 1.8}
        local combPos = {x = 4, y = 1}
        local playerPos = {x = 5.5, y = 1.2}
        local cursorStart = {x = 6.5, y = 1.2}

        local grassTiles = {}
        for x = -24, 24 do
            for y = -20, 20 do
                grassTiles[#grassTiles + 1] = {position = {x, y}, name = "grass-1"}
            end
        end
        surface.set_tiles(grassTiles)

        local concreteTiles = {}
        for x = -2, 2 do
            for y = -3, 5 do
                concreteTiles[#concreteTiles + 1] = {position = {pos.x + x, pos.y + 0.5 + y}, name = "refined-concrete"}
            end
        end
        for x = -3, 3, 6 do
            for y = -3, 1 do
                concreteTiles[#concreteTiles + 1] = {position = {pos.x + x, pos.y + 0.5 + y}, name = "refined-concrete"}
            end
        end
        for _, x in ipairs({-5, -4, 4, 5}) do
            concreteTiles[#concreteTiles + 1] = {position = {pos.x + x, pos.y - 0.5}, name = "refined-concrete"}
        end
        surface.set_tiles(concreteTiles)

        --s gate + iris entities
        rendering.draw_sprite{
            sprite = "kj_stargate_base_sprite_s_background",
            target = {pos.x, pos.y - 2.5},
            surface = surface,
            render_layer = "object",
        }
        rendering.draw_sprite{
            sprite = "kj_stargate_base_sprite_s",
            target = {pos.x, pos.y - 1.9},
            surface = surface,
            render_layer = "object",
        }
        local chevrons = rendering.draw_animation{
            animation = "kj_stargate_chevrons_s",
            target = {pos.x, pos.y - 0.99},
            surface = surface,
            render_layer = "object",
            animation_speed = 0,
            animation_offset = 0,
        }
        surface.create_entity{
            name = "kj_stargate_ring",
            position = {pos.x, pos.y - 1.85},
            force = "neutral",
        }
        surface.create_entity{
            name = "kj_stargate_lamps",
            position = pos,
            force = "neutral",
        }
        local iris = surface.create_entity{
            name = "kj_stargate_iris",
            position = {pos.x, pos.y - 2},
            force = "player",
        }
        local poleRight = surface.create_entity{
            name = "kj_stargate_pole_visible_right",
            position = {pos.x + 4.7, pos.y - 0.528},
            force = "neutral",
        }
        surface.create_entity{
            name = "kj_stargate_pole_visible_left",
            position = {pos.x - 4.7, pos.y - 0.527},
            force = "neutral",
        }

        --constant combinator at the right pole
        local combinator = surface.create_entity{
            name = "constant-combinator",
            position = combPos,
            force = "player",
        }
        local combWire = combinator.get_wire_connector(defines.wire_connector_id.circuit_red, true)
        local poleWireRed = poleRight.get_wire_connector(defines.wire_connector_id.circuit_red, true)
        if combWire and poleWireRed then
            combWire.connect_to(poleWireRed, false, defines.wire_origin.player)
        end
        local poleWireGreen = poleRight.get_wire_connector(defines.wire_connector_id.circuit_green, true)
        local irisWireGreen = iris.get_wire_connector(defines.wire_connector_id.circuit_green, true)
        if poleWireGreen and irisWireGreen then
            poleWireGreen.connect_to(irisWireGreen, false, defines.wire_origin.script)
        end

        local player = game.simulation.create_test_player{name = "Colonel O'Neill"}
        player.teleport(playerPos, surface)
        player.character.direction = defines.direction.west
        game.simulation.camera_player = player
        game.simulation.camera_position = {0, 1}
        game.simulation.camera_player_cursor_position = cursorStart

        local soundEnt, eventHorizon, eHShort, wooshBckw
        local hitDelay = 1

        local function destroySafe(obj)
            if obj and obj.valid then obj.destroy() end
        end

        local function cleanupEffects()
            destroySafe(soundEnt);     soundEnt = nil
            destroySafe(eventHorizon); eventHorizon = nil
            destroySafe(eHShort);      eHShort = nil
            destroySafe(wooshBckw);    wooshBckw = nil
        end

        local steps = {}

        --1. start: gate is active, iris open
        steps[#steps + 1] = {
            name = "start",
            init = function()
                cleanupEffects()
                iris.power_switch_state = false
                chevrons.animation_offset = 7
                eventHorizon = rendering.draw_animation{
                    animation = "kj_stargate_eventHorizon",
                    target = {gatePos.x, gatePos.y - 0.215},
                    surface = surface,
                    render_layer = "object",
                }
                soundEnt = surface.create_entity{
                    name = "kj_stargate_ambientSound",
                    position = gatePos,
                }
            end,
            condition = story_elapsed_check(1.5),
        }

        --2. close iris and wait until fully shut
        steps[#steps + 1] = {
            init = function()
                iris.power_switch_state = true
            end,
            condition = story_elapsed_check(3.5),
        }

        --3. play 3 iris hit sounds with random delays in between
        for i = 1, 4 do
            steps[#steps + 1] = {
                init = function()
                    surface.play_sound{
                        path = "kj_stargate_iris_hit_" .. math.random(1, 3),
                        position = gatePos,
                        volume_modifier = 1,
                    }
                    hitDelay = 0.6 + math.random()
                end,
                condition = function(event, story)
                    return story_elapsed(story, event, hitDelay)
                end,
            }
        end

        --4. pause, close connection, wait until animations & sound finish
        steps[#steps + 1] = {
            condition = story_elapsed_check(1),
        }
        steps[#steps + 1] = {
            init = function()
                chevrons.animation_offset = 0
                destroySafe(soundEnt);     soundEnt = nil
                destroySafe(eventHorizon); eventHorizon = nil

                surface.play_sound{path = "kj_stargate_close", position = gatePos, volume_modifier = 1}
                eHShort = surface.create_entity{
                    name = "kj_stargate_eventHorizon_short",
                    position = {gatePos.x, gatePos.y + 0.45},
                }
                wooshBckw = surface.create_entity{
                    name = "kj_stargate_eventHorizon_woosh_backward",
                    position = {gatePos.x, gatePos.y + 0.45},
                }
            end,
            condition = story_elapsed_check(3.5),
        }

        --5. open iris, wait 5s -> restart
        steps[#steps + 1] = {
            init = function()
                iris.power_switch_state = false
            end,
            condition = story_elapsed_check(5),
            action = function(event, story)
                story.current_story_started_at = event.tick
                story.init_called_last_on_position = 0
                story_jump_to(story, "start")
            end,
        }

        tip_story_init({steps})
    ]]
}

return simulations

--TODO iris sim broken ingame?