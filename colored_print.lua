-- colored_print.lua - one look for every plugin's messages, by purpose (2026-12-04). Every line starts with the plugin's tag: "[myplugin] ...".
-- Shared by our plugins: dofile(GetPluginInfo(GetPluginID(), 20) .. "colored_print.lua"). Pick the function by what the line is FOR:
--   print_action    the plugin did something (sent a command, started a walk or a fix)     cyan text
--   print_setting   a flag or variable was set or cleared: "[tag] name: value"             the value in white on blue (on) / white on red (off)
--   print_status    a status or summary you asked for (a setting's value, a list)          black on cyan, padded to a block
--   print_warning   needs your attention (refused, stuck, missing)                         red on yellow
--   print_debug_line  troubleshooting detail                                               gray
--   print_choices   the answers to a question just printed: one line of clickable [links]   yellow links
-- (Replaces print_set_flag / print_clear_flag / print_post / print_info / print_blue_on_yellow / print_primary ... and the old print_warning.)

local STATUS_WIDTH = 50    -- status lines are padded to at least this width, so a few in a row form one block

function print_action(tag, message)
    ColourNote("cyan", "", "[" .. tostring(tag) .. "] " .. tostring(message))
end

-- on: true = set / switched on (blue), false = cleared / switched off (red)
function print_setting(tag, name, value, on)
    ColourNote("silver", "", "[" .. tostring(tag) .. "] " .. tostring(name) .. ": ",
               "white", on and "blue" or "red", " " .. tostring(value) .. " ")
end

function print_status(tag, message)
    ColourNote("black", "cyan", string.format("%-" .. STATUS_WIDTH .. "s", "[" .. tostring(tag) .. "] " .. tostring(message)))
end

function print_warning(tag, message)
    ColourNote("red", "yellow", "[" .. tostring(tag) .. "] " .. tostring(message))
end

-- colour: another text colour when the line reports a failure (e.g. "orange")
function print_debug_line(tag, message, colour)
    ColourNote(colour or "gray", "", "[" .. tostring(tag) .. "] " .. tostring(message))
end

-- the answers to the question on the line before, as clickable links (2026-12-06):
--   print_choices({ { "myplugin stop", "stop", "stop the run" }, { "myplugin pause", "pause" } })   -- { command, label, hover }; label and hover optional
function print_choices(list)
    ColourTell("silver", "", "  ")
    for _, c in ipairs(list) do
        Hyperlink(c[1], "[" .. (c[2] or c[1]) .. "]", c[3] or c[1], "yellow", "", false)
        ColourTell("silver", "", " ")
    end
    ColourNote("silver", "", "")
end
