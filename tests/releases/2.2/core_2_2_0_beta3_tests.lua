-- ======== 2.2.0-beta3 (Shweep, 5 Dec: "So let's fold this fix into 2.2", then "give me a fresh 2.2 beta") ========
-- Built first as a 2.1.1-beta1 hotfix on 2.1.0 (not released). Two players on 2.1.0: "a huge FPS drop ... whenever I
-- interact with an NPC vendor and the bags automatically open. The FPS are normalized after I mouseover the bag window
-- or if I close it", and "it's soooo heavy on CPU. Whenever I open it Current CPU usage goes from 5% to like ~85%".
-- Found in the mock:
--   1. A Food & Drink item the game names no use spell for, with Split Consumables by Type on or a Consumable rule:
--      its data was asked for on every scan and it waited for good. Now it is asked for once a session, and settled
--      with Other once the game has answered, or USE_SETTLE seconds on at the next scan.
--   2. While anything at all was waiting, EVERY item's data arriving rescanned the bags (a vendor, the auction house or
--      another addon loads hundreds). Now only the items the bags wait on (ns.pendingIDs).
--   3. While any item's tooltip was unread (the Unusable Item Overlay), every tooltip news redecorated every button and
--      read those tooltips again. Now at most every half second, only the buttons showing an unread item, ten times.
-- Shweep's checks in game (WoW Forever, 5 Dec) narrowed this: the game sends nothing when asked for data it already has
-- (no tight loop, as the mock had it: the "silent" boots below), and 10 seconds of pointing sent no tooltip news (3 is a
-- guard). 2 stands. Not proven to be the two players' cause.
local function deep(t) if type(t) ~= "table" then return t end local c = {}; for k, v in pairs(t) do c[k] = deep(v) end; return c end
local BREAD = { id = 4540, name = "Tough Hunk of Bread", q = 1, count = 5, class = 0, subclass = 5, price = 1 }
local WATER = { id = 159, name = "Refreshing Spring Water", q = 1, count = 5, class = 0, subclass = 5, price = 1 }
local CLOTH = { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 }
local BOOTS = { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 2, type = "Armor", sub = "Leather", price = 452, ilvl = 23, equip = "INVTYPE_FEET" }

