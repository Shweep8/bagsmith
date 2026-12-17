-- ======== 2.3.0-beta1: AH on section headers (the maintainer's pick "A", 5 Dec) ========
-- Until 2.2.1 a section header showed its AH total only while a price addon was installed AND that window's AH Price
-- column was on; the default columns leave it out, so most players with a price addon saw only V on their headers.
-- Now every section header shows AH whenever a price addon is installed (ns.AH:Available()), in every window (the
-- bags, the bank, Global Inventory, another character's bags), in List and Icons view, in Full Width, Split View and
-- Compact View (its coin, with the values on hover), whatever the window's columns. Show Section Values off still
-- hides every header's values (the name's hover shows them). "AH: -" on a section with nothing to sell there stays
-- (his word: "I rather keep showing it"). The section name's hover agrees with the header. The AH Price column itself
-- is unchanged, a List view choice.
-- The cost, agreed with him: every price-addon user now pays for the section totals on every redraw, so a redraw asks
-- the price addon at most once per item (Core/AH.lua, AH:BeginPass), shared by the headers, the column, the Total
-- row and a sort by AH Price; a new redraw asks again (prices change when a scan finishes).
local function deep(t) if type(t) ~= "table" then return t end local c = {}; for k, v in pairs(t) do c[k] = deep(v) end; return c end
local function idOf(link) return tonumber(tostring(link):match("item:(%d+)")) end
-- what Auctionator has: copper per item (the quest item and the boots, soulbound, have none to use)
local PRICES = { [2589] = 25, [2592] = 60, [858] = 40, [4306] = 150, [7001] = 9000 }
local BAGS = {
	{ 0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 10, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 } },
	{ 0, 2, { id = 2592, name = "Wool Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 33 } },
	{ 0, 3, { id = 858, name = "Lesser Healing Potion", q = 1, count = 3, class = 0, subclass = 1, price = 5 } },
	{ 0, 4, { id = 5000, name = "Quest Thing", q = 1, count = 1, class = 12, subclass = 0, price = 0, quest = true } },
	{ 0, 5, { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 2, type = "Armor", sub = "Leather", price = 452, ilvl = 23, equip = "INVTYPE_FEET", bound = true } },
	{ -1, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 4, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 } },
	{ -1, 2, { id = 4306, name = "Silk Cloth", q = 1, count = 2, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 38 } },
}
-- o: skin, layout ("list", "full", "split", "compact"), ah (false: no price addon), prof (more settings), w (width)
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0] = 16
	for _, b in ipairs(BAGS) do M.put(b[1], b[2], deep(b[3])) end
	local st = { link = {}, id = {}, prices = deep(PRICES) }
	_G.BlackthornesTS_API, _G.TSM_API = nil, nil
	if o.ah == false then
		_G.Auctionator = nil
	else
		_G.Auctionator = { API = { v1 = {
			GetAuctionPriceByItemLink = function(_, link) local id = idOf(link); st.link[id] = (st.link[id] or 0) + 1; return st.prices[id] end,
			GetAuctionPriceByItemID = function(_, id) st.id[id] = (st.id[id] or 0) + 1; return st.prices[id] end,
			GetAuctionAgeByItemLink = function() return 1 end, GetAuctionAgeByItemID = function() return 1 end } } }
	end
	local layout = o.layout or "list"
	local p = { skin = o.skin or "modern", sizeMode = "fixed", fixW = o.w or 720, recentSection = false, mergeStacks = false, bankMerge = false }
	p.view = layout == "list" and "list" or "icons"
	p.bankView = p.view
	p.splitView = layout == "split"
	p.compactCategories = layout == "compact"
	for k, v in pairs(o.prof or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "9.9.9" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); M.runTimers(); M.runTimers()
	local V = n.Window.main
	V.frame.IsMouseOver = function() return false end
	st.zero = function() st.link, st.id = {}, {} end
	return n, M, V, st
