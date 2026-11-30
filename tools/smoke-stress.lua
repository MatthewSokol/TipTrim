-- /trim stress (dev builds): a button showing the first gear in your bags, its tooltip refilled every frame.
C_Container = {
  GetContainerNumSlots = function(bag) return bag == 0 and 2 or 0 end,
  GetContainerItemLink = function(bag, slot) return slot == 2 and "|Hitem:2488|h[Gladius]|h" or "|Hitem:6948|h[Hearthstone]|h" end,
}
C_Item = { GetItemInfoInstant = function(link)
  if link:find("2488") then return 2488, "Weapon", "Swords", "INVTYPE_WEAPON", 135321 end
  return 6948, "Misc", "Junk", "", 134414
end }
local filled = 0
LOGIN()
GameTooltip.SetBagItem = function(_, bag, slot) filled = filled + 1; LAST = { bag, slot } end
GameTooltip.IsOwned = function(_, f) return f == TipTrimStressButton end
local said = SAY("stress")
EXPECT("the stress button is made and shown", TipTrimStressButton ~= nil and TipTrimStressButton:IsShown())
EXPECT("it says what to do", said[1] ~= nil and said[1]:find("hover the button", 1, true) ~= nil, said[1])
TICK(0.016); TICK(0.016); TICK(0.016)
EXPECT("its tooltip is refilled every frame", filled == 3, filled)
EXPECT("with the first gear in the bags (bag 0, slot 2)", LAST and LAST[1] == 0 and LAST[2] == 2)
SAY("stress")
EXPECT("/trim stress again closes it", not TipTrimStressButton:IsShown())

-- /trim exp: one part of the tidying switched off for a measurement.
local exp = SAY("exp nosqueeze")
EXPECT("/trim exp nosqueeze switches it on", exp[1] ~= nil and exp[1]:find("experiments on: nosqueeze", 1, true) ~= nil, exp[1])
exp = SAY("exp nosqueeze")
EXPECT("again switches it off", exp[1] ~= nil and exp[1]:find("experiments on: none", 1, true) ~= nil, exp[1])
