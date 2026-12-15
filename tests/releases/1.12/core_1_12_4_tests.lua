-- ======== 1.12.4 (Shweep, 2 Dec, of a player's report: "also we need a hotfix for 1.12") ========
-- A hotfix on 1.12.3 with one fix: Clean Up at the bank.
--
-- The report (a player, on Discord, 2 Dec): "there's no clean up option for the bank and using the clean up bags button
-- from character bags doesn't clean up bank (mainly properly stacking items)", three part stacks of Iron Ore in the
-- bank among them.
--
-- The cause, in every release from 1.5.0: the broom was made for the bags window only. Its Clean Up sorted the bank
-- only from the bags window's Bank tab, at the bank; the bank window had no broom at all. The game's own bank sort
-- (C_Container.SortBankBags, which also stacks) is on WoW Forever's client: Shweep's /dump, "[1]=<function>".
--
-- The fix: the bank window has its own broom, in its search row between the search box and Filter (its title row folds
-- away in the Classic skin, and the toolbar keeps its labels). At the bank, Clean Up sorts your bags and your bank
-- together, from either window (Shweep: "for now tho the hotfix would keep them synced always"; a setting to keep them
-- apart can come with 2.0); the bank's sort a moment after the bags'. Away from the bank, the bags window's sorts your
-- bags as before, and the bank window's is greyed, saying why.
--
-- Rebuilt the same day (Shweep: "fix 1.12.4's filter now and repackage"): the first build's search box gave the broom
-- its width and both 4 px gaps, but the 6 px it kept before Filter went too, so the bank's Filter ended 6 px short of
-- the toolbar's end. This set checked the box's end against that same sum; it now checks Filter's own end as well.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, whatsNewSeen = "1.12.3", profiles = { Default = p } }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function settle(M) for _ = 1, 3 do M.runTimers() end end
-- the game's two sorts, counted
local function watchSorts()
	local log = {}
	C_Container.SortBags = function() log[#log + 1] = "bags" end
	C_Container.SortBankBags = function() log[#log + 1] = "bank" end
	return log
end
local function atBank(M) M.fire("BANKFRAME_OPENED"); settle(M) end
local function leaveBank(M) M.fire("BANKFRAME_CLOSED"); settle(M) end

------------------------------------------------------------------------
-- 1. The bank window's broom
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin)
	local sorts = watchSorts()
	ToggleAllBags(); settle(M)
	atBank(M)
	local B = n.Window.bank
	local b = B and B.btnCleanBank
	check(b ~= nil and b:IsShown() and b.tex.texture:find("ui%-broom") and b.tip == "Clean Up Bags and Bank", skin .. ": the bank window has a broom, \"Clean Up Bags and Bank\"")
	check(b.points[1][2] == B.noteSlot and b.points[1][4] == 4 and (B.btnFilter.points[1] or {})[2] == b and (B.btnFilter.points[1] or {})[4] == 4, skin .. ": in the search row, between the search box (after the room it keeps for its note) and Filter, 4 px from each (the bank's title row folds away in Classic)")   -- (by design since 2.3.0-beta1: the search row: the broom hangs after the room the box keeps for its note (noteSlot), not the box itself)
	local inTools = false
	for _, it in ipairs(B.toolItems) do if it.frame == b then inTools = true end end
	check(not inTools, skin .. ": not on the toolbar, which is as it was")
	local sp = B.search.points[2]
	-- (the box gives up the broom and its two 4 px gaps, less the 6 px it kept before Filter)
	check(sp and sp[1] == "TOPRIGHT" and sp[4] == (B.toolsEnd or 400) - B.btnFilter:GetWidth() - 6 - (b:GetWidth() + 2) + (B.belowShift or 0) - (B.noteRoom or 0), skin .. ": the search box ends short by the broom and its gaps: " .. tostring(sp and sp[4]))   -- (by design since 2.3.0-beta1: the search row: the box ends earlier by the room it keeps for its note)
	local filterEnd = sp and (sp[4] + (B.noteRoom or 0) + 4 + b:GetWidth() + 4 + B.btnFilter:GetWidth())   -- (by design since 2.3.0-beta1: the search row: the note's room after the box, then the broom and Filter)
	check(filterEnd == (B.toolsEnd or 400) + (B.belowShift or 0), skin .. ": so Filter ends with the toolbar, as in the bags window: " .. tostring(filterEnd) .. " (" .. tostring((B.toolsEnd or 400) + (B.belowShift or 0)) .. ")")
	if skin == "classic" then check(b.squareOn, "classic: on the same square button as the other icons") end
	check(b:IsEnabled() and b:GetAlpha() == 1 and b.offReason == nil, skin .. ": at the bank it can be clicked")
	-- at the bank: the bags first, the bank a moment after
	b:GetScript("OnClick")(b)
	check(table.concat(sorts, ",") == "bags", skin .. ": a click sorts your bags at once")
	check(n.cleanupUntil ~= nil, skin .. ": the windows know a Clean Up is under way (they redraw as it goes)")
	settle(M)
	check(table.concat(sorts, ",") == "bags,bank", skin .. ": and your bank a moment after: " .. table.concat(sorts, ","))
	-- the bags window's broom at the bank: both, too
	local main = n.Window.main
	check(main.btnClean.tip == "Clean Up Bags and Bank", skin .. ": the bags window's broom says it at the bank too")
	for i = #sorts, 1, -1 do sorts[i] = nil end
	main.btnClean:GetScript("OnClick")(main.btnClean); settle(M)
	check(table.concat(sorts, ",") == "bags,bank", skin .. ": the bags window's Clean Up at the bank sorts your bags and your bank: " .. table.concat(sorts, ","))
	for i = #sorts, 1, -1 do sorts[i] = nil end
	main:SetSheet("Bank"); settle(M)
	main.btnClean:GetScript("OnClick")(main.btnClean); settle(M)
	check(table.concat(sorts, ",") == "bags,bank", skin .. ": and from its Bank tab, both (it sorted the bank only)")
	main:SetSheet("All"); settle(M)
	-- in combat: neither, and it says why
	for i = #sorts, 1, -1 do sorts[i] = nil end
	M.inCombat = true; _G.InCombatLockdown = function() return true end
	b:GetScript("OnClick")(b); settle(M)
	_G.InCombatLockdown = function() return false end; M.inCombat = nil
	check(#sorts == 0 and (M.log[#M.log] or ""):find("Clean Up can't run in combat. Try again once combat ends.", 1, true), skin .. ": in combat nothing is sorted, and chat says why")   -- (by design since 2.3.0-beta5, his reply to two players: "Clean Up and sorting, will still wait until the fight ends, and I'll have messages explaining that")   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
	-- leaving the bank before the bank's turn: it isn't sorted
	for i = #sorts, 1, -1 do sorts[i] = nil end
	b:GetScript("OnClick")(b)
	leaveBank(M)
	check(table.concat(sorts, ",") == "bags", skin .. ": the bank closed before its turn: only the bags were sorted")
	-- away from the bank: greyed, saying why; the bags window's broom sorts the bags
	check(not b:IsEnabled() and b:GetAlpha() == 0.45 and b.offReason == "Only at the bank. Away from it, this is a saved view of your bank.", skin .. ": away from the bank the bank window's broom is greyed, saying why")
	for i = #sorts, 1, -1 do sorts[i] = nil end
	n.View.CleanUp(B); settle(M)
	check(#sorts == 0, skin .. ": and even called, it sorts nothing there")
	check(main.btnClean.tip == "Clean Up Bags", skin .. ": the bags window's broom is Clean Up Bags again")
	main.btnClean:GetScript("OnClick")(main.btnClean); settle(M)
	check(table.concat(sorts, ",") == "bags", skin .. ": and sorts your bags, as before")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. What stays as it was
------------------------------------------------------------------------
do
	local n, M = boot("modern", { cleanOnOpen = true })
	local sorts = watchSorts()
	ToggleAllBags(); settle(M)
	check(table.concat(sorts, ",") == "bags", "Clean Up Bags When Opened: the bags, as before")
	ToggleAllBags(); settle(M)
	for i = #sorts, 1, -1 do sorts[i] = nil end
	atBank(M)
	check(#sorts == 0, "it still never runs at the bank (opening there sorts nothing)")
	check(n.Window.main.btnClean ~= nil and n.Window.bank.btnClean == nil, "the bags window keeps its broom in the title row; the bank's is its own")
	-- a client without the game's bank sort: the bags only, no error
	C_Container.SortBankBags = nil
	local B = n.Window.bank
	B.btnCleanBank:GetScript("OnClick")(B.btnCleanBank); settle(M)
	check(table.concat(sorts, ",") == "bags" and (n.errors or 0) == 0, "a client without the game's bank sort: your bags only, and no error")
	-- browsing another character's bags at the bank: the bags window's broom refuses, as before; the bank's sorts yours
	C_Container.SortBankBags = function() sorts[#sorts + 1] = "bank" end
	for i = #sorts, 1, -1 do sorts[i] = nil end
	n.ui.owner = "Someone-Else"
	n.View.CleanUp(n.Window.main); settle(M)
	check(#sorts == 0 and (M.log[#M.log] or ""):find("You can only clean up your own bags.", 1, true), "browsing another character: the bags window's Clean Up refuses, as before")
	B.btnCleanBank:GetScript("OnClick")(B.btnCleanBank); settle(M)
	-- (by design since the beta after 2.6.0-beta6, the self-audit of 2.6: since 2.6 the bank window shows that character's
	-- saved bank, read only, so its broom refuses as the bags window's does and sorts nothing of yours; it used to sort
	-- your own bags and bank from there)
	check(#sorts == 0 and (M.log[#M.log] or ""):find("You can only clean up your own bank.", 1, true), "and the bank window's refuses too, and says why")
	n.ui.owner = nil
	leaveBank(M)
	-- Merge Stacks, as it was: the bank window has its own button and its own setting (bankMerge), apart from the bags'
	atBank(M)
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: there Merge Stacks is the toolbar's icon button,
	-- btnMergeIcon, laid out with the other icons (2.0.0-beta19); 1.12's is a text button hanging from the toolbar)
	local merge = B.btnMergeIcon or B.btnMerge
	local onTools = false
	for _, it in ipairs(B.toolItems or {}) do if it.frame == merge then onTools = true end end
	check(merge and merge:IsShown() and B.tools and (onTools or merge.points[1][2] == B.tools), "the bank window's toolbar has its own Merge Stacks button")
	local bagsWas = n.db.mergeStacks
	merge:GetScript("OnClick")(merge); settle(M)
	check(n.db.bankMerge == true and n.db.mergeStacks == bagsWas, "and its own setting: turned on there, the bags' stays as it was")
	leaveBank(M)
end

------------------------------------------------------------------------
-- 3. The changelog, the version, What's New
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: there the version is 2.0's, and 2.0.0's section
	-- leads the changelog, 1.12.4's right under it; this read the version as 1.12.4 and its section from the top)
	check((function(t) local x, y, z = t:match("\n## Version: (%d+)%.(%d+)%.(%d+)"); x, y, z = tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0; return x > 1 or (x == 1 and (y > 12 or (y == 12 and z >= 4))) end)(toc)
		and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n"), "the TOC is 1.12.4 or later, with its build day (the exact one is pinned in tests/run.lua)")
	local log = slurp("BagSmith/CHANGELOG.md")
	local top = ("\n" .. log):match("\n## 1%.12%.4\n(.-)\n## 1%.12%.3\n") or ""
	local flat = top:gsub("\n  ", " ")
	check(flat == "\nFixed:\n- The bank window has a Clean Up button now, so you can sort your bank and stack its items there. At the bank, Clean Up sorts your bags and your bank together, from either window. Away from the bank, the bags window's Clean Up sorts your bags, as before.\n", "the changelog's 1.12.4 section, word for word: " .. flat)
	check(not top:find("\226\128\148", 1, true), "no em dashes")
	local wn = slurp("BagSmith/Frames/WhatsNew.lua")
	check(not wn:find("1.12.4", 1, true), "What's New is left as it was: no card, no line")
end
