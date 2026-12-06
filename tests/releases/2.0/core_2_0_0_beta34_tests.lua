-- ======== 2.0.0-beta34 (Shweep, 2 Dec: "build", on the plan answering the re-audit at beta33) ========
-- The re-audit's two findings (both also in beta32), with their criteria:
--   BS33-01 (Medium, narrow trigger): a source could still change inside one sort when one arrived: a source registered
--     from inside another's getPrice (the saved choice, now there) was switched to at once, and its settings signal
--     redrew the open window inside the redraw that asked. Now a source registered once BagSmith is ready joins at the
--     end of the frame, as a failing one leaves; and a sort by AH Price keeps the source it started with. Criterion:
--     one source for the whole sort or pass; keep the fifth-error and late-registration tests.
--   BS33-02 (Low, documentation): docs/API.md said a price update closes an open Disenchant Helper question; its
--     question about disenchanting a held piece anyway stays by design. The docs now say which closes and which stays.
-- The auditor's probes (docs/plugins/audit-2.0.0-beta33/price-edge.lua and price-edge-window.lua in the dev kit, which
-- assert the defect) are here with the fixed result, from the same setups.
-- (by design since 2.3.2: the Loot Helper asks on its own Destroy button, not the Confirm pop-up; tests/lootask.lua stands in for its question)
local ask = dofile("tests/lootask.lua")

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(profile, before)
	package.loaded.mock = nil
	local M = require("mock")
	_G.Auctionator, _G.BlackthornesTS_API, _G.TSM_API = nil, nil, nil
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice = nil, nil
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = profile or { skin = "modern" } }, whatsNewSeen = "2.0.0" }
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local n = M.loadAddon("BagSmith")
	if before then before(n, M) end   -- while BagSmith loads: before ADDON_LOADED and the login
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false)
	for _ = 1, 4 do M.runTimers() end
	return n, M, BagSmith.API
