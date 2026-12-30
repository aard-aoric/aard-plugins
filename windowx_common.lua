-- windowx_common.lua: the window handling TextWindowX shares with any other window plugin built on this file (themed
-- frame, title bar buttons, mouse lock, saved settings, size/position, the player commands that are the same for all).
--
-- Each plugin loads its own copy into its own Lua state, after themed_miniwindows, ppi, json and colored_print.lua:
--   local wx = dofile(GetPluginInfo(GetPluginID(), 20) .. "windowx_common.lua")
--   wx.setup{ tag = "twin", prefix = "twx_", defaults = {...}, user_keys = {...}, rebuild = function(name, o) ... end }
-- tag = the plugin's command word (messages "[twin] ..."), prefix = start of its miniwindow ids (and of their saved
-- variables: never change it, or players lose their saved windows), defaults/user_keys = the plugin's own on top of the
-- common ones below, rebuild(name, o) = build the open window again with these options (Configure, twin set).
-- The window object of a plugin is a ThemedBasicWindow (or ThemedTextWindow); wx.windows[name] holds it.

local wx = {
   windows = {},     -- name -> window object (a deleted window is an emptied table: no id)
   last_opts = {},   -- name -> options of its last build
   RESIZED = 7201,   -- broadcast with the window's name when a resize ends (mouse release, twin size, panel fit)
}

-- what every window has; a plugin adds its own in setup()
wx.DEFAULTS = {
   title_align = "center",
   closeable = true,
   resizeable = true,
   transparent = false,
   remember_position = true,
   bring_to_front = true,
   close_char = "x",
   bold_title = true,
   lock = "off",
}

-- options the player may override with '<tag> set' / Configure(); a table kind lists the allowed words
wx.USER_KEYS = {
   font = "string", size = "number", padding = "number", transparent = "boolean", remember_position = "boolean",
   close_char = "string", bold_title = "boolean", help = "string", help_label = "string", lock = { "off", "on", "layout" },
}

