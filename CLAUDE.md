# TipTrim

WoW **Forever** addon (interface 16001). The addon lives in `TipTrim/`; `README.md` documents its features.

## Workflow

Follow the `wow-mod-dev` skill after every edit. Debug command: `/trim dump` (shows how each line of the
current tooltip was classified); chat logging `/trim log off|basic|verbose`. Cost: `/trim perf` (TipTrim's work and
the redraw it asks for, since login or a reload, every build); LagLens gets it through `LagLens.Time`,
`LagLens.Provide` and `LagLens.Mark` (Tidy.lua). Scripts of TipTrim's own frames that show, hide or tidy a tooltip
go through `ns.OwnScript`: the game's profiler already charges them to TipTrim, so they skip `LagLens.Time`
(tools/smoke-laglens-own.lua). Funcs the game's frames call (the dropdown menus, the addon compartment) don't: the
profiler charges those to the game.

- Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill (`pipeline.js loop` after edits,
  `candidate` at merge, `prep` for a release). Versions come from the tag (the `.toc` says `@project-version@`);
  changes go under `## [Unreleased]` in `CHANGELOG.md`.
- `TESTING.md` is the standing next-release checklist.
- TipTrim only hides and re-shows font strings on tooltips; it never replaces Blizzard functions or
  tooltip methods (that would taint). Lines Blizzard put there (the tooltip data's own lines) are never hidden.
- Screenshots for public pages must not show character, player, guild or realm names.
Pipeline: .devroutine/pipeline.json, run with the dev-routine skill.

## Demo

`/trim demo` (Demo.lua) feeds made-up lines from made-up addons (`Demo*` owners) onto a made-up item (Linen Cloth, not the real one, so no installed addon adds lines) in
its own tooltip, `TipTrimDemoTooltip`, which TipTrim tracks like the game's. While it runs `ns.DB()` is an in-memory
copy of the starting layout; `ns.CanAct` refuses switching another addon's settings (the advice), the only thing
TipTrim changes outside itself. `/trim demo shots` (DemoShots.lua, dev builds only) hides the DEMO markers, except
on the perf step's made-up report: chat can't be unmarked later (tools/smoke-demo.lua).

| Step | Shows | Screenshot |
|---|---|---|
| item | the trimmed tooltip, no key held, with the grey key hint | before-after.png (right) |
| keys | hold Ctrl, Alt or Shift over it | shift.png; keys.gif (tour panel dragged off) |
| layout | the settings window: blocks on keys, Always and Never shown, link boxes | settings.png |
| custom | the same window: words and blocks of your own | - |
| dupes | the Duplicates tab, two Demo addons on Auction prices | duplicates.png |
| repeats | Shift: one vendor price, blank lines merged | - |
| mobs | a made-up mob tooltip (Defias Pillager): quest progress shown, kill counts on Alt | mob.png |
| perf | a made-up /trim perf report in chat, and how to read it | - (chat text: no listing screenshot, the owner's call 2026-12-20) |
| start | how to start, and how to replay the tour | - |
| before (scene) | the item tooltip with nothing trimmed (not in the tour: `/trim demo before`) | before-after.png (left) |
| supported (scene) | the Supported addons tab (`/trim demo supported`) | supported.png |
| any step | the panel beside its frame | tour.png |

Every listing screenshot is staged this way, with `/trim demo shots` on (any character). A new shot gets a step or
scene first.
