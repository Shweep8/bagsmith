-- ======== 2.7.3-beta2: Dim Junk dims every grey item, the helpers' lists with a gamepad, and 2.7.3's card ========
-- Shweep, 19 Dec: "Please include the other two things we discussed in this patch", the two he had approved for the
-- next patch, and then "And yes a what's new for this".
-- Dim Junk. His report: "Just noticed today that I'm not getting the junk color anymore", then of a photo of his Junk
-- section, "it actually seems to be specific items"; to dimming every grey item, "yes". Every grey item goes to the
-- Junk section (Core/Classify.lua), but only a grey item a vendor buys, or a marked one, is junk to sell (Junk:IsJunk),
-- and that alone was dimmed: a grey item no vendor buys (a note one can read, a page) sat in full color beside dimmed
-- junk. Core/Junk.lua: Junk:LooksJunk, what Dim Junk dims; the coin and Sell All Junk keep Junk:IsJunk.
-- The helpers' lists. His words, "Yes fix them for the rare cases and the DE issue with the corner buttons": the Loot
-- Helper, the Disenchant Helper and the DE Exclusion List take the page rule Settings has (f.ctlPage, C:PagePick), so
-- Up and Down keep to the list's rows while it has any that way, in view or not (the list wheeled under the gamepad's
-- choice, the Disenchant Helper sized short); and the Disenchant Helper names its list for its corner buttons
-- (f.ctlUnder, C:UnderList): Down from the last row to Results, Up from Results and Close back to the list. The game's
-- navigation is modelled as ever (tests/smartnav.lua); not seen in the game.
--   1. Dim Junk.  2. The Loot Helper.  3. The Disenchant Helper.  4. The DE Exclusion List, and Settings unchanged.
--   5. The 2.7.3 card.  6. The source and the changelog.  7. The build.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local S = dofile("tests/navsweep.lua")
local settle = S.settle

------------------------------------------------------------------------
-- 1. Dim Junk
------------------------------------------------------------------------
local JUNK = {
	{ id = 9701, name = "Broken Fang", q = 0, class = 15, subclass = 0, price = 3 },
	{ id = 9711, name = "Crumpled Note", q = 0, class = 15, subclass = 0, price = 0, readable = true, noValue = true },
	{ id = 9712, name = "Torn Page", q = 0, class = 15, subclass = 0, price = 0 },
	{ id = 9721, name = "Old Boot", q = 1, class = 15, subclass = 0, price = 12 },
	{ id = 9722, name = "Spare Buckle", q = 1, class = 15, subclass = 0, price = 9 },
}
local function buttons(n)
	local by = {}
	for _, b in ipairs(n.Buttons.all or {}) do
		if b:IsShown() and b.filled and b.rec and b.rec.name then by[b.rec.name] = b end
	end
	return by
