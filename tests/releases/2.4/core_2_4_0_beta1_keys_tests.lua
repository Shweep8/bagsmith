-- ======== 2.4.0-beta1: keys in Recent Items (Shweep, 7 Dec: "build") ========
-- A player's report on CurseForge: "Why do the keyring items keep showing up in the 'Recent' category? It's not like
-- I'm using these keys." Recent Items lists what was first seen after the session began, and first seen was kept by
-- each item's unique ID (GUID). Forever's keyring is container -1 (settled in 1.7.5); its keys were stamped new again.
-- The fix (Shweep: "why not just monitor the entire bag for keys and utilize that to enforce this fix"): the keyring's
-- items are remembered by item ("key:<item ID>", rec.memo), first seen and a dismissed new dot alike, and those memories
-- go only when a scan that read the keyring (a key was found in it) no longer finds the key. And a setting (Shweep:
-- "players can exclude keys from appearing in recent as a setting - optionally"): Keys in Recent Items, under Recent
-- Items Options, on by default; off keeps the keyring out of Recent Items.
-- The mock stands in for the two ways keys came back new: a different GUID each session, and a keyring whose slots
-- read before what's in them (the scans right after login), past the 15 seconds after which BagSmith forgets.

local KEY1 = { id = 5396, name = "Key to Searing Gorge", q = 1, class = 13, subclass = 0, type = "Key", sub = "Key", bind = 1 }
local KEY2 = { id = 7146, name = "The Scarlet Key", q = 1, class = 13, subclass = 0, type = "Key", sub = "Key", bind = 1 }
local CLOTH = { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 }
local function copy(t) local o = {}; for k, v in pairs(t) do o[k] = v end; return o end

-- One session: Forever's keyring (-1), the saved character data carried over (a relog keeps it), keys given new GUIDs.
local function session(charDB, profile, keysLate)
	package.loaded.mock = nil
	local M = require("mock")
	_G.Enum.BagIndex.Keyring = -1
	M.sizes[-1] = 32
	M.bags[-1] = {}
	if not keysLate then M.put(-1, 1, copy(KEY1)) end
	M.put(0, 1, copy(CLOTH))
	_G.BagSmithCharDB = charDB or { version = 1, firstSeen = {} }
	local p = { skin = "modern", recentSection = true }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M
end
local function recentIDs(n)
	local out = {}
	for _, r in ipairs(n:RecentRecords(n.items)) do out[r.itemID] = true end
	return out
end
local function rec(n, id) for _, r in ipairs(n.items) do if r.itemID == id then return r end end end

