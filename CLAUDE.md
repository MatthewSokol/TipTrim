# TooltipTidy

WoW **Forever** addon (interface 16001). The addon lives in `TooltipTidy/`; `README.md` documents its features.

## Workflow

Follow the `wow-mod-dev` skill after every edit. Debug command: `/tidy dump` (shows how each line of the
current tooltip was classified); chat logging `/tidy log off|basic|verbose`.

- Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill (`pipeline.js loop` after edits,
  `candidate` at merge, `prep` for a release). Versions come from the tag (the `.toc` says `@project-version@`);
  changes go under `## [Unreleased]` in `CHANGELOG.md`.
- `TESTING.md` is the standing next-release checklist.
- TooltipTidy only hides and re-shows font strings on tooltips; it never replaces Blizzard functions or
  tooltip methods (that would taint). Lines Blizzard put there (the tooltip data's own lines) are never hidden.
- Screenshots for public pages must not show character, player, guild or realm names.
Pipeline: .devroutine/pipeline.json, run with the dev-routine skill.
