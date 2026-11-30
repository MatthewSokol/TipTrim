-- A saved choice is never reset or overwritten, even off on a dev build.
TipTrimDB = { version = 2, chatLog = "off" }
local ns = LOGIN()
EXPECT("saved off stays off", TipTrimDB.chatLog == "off", TipTrimDB.chatLog)
EXPECT("ChatLevel answers off", ns.ChatLevel() == "off")
