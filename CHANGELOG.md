# Changelog

All notable changes to TipTrim. Versions follow [SemVer](https://semver.org); the release tag sets the version.

## [Unreleased]

### Added

- Supported addons (`/trim addons`, or the settings window's Supported addons tab): the addons TipTrim's words were written for, with their own icons, whether each is loaded, and the blocks their lines go to.
- TipTrim's own icon, in the AddOn list and on its windows.

### Changed

- `/trim` alone opens the settings window; `/trim help` lists the commands.

## [0.1.0] - 2026-11-29

### Added

- Item tooltips look close to the game's own: every line other addons add is sorted into one of 15 blocks (System IDs, Item details, Upgrade notes, Owned quantities, Quest status, Sources, Collection, ItemTree summary, Other lines, Auction and Vendor prices, Professions, Recipe known by, Crafting cost, Disenchanting) and stays hidden until you hold that block's key.
- Six keys: left and right Ctrl, Alt and Shift can each show their own blocks; every key starts linked, so either side shows both lists. Blocks can also be always or never shown; owned quantities start always shown.
- A settings window (`/trim settings` or `/trim options`): drag blocks between keys, hover a block to see which keys show it, right-click it for a menu; switches, chat logging, and a button that explains the last tooltip.
- Blocks of your own, and extra words for any block: lines containing the words join the block (`/trim new`, `/trim words`, or the settings window).
- Repeated lines and extra blank lines are hidden; hidden lines leave no gaps, and icons or dividers hung from them go too.
- Comparison tooltips are trimmed too; the game's stat-change lines always stay.
- `/trim dump` shows how each line of the last item tooltip was sorted; `/trim blocks`, `move`, `link` and `reset` manage the layout from chat.