-- The click a tap on a link plays (on a phone: the tap arrived). With the sound plugin that has an 'sfx' command (its
-- on/off and volume apply): 'sfx click'. Without it: sounds/twin_click.wav (our own click, named so it is not taken for some
-- other click.wav), written there from CLICK_WAV (30 ms, 2.7 KB) the first time it is missing; never overwritten, so a player
-- may put another sound in its place.
local SFX_ID = "3fd67eb8ffa64a54c5248f60"
local CLICK_WAV = table.concat({   -- base64, in short lines so the file reads on a narrow screen
   "UklGRpwKAABXQVZFZm10IBAAAAABAAEARKwAAIhYAQACABAATElTVBoAAABJTkZPSVNGVA0AAABMYXZmNjMuMS4xMDIAAGRh",
   "dGFWCgAA1PVrAwwvaRMLJlYR8vYxCJ3wFQWI8cvpVuo97OzCf8ch5IUE7wn6EX0uKAmAIfQHdALoBJgOrB0i/+f7fOuD1ZrW",
   "yM403efx5Av8CjUIYg3zCUcKlx01IckWjhYSBo37C+k/2MLo/t9l8d4AMvnh/1f3qgW5DrkVFiQcHmwfDhFdALHvzewl7drq",
   "+PMK8MD5kPeI+9r8+P6lDMMblxo9HtkRGgTg9kD2C+0A8BX0WPk179Xuqu1v83f7ighZEBUaLBsHGhYRSQEe+0n5t/m/+yL6",
   "jfJc6sfoTOmV8Y//dQrJEv4WGBXbC28KBQamBccFGANN/7P2tvCO5xvmZOuf9FwAEQhXDNoM2QkKCOoFWwoxC10JwwVS/tr0",
   "CuzE6j7tR/Lh+gYBKQWXBmoFhQZXBnkJZA9xD3gLPAWX+ifzK+/F7mPyS/ed/Pf+qQDr/1IBwAPFCBAPHhJtEJQKPQLs+aTz",
   "kvIo9AD3vPkK+3P6gPoZ/Gf/OAa0DOUQdRBrDNUF4v7j+VL4Fvls+rD67/kU+N/1I/cn+08BMQgoDawONQ08CHQDuv+Q/Yv9",
   "O/4//WX6+vZH9HH0Q/dy/IMDFgmVC+4KVwjSBG4CLwI8Ah8CzAAq/fb4GvVD8+n0WfkH/z8EEAeaBzoG8ATzA28EeAXfBScE",
   "swCo+x33i/S29Nj3I/wyAAgDmwNNA/oCeQMKBQwHEgghB68DB/8x+gX3b/YC+PX63v2s/xEA9v8wAJQBJwTzBtcIqwhCBhIC",
   "q/1h+vL4lvlM+938fv1W/QD9Sv0J/wYCjAUtCOgISwcrBHcAdf0W/BP8sfxH/fD8/PsY+xf7mPyl/0sDUwa9BywHEAVGAhIA",
   "4/6t/uL+rP6X/df7UPq9+dX6af3cAPQD0gXwBbsEBwOqAQ4BEQEkAZ0AD//T/KD6dPnp+eb7yP6jAXwDDASGA7ECHQI7ArcC",
   "AwN+At4AYv7e+zj6/vlA+2/9sP9HAegBzAGMAasBZwJuAycE6gN+AiEAlf2l++76hvv3/IP+oP8GAP3/BgCTAMcBSQN2BKkE",
   "qQOnAU3/Xv1n/H38RP0n/q7+r/54/oL+Of+nAHMC+wOjBCAEoQKyAAP/C/7h/TL+hf58/g3+gf1Z/fP9X/8/AfoC9gPrA/UC",
   "jwFHAIT/Uf9n/1//7P4V/jD9ufwQ/UP+AQC4Ad8CKwOuAs8BAQGUAIsAnQBuAMH/pv51/a38rfyK/fv+ggCiARkC8gGCAScB",
   "HQFZAZEBawG1AIH/J/4j/dL8Tf1c/pL/gwD2APoA1ADUACMBqQEcAiMCjAFoAA7/7f1i/Yn9NP4K/7H//v8CAPz/MgC+AIUB",
   "NQJ3AhgCJwHv/9f+Mv4d/nX+7/5F/1b/O/8y/3b/IAALAekBZAJHApoBngCt/xD/4f4B/zP/Pf8N/8P+m/7Q/nT/ZgBaAf0B",
   "GgK1AQEBSwDR/6b/rf+x/4X/H/+k/lD+Yf7m/sP/sQBjAagBfgEQAZ0AVgBGAFEARQD8/3P/0f5W/jn+kf5E/xQAvAARAQ8B",
   "2QCiAJIAqgDNAMkAfgDq/zX/nP5X/n/+/f6g/yoAeACFAHMAawCJAMsADwEkAeoAYQCu/wv/rP6p/vX+ZP/F//n/AgD9/w8A",
   "TQCwABQBSAEtAb8AIACF/x3/AP8j/2P/lv+o/53/k/+q//b/awDmADYBPAHyAHUA8f+S/2z/df+P/5z/iv9k/0j/Vf+d/xQA",
   "lwD6ABwB9gCfAD0A9P/T/9P/2P/J/5r/Wv8m/x//Vv/B/z8ApwDaANEAngBfADMAJQApACgACwDL/3f/Lv8Q/zD/hP/w/1AA",
   "iACRAHkAWwBMAFQAZwBtAE8ACgCu/1f/Jv8s/2b/uf8HADgARgA/ADcAQgBgAIYAmQCGAEgA7f+T/1f/Sf9o/6D/1v/4/wEA",
   "//8EAB4ATgCEAKgApQB1ACcA0v+U/3v/hv+l/8P/0f/P/8f/zv/u/ygAaQCaAKgAiwBPAAgA0f+1/7T/wv/L/8b/tP+i/6L/",
   "wP/5/z4AeACTAIgAYAAsAAEA6//o/+v/5//S/7L/k/+J/53/z/8RAEwAbgBxAFoAOgAfABQAFAAWAAsA7v/E/5r/hP+M/7L/",
   "6f8fAEIATQBDADMAKAAqADQAOQAvABAA4f+y/5L/jv+m/9D/+v8YACQAIgAdACAALgBBAE8ASwAvAAMA0v+t/6D/q//G/+T/",
   "+f8AAAAAAAALACIAPgBUAFkARQAfAPP/zv+8/73/zP/d/+f/5//j/+T/8f8MAC4ATABYAE4AMgANAO3/2//Y/97/5P/j/9v/",
   "0f/O/9n/9P8YADgASwBKADgAHgAFAPf/8//1//T/7P/c/8v/wv/I/9//AAAhADYAPAAzACIAEwALAAoADAAIAPv/5v/Q/8H/",
   "wf/R/+3/CgAfACgAJQAdABYAFQAaAB4AGwANAPf/3f/K/8T/zf/h//j/CgASABMAEAAQABYAIAAoACkAHQAIAO7/2f/O/9H/",
   "3v/u//r/AAAAAAAABAAOAB0AKgAvACgAFgD//+r/3v/c/+P/7P/y//P/8f/x//b/AgAUACQALQArAB4ADAD6/+7/6//t//H/",
   "8v/u/+j/5v/p//b/CAAaACYAKAAgABMABgD9//n/+v/6//f/7//m/+D/4f/r//v/DQAaAB8AHAAUAAwABgAFAAYABQAAAPb/",
   "6v/g/97/5f/y/wEADgAUABQAEAAMAAsADQAPAA8ACQD+//H/5v/h/+P/7f/5/wMACQAKAAkACAAKAA8AFAAWABEABwD6/+7/",
   "5//n/+z/9P/8////AAAAAAEABgANABQAGAAWAA4AAgD3/+//7f/w//T/+P/5//n/+P/6////CAARABcAFwASAAkA///4//X/",
   "9v/4//n/9//0//L/8//5/wEACwATABUAEgAMAAUA///9//3//f/8//j/9P/w/+//8//7/wUADAAQABAADAAHAAQAAwADAAMA",
   "AQD8//b/8P/u//H/9////wYACgALAAkABwAGAAYACAAIAAYAAQD6//P/8P/w//X/+/8AAAQABQAFAAQABQAHAAoACwAKAAUA",
   "///4//P/8v/1//n//f///wAAAAAAAAIABgAKAAwADAAJAAMA/f/4//b/9//5//z//f/8//z//P///wMACAALAAwACgAGAAEA",
   "/P/6//r/+//8//z/+v/5//n/+/8AAAUACQALAAoABwADAAAA/v/+//7//v/9//r/+P/3//n//P8BAAYACAAIAAcABAACAAEA",
   "AgACAAEA///8//j/9//3//r//v8CAAUABgAFAAQAAwADAAQABAAEAAEA/v/6//j/+P/5//z/AAACAAMAAwACAAIAAwAFAAYA",
   "BgAEAAAA/f/6//n/+v/8//7///8AAAAAAAABAAMABQAGAAcABQACAP///P/7//v//P/9//7//v/+//7///8BAAMABgAHAAYA",
   "BAABAP///f/9//3//v/+//3//P/8//3///8CAAQABgAGAAQAAgAAAP///////////v/9//z/+//8//7/",
})

