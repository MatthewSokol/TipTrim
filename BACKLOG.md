# Backlog

Ideas and requests not yet scheduled. GitHub issues come first; this holds what isn't an issue.

## P0

- 1 Ship 0.2.1 by noon 2026-11-30 (owner's call). Fallback build: local branch `earmark/noon-fallback` (828a92c,
  the top of the PR 19-29 stack): `/trim stress` about 35 fps, smooth, no lock-up. If no faster build is tested
  in game by noon, release this one: merge the stack, tag v0.2.1, push the tag (the Release workflow uploads).

## Later

- 5 **Screenshot retakes** #screenshot-retake: 1 minor shot from the 2026-12-18 listing sweep. Do it while working on this mod, or in the next broad screenshot sweep (screenshot sweep 2026-12-18; level: none)
  - 5.1 `settings.png` shows Chat logging "Basic", the owner's own choice (the tour shows the player's setting),
    where a new player sees the default, Off. Staging, with the game closed:
    `wow-env.js profile clean --client _forever_ --addon TipTrim` (wow-mod-dev). Log in, close the Welcome window,
    then `/trim demo layout` and `/trim demo shots`, and drag the tour panel away from the window. Check: Chat
    logging Off, Tooltip position Corner, all 7 boxes ticked, Never shown empty. Screenshot, `/trim demo off`,
    exit the game, `wow-env.js restore --client _forever_`. Crop like `supported.png`: 652x656, the window's
    border 4 px from the left, right and bottom edges and the tabs' tops 4 px from the top. Paint the world to
    0x0d0b0a; next to the tabs, only pixels whose brightest channel is 30 or less.
