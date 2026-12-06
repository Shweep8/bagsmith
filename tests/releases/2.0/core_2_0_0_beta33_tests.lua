-- ======== 2.0.0-beta33 (Shweep, 2 Dec: "build", on the plan answering the audit of the whole, at beta32) ========
-- The audit's three findings, all in the price sources of beta31, with their criteria:
--   BS32-01 (Medium): sorting by AH Price could mix two sources in one pass (a registered source switched off on its
--     fifth error, at once, so the comparisons after it read the next source). Now a failing source stops answering at
--     once and is switched off at the end of that frame, then everything redraws from the next source; and the AH sort
--     asks each item once. Criterion: one coherent snapshot for a pass, then a clean redraw from the new source.
--   BS32-02 (Medium): a queued update for the old source could swallow the new one's (one shared flag, the first id
--     remembered). Now a frame's reports are kept as a set, and the one refresh, when it runs, is for the source in use
--     then. Criterion: Alpha then Beta in one frame, exactly one Beta refresh and the open Loot Helper offer closed; a
--     source falling back during a refresh; rapid changes with the helpers open.
--   BS32-03 (Low): the tooltip could label one source's price with another's name (price and age asked apart, the name
--     read after both). Now one quote, AH:Quote: price, age and name from one look at one source; a registered source's
--     callback called once for both.
-- The auditor's own cases (docs/plugins/audit-2.0.0-beta32/independent-beta32.lua in the dev kit, which asserts the
-- defects) are here with the fixed result, from the same setups.
-- (by design since 2.3.2: the Loot Helper asks on its own Destroy button, not the Confirm pop-up; tests/lootask.lua stands in for its question)
local ask = dofile("tests/lootask.lua")

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	_G.Auctionator, _G.BlackthornesTS_API, _G.TSM_API = o.auctionator, nil, o.tsm
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice = nil, nil
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = profile or { skin = "modern" } }, whatsNewSeen = "2.0.0" }
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false)
	for _ = 1, 4 do M.runTimers() end
	return n, M, BagSmith.API
