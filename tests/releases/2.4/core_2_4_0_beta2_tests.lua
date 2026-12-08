-- ======== 2.4.0-beta2: keys on the first load of 2.4 ========
-- A tester on beta1 (Shweep, 7 Dec, with a screenshot of every key under Recent: "So just installed beta and logged in
-- there they are.. lol"; "can we make sure anyone that get's 2.4 doesn't have their keys all show up in recent on
-- install.. seems it is freshly treating them as new again"). beta1 remembered keys by item ("key:<item ID>"), but a
-- 2.3 save holds them only by unique ID, so on the first load of 2.4 each key was first seen just then: after a
-- /reload, Recent Items' session had begun earlier, and every key landed in it. The carry-over (Core/Scanner.lua): a key
-- with no memory yet takes its unique ID's saved time; else, in a session's first 15 seconds or until the keyring has
-- been read once since 2.4 came in (cdb.keyMemos), the session's start (a key you had is yours already); else now.

local KEY1 = { id = 5396, name = "Key to Searing Gorge", q = 1, class = 13, subclass = 0, type = "Key", sub = "Key", bind = 1 }
local KEY2 = { id = 7146, name = "The Scarlet Key", q = 1, class = 13, subclass = 0, type = "Key", sub = "Key", bind = 1 }
local function copy(t, guid) local o = {}; for k, v in pairs(t) do o[k] = v end; o.guid = guid; return o end
local T0 = 1790000000
-- A session of 2.4 over a 2.3 save. charDB: the save; keys: { item, guid } on the keyring now; at: the clock;
-- initial: a fresh login (else a /reload, Recent's session carrying on from the save's recentSince).
local function session(charDB, keys, at, initial)
	package.loaded.mock = nil
	local M = require("mock")
	_G.Enum.BagIndex.Keyring = -1
	M.sizes[-1] = 32
	M.bags[-1] = {}
	for i, k in ipairs(keys or {}) do M.put(-1, i, copy(k[1], k[2])) end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 })
	M.now = at
	_G.BagSmithCharDB = charDB
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", recentSection = true } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", initial and true or false, not initial); M.runTimers(); M.runTimers()
	return n, M
end
local function inRecent(n, id) for _, r in ipairs(n:RecentRecords(n.items)) do if r.itemID == id then return true end end return false end
local function rec(n, id) for _, r in ipairs(n.items) do if r.itemID == id then return r end end end

------------------------------------------------------------------------
-- The tester's case: 2.3.2's save, then a /reload into 2.4
------------------------------------------------------------------------
local save = { version = 1, firstSeen = { ["k1"] = T0 - 5000 }, seen = { ["k1"] = 1 }, recentSince = T0 }
local n, M = session(save, { { KEY1, "k1" }, { KEY2, "k2-new-id" } }, T0 + 600, false)
check(n.cdb.recentSince == T0, "(setup) a /reload: Recent Items' session began at the login, ten minutes ago")
check(rec(n, 5396).firstSeen == T0 - 5000, "a key 2.3 knew by its unique ID keeps that time (" .. tostring(rec(n, 5396).firstSeen) .. ")")
check(rec(n, 7146).firstSeen <= T0, "a key whose unique ID changed counts as yours since the session began")
check(not inRecent(n, 5396) and not inRecent(n, 7146), "neither key is in Recent Items")
check(n.cdb.seen["key:5396"] == 1, "a dot dismissed under 2.3 stays dismissed")
check(n.cdb.keyMemos == true, "the keyring read: from the next scan on, a key first seen is new")
M.now = T0 + 700
M.put(-1, 3, copy({ id = 6893, name = "Workshop Key", q = 1, class = 13, subclass = 0, type = "Key", sub = "Key", bind = 1 }, "k3")); n:Scan()
check(inRecent(n, 6893), "a key you get after that shows in Recent Items")
check(not inRecent(n, 5396) and not inRecent(n, 7146), "and the others still don't")
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- A fresh login into 2.4, the keyring's items arriving after the first 15 seconds
------------------------------------------------------------------------
save = { version = 1, firstSeen = {}, seen = {}, recentSince = T0 - 86400 }
n, M = session(save, {}, T0, true)
check(n.cdb.recentSince == T0, "(setup) a fresh login: Recent Items starts now")
M.now = T0 + 30; n:Scan()
check(not n.cdb.keyMemos, "an empty keyring half a minute in isn't taken as read")
M.put(-1, 1, copy(KEY1, "late1")); M.put(-1, 2, copy(KEY2, "late2")); n:Scan()
check(not inRecent(n, 5396) and not inRecent(n, 7146), "keys that arrive late on the first load of 2.4 aren't in Recent Items")
check(n.cdb.keyMemos == true, "and now the keyring counts as read")

