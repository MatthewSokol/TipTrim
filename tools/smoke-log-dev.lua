-- An existing dev install with no saved chat-logging choice keeps the basic it showed before: saved once.
TipTrimDB = { version = 2, enabled = true }
local ns = LOGIN()
EXPECT("existing dev install gets basic saved", TipTrimDB.chatLog == "basic", TipTrimDB.chatLog)
EXPECT("the upgrade is marked done", TipTrimDB.chatLogMigrated == true)
EXPECT("ChatLevel answers basic", ns.ChatLevel() == "basic", ns.ChatLevel())
