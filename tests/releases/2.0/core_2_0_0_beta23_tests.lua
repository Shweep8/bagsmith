-- ======== 2.0.0-beta23 (Shweep, 1 Dec): the answer to the audit of 2.0.0-beta22 ========
-- His word: "Build and we will re-audit". The audit's findings, each confirmed on the audited build by rerunning its
-- probes (docs: the private repo's audit-2.0.0-beta22 folder), and what this set holds the fix to:
--   BS20-01 (High) Sell Junk trusted a pending removal of a bag's protection.
--   BS20-02 (High) An unreadable answer, a missing setter, or Core/BagSorting.lua not loaded let a sale through.
--   BS20-03 (Medium) An open icon picker could save to another profile's tab of the same name.
--   BS20-04 (Low) The first install's delayed Quick Setup offer reset a Quick Setup already opened by hand.
--   BS20-05 (Low) The first icon pass ran on after the picker closed.
-- The sale checks stop at the game's own call, C_Container.UseContainerItem: what counts is whether it is called.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local FLAG
-- A bag (0, the backpack, or 1) with one item in it: grey junk, or an uncommon one marked as junk.
local function boot(skin, bag, marked, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local itemID = 4010 + bag
	M.put(bag, 1, { id = itemID, name = "Audit fixture", q = marked and 2 or 0, class = 15, subclass = 0, price = 10, count = 1 })
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin, autoSellJunk = true } }, whatsNewSeen = "2.0.0" }
	_G.BagSmithCharDB = { version = 1, firstSeen = {}, junkMarks = marked and { [itemID] = true } or {} }
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice = nil, nil
	local n
	if o.skip then
		-- the addon as the game loads it after an update with only a /reload: the files in o.skip not read
		n = {}; M.addon = n
		for line in io.lines("BagSmith/BagSmith.toc") do
			if line:match("%.lua%s*$") and not line:match("^#") then
				local p = line:gsub("\\", "/"):gsub("%s+$", "")
				if not o.skip[p] then assert(loadfile("BagSmith/" .. p))("BagSmith", n) end
			end
		end
	else
		n = M.loadAddon("BagSmith")
	end
	FLAG = Enum.BagSlotFlags.ExcludeJunkSell
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	_G.MerchantFrame = CreateFrame("Frame", "MerchantFrame", UIParent); MerchantFrame:Show()
	n:Scan(); M.runTimers()
	if marked then n.cdb.junkMarks[itemID] = true end
	local calls = 0
	C_Container.UseContainerItem = function(b, s) calls = calls + 1 end
	return n, M, function() return calls end
end
local function protect(M, bag, on)
	if bag == 0 then M.backpackFlags.sellJunk = on and true or nil
	else M.bagFlags[bag] = M.bagFlags[bag] or {}; M.bagFlags[bag][FLAG] = on and true or nil end
end
local function said(M, s) for _, l in ipairs(M.log or {}) do if tostring(l):find(s, 1, true) then return true end end return false end

------------------------------------------------------------------------
-- 1. BS20-01: a request to stop ignoring a bag sells nothing until the game says so
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, bag in ipairs({ 0, 1 }) do
		for _, marked in ipairs({ false, true }) do
			local label = ("%s, %s, %s"):format(skin, bag == 0 and "backpack" or "bag 1", marked and "marked" or "grey")
			local n, M, calls = boot(skin, bag, marked)
			local BS, J = n.BagSorting, n.Junk
			-- the backpack's setter answers at once in the test client; here it is a request the game has not answered
			if bag == 0 then C_Container.SetBackpackSellJunkDisabled = function() end end
			local function sell() if marked then J:SellMarked(true) else J:AutoSell() end; M.runTimers() end
			protect(M, bag, true)
			sell()
			check(calls() == 0, label .. ": ignored by the game: nothing sold")
			check(BS:Set(bag, "sellJunk", false) and BS:Waiting(bag), label .. ": (asked to stop ignoring it; the game has not answered)")
			check(BS:Has(bag, "sellJunk") == false, label .. ": the menu shows it off at once, as before")
			sell()
			check(calls() == 0 and J:SaleState(bag) == "keep", label .. ": a sale meanwhile sends nothing: the game still says to ignore it")
			check(BS:KeepsJunk(bag) == true, label .. ": and BS:KeepsJunk says so too (the sale's answer, not the menu's)")
			-- refused: the game keeps it ignored
			if bag ~= 0 then M.bagReply(function() return true end) end
			M.elapse(); M.runTimers()
			sell()
			check(calls() == 0 and BS:KeepsJunk(bag), label .. ": refused: still nothing sold")
			-- confirmed: the game's own reading says off, and then it sells
			protect(M, bag, false)
			sell()
			check(calls() == 1 and J:SaleState(bag) == "sell", label .. ": once the game says it no longer ignores the bag, it sells (" .. calls() .. ")")
		end
	end