-- spells: id -> name, or nil (none); loads: what RequestLoadItemDataByID answers (the game sends the item's data)
local function boot(o)
	package.loaded.mock = nil
	local M = require("mock")
	local slot = 0
	for _, it in ipairs(o.items or { BREAD, CLOTH }) do slot = slot + 1; M.put(0, slot, deep(it)) end
	for id in pairs(o.uncached or {}) do M.uncached[id] = true end
	local spells = o.spells or {}
	C_Item.GetItemSpell = function(id) local s = spells[id]; if s then return s, 1000 + id end end
	local st = { requests = {} }
	C_Item.RequestLoadItemDataByID = function(id)
		st.requests[id] = (st.requests[id] or 0) + 1
		if o.silent or M.uncached[id] then return end   -- (silent: the game sends nothing for data it already had)
		local function answer()
			if o.spellOnLoad and o.spellOnLoad[id] then spells[id] = o.spellOnLoad[id] end   -- (the use spell comes with the game's answer)
			M.fire("GET_ITEM_INFO_RECEIVED", id, true)
		end
		if o.late then C_Timer.After(0, function() st.waitingAnswer = answer end) else C_Timer.After(0, answer) end
	end
	local p = { skin = o.skin or "modern", view = o.view or "list", splitCons = o.split }
	if o.rule then p.customSections = { { id = "c1", name = "Bread", rules = { mode = "all", rows = { { k = "cons", v = { "Food" } } } } } } end
	for k, v in pairs(o.prof or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.2.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); for _ = 1, 4 do M.runTimers() end
	st.scans, st.refreshes = 0, 0
	local realScan = n.Scan; n.Scan = function(...) st.scans = st.scans + 1; return realScan(...) end
	local V = n.Window.main
	local realRefresh = V.Refresh; V.Refresh = function(self, ...) st.refreshes = st.refreshes + 1; return realRefresh(self, ...) end
	return n, M, st
end
local function frames(M, k) for _ = 1, k or 30 do M.runTimers() end end
local function recOf(n, id) for _, r in ipairs(n.items or {}) do if r.itemID == id then return r end end end
local function zero(st) st.scans, st.refreshes = 0, 0; st.requests = {} end

------------------------------------------------------------------------
-- 1. The loop: a Food & Drink item with no use spell
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, how in ipairs({ { split = true, tag = "Split Consumables by Type" }, { rule = true, tag = "a Consumable rule" } }) do
		local tag = skin .. ", " .. how.tag
		local n, M, st = boot({ skin = skin, split = how.split, rule = how.rule })
		frames(M, 10)
		zero(st)
		frames(M, 30)
		check(st.scans == 0, tag .. ", bags closed: no rescanning (" .. st.scans .. " scans in 30 frames)")
		n.Window:Show(); frames(M, 6)
		zero(st)
		frames(M, 30)
		check(st.scans == 0 and st.refreshes == 0, tag .. ", bags open: no rescanning or redrawing (" .. st.scans .. " scans, " .. st.refreshes .. " redraws in 30 frames)")
		check((st.requests[4540] or 0) == 0, tag .. ": its data is not asked for again")
		check(n:ConsumableKind(recOf(n, 4540)) == "Other", tag .. ": settled as Other once the game has it")
		if how.split then check(recOf(n, 4540).cat == n.CONS_ID.Other, tag .. ": and filed with the other consumables (" .. tostring(recOf(n, 4540).cat) .. ")") end
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end
do
	-- a real drink whose use spell is there: Drink, as before
	local n, M, st = boot({ split = true, items = { WATER, CLOTH }, spells = { [159] = "Drink" } })
	frames(M, 10)
	check(n:ConsumableKind(recOf(n, 159)) == "Drink", "a drink with its use spell: Drink")
	-- a drink the game hasn't sent yet: waits, then Drink when it arrives (not settled as Other early)
	local spells = {}
	n, M, st = boot({ split = true, items = { WATER, CLOTH }, uncached = { [159] = true }, spells = spells })
	frames(M, 10)
	check(n:ConsumableKind(recOf(n, 159)) == nil and n.pendingInfo and n.pendingIDs[159], "its data not here yet: it waits, and the bags wait on it by its ID")
	M.uncached[159] = nil; spells[159] = "Drink"
	zero(st)
	M.fire("GET_ITEM_INFO_RECEIVED", 159, true); frames(M, 6)
	check(st.scans >= 1 and n:ConsumableKind(recOf(n, 159)) == "Drink", "its data arrives: the bags rescan, and it is Drink")
	-- a drink the game has, whose use spell comes with the data it sends when asked: Drink, not settled as Other first
	n, M, st = boot({ split = true, items = { WATER, CLOTH }, spells = {}, spellOnLoad = { [159] = "Drink" }, late = true })
	n.USE_SETTLE = 1e9   -- (the mock's clock moves on every read; only the answer counts here)
	n:Scan(); frames(M, 4)   -- (another scan before the game answers must not settle it)
	check(recOf(n, 159).cat ~= n.CONS_ID.Other, "(a scan before the game answers leaves it waiting, not settled)")
	check(n.pendingIDs[159] and st.requests[159] == 1, "the bags wait on the drink by its ID, its data asked for once (" .. tostring(st.requests[159]) .. ")")
	zero(st)
	for i = 1, 50 do M.fire("GET_ITEM_INFO_RECEIVED", 61000 + i, true); M.runTimers() end
	check(st.scans == 0, "meanwhile 50 other items' data: no rescan (" .. st.scans .. ")")
	st.waitingAnswer(); frames(M, 10)
	check(recOf(n, 159).cat == n.CONS_ID.Drink and (st.requests[159] or 0) <= 1, "a use spell that comes with the game's answer: filed as Drink, asked for once (" .. tostring(recOf(n, 159).cat) .. ")")
	-- the game sends nothing for data it already had: settled after USE_SETTLE seconds, at the next scan
	n, M, st = boot({ split = true, silent = true })
	n.USE_SETTLE = 0; n:Scan(); frames(M, 6)
	check(recOf(n, 4540).cat == n.CONS_ID.Other, "no answer from the game: settled after a few seconds all the same")
	check((n.errors or 0) == 0, "no errors")
	-- (beta3, as Shweep's game showed it on 5 Dec) the game silent and the bread still waiting, the bags open: a vendor's
	-- 50 items' data arriving rescans and redraws nothing (on 2.1.0 each one did)
	n, M, st = boot({ split = true, silent = true })
	n.USE_SETTLE = 1e9; n.Window:Show(); frames(M, 6)
	check(n.pendingIDs[4540] and st.requests[4540] == 1, "(set up: the game silent, the bags wait on the bread, asked for once)")
	zero(st)
	for i = 1, 50 do M.fire("GET_ITEM_INFO_RECEIVED", 19100 + i, true); M.runTimers() end
	frames(M, 3)
	check(st.scans == 0 and st.refreshes == 0 and (st.requests[4540] or 0) == 0, "the game silent, 50 other items' data: no rescan, no redraw, not asked again (" .. st.scans .. ", " .. st.refreshes .. ")")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Other items' data arriving (a vendor loading its wares) while the bags wait on one item
------------------------------------------------------------------------
do
	local n, M, st = boot({ items = { BOOTS, CLOTH }, uncached = { [7001] = true } })
	n.Window:Show(); frames(M, 6)
	check(n.pendingInfo and n.pendingIDs[7001], "(set up: the bags wait on the boots, whose data hasn't come)")
	zero(st)
	for i = 1, 100 do M.fire("GET_ITEM_INFO_RECEIVED", 60000 + i, true); M.runTimers() end
	frames(M, 3)
	check(st.scans == 0 and st.refreshes == 0, "100 other items' data arriving: no rescan, no redraw (" .. st.scans .. ", " .. st.refreshes .. ")")
	M.uncached[7001] = nil
	M.fire("GET_ITEM_INFO_RECEIVED", 7001, true); frames(M, 6)
	check(st.scans >= 1 and not n.pendingInfo and recOf(n, 7001).name == "Sturdy Boots", "the boots' own data: one rescan, and they are read")
	check(next(n.pendingIDs) == nil, "and the bags wait on nothing now")
	-- something else waiting later: the boots' data arriving again (another addon asked) rescans nothing
	M.uncached[2589] = true; n:Scan(); frames(M, 3)
	check(n.pendingIDs[2589] and not n.pendingIDs[7001], "(set up: the bags wait on the cloth now, not the boots)")
	zero(st)
	M.fire("GET_ITEM_INFO_RECEIVED", 7001, true); frames(M, 3)
	check(st.scans == 0, "the boots' data again: no rescan (" .. st.scans .. ")")
	M.uncached[2589] = nil
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Tooltip news while an item's tooltip never fills in (the Unusable Item Overlay)
------------------------------------------------------------------------
do
	local reads = {}
	_G.C_TooltipInfo = { GetHyperlink = function(link)
		local id = tonumber(tostring(link):match("item:(%d+)"))
		reads[id] = (reads[id] or 0) + 1
		if id == 7001 then return { lines = { { leftText = "Sturdy Boots" } } } end   -- never more than its name
		return { lines = { { leftText = "x" }, { leftText = "y" } } }
	end }
	local n, M, st = boot({ items = { BOOTS, CLOTH, deep(BOOTS) }, prof = { unusableOverlay = true } })
	n.Window:Show(); frames(M, 6)
	local U = n.Usability
	check(U.Unknown()[7001], "(set up: the boots' tooltip is unread)")
	local decorated = 0
	local realDecorate = U.Decorate
	U.Decorate = function(self, b, rec) decorated = decorated + 1; return realDecorate(self, b, rec) end
	reads[7001] = 0
	-- the clock standing still: however much news comes, one pass
	local realTime = _G.GetTime
	local frozen = realTime(); _G.GetTime = function() return frozen end
	for _ = 1, 50 do M.fire("TOOLTIP_DATA_UPDATE", 1); M.runTimers() end
	check((U.Tries()[7001] or 0) == 1, "50 tooltip news in the same moment: one pass (" .. tostring(U.Tries()[7001]) .. ")")
	_G.GetTime = realTime
	for _ = 1, 200 do M.fire("TOOLTIP_DATA_UPDATE", 1); M.runTimers() end
	check(reads[7001] <= U.NEWS_TRIES * 3 and decorated <= U.NEWS_TRIES * 3, ("200 tooltip news: the boots read %d times, %d buttons redecorated (at most %d tries)"):format(reads[7001], decorated, U.NEWS_TRIES))
	local passes = U.Tries()[7001] or 0
	check(passes >= 1 and passes <= U.NEWS_TRIES + 1, "a few passes, then it is left (" .. passes .. ")")
	decorated, reads[7001] = 0, 0
	for _ = 1, 50 do M.fire("TOOLTIP_DATA_UPDATE", 1); M.runTimers() end
	check(decorated == 0 and reads[7001] == 0, "after its tries, tooltip news costs nothing")
	M.timers = {}
	local t = _G.GetTime; _G.GetTime = function() return 99999 end   -- (long after the last pass)
	M.fire("TOOLTIP_DATA_UPDATE", 1)
	_G.GetTime = t
	check(#(M.timers or {}) == 0, "not even a pass is queued, however long after")
	M.fire("GET_ITEM_INFO_RECEIVED", 7001, true); frames(M, 3)
	check(U.Tries()[7001] == nil, "its own data arriving gives it fresh tries")
	_G.C_TooltipInfo = nil
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. The version and the changelog
------------------------------------------------------------------------
do
	local f = io.open("BagSmith/BagSmith.toc"); local toc = f:read("*a"); f:close()
	local ver = toc:match("## Version: ([^\n]+)\n") or ""
	check(ver == "2.2.0" or ver:match("^2%.2%.0%-beta%d+$") ~= nil or (tonumber(ver:match("^2%.(%d+)%.")) or 0) * 100 + (tonumber(ver:match("^2%.%d+%.(%d+)")) or 0) > 200, "the TOC says 2.2.0-beta3 or later in 2.2.0: " .. ver)   -- (by design since 2.2.0-beta4: the version moves on)   -- (by design since 2.2.1-beta1: a later version passes too)
	f = io.open("BagSmith/CHANGELOG.md"); local log = f:read("*a"); f:close()
	local sec = ("\n" .. log):match("\n## 2%.2%.0\n(.-)\n## 2%.1%.0\n") or ""   -- (by design since 2.2.1-beta1: the 2.2.1 hotfix goes above 2.2.0)
	local fixed = (sec:match("\nFixed:\n(.*)$") or ""):gsub("%s+", " ")
	check(fixed:find("vendor or the auction house", 1, true) ~= nil and fixed:find("Split Consumables by Type", 1, true) ~= nil, "2.2.0's Fixed list tells of the fix")
	check(not sec:find("\226\128\148", 1, true) and not log:find("\n## 2%.1%.1\n"), "no em dash, and no 2.1.1 section (it was never released)")
end
