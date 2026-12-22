# Release testing checklist

The standing next-release checklist. Each unit of work adds its own group under 2 when it starts, so this
always holds everything the next release needs tested. Rows you can try during normal play are also queued
in Mod Todo.

**Waiting since the last release** (none yet: the first will be 1.0.0): **16 changes, 83 rows**.

**Open problems: 1**

- Problem 1 [P1] · reported 2026-12-08, not reproduced yet: an item tooltip was left untrimmed while ItemTree moved its lines. When it happens again, type `/reload` before hovering anything else: TipTrim saves that tooltip's lines (`lastDump`), and Claude reads them and any errors from disk. It blocks the promotion to Release until it's fixed or you defer it.

**Build under test:** `<commit>` (`git describe --tags`), stamped `<date>`.

Tags: **auto executed** (Claude runs it), **auto validated** (a check proves it). Untagged rows are yours.

Tiers: **[beta]** the litmus test for a CurseForge Beta: about 2 minutes of play, the build loads with no Lua errors and the new feature works once (and its first screenshot exists, when it shows on screen); **[release]** the bar for promoting that Beta to Release: a clean install, the upgrade from the last release and the new features' main rows (with no open problem and at least 3 days in Beta); **[backlog]** everything else, never blocking (a failure becomes a fix and the next Beta). Feature ideas live in [BACKLOG.md](BACKLOG.md), not here.

Priorities: **[P1]** blocks the next Beta or Release, **[P2]** needed this cycle, **[P3]** the normal backlog, **[P4]** only if it fits alongside other work. Untagged counts as P3, and you set and move them (Mod Todo too).

## 1 Automated checks

- [ ] 1.1 [beta] [P1] `pipeline.js loop` passes: brackets, TOC lists every file, installed copy matches. *auto executed · after every edit; auto validated*
- [x] 1.2 [release] [P2] Clean install: with no saved TipTrim settings, log in: no Lua errors, chat logging off, the blocks start where the README says. Passed 2026-12-19 with the 0.3.0 release zip: no Lua errors, chat logging Off, the blocks at their defaults.
- [x] 1.3 [release] [P2] Upgrade from the last release: install over it and log in: your layout, words, own blocks and chat-logging choice are kept, and no Lua errors. Passed 2026-12-19 with the 0.3.0 release zip over a 0.2.1-era save: no Lua errors in 4 sessions; layout, words, own blocks, muted addons, linked keys and chat logging Basic all kept.

## 2 Changes

### 2.1 Tooltip tidying and settings window (#1, #2) [P2]

- [ ] 2.1.1 [backlog] [P3] After a full game restart, no Lua errors from TipTrim at login (`/console scriptErrors 1`). *auto validated (BugGrabber)*
- [ ] 2.1.2 [backlog] [P2] Hover a bag item that several addons price: no price lines until you hold Shift; holding it shows them, releasing hides them again.
- [ ] 2.1.3 [backlog] [P3] Hover an item your alts also have: the owned counts show with no key held.
- [ ] 2.1.4 [backlog] [P3] Hover any item: no item ID lines until you hold Ctrl, and no drop source lines until you hold Alt.
- [ ] 2.1.5 [backlog] [P3] The grey hint beside the item's name lists only the keys that would show something (e.g. "Ctrl Shift"). `/trim hint off` removes it.
- [ ] 2.1.6 [backlog] [P3] Holding Shift, each price appears once: one vendor sell price, no line said twice.
- [ ] 2.1.7 [backlog] [P3] No double blank lines and no blank line at the bottom of an item tooltip, with any key held.
- [ ] 2.1.8 [backlog] [P3] The game's own lines (name, binding, stats, durability, "Requires", sell price) never disappear.
- [ ] 2.1.9 [backlog] [P3] A recipe your alts know or could learn shows "Already known by" / "Could be learned by" while you hold Shift.
- [ ] 2.1.10 [backlog] [P3] `/trim dump` after hovering an item lists every line with "game", "shown [block]" or "hidden [block: key]".
- [ ] 2.1.11 [backlog] [P3] `/trim off` shows the full tooltips again; `/trim on` tidies them. The key binding (Key Bindings > AddOns > TipTrim) does the same.
- [ ] 2.1.12 [backlog] [P3] `/trim settings` and `/trim options` open the window; every switch and button has a tooltip.
- [ ] 2.1.13 [backlog] [P3] Settings survive `/reload`.
- [ ] 2.1.14 [release] [P2] Hidden lines leave no gaps, no icon floats where a hidden line was, and the tooltip edge holds still while you hover a bag item for 10 seconds.

