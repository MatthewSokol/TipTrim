# Backlog

Ideas and requests not yet scheduled. GitHub issues come first; this holds what isn't an issue.

## Later

- 1 P4 A listing screenshot of the What's new window (`/trim whatsnew`). A dev build titles it with the coming
  version, as a release does, so any sitting can take it. The listing already has 8 images, the most its lint
  takes without a warning, so it would replace one.
- 3 P4 The Duplicates and Supported addons tabs' help texts can wrap inside their commands ("Also /" at a line's end,
  "trim dupes." on the next; "Also /trim", then "addons."). Keep each command on one line.
- 4 P4 The Supported addons list shows a 1-px sliver of the next row's icon under its last whole row. Clip the list
  to whole rows.
- 5 P4 **Screenshot retakes** #screenshot-retake: 1 minor shot from the 2026-12-18 listing sweep. Do it while working on this mod, or in the next broad screenshot sweep (screenshot sweep 2026-12-18; level: none)
  - 5.1 P4 `settings.png` shows Chat logging "Basic", the owner's own choice (the tour shows the player's setting),
    where a new player sees the default, Off. Staging, with the game closed:
    `wow-env.js profile clean --client _forever_ --addon TipTrim` (wow-mod-dev). Log in, close the Welcome window,
    then `/trim demo layout` and `/trim demo shots`, and drag the tour panel away from the window. Check: Chat
    logging Off, Tooltip position Corner, all 7 boxes ticked, Never shown empty. Screenshot, `/trim demo off`,
    exit the game, `wow-env.js restore --client _forever_`. Crop like `supported.png`: 652x656, the window's
    border 4 px from the left, right and bottom edges and the tabs' tops 4 px from the top. Paint the world to
    0x0d0b0a; next to the tabs, only pixels whose brightest channel is 30 or less.
- 6 P3 Hold the Shows that come after an item fill: addons that show the tooltip again from their own hooks on the
  setters, after the game's fill has ended (Pawn's SetBagItem and SetHyperlink hooks, ItemRack, LOF), still get a
  pass each in a Shift sweep. Hook the setters too, once the dev builds' burst log (`TipTrimDB.burstLog`) shows how
  often they happen: it widens TipTrim's hook surface.
- 7 P4 Faster first sort of new lines: `HasWord` (TipTrim/Rules.lua) checks the word as plain text before its
  pattern, `find(text, word, 1, true) ~= nil and find(text, WordPattern(word)) ~= nil`: the same result (the pattern
  only escapes the word and adds frontiers), about 27% faster on new lines. Written and tested for the 1.0.0
  performance work, then dropped. Its test, a new tools/smoke-words.lua: words with a pattern's characters
  ("break-even", "(bop)", "100%") or ending or starting with a sign ("boss:", "/bvp", "# listed") are found as whole
  words, and one inside another word isn't ("rank" in "Franked letter"). Ride along the next time TipTrim/Rules.lua
  changes.