function wx.click()
   if IsPluginInstalled(SFX_ID) and GetPluginInfo(SFX_ID, 17) then Execute("sfx click") return end
   local path = GetInfo(74) .. "twin_click.wav"
   local f = io.open(path, "rb")
   if f then
      f:close()
   else
      f = io.open(path, "wb")
      if not f then return end   -- no sounds folder to write to: no click
      f:write(utils.base64decode(CLICK_WAV))
      f:close()
   end
   PlaySound(0, path, false, 0, 0)
end

local function merge(...)
   local out = {}
   for _, t in ipairs({...}) do
      for k, v in pairs(t or {}) do out[k] = v end
   end
   return out
end
wx.merge = merge

function wx.setup(cfg)
   wx.tag, wx.prefix, wx.rebuild = cfg.tag, cfg.prefix, cfg.rebuild
   wx.DEFAULTS = merge(wx.DEFAULTS, cfg.defaults)
   wx.USER_KEYS = merge(wx.USER_KEYS, cfg.user_keys)
end

-- ---------------------------------------------------------------- mouse lock
-- 'aard layout lock' (the Aardwolf_Main_Layout plugin) stops the mouse from dragging or resizing every
-- miniwindow: movewindow.lua reads the switch on mouse-down and themed_miniwindows.lua on every resize
-- step. Both libraries run inside this plugin's own Lua state, so this plugin's windows can answer for
-- themselves: each window's 'lock' setting decides (off = the mouse always works, on = never,
-- layout = follow the switch like the other plugins' windows).
local LAYOUT_PLUGIN = "c293f9e7f04dde889f65cb90"

local function mouse_locked(w)
   local o = (w and w.wx_name and wx.last_opts[w.wx_name]) or wx.DEFAULTS
   local mode = tostring(o.lock or "off"):lower()
   if mode == "on" then return true end
   if mode == "layout" then return GetPluginVariable(LAYOUT_PLUGIN, "lock_down_miniwindows") == "1" end
   return false
end

