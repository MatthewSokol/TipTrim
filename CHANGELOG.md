# Changelog

All notable changes to TipTrim. Versions follow [SemVer](https://semver.org); the release tag sets the version.

## [Unreleased]

### Changed

- LagLens's TipTrim numbers: the worst frame also shows how many of its passes sorted their lines afresh (f), how many lines were sorted afresh (n) and the time of the redraws after the passes (s), to find where a comparison burst's time goes.

## [1.0.1] - 2026-12-21

### Fixed

- A comparison tooltip refilled more than 3 times in one frame (hovering gear with Shift held, a chat link's comparison) is no longer drawn untrimmed for a frame: since 1.0.0, its last refill could wait for the next frame. And when TipTrim hits an error tidying one tooltip, it still tidies the others at the same moment.

### Known issues

- An item tooltip was once seen left untrimmed while ItemTree moved its lines (not reproduced yet).
- Some release checks have not been played through yet: TipTrim's cost in long play with LagLens, and a few older rows.

## [1.0.0] - 2026-12-21

### Added

- **`/trim perf`:** how much time TipTrim's work and the redraw it asks for (other addons' tooltip hooks run then too) took since you logged in or reloaded, or since `/trim perf reset`: in all, a second, for each tooltip, and the most in one frame. The tour shows a made-up one and how to read it (`/trim demo perf`).
- **LagLens sees TipTrim:** with LagLens installed, TipTrim reports to it the time of TipTrim's work and the redraw it asks for (other addons' tooltip hooks run then too) and its counts, so LagLens's timeline and snapshots show TipTrim's share (the game's addon profiler counts TipTrim's tooltip work as the tooltip's own), and switching TipTrim on or off is a mark on that timeline. It needs LagLens 1.0.0 or later, the first with `LagLens.Time`; an older LagLens gets the counts and marks only.

### Fixed

- Moving across gear in your bags with Shift held costs fewer frames: TipTrim tidies an item's tooltip once per fill, instead of on every addon's Show during it (one frame in the log tidied 21 times across 3 refills).
- Short item tooltips after long ones are tidied faster: the empty lines left over from the long one are no longer checked one by one.
- Opening a vendor, bank or mailbox with your bags open no longer stalls on TipTrim: when an addon refills a tooltip many times in one frame (one read 75 vendor items through the game's tooltip, hiding it after each), TipTrim tidies it at most 3 times at once and the rest once at the frame's end, only if it's still shown. Comparison tooltips placed again after each refill count too (one frame tidied a comparison 19 times). `/trim perf` counts the Shows that waited.

### Other

- The CurseForge page lists LagLens as an optional dependency.
- Test builds: the perf log keeps the seconds of quick hovers and each second's slowest frame.
- Test builds: LagLens also gets a mark for each `/trim exp` experiment switched on or off.
- Test builds: the pass log says why a pass couldn't wait for the end of the game's tooltip update, and a burst log (`TipTrimDB.burstLog`) keeps who called a frame's 3rd to 6th pass, each caller once a frame.
- Test builds: `/trim exp nofill` tidies on every Show inside an item fill again, to compare.
- Test builds: `/trim exp nocap` tidies every refill in a frame at once again, to compare.

## [0.3.0] - 2026-12-19

### Added

- **Tooltip position** (settings window, `/trim cursor`): the tooltip for what you point at in the world can show at the cursor, or left or right of it, following it, instead of in the corner, as MobInfo2's own window does. Off by default. Where ElvUI's tooltip module, Leatrix Plus's tooltip anchor or TipTac places tooltips, TipTrim leaves them to it.
- **A demo tour:** `/trim demo` walks you through every feature in about two minutes, in the real tooltip and settings window, with made-up lines from made-up addons. Nothing you change during the tour is saved, and every TipTrim frame in it says DEMO.
- **Welcome and What's new:** a small window after a fresh install, and after an update with what's new since the version you last saw, each with a Take the tour button. `/trim whatsnew` shows it again.

### Changed

- MobInfo2's advice: when its window follows the mouse, switching it to the game's tooltip also puts that tooltip at the cursor.

### Fixed

- Lines other addons add after ItemTree's block no longer wait for Alt with it: ItemTree's block ends at its own last line, and a line another addon added inside it (ItemTree moves them up) keeps its own block, so owned counts and quest lines show and prices wait for Shift.
- Small or tiny text on tooltip lines: TipTrim no longer changes the font of the lines it hides. Their 1-pixel font mixed with other addons that shrink tooltip lines too (ItemTree, Forever Leveling BiS), and a later line could come out small. Hidden lines still take no room.
- Item tooltips refilled with the same item over and over (a loot roll, a bag item with its comparison) cost fewer frames: the same lines are sorted once, not on every refill, and only a tooltip's last hidden line is moved out of the way.
- Questie's quest lines on mob and item tooltips show with no key held (Quest status), instead of waiting for Alt as Other lines: quest titles with a dungeon, elite or raid level tag ("[60D]", "[60+]"), or with none.

### Known issues

- Not yet tried in game for this Beta: the demo tour from start to end, the What's new window after an update, Tooltip position beside the cursor, price lines waiting for Shift, `/trim stress`'s frame rate, a fresh install, and an update from 0.2.1.
- Not confirmed yet: one report of an item tooltip left untrimmed while ItemTree moved its lines.

## [0.2.1] - 2026-11-30

### Added

- **More ways to open the settings:** TipTrim's page under Esc > Options > AddOns (with an Open button), and TipTrim in the minimap's addon menu.

### Changed

- `/trim ?` lists the commands, like `/trim help`; an unknown word says `/trim help` lists them.
- `/trim off` stops all of TipTrim's tooltip work, not only the hiding.
- Chat logging: a test install that showed basic under the old dev-build default keeps basic, saved once; new installs start off, and a saved choice is never changed. Only a clean release version (1.2.0 or v1.2.0) counts as a release build.

### Fixed

- Hovering a loot roll's item could drop the frame rate to about 15: a tidy pass put off to the end of the frame kept setting timers that ran again in the same frame. Passes are also cheaper: lines already hidden stay as they are when an addon adds more, and the /trim dump details are built only when asked.
- Errors on tooltips the game fills inside its protected code: a call stack or line anchors the game keeps secret are never read or handed back (`SetPoint(): Usage`, "attempt to index local 'stack'").
- Frame drops while Shift held comparison tooltips up: the game and other addons refill the comparison several times in one frame, and TipTrim tidied it after each refill. Each tooltip is now tidied once per frame, when the game's tooltip update ends, and each line's addon is looked up once per new line text.

## [0.2.0] - 2026-11-29

### Added

- **Duplicates tab:** for each block, the addons seen adding lines to it, with a sample line; untick one to hide its lines in that block (three addons all listing your alts' bags, say). Also `/trim dupes`, `/trim mute` and `/trim unmute`; `/trim dump` names each line's addon.

### Fixed

- Errors on mob and player tooltips under the cursor: values the game keeps secret are never compared, and a tooltip with a secret name is left as the game drew it.
- Comparison tooltips rebuilt while the main tooltip was being tidied waited a frame, which could flicker.
- Lag while hovering bag items: a tidy pass that would change nothing is skipped, and each line's sort is remembered.
- The comparison tooltip jumped and had the wrong size for a frame on each rebuild: lines the game adds after the pass now land in place.

## [0.1.0] - 2026-11-29

The first release, a beta.

### Added

- **Sorted tooltips:** item and mob tooltips look close to the game's own: every line other addons add is sorted into one of 16 blocks (System IDs, Item details, Upgrade notes, Owned quantities, Quest status, Mob info, Sources, Collection, ItemTree summary, Other lines, Auction and Vendor prices, Professions, Recipe known by, Crafting cost, Disenchanting) and stays hidden until you hold that block's key.
- **Six keys:** left and right Ctrl, Alt and Shift can each show their own blocks; every key starts linked, so either side shows both lists. Blocks can also be always or never shown; owned quantities and quest status start always shown.
- **Settings window** (`/trim`, `/trim settings` or `/trim options`): drag blocks between keys, hover a block to see which keys show it, right-click it for a menu; switches, chat logging (off unless you choose), and a button that explains the last tooltip.
- **Your own blocks and words:** blocks of your own, and extra words for any block: lines containing the words join the block (`/trim new`, `/trim words`, or the settings window).
- **No repeats, no gaps:** repeated lines and extra blank lines are hidden; hidden lines leave no gaps, and icons or dividers hung from them go too.
- **Comparison tooltips:** trimmed too; the game's stat-change lines always stay.
- **Mob tooltips:** MobInfo2's stats and drop counts, threat and kill counts go to Mob info (Alt), also when they arrive after the tooltip shows.
- **Advice for other addons:** TipTrim offers to switch MobInfo2 to the game's tooltip, which its own window otherwise hides (Switch it, Not now, or Don't ask again; `/trim advice` shows it any time).
- **Supported addons** (the settings window's tab, or `/trim addons`): the addons TipTrim's words were written for, with their own icons, whether each is loaded, and the blocks their lines go to.
- **Chat commands:** `/trim dump` shows how each line of the last item tooltip was sorted; `/trim blocks`, `move`, `link` and `reset` manage the layout from chat; `/trim help` lists the commands.

### Other

- TipTrim's own icon, in the AddOn list and on its windows.