### 2.2 Blocks on six keys, layout window, blocks of your own (#6, #7, #8) [P2]

- [ ] 2.2.1 [backlog] [P3] With no key held, a bag item's tooltip shows only the game's own lines, the owned counts and the grey key hint: no ItemTree block or divider (AllTheThings' "Collected" waits for Alt).
- [ ] 2.2.2 [backlog] [P3] On gear, either Ctrl shows System IDs, Item details and upgrade notes (Pawn, GearQuest, best in slot).
- [ ] 2.2.3 [backlog] [P3] Either Alt shows quest lines, sources, collection and ItemTree's block, with its divider and icons in place.
- [ ] 2.2.4 [backlog] [P3] Either Shift shows auction and vendor prices, professions, recipe known by, crafting cost and disenchanting.
- [ ] 2.2.5 [backlog] [P3] In the settings window, untick "link" under Ctrl and drag Vendor prices to Right Ctrl: the next hover shows vendor prices only with Right Ctrl.
- [ ] 2.2.6 [backlog] [P3] Untick "link" under Alt: the box splits into Left and Right Alt, each showing its own blocks. Tick it again: one box, either Alt shows all.
- [ ] 2.2.7 [backlog] [P3] Hover a block in the settings window: its tooltip says which keys show it ("Left or Right Alt" while linked) and what it holds.
- [ ] 2.2.8 [backlog] [P3] Right-click a block and pick Always shown: it's on every tooltip with no key. Pick Never shown: it never shows.
- [ ] 2.2.9 [backlog] [P3] New block...: name it "Test block", words "item level", drag it to Left Ctrl. Item Level lines now show as Test block (`/trim dump` says so). Delete it (it asks first): the line goes back to Item details.
- [ ] 2.2.10 [backlog] [P3] Hover gear with comparison tooltips showing: they're trimmed the same way, and "If you replace this item, the following stat changes will occur" with its stat lines stays.
- [ ] 2.2.11 [backlog] [P3] Hover a bag item 10 seconds with no key, then hold Right Alt: the edge holds still both ways, and ItemTree's divider appears only with its block.
- [ ] 2.2.12 [backlog] [P3] On a fresh install (or after `/trim reset`), the blocks start where the README's table says, every key linked and the hint on (`/trim blocks`).
- [ ] 2.2.13 [backlog] [P3] From chat: `/trim move vendor rctrl`, `/trim link alt on`, `/trim words owned bags`, `/trim reset` each work, and an open settings window follows.
- [ ] 2.2.14 [backlog] [P4] Click an item link in chat to pin its tooltip, then press Alt+Z twice: the pinned tooltip comes back trimmed, with no gaps.

### 2.3 Supported addons, icon, /trim opens the window (#10) [P2]

- [ ] 2.3.1 [backlog] [P3] `/trim settings`, Supported addons tab: the window keeps its size and its body switches to a scrolling list of each addon with its own icon; loaded ones are green with a check, turned-off ones say so, missing ones are grey with a grey dot. Each names the blocks its lines go to.
- [ ] 2.3.2 [backlog] [P3] `/trim addons` prints the same list in chat.
- [ ] 2.3.3 [backlog] [P3] After a full game restart, TipTrim's icon (the scissors and tooltip) shows in the AddOn list, and beside the title of the settings window and the block editor.
- [ ] 2.3.4 [backlog] [P3] `/trim` alone opens the settings window on the tab you left it on; `/trim help` lists the commands.

### 2.4 Mob tooltips, quest status shown, logging off (#12) [P2]

- [ ] 2.4.1 [backlog] [P3] Hover a quest mob with no key: the game's lines and the Questie quest line with its progress ("0/7 Putrid Claw") show; no NpcID, threat, MobInfo2 stats, drop list or AllTheThings lines.
- [ ] 2.4.2 [backlog] [P3] Hold Alt over the mob: MobInfo2's stats (XP, Loots, Value, Loc) and drop counts, and threat, show. Ctrl shows its IDs.
- [ ] 2.4.3 [backlog] [P3] A fresh install (or `/trim log` after clearing the saved choice) starts with chat logging off; your saved basic or verbose choice is kept.
- [ ] 2.4.4 [backlog] [P3] With MobInfo2 on its default (its own window), about 8 seconds after login TipTrim offers to switch MobInfo2 to the Game-Tooltip. Switch it: the mob tooltip keeps its basic lines and quest progress, and MobInfo2's kills, XP, loot and drops wait for Alt.
- [ ] 2.4.5 [backlog] [P3] "Don't ask again" stops the login offer (after `/reload` too); `/trim advice` still shows it, and the Supported addons tab notes it under MobInfo2.
- [ ] 2.4.6 [backlog] [P3] `/trim help` lists `/trim advice`; with nothing to suggest, `/trim advice` says so.
- [ ] 2.4.7 [backlog] [P3] With MobInfo2 on the Game-Tooltip, hover a mob for a few seconds with no key: its kills, XP, loot and drop rows never appear; hold Alt and they do.

### 2.5 Duplicates tab, secret values, comparison flicker (#16, #17) [P2]

- [ ] 2.5.1 [backlog] [P3] Hover mobs and players under the cursor, also in combat, for a minute: no Lua errors from TipTrim (`/reload`, then BugSack). *auto validated (BugGrabber)*
- [ ] 2.5.2 [backlog] [P3] Hold Shift over gear for 10 seconds: the comparison tooltips hold still (no flicker).
- [ ] 2.5.3 [backlog] [P3] Hover a few items, then `/trim`, Duplicates tab: Owned quantities lists each addon that adds counts (Altoholic, Syndicator, ForeverPlus...) with its icon and a sample line.
- [ ] 2.5.4 [backlog] [P3] Untick one of them: its count lines are gone from the tooltip, also while holding a key; tick it again and they're back.
- [ ] 2.5.5 [backlog] [P3] `/trim dupes` lists the same; `/trim mute owned <addon>` and `/trim unmute owned <addon>` do what the tick box does.
- [ ] 2.5.6 [backlog] [P3] `/trim dump` after hovering an item shows each addon line's addon, e.g. `shown [Owned quantities, Altoholic]`.
- [ ] 2.5.7 [backlog] [P3] Hover bag items with Shift held (comparison up) for a minute: no frame-rate drop, and the comparison tooltip keeps its size, its stat-change lines inside it.

### 2.6 Standards fixes (#19) [P2]

- [ ] 2.6.1 [backlog] [P3] `/trim` opens the settings, `/trim help` and `/trim ?` list the commands, and `/trim xyzzy` prints one line pointing at `/trim help`. *auto validated (tools/smoke-slash.lua)*
- [ ] 2.6.2 [backlog] [P3] Chat logging: a fresh install starts off; an existing dev install with no saved choice gets basic once; a saved choice is never changed; a release build never saves basic. *auto validated (tools/smoke-log-*.lua)*

### 2.7 Secret anchors and call stacks (0.2.1) [P2]

- [ ] 2.7.1 [backlog] [P3] Hover mobs, players and items for a few minutes, in and out of combat: no TipTrim errors in BugSack (`/reload` first, so I can read them from disk). *auto validated (BugGrabber)*
- [ ] 2.7.2 [release] [P2] Hold Shift over gear in your bags for 10 seconds (comparison up), then again after `/trim off`: the frame rate is about the same both times. *auto validated (dev builds: TipTrimDB.perfLog has the frame rate and each addon's ms per frame)*
- [ ] 2.7.3 [backlog] [P3] With Shift held, move across gear in your bags and press and release Shift a few times: neither tooltip ever shows its hidden lines for a moment (no flicker), and no gaps. *auto validated in part (tools/smoke-defer.lua: one pass per frame, after the game's update)*

### 2.8 More ways to open the settings (#24) [P2]

- [ ] 2.8.1 [release] [P2] Esc > Options > AddOns lists TipTrim; its page has an Open TipTrim settings button (with a tooltip) that closes the options and opens TipTrim's window.
- [ ] 2.8.2 [backlog] [P3] The minimap's addon menu lists TipTrim with its icon; hovering says what a click does, and clicking opens the settings window.
- [ ] 2.8.3 [backlog] [P3] `/trim help` names both new ways. *auto validated in part (tools/smoke-ways.lua: both are registered, the menu entry opens the window)*

### 2.9 Loot roll slowdown (#29) [P2]

- [ ] 2.9.1 [backlog] [P2] `/trim stress`, hover the button for 5 seconds: the frame rate is about the same as with `/trim off`. *auto validated in part (tools/smoke-defer.lua: no chain of same-frame timers)*
- [ ] 2.9.2 [backlog] [P4] In a group, hover a loot roll's item for 5 seconds: no frame drop, and the tooltip is trimmed with no flicker.
- [ ] 2.9.3 [release] [P2] Hover bag gear, mobs and comparisons, pressing and releasing Ctrl, Alt and Shift: hidden lines come back with their text and hide again, with no gaps and no tiny text. *auto validated in part (tools/smoke-incremental.lua)*

### 2.33 Tooltip position (#33) [P2]

- [ ] 2.33.1 [backlog] [P2] Settings window, Tooltip position: Right of cursor. Point at a mob: its tooltip shows right of the cursor and follows it. Hover a bag item: its tooltip is where it always was.
- [ ] 2.33.2 [release] [P2] With MobInfo2 on the game tooltip, point at mobs, players and an object (a herb or a mailbox) with Cursor, Left of cursor and Right of cursor: each follows the cursor on its side, MobInfo2's rows still wait for Alt, and Corner puts it back.
- [ ] 2.33.3 [release] [P2] On a character with ElvUI on, pick Right of cursor: TipTrim says ElvUI places tooltips, and the tooltip stays where ElvUI puts it.
- [ ] 2.33.4 [backlog] [P3] Hover your target frame, party frames and action buttons: those tooltips stay where they were; only what you point at in the world moves.
- [ ] 2.33.5 [backlog] [P4] With MobInfo2's own window following the mouse, `/trim advice`, Switch it: MobInfo2 uses the game tooltip, and Tooltip position is on the side MobInfo2's window was.
- [ ] 2.33.6 [backlog] [P3] `/trim off`: the tooltip goes back to the corner; `/trim on` brings the cursor position back. *auto validated in part (tools/smoke-cursor.lua)*

### 2.35 Quest lines behind Alt (#35) [P2]

- [ ] 2.35.1 [release] [P2] With no key held, hover a mob for one of your quests, including a dungeon or elite quest (Questie shows "[60D]" or "[60+]" before its name): the quest title and its objectives show; MobInfo2's rows still wait for Alt. *auto validated in part (tools/smoke-quests.lua)*

### 2.36 Faster tidying (#36) [P2]

- [ ] 2.36.1 [release] [P2] Hover a bag item with its comparison up for 10 seconds, then `/trim off` and hover it again, then `/trim on`: the frame rate is about the same both times. *auto validated in part (dev builds: TipTrimDB.perfLog has TipTrim's own milliseconds)*
- [ ] 2.36.2 [release] [P2] Hover bag gear with its comparison, a long item with and without Right Alt (ItemTree's block), and mobs, pressing and releasing Ctrl, Alt and Shift: no gaps, no tiny text, nothing below the tooltip's edge, and each key shows and hides its blocks. *auto validated in part (tools/smoke-park.lua, tools/smoke-reuse.lua; dev builds log lines out of place in TipTrimDB.gapLog)*
- [ ] 2.36.3 [backlog] [P4] `/trim stress`, hover the button for 5 seconds, then again after `/trim off`: about the same frame rate.

### 2.38 Small text (#38) [P2]

- [ ] 2.38.1 [release] [P2] Hover bag gear with its comparison and long items (with ItemTree's and Forever Leveling BiS's blocks, with and without Right Alt), and mobs, for a few minutes: every line is full size, including the lines at the bottom (Blackthornes Butler's "Sells for", Pawn's upgrade lines). *auto validated in part (tools/smoke-park.lua; dev builds log tiny text in TipTrimDB.tinyLog)*
- [ ] 2.38.2 [release] [P2] Hold Shift over bag gear with the comparison up: the comparison's stat-change lines sit right under the last shown line, with no gap. *auto validated in part (tools/smoke-park.lua; dev builds log lines out of place in TipTrimDB.gapLog)*

### 2.40 Demo tour, welcome and What's new (#40, #41) [P2]

- [ ] 2.40.1 [release] [P2] `/trim demo`: run the whole tour with Next (9 steps). Each step's text shows in the panel beside the tooltip or window and in chat; the demo tooltip, the panel and the settings window say DEMO. During it, drag a block and hold Ctrl, Alt and Shift over the demo tooltip; on the Duplicates step untick one Demo addon. End tour: your own layout and settings are back, unchanged after a `/reload`. *auto validated in part (tools/smoke-demo.lua: nothing saved changes, the guard)*
- [ ] 2.40.2 [release] [P2] Upgrade: log in with this build over your old install: the What's new window shows this version's highlights, Take the tour starts the tour, and it doesn't show again after a `/reload`. *auto validated in part (tools/smoke-whatsnew.lua)*
- [ ] 2.40.3 [backlog] [P3] `/trim demo back`, `/trim demo dupes`, `/trim demo list`, `/trim demo before` (nothing trimmed), `/trim demo supported` (the Supported addons tab) and `/trim demo off` work from chat; the mobs step shows a mob tooltip with the quest progress and no kill counts until Alt; dragging the panel keeps it where you put it for the rest of the tour.
- [x] 2.40.4 [release] [P2] Clean install: with no saved TipTrim settings the Welcome window shows once, with Take the tour and Close; `/trim whatsnew` shows the window again. Passed 2026-12-19 with the 0.3.0 release zip: the Welcome showed once and not again after a `/reload`.

### 2.42 ItemTree's block swallowed later lines (#42) [P2]

- [ ] 2.42.1 [release] [P2] With no key held, hover a bag item that ItemTree adds its block to (a crafting material, say): your owned counts and quest lines show, prices wait for Shift, IDs for Ctrl, and only ItemTree's own lines wait for Right Alt. *auto validated in part (tools/smoke-itemtree.lua)*
- [ ] 2.42.2 [backlog] [P3] `/trim`, Duplicates tab: ItemTree summary lists only ItemTree; other addons are under their own blocks.

### 2.53 TipTrim's own cost and smoother Shift sweeps (#53-#59) [P1]

- [ ] 2.53.1 [beta] [P1] Log in with this build, hover bag gear and a few mobs for a minute (with a few seconds of moving across your gear with Shift held), then `/trim perf`: no Lua errors, and it prints the time of TipTrim's work and the redraw it asks for since login (in all and a second, ms each for the tooltips tidied, the worst frame), and a line with the Shows that waited inside item fills and 0 fills that never reported their end (no line naming a tooltip tidied on every Show again). `/trim perf reset`, hover one item, `/trim perf` again: it counts from the reset. Then `/reload` right away: on this test build, TipTrimDB.passLog has fill passes for GameTooltip and ShoppingTooltip1 and no unclosed ones, and every second of the Shift sweep has a perfLog line. *auto validated in part (tools/smoke-laglens.lua, tools/smoke-fill.lua; the saved TipTrimDB.passLog and perfLog)*
- [ ] 2.53.2 [beta] [P1] Open your bags, hold Shift and move across your gear for 10 seconds, about two items a second: each tooltip and its comparison is trimmed from its first frame (no hidden line shows for a moment), with no gaps. Then click an item link in chat: its tooltip is trimmed at once. *auto validated in part (tools/smoke-fill.lua)*
- [ ] 2.53.3 [release] [P1] On a test build (only test builds have `/trim exp`), do 2.53.2's sweep with `/trim exp nofill` on, then off, with `/trim perf reset` before and `/trim perf` after each: the worst frame is lower with it off, and the tooltips look the same both ways. Then `/reload`. *auto validated in part (dev builds: TipTrimDB.passLog has fill passes and no unclosed; burstLog)*
- [ ] 2.53.4 [release] [P1] With a LagLens that has `LagLens.Time` (0.3.0 or later, or its current test build) and its chat logging at basic or verbose (`/laglens log basic`): `/laglens watch TipTrim`, then `/laglens snap` at the start and at the end of a 30-second 2.53.2 sweep, then `/reload`: those snapshots' `before[].own` show TipTrim's ms each second and in its worst frame, and `watched.TipTrim.provided` has its counts (held above 0, unclosed 0). *auto validated in part (tools/smoke-laglens.lua; LagLens's saved snapshots)*
- [ ] 2.53.5 [release] [P1] Problem 1's case: hover a long item with ItemTree's block, with and without Right Alt, then the next item quickly, for a minute: no tooltip is left untrimmed. If one is, `/reload` at once (on a test build, also say whether `/trim exp nofill` was on).
- [ ] 2.53.6 [backlog] [P3] Hold Shift over bag gear that Pawn rates: Pawn's lines on the item and on its comparison wait for Ctrl, as before.
- [ ] 2.53.7 [backlog] [P3] Hover mobs and players for a minute: each tooltip is trimmed at once, as before, with no flicker. *auto validated in part (tools/smoke-fill.lua: mob tooltips aren't held)*
- [ ] 2.53.8 [backlog] [P3] Hover a long item, then a short one whose last line is hidden, then one whose last line shows: no icon, divider, coin or empty line floats below or beside the tooltip, and nothing that should show is missing. *auto validated in part (tools/smoke-fade.lua)*
- [ ] 2.53.9 [release] [P1] `/trim demo perf` (not the tour's perf step: the tour's earlier steps tidy its demo tooltip, which counts): the panel and chat explain /trim perf with a made-up report marked DEMO, and your own `/trim perf` afterwards shows the same numbers as before it (close any item link's tooltip first: starting and ending the tour tidies open tooltips again, and that counts; then `/trim perf`, `/trim demo perf`, `/trim demo off`, `/trim perf`, hovering nothing in between: only the times and the ms a second move on). *auto validated in part (tools/smoke-demo.lua, tools/smoke-demo-perf.lua)*
- [ ] 2.53.10 [release] [P1] With your bags open, open a vendor (and a bank or mailbox): no stall as it opens, and hovering an item there right after is tidied as usual. `/trim perf` then may say "N Shows waited for the frame's end". Then `/laglens snap`: TipTrim's worst frame shows at most GT4 from the vendor, not "75p GT75". *auto validated in part (tools/smoke-defer.lua: the burst tests)*
- [ ] 2.53.11 [release] [P1] Hold Shift over bag gear for a minute, then `/laglens snap`: TipTrim's worst frame in the sweep is no worse than about 26 ms (before 1.0.0 it was 15-26 ms). *auto validated in part (tools/smoke-defer.lua: the comparison burst)*

### 2.62 Comparison tooltips drawn untrimmed for a frame (Problem 2) [P1]

- [x] 2.62.1 [beta] [P1] *auto validated* The fix: a comparison refilled 6 times in one frame is tidy before anything else runs in that frame, on a hover, a chat link (also every frame), a flush inside another pass, and when one tooltip's tidy raises. *(tools/smoke-flush-final.lua, its -fill variant, tools/smoke-defer.lua)*
- [x] 2.62.2 [beta] [P1] Re-test Problem 2: hold Shift (or turn on always-compare) and move across about 20 equippable bag items, then click an item link in chat and hover its comparison: no hidden line shows for a moment on any comparison. Then `/reload`: BugSack has no TipTrim error, and on a test build every comparison's "cap" line in TipTrimDB.passLog is followed by its pass at the same time.

### 2.63 Comparison bursts: where the time goes (backlog 12, step 1) [P2]

- [ ] 2.63.1 [P2] *auto validated* The counters: frames GameTooltip was shown in and those its update ran after (dev perf log `gtupd=`), and the worst frame's passes and lines sorted afresh, counted once for a nested pass (`f`, `n`). *(tools/smoke-burst-counters.lua, tools/smoke-laglens.lua)*
- [ ] 2.63.2 [P2] On this build, play 2.53.11 as written, starting right after a `/reload`, then hover gear at the bank and in bags for 2 minutes, then, with your bags closed, hold Shift over gear on your action bars or AutoBar for a minute. `/laglens snap` after each. LagLens's TipTrim worst frame now ends in `f.. n.. s..`; the numbers go to Perf Tuning, which picks the fix from them.