end
-- a request to start ignoring a bag keeps its junk at once, before the game answers
for _, bag in ipairs({ 0, 1 }) do
	local n, M, calls = boot("modern", bag, false)
	if bag == 0 then C_Container.SetBackpackSellJunkDisabled = function() end end
	check(n.BagSorting:Set(bag, "sellJunk", true), "bag " .. bag .. ": (asked to ignore it; not answered)")
	n.Junk:AutoSell(); M.runTimers()
	check(calls() == 0 and n.Junk:SaleState(bag) == "keep", "bag " .. bag .. ": asked to ignore it: kept at once, before the game answers")
end
-- quick clicks: off, on, off, with no answer yet: a request to ignore is in flight, so nothing sells
do
	local n, M, calls = boot("modern", 1, false)
	local BS = n.BagSorting
	protect(M, 1, true)
	BS:Set(1, "sellJunk", false); BS:Set(1, "sellJunk", true); BS:Set(1, "sellJunk", false)
	n.Junk:AutoSell(); M.runTimers()
	check(calls() == 0, "off, on, off unanswered: nothing sold")
	M.bagReply(nil, 1); M.runTimers()   -- the first answer comes (off): the "on" asked after it is still in flight
	n.Junk:AutoSell(); M.runTimers()
	-- (by design since 2.0.0-beta25, the beta24 re-audit: one rule for both menus, the player's last choice wins, here
	-- "stop ignoring", once the game also reads "not ignored"; the auditor: acceptable "if the live getter also says false
	-- and you intend the final player choice to win". It said "a request to ignore is still in flight: nothing sold",
	-- held by this menu's two-second hold, which the game's own menu never had)
	check(calls() == 1 and BS:AskedToKeep(1) and n.Junk:SaleState(1) == "sell", "the game has answered the first only (off): the last choice was off and the game reads off: it sells")
	M.bagReply(); M.runTimers()   -- the rest: on, then off
	n.Junk:AutoSell(); M.runTimers()
	check(calls() == 2 and not BS:AskedToKeep(1), "all answered, the game says off: it sells (the mock leaves the item in place, so a second sale sends it again)")
end

------------------------------------------------------------------------
-- 2. BS20-02: an answer that can't be read keeps the junk, and says so
------------------------------------------------------------------------
for _, bag in ipairs({ 0, 1 }) do
	local n, M, calls = boot("modern", bag, false)
	protect(M, bag, true)
	if bag == 0 then C_Container.GetBackpackSellJunkDisabled = function() error("test: unreadable") end
	else C_Container.GetBagSlotFlag = function() error("test: unreadable") end end
	M.log = {}
	n.Junk:AutoSell(); M.runTimers()
	check(calls() == 0 and n.Junk:SaleState(bag) == "unknown", "bag " .. bag .. ": a reading that errors: nothing sold")
	check(said(M, "Kept 1 item out of the sale: 1 item in a bag whose Sell Junk setting couldn't be read."), "bag " .. bag .. ": the sale says why, in its own words")
end
do   -- a reading that is not a yes or no (nil)
	local n, M, calls = boot("modern", 1, false)
	C_Container.GetBagSlotFlag = function() return nil end
	n.Junk:AutoSell(); M.runTimers()
	check(calls() == 0 and n.Junk:SaleState(1) == "unknown", "a reading of nil (not yes or no): kept")
end
do   -- the setters missing, the getter there: it still reads, and keeps an ignored bag's junk
	local n, M, calls = boot("modern", 1, false)
	protect(M, 1, true)
	C_Container.SetBagSlotFlag = nil
	n.Junk:AutoSell(); M.runTimers()
	check(calls() == 0 and n.Junk:SaleState(1) == "keep", "no setter, the getter reads: an ignored bag's junk is kept")
	protect(M, 1, false)
	n.Junk:AutoSell(); M.runTimers()
	check(calls() == 1, "and a bag not ignored sells as ever")
