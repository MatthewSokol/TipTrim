-- The tour's perf step as most players meet it: chat logging at Off, as every player starts, and maybe a tooltip whose
-- fills stopped waiting (3 item fills in a row never ended). The step's lines and its whole made-up report still
-- print, and the report is the made-up numbers' own: it names no real tooltip.
FILLS = true
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
TooltipComparisonManager = { AnchorShoppingTooltips = function() end }
TipTrimDB = { version = 2, chatLogMigrated = true } -- no chatLog: Off
local ns = LOGIN()
ns.OpenOptions = function() end
ns.ShowTab = function() end
local OnItem = postCalls[1]

-- An item fill that raises after TipTrim's post call and its Show, then the end of GameTooltip's update.
local L1 = GameTooltipTextLeft1 or CreateFrame("Frame", "GameTooltipTextLeft1")
local function Fail()
  L1:SetText("Test Sword"); L1:Show()
  rawset(GameTooltip, "__lines", 1)
  rawset(GameTooltip, "__shown", true)
  pcall(FILL, GameTooltip, function()
    OnItem(GameTooltip, { lines = { { leftText = "Test Sword" } } })
    GameTooltip:Show()
    error("raised after TipTrim's post call")
  end)
  TICK(0.016)
end
Fail(); Fail(); Fail()
local OFF = "tidied on every Show again"
local own = table.concat(SAY("perf"), "\n")
EXPECT("chat logging is Off, and GameTooltip's fills stopped waiting", ns.ChatLevel() == "off"
  and own:find(OFF .. " (3 fills in a row never ended): GameTooltip.", 1, true) ~= nil, own)

local said = SAY("demo perf")
local step
for _, s in ipairs(ns.DEMO_STEPS) do if s.name == "perf" then step = s end end
local lines = step and #step.lines or 0
EXPECT("at Off, the step's lines print", lines > 0 and #said >= lines
  and (said[1] or ""):find("tour 8/9: /trim perf", 1, true) ~= nil, said[1])
local report, sample = ns.PerfLines(ns.DEMO_PERF), {}
for k = lines + 1, #said do sample[#sample + 1] = said[k] end
local whole = #sample == #report
for k, line in ipairs(report) do
  if not (sample[k] or ""):find("|cffff4040DEMO|r " .. line, 1, true) then whole = false end
end
EXPECT("at Off, the whole made-up report prints, each line marked DEMO", whole, table.concat(sample, " / "))
EXPECT("it doesn't name the real tooltip that stopped waiting", not table.concat(said, "\n"):find(OFF, 1, true))
SAY("demo off")
EXPECT("your own /trim perf still names it", table.concat(SAY("perf"), "\n"):find(OFF, 1, true) ~= nil)
