-- A fresh install (no saved settings at load) starts with chat logging off, and the upgrade never runs.
local ns = LOGIN()
EXPECT("fresh install saves no choice", TipTrimDB.chatLog == nil, TipTrimDB.chatLog)
EXPECT("fresh install is off", ns.ChatLevel() == "off", ns.ChatLevel())
EXPECT("the upgrade is marked done", TipTrimDB.chatLogMigrated == true)

-- Only a clean release tag is a release build (wow-mod-dev ui.md section 5).
local cases = {
  ["v1.2.0"] = false, ["1.2.0"] = false, ["v1.2.0-3-gabc1234"] = true, ["v1.2.0-3-gabc1234-dirty"] = true,
  ["abc1234"] = true, ["candidate/v1.2.0"] = true, ["dev"] = true, [""] = true, ["@project-version@"] = true,
  ["v0.2.0-beta"] = true,
}
for v, dev in pairs(cases) do
  EXPECT(("IsDevBuild(%q) is %s"):format(v, tostring(dev)), ns.IsDevBuild(v) == dev)
end
