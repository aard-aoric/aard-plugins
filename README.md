# aard-plugins

MUSHclient plugins for [Aardwolf](https://www.aardwolf.com) by Aoric.

Install: copy the `.xml` file into MUSHclient's `worlds/plugins` folder, then add it with File > Plugins > Add.

Some plugins can show their text in a window of their own, drawn by TextWindowX: see
[TextWindowX.md](TextWindowX.md) for installing it, restyling its windows, and using it from your own plugin.

## BidX

Makes the item numbers in Aardwolf's auction lists (`bid`, `rbid`, `lbid`) and live auction
announcements clickable, with short commands for looking and bidding:

| Command | Does |
|---|---|
| `bxa <num> [amount]` | Quick Auction: look at item `<num>`, or bid `amount` on it |
| `bxr <num> [amount]` | Remort Auction, the same |
| `bxm <num> [amount]` | Aardwolf Marketplace, the same |
| `bx` | look at the last item again |
| `bx <amount>` | bid `amount` on the last item you looked at |
| `bxwin main\|window\|both` | where item details go; the window needs the TextWindowX plugin (`twin set bidx <key> <value>` for font, size, scrolling) |
| `bx help` | all commands |

2.10 fixes the 1.5 bugs: `bxa/bxr/bxm` with an amount (or anything but a number) raised a Lua error,
`bx` before looking at anything raised a Lua error, live announcement lines in one colour got no link,
and your own Marketplace items (`*`) were not linked.

2.11: clicking `lbid N` in the Marketplace hint lines ("You can use 'lbid N' ...") now runs `bxm N`,
so `bx` and `bx <amount>` use that item (before, they kept the item you looked at earlier).

2.12: item details can go to a window of their own (`bxwin window`) when the TextWindowX plugin is
installed; without it, or with it disabled, they stay in the main window.

## AreaNotesX

Shows the notes you wrote with the mapper for the area you walk into, in the main window or a
window of their own, and writes new ones. Click a room id to walk there (`mapper goto`). The notes are the mapper's own,
so `mapper addnote` and the mapper's other commands still work on them. Needs the Aardwolf
MUSHclient package (GMCP mapper).

| Command | Does |
|---|---|
| `anx` | show the notes of the area you are in |
| `anx <text>` | add a note to the room you are in (a room with a note gets ` \| <text>` added to it) |
| `anx add <text>` | the same, for a note that starts with a command word |
| `anx write` | open the mapper's note dialog for this room (change or delete its note) |
| `anx area <keyword>` | show the notes of that area (its keyword, as in `areas`) |
| `anx find <text>` | search all notes (note text, room id or area keyword) |
| `anx auto on\|off` | show the notes when you enter an area (default on) |
| `anx links on\|off` | clickable text (default on): tap a room id to walk there; tap a note of the room you are in for `[edit] [append] [delete]` |
| `anx note <room id> [edit\|append\|delete]` | the same, typed (only the room you are in) |
| `anx colour id\|note [colour]` | colour of the room ids or the notes; no colour opens a picker |
| `anx to main\|window\|both` | where the notes go; the window needs the TextWindowX plugin (right-click it for the settings) |
| `anx close` | close the notes window |
| `anx help` | all commands |