-- Drag: movewindow's mouse-down handler reads the switch, then calls this preprocess hook, then obeys drag_locked.
-- Give it to the window: window_options = { preprocess = { mousedown = wx.drag_mousedown } }
function wx.drag_mousedown(flags, hotspot_id, win_id)
   local w = ThemedWindowClass.window_map[win_id]
   if w and w.windowinfo then w.windowinfo.drag_locked = mouse_locked(w) end
   return ThemedWindowClass.LeftButtonOnlyCallback(flags, hotspot_id, win_id)
end

-- Resize: the library's move callback asks the layout plugin for the switch itself, so while one of our
-- windows is being resized the question is answered from the window's setting instead.
local resize_lock_answer   -- "0" or "1" during a resize step of one of our windows, else nil
local real_GetPluginVariable = GetPluginVariable
function GetPluginVariable(plugin_id, var)
   if resize_lock_answer and plugin_id == LAYOUT_PLUGIN and var == "lock_down_miniwindows" then
      return resize_lock_answer
   end
   return real_GetPluginVariable(plugin_id, var)
end

-- when the mouse lets go after a resize, tell the plugins (7201, window name): a plugin can lay its window out again
local lib_resize_release = ThemedWindowClass.ResizeReleaseCallback
function ThemedWindowClass.ResizeReleaseCallback(flags, hotspot_id)
   lib_resize_release(flags, hotspot_id)
   local w = ThemedWindowClass.hotspot_map[hotspot_id]
   if w and w.wx_name and bit.band(flags, miniwin.hotspot_got_lh_mouse) ~= 0 then BroadcastPlugin(wx.RESIZED, w.wx_name) end
end

local lib_resize_move = ThemedWindowClass.ResizeMoveCallback
function ThemedWindowClass.ResizeMoveCallback(flags, hotspot_id)
   resize_lock_answer = mouse_locked(ThemedWindowClass.hotspot_map[hotspot_id]) and "1" or "0"
   local ok, err = pcall(lib_resize_move, flags, hotspot_id)
   resize_lock_answer = nil
   if not ok then error(err, 0) end
end

-- ---------------------------------------------------------------- saved settings

function wx.win_id(name)
   return wx.prefix .. tostring(name):gsub("[^%w_]", "_")
end

function wx.is_open(name)
   local w = wx.windows[name]
   return w ~= nil and w.id ~= nil
end

function wx.load_saved(name)
   local s = GetVariable("cfg_" .. wx.win_id(name))
   if s and s ~= "" then
      local ok, t = pcall(json.decode, s)
      if ok and type(t) == "table" then return t end
   end
   return {}
end

function wx.save_saved(name, t)
   SetVariable("cfg_" .. wx.win_id(name), json.encode(t))
   SaveState()
end

-- defaults < caller spec < saved player settings
function wx.resolve_opts(name, spec)
   local o = merge(wx.DEFAULTS, spec, wx.load_saved(name))
   o.lines, o.elements = nil, nil
   return o
end

-- the options are the same as the open window's (only the contents change)
function wx.same_opts(a, b)
   if not (a and b) then return false end
   for k, v in pairs(a) do if type(v) ~= "table" and b[k] ~= v then return false end end
   for k, v in pairs(b) do if type(v) ~= "table" and a[k] ~= v then return false end end
   return true
end

-- Lua code for a link or button: what it runs when clicked (a url is opened by the caller)
function wx.link_code(spec)
   if spec.url then
      return spec.url
   elseif spec.lua then
      return spec.lua
   elseif spec.call then
      return string.format("CallPlugin(%q, %q, %q)",
         tostring(spec.call.plugin), tostring(spec.call.func), tostring(spec.call.arg or ""))
   elseif spec.send then
      return string.format("Send(%q)", tostring(spec.send))
   elseif spec.command then
      return string.format("Execute(%q)", tostring(spec.command))
   end
end

-- ---------------------------------------------------------------- building a window

-- ThemedBasicWindow reads its saved size from these; make sure they exist
function wx.ensure_size_vars(id, o, width, height)
   if o.resizeable and not GetVariable("themed_miniwindow_width" .. id) then
      SetVariable("themed_miniwindow_width" .. id, o.width or width)
      SetVariable("themed_miniwindow_height" .. id, o.height or height)
   end
end

-- a window opened for the first time (or not remembering its place): where the caller asked, else the middle of the screen
function wx.first_place(w, o, id)
   local left = o.left or math.floor((GetInfo(281) - w.width) / 2)
   local top = o.top or math.floor((GetInfo(280) - w.height) / 2)
   WindowPosition(w.id, left, top, 12, 18)
   SetVariable("placed_" .. id, "1")