end
do   -- a getter missing on a client that has the game's choice: unknown, kept
	local n, M, calls = boot("modern", 1, false)
	C_Container.GetBagSlotFlag = nil
	n.Junk:AutoSell(); M.runTimers()
	check(calls() == 0 and n.Junk:SaleState(1) == "unknown", "the bag getter missing (the backpack's there, the flag known): kept")
end
do   -- a client without the game's choice at all: sells as 1.12.3 did
	local n, M, calls = boot("modern", 1, false)
	C_Container.GetBagSlotFlag, C_Container.SetBagSlotFlag = nil, nil
	C_Container.GetBackpackSellJunkDisabled, C_Container.SetBackpackSellJunkDisabled = nil, nil
	Enum.BagSlotFlags = nil
	check(not n.Junk:ClientHasIgnoreSellJunk() and n.Junk:SaleState(1) == "sell", "(a client with no such choice)")
	n.Junk:AutoSell(); M.runTimers()
	check(calls() == 1, "a client with no such choice: its junk sells, as in 1.12.3")
end
do   -- the backpack has calls of its own: a client with the bags' choice and not the backpack's, and the other way round
	local n, M, calls = boot("modern", 0, false)
	C_Container.GetBackpackSellJunkDisabled, C_Container.SetBackpackSellJunkDisabled = nil, nil
	check(n.Junk:ClientHasIgnoreSellJunk(0) == false and n.Junk:ClientHasIgnoreSellJunk(1) == true and n.Junk:SaleState(0) == "sell", "(no backpack calls, the bags' there)")
	n.Junk:AutoSell(); M.runTimers()
	check(calls() == 1, "no backpack calls: the backpack's junk sells, as before")
	local n2, M2, calls2 = boot("modern", 1, false)
	C_Container.GetBagSlotFlag, C_Container.SetBagSlotFlag, Enum.BagSlotFlags = nil, nil, nil
	M2.backpackFlags.sellJunk = true
	check(n2.Junk:SaleState(1) == "sell" and n2.Junk:SaleState(0) == "keep", "no bags' calls: bag 1 sells as before; the backpack, ignored, keeps its junk")
	n2.Junk:AutoSell(); M2.runTimers()
	check(calls2() == 1, "(bag 1's junk sold)")
	local n3, M3, calls3 = boot("modern", 0, false)
	C_Container.GetBackpackSellJunkDisabled = nil
	n3.Junk:AutoSell(); M3.runTimers()
	check(calls3() == 0 and n3.Junk:SaleState(0) == "unknown", "the backpack's setter there and its getter not: unknown, kept")