end
local function tick(M) for _ = 1, 5 do M.runTimers() end end
local function frame(M) M.runTimers() end
-- what the helpers are told, and how often the bags and bank redraw
local function watch(n)
	local w = { seen = {}, redraws = 0 }
	n:OnSignal("PRICE_SOURCE_CHANGED", function(now, was) w.seen[#w.seen + 1] = tostring(now) .. "<" .. tostring(was) end)
	local real = n.RefreshViews
	n.RefreshViews = function(self, ...) w.redraws = w.redraws + 1; return real(self, ...) end
	return w
end
local function tipOf(n, rec)
	local tip = { lines = {} }
	function tip:AddDoubleLine(a, b) self.lines[#self.lines + 1] = a .. " = " .. tostring(b) end
	function tip:AddLine(a) self.lines[#self.lines + 1] = a end
	n.AH:AddTooltipLines(tip, rec)
	return table.concat(tip.lines, " / ")
end
local function offer(n)
	local anchor = CreateFrame("Button", nil, UIParent); anchor:SetPoint("CENTER")
	n.MakeRoom:TryDestroy({ itemID = 11 }, anchor, "Disposable fixture", 100, "audit-valid-offer", true)
	return ask(n)
end

------------------------------------------------------------------------
-- 1. BS32-01: one source for a whole pass
------------------------------------------------------------------------
do
	-- the auditor's comparator: built, used, then the primary source's fifth error
	local n, M, api = boot()
	check(api.RegisterPriceSource("Primary prices", "a", function(d) if d.itemID == 5 then error("temporarily unavailable") end return d.itemID * 100 end)
		and api.RegisterPriceSource("Fallback prices", "b", function(d) return (100 - d.itemID) * 100 end), "(setup) two sources, opposite orders")
	tick(M)
	local w = watch(n)   -- (registered with no price addon installed, the primary was announced as the source: not counted)
	local cmp = n:CurrentSorter({ colSort = { key = "ah", dir = "asc" } })
	local a, b = { itemID = 1, name = "A" }, { itemID = 2, name = "B" }
	check(cmp(a, b) and not cmp(b, a), "the primary's order: A before B")
	local before = #M.log
	for _ = 1, 5 do n.AH:Price({ itemID = 5 }) end
	check(n.AH:Source() == "x:a" and n.AH:Price({ itemID = 1 }) == nil and n.AH:Price({ itemID = 2 }) == nil, "the fifth error: the primary stops answering at once, and is still the source until the frame ends")
	check(#w.seen == 0 and #M.log == before, "nothing told and nothing said yet")
	check(cmp(a, b) and not cmp(b, a), "the comparator already made keeps one order (each item asked once)")
	frame(M)
	check(n.AH:Source() == "x:b" and n.AH:Price({ itemID = 1 }) == 9900, "at the frame's end: the fallback is the source")
	check(#w.seen == 1 and w.seen[1] == "x:b<x:a" and w.redraws >= 1, "the helpers are told once, and the bags and bank redraw: " .. table.concat(w.seen, ","))
	check(#M.log == before + 1 and M.log[#M.log]:find("Primary prices kept failing to give prices, so BagSmith won't ask it again until you reload.", 1, true), "and it is said once in chat: " .. tostring(M.log[#M.log]))   -- (by design since 2.3.0-beta1: the plain-words pass, batch 2 #12)
	local cmp2 = n:CurrentSorter({ colSort = { key = "ah", dir = "asc" } })
	check(cmp2(b, a) and not cmp2(a, b), "a new sort sorts by the fallback: B before A")
	tick(M)
	check(#w.seen == 1 and #M.log == before + 1, "(once only)")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the auditor's table.sort: the fifth error during the sort
	local n, M, api = boot()
	api.RegisterPriceSource("Primary prices", "a", function(d) if d.itemID == 5 then error("temporarily unavailable") end return d.itemID * 100 end)
	api.RegisterPriceSource("Fallback prices", "b", function(d) return (100 - d.itemID) * 100 end)
	frame(M)   -- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: a source registered after load joins at the end of the frame)
	for _ = 1, 4 do n.AH:Price({ itemID = 5 }) end
	local arr = {}
	for i = 1, 10 do arr[i] = { itemID = i, name = ("Item %02d"):format(i) } end
	local function order() local t = {}; for i, r in ipairs(arr) do t[i] = r.itemID end; return table.concat(t, ",") end
	local st = { colSort = { key = "ah", dir = "asc" } }
	local asked, got = 0, {}
	-- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: the sort asks the source it started with, through
	-- AH:PriceFrom; it asked through AH:Price, the source in use at each ask)
	local realPrice = n.AH.PriceFrom
	n.AH.PriceFrom = function(self, k, rec) asked = asked + 1; local p = realPrice(self, k, rec); got[rec.itemID] = p or false; return p end
	local ok = pcall(table.sort, arr, n:CurrentSorter(st))
	n.AH.PriceFrom = realPrice
	check(ok and asked == 10, "sorted, each item asked once in the pass: " .. asked)
	-- one snapshot: every price the sort saw is the primary's (the items asked before the error) or none (the item
	-- that failed and those after it); none is the fallback's; and the order is that snapshot's, the unpriced first by
	-- name. Which items come before the error is the sort's own choice of what to compare first.
	local onlyPrimary, priced = true, 0
	for id, p in pairs(got) do
		if p then priced = priced + 1; if p ~= id * 100 then onlyPrimary = false end end
	end
	local function value(r) return got[r.itemID] or -1 end
	local inOrder = true
	for i = 2, #arr do
		local x, y = value(arr[i - 1]), value(arr[i])
		if x > y or (x == y and arr[i - 1].name > arr[i].name) then inOrder = false end
	end
	check(onlyPrimary and got[5] == false and priced >= 1 and inOrder, "one snapshot: the primary's prices or none, never the fallback's, and the order is the snapshot's: " .. order())
	check(n.AH:Source() == "x:a", "(the source changes only at the frame's end)")
	frame(M)
	table.sort(arr, n:CurrentSorter(st))
	check(n.AH:Source() == "x:b" and order() == "10,9,8,7,6,5,4,3,2,1", "the next sort, from the fallback: " .. order())
end
do
	-- a total over a pass: every item from one source, the ones after the error with none
	local n, M, api = boot()
	api.RegisterPriceSource("Primary prices", "a", function(d) if d.itemID >= 3 then error("down") end return 100 end)
	api.RegisterPriceSource("Fallback prices", "b", function() return 1000 end)
	frame(M)   -- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: a source registered after load joins at the end of the frame)
	for _ = 1, 3 do n.AH:Price({ itemID = 9 }) end
	local total = 0
	for i = 1, 6 do total = total + (n.AH:StackValue({ itemID = i, count = 1 }) or 0) end
	check(total == 200 and n.AH:Source() == "x:a", "a total in the frame of the error: the primary's two prices, none of the fallback's: " .. total)
	frame(M)
	total = 0
	for i = 1, 6 do total = total + (n.AH:StackValue({ itemID = i, count = 1 }) or 0) end
	check(total == 6000, "the next total, all the fallback's: " .. total)
end

------------------------------------------------------------------------
-- 2. BS32-02: no report lost
------------------------------------------------------------------------
do
	-- the auditor's case: Alpha reports, the player picks Beta, Beta reports twice, one frame
	local n, M, api = boot()
	local b = 100
	api.RegisterPriceSource("Alpha", "alpha", function() return 200 end)
	api.RegisterPriceSource("Beta", "beta", function() return b end)
	frame(M)   -- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: a source registered after load joins at the end of the frame)
	local w = watch(n)
	check(api.PricesChanged("alpha"), "Alpha reports")
	n:Set("priceSource", "x:beta")
	check(api.IsPriceSourceInUse("beta") and n.AH:Price({ itemID = 11 }) == 100, "(Beta picked)")
	local confirm = offer(n)
	check(confirm:IsShown() and confirm.lootHelper, "(a Loot Helper question open, through its own TryDestroy)")
	w.seen = {}
	b = 300
	check(api.PricesChanged("beta") and api.PricesChanged("beta"), "Beta reports twice: true")
	frame(M)
	check(n.AH:Price({ itemID = 11 }) == 300 and #w.seen == 1 and w.seen[1] == "x:beta<x:beta" and not confirm:IsShown(), "exactly one Beta refresh, and the open question closed, to be asked again: " .. table.concat(w.seen, ","))
	tick(M)
	check(#w.seen == 1, "(one only)")
	-- a report from a source not in use, alone: nothing
	api.PricesChanged("alpha"); tick(M)
	check(#w.seen == 1, "Alpha alone, not in use: no refresh")
	-- Beta, in use, reports, and then Alpha, not in use, in the same frame: Beta's report kept
	api.PricesChanged("beta"); api.PricesChanged("alpha"); tick(M)
	check(#w.seen == 2 and w.seen[2] == "x:beta<x:beta", "Beta's report, then Alpha's, one frame: Beta's refresh still comes: " .. table.concat(w.seen, ","))
	w.seen = { w.seen[1] }
	-- Beta reports, then the player leaves it for Alpha before the frame ends: the switch's own refresh, no Beta one
	w.seen = {}
	api.PricesChanged("beta"); n:Set("priceSource", "x:alpha"); tick(M)
	check(#w.seen == 1 and w.seen[1] == "x:alpha<x:beta", "Beta reports and is left: the switch tells the helpers, Beta's report asks for nothing: " .. table.concat(w.seen, ","))
	check((n.errors or 0) == 0, "no errors")
end
do
	-- rapid reports over several frames, the Loot Helper's question open: one refresh a frame, the question closed
	local n, M, api = boot()
	local price = 100
	api.RegisterPriceSource("Mine", "mine", function() return price end)
	frame(M)   -- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: a source registered after load joins at the end of the frame)
	n:Set("priceSource", "x:mine")
	local w = watch(n)
	local confirm = offer(n)
	check(confirm:IsShown(), "(a question open)")
	for f = 1, 3 do
		price = price + 50
		for _ = 1, 4 do api.PricesChanged("mine") end
		frame(M)
		check(#w.seen == f, "frame " .. f .. ": four reports, one refresh (" .. #w.seen .. ")")
	end
	check(not confirm:IsShown(), "the question closed at the first")
	-- the source failing during the refresh it asked for
	local fails = false
	api.RegisterPriceSource("Flaky", "flaky", function() if fails then error("gone") end return 70 end)
	api.RegisterPriceSource("Steady", "steady", function() return 90 end)
	n:Set("priceSource", "x:flaky"); tick(M)
	w.seen = {}
	local realRefresh = n.RefreshViews
	n.RefreshViews = function(self, ...)
		fails = true
		for _ = 1, 5 do n.AH:Price({ itemID = 1 }) end   -- what a redraw asks
		return realRefresh(self, ...)
	end
	api.PricesChanged("flaky")
	frame(M)
	n.RefreshViews = realRefresh
	check(n.AH:Source() == "x:flaky" and #w.seen == 1 and w.seen[1] == "x:flaky<x:flaky", "Flaky's refresh, during which it fails a fifth time: the refresh is Flaky's, the switch waits: " .. table.concat(w.seen, ","))
	frame(M)
	-- (Flaky was picked, so with it gone Automatic answers: Mine, the first registered that can)
	check(n.AH:Source() == "x:mine" and n.AH:Price({ itemID = 1 }) == price and #w.seen == 2 and w.seen[2] == "x:mine<x:flaky", "the next frame: the next source is in use, and the helpers are told: " .. table.concat(w.seen, ","))
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. BS32-03: one quote for the tooltip
------------------------------------------------------------------------
do
	-- the auditor's case: four earlier errors, then the tooltip
	local n, M, api = boot({ skin = "modern", tipAHPrice = true })
	local ncall = 0
	api.RegisterPriceSource("Primary prices", "a", function(d)
		if d.itemID ~= 2 then error("temporarily unavailable") end
		ncall = ncall + 1
		if ncall == 1 then return 12345 end
		error("temporarily unavailable")
	end)
	api.RegisterPriceSource("Fallback prices", "b", function() return 98765 end)
	frame(M)   -- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: a source registered after load joins at the end of the frame)
	for _ = 1, 4 do n.AH:Price({ itemID = 1 }) end
	local t = tipOf(n, { itemID = 2, count = 1 })
	check(ncall == 1 and n.AH:Source() == "x:a", "the tooltip asks the source once, for the price and its age together: " .. ncall)
	check(t == "AH Price (each) = " .. n.Money(12345) .. " / From Primary prices", "the price and the name are the same source's: " .. t)
	frame(M)
	check(n.AH:Source() == "x:a", "(and with that one call, no fifth error: the primary is still the source)")
end
do
	-- one call answering both, with an age
	local n, M, api = boot({ skin = "modern", tipAHPrice = true })
	local calls = 0
	api.RegisterPriceSource("Dated", "dated", function() calls = calls + 1; return 500, 3.6 end)
	frame(M)   -- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: a source registered after load joins at the end of the frame)
	n:Set("priceSource", "x:dated")
	local t = tipOf(n, { itemID = 4, count = 1 })
	check(calls == 1 and t == "AH Price (each) = " .. n.Money(500) .. " / Seen 3 days ago", "a price with its age: one call: " .. calls .. ", " .. t)
	local p, age, k = n.AH:Quote({ itemID = 4 })
	check(p == 500 and age == 3 and k == "x:dated", "AH:Quote: the price, whole days, the source")
	-- a callback that changes the source while it is asked: the quote is asked again, of the one in use
	local other = 0
	api.RegisterPriceSource("Other", "other", function() other = other + 1; return 777 end)
	api.RegisterPriceSource("Switcher", "switcher", function() n.db.priceSource = "x:other"; return 111 end)
	frame(M)   -- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: a source registered after load joins at the end of the frame)
	n.db.priceSource = "x:switcher"
	p, age, k = n.AH:Quote({ itemID = 4 })
	check(p == 777 and k == "x:other" and other == 1, "a source that changed the setting while asked: its price is not shown under the other's name; the other's quote is: " .. tostring(p) .. " " .. tostring(k))
	check(n.AH:Quote(nil) == nil, "(no item, no quote)")
end
do
	-- Auctionator: price and age, as before; TradeSkillMaster: one lookup a tooltip
	local v1 = {}
	function v1.GetAuctionPriceByItemLink() return 4000 end
	function v1.GetAuctionPriceByItemID() return 4000 end
	function v1.GetAuctionAgeByItemLink() return 1 end
	function v1.GetAuctionAgeByItemID() return 1 end
	local n = boot({ skin = "modern", tipAHPrice = true }, { auctionator = { API = { v1 = v1 } } })
	local t = tipOf(n, { itemID = 3, count = 1, link = "item:3" })
	check(t == "AH Price (each) = " .. n.Money(4000) .. " / Seen yesterday", "Auctionator's tooltip as before: " .. t)
	local looked = 0
	local tsm = {}
	function tsm.ToItemString(link) return "i:" .. link:match("item:(%d+)") end
	function tsm.GetCustomPriceValue(key, s) looked = looked + 1; return 2500 end
	n = boot({ skin = "modern", tipAHPrice = true, priceSource = "tsm" }, { tsm = tsm })
	t = tipOf(n, { itemID = 3, count = 1, link = "item:3" })
	check(looked == 1 and t == "AH Price (each) = " .. n.Money(2500) .. " / From TradeSkillMaster (Market Value)", "TradeSkillMaster: one lookup for the tooltip, named with its price: " .. looked .. ", " .. t)
end

------------------------------------------------------------------------
-- 4. Settings > Tabs: a thin rule between Collapsible Tabs and Hide Tabs in Travel Mode (Shweep, during this build:
--    "can we also add a thin vertical rule between Collapsible Tabs and Hide Tabs in Travel Mode for settings")
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local S0 = skin .. ": "
	local n, M = boot({ skin = skin, tabStyle = "icons", tabPosition = "left", tabBottom = "below", tabsCollapsible = true })
	local P = n.SettingsPanel
	local function shown(pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
	local function row(key) for _, w in ipairs(P.pools.pick or {}) do if w:IsShown() and w.key == key then return w end end end
	local function top(w) return -(w.points[1][5]) end
	P.moreOpen = {}
	P:Show(); tick(M); P:ShowPage("sheets"); tick(M)
	check(#shown("vrule") == 0, S0 .. "folded: no rule")
	P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] = true; P:Refresh(); tick(M)   -- (by design since 2.0.0-beta39: the fold is Placement, Collapsing & Hiding)
	local rules, co, tr = shown("vrule"), row("tabsCollapsible"), row("tabsTravelHide")
	local r = rules[1]
	local gapMid = co.points[1][4] + co:GetWidth() + math.floor(P.BESIDE_GAP / 2)
	local foot = math.max(top(co) + co:GetHeight(), top(tr) + tr:GetHeight())
	check(#rules == 1 and r.points[1][4] == gapMid and r.points[1][4] < tr.points[1][4], S0 .. "open: one rule, down the middle of the gap between them (" .. tostring(r and r.points[1][4]) .. ")")
	check(top(r) == top(co) + 6 and r:GetWidth() == 1 and top(r) + r:GetHeight() == foot - 6, S0 .. "one wide, from 6 under their top to 6 above the foot of the taller")
	local lr, lg, lb = n.Skins:Color("line")
	check(r.color and math.abs(r.color[1] - lr) < 1e-6 and math.abs(r.color[2] - lg) < 1e-6 and math.abs(r.color[3] - lb) < 1e-6 and r.color[4] == 0.45, S0 .. "in the hairlines' color")
	P:SetQuery("collapsible"); tick(M)
	check(#shown("vrule") == 0, S0 .. "searching, the two stand one under the other: no rule")
	P:SetQuery(""); tick(M)
	P.moreOpen = {}; P:Refresh(); tick(M)
	check(#shown("vrule") == 0, S0 .. "folded again: gone")
	check((n.errors or 0) == 0, S0 .. "no errors")
end

------------------------------------------------------------------------
-- 5. The words, the version
------------------------------------------------------------------------
do
	local doc = slurp("docs/API.md")
	local flat = doc:gsub("\n  ", " ")
	-- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: "within the frame nothing changes source" was not yet
	-- true of a source arriving; the paragraph now says sources arrive and leave only between frames)
	check(flat:find("After five errors your source stops being asked at once, and at the end of that frame it is switched off until the next reload, said once in chat; BagSmith then redraws from the next source it can use. So sources arrive and leave only between frames, and a sort or a total never mixes your prices with another's; a sort by AH Price keeps the source it started with in any case.", 1, true) ~= nil,
		"docs/API.md: the switch-off at the frame's end")
	check(flat:find("Any number of calls in one frame, from any sources, make at most one redraw, for the source in use when it runs", 1, true) ~= nil, "docs/API.md: PricesChanged, one redraw for the source in use when it runs")
	check(flat:find("Within one sort each item is asked once; a tooltip asks once for an item's price and its age together.", 1, true) ~= nil, "docs/API.md: once a sort, once a tooltip")
	check(not doc:find("\226\128\148", 1, true), "no em dashes")
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta34: the version moves on; the build day is the newest beta's set's to check)
	local beta = tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "")
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check(((beta and beta >= 33) or toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "the TOC is 2.0.0-beta33 or later, with its build day")
end
