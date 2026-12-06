-- ======== The idle soak (since 2.3.0-beta1) ========
-- BagSmith left open with nothing changing must cost nothing: no rescans, no redraws, and only a bounded number of
-- buttons redecorated. Two releases broke this in ways only a player's game showed: 2.1.0 (a vendor's items' data
-- rescanning the bags; a Food & Drink item with no use spell asked for on every scan; every tooltip news redecorating
-- every button while one tooltip stayed unread: fixed in 2.2.0-beta3) and 2.2.0 (a scrollbar flipping on each redraw
-- and the redraw it asked for counting as a change: fixed in 2.2.1-beta1). The soak that found the first, run by hand
-- for 2.2, is a permanent set here.
-- The bags open at a vendor, in both skins, through the setups that mattered: the defaults, Split Consumables by Type,
-- a Consumable rule, Usable by Me, an item whose tooltip never fills in, an item whose data never loads, the bank open,
-- both helpers on, and all of them at once (List view, and Icons in Compact View). A price addon is installed in every
-- run, so every redraw prices the section headers (2.3.0-beta1: AH on section headers whenever a price addon is
-- installed). Then everyday events every frame for 60 frames, two ways:
--   game:   as the maintainer's checks in game showed it (5 Dec): the game sends no GET_ITEM_INFO_RECEIVED when asked
--           for an item it already holds, and pointing at things sends no tooltip news; a vendor's own wares arriving
--           still do (items the game didn't hold).
--   stress: the mock's harsher old behaviour: every ask for an item's data answered the next frame, tooltip news every
--           frame, and a vendor's wares arriving every frame.
local SPELLS = { [159] = "Drink", [4540] = "Food" }
local ITEMS = {
	{ 0, 1, { id = 159, name = "Refreshing Spring Water", q = 1, count = 5, class = 0, subclass = 5, price = 1 } },
	{ 0, 2, { id = 4540, name = "Tough Hunk of Bread", q = 1, count = 5, class = 0, subclass = 5, price = 1 } },
	{ 0, 3, { id = 4541, name = "Odd Snack", q = 1, count = 2, class = 0, subclass = 5, price = 1 } },   -- no use spell, ever
	{ 0, 4, { id = 858, name = "Lesser Healing Potion", q = 1, count = 3, class = 0, subclass = 1, price = 5 } },
	{ 0, 5, { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 2, type = "Armor", sub = "Leather", price = 452, ilvl = 23, equip = "INVTYPE_FEET" } },
	{ 0, 6, { id = 7002, name = "Worn Dagger", q = 2, count = 1, class = 2, subclass = 15, price = 800, ilvl = 33, equip = "INVTYPE_WEAPON" } },
	{ 0, 7, { id = 2589, name = "Linen Cloth", q = 1, count = 20, class = 7, subclass = 5, price = 13 } },
	{ 0, 8, { id = 3300, name = "Rabbit's Foot", q = 0, count = 1, class = 15, subclass = 0, price = 4 } },
	{ 0, 9, { id = 5000, name = "Quest Thing", q = 1, count = 1, class = 12, subclass = 0, price = 0, quest = true } },
	{ 0, 10, { id = 7003, name = "Bound Bracers", q = 2, count = 1, class = 4, subclass = 1, price = 120, ilvl = 20, equip = "INVTYPE_WRIST", bound = true } },
	{ -1, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 10, class = 7, subclass = 5, price = 13 } },
	{ -1, 2, { id = 2592, name = "Wool Cloth", q = 1, count = 4, class = 7, subclass = 5, price = 33 } },
	{ -1, 3, { id = 4541, name = "Odd Snack", q = 1, count = 1, class = 0, subclass = 5, price = 1 } },
}
local PRICES = { [159] = 20, [4540] = 15, [858] = 60, [7002] = 1500, [2589] = 25, [2592] = 70, [7001] = 900 }
local FOOD = { id = "c1", name = "Food", rules = { mode = "all", rows = { { k = "cons", v = { "Food" } } } } }
local MINE = { id = "c2", name = "Mine", rules = { mode = "all", rows = { { k = "usable", v = { "yes" } } } } }
-- profile: settings; how: unread (the boots' tooltip never fills in), uncached (the dagger's data never loads), bank
local SETUPS = {
	{ "the defaults", {}, {} },
	{ "Split Consumables by Type", { splitCons = true }, {} },
	{ "a Consumable rule", { customSections = { FOOD } }, {} },
	{ "Usable by Me", { customSections = { MINE } }, {} },
	{ "an unread tooltip", {}, { unread = true } },
	{ "an item whose data never loads", {}, { uncached = true } },
	{ "the bank open", {}, { bank = true } },
	{ "both helpers on", { deEnabled = true, makeRoom = true }, {} },
	{ "all of them", { splitCons = true, customSections = { FOOD, MINE }, deEnabled = true, makeRoom = true }, { unread = true, uncached = true, bank = true } },
	{ "all of them, Icons in Compact View", { view = "icons", bankView = "icons", compactCategories = true, splitCons = true, customSections = { FOOD, MINE }, deEnabled = true, makeRoom = true },
		{ unread = true, uncached = true, bank = true } },
}
local function deep(t) if type(t) ~= "table" then return t end local c = {}; for k, v in pairs(t) do c[k] = deep(v) end; return c end

