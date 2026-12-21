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
- 9 P4 A flush stopped by an error leaves the rest of its list waiting: `Flush` (TipTrim/Tidy.lua) empties `dirty`
  before its loop and clears each tooltip's `s.later` just before tidying it, so if one `ns.Tidy` raised outside its
  protected pass, the tooltips after it would keep `s.later` without being in `dirty`, and `Mark` would never add
  them back: their late lines would wait for the next refill. Nothing raises there now (only TipTrim's own code runs
  outside the pass since its error handler call moved into the pass's xpcall, #55). The fix: no `wipe(dirty)`; set
  `dirty[tip] = nil` at the top of the loop, so the next flush tidies the rest. Ride along the next time `Flush`
  changes. From the 1.0.0 stack's third review.

## Done

- 2 Ship 0.2.1: a CurseForge Beta since 2026-11-30.