------------------------------------------------------------------------
-- A key held at login isn't new; one you get is, once
------------------------------------------------------------------------
local n, M = session()
check(n.KEYRING == -1 and rec(n, 5396) and rec(n, 5396).bag == -1, "(setup) Forever's keyring, with a key in it")
local k1 = rec(n, 5396)
check(k1.memo == "key:5396" and n.cdb.firstSeen["key:5396"] ~= nil, "a key is remembered by its item, not its unique ID")
check(n.cdb.firstSeen[k1.guid] == nil, "and nothing is kept under the key's unique ID")
check(not recentIDs(n)[5396], "a key you had when you logged in isn't in Recent Items")
M.now = M.now + 120
M.put(-1, 2, copy(KEY2)); n:Scan()
check(recentIDs(n)[7146], "a key you just got shows in Recent Items (Keys in Recent Items is on by default)")
check(n.db.recentKeys == true, "the setting is on by default")
n:Set("recentKeys", false)
check(not recentIDs(n)[7146], "Keys in Recent Items off: the new key stays out of Recent Items")
M.now = M.now + 120
M.put(0, 2, copy(CLOTH)); M.bags[0][2].id = 2592; M.bags[0][2].name = "Wool Cloth"; n:Scan()
check(recentIDs(n)[2592], "and anything else you get still shows")
n:Set("recentKeys", true)
check(recentIDs(n)[7146], "on again: the key is back in Recent Items")
-- its new dot, dismissed: remembered by item too
local k2 = rec(n, 7146)
n:DismissNew(k2)
check(n.cdb.seen["key:7146"] ~= nil, "a dismissed key's new dot is remembered by its item")
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- The next session: the game hands the keys new unique IDs, and their items arrive late
------------------------------------------------------------------------
local saved = n.cdb   -- (a relog keeps the character's saved data; the new session reads it into its own table)
local loginAt = M.now + 3600
n, M = session(saved, nil, true)
M.now = loginAt
n:StartRecentSession(true); n:Scan()
check(n.items and not rec(n, 5396), "(setup) the keyring's items haven't arrived yet")
M.now = loginAt + 30; n:Scan()   -- past the 15 seconds after which what's gone is forgotten
check(n.cdb.firstSeen["key:5396"] and n.cdb.firstSeen["key:7146"], "an empty-looking keyring forgets no key")
M.now = loginAt + 40
local s1, s2 = copy(KEY1), copy(KEY2); s1.guid, s2.guid = "next-session-1", "next-session-2"
M.put(-1, 1, s1); M.put(-1, 2, s2); n:Scan()
local a, b = rec(n, 5396), rec(n, 7146)
check(a and b and a.guid ~= k1.guid and b.guid ~= k2.guid, "(setup) both keys came back with new unique IDs")
local ids = recentIDs(n)
check(not ids[5396] and not ids[7146], "neither key is in Recent Items: they were yours already")
check(a.firstSeen < loginAt and b.firstSeen < loginAt, "they keep the times they were first seen")
n.newFlags["key:7146"] = nil
M.newItems = { ["-1:2"] = true }   -- the game calls the slot new again
n:Scan()
check(not rec(n, 7146).isNew, "the dot you dismissed doesn't come back for it")

------------------------------------------------------------------------
-- A key that's really gone is forgotten; a key taken off the keyring keeps its time
------------------------------------------------------------------------
M.newItems = {}
M.now = loginAt + 60
local t1 = n.cdb.firstSeen["key:5396"]
M.bags[-1][1] = nil
M.put(0, 3, copy(KEY1)); n:Scan()
local out = rec(n, 5396)
check(out and out.bag == 0 and out.firstSeen == t1, "a key moved into a bag keeps the time it had on the keyring")
check(not recentIDs(n)[5396], "so it isn't in Recent Items either")
M.bags[-1][2] = nil; M.bags[0][3] = nil
M.put(-1, 3, copy(KEY1)); n:Scan()
check(n.cdb.firstSeen["key:7146"] == nil and n.cdb.seen["key:7146"] == nil, "a key you no longer have is forgotten, once the keyring has been read")
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- The setting in Settings: under Recent Items Options, only with a keyring
------------------------------------------------------------------------
local P = n.SettingsPanel
P.moreOpen = setmetatable({}, { __index = function() return true end })
P:Show(); P:ShowPage("dynamic")
local found
for _, w in ipairs(P.pools.check) do if w:IsShown() and w.key == "recentKeys" then found = w end end
check(found and found.text.text == "Keys in Recent Items", "Settings > Dynamic Sections > Recent Items Options: Keys in Recent Items")
check(found and found.help and found.help.text:find("Turn it off to keep your keyring out of Recent Items", 1, true), "its help says what off does")
check(P.NEW.release ~= "2.4" and P.NEW.keys.recentKeys == nil and P.NEW.heads["dynamic/Recent Items Options"] == nil,
	"it was new in 2.4 with its card; 2.5's list no longer carries them")   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
P:Hide()

package.loaded.mock = nil
local M2 = require("mock")
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } } }
local n2 = M2.loadAddon("BagSmith")
M2.fire("ADDON_LOADED", "BagSmith"); M2.fire("PLAYER_ENTERING_WORLD"); M2.runTimers()
local P2 = n2.SettingsPanel
P2.moreOpen = setmetatable({}, { __index = function() return true end })
P2:Show(); P2:ShowPage("dynamic")
local none = true
for _, w in ipairs(P2.pools.check) do if w:IsShown() and w.key == "recentKeys" then none = false end end
check(n2.KEYRING == nil and none, "a client with no keyring doesn't show it")
P2:Hide()
