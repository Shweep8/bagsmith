-- ======== 2.6.0-beta6: /bs perf times the refill wherever the mouse is, says why when it isn't used, and splits its time ========
-- Shweep's /bs perf on beta5 (Classic, Icons, Travel Mode, the character's own bags): "Redrawing it when nothing moves:
-- not used for this view (a list sorted by a column, or another character's bags)". Neither was so: with the mouse over
-- the bags they hold still instead (1.5.0), and the probe gave that one line for every reason. Frames/ViewList.lua:
-- View:RefillWhyNot and View.REFILL_WHY (the refill's own tests, each with a name), view.refillWhy, the debug line "not
-- refilled in place: ...". Core/Slash.lua: the probe tells the window the mouse is away for its refills, and names the
-- reason when there is one.

local ITEMS = {
	{ bag = 0, slot = 1, it = { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 } },
	{ bag = 0, slot = 2, it = { id = 2592, name = "Wool Cloth", q = 1, count = 8, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 33 } },
	{ bag = 0, slot = 3, it = { id = 858, name = "Lesser Healing Potion", q = 1, count = 4, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 5 } },
	{ bag = 0, slot = 4, it = { id = 117, name = "Tough Jerky", q = 1, count = 10, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 6 } },
	{ bag = 1, slot = 1, it = { id = 25, name = "Worn Shortsword", q = 1, count = 1, class = 2, subclass = 7, type = "Weapon", sub = "One-Handed Swords", price = 7, equip = "INVTYPE_WEAPON" } },
}
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0], M.sizes[1] = 16, 6
	for _, e in ipairs(ITEMS) do local c = {}; for k, v in pairs(e.it) do c[k] = v end; M.put(e.bag, e.slot, c) end
	_G.C_EquipmentSet, _G.MAX_EQUIPMENT_SETS_PER_PLAYER = nil, nil
	if o.gearSet then M.installEquipmentSets(); M.addSet("Tank", { [16] = M.bagLoc(1, 1) }, 135000) end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", view = o.view or "icons", grp = "type", travelMode = o.travel, debug = o.debug } }, whatsNewSeen = "9.9.9" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	local V = n.Window.main
	local layouts = 0
	local real = n.View.Layout
	n.View.Layout = function(self, ...) if self == V then layouts = layouts + 1 end return real(self, ...) end
	return n, M, V, function() return layouts end
end
local function plain(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function said(M, at) local t = {}; for i = at, #M.log do t[#t + 1] = plain(M.log[i]) end; return table.concat(t, " // ") end
local function perf(M)
	local ms = 0
	_G.debugprofilestop = function() ms = ms + 1; return ms end
	local at = #M.log + 1
	SlashCmdList.BAGSMITH("perf")
	_G.debugprofilestop = nil
	return said(M, at)
end
local REFILL = "Redrawing it when nothing moves %(a stack growing%): [%d%.]+ ms on average %(5 times%)%."

------------------------------------------------------------------------
-- 1. /bs perf with the mouse over the bags: the refill is timed all the same
------------------------------------------------------------------------
for _, o in ipairs({ { skin = "classic", travel = true }, { skin = "modern" }, { skin = "classic", view = "list" } }) do
	local tag = o.skin .. " " .. (o.view or "icons") .. (o.travel and ", Travel Mode" or "")
	local n, M, V, layouts = boot(o)
	local over = function() return true end
	V.frame.IsMouseOver = over
	local out = perf(M)
	check(out:find(REFILL), tag .. ": the mouse over the bags: the refill timed, five times (" .. out .. ")")
	check(not out:find("not used", 1, true), tag .. ": and no \"not used\" line")
	check(rawget(V.frame, "IsMouseOver") == over and V.frame:IsMouseOver() == true, tag .. ": the window knows where the mouse is again afterwards")
	-- and under the mouse the bags hold still as ever
	local before, refills = layouts(), V.inPlaceRefills or 0
	M.bags[0][3].count = 2; n:Scan(); M.runTimers()
	check(V.held and layouts() == before and (V.inPlaceRefills or 0) == refills and V.refillWhy == "pointer", tag .. ": a count changed under the mouse: held still as before (" .. tostring(V.refillWhy) .. ")")
	V.frame.IsMouseOver = function() return false end
	for _ = 1, 3 do M.tick() end
	check((n.errors or 0) == 0, tag .. ": no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end
-- the mouse away, as before
do
	local n, M, V = boot({ skin = "classic" })
	local out = perf(M)
	check(out:find(REFILL), "the mouse away: the refill timed, as in beta5")
	check(rawget(V.frame, "IsMouseOver") == nil or V.frame:IsMouseOver() == false, "nothing left on the window")
end
-- stopped part way: the window still knows where the mouse is
do
	local n, M, V = boot()
	local over = function() return true end
	V.frame.IsMouseOver = over
	local real = V.Refresh
	V.Refresh = function(self, force, reason) if reason == "items" then error("stopped here") end return real(self, force, reason) end
	local out = perf(M)
	V.Refresh = nil
	check(out:find("/bs perf stopped", 1, true) and rawget(V.frame, "IsMouseOver") == over, "a probe that stops part way puts the window's mouse test back (" .. out .. ")")
end

------------------------------------------------------------------------
-- 2. When the refill isn't used, /bs perf says which reason it was
------------------------------------------------------------------------
do
	-- a list sorted by a column
	local n, M, V = boot({ view = "list" })
	n:SortByColumn(V.st, "n"); V:Refresh(true); M.runTimers()
	local out = perf(M)
	check(out:find("Redrawing it when nothing moves: not used while your bags are sorted by a column.", 1, true), "sorted by a column: it says so (" .. out .. ")")
	check(not out:find("another character", 1, true), "and names no other reason")
	-- the Gear Sets tab
	local n2, M2, V2 = boot({ gearSet = true })
	V2:SetSheet("GearSets"); for _ = 1, 6 do M2.runTimers() end
	out = perf(M2)
	check(V2.st.sheet == "GearSets" and out:find("Redrawing it when nothing moves: not used on the 'Gear Sets' tab.", 1, true), "the Gear Sets tab: it says so (" .. out .. ")")
	-- another character's bags
	local n3, M3, V3 = boot()
	n3:SaveCache()
	local mine = BagSmithDB.cache[n3:CharKey()]
	local alt = {}
	for k, v in pairs(mine) do alt[k] = v end
	alt.name, alt.guid = "Alt1", "Player-1-ALT00001"
	local key = "Alt1 - " .. tostring(mine.realm)
	BagSmithDB.cache[key] = alt
	V3:SetOwner(key); for _ = 1, 6 do M3.runTimers() end
	out = perf(M3)
	check(V3:IsCached() and out:find("Redrawing it when nothing moves: not used for another character's bags.", 1, true), "another character's bags: it says so (" .. out .. ")")
	-- anything else: the reason in plain words, and a word to report it
	local n4, M4, V4 = boot()
	local real = V4.RefillSame
	V4.RefillSame = function() return false end
	out = perf(M4)
	V4.RefillSame = nil
	check(out:find("Redrawing it when nothing moves: not used this time (a row changed since the last layout). If /bs perf says so again, please report it.", 1, true),
		"any other reason: said in plain words (" .. out .. ")")
	check(real ~= nil and (n.errors or 0) + (n2.errors or 0) + (n3.errors or 0) + (n4.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. The refill's reasons, each with a name (view.refillWhy), and said in the debug log
------------------------------------------------------------------------
do
	local n, M, V, layouts = boot({ debug = true })
	local W = n.View.REFILL_WHY
	for _, k in ipairs({ "asked", "small", "cached", "gearsets", "colsort", "bags", "combat", "cleaning", "held", "pointer", "empty", "moved", "rows" }) do
		check(type(W[k]) == "string" and #W[k] > 0, "a name for \"" .. k .. "\"")
	end
	-- nothing moves: refilled, no reason
	local at = #M.log + 1
	M.bags[0][3].count = 2; n:Scan(); M.runTimers()
	check(V.refillWhy == nil and said(M, at):find("refilled in place: nothing moved", 1, true) and not said(M, at):find("not refilled", 1, true), "a count changed: refilled, and the debug log says so")
	-- something new: a full layout, "something moved"
	at = #M.log + 1
	local before = layouts()
	M.put(1, 2, { id = 2770, name = "Copper Ore", q = 1, count = 3, class = 7, subclass = 7, type = "Trade Goods", sub = "Metal & Stone", price = 5 })
	n:Scan(); M.runTimers()
	check(layouts() == before + 1 and said(M, at):find("not refilled in place: something moved", 1, true), "a new item: a full layout, and the debug log says why (" .. said(M, at):sub(1, 200) .. ")")
	-- a full redraw asked for: no debug line (it was never a candidate)
	at = #M.log + 1
	V:Refresh(true); M.runTimers()
	check(V.refillWhy == "asked" and not said(M, at):find("not refilled in place", 1, true), "a full redraw asked for: its reason kept, nothing said")
	-- a row not as the layout left it
	at = #M.log + 1
	local row
	for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == 858 then row = b end end
	n.Buttons:Blank(row, { empty = true, bag = 0, slot = 3 })
	n:Scan(); M.runTimers()
	check(said(M, at):find("not refilled in place: a row changed since the last layout", 1, true), "a row blanked since: a full layout, and why")
	-- the mouse over the window
	at = #M.log + 1
	V.frame.IsMouseOver = function() return true end
	M.bags[0][3].count = 1; n:Scan(); M.runTimers()
	check(V.refillWhy == "pointer" and said(M, at):find("not refilled in place: your mouse is over the window", 1, true), "the mouse over the window: held still, and why")
	-- and while it holds still
	at = #M.log + 1
	V.frame.IsMouseOver = function() return false end
	M.bags[0][3].count = 3
	check(V.held, "(setup) held still")
	V:Refresh(nil, "items")
	check(V.refillWhy == "held" and said(M, at):find("not refilled in place: holding still under your mouse", 1, true), "while held still: a full layout, and why")
	for _ = 1, 3 do M.tick() end
	-- sorted by a column
	n:SortByColumn(V.st, "n"); V:Refresh(true); M.runTimers()
	at = #M.log + 1
	M.bags[0][1].count = 6; n:Scan(); M.runTimers()
	check(V.refillWhy == "colsort" and said(M, at):find("not refilled in place: sorted by a column", 1, true), "sorted by a column: a full layout, and why")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end
-- with debug off, nothing is said
do
	local n, M, V = boot()
	local at = #M.log + 1
	M.put(1, 2, { id = 2770, name = "Copper Ore", q = 1, count = 3, class = 7, subclass = 7, type = "Trade Goods", sub = "Metal & Stone", price = 5 })
	n:Scan(); M.runTimers()
	check(V.refillWhy == "moved" and said(M, at) == "", "debug off: the reason kept, nothing printed (" .. said(M, at) .. ")")
end

------------------------------------------------------------------------
-- 4. The gate itself, step by step: each reason by its name, the first that applies
------------------------------------------------------------------------
do
	local n, M, V, layouts = boot()
	local function stub(over)
		local v = setmetatable({ big = true, st = { sheet = "All" }, held = false, used = { {} }, layoutSig = "S",
			frame = { IsMouseOver = function() return false end }, CombatLocked = function() return false end }, { __index = n.View })
		for k, val in pairs(over or {}) do v[k] = val end
		return v
	end
	-- o: reason, force, bags, cached, cleaning, sig (false: none)
	local function why(over, o)
		o = o or {}
		local sig = o.sig
		if sig == nil then sig = "S" elseif sig == false then sig = nil end
		return stub(over):RefillWhyNot(o.reason or "items", o.force, o.bags, o.cached, o.cleaning, sig)
	end
	check(why() == nil, "nothing in the way: a refill")
	check(why(nil, { reason = "layout" }) == "asked" and why(nil, { force = true }) == "asked" and why(nil, { reason = "skin" }) == "asked", "any redraw but an items one, or a forced one: asked for in full")
	check(why({ big = false }) == "small", "a single bag's window")
	check(why(nil, { cached = true }) == "cached", "another character's bags")
	check(why({ st = { sheet = "GearSets" } }) == "gearsets", "the Gear Sets tab")
	check(why(nil, { bags = true }) == "bags", "a bag added or removed")
	check(why({ CombatLocked = function() return true end }) == "combat", "locked in combat")
	check(why(nil, { cleaning = true }) == "cleaning", "Clean Up running")
	check(why({ held = true }) == "held", "holding still")
	check(why({ frame = { IsMouseOver = function() return true end } }) == "pointer", "the mouse over the window")
	check(why({ used = {} }) == "empty" and why({ used = false }) == "empty", "nothing laid out yet")
	check(why(nil, { sig = false }) == "colsort", "no signature: sorted by a column")
	check(why(nil, { sig = "T" }) == "moved", "another signature: something moved")
	-- the first that applies
	check(why({ big = false }, { cached = true, bags = true }) == "small" and why({ held = true, frame = { IsMouseOver = function() return true end } }) == "held"
		and why({ CombatLocked = function() return true end }, { bags = true, cleaning = true }) == "bags"
		and why({ frame = { IsMouseOver = function() return true end } }, { cleaning = true, sig = "T" }) == "cleaning"
		and why({ used = {} }, { sig = false }) == "empty", "several at once: the first in the list is the one named")
	-- and in the window itself: Clean Up running, the window locked in combat, a bag swapped for a bigger one
	local before, refills = layouts(), V.inPlaceRefills or 0
	n.cleanupUntil = GetTime() + 5
	M.bags[0][3].count = 2; n:Scan(); M.runTimers()
	check(layouts() == before + 1 and (V.inPlaceRefills or 0) == refills and V.refillWhy == "cleaning", "a count changed while Clean Up runs: a full layout (" .. tostring(V.refillWhy) .. ")")
	n.cleanupUntil = nil
	M.combat = true   -- (a client that protects the window: its layout waits for the fight's end)
	V.CombatLocked = function() return true end
	M.bags[0][3].count = 3; n:Scan(); M.runTimers()
	check((V.inPlaceRefills or 0) == refills and V.refillWhy == "combat", "a count changed in a window locked in combat: no refill (" .. tostring(V.refillWhy) .. ")")
	V.CombatLocked = nil
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); M.runTimers()
	V:Refresh(true); M.runTimers()
	M.sizes[1] = 8
	M.bags[0][3].count = 4; n:Scan(); M.runTimers()
	check((V.inPlaceRefills or 0) == refills and V.refillWhy == "bags", "a bag swapped for a bigger one: no refill, and why (" .. tostring(V.refillWhy) .. ")")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 5. The 2.6 What's New card, in Shweep's words
------------------------------------------------------------------------
-- ("Feel free to slightly improve, but these are a bit closer to what I want", "don't need 6 shown to players")
do
	local n, M = boot()
	local card = (function() for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "2.6.0" then return x end end return { items = {} } end)()   -- (by design since 2.6.1-beta1: found by its version: 2.6.1's update is above it in the list)
	check(card.v == "2.6.0" and #card.items == 5, "five items")
	local items = table.concat(card.items, "\n")
	local body = {}
	for b in (items .. "\n"):gmatch("|r (.-)\n") do body[#body + 1] = b end
	-- (by design since 2.6.0-beta7: Shweep asked for the first item to say it is the bags themselves, not what
	-- is in them; core_2_6_0_beta7_tests.lua has its words)
	check(body[1]:find("with the bag bar open (the center button in the footer), pick an alt in the top left dropdown", 1, true) and body[1]:find("Their bank bags show on the 'Bank' tab too.", 1, true),
		"other characters' bags (" .. tostring(body[1]) .. ")")
	check(body[2] == "the bank window has its own alt picker now. The link button beside it keeps your bank on the same alt as your bags, or unlink it so your bank can pick its own.",
		"the bank's picker (" .. tostring(body[2]) .. ")")
	check(body[3] == "the built-in 'Library Books' section now holds all currently known library books, whatever language your game is in. It falls back to tooltip data if needed.",
		"Library Books (" .. tostring(body[3]) .. ")")
	check(body[4] == "in the Modern look, the window your gamepad is on glows with a simple outline, in the color you picked in the game's gamepad settings.", "the gamepad highlight, as it was")
	check(body[5] == "when a stack's count changes and nothing moves, like loot landing on a stack you already have, BagSmith updates those items in place instead of a full bag refresh.",
		"less redrawing (" .. tostring(body[5]) .. ")")
	check(not items:find("/bs perf", 1, true) and not items:find("See Where the Time Goes", 1, true), "/bs perf isn't on the card (it stays in the changelog)")
	check(not items:find(" - ", 1, true) and not items:find("\226\128\148") and not items:find("\226\128\147") and not items:find("GamePad", 1, true), "no dashes between sentences, \"gamepad\" as ever")
	for i, b in ipairs(body) do check(b:sub(1, 1) == b:sub(1, 1):lower(), "item " .. i .. " starts lower-case after its title, as the other cards do") end
	local log = (function() local f = assert(io.open("BagSmith/CHANGELOG.md", "rb")); local s = f:read("*a"); f:close(); return s end)()
	check((log:match("## 2%.6%.0\n(.-)\n## 2%.5%.3\n") or ""):find("/bs perf shows", 1, true), "and the changelog still tells of /bs perf")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. /bs perf splits the refill's time: listing the items, checking that nothing moved, updating the buttons, the rest
------------------------------------------------------------------------
-- (Shweep, on the refill's 6.3 ms against 12.9 in full: "yes add the split and build beta6")
do
	local n, M, V, layouts = boot({ skin = "classic" })
	local calls = { Filtered = 0, LayoutSig = 0, RefillSame = 0 }
	for name in pairs(calls) do
		local real = n.View[name]
		n.View[name] = function(self, ...) if self == V then calls[name] = calls[name] + 1 end return real(self, ...) end
	end
	local laid = layouts()
	local out = perf(M)
	local list, chk, fill, rows, rest = out:match("  Of that: ([%d%.]+) ms listing your items, ([%d%.]+) ms checking that nothing moved, ([%d%.]+) ms updating (%d+) item buttons, ([%d%.]+) ms on the rest%.")
	check(list ~= nil, "the split's line, under the refill's (" .. out .. ")")
	local avg = out:match("Redrawing it when nothing moves %(a stack growing%): ([%d%.]+) ms on average")
	check(out:find("on average %(5 times%)%. // BagSmith   Of that:") ~= nil, "right after the refill's line")
	check(tonumber(rows) == #V.laid and tonumber(rows) == 5, "it counts the item buttons a refill updates (" .. tostring(rows) .. ")")
	check(tonumber(list) > 0 and tonumber(chk) > 0 and tonumber(fill) > 0, "each part timed")
	check(math.abs(tonumber(list) + tonumber(chk) + tonumber(fill) + tonumber(rest) - tonumber(avg)) < 0.11, "the parts and the rest add up to the refill's time (" .. tostring(avg) .. ")")
	check(layouts() - laid == 6, "the full drawings as before: five and the one at the end")
	check(rawget(V, "Filtered") == nil and rawget(V, "LayoutSig") == nil and rawget(V, "RefillSame") == nil, "the timers are off the window afterwards")
	check(calls.RefillSame == 5, "one refill for each of the five redraws timed (" .. calls.RefillSame .. ")")
	-- not used: no split
	n:SortByColumn(V.st, "n"); V:Refresh(true); M.runTimers()
	out = perf(M)
	check(out:find("not used while your bags are sorted by a column", 1, true) and not out:find("Of that:", 1, true), "no refill, no split")
	-- stopped part way: the timers come off all the same
	local n2, M2, V2 = boot()
	local real = V2.Refresh
	V2.Refresh = function(self, force, reason) if reason == "items" then error("stopped here") end return real(self, force, reason) end
	out = perf(M2)
	V2.Refresh = nil
	check(out:find("/bs perf stopped", 1, true) and rawget(V2, "Filtered") == nil and rawget(V2, "LayoutSig") == nil and rawget(V2, "RefillSame") == nil, "a probe that stops part way takes its timers off the window")
	-- and the window still works: a count changed, refilled
	local refills = V2.inPlaceRefills or 0
	M2.bags[0][3].count = 2; n2:Scan(); M2.runTimers()
	check((V2.inPlaceRefills or 0) == refills + 1, "and the window refills as ever afterwards")
	check((n.errors or 0) + (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. The build
------------------------------------------------------------------------
do
	local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
	local toc = slurp("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.6%.0%-beta6\n") or toc:find("\n## Version: 2%.6%.0%-beta[7-9]") or toc:find("\n## Version: 2%.6%.0%-beta%d%d") or toc:find("\n## Version: 2%.6%.%d+\n") or toc:find("\n## Version: 2%.6%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[7-9]") or toc:find("## Version: [3-9]%."), "the version: 2.6.0-beta6 or later")   -- (by design since 2.6.1-beta1: a patch's own betas (2.6.1-beta1) are later too)
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = log:match("## 2%.6%.0\n(.-)\n## 2%.5%.3\n") or ""
	check(sec:find("Less redrawing", 1, true) and sec:find("/bs perf shows", 1, true), "the changelog's 2.6.0 section as it was")
	local long = 0
	for line in (sec .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = long + 1 end end
	check(long == 0 and not sec:find("\226\128\148", 1, true), "no line longer than 116, no dashes")
end
