-- smoke-itemtree.lua again, with each item's post call and Show inside the game's fill (FILL), as on the client: the
-- Shows during a fill wait, and its end tidies once. The same checks hold.
FILLS = true
dofile("tools/smoke-itemtree.lua")
EXPECT("its fills were tidied at their end, never at a Show inside them", PASSES("fill") > 0 and PASSES("show") == 0,
  PASSES("fill") .. " fill, " .. PASSES("show") .. " show")