end
local function headers(V)
	local out = {}
	for _, h in ipairs(V.used or {}) do if h.laneId and h.text and h:IsShown() and h.laneId ~= "~recent" then out[#out + 1] = h end end
	return out
end
local function header(V, label)
	for _, h in ipairs(headers(V)) do if h.text:GetText() == label then return h end end
end
-- what a header shows on the right, and its V and AH: "words", "stacked", "coin" or "none"
local function shows(h)
	if h.valCoin and h.valCoin:IsShown() then return "coin", h.valCoin.v, h.valCoin.ah end
	if h.vAmt:IsShown() or h.vLabel:IsShown() then return "stacked", h.vAmt:GetText(), (h.aAmt:IsShown() and h.aLabel:IsShown()) and h.aAmt:GetText() or nil end
	local t = h.sub:IsShown() and (h.sub:GetText() or "") or ""
	local v, a = t:match("^V: (.-), AH: (.*)$")
	if v then return "words", v, a end
	v = t:match("^V: (.*)$")
	if v then return "words", v, nil end
	return "none"
end
local function hover(f)
	GameTooltip:Hide(); GameTooltip.lines = {}
	f.scripts.OnEnter(f)
	local text = GameTooltip.shown and table.concat(GameTooltip.lines or {}, "\n") or ""
	GameTooltip:Hide()
	return text
end
local function has(text, line) return ("\n" .. text .. "\n"):find("\n" .. line .. "\n", 1, true) ~= nil end
local AH_HELP = "AH: the total from Auctionator. Items it hasn't priced are left out."

-- each section's values, as the header shows them, and the name's hover: one window
-- want: { [label] = { v, ah } } (ah nil: no AH at all); coin: the layout shows the coin
local function checkWindow(n, V, tag, want, coin)
	local money = function(c) return c == "-" and "-" or n.Money(c) end
	local count = 0
	for label, w in pairs(want) do
		local h = header(V, label)
		check(h ~= nil, tag .. ": (set up: a " .. label .. " section)")
		if h then
			count = count + 1
			local form, v, ah = shows(h)
			local wantAH = w[2] ~= nil and money(w[2]) or nil
			check(form ~= "none", tag .. ", " .. label .. ": the header shows its values (" .. form .. ")")
			if coin then check(form == "coin", tag .. ", " .. label .. ": Compact View: the coin (" .. form .. ")") end
			check(v == money(w[1]), tag .. ", " .. label .. ": V " .. tostring(v) .. " (" .. money(w[1]) .. ")")
			check(ah == wantAH, tag .. ", " .. label .. ": AH " .. tostring(ah) .. " (" .. tostring(wantAH) .. ")")
			-- the coin's own hover: the same values
			if form == "coin" then
				local tip = hover(h.valCoin)
				check(has(tip, "V: " .. money(w[1])), tag .. ", " .. label .. ": hovering the coin shows V")
				if wantAH then check(has(tip, "AH: " .. wantAH), tag .. ", " .. label .. ": hovering the coin shows AH " .. wantAH)
				else check(not tip:find("AH", 1, true), tag .. ", " .. label .. ": hovering the coin: no AH line") end
			end
			-- the section name's hover agrees: in Compact View its values; otherwise the help line for each value
			local tip = hover(h)
			if form == "coin" then
				check(has(tip, "V: " .. money(w[1])), tag .. ", " .. label .. ": the name's hover shows V")
				if wantAH then check(has(tip, "AH: " .. wantAH), tag .. ", " .. label .. ": the name's hover shows AH " .. wantAH)
				else check(not tip:find("AH", 1, true), tag .. ", " .. label .. ": the name's hover: no AH") end
			else
				check(tip:find("Vendor (V)", 1, true) ~= nil, tag .. ", " .. label .. ": the name's hover explains V")
				if wantAH then check(has(tip, AH_HELP), tag .. ", " .. label .. ": the name's hover explains AH, as the header shows it")
				else check(not tip:find("AH", 1, true), tag .. ", " .. label .. ": the name's hover says nothing of AH (" .. tip:gsub("\n", " | ") .. ")") end
			end
		end
	end
	return count
end
-- the bags: Trade Goods (10 linen 25c, 5 wool 60c), Consumables (3 potions 40c), Gear (soulbound boots: nothing to
-- sell at the auction house), Quest (a quest item Auctionator has no price for)
local BAGS_WANT = { ["Trade Goods"] = { 295, 550 }, ["Consumables"] = { 15, 120 }, ["Gear"] = { 452, "-" }, ["Quest"] = { "-", "-" } }
local BANK_WANT = { ["Trade Goods"] = { 128, 400 } }
local function noAH(want) local o = {}; for k, w in pairs(want) do o[k] = { w[1] } end return o end
local LAYOUTS = { "list", "full", "split", "compact" }

------------------------------------------------------------------------
-- 1. A price addon, and no AH Price column: AH on every header, the bags and the bank, every layout, both skins
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, layout in ipairs(LAYOUTS) do
		local tag = skin .. ", " .. layout
		local n, M, V = boot({ skin = skin, layout = layout })
		check(n.AH:Available() and not n.IndexOf(n.db.cols, "ah") and not n.IndexOf(n.db.bankCols, "ah"), tag .. ": (set up: Auctionator, and neither window has the AH Price column)")
		check(checkWindow(n, V, tag .. ", the bags", BAGS_WANT, layout == "compact") == 4, tag .. ": (four sections read)")
		M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
		local B = n.Window.bank
		check(B and B.frame:IsShown() and not B:IsCached(), tag .. ": (set up: the bank open)")
		checkWindow(n, B, tag .. ", the bank", BANK_WANT, layout == "compact")
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end

------------------------------------------------------------------------
-- 2. No price addon: V only, everywhere, and nothing about AH on hover
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, layout in ipairs(LAYOUTS) do
		local tag = skin .. ", " .. layout .. ", no price addon"
		local n, M, V = boot({ skin = skin, layout = layout, ah = false, prof = { cols = { "c", "t", "v", "ah" }, bankCols = { "c", "t", "v", "ah" } } })
		check(not n.AH:Available(), tag .. ": (set up: no price source, the AH Price column ticked all the same)")
		checkWindow(n, V, tag .. ", the bags", noAH(BAGS_WANT), layout == "compact")
		for _, h in ipairs(headers(V)) do check(not h.showAH and not (h.aAmt:IsShown() or h.aLabel:IsShown()), tag .. ", " .. h.text:GetText() .. ": no AH on the header") end
		M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
		checkWindow(n, n.Window.bank, tag .. ", the bank", noAH(BANK_WANT), layout == "compact")
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end

------------------------------------------------------------------------
-- 3. Show Section Values off: no values on any header; the name's hover still shows V and AH
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, layout in ipairs(LAYOUTS) do
		local tag = skin .. ", " .. layout .. ", Show Section Values off"
		local n, M, V = boot({ skin = skin, layout = layout, prof = { sectionValues = false } })
		M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
		for _, W in ipairs({ { V, "the bags", BAGS_WANT }, { n.Window.bank, "the bank", BANK_WANT } }) do
			local hs = headers(W[1])
			check(#hs >= 1, tag .. ", " .. W[2] .. ": (set up: sections)")
			for _, h in ipairs(hs) do
				local form = shows(h)
				check(form == "none" and not h.sub:IsShown(), tag .. ", " .. W[2] .. ", " .. h.text:GetText() .. ": no values on the header, no words and no coin (" .. form .. ")")
			end
			for label, w in pairs(W[3]) do
				local h = header(W[1], label)
				local tip = h and hover(h) or ""
				check(has(tip, "V: " .. (w[1] == "-" and "-" or n.Money(w[1]))) and has(tip, "AH: " .. (w[2] == "-" and "-" or n.Money(w[2]))), tag .. ", " .. W[2] .. ", " .. label .. ": hovering its name shows V and AH (" .. tip:gsub("\n", " | ") .. ")")
			end
		end
		-- on again, without a reload: AH back on the headers
		n:Set("sectionValues", true); M.runTimers()
		checkWindow(n, V, tag .. ", then on again", BAGS_WANT, layout == "compact")
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end

------------------------------------------------------------------------
-- 4. "AH: -" for a section with nothing to sell there, in each header format
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	-- one line, stacked, the coin: one header's name made longer and longer (the mock's text is 6 px a letter, so a long
	-- name stands in for a narrow column) moves every header through the three; the Quest item has no price, the boots
	-- are soulbound
	local n, M, V = boot({ skin = skin })
	local W
	for _, h in ipairs(headers(V)) do
		local real = h.text.GetStringWidth
		h.text.GetStringWidth = function(self) if W and self:GetText() == "Consumables" then return W end return real(self) end
	end
	local seen = {}
	for w = 0, 900, 20 do
		W = w; V:Refresh(true)
		local form = shows(header(V, "Trade Goods"))
		seen[form] = true
		for _, label in ipairs({ "Quest", "Gear" }) do
			local h = header(V, label)
			local f, _, ah = shows(h)
			check(ah == "-", skin .. ", a name " .. w .. " px long (" .. f .. "): " .. label .. " shows AH: - (" .. tostring(ah) .. ")")
			if f == "coin" then check(has(hover(h.valCoin), "AH: -"), skin .. ", " .. w .. " px (coin): " .. label .. "'s coin says AH: -") end
		end
	end
	-- (by design since 2.7.2-beta2, Shweep: "build the values line under the name": the longest names now put the
	-- values on a line of their own under the name, in the same words as one line; the coin is for a column too narrow
	-- for even that line, which the line itself made longer than the header stands in for)
	check(seen.words and seen.stacked and not seen.coin, skin .. ": (the names gave one line, stacked, and the line under the name)")
	header(V, "Consumables").sub.GetStringWidth = function() return 900 end
	V:Refresh(true)
	check(shows(header(V, "Trade Goods")) == "coin", skin .. ": (and with no room for that line either: the coin)")
	for _, label in ipairs({ "Quest", "Gear" }) do
		local h = header(V, label)
		local f, _, ah = shows(h)
		check(f == "coin" and ah == "-" and has(hover(h.valCoin), "AH: -"), skin .. ", the coin: " .. label .. "'s says AH: - (" .. tostring(f) .. ", " .. tostring(ah) .. ")")
	end
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. Global Inventory and another character's bags (read only), whatever their columns
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, V = boot({ skin = skin })
	n:SaveCache()
	-- Global Inventory, its AH Price column unticked in Global Columns
	local G = n.Inventory:Settings()
	local i = n.IndexOf(G.cols, "ah")
	while i do table.remove(G.cols, i); i = n.IndexOf(G.cols, "ah") end
	V:SetGlobal(true); M.runTimers(); M.runTimers()
	check(n.ui.global and V:IsCached() and not n.IndexOf(V:Pref("cols"), "ah"), skin .. ": (set up: Global Inventory, without the AH Price column)")
	checkWindow(n, V, skin .. ", Global Inventory", { ["Trade Goods"] = { 295, 550 }, ["Consumables"] = { 15, 120 } })
	V:SetGlobal(false); M.runTimers(); M.runTimers()
	-- another character's bags: a saved copy of these bags under another name
	local mine = BagSmithDB.cache[n:CharKey()]
	check(mine and mine.items and #mine.items >= 5, skin .. ": (set up: these bags saved)")
	local alt = deep(mine)
	alt.name, alt.guid = "Altrin", "Player-1-ALT00000"
	BagSmithDB.cache["Altrin - " .. mine.realm] = alt
	V:SetOwner("Altrin - " .. mine.realm); M.runTimers(); M.runTimers()
	check(n.ui.owner == "Altrin - " .. mine.realm and V:IsCached(), skin .. ": (set up: viewing Altrin's bags, read only)")
	checkWindow(n, V, skin .. ", another character's bags", BAGS_WANT)
	V:SetOwner(nil); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. One redraw, one ask per item: the memo
------------------------------------------------------------------------
local SELLABLE = { 2589, 2592, 858 }
do
	-- the AH Price column on (List view, wide enough to show it), the headers, and a sort by AH Price
	local n, M, V, st = boot({ w = 1400, prof = { cols = { "c", "t", "bd", "v", "ah" } } })
	local plan = V:ColumnPlan()
	local inPlan = false
	for _, col in ipairs(plan) do if col.key == "ah" then inPlan = true end end
	check(inPlan, "(set up: the AH Price column shows)")
	local function rowAH(id)
		for _, b in ipairs(V.used or {}) do if b.rec and b.rec.itemID == id and b.colAH and b:IsShown() then return b.colAH:GetText() end end
	end
	check(rowAH(2589) == n.Money(250), "(set up: the column shows the linen's price: " .. tostring(rowAH(2589)) .. ")")
	n:SortByColumn(V.st, "ah"); M.runTimers()
	check(n:ActiveColSort(V.st, V) and n:ActiveColSort(V.st, V).key == "ah", "(set up: sorted by AH Price)")
	st.zero()
	V:Refresh(true)
	for _, id in ipairs(SELLABLE) do
		check((st.link[id] or 0) == 1, "one redraw with the column, the headers and the sort: item " .. id .. " asked once (" .. tostring(st.link[id]) .. ")")
	end
	check((st.link[5000] or 0) == 1 and (st.id[5000] or 0) == 1, "an item with no price: asked once, by link and then by number as Auctionator's source does (" .. tostring(st.link[5000]) .. ", " .. tostring(st.id[5000]) .. ")")
	check((st.link[7001] or 0) == 0, "the soulbound boots: never asked (no AH value)")
	-- the same with the column off: still once (the headers alone)
	n:Set("cols", { "c", "t", "bd", "v" }); M.runTimers()
	st.zero()
	V:Refresh(true)
	for _, id in ipairs(SELLABLE) do check((st.link[id] or 0) == 1, "the headers alone: item " .. id .. " asked once (" .. tostring(st.link[id]) .. ")") end
	-- a redraw the window asks for itself ("layout", 2.2.1) recomputes, and asks once too
	st.zero()
	V:Refresh(true, "layout")
	for _, id in ipairs(SELLABLE) do check((st.link[id] or 0) == 1, "a self-asked redraw: item " .. id .. " asked once (" .. tostring(st.link[id]) .. ")") end
	n:Set("cols", { "c", "t", "bd", "v", "ah" }); M.runTimers()
	-- a new redraw asks again: a scan finished, a price changed
	st.prices[2589] = 99
	st.zero()
	V:Refresh(true)
	check((st.link[2589] or 0) == 1, "the next redraw asks again (" .. tostring(st.link[2589]) .. ")")
	local _, _, ah = shows(header(V, "Trade Goods"))
	check(ah == n.Money(990 + 300), "and the header shows the new price, not the last redraw's (" .. tostring(ah) .. ")")
	check(rowAH(2589) == n.Money(990), "so does the column (" .. tostring(rowAH(2589)) .. ")")
	-- nothing is remembered outside a redraw: the helpers and tooltips ask as they always have
	local rec
	for _, r in ipairs(n.items) do if r.itemID == 2589 then rec = r end end
	st.zero()
	n.AH:StackValue(rec); n.AH:StackValue(rec); n.AH:Price(rec)
	check((st.link[2589] or 0) == 3, "outside a redraw nothing is remembered: three asks, three looks (" .. tostring(st.link[2589]) .. ")")
	st.prices[2589] = 7
	check(n.AH:StackValue(rec) == 70, "and a new price is read at once outside a redraw")
	-- a redraw that fails part way: the next starts a fresh memo
	st.prices[2589] = 25
	local realLayout = V.Layout
	V.Layout = function(self, ...) realLayout(self, ...); error("a failure part way through") end
	local ok = pcall(V.Refresh, V, true)
	V.Layout = nil
	check(not ok, "(set up: a redraw that fails part way)")
	st.prices[2589] = 50
	V:Refresh(true)
	local _, _, ah2 = shows(header(V, "Trade Goods"))
	check(ah2 == n.Money(500 + 300) and rowAH(2589) == n.Money(500), "after a failed redraw, the next one reads the new price (" .. tostring(ah2) .. ")")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- every window that redraws in one go (n:RefreshViews: the bags and the bank): each redraw asks once per item
	local n, M, V, st = boot({ prof = { cols = { "c", "t", "v", "ah" }, bankCols = { "c", "t", "v", "ah" } }, w = 1400 })
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	local B = n.Window.bank
	local counts = {}
	for _, W in ipairs({ V, B }) do
		local real = W.Refresh
		W.Refresh = function(self, ...)
			local before = st.link[2589] or 0
			local r = real(self, ...)
			counts[#counts + 1] = (st.link[2589] or 0) - before
			return r
		end
	end
	st.zero()
	n:RefreshViews(true)
	check(#counts == 2 and counts[1] == 1 and counts[2] == 1, "the bags and the bank redrawn together: the linen (in both) asked once in each (" .. table.concat(counts, ", ") .. ")")
	V.Refresh, B.Refresh = nil, nil
	-- Global Inventory: its Total row, AH Price column and headers, one ask per item
	n:SaveCache()
	M.fire("BANKFRAME_CLOSED"); M.runTimers()
	n.Window:Show(); M.runTimers()
	V:SetGlobal(true); M.runTimers(); M.runTimers()
	check(V.totalRow and V.totalRow:IsShown() and V.totalRow.sums.ah > 0, "(set up: Global Inventory's Total row, with an AH total)")
	st.zero()
	V:Refresh(true)
	local most = 0
	for _, c in pairs(st.link) do most = math.max(most, c) end
	check(most == 1 and (st.link[2589] or 0) == 1, "Global Inventory, Total row, column and headers: each item asked once (at most " .. most .. ")")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the cost the memo saves: List view, the AH Price column on, 40 stacks of one cloth (the column and the header ask
	-- for each stack); one ask for them all
	local n, M, V, st = boot({ w = 1400, prof = { cols = { "c", "t", "v", "ah" } } })
	M.sizes[0] = 48
	for s = 6, 45 do M.put(0, s, { id = 2589, name = "Linen Cloth", q = 1, count = 1, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 }) end
	n:Scan(); M.runTimers(); M.runTimers()
	st.zero()
	V:Refresh(true)
	check((st.link[2589] or 0) == 1, "41 stacks of linen, the column and the header: asked once (" .. tostring(st.link[2589]) .. ")")
	local _, _, ah = shows(header(V, "Trade Goods"))
	check(ah == n.Money(50 * 25 + 300), "and the header's total counts every stack (" .. tostring(ah) .. ")")
	check((n.errors or 0) == 0, "no errors")
end
