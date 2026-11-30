-- Two more ways to open the settings window: TipTrim's page under Esc > Options > AddOns, and the addon compartment.
local registered, category, entry
Settings = {
  RegisterCanvasLayoutCategory = function(panel, name) category = { panel = panel, name = name }; return category end,
  RegisterAddOnCategory = function(c) registered = c end,
}
AddonCompartmentFrame = { RegisterAddon = function(_, info) entry = info end }
HideUIPanel = function(f) f:Hide() end
local ns = LOGIN()
local opened = 0
ns.OpenOptions = function() opened = opened + 1 end

EXPECT("an Options page named TipTrim is registered", registered ~= nil and registered.name == "TipTrim")
EXPECT("an addon compartment entry named TipTrim is added", entry ~= nil and entry.text == "TipTrim")
EXPECT("the entry has TipTrim's icon", entry and type(entry.icon) == "string" and entry.icon:find("TipTrim", 1, true) ~= nil and entry.icon:find("Media", 1, true) ~= nil)
if entry then entry.func() end
EXPECT("clicking the compartment entry opens the settings window", opened == 1, opened)
