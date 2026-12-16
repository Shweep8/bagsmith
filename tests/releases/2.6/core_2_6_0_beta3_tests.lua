-- ======== 2.6.0-beta3: every bag's ID from the game's own list; C_Item's item calls first ========
-- Shweep: "find IDs of every single bag in the game so that way we could have a way to add them as almost a migration
-- when this loads instead of having to wait for everyone to log into their next character", then "would a command in
-- game do the same thing?" (his test in game: the plain GetItemInfoInstant is nil in Forever, C_Item.GetItemInfoInstant
-- describes a bag he never owned, "17966 Container Bag INVTYPE_BAG 133655 1 0"), and "go ahead".
-- (1) Frames/BagBar.lua: BB:LearnBagIDs, BB:BagsWithoutID and their frame's tick: the game's list walked a stretch a
-- frame, bags and quivers by what they are, their names asked, matched to the saved bags' names, the IDs saved; waits
-- in combat; once a session; not again for names already missed in this game build.
-- (2) Frames/BagBar.lua: a bag's picture by C_Item.GetItemInfoInstant too, and by name through C_Item.GetItemInfo;
-- Core/Pawn.lua: Sharpie's Gear Judge asked about gear only, through C_Item.GetItemInfoInstant; Core/Inventory.lua: a
-- worn item's picture by C_Item.GetItemIconByID; Core/Controller.lua: the bag slot menu's title by C_Item.GetItemInfo.
-- (3) The build.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function settle(M) for _ = 1, 6 do M.runTimers() end end
local function deep(t) if type(t) ~= "table" then return t end local o = {}; for k, v in pairs(t) do o[k] = deep(v) end return o end

