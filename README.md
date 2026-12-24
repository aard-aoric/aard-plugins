# aard-plugins

MUSHclient plugins for [Aardwolf](https://www.aardwolf.com) by Aoric.

Install: copy the `.xml` file into MUSHclient's `worlds/plugins` folder, then add it with File > Plugins > Add.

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
| `bx help` | all commands |

2.10 fixes the 1.5 bugs: `bxa/bxr/bxm` with an amount (or anything but a number) raised a Lua error,
`bx` before looking at anything raised a Lua error, live announcement lines in one colour got no link,
and your own Marketplace items (`*`) were not linked.

2.11: clicking `lbid N` in the Marketplace hint lines ("You can use 'lbid N' ...") now runs `bxm N`,
so `bx` and `bx <amount>` use that item (before, they kept the item you looked at earlier).
