local glib = require("__glib__/glib")
local guis = {}
local handlers = {}
util = require("utils")

--DHD Grid framework
--layout = rows (cells:
--  MACRO = one big cell (flow) (1 cell index)
--  QUAD  = 2x2 single cells (flows in flows)  (4 cell indices) (from left to right, top to bottom)
--  name = cell_<index>
local function grid_cell(index, padding)
    local mods
    if padding then mods = {right_padding = 5} end

    return {
        args = {type = "flow", name = "cell_"..index},
        style_mods = mods,
    }
end

---@return GuiElemDef def
---@return {count: integer, at: integer[][]} info count = number of cells, at[row][col] = cell index
function guis.dhd_frame_grid(layout)
    local index, info, rows = 0, {count = 0, at = {}}, {}

    local function next_cell(padding)
        index = index + 1
        return grid_cell(index, padding)
    end

    for r, row in ipairs(layout) do
        info.at[r] = {}
        local columns = {}

        for c, kind in ipairs(row) do
            info.at[r][c] = index + 1

            if kind == "MACRO" then
                table.insert(columns, next_cell(c < 5))
            elseif kind == "QUAD" then
                local tl, tr, bl, br = next_cell(), next_cell(), next_cell(), next_cell()

                table.insert(columns, {
                    args = {type = "flow", direction = "vertical"},
                    style_mods = {right_padding = 0},
                    children = {
                        {args = {type = "flow", direction = "horizontal"}, children = {tl, tr}},
                        {args = {type = "flow", direction = "horizontal"}, children = {bl, br}},
                    },
                })
            end
        end

        table.insert(rows, {
            args = {type = "flow", direction = "horizontal"},
            style_mods = {bottom_padding = 3},
            children = columns
        })
    end

    info.count = index
    return {args = {type = "flow", name = "glyphs", direction = "vertical"}, children = rows}, info
end

--DHD layout: row 1/5 and 2/4 are identical
local dhd_row_outer  =  {"MACRO", "MACRO", "MACRO", "MACRO", "MACRO"}
local dhd_row_center =  {"MACRO", "QUAD",  "MACRO", "QUAD",  "MACRO"}
local dhd_row_innerBot= {"MACRO", "MACRO", "QUAD",  "MACRO", "MACRO"}
guis.dhd_grid_def, guis.dhd_grid_info = guis.dhd_frame_grid({dhd_row_outer, dhd_row_center, dhd_row_center, dhd_row_innerBot, dhd_row_outer})

function guis.dhd_frame_new(dhdID)
    return {
        args = {type = "frame", name = "dhd", direction = "vertical", tags = {id = dhdID}},
        _closed = handlers.default_close,
        children = {{
            args = {type = "flow", name = "header"},
            ref = false,
            drag_target = "dhd",
            children = {{
                args = {type = "label", caption = {"dhd"}, style = "frame_title", ignored_by_interaction = true},
            }, {
                args = {type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true},
                style_mods = {horizontally_stretchable = true, height = 24},
            }, {
                args = {type = "sprite-button", style = "close_button", sprite = "utility/close"},
                _click = handlers.default_close_button,
            }},
        }, {
            args = {type = "frame", style = "inside_shallow_frame"},
            children = {{
                args = {type = "flow", direction = "vertical"},
                style_mods = {vertical_spacing = 0},
                children = {{
                    args = {type = "frame", style = "filter_frame"},
                    style_mods = {natural_height = 224},
                    children = {guis.dhd_grid_def},
                }},
            }}
        }}
    }
end

function guis.dhd_letter(param, blank) --param = {letter, dhdSurface, dhdID, toggled, bigButton}
    if not blank then
        local style, letter, dhdSurface, dhdID, toggled, bigButton = nil, param[1], param[2], param[3], param[4], param[5]

        if bigButton then
            if bigButton == true then
                style = "big_slot_button"
            elseif bigButton == "wide" then
                style = "frame_button"
            end
        end

        return {
            args = {type = "sprite-button", name = letter, sprite = "kj_sg_glyph_"..letter,
                tags = {surface = dhdSurface, dhdID = dhdID, letter = letter},
                style = style,
            },
            elem_mods = {toggled = toggled or false},
            _click = handlers.dhd_letter_click,
        }
    else
        return {
            args = {type = "sprite-button", sprite = "virtual-signal/signal-black", enabled = false},
            elem_mods = {toggled = false},
        }
    end
end

function guis.gdo_frame()
    return {
        args = {type = "frame", name = "gdo", direction = "vertical"},
        _closed = handlers.default_close,
        children = {
            {
                args = {type = "flow", name = "header"},
                ref = false,
                drag_target = "gdo",
                children = {{
                    args = {type = "label", caption = {"gdo"}, style = "frame_title", ignored_by_interaction = true},
                }, {
                    args = {type = "sprite-button", style = "close_button", sprite = "utility/close"},
                    _click = handlers.default_close_button,
                }},
            },
            {
                args = {type = "frame", style = "inside_shallow_frame"},
                children = {{
                    args = {type = "flow", direction = "vertical"},
                    style_mods = {vertical_spacing = 10},
                    children = {{
                        args = {type = "frame", style = "filter_frame"},
                            style_mods = {natural_height = 50},
                        children = {{
                            args = {type = "scroll-pane", style = "deep_scroll_pane"},
                            style_mods = {horizontally_stretchable = true},
                            children = {{
                                args = {type = "flow", name = "gates", direction = "vertical"},
                                style_mods = {horizontally_stretchable = true},
                            }},
                        }},
                    }},
                }}
            }
        }
    }
end

function guis.gdo_gate(gateLabel, gateID, iris) --gdo_gate
    local state = "on"
    if iris and iris.power_switch_state == true then
        state = "iris"
    end

    return {
        args = {type = "frame", style = "bordered_frame", tags = {irisID = gateID}},
        style_mods = {horizontal_align = "left", horizontally_stretchable = true},
        children = {
            {
                args = {type = "flow", direction = "horizontal"},
                style_mods = {horizontally_stretchable = true},
                children = {{
                        args = {type = "sprite", style = "image", sprite = "kj_sg_gate_"..state},
                        style_mods = {vertical_align = "center", right_padding = 10},
                    }, {
                        args = {type = "label", style = "frame_title",
                        caption = {"", {"gdoGui1"}, gateLabel}},
                        style_mods = {vertical_align = "center"},
                    }, {
                        args = {type = "textfield", name = "code", style = "stretchable_textfield"},
                    }, {
                        args = {type = "sprite-button", style = "item_and_count_select_confirm", sprite = "utility/enter", tooltip = {"gdoGui4"}},
                        _click = handlers.gdo_send_code,
                    }
                }
            }
        },
    }
end

function guis.gdo_iris_frame(irisID) --gdo_iris
    return {
        args = {type = "frame", name = "gdo_iris", direction = "vertical", anchor = {
            gui = defines.relative_gui_type.power_switch_gui,
            position = defines.relative_gui_position.left,
        }, tags = {irisID = irisID}},
        style_mods = {natural_width = 200},
        children = {
            {
                args = {type = "flow", name = "header"}, ref = false,
                children = {{
                        args = {type = "label", caption = {"gdoGuiIris1"}, style = "frame_title", ignored_by_interaction = true},
                    }, {
                        args = {type = "sprite-button", style = "item_and_count_select_confirm", sprite = "utility/add", tooltip = {"gdoGuiIris3"}},
                        _click = handlers.gdo_add_code,
                    }
                },
            },
            {
                args = {type = "frame", style = "inside_shallow_frame"},
                children = {{
                    args = {type = "flow", direction = "vertical"},
                    style_mods = {vertical_spacing = 10},
                    children = {{
                        args = {type = "frame", style = "filter_frame"},
                        style_mods = {horizontally_stretchable = true},
                        children = {{
                            args = {type = "flow", name = "gdos", direction = "vertical", tags = {irisID = irisID}},
                            style_mods = {horizontally_stretchable = true},
                        }},
                    }},
                }}
            }
        }
    }
end

function guis.gdo_code(irisID, code) --ABDEF
    return {
        args = {type = "flow", name = code, direction = "horizontal", tags = {irisID = irisID, code = code}},
        style_mods = {horizontally_stretchable = true},
        children = {{
                args = {type = "textfield", name = "textField", text = code, style = "stretchable_textfield"},
                _text_changed = handlers.gdo_change_code,
            }, {
                args = {type = "sprite-button", style = "close_button", sprite = "utility/close", tooltip = {"gdoGuiIris2"}},
                _click = handlers.gdo_delete_code,
            }
        }
    }
end

function handlers.pin(event)
    local player = game.get_player(event.player_index)
    if event.element.toggled then
        player.opened = nil
    else
        player.opened = event.element.parent.parent
    end
end

function guis.addBk_frame() --addBk
    return {
        args = {type = "frame", name = "addBk", direction = "vertical"},
        _closed = handlers.default_close,
        children = {
            {
                args = {type = "flow", name = "header"},
                ref = false,
                drag_target = "addBk",
                children = {{
                    args = {type = "label", caption = {"addBk"}, style = "frame_title", ignored_by_interaction = true},
                }, {
                    args = {type = "sprite-button", style = "frame_action_button", sprite = "kj_sg_glyph_poo_1", tooltip = {"glyphLib"}},
                    _click = handlers.glyphs,
                }, {
                    args = {type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true},
                    style_mods = {horizontally_stretchable = true, height = 24},
                }, {
                    args = {type = "sprite-button", name = "pin", style = "frame_action_button", sprite = "utility/track_button_white", auto_toggle = true},
                    _click = handlers.pin,
                }, {
                    args = {type = "sprite-button", style = "close_button", sprite = "utility/close"},
                    _click = handlers.default_close_button,
                }},
            },
            {
                args = {type = "frame", style = "inside_shallow_frame"},
                children = {{
                    args = {type = "flow", direction = "horizontal"},
                    --style_mods = {vertical_spacing = 10},
                    children = {{
                            args = {type = "frame", style = "filter_frame", direction = "vertical"},
                            style_mods = {natural_height = 50},
                            children = {
                                {
                                    args = {type = "flow"},
                                    children = {{args = {type = "label", caption = "Intrasolar", style = "frame_title", ignored_by_interaction = true}}},
                                }, {
                                args = {type = "scroll-pane", style = "deep_scroll_pane", horizontal_scroll_policy = "never"},
                                style_mods = {horizontally_stretchable = true},
                                children = {{
                                    args = {type = "flow", name = "gatesIntra", direction = "vertical"},
                                    style_mods = {horizontally_stretchable = true},
                                }},
                            }},
                        }, {
                            args = {type = "frame", style = "filter_frame", direction = "vertical"},
                            style_mods = {natural_height = 50},
                            children = {
                                {
                                    args = {type = "flow"},
                                    children = {{args = {type = "label", caption = "Extrasolar", style = "frame_title", ignored_by_interaction = true}}},
                                }, {
                                args = {type = "scroll-pane", style = "deep_scroll_pane", horizontal_scroll_policy = "never"},
                                style_mods = {horizontally_stretchable = true},
                                children = {{
                                    args = {type = "flow", name = "gatesExtra", direction = "vertical"},
                                    style_mods = {horizontally_stretchable = true},
                                }},
                            }},
                        }
                    },
                }}
            }
        }
    }
end

function guis.addBk_addressEmpty()
    return {
        args = {type = "frame", style = "bordered_frame"},
        style_mods = {horizontal_align = "left"},
        children = {{
            args = {type = "flow", direction = "horizontal"},
            style_mods = {horizontally_stretchable = true, horizontal_align = "center"},
            children = {{args = {type = "label", style = "frame_title", caption = {"addBk_empty"}}}}
        }}
    }
end

function guis.addBk_address(surface, addState) --surface
    local element
    if addState.status == 1 then
        element = {
            args = {type = "label", caption = {"", {"addBk_unknown"}}},
            style_mods = {top_padding = 5},
        }

    elseif addState.status == 2 or addState.status == 3 then
        local address, letters = util.stringToArray(storage.addresses[surface].string), {}

        if addState.status == 2 then
            for _, letter in ipairs(addState.address) do
                table.insert(letters, {args = {type = "label", style = "frame_title", caption = "?"}})
                table.insert(letters, {args = {type = "sprite", style = "image", sprite = "virtual-signal/kj_sg_glyph_"..letter}})
            end

            for _ = 1, 6 - #addState.address, 1 do
                table.insert(letters, {args = {type = "label", style = "frame_title", caption = "?"}})
                table.insert(letters, {args = {type = "sprite", style = "image", sprite = "virtual-signal/signal-question-mark"}})
            end
        end

        if addState.status == 3 then
            for i, letter in ipairs(address) do
                table.insert(letters, {args = {type = "label", style = "frame_title", caption = i}})
                table.insert(letters, {args = {type = "sprite", style = "image", sprite = "virtual-signal/kj_sg_glyph_"..letter}})
            end
        end

        element = {
            args = {type = "flow", direction = "horizontal"},
            style_mods = {horizontally_stretchable = true},
            children = letters
        }
    end

    return {
        args = {type = "frame", name = surface, style = "bordered_frame"},
        style_mods = {horizontal_align = "left", horizontally_stretchable = true},
        children = {
            {
                args = {type = "flow", direction = "horizontal"},
                style_mods = {horizontally_stretchable = true, vertical_align = "center"},
                children = {{
                        args = {type = "sprite", style = "image", sprite = "space-location/"..surface},
                        style_mods = {vertical_align = "center", right_padding = 10},
                    }, {
                        args = {type = "label", style = "frame_title",
                        caption = {"", {"space-location-name."..surface}}},
                        style_mods = {vertical_align = "center", right_padding = 10},
                    }, element
                }
            }
        },
    }
end

function guis.addBk_addressExtra(address)
    local element, letters, attempts = nil, {}, 0
    if address.string then
        attempts = address.attempts
        for i, letter in ipairs(util.stringToArray(address.string)) do
            table.insert(letters, {args = {type = "label", style = "frame_title", caption = i}})
            table.insert(letters, {args = {type = "sprite", style = "image", sprite = "virtual-signal/kj_sg_glyph_"..letter}})
        end
    else
        attempts = #address.attempts
        for _, letter in ipairs(util.stringToArray(address.attempts[1])) do
            table.insert(letters, {args = {type = "label", style = "frame_title", caption = "?"}})
            table.insert(letters, {args = {type = "sprite", style = "image", sprite = "virtual-signal/kj_sg_glyph_"..letter}})
        end
    end

    table.insert(letters, {
        args = {type = "flow", direction = "horizontal"},
        style_mods = {horizontally_stretchable = true, left_padding = 5},
        children = {{
                args = {type = "label", caption = {"", {"addBk_attempts"}, ":"}},
                style_mods = {vertical_align = "center"},
            }, {
                args = {type = "label", caption = attempts},
                style_mods = {vertical_align = "center"},
            }
        }
    })

    element = {
        args = {type = "flow", direction = "horizontal"},
        style_mods = {horizontally_stretchable = true, vertical_align = "center"},
        children = letters
    }

    return {
        args = {type = "frame", name = surface, style = "bordered_frame"},
        style_mods = {horizontal_align = "left", horizontally_stretchable = true},
        children = {
            {
                args = {type = "flow", direction = "horizontal"},
                style_mods = {horizontally_stretchable = true, vertical_align = "center"},
                children = {{
                        args = {type = "sprite", style = "image", sprite = "space-location/"..(address.hostWorld or "solar-system-edge")},
                        style_mods = {vertical_align = "center", right_padding = 10},
                    }, {
                        args = {type = "label", style = "frame_title",
                        caption = address.name or "Saas"}, --TODO mit echtem namen ersetzen
                        style_mods = {vertical_align = "center", right_padding = 10},
                    }, element
                }
            }
        },
    }
end

function guis.glyphLib()
    local buttons = {}
    for _, char in ipairs(chevronChars) do
        table.insert(buttons, {
            args = {type = "sprite-button", name = "kj_sg_glyph_"..char, style = "big_slot_button", sprite = "virtual-signal/kj_sg_glyph_"..char, tooltip = {"glyph_"..char}},
            _click = handlers.glyphFromLib,
        })
    end

    --38 Glyphs in 8 colums and 5 rows -> 2 emtpty slots
    for _ = 1, 2 do
        table.insert(buttons, {args = {type = "sprite-button", style = "big_slot_button", enabled = false}})
    end

    return {
        args = {type = "frame", name = "glyphLib", direction = "vertical"},
        children = {{
                args = {type = "flow"},
                ref = false,
                children = {{
                    args = {type = "label", caption = {"glyphLib"}, style = "frame_title", ignored_by_interaction = true},
                }},
            }, {
                args = {type = "frame", style = "inside_shallow_frame"},
                children = {{
                    args = {type = "table", name = "glyph_table", column_count = 8},
                    children = buttons,
                }},
            }
        }
    }
end

function handlers.glyphs(event)
    local addBk = event.element.parent.parent
    local lib = addBk.glyphLib
    if lib then
        lib.destroy()
    else
        glib.add(addBk, guis.glyphLib())
    end
end

function handlers.default_close(event)
    if not (event.element.children[1].pin and event.element.children[1].pin.toggled) then
        event.element.destroy()
    end
end

function handlers.default_close_button(event)
    event.element.parent.parent.destroy()
end

function handlers.glyphFromLib(event)
    local player = game.players[event.player_index]
    player.cursor_ghost = {
        name = event.element.name,
        quality = "normal"
    }
end

function handlers.gdo_send_code(event)
    local code = event.element.parent.code.text
    if code == "" then return end
    local irisID = event.element.parent.parent.tags.irisID
    local irisedGate = storage.irisedGates[tonumber(irisID)]

    if irisedGate.gdos[code] == true then
        local section = irisedGate.childs.signalSender.get_control_behavior().get_section(1)
        section.set_slot(3, {
            value = {
                type = "entity",
                name = SGNAMES.iris,
                quality = "normal",
                comparator = "=",
            },
            min = -1,
        })
        irisedGate:SetIris(false)
        GUI.GDOTriggered({
            prototype_name = "kj_stargate_gdo",
            player_index = event.player_index,
        }, true)
    end
end

function handlers.gdo_add_code(event)
    local irisID = event.element.parent.parent.tags.irisID
    local code, j = "", 1
    repeat
        for i = 1, 6 do
            local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
            local pos = math.random(1, #chars)
            code = code..chars:sub(pos, pos)
        end
        j = j + 1
    until storage.irisedGates[tonumber(irisID)].gdos[code] == nil or j == 1000

    storage.irisedGates[tonumber(irisID)].gdos[code] = true

    GUI.RefreshAllGDOIris({add = code, player_index = event.player_index})
end

function handlers.gdo_change_code(event)
    local irisID = event.element.parent.tags.irisID
    local oldCode = event.element.parent.name
    local newCode = event.text

    storage.irisedGates[tonumber(irisID)].gdos[oldCode] = nil
    storage.irisedGates[tonumber(irisID)].gdos[newCode] = true

    GUI.RefreshAllGDOIris({change = {oldCode, newCode}, player_index = event.player_index})
end

function handlers.gdo_delete_code(event)
    local irisID = event.element.parent.tags.irisID
    local code = event.element.parent.name
    storage.irisedGates[tonumber(irisID)].gdos[code] = nil

    GUI.RefreshAllGDOIris({delete = code, player_index = event.player_index})
end

function handlers.dhd_letter_click(event)
    local element = event.element
    local dhdSurface, dhdID, char = element.tags.surface, element.tags.dhdID, element.tags.letter
    local dhd = util.findIDInGlobal("dhd", dhdSurface, dhdID)
    if not dhd then return end

    local gate = dhd.stargate
    if char == "connect" then
        if not gate.active then
            util.playSoundOnSurface(gate.entity.surface, gate.pos, "kj_stargate_dhdc")
            dhd:Connect(dhdSurface, game.players[event.player_index])
        else
            if gate.travelDirection == "sender" then
                dhd:Disconnect()
            end
        end
    elseif not gate.active and not gate.safeToTravel then
        if not element.toggled then --clicked letter button
            if #dhd.address < 7 then
                element.toggled = not element.toggled
                util.playSoundOnSurface(dhd.entity.surface, gate.pos, util.randomSound("kj_stargate_dhd", 7))
                dhd.glyphs[(#dhd.address or 0) + 1].animation_offset = charLookup[char]
                dhd.addressLetters[char] = true
                table.insert(dhd.address, char)
                gate.chevrons.animation_offset = gate.chevrons.animation_offset + 1
            end
        else --unclicked letter button
            local index = util.deleteFromITable(dhd.address, char)
            if dhd.glyphs[index] == nil then
                dhd:CloseGUIs()
                return
            end
            dhd.glyphs[index].destroy() --prüfen ob existiert, und wenn nicht GUI schließen
            element.toggled = not element.toggled
            util.playSoundOnSurface(gate.entity.surface, gate.pos, util.randomSound("kj_stargate_dhd", 7))
            dhd.addressLetters[char] = nil
            table.remove(dhd.glyphs, index)
            table.insert(dhd.glyphs, rendering.draw_animation{
                animation = "kj_stargate_dhd_"..dhd.entity.direction,
                animation_speed = 0,
                target = dhd.pos,
                surface = dhd.entity.surface,
                render_layer = "object",
            })
            gate.chevrons.animation_offset = math.max(gate.chevrons.animation_offset - 1, 0)
        end
        dhd:TrackIdling()
    end

    GUI.RefreshDHDs(event.player_index, dhd)
end

glib.register_handlers(handlers)

return guis