- 8 P3 Switch Never-shown blocks off at their source: when a block is set to Never shown and the addon that adds its
  lines has its own setting for them, offer to switch that setting off, the way the MobInfo2 advice does (Switch it,
  Not now or Don't ask again; `/trim advice`; `ns.ADVICE` in TipTrim/Options.lua). That addon then skips the work
  instead of TipTrim hiding its lines; if the block later leaves Never shown, offer to switch it back on. Only
  through the addon's own setting: replacing its functions breaks with its next update, and replacing the tooltip's
  AddLine taints the tooltip. Worth it where LagLens's snapshots (row 2.53.4) show those addons cost real time per
  tooltip. From the owner's question on 2026-12-20.
- 10 P3 Added reads the call stack for the game's own lines during a fill: Reset clears `s.drawn` and OnDataLine
  sets it to the count so far, so Added's test is true for each line the tooltip data brings. A never-seen item costs
  one debugstack per line, and those lines are credited to the addon that started the fill (ArkInventory and LOF were
  credited with "craftprofit" and an item id). Fix: skip the owner read for the data's own lines, then check
  /trim dump's credits. From Perf Tuning, 2026-12-21 (its level).
- 11 P4 A hidden scan made through GameTooltip gets a full pass: the key hint goes into line 1's right side and hidden
  addon lines are blanked, so an addon reading GameTooltip can read the wrong text. Possible fix: in Unplaced, test
  `state[tip]` instead of `comparison[tip]`. First check in game whether SetOwner keeps the old points: hover
  anything, then `/run GameTooltip:SetOwner(UIParent,"ANCHOR_NONE") print(GameTooltip:GetNumPoints())`; more than
  0 means that change does nothing. From Perf Tuning, 2026-12-21 (its level).
- 12 P3 Get the comparison-burst saving back without the flash: the fix for Problem 2 (2.62) brings back the pass
  counts from before 1.0.0 for comparisons placed many times in a frame. Measure first: a dev counter for whether
  GameTooltip's update hook always runs later in a frame where GameTooltip was just shown (OnShow). If it does,
  treat "shown this frame, not yet updated" as pending, so a hover burst waits for that hook (1 pass per tooltip),
  with a fallback the first time a frame ends without it. Or reuse the last hide plan for a comparison refilled with
  the same item and lines in the same frame (backlog 7 is the other lever). From Perf Tuning, 2026-12-21 (its level).
  Measured on 1.0.1 (LagLens session 32, 2026-12-21): Shift sweeps in ArkInventory bags make 9-11 passes a frame
  (GT1, ST8-10), all in the hover frame (why=shown; ArkInventory's slot OnEnter fills, Pawn shows, the comparison
  manager refreshes). TipTrim is 8-12% of those 184-282 ms frames (15-35 ms); the rest is the game's tooltip work and
  garbage collection. Winning the passes back saves about 10-25 ms there: worth it, not the hitches' main cause.
- 13 P4 `deferred` is counted twice in the pending path of ns.Tidy, so LagLens's count runs high: count it only when
  the tooltip wasn't already waiting. Ride along the next time ns.Tidy's branches change. From Perf Tuning,
  2026-12-21 (its level).
- 14 P5 Refills inside a final flush's pass hooks are never capped (a 75-refill burst there would be 75 passes); if
  LagLens ever shows it, give them their own larger cap. And keeping a busy tooltip marked would rescue one-off
  refills but make a hook that refills on every pass Show cost a pass every frame; bound it like Unclosed's
  3-in-a-row rule if it's ever needed. From Perf Tuning, 2026-12-21 (its level).
- 15 P4 Skip Added's owner lookup on tooltips that got no data line since their last clear (broker plugins, button
  help): TipTrim never tidies those, so nothing visible changes; it saves a few ms per sweep of a Bazooka/FuBar bar
  and some cache wipes. Make the "had a data line" flag per tooltip (or self-resetting), not file-level: a file-level
  one stays off for the session after the first item or unit fill with no data line (another addon's ClearLines in
  an earlier post call). Expect /trim perf's "late lines' addons found" and perfLog's owner= counts to drop. Rides
  along with backlog 10 (same function, Added in TipTrim/Tidy.lua). Not the cause of the bar's spikes (TipTrim spent
  under 1 ms in those 1.2 s frames). From Perf Tuning, 2026-12-21 (its level).
- 16 P3 Trim world-object tooltips too: a mining node (Copper Vein) shows AllTheThings' full "Contains:" list,
  about 30 lines of ore, bars and the gear made from them, with nothing hidden. TipTrim only hooks item and unit
  tooltips (Tidy.lua: TooltipDataProcessor for Item and Unit). Check which tooltip data type a node, herb or chest
  has on this client, then hook it so the ItemTree block and the other blocks apply there. From the user, 2026-12-22.
- 17 P3 Listing audit (Mod adoption session, 2026-12-21: 43 downloads). CurseForge search needs every word to
  match: "tooltip clutter" finds 5 addons, not TipTrim, whose text says "crowded". Lint is clean. Plan:
  17.1 Summary and `## Notes` in the player's word: "Cleans up item tooltips cluttered by other addons: they look
       like the game's own, and each kind of extra line waits for a Ctrl, Alt or Shift key." Then check "tooltip
       clutter", "clean tooltips" and similar searches.
  17.2 README feature status is stale: `feature-status.js --write`.
  17.3 Footer "More by ViperXpyro" (Bargain Basement, Standing Orders).
  17.4 Cross-post to Wago (Tooltip) and WoWInterface (ToolTip), already in docs/listing.md: only if the user wants.
  CurseForge changes go through the approval checklist (wow-mod-seo's curseforge-ui.md). Full audit: the Mod
  adoption session's listing-audit.md.

## Done

- 9 A flush stopped by an error no longer leaves the rest of its list waiting (#60).
- 2 Ship 0.2.1: a CurseForge Beta since 2026-11-30.
