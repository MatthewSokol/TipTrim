-- The demo tour: its made-up lines land in the blocks the tour talks about, it runs on an in-memory copy of the
-- settings (nothing saved changes), and the one guard refuses changing another addon's settings while it runs.
TipTrimDB = { version = 2, chatLog = "basic", chatLogMigrated = true, layout = { vendor = "never" },
  words = { owned = { "satchel" } } }
local ns = LOGIN()
local opened, tab = false, nil
ns.OpenOptions = function() opened = true end
ns.ShowTab = function(i) tab = i end

local function Dump(t, out, prefix)
  out, prefix = out or {}, prefix or ""
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = tostring(k) end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local v = t[k] == nil and t[tonumber(k)] or t[k]
    if type(v) == "table" then Dump(v, out, prefix .. k .. ".") else out[#out + 1] = prefix .. k .. "=" .. tostring(v) end
  end
  return table.concat(out, ";")
end
local before = Dump(TipTrimDB)

-- Each made-up line goes where the tour says: owned counts always shown, IDs on Ctrl, sources on Alt, prices on
-- Shift, two vendor prices (one a repeat), crafting uses on Shift.
local want = { "owned", "owned", "ids", "sources", "blank", "auction", "auction", "vendor", "vendor", "blank", "professions" }
for i, l in ipairs(ns.DEMO_LINES) do
  local group, kind, key = ns.Classify(l[2], l[3])
  local got = key == "" and "blank" or group
  EXPECT(("demo line %d (%s) is in %s"):format(i, l[2], want[i]), got == want[i], got)
  EXPECT(("demo line %d's owner is a made-up Demo addon"):format(i), l[1]:find("^Demo") ~= nil, l[1])
end
EXPECT("two vendor prices, the second a repeat", select(2, ns.Classify("Vendor sell price", "13c")) == "vendor")

-- Start: the starting layout, in memory, with your chat-logging choice.
local said = SAY("demo")
EXPECT("the tour starts", ns.demo == true)
EXPECT("the tour's settings are a copy", ns.DB() ~= TipTrimDB)
EXPECT("the tour starts from the starting layout", ns.SlotOf("vendor") ~= "never", ns.SlotOf("vendor"))
EXPECT("chat logging as you chose it", ns.ChatLevel() == "basic", ns.ChatLevel())
EXPECT("step 1 prints its lines", said[1] and said[1]:find("tour 1/8") ~= nil, said[1])

-- Changes during the tour stay in the copy.
SAY("move auction never")
SAY("log verbose")
SAY("off")
SAY("new Demo notes")
EXPECT("a change in the tour shows in the tour", ns.SlotOf("auction") == "never")
EXPECT("saved settings unchanged during the tour", Dump(TipTrimDB) == before)

-- Steps: next and back, the window on the settings steps, a step by name, list.
SAY("demo next")
SAY("demo next")
EXPECT("step 3 opens the settings window", opened and tab == 1, tab)
said = SAY("demo dupes")
EXPECT("a step by name", said[1] and said[1]:find("tour 5/8") ~= nil, said[1])
EXPECT("the Duplicates tab", tab == 3, tab)
said = SAY("demo back")
EXPECT("back", said[1] and said[1]:find("tour 4/8") ~= nil, said[1])
said = SAY("demo list")
EXPECT("list names the steps", said[1] and said[1]:find("item, keys, layout") ~= nil, said[1])
said = SAY("demo nosuch")
EXPECT("an unknown step says so", said[1] and said[1]:find("no tour step 'nosuch'") ~= nil, said[1])

-- The guard: switching another addon's setting is refused during the tour, and works after it.
local fixed = 0
local advice = { id = "test", addon = "MobInfo2", fix = function() fixed = fixed + 1 end, done = "done", short = "x" }
said = {}
local n0 = #CHAT
EXPECT("the guard refuses during the tour", ns.ApplyAdvice(advice) == false and fixed == 0)
EXPECT("the guard says why", (CHAT[n0 + 1] or ""):find("Not in demo mode") ~= nil, CHAT[n0 + 1])
EXPECT("CanAct is false during the tour", ns.CanAct("test") == false)

-- End: your own settings back, untouched.
said = SAY("demo off")
EXPECT("the tour ends", ns.demo == nil)
EXPECT("your settings are back", ns.DB() == TipTrimDB)
EXPECT("saved settings unchanged after the tour", Dump(TipTrimDB) == before)
EXPECT("chat logging as before", ns.ChatLevel() == "basic", ns.ChatLevel())
EXPECT("your layout as before", ns.SlotOf("vendor") == "never" and ns.SlotOf("auction") ~= "never")
EXPECT("tidying on again", ns.DB().enabled == true)
EXPECT("the guard lets it through after the tour", ns.ApplyAdvice(advice) == true and fixed == 1)
said = SAY("demo next")
EXPECT("next with no tour says so", said[1] and said[1]:find("isn't running") ~= nil, said[1])

-- Screenshot mode exists only in dev builds (DemoShots.lua, never packaged).
EXPECT("screenshot mode is in this test build", type(ns.DemoShots) == "function")
SAY("demo")
SAY("demo shots")
EXPECT("screenshot mode hides the markers", ns.demoShots == true)
SAY("demo off")
EXPECT("ending the tour ends screenshot mode", ns.demoShots == nil)

-- Help lists the tour.
said = SAY("help")
local found = false
for _, l in ipairs(said) do if l:find("/trim demo") then found = true end end
EXPECT("help lists /trim demo", found)