end
for _, view in ipairs({ "icons", "list" }) do
	local V = view .. ": "
	local n, M = S.boot({ skin = "modern", view = view, grp = "type", dimJunk = true }, JUNK)
	local J = n.Junk
	n.cdb.junkMarks = { [9721] = true }
	n:RefreshViews(true); settle(M, 6)
	local by = buttons(n)
	local fang, note, page, boot, buckle = by["Broken Fang"], by["Crumpled Note"], by["Torn Page"], by["Old Boot"], by["Spare Buckle"]
	check(fang and note and page and boot and buckle, V .. "(setup) all five items shown")
	if fang and note and page and boot and buckle then
		check(fang.dimmedJunk == true and J:IsJunk(fang.rec) and fang.junkCoin and fang.junkCoin:IsShown(), V .. "a grey item a vendor buys: dimmed, with its coin, as before")
		check(note.dimmedJunk == true and page.dimmedJunk == true, V .. "a grey item no vendor buys (a note, a page): dimmed now")
		check(not J:IsJunk(note.rec) and not J:IsJunk(page.rec), V .. "but still not junk to sell")
		check(not (note.junkCoin and note.junkCoin:IsShown()) and not (page.junkCoin and page.junkCoin:IsShown()), V .. "so no coin on them, as before")
		check(boot.dimmedJunk == true and J:IsJunk(boot.rec), V .. "an item you marked as junk: dimmed and junk, as before")
		check(buckle.dimmedJunk == false, V .. "any other item: not dimmed")
		check(note.rec.cat == fang.rec.cat and page.rec.cat == fang.rec.cat, V .. "the three grey items share the Junk section, as before (" .. tostring(fang.rec.cat) .. ")")
		local look = J:DimLook()
		check(math.abs((note.icon:GetAlpha() or 1) - look.alpha) < 0.01 and math.abs((fang.icon:GetAlpha() or 1) - look.alpha) < 0.01, V .. "dimmed the same way as the junk beside them")
		-- what Sell All Junk would sell: unchanged
		local names = {}
		for _, r in ipairs(J:JunkInBags() or {}) do names[#names + 1] = (r.rec and r.rec.name) or r.name or tostring(r.itemID) end
		local list = table.concat(names, ", ")
		check(list:find("Broken Fang", 1, true) and list:find("Old Boot", 1, true) and not list:find("Crumpled Note", 1, true) and not list:find("Torn Page", 1, true), V .. "'Sell All Junk' sells the grey item a vendor buys and the marked one, nothing more (" .. list .. ")")
		-- Dim Junk off: nothing dimmed
		n.db.dimJunk = false; n:RefreshViews(true); settle(M, 6)
		by = buttons(n)
		check(by["Crumpled Note"].dimmedJunk == false and by["Broken Fang"].dimmedJunk == false and by["Old Boot"].dimmedJunk == false, V .. "with 'Dim Junk' off, nothing is dimmed")
		check(by["Broken Fang"].junkCoin and by["Broken Fang"].junkCoin:IsShown(), V .. "and the coin still shows")
	end
	check((n.errors or 0) == 0, V .. "no errors")
end
do
	local n = S.boot({ skin = "modern" }, JUNK)
	local J = n.Junk
	check(J:LooksJunk(nil) == false and J:LooksJunk({ empty = true, quality = 0 }) == false, "Junk:LooksJunk: no item, an empty slot: no")
	check(J:LooksJunk({ itemID = 1, quality = 0, sellPrice = 0 }) == true and J:LooksJunk({ itemID = 1, quality = 0, sellPrice = 5 }) == true, "a grey item, with a price or without: yes")
	check(J:LooksJunk({ itemID = 1, quality = 0, sellPrice = 0, qualityUnknown = true }) == false, "a quality the game hasn't said yet: only if it is junk to sell")
	check(J:LooksJunk({ itemID = 1, quality = 1, sellPrice = 5 }) == false, "a white item, not marked: no")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The Loot Helper
------------------------------------------------------------------------
local function bootLoot()
	local loot = {}
	_G.GetNumLootItems = function() return #loot end
	_G.GetLootSlotType = function(i) return loot[i] and 1 or 0 end
	_G.GetLootSlotLink = function(i) return loot[i] and ("|Hitem:" .. loot[i].id .. ":0|h[" .. loot[i].name .. "]|h") end
	_G.GetLootSlotInfo = function(i) local l = loot[i]; if l then return "icon", l.name, l.qty or 1, nil, l.q or 1 end end
	_G.LootSlot = function() end
	local items = {}
	for i = 1, 16 do items[i] = { id = 9700 + i, name = "Odd Bit " .. i, q = (i % 3 == 0) and 0 or 1, count = 1, class = 15, subclass = 0, price = i } end
	package.loaded.mock = nil; package.loaded.layout = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.install(M)
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16; for b = 1, 5 do M.sizes[b] = 0 end
	for i, it in ipairs(items) do M.put(0, i, it) end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", makeRoom = true, makeRoomValue = "vendor" } }, whatsNewSeen = "2.4.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local N = dofile("tests/smartnav.lua")(M, G, pad)
	local realInfo = C_Item.GetItemInfo
	C_Item.GetItemInfo = function(id)
		local num = tonumber(tostring(id):match("item:(%d+)")) or id
		if num == 9799 then return "Shiny Ring", nil, 2, nil, nil, nil, nil, 1, nil, nil, 500 end
		return realInfo(id)
	end
	_G.LootFrame = CreateFrame("Frame", "LootFrame", UIParent); LootFrame.GetRight = function() return 300 end; LootFrame.GetTop = function() return 700 end
	LootFrame:Show(); loot[1] = { id = 9799, name = "Shiny Ring", q = 2 }; M.fire("LOOT_OPENED"); settle(M, 4)
	local h = n.MakeRoom.frame
	local rows = {}
	for _, r in ipairs(h and h.destroyRows or {}) do if r:IsShown() then rows[#rows + 1] = r end end
	return n, M, pad, N, h, rows
end
-- from start, pressing dir while the press lands on a row of rows: the path, and where it left them
local function walk(M, pad, N, f, rows, start, dir, max)
	local isRow = {}
	for i, r in ipairs(rows) do isRow[r] = i end
	local cur, path = start, {}
	pad.select(f, cur); settle(M, 2)
	for _ = 1, max or 40 do
		local t = N.move(N.stops(f), cur, dir)
		if not isRow[t] then return path, t end
		path[#path + 1] = isRow[t]
		pad.select(f, t); settle(M, 2); cur = t
	end
	return path, nil
end
local function inOrder(path, from, to)
	if #path ~= to - from + 1 then return false end
	for i, v in ipairs(path) do if v ~= from + i - 1 then return false end end
	return true
end
-- the last row of rows whose middle shows in the scroll area sf, and the first
local function shownEnds(N, rows, sf)
	local first, last
	for _, r in ipairs(rows) do if N.valid({ b = r, scroll = sf }) then first = first or r; last = r end end
	return first, last
end
local function indexOf(rows, b) for i, r in ipairs(rows) do if r == b then return i end end return 0 end
do
	local n, M, pad, N, h, rows = bootLoot()
	local C = n.Controller
	check(h and h:IsShown() and #rows == 16, "(setup) the Loot Helper, with 16 items in its list (" .. #rows .. ")")
	if h and #rows == 16 then
		check(h.ctlPage == true and h.ctlUnder == nil, "it asks for the page rule; its list has nothing in its corners")
		local path, out = walk(M, pad, N, h, rows, rows[1], "down")
		check(inOrder(path, 2, 16) and out == h.act, "Down from the first row: every row in turn, then the button under the list, as before")
		-- the rare case: the list at its top, the gamepad on its last row showing without the list having followed
		h.letGo:SetVerticalScroll(0); C:LinkLines(h); settle(M, 2)
		local _, edge = shownEnds(N, rows, h.letGo)
		local at = indexOf(rows, edge)
		check(at > 1 and at < 16, "(setup) the list at its top: row " .. at .. " is its last showing")
		pad.current = edge; C:LinkLines(h)
		check(N.move(N.stops(h), edge, "down") == rows[at + 1], "the gamepad on it, the list not following: Down goes to the next row, out of view (it went to the button under the list)")
		-- the same going up: the list at its end, the gamepad on its first row showing
		local range = math.max(0, #rows * rows[1]:GetHeight() - select(4, h.letGo:GetRect()))
		h.letGo:SetVerticalScroll(range); C:LinkLines(h); settle(M, 2)
		local top = shownEnds(N, rows, h.letGo)
		local ti = indexOf(rows, top)
		check(ti > 1, "(setup) the list at its end: row " .. ti .. " is its first showing")
		pad.current = top; C:LinkLines(h)
		check(N.move(N.stops(h), top, "up") == rows[ti - 1], "Up from it goes to the row above, out of view")
		-- Up from the button under the list: the way chosen, as before (2.5.0-beta24)
		h.letGo:SetVerticalScroll(0); C:LinkLines(h); settle(M, 2)
		check(N.move(N.stops(h), h.act, "up") == rows[1], "Up from the button under the list: the way chosen, as before")
	end
	check((n.errors or 0) == 0, "the Loot Helper: no errors")
end

------------------------------------------------------------------------
-- 3. The Disenchant Helper
------------------------------------------------------------------------
local function bootDE(count, prof)
	_G.IsSpellKnown = function(id) return id == 13262 end
	_G.GetNumSkillLines = function() return 2 end
	_G.GetSkillLineInfo = function(i) if i == 1 then return "Professions", true end return "Enchanting", false, nil, 150 end
	_G.RegisterStateDriver = _G.RegisterStateDriver or function() end
	_G.UnregisterStateDriver = _G.UnregisterStateDriver or function() end
	local items = {}
	for i = 1, count do items[i] = { id = 7000 + i, name = "Green Thing " .. i, q = 2, count = 1, class = 4, subclass = 1, price = 400 + i, ilvl = 20 + i, equip = "INVTYPE_FEET" } end
	local p = { skin = "modern", deEnabled = true }
	for k, v in pairs(prof or {}) do p[k] = v end
	local n, M, pad, N = S.boot(p, items)
	if p.deSize then n.db.deSize = p.deSize end   -- (a size the window was given by hand: saved apart from the profile's settings)
	n.Disenchant:Show(); settle(M)
	local f = n.Disenchant.frame
	local rows = {}
	for _, r in ipairs(f.rows or {}) do if r:IsShown() and r.entry then rows[#rows + 1] = r end end
	return n, M, pad, N, f, rows
end
for _, skin in ipairs({ "modern", "classic" }) do
	local K = skin .. ": "
	local n, M, pad, N, f, rows = bootDE(16, { skin = skin })
	local C = n.Controller
	check(f and f:IsShown() and #rows == 16, K .. "(setup) the Disenchant Helper, with 16 items in its list (" .. #rows .. ")")
	if f and #rows == 16 then
		check(f.ctlPage == true and f.ctlUnder == f.scroll, K .. "it asks for the page rule, and names its list for the buttons under it")
		local path, out = walk(M, pad, N, f, rows, rows[1], "down")
		check(inOrder(path, 2, 16), K .. "Down from the first row: every row in turn")
		check(out == f.resultsBtn, K .. "then 'Results' (it went round to the top of the window): " .. N.name(out))
		pad.select(f, f.resultsBtn); settle(M, 2)
		check(N.move(N.stops(f), f.resultsBtn, "right") == f.close, K .. "Right from 'Results': 'Close', as before")
		local _, low = shownEnds(N, rows, f.scroll)
		check(low == rows[16], K .. "(setup) the list at its end: its last row is its lowest showing")
		check(N.move(N.stops(f), f.resultsBtn, "up") == low, K .. "Up from 'Results': the list's lowest row showing (it was the one above it)")
		pad.select(f, f.close); settle(M, 2)
		check(N.move(N.stops(f), f.close, "up") == low, K .. "Up from 'Close': the list's lowest row showing (it passed the list for a button above it)")
		local d = N.move(N.stops(f), f.resultsBtn, "down")
		check(indexOf(rows, d) == 0 and d ~= f.close, K .. "Down from 'Results' leaves the list and its corner alone, as before: " .. N.name(d))
		-- the list at its top: Up from the corner buttons goes to its lowest row showing then
		f.scroll:SetVerticalScroll(0); C:LinkLines(f); settle(M, 2)
		local _, low0 = shownEnds(N, rows, f.scroll)
		check(low0 ~= rows[16] and N.move(N.stops(f), f.resultsBtn, "up") == low0 and N.move(N.stops(f), f.close, "up") == low0, K .. "the list at its top: Up from either goes to its lowest row showing, row " .. indexOf(rows, low0))
		-- the rare case: the gamepad on that row without the list following
		pad.current = low0; C:LinkLines(f)
		check(N.move(N.stops(f), low0, "down") == rows[indexOf(rows, low0) + 1], K .. "the gamepad on it, the list not following: Down goes to the next row, out of view (it left the list)")
		-- Up from the list's first row: Disenchant, as before (2.5.0-beta30)
		check(N.move(N.stops(f), rows[1], "up") == n.Disenchant:GamepadStop(), K .. "Up from the first row: the Disenchant button, as before")
		-- Wrap Around at the Edges off: Down from the last row still goes to Results (it is not a way round)
		n.db.ctlWrap = false
		f.scroll:SetVerticalScroll(9999); C:LinkLines(f); settle(M, 2)
		check(N.move(N.stops(f), rows[16], "down") == f.resultsBtn, K .. "with 'Wrap Around at the Edges' off: Down from the last row still goes to 'Results'")
		n.db.ctlWrap = nil
	end
	check((n.errors or 0) == 0, K .. "no errors")
end
do
	-- the window as short as it goes: every row in turn, then Results
	local n, M, pad, N, f, rows = bootDE(12, { deSize = { 620, 320 } })
	check(f and math.abs(f:GetHeight() - 320) < 1 and #rows == 12, "(setup) the Disenchant Helper as short as it goes, 12 items")
	if f and #rows == 12 then
		local shown = 0
		for _, r in ipairs(rows) do if N.valid({ b = r, scroll = f.scroll }) then shown = shown + 1 end end
		check(shown >= 1 and shown <= 5, "(setup) a few rows show: " .. shown)
		local path, out = walk(M, pad, N, f, rows, rows[1], "down")
		check(inOrder(path, 2, 12) and out == f.resultsBtn, "Down from the first row: every row in turn, then 'Results'")
	end
	check((n.errors or 0) == 0, "short: no errors")
end
do
	-- two items, the list not filling its area: Down from the second to Results, Up from Results to the second
	local n, M, pad, N, f, rows = bootDE(2)
	check(#rows == 2, "(setup) two items in the list")
	if #rows == 2 then
		local path, out = walk(M, pad, N, f, rows, rows[1], "down")
		check(inOrder(path, 2, 2) and out == f.resultsBtn, "Down from the last of two rows: 'Results'")
		pad.select(f, f.close); settle(M, 2)
		check(N.move(N.stops(f), f.close, "up") == rows[2] and N.move(N.stops(f), f.resultsBtn, "up") == rows[2], "Up from 'Close' or 'Results': the second row")
	end
	check((n.errors or 0) == 0, "two items: no errors")
end

------------------------------------------------------------------------
-- 4. The DE Exclusion List, and Settings unchanged
------------------------------------------------------------------------
do
	local n, M, pad, N = bootDE(4)
	local DE, C = n.Disenchant, n.Controller
	local t = DE:Never()
	for i = 1, 20 do t[7100 + i] = true end
	DE:ManageNever(); settle(M)
	local f = DE.neverFrame
	local rows = {}
	for _, r in ipairs(f.rows or {}) do if r:IsShown() then rows[#rows + 1] = r.remove end end
	check(f:IsShown() and #rows == 20, "(setup) the DE Exclusion List with 20 items (" .. #rows .. ")")
	check(f.ctlPage == true and f.ctlUnder == nil, "it asks for the page rule; its Close already stands under the list")
	if #rows == 20 then
		local path, out = walk(M, pad, N, f, rows, rows[1], "down")
		check(inOrder(path, 2, 20) and out == f.close, "Down from the first item: every item in turn, then 'Close', as before")
		f.scroll:SetVerticalScroll(0); C:LinkLines(f); settle(M, 2)
		local _, edge = shownEnds(N, rows, f.scroll)
		local at = indexOf(rows, edge)
		pad.current = edge; C:LinkLines(f)
		check(at > 1 and at < 20 and N.move(N.stops(f), edge, "down") == rows[at + 1], "the list at its top, the gamepad on its last item showing, the list not following: Down goes to the next item (it went to 'Close')")
	end
	check((n.errors or 0) == 0, "the DE Exclusion List: no errors")
end
-- the Loot Helper's two lists, made alike: the Loot Exclusion List and Protected Items
for _, kind in ipairs({ "never", "protect" }) do
	local n, M, pad, N = S.boot({ skin = "modern", makeRoom = true })
	local MR, C = n.MakeRoom, n.Controller
	local t = kind == "never" and MR:Never() or MR:Protected()
	for i = 1, 20 do t[7200 + i] = true end
	if kind == "never" then MR:ManageNever() else MR:ManageProtected() end
	settle(M)
	local f = MR[MR.LISTS[kind].frameKey]
	local rows = {}
	for _, r in ipairs(f and f.rows or {}) do if r:IsShown() then rows[#rows + 1] = r.remove end end
	check(f and f:IsShown() and #rows == 20, kind .. ": (setup) the list with 20 items (" .. #rows .. ")")
	check(f and f.ctlPage == true and f.ctlUnder == nil, kind .. ": it asks for the page rule")
	if f and #rows == 20 then
		local path, out = walk(M, pad, N, f, rows, rows[1], "down")
		check(inOrder(path, 2, 20) and out == f.close, kind .. ": Down from the first item: every item in turn, then 'Close', as before")
		f.scroll:SetVerticalScroll(0); C:LinkLines(f); settle(M, 2)
		local _, edge = shownEnds(N, rows, f.scroll)
		local at = indexOf(rows, edge)
		pad.current = edge; C:LinkLines(f)
		check(at > 1 and at < 20 and N.move(N.stops(f), edge, "down") == rows[at + 1], kind .. ": the list at its top, the gamepad on its last item showing, the list not following: Down goes to the next item")
	end
	check((n.errors or 0) == 0, kind .. ": no errors")
end
do
	local n, M = S.boot({ skin = "modern" })
	n.SettingsPanel:Show(); settle(M)
	local f = n.SettingsPanel.frame
	check(f and f.ctlPage == true and f.ctlUnder == nil, "Settings: the page rule, as since 2.7.1, and no list named for corner buttons")
	local mr = n.MakeRoom:Frame()
	check(mr.ctlUnder == nil, "the Loot Helper names no list for corner buttons: its button under the list is in line already")
end

------------------------------------------------------------------------
-- 5. The 2.7.3 card
------------------------------------------------------------------------
local ITEMS = {
	"|cfffac775Your Items After a Bank Visit:|r after using the 'Blizzard's Bags' button and then visiting the bank, the game could refuse to use some items until a /reload, like learning a recipe or putting a spike on a shield. BagSmith no longer causes this, and the button still opens Blizzard's bags in one click.",
	"|cfffac775All Your Grey Items Dimmed:|r with 'Dim Junk' on, every grey item is dimmed now, even ones a vendor won't buy. The coin still marks only what 'Sell All Junk' will sell.",
	"|cfffac775Helper Lists with a Gamepad:|r in the Loot Helper and the Disenchant Helper, Up and Down now always go through the list row by row. In the Disenchant Helper, Down from the last row goes to 'Results', and Up from there goes back to the list.",
}
local function bootCard(db, prof)
	package.loaded.mock = nil
	local M = require("mock")
	for b, size in pairs({ [0] = 16, [1] = 6 }) do M.sizes[b] = size end
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "9.9.9" }
	for k, v in pairs(db or {}) do _G.BagSmithDB[k] = v end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.7.3"   -- (the mock has no TOC: the release this card is for)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	return n, M
end
do
	local n = bootCard()
	local WN = n.WhatsNew
	local e = (function(W, v) for _, x in ipairs(W.ENTRIES) do if x.v == v then return x end end return { items = {} } end)(WN, "2.7.3")   -- (by design since 2.7.4-beta1: 2.7.4's card above it)
	check(e.v == "2.7.3" and e.heading == "BagSmith 2.7.3" and WN.ENTRIES[3] == e and WN.ENTRIES[4].v == "2.7.2" and WN.ENTRIES[5].v == "2.7.0", "2.7.3's entry, above 2.7.2's and 2.7.0's")   -- (by design since 2.7.5: one more update above)
	check(#e.items == 4, "four items: everything in the patch (" .. #e.items .. ")")   -- (by design since 2.7.3: the release added the ?, as the patch's last change)
	for i, want in ipairs(ITEMS) do check(e.items[i] == want, "item " .. i .. ", word for word: " .. tostring(e.items[i])) end
	check(e.opens == nil and e.note == nil and e.art == nil and e.remind == nil, "an ordinary update's card: it does not open by itself, and has no note, picture or reminder")
	local text = table.concat(e.items, " ")
	check(not text:find("\226\128\148") and not text:find("\226\128\147") and not text:find(" %- "), "no dashes")
	for i, t in ipairs(e.items) do check(t:find("^|cfffac775[A-Z][^|]-:|r %l") ~= nil, "item " .. i .. ": a title in the cards' gold, then its words from a small letter") end
	check(text:find("'Blizzard's Bags'", 1, true) and text:find("'Dim Junk'", 1, true) and text:find("'Sell All Junk'", 1, true) and text:find("'Results'", 1, true) and not text:find('"', 1, true), "what a player turns on or presses is in single quotes")
	check(not text:find("add%-on") and not text:find("game's bags", 1, true) and not text:find("taint", 1, true) and not text:find("in a fight", 1, true) and not text:find("GamePad", 1, true), "the words players know")
	local tabs = WN:Tabs()
	check(tabs[1].primary.v == "2.7.0" and #tabs[1].patches == 2 and tabs[1].patches[1] == e and tabs[1].patches[2].v == "2.7.2", "an update under the 2.7 tab, before 2.7.2's")
	check(tabs[1].heading == "A Holiday Gift - One More Update", "the tab itself still reads as 2.7's own card")
	_G.BagSmithDB = nil
end
for _, skin in ipairs({ "modern", "classic" }) do
	local K = skin .. ": "
	-- someone updating from 2.7.2 who read its card: nothing opens by itself; NEW says there is something to read
	local n, M = bootCard({ whatsNewSeen = "2.7.2", whatsNewButtonSeen = "2.7.2", whatsNewPatchSeen = { ["2.7.2"] = true } }, { skin = skin })
	local WN = n.WhatsNew
	local e = (function(W, v) for _, x in ipairs(W.ENTRIES) do if x.v == v then return x end end return { items = {} } end)(WN, "2.7.3")   -- (by design since 2.7.4-beta1: 2.7.4's card above it)
	check(#WN:UnseenReleases() == 0 and WN:UnseenOpener() == nil and not WN:Pending(), K .. "updating from 2.7.2: nothing is waiting to open")
	ToggleAllBags(); M.runTimers(); M.runTimers()
	check(not (BagSmithWhatsNew and BagSmithWhatsNew:IsShown()), K .. "the bags open: the card does not")
	check(WN:PatchNew(e) == true and WN:ButtonNew() == true, K .. "NEW on the update's button, and on Settings' What's New button")
	WN:ShowLatest(); M.runTimers()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and f.entries[f.sel].v == "2.7.0" and f.sub == nil, K .. "opened from Settings: on the 2.7 tab, on 2.7's own notes")
	WN:SelectPatch(1); M.runTimers()
	check(f.sub == 1 and f.entries[f.sel].patches[f.sub].v == "2.7.3", K .. "its first button: 2.7.3's notes")
	local shown = {}
	for _, l in ipairs(f.lines or {}) do if l:IsShown() and l.text then shown[#shown + 1] = l.text end end
	local all = table.concat(shown, "\n")
	check(all:find("Your Items After a Bank Visit", 1, true) and all:find("All Your Grey Items Dimmed", 1, true) and all:find("Helper Lists with a Gamepad", 1, true), K .. "all three items are on the card")
	check(not all:find("More Room for Your Items", 1, true) and not all:find("Bind to Action Bar", 1, true), K .. "and 2.7.2's and 2.7's own are not, while it shows")
	check(BagSmithDB.whatsNewPatchSeen["2.7.3"] == true and WN:PatchNew(e) == false, K .. "opening it clears its NEW")
	WN:SelectPatch(2); M.runTimers()
	check(f.sub == 2 and f.entries[f.sel].patches[f.sub].v == "2.7.2", K .. "the second button: 2.7.2's notes, still there")
	WN:Close(); M.runTimers()
	check((n.errors or 0) == 0, K .. "no errors")
	_G.BagSmithDB = nil
	-- someone updating from 2.6: 2.7's card opens by itself, as before, with both updates a button away
	n, M = bootCard({ whatsNewSeen = "2.6.0" }, { skin = skin })
	WN = n.WhatsNew
	ToggleAllBags(); M.runTimers(); M.runTimers()
	f = BagSmithWhatsNew
	check(f and f:IsShown() and f.entries[f.sel].v == "2.7.0" and f.sub == nil, K .. "updating from 2.6: 2.7's card opens on 2.7's own notes")
	check(WN:PatchNew(WN.ENTRIES[3]) == true and WN:PatchNew(WN.ENTRIES[4]) == true, K .. "with NEW on both updates' buttons")   -- (by design since 2.7.5: one more update above)
	WN:Close(); M.runTimers()
	check((n.errors or 0) == 0, K .. "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 6. The source and the changelog
------------------------------------------------------------------------
do
	local junk = slurp("BagSmith/Core/Junk.lua"):gsub("%-%-[^\n]*", "")
	check(junk:find("local dim = J:LooksJunk(rec) and ns.db and ns.db.dimJunk and true or false", 1, true) ~= nil, "Dim Junk dims by Junk:LooksJunk")
	check(select(2, junk:gsub("J:IsJunk%(", "")) >= 2 and not junk:find("LooksJunk(r)", 1, true), "the coin and the selling keep Junk:IsJunk")
	for _, f in ipairs({ "Core/MakeRoom.lua", "Core/Classify.lua", "Core/Corners.lua" }) do
		check(not slurp("BagSmith/" .. f):find("LooksJunk", 1, true), f .. ": what is junk elsewhere is unchanged")
	end
	local ctl = slurp("BagSmith/Core/Controller.lua"):gsub("%-%-[^\n]*", "")
	check(ctl:find("function C:UnderList(f, want, stops)", 1, true) ~= nil and ctl:find("if f.ctlUnder then self:UnderList(f, want, stops) end\n\tif f.ctlLinks then", 1, true) ~= nil, "the corner buttons' rule, before a window's own links")
	local de = slurp("BagSmith/Core/Disenchant.lua"):gsub("%-%-[^\n]*", "")
	check(de:find("f.ctlPage, f.ctlUnder = true, f.scroll", 1, true) ~= nil, "the Disenchant Helper asks for both")
	check(select(2, de:gsub("f%.ctlPage = true", "")) == 1, "the DE Exclusion List asks for the page rule")
	local mr = slurp("BagSmith/Core/MakeRoom.lua"):gsub("%-%-[^\n]*", "")
	check(select(2, mr:gsub("\tf%.ctlPage = true", "")) == 2, "the Loot Helper and its two lists ask for the page rule")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.7%.3\n(.-)\n## 2%.7%.2\n") or ""
	local flat = sec:gsub("\n  ", " ")
	local changed = "\n" .. (flat:match("\nChanged:\n(.-)\n\nFixed:") or "")
	local fixed = "\n" .. (flat:match("\nFixed:\n(.*)$") or "")
	check(changed:find("\n- 'Dim Junk' now dims every grey item, also ones a vendor won't buy, such as a note you can read.", 1, true) ~= nil, "Changed: 'Dim Junk'")
	check(changed:find("The coin on junk and 'Sell All Junk' are unchanged", 1, true) ~= nil, "what it leaves as it was")
	check(changed:find("\n- What's New has a card for this update, on its own button under the 2.7 tab.", 1, true) ~= nil, "Changed: the card")
	check(fixed:find("\n- With a gamepad, Up and Down in the Loot Helper, the Disenchant Helper and their lists (both Exclusion Lists and Protected Items) now always go through the list row by row, all the way to its end.", 1, true) ~= nil, "Fixed: row by row in the helpers' lists")
	check(fixed:find("\n- With a gamepad, Down from the Disenchant Helper's last row now goes to 'Results' instead of round to the top of the window, and Up from 'Results' or 'Close' goes back to the list.", 1, true) ~= nil, "Fixed: the Disenchant Helper's corner buttons")
	local first, then_ = fixed:find("\n- After using the 'Blizzard's Bags' button", 1, true), fixed:find("\n- With a gamepad, Up", 1, true)
	check(first and then_ and first < then_, "beta1's fix first")
	check(not flat:find("GamePad", 1, true) and not flat:find("add%-on") and not flat:find("PagePick", 1, true) and not flat:find("LooksJunk", 1, true), "the words players know")
end

------------------------------------------------------------------------
-- 7. The build
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n\r]+)") or ""
	local major, minor, patch, beta = ver:match("^(%d+)%.(%d+)%.(%d+)%-?b?e?t?a?(%d*)$")
	major, minor, patch, beta = tonumber(major), tonumber(minor), tonumber(patch), tonumber(beta)
	local later = major and (major > 2 or (major == 2 and (minor > 7 or (minor == 7 and (patch > 3 or (patch == 3 and (beta == nil or beta >= 2)))))))
	check(later, "the version: 2.7.3-beta2 or later (" .. ver .. ")")
end
