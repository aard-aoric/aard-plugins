```text
==============================================================================
                      T E X T W I N D O W X    H O W - T O
==============================================================================

  TextWindowX (code: twin) is a text window that other plugins borrow. A
  plugin hands it lines and TextWindowX draws them: colours, clickable links,
  scrolling, text selection, copy, a right-click menu, and a size and
  position it remembers. You can restyle each window yourself, whatever the
  plugin asked for.

    plugin --Show("mywin", lines)--> TextWindowX --> +- mywin ----- ? x -+
    (BidX, AreaNotesX, ...)  via PPI      ^          | coloured text     |
                                          |          | [click me] <-link |
    you -- twin set mywin size 9 ---------+          +-------------------+
                              (saved per window)


------------------------------------------------------------------------------
 1. INSTALL
------------------------------------------------------------------------------

  Needs the Aardwolf MUSHclient package (it brings themed_miniwindows,
  aardwolf_colors and ppi).

    1. Copy these three files into the same folder, MUSHclient's
       worlds/plugins:
          TextWindowX.xml
          windowx_common.lua
          colored_print.lua
    2. File > Plugins > Add > TextWindowX.xml
    3. Type 'twin' in the game to see its help.

  Plugins that use it (BidX, AreaNotesX, AsciiMapX, KeyPadX) work without it
  too: they fall back to the main window, or tell you that they need it.


------------------------------------------------------------------------------
 2. FOR PLAYERS
------------------------------------------------------------------------------

  Every window has a name: the plugin's help says which, or type 'twin list'
  while it is open.

  YOU WANT TO                     TYPE
  ------------------------------  --------------------------------------------
  see the open windows            twin list
  make the text smaller           twin set <name> size 8
  change the font                 twin set <name> font Consolas
                                  (or right-click the window > change font)
  a scroll bar instead of a       twin set <name> scrollable on
    window that grows             twin set <name> refit off
  stop it resizing itself         twin set <name> fit off
    to the text                   twin set <name> refit off
  move or size it exactly         twin move <name> 10 40
                                  twin size <name> 400 300
                                  (+n / -n = by that much)
  stop the click sound on links   twin set <name> click off
  keep the mouse from dragging    twin set <name> lock on
                                  (layout = follow 'aard layout lock')
  bring it in front / send back   twin front <name>   /   twin back <name>
  see what you changed            twin get <name>
  undo all of it                  twin reset <name>
  close it                        twin close <name>   ('txclose' closes all)

  Your settings beat the plugin's, and they are saved per window:

    TextWindowX defaults  <  what the plugin asks for  <  your 'twin set'

  Small screens (a phone, a narrow panel): a smaller font plus 'scrollable on'
  is usually enough. The window then still fits the text, but never taller
  than the screen; the rest scrolls.

  Right-click a window for: print it to the main window, copy it, clear it,
  change its font, remember its position. Some plugins put their own items
  at the top of that menu.

  Clicking a link plays a click: 'sfx click' when you have an sfx command,
  otherwise sounds/twin_click.wav (TextWindowX writes that file the first
  time it needs it).


------------------------------------------------------------------------------
 3. FOR PLUGIN AUTHORS
------------------------------------------------------------------------------

  Use it through PPI. Load it in OnPluginListChanged, and check that it is
  enabled: ppi.Load also hands out a disabled plugin, and calling one of
  those is a Lua error.

  -- lua ---------------------------------------------------------------------
  require "ppi"
  require "aardwolf_colors"          -- ColoursToANSI, for the fallback
  local TW_ID = "7ec8ab3ef1c712084b430e1e"
  local tw_plugin
  
  function OnPluginListChanged()
    tw_plugin = ppi.Load(TW_ID)      -- nil: TextWindowX not installed
  end
  
  local function tw()                -- TextWindowX, or nil (missing/disabled)
    if tw_plugin and GetPluginInfo(TW_ID, 17) then return tw_plugin end
  end
  
  local function show(lines)
    if not tw() then                 -- fall back to the main window
      for _, line in ipairs(lines) do
        if type(line) == "string" then AnsiNote(ColoursToANSI(line)) end
      end
      return
    end
    tw().Show("mywin", { title = "My Window", lines = lines,
                         scroll = "top", help = "myplugin help" })
  end
  
  -- call it from an alias or trigger, not while the script loads:
  -- TextWindowX is only there after OnPluginListChanged
  function OnMyCommand(name, line, wildcards)
    show({
      "@WPlain @Rred @Ggreen",         -- Aardwolf colour codes
      { { text = "Score: ", textcolour = ColourNameToRGB("silver") },
        { text = "[score]", textcolour = ColourNameToRGB("yellow"),
          command = "score", hint = "type 'score'" } },
    })
  end
  -- end lua -----------------------------------------------------------------


  3.1 FUNCTIONS

  FUNCTION                    DOES
  --------------------------  ------------------------------------------------
  Show(name, spec)            replace the contents and open the window
  Append(name, lines, spec)   add lines (spec.create = false: not when closed)
  Clear(name)                 empty it
  Close(name)                 close it
  Exists(name)                true when it is open
  Configure(name, opts)       save settings, the same keys as 'twin set'
  GetText(name)               its plain text
  List()                      the open window names
  SetTitle(name, title)       change the title only
  Cols(name) / Rows(name)     characters that fit across / lines down
                              (nil when closed)
  Version()                   the version string


  3.2 LINES

  A line is one of:

    * a string with Aardwolf colour codes: "@Rred @x123..."
      ("\n" splits it into lines)
    * a list of style runs:
        { { text = "a", textcolour = ..., backcolour = ..., bold = true }, ... }
    * { text = "@Ytext", links = { { start = 1, stop = 4, command = "look" } } }
      (start/stop = positions in the plain text)

  A run (or a links entry) becomes a link with one of:

  KEY                                  CLICKING IT
  -----------------------------------  ---------------------------------------
  command = "kill rat"                 runs it as if typed (aliases work)
  send    = "kill rat"                 sends it straight to the game
  url     = "https://..."              opens the browser
  call    = { plugin = "<id>",          CallPlugin into your plugin
              func = "Name",
              arg = "text" }
  lua     = "code"                     runs the code inside TextWindowX,
                                       not in your plugin
  hint    = "tooltip"                  the tooltip, with any of the above


  3.3 SPEC

  title, scroll ("top" / "bottom"), left, top, width, height (first open),
  max_width, max_height, help (the title bar's ? runs it), help_menu and menu
  (lists of { label, command, checked }: a menu on ?, items at the top of the
  right-click menu), and every 'twin set' setting (fit, refit, scrollable,
  wrap, font, size, ...). The player's settings still win.


  3.4 WHEN THE PLAYER RESIZES

  When a resize ends (mouse, 'twin size', a font change), TextWindowX
  broadcasts message 7201 with the window name. Lay your text out again if
  it depends on the width:

  -- lua ---------------------------------------------------------------------
  function OnPluginBroadcast(msg, id, name, text)
    if msg == 7201 and id == TW_ID and text == "mywin" then redraw() end
  end
  -- end lua -----------------------------------------------------------------

  The full reference is the comment at the top of the script in
  TextWindowX.xml.

==============================================================================
```
