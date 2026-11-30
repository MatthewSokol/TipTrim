-- Dev builds' perf log: one line a second while an item tooltip shows, with the game's addon profiler figures.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 }, AddOnProfilerMetric = { RecentAverageTime = 1 } }
C_AddOnProfiler = {
  GetAddOnMetric = function() return 0.4 end,
  GetOverallMetric = function() return 3.5 end,
  GetApplicationMetric = function() return 20 end,
  GetTopKAddOnsForMetric = function()
    return { { addOnName = "AllTheThings", metricValue = 2.25 }, { addOnName = "TipTrim", metricValue = 0.4 } }
  end,
}
GetFramerate = function() return 48 end
LOGIN()

EXPECT("the item post call is registered", #postCalls == 1, #postCalls)
postCalls[1](GameTooltip, { lines = {} }) -- an item went into the tooltip
rawset(GameTooltip, "__shown", true)
TICK(0.5)
EXPECT("nothing is saved before a second has passed", TipTrimDB.perfLog == nil)
TICK(0.6)
local log = TipTrimDB.perfLog or {}
EXPECT("a line is saved once a second has passed", #log == 1, #log)
local line = log[1] or ""
EXPECT("it has the frame rate", line:find("fps=48", 1, true) ~= nil, line)
EXPECT("it says whether the comparison, Shift and TipTrim are on", line:find("cmp=0 shift=0 on=1", 1, true) ~= nil, line)
EXPECT("it has TipTrim's, all addons' and the frame's ms",
  line:find("TipTrim=0.40 addons=3.50 frame=20.00", 1, true) ~= nil, line)
EXPECT("it names the busiest addons", line:find("AllTheThings=2.25 TipTrim=0.40", 1, true) ~= nil, line)

rawset(GameTooltip, "__shown", false)
TICK(1.1)
EXPECT("no line while no item tooltip shows", #log == 1, #log)