------------------------------------------------------------------------
-- A character with no keys: the first key it gets is new
------------------------------------------------------------------------
save = { version = 1, firstSeen = {}, seen = {}, recentSince = T0 - 86400 }
n, M = session(save, {}, T0, true)
M.now = T0 + 90; n:Scan()
check(n.cdb.keyMemos == true, "an empty keyring a minute and more in: no keys, read")
M.now = T0 + 120
M.put(-1, 1, copy(KEY1, "first")); n:Scan()
check(inRecent(n, 5396), "so the first key it gets shows in Recent Items")

------------------------------------------------------------------------
-- Settled sessions: the first 15 seconds only
------------------------------------------------------------------------
save = n.cdb
n, M = session(save, { { KEY1, "again" } }, T0 + 3600, true)
M.now = T0 + 3600 + 5
M.put(-1, 2, copy(KEY2, "fresh")); n:Scan()
check(not inRecent(n, 7146), "a key first seen in a session's first 15 seconds counts as already yours")
M.now = T0 + 3600 + 60
M.put(-1, 3, copy({ id = 6893, name = "Workshop Key", q = 1, class = 13, subclass = 0, type = "Key", sub = "Key", bind = 1 }, "w")); n:Scan()
check(inRecent(n, 6893), "one first seen after them is new")
check(n.cdb.keyMemos ~= nil and type(n.cdb.keyMemos) == "boolean", "the flag is kept with the character's saved data")
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- The flag lasts: the next session, with nothing on the keyring when it starts, still knows the keyring was read since
-- 2.4 came in, so a key that comes after its first 15 seconds is new
------------------------------------------------------------------------
save = n.cdb
n, M = session(save, {}, T0 + 7200, true)
check(n.cdb.keyMemos == true, "the next session still knows the keyring was read since 2.4 came in")
M.now = T0 + 7200 + 20
M.put(-1, 1, copy({ id = 6894, name = "Thelsamar Key", q = 1, class = 13, subclass = 0, type = "Key", sub = "Key", bind = 1 }, "t")); n:Scan()
check(inRecent(n, 6894), "so a key that comes 20 seconds in is new")
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- The beta's notes and version (2.4.0-beta2, "build"): keys on the first load and the split's two ways are covered by
-- 2.4.0's own entries (no beta entries in the changelog); the Modern looting stutter (on 2.3.2 too) has its own.
------------------------------------------------------------------------
do
	local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
	local log = slurp("BagSmith/CHANGELOG.md")
	local top = (("\n" .. log):match("\n## 2%.4%.0\n(.-)\n## 2%.3%.2\n") or ""):gsub("\n  ", " ")
	local fx = top:find("\nFixed:\n", 1, true)
	local at = top:find("\n- With your bags open in the Modern look, each item you looted could make the game stutter for a moment.", 1, true)
	check(fx and at and at > fx, "2.4.0's Fixed list has the Modern looting stutter")
	local ver = slurp("BagSmith/BagSmith.toc"):match("\n## Version: ([^\n]+)\n") or ""
	check(ver == "2.4.0-beta2" or ver:find("^2%.4%.0%-beta%d+$") and ver ~= "2.4.0-beta1" or ver:find("^2%.4%.%d+$") or ver:find("^2%.4%.[1-9]%d*%-beta%d+$") or ver:find("^2%.[5-9]"),   -- (by design since 2.4.1-beta1: a patch's beta comes after 2.4.0)
		"the TOC's version is 2.4.0-beta2 or later: " .. ver)
end
