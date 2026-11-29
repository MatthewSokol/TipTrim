# TipTrim: Cleaner Tooltips

Run a few addons and every item tooltip turns into a wall of text: three vendor prices, four auction values,
a count for every alt, item IDs, drop sources and blank lines in between. TipTrim cleans up item tooltips
so they show what you need at a glance, and keeps the rest one key press away.

## Features

- **No more repeats.** When two addons add the same line, or a second vendor price or item ID worded
  differently, TipTrim shows it once.
- **Extra detail on demand.** Prices show while you hold **Shift**, alt counts while you hold **Alt**,
  sources and IDs while you hold **Ctrl**. Let go and they're gone again.
- **Your keys, your choice.** Each group can be set to Always show, Hold Shift, Hold Alt, Hold Ctrl or
  Never show.
- **No wasted space.** Blank spacer lines are merged, empty headings are dropped, and the tooltip shrinks
  to fit.
- **A small grey hint** beside the item's name lists the keys that would show more.
- **Nothing important goes missing.** The game's own lines (stats, binding, requirements, sell price) are
  never hidden, and recipe lines such as "Already known by" and "Could be learned by" always stay.

## Screenshots

Screenshots are coming. Every character, guild and realm name in them will be hidden.

## How to use it

Install it and hover any item: it works right away. Hold Shift, Alt or Ctrl to see the hidden groups.

- `/trim settings` (or `/trim options`) opens the settings window.
- `/trim prices shift`, `/trim alts alt`, `/trim sources ctrl`: choose when a group shows
  (`always`, `shift`, `alt`, `ctrl` or `never`).
- `/trim on` / `/trim off`: trim tooltips or leave them alone. There's also a key binding under
  Key Bindings > AddOns > TipTrim.
- `/trim dump`: lists every line of the last item tooltip and what happened to it, in chat.
- `/trim rule add prices <words>`: if a line lands in the wrong group, teach TipTrim the words in it.
  Groups are `prices`, `alts`, `sources` and `keep` (never hidden). `/trim rules` lists your rules.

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

Found a line in the wrong group, or a tooltip that looks wrong? Leave a comment on the CurseForge page with
the output of `/trim dump` (hide any character names in it).