end

-- Title bar: our close character, the "?" (or menu) button, a bold title. Call once after creating the window.
function wx.dress(w, name, o)
   w.wx_name = name
   wx.windows[name] = w
   wx.last_opts[name] = o
   -- The theme library hardcodes "!" on the close button; show our own character instead
   -- (only for this window, so the shared library is left untouched).
   local redress = false
   local close_char = tostring(o.close_char or "x")
   -- A "?" button at the right end of the title bar runs the window's help command: what the plugin asked for
   -- (spec help = "mywin help"), or '<tag> help' when it gave none. '<tag> set <name> help off' hides the button.
   local help_cmd = (o.help and o.help ~= "") and tostring(o.help) or (wx.tag .. " help")
   -- help_label = the button's character (e.g. "*" for a menu)
   local help_label = (o.help_label and o.help_label ~= "") and tostring(o.help_label) or "?"
   local function help_click(flags, hotspot_id)
      if bit.band(flags, miniwin.hotspot_got_lh_mouse) == 0 then return end   -- left button only
      -- help_menu = {{label, command, checked}, ...} makes the button a menu (e.g. settings, themes, help).
      -- o is last_opts[name]: Show() keeps its help_menu current, so a checked item shows its new state
      local menu = o.help_menu
      if type(menu) == "table" and #menu > 0 then
         local pick = wx.pick_menu(w.id, menu)
         if pick and pick.command then Execute(pick.command) end
         return
      end
      Execute(help_cmd)
   end
   if o.closeable then
      w.add_3d_text_button = function(self, btn_id, left, top, text, ...)
         local is_close = (text == "!")
         if is_close and close_char ~= "!" and close_char ~= "" then text = close_char end
         local right, bottom = ThemedWindowClass.add_3d_text_button(self, btn_id, left, top, text, ...)
         if is_close and help_cmd:lower() ~= "off" then
            local font, pad = self.title_font, Theme.TITLE_PADDING
            local button_width = WindowTextWidth(self.id, font, help_label) + (2 * pad) + 4
            local tip = (type(o.help_menu) == "table" and #o.help_menu > 0) and "Menu"
               or ((help_label == "?" and "Help (" or "(") .. help_cmd .. ")")
            ThemedWindowClass.add_3d_text_button(self, self.id .. "_help", WindowInfo(self.id, 3) - button_width - 1, -1, help_label, false,
               tip, ThemedWindowClass.LeftButtonOnlyCallback, help_click, font, pad, pad)
         end
         return right, bottom
      end
      redress = true
   end
   -- The title text and the close button both use the title font: make it bold.
   if o.bold_title then
      WindowFont(w.id, w.title_font, w.title_font_name, w.title_font_size, true, false, false, false, 0)
      redress = true
   end
   if redress then w:dress_window() end
end

-- Right-click menu: the plugin's own items ({label, function}, ...), then Change Font... and Remember Position.
-- The calling plugin's spec.menu = {{label =, command =, checked =}, ...} (as help_menu) goes on top: read from last_opts at
-- every right-click, so a checked item shows its state after the next Show().
function wx.add_menu(name, w, o, items)
   local base = w.get_menu_items
   w.get_menu_items = function(self)
      local text, handlers = base(self)
      local menu = (wx.last_opts[name] or {}).menu
      if type(menu) ~= "table" or #menu == 0 then return text, handlers end
      local labels, picks = wx.menu_items(menu)
      local all = {}
      for _, m in ipairs(picks) do all[#all + 1] = function() if m.command then Execute(m.command) end end end
      for _, h in ipairs(handlers) do all[#all + 1] = h end
      return table.concat(labels, "|") .. "|-|" .. text:gsub("^!", ""), all
   end
   table.insert(w.menu_table, "-")
   for _, item in ipairs(items or {}) do
      table.insert(w.menu_table, item[1])
      table.insert(w.menu_handlers, item[2])
   end
   table.insert(w.menu_table, "Change Font...")
   table.insert(w.menu_table, (o.remember_position and "+" or "") .. "Remember Position")
   -- this window's font, saved like '<tag> set <name> font/size';
   -- then 7201 as after a resize, so a plugin that lays out to the width does it again in the new font
   table.insert(w.menu_handlers, function()
      local picked = utils.fontpicker(o.font or GetAlphaOption("output_font_name"), o.size or GetOption("output_font_height"))
      if not picked then return end
      wx.Configure(name, {font = picked.name, size = picked.size})
      BroadcastPlugin(wx.RESIZED, name)
   end)
   table.insert(w.menu_handlers, function()
      local saved = wx.load_saved(name)
      local now = saved.remember_position
      if now == nil then now = o.remember_position end
      saved.remember_position = not now
      wx.save_saved(name, saved)
      o.remember_position = saved.remember_position
      w.menu_table[#w.menu_table] = (o.remember_position and "+" or "") .. "Remember Position"
   end)
end

-- ---------------------------------------------------------------- the main window's drag strip
-- The Aardwolf_Main_Layout plugin keeps a transparent strip, 15 pixels high, along the top edge of the main text area (you drag
-- the main output by it). Every time the main window is redrawn (at start-up, when it is resized...) the strip is created again
-- and lands in front of every miniwindow. A window whose title bar lies on that edge (the snap puts it exactly there) then loses
-- its mouse to the strip: no drag, no close, no "?" - and with 'aard layout lock' on, the strip itself does nothing. So a window
-- of ours whose title bar the strip covers is brought to the front again.
local LAYOUT_STRIP = "      " .. LAYOUT_PLUGIN .. "txtdragger"

function wx_raise_over_strip()
   if not WindowInfo(LAYOUT_STRIP, 5) then return end   -- no strip on screen
   local sl, st, sr, sb = WindowInfo(LAYOUT_STRIP, 10), WindowInfo(LAYOUT_STRIP, 11), WindowInfo(LAYOUT_STRIP, 12), WindowInfo(LAYOUT_STRIP, 13)
   local sz = WindowInfo(LAYOUT_STRIP, 22)
   if not (sl and st and sr and sb and sz) then return end
   for name, w in pairs(wx.windows) do
      if wx.is_open(name) and WindowInfo(w.id, 5) then
         local l, t, r = WindowInfo(w.id, 10), WindowInfo(w.id, 11), WindowInfo(w.id, 12)
         local z = WindowInfo(w.id, 22)
         if l and t and r and z and z < sz and l < sr and r > sl and t < sb and t + (w.bodytop or 20) > st then
            w:bring_to_front()
         end
      end
   end
end

-- call from OnPluginInstall
function wx.install()
   AddTimer("wx_strip_timer", 0, 0, 2, "", timer_flag.Enabled + timer_flag.ActiveWhenClosed + timer_flag.Replace + timer_flag.Temporary,
      "wx_raise_over_strip")
end

-- ---------------------------------------------------------------- public API (every plugin on this file exposes these)

function wx.Close(name)
   if wx.is_open(name) then
      wx.windows[name]:delete()
   end
   wx.windows[name] = nil
   return true
end

function wx.Exists(name)
   return wx.is_open(name)
end

function wx.Configure(name, opts)
   local saved = wx.load_saved(name)
   for k, v in pairs(opts or {}) do
      if wx.USER_KEYS[k] then saved[k] = v end
   end
   wx.save_saved(name, saved)
   -- apply immediately to an open window
   if wx.is_open(name) then
      wx.rebuild(name, wx.resolve_opts(name, wx.last_opts[name]))
   end
   return true
end

function wx.List()
   local names = {}
   for name in pairs(wx.windows) do
      if wx.is_open(name) then table.insert(names, name) end
   end
   table.sort(names)
   return names
end

-- Only the title bar is redrawn (the close/help buttons with it); the contents stay.
-- The new title is also used when the window is built again (Configure, '<tag> set').
function wx.SetTitle(name, title)
   title = tostring(title or "")
   if wx.last_opts[name] then wx.last_opts[name].title = title end
   if not wx.is_open(name) then return false, "closed" end
   local w = wx.windows[name]
   w.raw_title = title
   w:dress_window(title)
   BufferedRepaint()
   return true
end

-- WindowMenu's items for menu = {{label, checked, sub = {...}}, ...} (a label "-" is a line): the item strings, and the
-- menu entries in the order WindowMenu numbers them. No disabled items: MUSHclient and Murmur number those differently.
function wx.menu_items(menu)
   local items, picks = {}, {}
   local function add(list)
      for _, m in ipairs(list) do
         local label = tostring(m.label or ""):gsub("[|<>!^+~]", "")   -- characters WindowMenu reads as markers
         if m.label == "-" then
            items[#items + 1] = "-"
         elseif type(m.sub) == "table" then
            items[#items + 1] = ">" .. label
            add(m.sub)
            items[#items + 1] = "<"
         else
            items[#items + 1] = (m.checked and "+" or "") .. label
            picks[#picks + 1] = m
         end
      end
   end
   add(menu)
   return items, picks
end

-- A popup menu where the mouse last clicked in the window (menu as in wx.menu_items). Returns the item picked (nil when none).
function wx.pick_menu(win_id, menu)
   local items, picks = wx.menu_items(menu)
   return picks[tonumber(WindowMenu(win_id, WindowInfo(win_id, 14), WindowInfo(win_id, 15), "!" .. table.concat(items, "|")))]
end

-- Wrap so a bad call from another plugin reports a message instead of a PPI error.
local function safe(fn)
   return function(...)
      local ok, a, b = pcall(fn, ...)
      if not ok then
         print_warning(wx.tag, tostring(a))
         return false, tostring(a)
      end
      return a, b
   end
end

-- expose these global functions through PPI
function wx.expose(names)
   for _, fname in ipairs(names) do
      ppi.Expose(fname, safe(_G[fname]))
   end
end

-- ---------------------------------------------------------------- player commands

local function parse_value(kind, s)
   if kind == "number" then return tonumber(s) end
   if kind == "boolean" then
      s = s:lower()
      if s == "on" or s == "true" or s == "yes" or s == "1" then return true end
      if s == "off" or s == "false" or s == "no" or s == "0" then return false end
      return nil
   end
   if type(kind) == "table" then   -- one of the listed words
      s = s:lower()
      for _, word in ipairs(kind) do
         if s == word then return s end
      end
      return nil
   end
   return s
end

-- Prints the plugin's help (the text in its <description> block).
function wx.usage(version)
   local id = GetPluginID()
   ColourNote("cyan", "", (GetPluginInfo(id, 1) or "") .. " " .. tostring(version))
   for line in ((GetPluginInfo(id, 3) or "") .. "\n"):gmatch("(.-)\r?\n") do
      ColourNote((line:match("^%S.*:$") or line:match("^[A-Z][A-Z ]+$")) and "cyan" or "silver", "", line)
   end
end

-- A window's new size, as if dragged there: saved, and the plugins told (7201: a plugin can lay its window out again).
-- Returns the size used (at least 100 x 50).
local function resize_to(w, wname, x, y)
   x, y = math.max(100, math.floor(x)), math.max(50, math.floor(y))
   w:resize(x, y, false)
   SetVariable("themed_miniwindow_width" .. w.id, x)
   SetVariable("themed_miniwindow_height" .. w.id, y)
   BroadcastPlugin(wx.RESIZED, wname)
   return x, y
end

-- A plugin that stacks windows in a side panel (phone layout) gives each one the panel's size: panel_fit(width, height, window id).
function panel_fit(width, height, id)
   width, height = tonumber(width), tonumber(height)
   if not (width and height) then return end
   for wname, w in pairs(wx.windows) do
      if w.id == id and wx.is_open(wname) then
         resize_to(w, wname, width, height)
         SaveState()
         return
      end
   end
end

-- <tag> move|size <name> [a] [b]: place or resize a window by numbers (for when the mouse can't).
-- A value with a leading + or - is relative to the current one.
local function move_or_size(cmd, wname, a, b)
   local w = wx.windows[wname]
   if not (wx.is_open(wname) and w and w.id) then
      print_warning(wx.tag, "No open window named '" .. wname .. "'.")
      return
   end
   local id = w.id
   local function value(text, current)
      local n = tonumber(text)
      if not n then return nil end
      if text:sub(1, 1) == "+" or text:sub(1, 1) == "-" then return current + n end
      return n
   end
   local left, top = WindowInfo(id, 10) or 0, WindowInfo(id, 11) or 0
   local width, height = WindowInfo(id, 3) or w.width, WindowInfo(id, 4) or w.height
   if not a then
      print_status(wx.tag, string.format("%s: position %d,%d  size %d x %d  (screen %d x %d)",
         wname, left, top, width, height, GetInfo(281), GetInfo(280)))
      return
   end
   local x, y = value(a, cmd == "move" and left or width), value(b or "", cmd == "move" and top or height)
   if not x or not y then
      print_warning(wx.tag, "usage: " .. wx.tag .. " " .. cmd .. " <name> <" .. (cmd == "move" and "x" or "width") ..
         "> <" .. (cmd == "move" and "y" or "height") .. ">   (+n / -n for relative)")
      return
   end
   if cmd == "move" then
      x = math.max(0, math.min(x, GetInfo(281) - width))
      y = math.max(0, math.min(y, GetInfo(280) - height))
      WindowPosition(id, x, y, 12, 18)
      pcall(function() movewindow.save_state(id) end)
      print_action(wx.tag, string.format("%s moved to %d,%d", wname, x, y))
   else
      x, y = resize_to(w, wname, x, y)
      print_action(wx.tag, string.format("%s resized to %d x %d", wname, x, y))
   end
   SaveState()
end

-- <tag> front|back <name>: ask the Miniwindow_Z_Order_Monitor plugin to raise or drop the window
-- (it keeps the stacking order of all miniwindows and saves it).
local Z_ORDER_MONITOR = "462b665ecb569efbf261422f"
local function front_or_back(cmd, wname)
   local w = wx.windows[wname]
   if not (wx.is_open(wname) and w and w.id) then
      print_warning(wx.tag, "No open window named '" .. wname .. "'.")
      return
   end
   local rc = CallPlugin(Z_ORDER_MONITOR, cmd == "front" and "boostMe" or "dropMe", w.id)
   if rc ~= 0 then
      print_warning(wx.tag, "The Miniwindow_Z_Order_Monitor plugin did not answer (error " .. tostring(rc) .. ").")
      return
   end
   print_action(wx.tag, wname .. " is now " .. (cmd == "front" and "in front of" or "behind") .. " the other windows")
end

-- The words of a '<tag> ...' command (args[1] = the sub-command); 'set mywin scrollable=off' is the same as 'set mywin scrollable off'
function wx.split_args(text)
   local args = {}
   for word in (text or ""):gmatch("%S+") do table.insert(args, word) end
   if args[3] and not args[4] and args[3]:find("=", 1, true) then
      args[3], args[4] = args[3]:match("^([^=]*)=(.*)$")
   end
   return args
end

-- The sub-commands every plugin on this file has: list, close, get, set, move, size, front/raise, back/lower, reset.
-- Returns true when it was one of them (else the plugin handles it, or shows its help).
function wx.command(args)
   local cmd = (args[1] or ""):lower()
   local wname = args[2]
   if cmd == "list" then
      local names = wx.List()
      print_status(wx.tag, "Open windows: " .. (#names > 0 and table.concat(names, ", ") or "(none)"))
   elseif cmd == "close" and wname then
      if wname == "all" then
         for _, n in ipairs(wx.List()) do wx.Close(n) end
      else
         wx.Close(wname)
      end
   elseif cmd == "get" and wname then
      local any = false
      for k, v in pairs(wx.load_saved(wname)) do
         ColourNote("silver", "", string.format("  %s = %s", k, tostring(v)))
         any = true
      end
      if not any then ColourNote("silver", "", "  (no saved settings for '" .. wname .. "')") end
   elseif cmd == "set" and wname and args[3] and args[4] then
      local key = args[3]
      local kind = wx.USER_KEYS[key]
      if not kind then
         print_warning(wx.tag, "Unknown setting '" .. key .. "'. Type '" .. wx.tag .. "' for the list.")
         return true
      end
      local value = parse_value(kind, table.concat(args, " ", 4))
      if value == nil then
         local wanted = type(kind) == "table" and ("one of " .. table.concat(kind, "/")) or kind
         print_warning(wx.tag, "'" .. table.concat(args, " ", 4) .. "' is not a valid " .. wanted .. " for " .. key)
         return true
      end
      wx.Configure(wname, { [key] = value })
      print_setting(wx.tag, wname .. " " .. key, tostring(value), true)
   elseif (cmd == "move" or cmd == "size") and wname then
      move_or_size(cmd, wname, args[3], args[4])
   elseif (cmd == "front" or cmd == "raise" or cmd == "back" or cmd == "lower") and wname then
      front_or_back((cmd == "front" or cmd == "raise") and "front" or "back", wname)
   elseif cmd == "reset" and wname then
      local id = wx.win_id(wname)
      wx.Close(wname)
      DeleteVariable("cfg_" .. id)
      DeleteVariable("placed_" .. id)
      DeleteVariable("themed_miniwindow_width" .. id)
      DeleteVariable("themed_miniwindow_height" .. id)
      SaveState()
      print_action(wx.tag, "Reset saved settings for '" .. wname .. "'.")
   else
      return false
   end
   return true
end

return wx
