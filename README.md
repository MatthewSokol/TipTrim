# TipTrim: Cleaner Tooltips

Run a few addons and every item tooltip turns into a wall of text: three vendor prices, four auction values,
a count for every alt, item IDs, drop sources and blank lines in between. TipTrim gives you back the game's
own clean item tooltip, and puts everything your addons add one key press away.

## Features

- **The game's own tooltip, by default.** Out of the box, an item tooltip looks the way the game draws it.
  Every line your addons add waits until you hold a key.
- **Six keys, your layout.** Left and right Ctrl, Alt and Shift each show their own blocks of lines: IDs
  under Left Ctrl, auction prices under Left Shift, alt counts under Left Alt, and so on. Drag blocks
  between keys in the settings window.
- **Fine-grained blocks.** 15 blocks: System IDs, Item details, Upgrade notes, Owned quantities, Quest
  status, Sources, Collection, ItemTree summary, Auction prices, Vendor prices, Professions, Recipe known by,
  Crafting cost, Disenchanting, and Other lines for anything else.
- **Link left and right.** Link a key's two sides and either one shows both lists.
- **Always or never.** Drop a block on "Always shown" to keep it on every tooltip, or on "Never shown" to
  hide it for good.
- **Blocks of your own.** Make a block, give it a few words, and the lines containing them move into it.
  Built-in blocks take extra words too.
- **No more repeats.** Among the lines you show, a line two addons both add, or a second vendor price or
  item ID worded differently, shows once.
- **No wasted space.** Hidden lines leave no gaps, blank spacer lines are merged, and icons or dividers that
  belonged to hidden lines go with them.
- **Comparison tooltips too.** The tooltips of the gear you're wearing are trimmed the same way. The game's
  own stat-change lines always stay.

## Screenshots

Screenshots are coming. Every character, guild and realm name in them will be hidden.

## How to use it

Install it and hover any item: the tooltip looks like the game's own. Hold a key to show more:

| Key | Shows (to start with) |
|---|---|
| Left Ctrl | System IDs, Item details |
| Right Ctrl | Upgrade notes |
| Left Alt | Owned quantities, Quest status |
| Right Alt | Sources, Collection, ItemTree summary, Other lines |
| Left Shift | Auction prices, Vendor prices |
| Right Shift | Professions, Recipe known by, Crafting cost, Disenchanting |

- `/trim settings` (or `/trim options`) opens the settings window. Drag a block to another key; hover a
  block to see which keys show it; right-click a block to move it, edit its words, or delete your own.
- `/trim blocks` lists which block is on which key. `/trim move <block> <key>` moves one (keys: `lctrl`,
  `rctrl`, `lalt`, `ralt`, `lshift`, `rshift`, `always`, `never`).
- `/trim link ctrl on`: either Ctrl shows both Ctrl lists (also `alt` and `shift`).
- `/trim new <name>` makes a block of your own; `/trim words <block> word, two words` gives a block words.
- `/trim reset` puts every block back where it starts.
- `/trim on` / `/trim off`: trim tooltips or leave them alone. There's also a key binding under
  Key Bindings > AddOns > TipTrim.
- `/trim dump`: lists every line of the last item tooltip, its block and what happened to it, in chat.
- `/trim hint on`: a small grey list of the keys that would show more, beside the item's name.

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