-- the game's own item list, for these checks: bags and quivers among other things, one bag's name still to come
local GAME = {
	[2101] = { class = 11, name = "Light Quiver", icon = 134407 },
	[4500] = { class = 1, name = "Traveler's Backpack", icon = 133633 },
	[5000] = { class = 1, name = "Slow Satchel", icon = 133640, late = true },   -- (the game sends its name later)
	[9999] = { class = 4, name = "Runecloth Bag", icon = 1 },                     -- (armor that shares a bag's name)
	[14046] = { class = 1, name = "Runecloth Bag", icon = 133656 },
	[20000] = { class = 1, name = "Runecloth Bag", icon = 2 },                    -- (a later copy: the lower ID wins)
}
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	for b, size in pairs({ [0] = 16, [1] = 6, [2] = 6, [3] = 6, [4] = 0, [5] = 0, [6] = 10, [7] = 12 }) do M.sizes[b] = size end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.GetInventoryItemID = function(_, inv) if inv == 20 then return 4245 end return nil end
	local inner = C_Item.GetItemInfoInstant
	C_Item.GetItemInfoInstant = function(x)
		local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
		local g = GAME[id]
		if g then return id, "Container", "Bag", "INVTYPE_BAG", g.icon, g.class, 0 end
		return inner(id)
	end
	C_Item.GetItemNameByID = function(id) local g = GAME[id]; if g and not (g.late and not M.lateSent) then return g.name end end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = o.db or { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", view = "icons", grp = "type", bagBar = true, replaceBank = true } }, whatsNewSeen = "2.5.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); settle(M)
	n.Window:Show(); settle(M)
	n.BagBar.LEARN_MAX_ID, n.BagBar.LEARN_STEP = 25000, 5000   -- (the walk in five frames)
	return n, M
end
-- another character whose bags were saved before IDs were
local function addAlt(n, bags, bank)
	n:SaveCache()
	local mine = BagSmithDB.cache[n:CharKey()]
	local alt = deep(mine)
	alt.name, alt.guid = "Altrin", "Player-1-ALT00000"
	alt.bags = bags or {
		["0"] = { size = 16, free = 2, name = "Backpack" },
		["1"] = { size = 14, free = 3, name = "Runecloth Bag" },
		["2"] = { size = 16, free = 0, name = "Traveler's Backpack (2)" },
		["3"] = { size = 10, free = 1, name = "Slow Satchel" },
		["4"] = { size = 8, free = 8, name = "Nobody's Pouch" },
	}
	alt.bankBags = bank or { ["6"] = { size = 14, free = 4, name = "Runecloth Bag" }, ["7"] = { size = 12, free = 12, name = "Default" } }
	local key = "Altrin - " .. mine.realm
	BagSmithDB.cache[key] = alt
	return key, alt
end
local function slot(bar, bag) for _, b in ipairs(bar and bar.slots or {}) do if b:IsShown() and b.bag == bag then return b end end end
local function run(M, n, most) for _ = 1, most or 40 do if n.BagBar.learn.state ~= "running" then return end M.tick() end end

------------------------------------------------------------------------
-- 1. Bags saved before IDs: found in the game's own list, the first time they show
------------------------------------------------------------------------
do
	local n, M = boot()
	local BB, L = n.BagBar, n.BagBar.learn
	local key, alt = addAlt(n)
	check(L.state == "idle" and BagSmithDB.bagIDScan == nil, "(setup) nothing looked for yet")
	local want, count = BB:BagsWithoutID()
	check(count == 4 and want["Runecloth Bag"] and #want["Runecloth Bag"] == 2 and want["Traveler's Backpack"] and want["Slow Satchel"] and want["Nobody's Pouch"],
		"the bags to find: four names (the bags and the bank's Runecloth Bag under one), the slot's mark left off")
	check(not want["Backpack"] and not want["Default"], "not the backpack, nor a bank tab's placeholder")
	n.Window.main:SetOwner(key); settle(M)
	local bar = n.Window.main.bagBar
	check(bar.altKey == key and slot(bar, 1), "(setup) Altrin's strip shows")
	check(L.state == "running" and L.nextID == 1, "showing a bag with no ID starts the search (nothing walked yet)")
	-- in combat it waits
	M.combat = true
	for _ = 1, 3 do M.tick() end
	check(L.state == "running" and L.nextID == 1, "in combat: it waits")
	M.combat = false
	M.tick()
	check(L.nextID == 5001, "out of combat: one stretch of the list a frame (" .. tostring(L.nextID) .. ")")
	run(M, n)
	check(L.state == "running" and L.pending[5000], "the walk done, one name still to come from the game")
	check(alt.bags["1"].id == 14046 and alt.bankBags["6"].id == 14046, "Runecloth Bag: the bag's ID (not the armor's, not the later copy), in the bags and the bank")
	check(alt.bags["2"].id == 4500, "Traveler's Backpack, saved with the slot's mark: its ID")
	check(alt.bags["4"].id == nil and alt.bags["0"].id == nil and alt.bankBags["7"].id == nil, "a name the game has no bag for, the backpack and the placeholder: none")
	-- the late name arrives
	M.lateSent = true
	M.fire("GET_ITEM_INFO_RECEIVED", 5000, true)
	check(alt.bags["3"].id == 5000, "a name the game sent later: its ID")
	M.tick()
	check(L.state == "done" and L.frame:GetScript("OnUpdate") == nil, "nothing left to hear: it's done and stops")
	local rec = BagSmithDB.bagIDScan
	check(type(rec) == "table" and rec.build == "70009" and rec.missed["Nobody's Pouch"] and not rec.missed["Runecloth Bag"], "remembered: this game build, and the one name not found")
	settle(M)
	check(slot(bar, 1).icon.texture == 133656 and slot(bar, 2).icon.texture == 133633, "the pictures, by the IDs found")
	check(slot(bar, 4).icon.texture == BB.ALT_BAG_ICON, "the one not found: a plain bag")
	-- once a session; the next session doesn't look again for a name already missed in this build
	BB:LearnBagIDs()
	check(L.state == "done", "once a session")
	L.state = "idle"
	BB:LearnBagIDs()
	check(L.state == "done" and L.frame:GetScript("OnUpdate") == nil, "a new session: the name already missed in this build isn't looked for again")
	local realBuild = _G.GetBuildInfo
	_G.GetBuildInfo = function() return "1.60.2", "70100", "Jan 1 2027", 16001 end
	L.state = "idle"
	BB:LearnBagIDs()
	check(L.state == "running", "a new game build: it looks again")
	run(M, n)
	check(L.state == "done" and BagSmithDB.bagIDScan.build == "70100", "and remembers the new build")
	alt.bags["5"] = { size = 6, free = 6, name = "Light Quiver" }
	L.state = "idle"
	BB:LearnBagIDs()
	check(L.state == "running", "a new name (a quiver) in the same build: it looks for it")
	run(M, n)
	check(alt.bags["5"].id == 2101, "a quiver is found too")
	_G.GetBuildInfo = realBuild
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 2. It stops as soon as every name is found, and does nothing it doesn't need to
------------------------------------------------------------------------
do
	local n, M = boot()
	local BB, L = n.BagBar, n.BagBar.learn
	local key, alt = addAlt(n, { ["0"] = { size = 16, free = 2, name = "Backpack" }, ["1"] = { size = 14, free = 3, name = "Runecloth Bag" } }, {})
	n.Window.main:SetOwner(key); settle(M)
	run(M, n)
	check(L.state == "done" and alt.bags["1"].id == 14046, "the only name found")
	check(L.nextID <= 15001, "it stopped there, the rest of the list unwalked (" .. tostring(L.nextID) .. ")")
	check(next(BagSmithDB.bagIDScan.missed) == nil, "nothing missed")
	-- every bag already has its ID: nothing starts
	local n2, M2 = boot()
	local key2 = addAlt(n2, { ["0"] = { size = 16, free = 2, name = "Backpack" }, ["1"] = { size = 14, free = 3, name = "Runecloth Bag", id = 14046 } }, {})
	n2.Window.main:SetOwner(key2); settle(M2)
	check(n2.BagBar.learn.state == "idle", "every shown bag has its ID: nothing starts")
	-- your own bags: never
	n2.Window.main:SetOwner(nil); settle(M2)
	check(n2.BagBar.learn.state == "idle", "your own bags: nothing starts")
	-- a game that can't describe items by ID: nothing starts, nothing breaks
	local n3, M3 = boot()
	local key3 = addAlt(n3)
	C_Item.GetItemInfoInstant = nil
	n3.Window.main:SetOwner(key3); settle(M3)
	check(n3.BagBar.learn.state == "done" and n3.BagBar.learn.frame == nil, "no C_Item.GetItemInfoInstant: nothing starts")
	check((n.errors or 0) + (n2.errors or 0) + (n3.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. C_Item's item calls first (Forever has no plain GetItemInfoInstant)
------------------------------------------------------------------------
do
	local n, M = boot()
	local BB = n.BagBar
	_G.GetItemIcon, C_Item.GetItemIconByID = nil, nil
	check(BB.IconOfID(14046) == 133656, "a bag's picture by ID through C_Item.GetItemInfoInstant, with no other picture call")
	C_Item.GetItemIconByID = function(id) if id == 14046 then return 999 end end
	check(BB.IconOfID(14046) == 999, "C_Item.GetItemIconByID first, where the game has it")
	C_Item.GetItemIconByID = nil
	-- a bag's picture by name: C_Item.GetItemInfo (no plain GetItemInfo)
	local inner = C_Item.GetItemInfo
	C_Item.GetItemInfo = function(x) if x == "Mooncloth Bag" then return "Mooncloth Bag", nil, 3, 1, 0, "Container", "Bag", 1, "INVTYPE_BAG", 133657 end return inner(x) end
	n.BagBar.nameIcons = nil
	check(BB:AltIcon({ name = "Mooncloth Bag (3)", size = 20 }) == 133657, "a bag's picture by name, through C_Item.GetItemInfo")
	C_Item.GetItemInfo = inner
	-- Sharpie's Gear Judge: asked about gear only
	local asked = 0
	_G.SharpiesGearJudgeAPI = { ScoreItem = function() asked = asked + 1; return { upgrade = 1 } end }
	local sgj = n.Pawn.SOURCES.sharpies
	local r = sgj.ask("|cffffffff|Hitem:4500::::::::|h[Traveler's Backpack]|h|r", true)
	check(r == false and asked == 0, "a bag isn't gear: not asked (" .. tostring(r) .. ", " .. asked .. ")")
	C_Item.GetItemInfoInstant = function() return 1, "Armor", "Cloth", "INVTYPE_CHEST", 1, 4, 1 end
	r = sgj.ask("|cffffffff|Hitem:1::::::::|h[Robe]|h|r", true)
	check(r == true and asked == 1, "gear: asked")
	_G.SharpiesGearJudgeAPI = nil
	-- a worn item the game hasn't described: its picture by C_Item.GetItemIconByID
	C_Item.GetItemIconByID = function(id) if id == 7777 then return 135000 end end
	local rec = n.Inventory.WornRecord({ itemID = 7777, link = "|cffffffff|Hitem:7777::::::::|h[Plain Hat]|h|r" })
	check(rec.icon == 135000, "a worn item not described yet: its picture by C_Item.GetItemIconByID")
	C_Item.GetItemIconByID = nil
	-- the bag slot menu's title: the bag's name through C_Item.GetItemInfo (no C_Item.GetItemNameByID, no plain call)
	C_Item.GetItemNameByID = nil
	C_Item.GetItemInfo = function(x) if x == 4245 then return "Linen Bag" end return inner(x) end
	local shown
	local realShow = n.ShowMenu
	n.ShowMenu = function(items) shown = items end
	n.Controller:BagSlotMenu(n.Window.main, { inv = 20, bag = 1 })
	n.ShowMenu, C_Item.GetItemInfo = realShow, inner
	check(shown and shown[1] and shown[1].text == "Linen Bag" and shown[1].title, "the bag slot menu's title: the bag's name (" .. tostring(shown and shown[1] and shown[1].text) .. ")")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 4. The build
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.6%.0%-beta3\n") or toc:find("\n## Version: 2%.6%.0%-beta[4-9]") or toc:find("\n## Version: 2%.6%.0%-beta%d%d") or toc:find("\n## Version: 2%.6%.%d+\n") or toc:find("\n## Version: 2%.6%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[7-9]") or toc:find("## Version: [3-9]%."), "the version: 2.6.0-beta3 or later")   -- (by design since 2.6.1-beta1: a patch's own betas (2.6.1-beta1) are later too)
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = log:match("## 2%.6%.0\n(.-)\n## 2%.5%.0\n") or ""
	check(sec:find("game's own list of bags", 1, true) and sec:find("Sharpie's Gear Judge", 1, true), "the changelog tells of the bags' pictures found and Sharpie's Gear Judge")
	local long = 0
	for line in (sec .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = long + 1 end end
	check(long == 0 and not sec:find("\226\128\148", 1, true), "no line longer than 116, no dashes")
end
