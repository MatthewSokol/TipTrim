-- The upgrade runs once: a dev install that already had it and then went back to no choice stays off.
TipTrimDB = { version = 2, chatLogMigrated = true }
local ns = LOGIN()
EXPECT("no second upgrade", TipTrimDB.chatLog == nil, TipTrimDB.chatLog)
EXPECT("ChatLevel answers off", ns.ChatLevel() == "off")