local function boot(skin, prof, how, mode)
	package.loaded.mock = nil
	local M = require("mock")
	for _, it in ipairs(ITEMS) do M.put(it[1], it[2], deep(it[3])) end
	if how.uncached then M.uncached[7002] = true end
	local st = { asked = {}, prices = 0 }
	C_Item.GetItemSpell = function(id) local s = SPELLS[id]; if s then return s, 100 + id end end
	C_Item.RequestLoadItemDataByID = function(id)
		st.asked[id] = (st.asked[id] or 0) + 1
		-- game: nothing for an item the game holds, and the dagger never loads; stress: answered the next frame
		if mode == "stress" and not M.uncached[id] then C_Timer.After(0, function() M.fire("GET_ITEM_INFO_RECEIVED", id, true) end) end
	end
	-- the boots' tooltip never fills in (the Unusable Item Overlay and Usable by Me wait on it)
	_G.C_TooltipInfo = { GetHyperlink = function(link)
		local id = tonumber(tostring(link):match("item:(%d+)"))
		if how.unread and id == 7001 then return { lines = { { leftText = "Sturdy Boots" } } } end
		return { lines = { { leftText = "a" }, { leftText = "b" } } }
	end }
	-- a price addon: the section headers price every redraw
	_G.BlackthornesTS_API, _G.TSM_API = nil, nil
	_G.Auctionator = { API = { v1 = {
		GetAuctionPriceByItemLink = function(_, link) st.prices = st.prices + 1; return PRICES[tonumber(tostring(link):match("item:(%d+)"))] end,
		GetAuctionPriceByItemID = function(_, id) st.prices = st.prices + 1; return PRICES[id] end,
		GetAuctionAgeByItemLink = function() return 1 end, GetAuctionAgeByItemID = function() return 1 end } } }
	local p = { skin = skin }
	for k, v in pairs(deep(prof)) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "9.9.9" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); for _ = 1, 4 do M.runTimers() end
	return n, M, st
end
local function frame(M) M.tick(); M.runTimers() end
-- everyday events, the same every frame (f: the frame's number)
local EVERYDAY = { "BAG_UPDATE_COOLDOWN", "CURSOR_CHANGED", "CURSOR_UPDATE", "SPELL_UPDATE_COOLDOWN", "UNIT_AURA", "UPDATE_MOUSEOVER_UNIT",
	"PLAYER_TARGET_CHANGED", "MERCHANT_UPDATE", "CURRENCY_DISPLAY_UPDATE", "MODIFIER_STATE_CHANGED", "UNIT_SPELLCAST_SUCCEEDED" }
local function everyday(M, f, mode)
	for _, ev in ipairs(EVERYDAY) do
		if ev == "UNIT_AURA" then M.fire(ev, "player")
		elseif ev == "UNIT_SPELLCAST_SUCCEEDED" then M.fire(ev, "player", "Cast-" .. f, 1459)   -- (a buff, not a disenchant)
		elseif ev == "MODIFIER_STATE_CHANGED" then M.fire(ev, "LSHIFT", f % 2)
		else M.fire(ev) end
	end
	-- a vendor's wares arriving (items the game didn't hold): in the game too
	M.fire("GET_ITEM_INFO_RECEIVED", 70000 + f, true)
	if mode == "stress" then
		M.fire("TOOLTIP_DATA_UPDATE", f)
		M.fire("GET_ITEM_INFO_RECEIVED", 71000 + f, true)
	end
end

