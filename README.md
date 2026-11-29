# TooltipTidy

A World of Warcraft addon for **WoW Forever** that cleans up item tooltips crowded by many addons.

- **Removes repeats:** the same line from two addons, a second vendor price, a second item ID.
- **Merges blank lines** that addons add as spacers.
- **Hides groups until you hold a key** (each one configurable):
  - **Shift:** prices (vendor, auction house, disenchant)
  - **Alt:** how many of the item your characters have
  - **Ctrl:** sources, drop info and IDs
- The game's own tooltip lines are never hidden, and recipe lines such as "Already known by" always stay.

Type `/tidy` for commands. Screenshots will go in `docs/screenshots/`, with every name hidden.

## Install

Copy the `TooltipTidy` folder into `_forever_\Interface\AddOns`, then restart the game.
