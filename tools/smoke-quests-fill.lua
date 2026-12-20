-- smoke-quests.lua again, with the mob's post call and Show inside the game's fill (FILL), as on the client. Only
-- item fills hold their Shows: a mob's tooltip (the Unit post call) is tidied at its Show, as before. The same
-- checks hold.
FILLS = true
dofile("tools/smoke-quests.lua")
EXPECT("a mob's fill isn't held: tidied at its Show, not at the fill's end", PASSES("fill") == 0 and PASSES("show") > 0,
  PASSES("fill") .. " fill, " .. PASSES("show") .. " show")