end
do   -- Core/BagSorting.lua not there (the auditor's way: the module taken away after loading)
	local n, M, calls = boot("modern", 1, false)
	protect(M, 1, true)
	local keep = n.BagSorting; n.BagSorting = nil; n.filesRead["Core/BagSorting.lua"] = nil
	check(n.LoadCheck:Incomplete(), "(a part of BagSmith not read)")
	-- (by design since 2.0.0-beta24, Shweep's option A on the beta23 re-audit: automatic selling waits for the restart
	-- while a part is not read, so the protection is checked here with a sale asked for; it was J:AutoSell)
	n.Junk:Sell("all", "button"); M.runTimers()
	check(calls() == 0, "Core/BagSorting.lua missing: the game's own reading still keeps an ignored bag's junk")
	protect(M, 1, false)
	n.Junk:Sell("all", "button"); M.runTimers()
	check(calls() == 1, "and a bag not ignored sells")
	n.BagSorting = keep
end
do   -- the real case: the addon loaded without Core/BagSorting.lua, then a vendor with automatic selling on
	local n, M, calls = boot("modern", 1, false, { skip = { ["Core/BagSorting.lua"] = true } })
	protect(M, 1, true)
	check(n.LoadCheck:Incomplete() and n.BagSorting == nil, "(loaded as after an update and a /reload: Core/BagSorting.lua not read)")
	M.fire("MERCHANT_SHOW"); for _ = 1, 6 do M.runTimers() end
	check(calls() == 0, "a vendor opened then, automatic selling on: the ignored bag's junk is not sold")
	check(n.LoadCheck.frame and n.LoadCheck.frame:IsShown(), "and the restart notice shows, as before")
	-- (since 2.0.0-beta24, option A: nothing sells by itself then; a sale asked for still keeps the ignored bag's junk)
	n.Junk:Sell("all", "button"); for _ = 1, 6 do M.runTimers() end
	check(calls() == 0, "a sale asked for then: the ignored bag's junk is not sold either")
end

------------------------------------------------------------------------
-- 3. Asked again right before each item is sold, and every way BagSmith sells
------------------------------------------------------------------------
do   -- the game's answer changes between the list and the sale: held back, not reported as "didn't sell"
	local n, M, calls = boot("modern", 1, false)
	local reads, real = 0, C_Container.GetBagSlotFlag
	C_Container.GetBagSlotFlag = function(b, f) reads = reads + 1; if f == FLAG then return reads > 1 end; return real(b, f) end
	M.log = {}
	n.Junk:AutoSell(); M.runTimers(); M.runTimers()
	check(reads >= 2 and calls() == 0, "ignored between the list and the sale: asked again, nothing sent (" .. reads .. " readings)")
	check(not said(M, "Didn't sell"), "and not reported as an item that didn't sell")
end
for _, way in ipairs({ "automatic", "the pouch", "after Sell All Junk", "the retry" }) do
	for _, marked in ipairs({ false, true }) do
		local n, M, calls = boot("classic", 1, marked)
		protect(M, 1, true)
		local J = n.Junk
		if way == "automatic" then M.fire("MERCHANT_SHOW"); for _ = 1, 6 do M.runTimers() end
		elseif way == "the pouch" then J:SellMarked(true)
		elseif way == "after Sell All Junk" then J:SellMarked(false)
		else J:Sell(marked and "marked" or "all", "auto", true) end
		M.runTimers()
		check(calls() == 0, way .. ", " .. (marked and "marked" or "grey") .. ": nothing sold from an ignored bag")
	end
end

------------------------------------------------------------------------
-- 4. BS20-03: the icon picker saves only to the tab it was opened for
------------------------------------------------------------------------
local function bootProfiles(extra)
	package.loaded.mock = nil
	local M = require("mock")
	local db = { version = 2, chars = {}, cache = {}, whatsNewSeen = "2.0.0", profiles = {
		Default = { skin = "modern", sheets = { { n = "Audit Tab", f = { text = "linen" }, i = 134400 } } },
		Second = { skin = "modern", sheets = { { n = "Audit Tab", f = { text = "different" }, i = 134401 } } } } }
	for k, v in pairs(extra or {}) do db[k] = v end
	_G.BagSmithDB, _G.BagSmithCharDB = db, { version = 1, firstSeen = {} }
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice = nil, nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	n.Window:Show(); M.runTimers()
	return n, M
end
do   -- the audit's case: opened in Default, a profile switch, Use Icon
	local n, M = bootProfiles()
	local P = n.IconPicker
	check(P:Open("Audit Tab", n.Window.main), "(the picker open for Audit Tab in Default)")
	P:Pick({ icon = 134412, names = {} })
	check(n.Profiles:Use("Second"), "(switched to Second)"); M.runTimers()
	check(not P.frame:IsShown(), "a profile switch closes the picker")
	check(P:Accept() == false, "and Use Icon afterwards saves nothing")
	check(n.db.sheets[1].i == 134401 and BagSmithDB.profiles.Default.sheets[1].i == 134400, "neither profile's tab icon changed")
end
do   -- the tab deleted and made again under its name while the picker is open
	local n, M = bootProfiles()
	local P = n.IconPicker
	P:Open("Audit Tab", n.Window.main); P:Pick({ icon = 134413, names = {} })
	n.db.sheets[1] = { n = "Audit Tab", f = {} }   -- another tab, the same name
	M.log = {}
	check(P:Accept() == false and n.db.sheets[1].i == nil, "a tab made again under the same name: nothing saved to it")
	check(said(M, n.IconPicker.TAB_CHANGED) and not P.frame:IsShown(), "the picker closes and says so: " .. n.IconPicker.TAB_CHANGED)
end
do   -- a built-in tab: the icons' table swapped (a part this character keeps of its own, put in place) while it is open
	local n, M = bootProfiles()
	local P = n.IconPicker
	n.db.tabIcons = { All = 134420 }
	P:Open("All", n.Window.main); P:Pick({ icon = 134421, names = {} })
	n.db.tabIcons = { All = 134422 }
	check(P:Accept() == false and n.db.tabIcons.All == 134422, "a built-in tab whose icons were swapped meanwhile: nothing saved")
end
do   -- a built-in tab, neither profile with any icon saved: still the profile it was opened in
	local n, M = bootProfiles()
	local P = n.IconPicker
	check(next(n.db.tabIcons or {}) == nil and next(BagSmithDB.profiles.Second.tabIcons or {}) == nil, "(no built-in icons saved in either profile)")
	P:Open("All", n.Window.main); P:Pick({ icon = 134423, names = {} })
	n.Profiles:Use("Second"); M.runTimers()
	check(P:Accept() == false and (n.db.tabIcons == nil or n.db.tabIcons.All == nil) and BagSmithDB.profiles.Default.tabIcons.All == nil, "opened in Default for All, Use Icon after switching to Second saves nothing, in either")
end
do   -- and as ever: it saves to the tab it was opened for
	local n, M = bootProfiles()
	local P = n.IconPicker
	P:Open("Audit Tab", n.Window.main); P:Pick({ icon = 134414, names = {} })
	check(P:Accept() == true and n.db.sheets[1].i == 134414, "a custom tab: Use Icon saves its icon")
	P:Open("All", n.Window.main); P:Pick({ icon = 134415, names = {} })
	check(P:Accept() == true and n.db.tabIcons.All == 134415, "a built-in tab: Use Icon saves its icon")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. BS20-04: Quick Setup opened by hand is not reset by the offer to someone new
------------------------------------------------------------------------
local function bootNew()
	package.loaded.mock = nil
	local M = require("mock")
	M.greetNew = true
	_G.BagSmithDB, _G.BagSmithCharDB = nil, nil
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice = nil, nil
	local timers, after = {}, C_Timer.After
	C_Timer.After = function(t, fn) if t == 2 then timers[#timers + 1] = fn else after(t, fn) end end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M, timers
end
do
	local n, M, timers = bootNew()
	local Q = n.QuickSetup
	check(#timers >= 1 and BagSmithDB.quickOffered == false, "(someone new: the offer is waiting) " .. #timers .. " " .. tostring(BagSmithDB.quickOffered))
	Q:Open(); Q:Next(); Q:Next()
	check(Q.step == 2 and Q.picked[1] and BagSmithDB.quickOffered == true, "opened by hand and moved on: the offer is used up")
	for _, fn in ipairs(timers) do fn() end
	check(Q.step == 2 and Q.picked[1] and Q.opened == "hand", "the offer's moment passes: Quick Setup stays where it was (step " .. tostring(Q.step) .. ")")
end
do   -- the offer put off by a fight, Quick Setup opened by hand meanwhile
	local n, M, timers = bootNew()
	local Q = n.QuickSetup
	M.combat = true
	for _, fn in ipairs(timers) do fn() end
	check(Q.afterCombat ~= nil, "(in a fight: the offer waits for it to end)")
	M.combat = false
	Q:Open(); Q:Next()
	M.fire("PLAYER_REGEN_ENABLED"); M.runTimers()
	check(Q.step == 1 and Q.opened == "hand", "the fight ends: Quick Setup, opened by hand meanwhile, is not started again")
end
do   -- and for someone new who did not open it: the offer opens it, once
	local n, M, timers = bootNew()
	for _, fn in ipairs(timers) do fn() end
	check(n.QuickSetup.opened == "auto" and BagSmithDB.quickOffered == true, "not opened by hand: the offer opens it, as before")
end

------------------------------------------------------------------------
-- 6. BS20-05: the icon passes pause when the picker closes, and go on from there when it opens
------------------------------------------------------------------------
do
	local n, M = bootProfiles()
	local P, T = n.IconPicker, n.TabIcons
	local read = 0
	C_Spell = { GetSpellName = function(id) read = read + 1; return nil end }
	_G.debugprofilestop = nil
	P:Open("Audit Tab", n.Window.main)
	P:SetMode("search"); P:Typing("unfindable"); M.runTimers()
	local before = read
	check(before > 0 and before < T.GAP, "(a first search: the spell pass under way, " .. before .. " read)")
	P.frame:Hide()
	for _ = 1, 30 do M.runTimers() end
	check(read == before, "the picker closed: the pass pauses (" .. read .. " read, " .. before .. " when it closed)")
	P:Open("Audit Tab", n.Window.main)
	P:SetMode("search"); P:Typing("unfindable")
	for _ = 1, 300 do M.runTimers() end
	check(read == T.GAP, "opened again: it goes on from where it paused and ends, no name read twice (" .. read .. ")")
end

------------------------------------------------------------------------
-- 7. The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("## Version: ([^\r\n]+)")
local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
check((beta and beta >= 23) or final, "the TOC is at 2.0.0-beta23 or later (the exact version is pinned in tests/run.lua)")
