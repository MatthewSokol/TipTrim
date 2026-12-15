# TipTrim: Cleaner Tooltips

![TipTrim](docs/logo.png)

Run a few addons and every item tooltip turns into a wall of text: three vendor prices, four auction values,
a count for every alt, item IDs, drop sources and blank lines in between. TipTrim gives you back the game's
own clean item tooltip, and puts everything your addons add one key press away.

## Features

- **Close to the game's own tooltip, by default.** Out of the box, an item or mob tooltip shows the game's lines,
  how many you own and your quest progress; every other line your addons add waits until you hold a key. A small grey hint beside the
  item's name lists the keys that would show more.
- **Six keys, your layout.** Left and right Ctrl, Alt and Shift each show their own blocks of lines: IDs
  under Ctrl, sources under Alt, prices under Shift, and so on. Drag blocks
  between keys in the settings window.
- **Fine-grained blocks.** 16 blocks: System IDs, Item details, Upgrade notes, Owned quantities, Quest
  status, Mob info, Sources, Collection, ItemTree summary, Auction prices, Vendor prices, Professions, Recipe known by,
  Crafting cost, Disenchanting, and Other lines for anything else.
- **Link left and right.** Every key starts linked: either side shows both lists. Unlink one to give its
  left and right side different blocks.
- **Always or never.** Drop a block on "Always shown" to keep it on every tooltip, or on "Never shown" to
  hide it for good.
- **Blocks of your own.** Make a block, give it a few words, and the lines containing them move into it.
  Built-in blocks take extra words too.
- **Duplicates, your call.** The Duplicates tab shows which addons add lines to each block; untick one to hide
  its lines there (three addons all listing your alts' bags, say).
- **No more repeats.** Among the lines you show, a line two addons both add, or a second vendor price or
  item ID worded differently, shows once.
- **No wasted space.** Hidden lines leave no gaps, blank spacer lines are merged, and icons or dividers that
  belonged to hidden lines go with them.
- **Mob tooltips too.** Kill counts, XP, loot and drop lists (MobInfo2), threat and IDs
  wait for their keys; quest progress stays.
- **Comparison tooltips too.** The tooltips of the gear you're wearing are trimmed the same way. The game's
  own stat-change lines always stay.

## What makes TipTrim different

Most tooltip addons add lines or restyle the tooltip. TipTrim takes lines away:

- **It keeps your other addons.** It decides when their lines show; it doesn't replace what they calculate.
- **It works with addons it has never heard of.** Every line is sorted by its wording, not by which addon added it.
- **Six keys, not three.** Left and right Ctrl, Alt and Shift can each bring back different blocks.
- **The game's own lines never move.** Stats, binding, requirements, sell price and comparison stat changes stay put.
- **Blocks of your own.** A few words are enough to make a new block or move lines into an existing one.

## Screenshots

![Holding Ctrl, Alt and Shift over an item, alone and together](docs/screenshots/keys.gif)

*Hold one key or several to show their blocks (Ctrl: IDs, Alt: sources, Shift: prices and professions); let go and they hide again.*

| Without TipTrim | With TipTrim, no key held |
|---|---|
| ![The same item tooltip with every addon line](docs/screenshots/before.png) | ![The same tooltip trimmed](docs/screenshots/after.png) |

![Holding Shift shows the price blocks](docs/screenshots/shift.png)

*Holding Shift shows the price blocks.*

![A mob tooltip: basic lines and quest progress](docs/screenshots/mob.png)

*A mob tooltip keeps its basic lines and your quest progress.*

![The settings window](docs/screenshots/settings.png)

*The settings window: drag blocks between keys.*

![The Supported addons tab](docs/screenshots/supported.png)

*The Supported addons tab.*

![The Duplicates tab: which addons add lines to each block](docs/screenshots/duplicates.png)

*The Duplicates tab: which addons add lines to each block (here the tour's made-up addons); untick one to hide its lines there.*

![The tour beside its tooltip](docs/screenshots/tour.png)

*`/trim demo` walks through every feature in the real tooltip and settings window.*

Character names in the screenshots are blacked out.

## How to use it

New here? Type `/trim demo` for a two-minute tour of every feature.

Install it and hover any item or mob: the tooltip shows the game's own lines, how many you own and your quest
progress. Hold a key to
show more. Every key starts linked, so either side shows the blocks of both:

| Key | Shows (to start with) |
|---|---|
| Always | Owned quantities, Quest status |
| Ctrl | System IDs, Item details, Upgrade notes |
| Alt | Mob info, Sources, Collection, ItemTree summary, Other lines |
| Shift | Auction prices, Vendor prices, Professions, Recipe known by, Crafting cost, Disenchanting |

- `/trim` (or `/trim settings`, `/trim options`, the button on TipTrim's page under Esc > Options > AddOns, or TipTrim in the minimap's addon menu) opens the settings window; `/trim help` lists the commands. Drag a block to another key; hover a
  block to see which keys show it; right-click a block to move it, edit its words, or delete your own.
- `/trim blocks` lists which block is on which key. `/trim move <block> <key>` moves one (keys: `lctrl`,
  `rctrl`, `lalt`, `ralt`, `lshift`, `rshift`, `always`, `never`).
- `/trim link ctrl off`: Left and Right Ctrl show their own blocks (also `alt` and `shift`; `on` links them
  again).
- `/trim new <name>` makes a block of your own; `/trim words <block> word, two words` gives a block words.
- `/trim reset` puts every block back where it starts, with every key linked.
- `/trim on` / `/trim off`: trim tooltips or leave them alone. There's also a key binding under
  Key Bindings > AddOns > TipTrim.
- `/trim addons`, or the Supported addons tab in the settings window: the addons TipTrim's words were written for,
  with their own icons, and the blocks their lines go to.
- `/trim advice`: suggestions for other addons' settings, such as MobInfo2's "use the Game-Tooltip" (TipTrim
  offers it at login once; "Don't ask again" stops that).
- `/trim dupes`: which addons add lines to each block; `/trim mute <block> <addon>` hides one addon's lines in a
  block (`/trim unmute` shows them again).
- `/trim dump`: lists every line of the last item tooltip, its block and what happened to it, in chat.
- `/trim hint off`: no grey key hint beside the item's name.
- `/trim cursor right` (or `left`, `cursor`): the tooltip for what you point at in the world (a mob, a player, an
  object) shows beside the cursor and follows it, as MobInfo2's own window does; `/trim cursor corner` puts it back
  where the game puts it. Also in the settings window (Tooltip position).
- `/trim demo`: a tour of every feature in the real tooltip and settings window, with made-up lines (`/trim demo next`, `back`, `off`). Nothing you change during it is saved, and its frames say DEMO.
- `/trim whatsnew`: the window with what's new in this version (it also shows once after an update).

TipTrim works with lines from any addon. It sorts each line by its words and the coins in it, so it doesn't
need to know the addon that added it.

## Game versions

WoW Forever.

## How it works

TipTrim only hides and re-shows lines that other addons put on the game's item tooltips. It doesn't change
what those addons calculate, and it doesn't replace any of the game's own functions.

## Install

Install it with the CurseForge app, or copy the `TipTrim` folder into `_forever_\Interface\AddOns`, then
restart the game.

## Support

Found a line in the wrong block, or a tooltip that looks wrong? Leave a comment on the CurseForge page with
the output of `/trim dump` (hide any character names in it).
