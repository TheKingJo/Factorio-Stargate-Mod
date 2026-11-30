local simulations = {}

simulations.tipsAndTricks = {
    init = [[
        player = game.simulation.create_test_player{name = "big k"}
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
        game.simulation.camera_position = {0, -3.5}
        game.simulation.camera_zoom = 1.3
        surface = game.surfaces[1]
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

        step_1 = function()
            iris.power_switch_state = true
            local count = 5*60
            script.on_nth_tick(1, function()
                if count > 0 then count = count - 1 return end
                step_2()
            end)
        end

        step_2 = function()
            iris.power_switch_state = false
            local count = 5*60
            script.on_nth_tick(1, function()
                if count > 0 then count = count - 1 return end
                start()
            end)
        end


        reset = function()
            local count = 120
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

simulations.observatory = {
    init = [[
        require("__core__/lualib/story")
        game.simulation.camera_position = {0, 0}
        game.simulation.camera_zoom = 2
        surface = game.surfaces[1]

        player = game.simulation.create_test_player{name = "Colonel O'Neill"}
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
        observatory = surface.create_entity{
            name = "kj_dhd",
            force = "neutral",
            position = {0.5, 2.5},
        }
        observatory = surface.create_entity{
            name = "kj_observatory",
            force = "neutral",
            position = {5, -1},
        }
        local story_table = {
            {
                {
                    name = "start",
                    condition = function() return game.simulation.move_cursor({position = observatory.position, speed = 0.08}) end
                },
                {
                    condition = story_elapsed_check(3),
                },
                {
                    condition = function() return game.simulation.move_cursor({position = player.position, speed = 0.5}) end
                },
                {
                    condition = story_elapsed_check(1),
                    action = function()
                        player.opened = nil
                        story_jump_to(storage.story, "start")
                    end
                }
            }
        }
        tip_story_init(story_table)
    ]]
}

simulations.sky = {
    init = [[
        --require("__core__/lualib/story")
        starPositions = {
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
            edges = {
                {1, 2},
                {3, 1},
                {4, 3},
                {2, 4},
                {1, 5},
                {5, 6},
                {2, 7},
                {7, 8}
            }
        }

        function rndFloat(min, max)
            return min + math.random() * (max - min)
        end

        game.simulation.camera_position = {0, 0}
        game.simulation.camera_zoom = 1
        surface = game.surfaces[1]

        --player = game.simulation.create_test_player{name = "Colonel O'Neill"}
        --player.teleport({2, 0})
        --game.simulation.camera_player_cursor_position = player.position
        --game.simulation.camera_player = player
        
        surface = game.create_surface("kj_sg_sky", {
            autoplace_settings = {
                entity = {treat_missing_as_default = false, settings = {}},
                decorative = {treat_missing_as_default = false, settings = {}},
            },
            default_enable_all_autoplace_controls = false,
            no_enemies_mode = true,
            peaceful_mode = true,
        })
        --surface.generate_with_lab_tiles = true
        surface.freeze_daytime = true
        surface.daytime = 0
        surface.show_clouds = false
        surface.request_to_generate_chunks({0,0}, 1)

        local tiles = {}
        for x = -32, 32 do
            for y = -32, 32 do
                table.insert(tiles, {name = "kj_sg_sky_tile", position = {x, y}})
            end
        end
        surface.set_tiles(tiles, false)

        for nodeIdx, pos in pairs(starPositions.points) do
            local star = surface.create_entity{name = "kj_sg_sky_star", position = {20*pos.x, -20*pos.y}, force = "neutral"}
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
        end
    ]]
}

simulations.gate = {
    init = [[
    ]]
}

simulations.s_gate = {
    init = [[
    ]]
}

simulations.iris_gate = {
    init = [[
    ]]
}

return simulations

--TODO iris sim geht nicht mehr ingame?