local FRAMES = 60
local function soak(skin, setup, mode, control)
	local name, prof, how = setup[1], setup[2], setup[3]
	local tag = skin .. ", " .. name .. ", " .. mode
	local n, M, st = boot(skin, prof, how, mode)
	-- the bags open at a vendor (and the bank, when the setup says so)
	if how.bank then M.fire("BANKFRAME_OPENED"); frame(M) end
	M.fire("MERCHANT_SHOW"); n.Window:Show()
	for _ = 1, 12 do frame(M) end
	local V, B = n.Window.main, n.Window.bank
	for _, W in ipairs({ V, how.bank and B or nil }) do W.frame.IsMouseOver = function() return false end end
	check(V.frame:IsShown() and (not how.bank or (B and B.frame:IsShown() and not B:IsCached())), tag .. ": (set up: the bags open" .. (how.bank and ", and the bank" or "") .. ")")
	-- the header path runs: a section header shows its AH total
	local priced = false
	for _, h in ipairs(V.used or {}) do if h.laneId and h:IsShown() and h.showAH then priced = true end end
	check(priced and n.AH:Available(), tag .. ": (set up: a price addon, the section headers show AH)")
	-- settled: what opening asked for has been answered
	for _ = 1, 12 do everyday(M, 0, mode); frame(M) end
	-- count from here: everything that scans, redraws or redecorates
	local c = { scan = 0, refresh = 0, deco = 0 }
	local realScan = n.Scan
	n.Scan = function(...) c.scan = c.scan + 1; return realScan(...) end
	local realRefresh = n.View.Refresh
	n.View.Refresh = function(self, ...) c.refresh = c.refresh + 1; return realRefresh(self, ...) end
	local U = n.Usability
	local realDeco = U.Decorate
	U.Decorate = function(self, ...) c.deco = c.deco + 1; return realDeco(self, ...) end
	-- the buttons that tooltip news may redecorate: those showing an item whose tooltip is still unread, each up to
	-- U.NEWS_TRIES times
	local unread = 0
	n.Buttons:EachLive(function(b) local r = b.hasItem and b.rec; if r and U.Unknown()[tonumber(r.itemID)] then unread = unread + 1 end end)
	local prices0, asked0 = st.prices, st.asked[7002] or 0
	for f = 1, FRAMES do everyday(M, f, mode); frame(M) end
	n.Scan, n.View.Refresh, U.Decorate = realScan, realRefresh, realDeco
	check(c.scan == 0, tag .. ": no rescans in " .. FRAMES .. " frames (" .. c.scan .. ")")
	check(c.refresh == 0, tag .. ": no redraws in " .. FRAMES .. " frames (" .. c.refresh .. ")")
	check(st.prices == prices0, tag .. ": and no prices asked (" .. (st.prices - prices0) .. ")")
	local bound = mode == "stress" and unread * U.NEWS_TRIES or 0
	check(c.deco <= bound, tag .. ": decorations bounded (" .. c.deco .. ", at most " .. bound .. ")")
	if how.unread then check(unread >= 1, tag .. ": (set up: the boots' tooltip unread)") end
	if how.uncached then
		check(n.pendingIDs and n.pendingIDs[7002], tag .. ": (the dagger is still waited on)")
		check((st.asked[7002] or 0) == asked0, tag .. ": its data not asked for again while nothing changes (" .. ((st.asked[7002] or 0) - asked0) .. ")")
	end
	-- the control: a real change (an item sold) is seen, so the counts above count
	if control then
		n.Scan = function(...) c.scan = c.scan + 1; return realScan(...) end
		n.View.Refresh = function(self, ...) c.refresh = c.refresh + 1; return realRefresh(self, ...) end
		M.bags[0][8] = nil; M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED")
		for _ = 1, 6 do frame(M) end
		n.Scan, n.View.Refresh = realScan, realRefresh
		check(c.scan >= 1 and c.refresh >= 1, tag .. ": (control: an item sold is rescanned and redrawn: " .. c.scan .. ", " .. c.refresh .. ")")
	end
	check((n.errors or 0) == 0, tag .. ": no errors")
	return c
end

-- Each setup in both ways, the skins taking turns; everything at once in both skins
for i, setup in ipairs(SETUPS) do
	local skins = setup[1]:find("^all of them") and { "modern", "classic" } or { i % 2 == 1 and "modern" or "classic" }
	for _, skin in ipairs(skins) do
		for _, mode in ipairs({ "game", "stress" }) do soak(skin, setup, mode, i == 1 or i == #SETUPS) end
	end
end
