<!-- Generated from README.md by tools/cf-description.js: paste everything below this line into CurseForge
     (project 1838986, Description, Markdown). Regenerate after a README change; don't edit by hand. -->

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

![Holding Ctrl, Alt and Shift over an item, alone and together](https://media.forgecdn.net/attachments/2438/855/01-keys-gif.gif)

*Hold one key or several to show their blocks (Ctrl: IDs, Alt: sources, Shift: prices and professions); let go and they hide again.*

![The same item tooltip without TipTrim and with it](https://media.forgecdn.net/attachments/2438/856/02-before-after-png.png)

*The same item tooltip without TipTrim (left) and with it, no key held (right).*

![Holding Shift shows the price blocks](https://media.forgecdn.net/attachments/2438/857/03-shift-png.png)

*Holding Shift shows the price blocks.*

![A mob tooltip: basic lines and quest progress](https://media.forgecdn.net/attachments/2438/858/04-mob-png.png)

*A mob tooltip keeps its basic lines and your quest progress.*

![The settings window](https://media.forgecdn.net/attachments/2438/859/05-settings-png.png)

*The settings window: drag blocks between keys.*

![The Supported addons tab](https://media.forgecdn.net/attachments/2438/860/06-supported-png.png)

*The Supported addons tab.*

![The Duplicates tab: which addons add lines to each block](https://media.forgecdn.net/attachments/2438/861/07-duplicates-png.png)

*The Duplicates tab: which addons add lines to each block (here the tour's made-up addons); untick one to hide its lines there.*

![The tour beside its tooltip](https://media.forgecdn.net/attachments/2438/862/08-tour-png.png)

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
- `/trim perf`: how much time TipTrim's work and the redraw it asks for took since you logged in or reloaded (other
  addons' tooltip hooks run then too), and the most it took in one frame (`/trim perf reset` counts afresh). LagLens
  0.3.0 or later shows that time on its timeline too.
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

The game's addon profiler counts TipTrim's tooltip work as the tooltip's own. With LagLens 0.3.0 or later
installed, TipTrim reports that time to it, so LagLens's timeline shows TipTrim's share: TipTrim's work and the
redraw it asks for (other addons' tooltip hooks run then too).

## Install

Install it with the CurseForge app, or copy the `TipTrim` folder into `_forever_\Interface\AddOns`, then
restart the game.

<!-- feature-status:start -->
## Feature status

### In Beta

In the Beta version. To get Betas in the CurseForge app, right-click the addon and set its release type to Beta.

- **Tooltip position** (settings window, `/trim cursor`): the tooltip for what you point at in the world can show at the cursor, or left or right of it, following it, instead of in the corner, as MobInfo2's own window does. Off by default. Where ElvUI's tooltip module, Leatrix Plus's tooltip anchor or TipTac places tooltips, TipTrim leaves them to it.
- **A demo tour:** `/trim demo` walks you through every feature in about two minutes, in the real tooltip and settings window, with made-up lines from made-up addons. Nothing you change during the tour is saved, and every TipTrim frame in it says DEMO.
- **Welcome and What's new:** a small window after a fresh install, and after an update with what's new since the version you last saw, each with a Take the tour button. `/trim whatsnew` shows it again.
- **More ways to open the settings:** TipTrim's page under Esc > Options > AddOns (with an Open button), and TipTrim in the minimap's addon menu.
- **Duplicates tab:** for each block, the addons seen adding lines to it, with a sample line; untick one to hide its lines in that block (three addons all listing your alts' bags, say). Also `/trim dupes`, `/trim mute` and `/trim unmute`; `/trim dump` names each line's addon.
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

<!-- feature-status:end -->

## Support

Found a line in the wrong block, or a tooltip that looks wrong? Leave a comment on the CurseForge page with
the output of `/trim dump` (hide any character names in it).
