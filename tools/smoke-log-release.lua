-- A release build never saves basic: an existing install with no choice stays off.
STUB_VERSION = "v0.2.0"
TipTrimDB = { version = 2 }
local ns = LOGIN()
EXPECT("release build saves no choice", TipTrimDB.chatLog == nil, TipTrimDB.chatLog)
EXPECT("release build is off", ns.ChatLevel() == "off")
