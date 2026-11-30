-- The bare command, help and its ? alias, and an unknown word (wow-mod-dev ui.md section 6).
local ns = LOGIN()

local opened = false
ns.OpenOptions = function() opened = true end
SAY("")
EXPECT("bare /trim opens the settings", opened)

local function Lists(said) return #said > 5 and said[1]:find("commands", 1, true) ~= nil end
local help = SAY("help")
EXPECT("/trim help lists the commands", Lists(help), #help .. " lines")
local q = SAY("?")
EXPECT("/trim ? lists the commands", Lists(q), #q .. " lines")
EXPECT("/trim ? says the same as /trim help", #q == #help and q[#q] == help[#help])

local unknown = SAY("xyzzy")
EXPECT("an unknown word prints one line", #unknown == 1, #unknown .. " lines")
EXPECT("that line points at /trim help",
  unknown[1] ~= nil and unknown[1]:find("Unknown command 'xyzzy': /trim help lists them.", 1, true) ~= nil, unknown[1])