end
local function tick(M) for _ = 1, 5 do M.runTimers() end end
local function frame(M) M.runTimers() end
local function watch(n)
	local w = { seen = {} }
	n:OnSignal("PRICE_SOURCE_CHANGED", function(now, was) w.seen[#w.seen + 1] = tostring(now) .. "<" .. tostring(was) end)
	return w
end

------------------------------------------------------------------------
-- 1. BS33-01: a source arrives at the end of a frame
------------------------------------------------------------------------
do
	-- the auditor's case: Preferred saved, not yet there; Startup in use registers it from its own callback mid-sort
	local n, M, api = boot({ skin = "modern", priceSource = "x:preferred" })
	local enabled, asked = false, {}
	check(api:RegisterPriceSource("Startup prices", "startup", function(d)
		if enabled and d.itemID == 5 then
			enabled = false
			api:RegisterPriceSource("Preferred prices", "preferred", function(info) asked[#asked + 1] = "preferred"; return (100 - info.itemID) * 100 end)
		end
		asked[#asked + 1] = "startup"
		return d.itemID * 100
	end), "(setup) Startup registered after load")
	check(not api:IsPriceSourceInUse("startup"), "registered after load: not in use before the frame ends")
	tick(M)
	check(api:IsPriceSourceInUse("startup"), "and in use after it (Preferred, saved, isn't there: Automatic)")
	local w = watch(n)
	enabled = true
	local arr = {}
	for i = 1, 10 do arr[i] = { itemID = i, name = ("Item %02d"):format(i) } end
	local function order() local t = {}; for i, r in ipairs(arr) do t[i] = r.itemID end; return table.concat(t, ",") end
	local st = { colSort = { key = "ah", dir = "asc" } }
	asked = {}
	table.sort(arr, n:CurrentSorter(st))
	local mixed = false
	for _, a in ipairs(asked) do if a ~= "startup" then mixed = true end end
	check(not mixed and order() == "1,2,3,4,5,6,7,8,9,10", "the sort in which Preferred registered is Startup's alone: " .. order())
	check(api:IsPriceSourceInUse("startup") and not api:IsPriceSourceInUse("preferred") and n.AH.SOURCES["x:preferred"].joining == true, "Preferred is waiting for the frame's end")
	check(#n.AH.ORDER > 0 and not n.AH:Installed("x:preferred"), "(not offered yet: not listed, not used)")
	frame(M)
	check(api:IsPriceSourceInUse("preferred") and #w.seen == 1 and w.seen[1] == "x:preferred<x:startup", "at the frame's end Preferred, saved, is the source, and the helpers are told once: " .. table.concat(w.seen, ","))
	asked = {}
	table.sort(arr, n:CurrentSorter(st))
	mixed = false
	for _, a in ipairs(asked) do if a ~= "preferred" then mixed = true end end
	check(not mixed and order() == "10,9,8,7,6,5,4,3,2,1", "the next sort is Preferred's alone: " .. order())
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the auditor's window: registration during the open window's price lookup redraws nothing inside the redraw
	local n, M, api = boot({ skin = "modern", priceSource = "x:preferred", cols = { "n", "ah" }, grp = "none" })
	local enabled = false
	api:RegisterPriceSource("Startup prices", "startup", function(d)
		if enabled then enabled = false; api.RegisterPriceSource("Preferred prices", "preferred", function(info) return (100 - info.itemID) * 100 end) end
		return d.itemID * 100
	end)
	for i = 1, 10 do M.put(i <= 5 and 0 or 1, (i - 1) % 5 + 1, { id = i, name = ("Audit item %02d"):format(i), q = 1, count = 1, class = 7, subclass = 5, price = 20 + i }) end
	n:Scan(); tick(M)
	ToggleAllBags(); tick(M)
	local v = n.Window.main
	check(v:IsShown() and v:OffersColumn("ah"), "(the bags open, AH Price shown)")
	v.st.colSort = { key = "ah", dir = "asc" }
	local depth, maxDepth, calls = 0, 0, 0
	local refresh = v.Refresh
	v.Refresh = function(self, ...) calls = calls + 1; depth = depth + 1; if depth > maxDepth then maxDepth = depth end; refresh(self, ...); depth = depth - 1 end
	enabled = true
	n:RefreshViews(true)
	check(maxDepth == 1 and depth == 0 and not api:IsPriceSourceInUse("preferred"), "registered during the window's own price lookup: no redraw inside the redraw (depth " .. maxDepth .. ")")
	calls = 0
	tick(M)
	check(api:IsPriceSourceInUse("preferred") and calls >= 1 and maxDepth == 1, "at the frame's end Preferred is in use, and the window redraws then, not inside another: " .. calls)
	v.Refresh = refresh
	check((n.errors or 0) == 0, "no errors")
end
do
	-- a total over a pass in which a source registers: one source's
	local n, M, api = boot()
	local enabled = false
	api:RegisterPriceSource("Startup prices", "startup", function(d)
		if enabled and d.itemID == 2 then enabled = false; api:RegisterPriceSource("Rich prices", "rich", function() return 5000 end) end
		return 10
	end)
	n:Set("priceSource", "x:rich"); tick(M)
	enabled = true
	local total = 0
	for i = 1, 5 do total = total + (n.AH:StackValue({ itemID = i, count = 1 }) or 0) end
	check(total == 50, "a total in the frame Rich registers: Startup's five prices, none of Rich's: " .. total)
	frame(M)
	total = 0
	for i = 1, 5 do total = total + (n.AH:StackValue({ itemID = i, count = 1 }) or 0) end
	check(total == 25000 and n.AH:Source() == "x:rich", "the next total, Rich's (picked, now there): " .. total)
end
do
	-- the Loot Helper's open question when a source arrives: closed at the frame's end, not in the middle of a pass
	local n, M, api = boot()
	api:RegisterPriceSource("Startup prices", "startup", function() return 100 end); tick(M)
	n:Set("priceSource", "x:late")
	local anchor = CreateFrame("Button", nil, UIParent); anchor:SetPoint("CENTER")
	n.MakeRoom:TryDestroy({ itemID = 11 }, anchor, "Disposable fixture", 100, "audit-valid-offer", true)
	local confirm = ask(n)
	check(confirm:IsShown() and confirm.lootHelper, "(a Loot Helper question open, through TryDestroy; Startup in use)")
	api:RegisterPriceSource("Late prices", "late", function() return 900 end)
	check(confirm:IsShown(), "Late registers: the question stays until the frame ends")
	frame(M)
	check(not confirm:IsShown() and n.AH:Price({ itemID = 11 }) == 900, "then Late, picked, is the source, and the question closes, to be asked again with its prices")
end
do
	-- a source registered while BagSmith loads: offered and in use at once, as before
	local reg, atOnce
	local n, M, api = boot(nil, function(n2)
		reg = BagSmith.API.RegisterPriceSource("Early prices", "early", function() return 42 end)
		atOnce = n2.AH:Installed("x:early") and n2.AH.SOURCES["x:early"].joining == nil
	end)
	check(reg == true and atOnce, "registered while BagSmith loads: offered at the moment it registers, no frame's wait")
	check(api:IsPriceSourceInUse("early") and n.AH:Price({ itemID = 1 }) == 42, "and in use once logged in")
end
do
	-- the setting changed from inside a callback during a sort: the sort keeps the source it started with
	local n, M, api = boot()
	local asked, switched = {}, false
	api:RegisterPriceSource("First", "first", function(d)
		asked[#asked + 1] = "first"
		if d.itemID == 3 and not switched then switched = true; n.db.priceSource = "x:second" end
		return d.itemID * 10
	end)
	api:RegisterPriceSource("Second", "second", function(d) asked[#asked + 1] = "second"; return (100 - d.itemID) * 10 end)
	tick(M)
	n.db.priceSource = "x:first"
	local arr = {}
	for i = 1, 8 do arr[i] = { itemID = i, name = ("Item %02d"):format(i) } end
	table.sort(arr, n:CurrentSorter({ colSort = { key = "ah", dir = "asc" } }))
	local only = true
	for _, a in ipairs(asked) do if a ~= "first" then only = false end end
	local t = {}
	for i, r in ipairs(arr) do t[i] = r.itemID end
	check(switched and only and table.concat(t, ",") == "1,2,3,4,5,6,7,8", "the setting changed inside a callback mid-sort: the sort is First's alone: " .. table.concat(t, ","))
	check(n.AH:Source() == "x:second", "(and the next sort will be Second's)")
	-- a stack sorts by its value, price times count, from the sort's source
	n.db.priceSource = "x:first"
	local stacks = { { itemID = 10, count = 3, name = "A" }, { itemID = 20, count = 1, name = "B" } }   -- 300 and 200
	switched = true
	table.sort(stacks, n:CurrentSorter({ colSort = { key = "ah", dir = "asc" } }))
	check(stacks[1].name == "B" and stacks[2].name == "A", "a stack of three at 100 sorts above one at 200: by the stack's value")
end
do
	-- the fifth error, kept: a failing source still leaves at the frame's end (beta33)
	local n, M, api = boot()
	api:RegisterPriceSource("Primary prices", "a", function(d) if d.itemID == 5 then error("down") end return d.itemID * 100 end)
	api:RegisterPriceSource("Fallback prices", "b", function(d) return (100 - d.itemID) * 100 end)
	tick(M)
	for _ = 1, 5 do n.AH:Price({ itemID = 5 }) end
	check(n.AH:Source() == "x:a" and n.AH:Price({ itemID = 1 }) == nil, "five errors: no more answers, still the source in the frame")
	frame(M)
	check(n.AH:Source() == "x:b" and n.AH:Price({ itemID = 1 }) == 9900, "then the fallback")
end
do
	-- BS33-02: the Disenchant Helper's question about a held piece stays through a price update (by design); the docs say so
	local doc = slurp("docs/API.md"):gsub("\n  ", " ")
	check(doc:find("A Loot Helper question about an offer is closed, to be asked again with the new prices; the Disenchant Helper's question about disenchanting a held piece anyway stays, since it is about the piece and why it is held, not its price, and is checked again when answered.", 1, true) ~= nil
		and not doc:find("(a confirmation it had open is closed, to be asked again with the new prices)", 1, true), "docs/API.md: which question a price update closes, and which stays")
	check(doc:find("A source registered after BagSmith has loaded (an addon loading late, or a call from inside another source's `getPrice`) joins at the end of that frame: until then it isn't listed or used; then BagSmith redraws once, from whichever source is in use.", 1, true) ~= nil,
		"docs/API.md: when a source registered after load joins")
	check(doc:find("So sources arrive and leave only between frames, and a sort or a total never mixes your prices with another's; a sort by AH Price keeps the source it started with in any case.", 1, true) ~= nil
		and not doc:find("Within the frame nothing changes source", 1, true), "docs/API.md: arrive and leave between frames (the claim the re-audit disproved, made true)")
	check(doc:find("A source registered after BagSmith has loaded is not in use before the end of that frame.", 1, true) ~= nil, "docs/API.md: IsPriceSourceInUse")
	check(not doc:find("\226\128\148", 1, true), "no em dashes")
end

------------------------------------------------------------------------
-- 2. The version
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta35: the version moves on; this build's set pins it and its date)
	-- (by design since 2.0.0: the release itself, 2.0.0 with no beta mark, is later than any beta)
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local v = (toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and math.huge or tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "0")
	check(v >= 34 and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "the TOC is 2.0.0-beta34 or later, with a date")
end
