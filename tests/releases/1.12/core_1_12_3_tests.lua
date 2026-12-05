-- ======== 1.12.3 (Shweep, 30 Nov, of a player's report: "yes also was a hotfix") ========
-- A hotfix on 1.12.2 with one fix: Settings > Sheets > Global Inv Sheets.
--
-- The report (a player, on Discord, 30 Nov): "When you uncheck these, the check box disappears... It doesn't on the
-- Bank / Bag ones above it." Unticking one of Global Inventory's tabs took its checkbox away, so the tab could not be
-- ticked again: there was no way to bring it back from Settings.
--
-- The fault, in every release from 1.9.0, where the page came in, to 1.12.2: the page worked out a row's tick as
-- (id ~= "All") and not hidden[id] or nil. For a hidden tab that is true and false or nil, which is nil, and the
-- list draws a checkbox only for a row whose tick is not nil: that is how All, which is always shown, has none. So
-- a hidden tab looked like All. The Bag Sheets and Bank Sheets page worked its ticks out rightly.
--
-- The fix: the same form as that page. Nothing was lost meanwhile: a hidden tab was only ever a name in the saved
-- list of hidden tabs, and its checkbox, drawn again, ticks it back.
--
-- This set follows the click, the tick back, a tab hidden since an earlier version, All, the order arrows, the two
-- pages that were right, and what Global Inventory itself then shows; then the changelog, the version, and What's
-- New, which this hotfix leaves alone.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, globalInv)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, whatsNewSeen = "1.12.2", profiles = { Default = { skin = skin or "modern" } }, globalInv = globalInv }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	return n, M, P
end
-- the list's rows on the page shown, top to bottom
local function rows(P)
	local t = {}
	for _, l in ipairs(P.pools.list or {}) do if l:IsShown() then for _, r in ipairs(l.rows) do if r:IsShown() then t[#t + 1] = r end end end end
	return t
end
local function rowOf(P, id) for _, r in ipairs(rows(P)) do if r.id == id then return r end end end
-- the page as words: each tab with its checkbox ticked "[x]", empty "[ ]", or none at all
local function say(P)
	local out = {}
	for _, r in ipairs(rows(P)) do out[#out + 1] = tostring(r.id) .. (r.box:IsShown() and (r.box:GetChecked() and "[x]" or "[ ]") or "(no box)") end
	return table.concat(out, " ")
end
-- a click on a row's checkbox, as a player clicks it: the box flips, then says so
local function click(M, r) r.box:SetChecked(not r.box:GetChecked()); r.box:GetScript("OnClick")(r.box); M.runTimers() end
local ALL = "All(no box) Gear[x] Consumables[x] TradeGoods[x] Quest[x] Junk[x] GearSets[x] Bank[x]"

------------------------------------------------------------------------
-- 1. His player's report: untick a tab on Global Inv Sheets
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	local G = n.Inventory:Settings()
	P:ShowPage("globalsheets"); M.runTimers()
	check(say(P) == ALL, skin .. ": (setup) Global Inv Sheets as it comes: every tab ticked, All with no checkbox: " .. say(P))
	-- unticked: hidden in Global Inventory, and its checkbox is still there, empty
	click(M, rowOf(P, "Gear"))
	check(table.concat(G.hiddenTabs, ",") == "Gear", skin .. ": Gear unticked: it is hidden in Global Inventory")
	check(rowOf(P, "Gear") ~= nil and rowOf(P, "Gear").box:IsShown() and rowOf(P, "Gear").box:GetChecked() == false, skin .. ": and its checkbox is still there, empty (it was gone: his player's report)")
	check(say(P) == "All(no box) Gear[ ] Consumables[x] TradeGoods[x] Quest[x] Junk[x] GearSets[x] Bank[x]", skin .. ": the page: " .. say(P))
	-- a second one, as in his own screenshot (Gear and Junk)
	click(M, rowOf(P, "Junk"))
	check(say(P) == "All(no box) Gear[ ] Consumables[x] TradeGoods[x] Quest[x] Junk[ ] GearSets[x] Bank[x]" and table.concat(G.hiddenTabs, ",") == "Gear,Junk", skin .. ": a second: both keep their checkboxes: " .. say(P))
	-- ticked again: shown again
	click(M, rowOf(P, "Gear"))
	check(table.concat(G.hiddenTabs, ",") == "Junk" and rowOf(P, "Gear").box:IsShown() and rowOf(P, "Gear").box:GetChecked() == true, skin .. ": ticked again: Gear is shown again")
	click(M, rowOf(P, "Junk"))
	check(#G.hiddenTabs == 0 and say(P) == ALL, skin .. ": and Junk: the page is as it came: " .. say(P))
	-- leaving the page and coming back, and closing Settings and opening it, keep an unticked tab's checkbox
	click(M, rowOf(P, "Quest"))
	P:ShowPage("bagsheets"); M.runTimers(); P:ShowPage("globalsheets"); M.runTimers()
	check(rowOf(P, "Quest").box:IsShown() and rowOf(P, "Quest").box:GetChecked() == false, skin .. ": away to another page and back: Quest's empty checkbox is there")
	P:Hide(); M.runTimers(); P:Show(); M.runTimers(); P:ShowPage("globalsheets"); M.runTimers()
	check(rowOf(P, "Quest").box:IsShown() and rowOf(P, "Quest").box:GetChecked() == false, skin .. ": Settings closed and opened: still there")
	-- All never had a checkbox, and has none: it is always shown, and a click on its row's box, were there one, hides nothing
	check(not rowOf(P, "All").box:IsShown(), skin .. ": All has no checkbox, as before: it is always shown")
	-- every tab unticked: each keeps its checkbox, and All is what Global Inventory is left with
	for _, id in ipairs({ "Gear", "Consumables", "TradeGoods", "Junk", "GearSets", "Bank" }) do click(M, rowOf(P, id)) end
	check(say(P) == "All(no box) Gear[ ] Consumables[ ] TradeGoods[ ] Quest[ ] Junk[ ] GearSets[ ] Bank[ ]" and #G.hiddenTabs == 7, skin .. ": every tab unticked: every one keeps its checkbox: " .. say(P))
	for _, id in ipairs({ "Gear", "Consumables", "TradeGoods", "Quest", "Junk", "GearSets", "Bank" }) do click(M, rowOf(P, id)) end
	check(say(P) == ALL and #G.hiddenTabs == 0, skin .. ": and every one ticked back")
	-- the order arrows still move a row, ticked or not
	click(M, rowOf(P, "Junk"))
	local before = {}
	for i, id in ipairs(G.tabOrder) do before[i] = id end
	local r = rowOf(P, "Junk")
	r.onMove("Junk", -1); M.runTimers()
	check(n.IndexOf(G.tabOrder, "Junk") == n.IndexOf(before, "Junk") - 1 and rowOf(P, "Junk").box:IsShown() and rowOf(P, "Junk").box:GetChecked() == false, skin .. ": moved up while unticked: it moves, and keeps its empty checkbox")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. A tab hidden since an earlier version: its checkbox is back, and brings the tab back
------------------------------------------------------------------------
do
	-- saved by 1.9 to 1.12.2 after Gear and Junk were unticked there: they are in the saved list, and had no checkbox
	local n, M, P = boot("modern", { hiddenTabs = { "Gear", "Junk" } })
	local G = n.Inventory:Settings()
	check(table.concat(G.hiddenTabs, ",") == "Gear,Junk", "(setup) saved with Gear and Junk hidden in Global Inventory")
	P:ShowPage("globalsheets"); M.runTimers()
	check(say(P) == "All(no box) Gear[ ] Consumables[x] TradeGoods[x] Quest[x] Junk[ ] GearSets[x] Bank[x]", "the page shows them with empty checkboxes: " .. say(P))
	click(M, rowOf(P, "Gear")); click(M, rowOf(P, "Junk"))
	check(#G.hiddenTabs == 0 and say(P) == ALL, "ticked, they are shown again: nothing was lost while their checkboxes were gone")
	-- and Global Inventory's own tabs follow the page
	ToggleAllBags(); M.runTimers()
	local V = n.Window.main
	V:SetGlobal(true); M.runTimers()
	local function tabs() local t = {}; for _, b in ipairs(V.tabButtons or {}) do if b:IsShown() and b.sheet then t[#t + 1] = b.sheet end end; return table.concat(t, " ") end
	local shownAll = tabs()
	check(shownAll:find("Gear", 1, true) ~= nil and shownAll:find("Junk", 1, true) ~= nil, "Global Inventory shows Gear and Junk again: " .. shownAll)
	click(M, rowOf(P, "Gear"))
	check(tabs():find("Gear", 1, true) == nil and tabs():find("Junk", 1, true) ~= nil, "unticked on the page, Gear goes from Global Inventory's tabs: " .. tabs())
	click(M, rowOf(P, "Gear"))
	check(tabs() == shownAll, "ticked, it is back: " .. tabs())
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. The two pages that were right are as they were
------------------------------------------------------------------------
for _, page in ipairs({ "bagsheets", "banksheets" }) do
	local n, M, P = boot("modern")
	P:ShowPage(page); M.runTimers()
	local first = say(P)
	check(first:find("^All%(no box%) Gear%[x%]") ~= nil, page .. ": (setup) every tab ticked, All with no checkbox: " .. first)
	click(M, rowOf(P, "Gear"))
	check(rowOf(P, "Gear").box:IsShown() and rowOf(P, "Gear").box:GetChecked() == false and say(P):find("^All%(no box%) Gear%[ %]") ~= nil, page .. ": Gear unticked keeps its empty checkbox, as it always did: " .. say(P))
	click(M, rowOf(P, "Gear"))
	check(say(P) == first, page .. ": and ticks back")
	check((n.errors or 0) == 0, page .. ": no errors")
end

------------------------------------------------------------------------
-- 4. The changelog, the version, What's New
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.3 was merged back into the 2.0 line, 30 Nov: there 2.0.0's section leads the file, so what
	-- holds everywhere is that 1.12.3's section stands right above 1.12.2's; it read log:find("^## 1%.12%.3\n\nFixed:\n"),
	-- the top of the file, and took everything above 1.12.2 for 1.12.3's section)
	local sec = ("\n" .. log):match("\n(## 1%.12%.3\n\nFixed:\n.-\n)## 1%.12%.2\n")
	check(sec ~= nil, "the changelog has 1.12.3, right above 1.12.2")
	sec = sec or ""
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("\n- Sheets > Global Inv Sheets: unticking a tab no longer makes its checkbox disappear. If you unticked one before, its checkbox is back with this update, and you can tick it to show the tab again.\n", 1, true) ~= nil,
		"its one entry says what was wrong and what the update does for someone it happened to")
	check(select(2, sec:gsub("\n%- ", "")) == 1 and not sec:find("\226\128\148", 1, true) and not sec:find("\226\128\147", 1, true), "one entry, no dashes")
	local long = false
	for line in sec:gmatch("[^\n]+") do if #line > 116 then long = true end end
	check(not long, "no long line")
	local toc = slurp("BagSmith/BagSmith.toc")
	check((function(t) local x, y, z = t:match("\n## Version: (%d+)%.(%d+)%.(%d+)"); x, y, z = tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0; return x > 1 or (x == 1 and (y > 12 or (y == 12 and z >= 3))) end)(toc),
		"the TOC version is 1.12.3's or later (the exact one is pinned in tests/run.lua)")
	-- What's New is left alone: a small fix has no card, and nothing is shown again for it
	local n, M = boot("modern")
	local WN = n.WhatsNew
	local newest = WN.ENTRIES[3]   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)
	check(newest ~= nil and newest.v ~= "1.12.3" and newest.v ~= "1.12.2", "What's New has no card for this hotfix (its newest is " .. tostring(newest and newest.v) .. ")")
	check((n.errors or 0) == 0, "no errors")
end
