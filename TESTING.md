# Release testing checklist

The standing next-release checklist. Each unit of work adds its own group under 2 when it starts, so this
always holds everything the next release needs tested. Rows you can try during normal play are also queued
in Mod Todo.

**Waiting since the last release** (none yet: the first will be 1.0.0): **1 change, 15 rows**.

**Build under test:** `<commit>` (`git describe --tags`), stamped `<date>`.

Tags: **auto executed** (Claude runs it), **auto validated** (a check proves it). Untagged rows are yours.

## 1 Automated checks

- [ ] 1.1 `pipeline.js loop` passes: brackets, TOC lists every file, installed copy matches. *auto executed · after every edit; auto validated*

## 2 Changes

### 2.1 Tooltip tidying and settings window (#1, #2)

- [ ] 2.1.1 After a full game restart, no Lua errors from TipTrim at login (`/console scriptErrors 1`). *auto validated (BugGrabber)*
- [ ] 2.1.2 Hover a bag item that several addons price: no price lines until you hold Shift; holding Shift shows them, releasing hides them again.
- [ ] 2.1.3 Hover an item your alts also have: no per-character counts until you hold Alt.
- [ ] 2.1.4 Hover any item: no item ID or drop source lines until you hold Ctrl.
- [ ] 2.1.5 The grey hint beside the item's name lists only the keys that would show something (e.g. "Shift Alt Ctrl").
- [ ] 2.1.6 Holding Shift, each price kind appears once: one vendor price, no line said twice.
- [ ] 2.1.7 No double blank lines and no blank line at the bottom of an item tooltip.
- [ ] 2.1.8 The game's own lines (name, binding, stats, durability, "Requires", sell price) never disappear.
- [ ] 2.1.9 A recipe your alts know or could learn still shows "Already known by" / "Could be learned by" without any key.
- [ ] 2.1.10 `/trim dump` after hovering an item lists every line with "game", "shown" or "hidden: <why>".
- [ ] 2.1.11 `/trim off` shows the full tooltips again; `/trim on` tidies them. The key binding (Key Bindings > AddOns > TipTrim) does the same.
- [ ] 2.1.12 `/trim settings` and `/trim options` open the window; each dropdown option has a tooltip, and changing "Prices" to "Hold Ctrl" takes effect on the next hover.
- [ ] 2.1.13 Settings survive `/reload`.
- [ ] 2.1.14 Hidden lines leave no gaps, no icon floats where a hidden line was, and the tooltip edge holds still while you hover a bag item for 10 seconds, also on an item ItemTree adds its Use line to (its divider stays put).
