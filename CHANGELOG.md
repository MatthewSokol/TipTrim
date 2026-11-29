# Changelog

All notable changes to TooltipTidy. Versions follow [SemVer](https://semver.org); the release tag sets the version.

## [Unreleased]

### Added

- Item tooltips are tidied: repeated lines and extra blank lines are hidden, and prices, alt counts and sources/IDs wait for Shift, Alt and Ctrl (each configurable with `/tidy`).
- `/tidy dump` shows how each line of the last item tooltip was sorted; `/tidy rule add` teaches it new words.
- A settings window (`/tidy settings` or `/tidy options`): on/off switches, a dropdown per group, chat logging, and a button that explains the last tooltip.
