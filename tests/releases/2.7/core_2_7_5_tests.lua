-- ======== 2.7.5 (Shweep, 1 Jan: "yes build 2.7.5 prod hotfix and add to 2.8") ========
-- One fix, from a player's screenshot on 2.7.4: "Error in CHAT_MSG_SYSTEM: Interface/AddOns/BagSmith/Core/MakeRoom.lua:2259:
-- attempt to index local 'msg' (a secret string value, while execution tainted by 'BagSmith')". In dungeons, raids and
-- PvP matches the game hides the text of system chat lines from addons (its API documentation: CHAT_MSG_SYSTEM,
-- SecretInChatMessagingLockdown); type() still says "string", and the Loot Helper read every one of them.
-- Core/Init.lua: ns.Readable. Core/MakeRoom.lua: the CHAT_MSG_SYSTEM listener.
--   1. The fix: a hidden line is left alone, a readable one still opens the Loot Helper.
--   2. The release: the version, the changelog's section as shipped, no What's New card.
local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- 1. The fix
------------------------------------------------------------------------
package.loaded.mock = nil
local M = require("mock")
M.faithfulEditBox = true
M.sizes[0] = 16
M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { makeRoom = true } }, whatsNewSeen = "2.7.4", quickOffered = true }
_G.ERR_QUEST_FAILED_BAG_FULL_S = "%s failed: Inventory is full."
_G.ERR_INV_FULL = "Inventory is full."
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); for _ = 1, 4 do M.runTimers() end

-- A line the game hides, as the player's client did: a string by its type, and an error for anyone who reads it
local HIDDEN = "Somebody failed: Inventory is full."
local meta = getmetatable("")
local plainIndex, read = meta.__index, 0
local function refuse() read = read + 1; error("attempt to index local 'msg' (a secret string value, while execution tainted by 'BagSmith')", 3) end
meta.__index = function(s, k) if rawequal(s, HIDDEN) then refuse() end return string[k] end
check(type(HIDDEN) == "string" and not pcall(function() return HIDDEN:match("x") end), "(setup) a hidden line says it is a string, and can't be read")

local readable = n.Readable or function() return "no such check" end   -- (2.7.4 and before)
local opened = {}
n.MakeRoom.Show = function(_, mode) opened[#opened + 1] = mode end
local function fresh() n.errorLog, n.MakeRoom.quest, opened, read = nil, nil, {}, 0 end
local function hides(v) return rawequal(v, HIDDEN) end
local function askedHere() return debug.getinfo(3, "S").what == "Lua" end   -- (canaccessvalue answers for its caller)
for _, game in ipairs({
	{ "the game has both questions", secret = hides, can = function(v) return not (hides(v) and askedHere()) end },
	{ "only issecretvalue", secret = hides },
	{ "only canaccessvalue", can = function(v) return not (hides(v) and askedHere()) end },
	{ "the question itself is refused", secret = function(v) if hides(v) then error("secret value refused") end return false end },
}) do
	_G.issecretvalue, _G.canaccessvalue = game.secret, game.can
	fresh()
	check(readable(HIDDEN) == false and readable("plain") == true and readable(nil) == true, game[1] .. ": a hidden value is told from a plain one")
	M.fire("CHAT_MSG_SYSTEM", HIDDEN)
	check(read == 0 and not n.errorLog and #opened == 0, game[1] .. ": a hidden system line is left alone, with no error (" .. tostring((n.errorLog or {})[1]) .. ")")
	M.fire("CHAT_MSG_SYSTEM", "Report to Goldshire failed: Inventory is full.")
	check(not n.errorLog and #opened == 1 and opened[1] == "quest" and n.MakeRoom.quest.title == "Report to Goldshire", game[1] .. ": a line it lets addons read still opens the Loot Helper")
	fresh()
	M.fire("CHAT_MSG_SYSTEM", "Somebody has come online.")
	check(not n.errorLog and #opened == 0, game[1] .. ": any other line opens nothing")
end
-- the red error line isn't hidden: with a quest just refused, it opens the Loot Helper in a dungeon too
_G.issecretvalue, _G.canaccessvalue = hides, nil
fresh()
n.MakeRoom.quest = { kind = "turnin", title = "Report to Goldshire", rewards = {} }
M.fire("CHAT_MSG_SYSTEM", HIDDEN); M.fire("UI_ERROR_MESSAGE", 1, "Inventory is full.")
check(not n.errorLog and #opened == 1 and opened[1] == "quest", "a quest refused where chat is hidden: the red error line still opens it")
-- a client without either question hides nothing
_G.issecretvalue, _G.canaccessvalue = nil, nil
check(readable("plain") == true, "a client with neither question: everything is read, as before")
meta.__index = plainIndex
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- 2. The release
------------------------------------------------------------------------
local ver = slurp("BagSmith/BagSmith.toc"):match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.7.5" or ver:find("^2%.7%.[6-9]%d*$") or ver:find("^2%.7%.[6-9]%d*%-beta%d+$") or ver:find("^2%.7%.%d%d+") or ver:find("^2%.[8-9]") or ver:find("^2%.%d%d") or ver:find("^[3-9]%."),
	"the TOC's version is 2.7.5, not a beta (or a later release, or a later patch's beta): " .. ver)
local top = ("\n" .. slurp("BagSmith/CHANGELOG.md")):match("\n## 2%.7%.5\n(.-)\n## 2%.7%.4\n")
check(top ~= nil, "one 2.7.5 section, right above 2.7.4")
top = "\n" .. (top or "")
check(top:gsub("\n  ", " "):gsub("%s+$", "") == "\n\nFixed:\n- In dungeons, raids and PvP matches, BagSmith could show \"Error in CHAT_MSG_SYSTEM\" in chat. "
	.. "The game hides some chat messages from addons there, and the Loot Helper tried to read one. It was harmless, and it no longer happens.", "one fix, word for word")
local long, dash = false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
end
check(not long and not dash, "no line over 116 characters, no em or en dashes")
local card; for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "2.7.5" then card = x end end
check(card == nil, "no What's New card: nothing in the release to look at")
