-- ======== 2.7.0-beta2: the game's loot window stays in front of BagSmith's windows ========
-- Shweep: "can we make sure the loot window is always on top of Bagsmith so if its placement happens to be in the same
-- rough area of screen as bagsmtih it will show up in plain view (if auto loot is off)", then "Yes add now".
-- Read in the game's own UI code: its loot window is on the HIGH layer and comes to the front when clicked, as
-- BagSmith's bags, bank and Currency Drawer do; the game raises it itself only when it opens at the pointer. So while
-- loot is open BagSmith brings the loot window forward again whenever one of its own windows has come in front.
--   1. Loot opens behind the bags: brought forward.
--   2. The bags clicked while loot is open: brought forward again; a look every tenth of a second, no more.
--   3. Only BagSmith's own windows on that layer, showing, count. Loot closed: nothing more.
--   4. What it never does: nothing written on the game's frame, one kind of call, no raising again and again.
--   5. Combat, a client without the window, a gamepad; and the build.

local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local pad = o.pad and dofile("tests/controller.lua")(M, { on = true }) or dofile("tests/controller.lua")(M, { uninstall = true })
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9", quickOffered = true }
	-- The game's loot window: on the HIGH layer, hidden until loot opens. Its Raise is the game's: above everything else
	-- on its layer (here, above every BagSmith window showing there). Every call made on it is counted.
	M.loot = { raises = 0, calls = {} }
	if o.loot ~= false then
		local L = CreateFrame("Frame", "LootFrame", UIParent)
		L:SetFrameStrata("HIGH"); L:SetFrameLevel(5); L:Hide()
		_G.LootFrame = L
	else
		_G.LootFrame = nil
	end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	if _G.LootFrame then
		local L = _G.LootFrame
		L.Raise = function(self)
			M.loot.raises = M.loot.raises + 1
			if M.loot.stuck then return end   -- (a client whose loot window can't be brought forward)
			local top = self:GetFrameLevel()
			for _, f in ipairs(n.LootFront:Windows()) do
				if f:IsShown() and f:GetFrameStrata() == self:GetFrameStrata() then top = math.max(top, f:GetFrameLevel()) end
			end
			self:SetFrameLevel(top + 1)
		end
	end
	n.Window:Show(); settle()
	return n, M, n.Window.main, settle, pad
end
-- loot opens: the game shows its window on the event, as its own code does
local function openLoot(M, settle) LootFrame:Show(); M.fire("LOOT_OPENED", false, false); settle() end
local function closeLoot(M, settle) M.fire("LOOT_CLOSED"); LootFrame:Hide(); settle() end
-- a tenth of a second passes
local function tick(n, seconds)
	local t = n.LootFront.ticker
	local s = t and t:GetScript("OnUpdate")
	if s then s(t, seconds or 0.1) end
end

------------------------------------------------------------------------
-- 1. Loot opens behind the bags
------------------------------------------------------------------------
do
	local n, M, V, settle = boot()
	local LF = n.LootFront
	check(type(LF) == "table" and LootFrame:GetFrameStrata() == "HIGH" and V.frame:GetFrameStrata() == "HIGH", "(setup) the loot window and BagSmith's bags are on the same layer")
	V.frame:SetFrameLevel(20)   -- (clicked last: in front of everything on the layer)
	check(LF:Check() == false and M.loot.raises == 0, "no loot open: nothing to do")
	openLoot(M, settle)
	check(M.loot.raises == 1 and LootFrame:GetFrameLevel() > V.frame:GetFrameLevel(), "loot opens behind the bags: it is brought in front (" .. LootFrame:GetFrameLevel() .. " over " .. V.frame:GetFrameLevel() .. ")")
	check(LF.watching == true, "and BagSmith keeps looking while loot is open")
	tick(n); tick(n); tick(n)
	check(M.loot.raises == 1, "nothing in front of it any more: it is left alone")
	closeLoot(M, settle)
end
do
	-- loot opens already in front: untouched
	local n, M, V, settle = boot()
	V.frame:SetFrameLevel(3)
	openLoot(M, settle)
	tick(n)
	check(M.loot.raises == 0 and LootFrame:GetFrameLevel() == 5, "loot opens already in front of the bags: untouched")
	closeLoot(M, settle)
end

------------------------------------------------------------------------
-- 2. The bags clicked while loot is open
------------------------------------------------------------------------
do
	local n, M, V, settle = boot()
	local LF = n.LootFront
	V.frame:SetFrameLevel(3)
	openLoot(M, settle)
	V.frame:SetFrameLevel(LootFrame:GetFrameLevel() + 4)   -- (a click in the bags: the game brings them forward)
	tick(n, 0.04)
	check(M.loot.raises == 0, "a look is taken every tenth of a second, not every frame")
	tick(n, 0.07)
	check(M.loot.raises == 1 and LootFrame:GetFrameLevel() > V.frame:GetFrameLevel(), "the bags clicked while loot is open: the loot window is brought forward again")
	V.frame:SetFrameLevel(LootFrame:GetFrameLevel())   -- (the same level: which is in front is anyone's guess)
	tick(n)
	check(M.loot.raises == 2 and LootFrame:GetFrameLevel() > V.frame:GetFrameLevel(), "level with the bags counts as behind: forward")
	for _ = 1, 5 do V.frame:SetFrameLevel(LootFrame:GetFrameLevel() + 1); tick(n) end
	check(M.loot.raises == 7, "and each time the bags come forward again")
	closeLoot(M, settle)
end

------------------------------------------------------------------------
-- 3. Which windows count; and loot closed
------------------------------------------------------------------------
do
	local n, M, V, settle = boot()
	local LF = n.LootFront
	local bank = n.Window.bank and n.Window.bank.frame
	local drawer = n.Drawer and n.Drawer.frame
	V.frame:SetFrameLevel(3)
	openLoot(M, settle)
	local wins = LF:Windows()
	local function has(f) for _, x in ipairs(wins) do if x == f then return true end end return false end
	check(has(V.frame) and bank ~= nil and has(bank), "the bags and the bank are among the windows watched")
	-- the bank in front
	bank:Show(); bank:SetFrameStrata("HIGH"); bank:SetFrameLevel(LootFrame:GetFrameLevel() + 2)
	tick(n)
	check(M.loot.raises == 1 and LootFrame:GetFrameLevel() > bank:GetFrameLevel(), "the bank in front of it: forward")
	-- a window that isn't showing doesn't count
	bank:Hide(); bank:SetFrameLevel(LootFrame:GetFrameLevel() + 9)
	tick(n)
	check(M.loot.raises == 1, "a window that isn't showing doesn't count")
	-- nor one on another layer
	bank:Show(); bank:SetFrameStrata("DIALOG")
	tick(n)
	check(M.loot.raises == 1, "nor one on another layer (it is over the loot window whatever BagSmith does)")
	bank:SetFrameStrata("HIGH"); bank:Hide()
	if drawer then
		drawer:Show(); drawer:SetFrameLevel(LootFrame:GetFrameLevel() + 2)
		tick(n)
		check(has(drawer) and M.loot.raises == 2, "the Currency Drawer in front of it: forward")
		drawer:Hide()
	end
	-- the game's window hidden while loot is still open (auto loot): nothing
	local at = M.loot.raises
	LootFrame:Hide()
	V.frame:SetFrameLevel(LootFrame:GetFrameLevel() + 2)
	tick(n)
	check(M.loot.raises == at, "the loot window not on the screen (auto loot): nothing")
	-- (by design since 2.7.0-beta6: loot still open with the game's own loot window nowhere to be seen is taken for
	-- loot in another addon's window, and BagSmith's windows step back a layer until loot closes; core_2_7_0_beta6_tests)
	check(V.frame:GetFrameStrata() == "MEDIUM", "(loot still open and no loot window of the game's to be seen: the bags have stepped back a layer)")
	LootFrame:Show()
	tick(n)
	check(M.loot.raises == at and LootFrame:GetFrameStrata() == "HIGH", "(shown again: in front already, a layer above the bags, with nothing to raise)")
	-- loot closed
	closeLoot(M, settle)
	check(LF.watching == false and LF.ticker:GetScript("OnUpdate") == nil, "loot closed: BagSmith stops looking")
	check(V.frame:GetFrameStrata() == "HIGH", "(and the bags are back on their own layer)")
	V.frame:SetFrameLevel(LootFrame:GetFrameLevel() + 5)
	check(LF:Check() == false and M.loot.raises == at, "and the bags coming forward afterwards moves nothing")
	-- and again at the next loot
	openLoot(M, settle)
	check(M.loot.raises == at + 1 and LF.watching == true, "the next loot: watched again")
	closeLoot(M, settle)
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. What it never does
------------------------------------------------------------------------
do
	local n, M, V, settle = boot()
	local LF = n.LootFront
	-- every key on the game's frame before and after: nothing of BagSmith's is written on it
	local function keys() local t = {}; for k in pairs(LootFrame) do t[#t + 1] = tostring(k) end table.sort(t); return table.concat(t, ",") end
	V.frame:SetFrameLevel(3)
	LootFrame:Show(); LootFrame:SetFrameLevel(5)
	local scripts = { LootFrame:GetScript("OnShow"), LootFrame:GetScript("OnHide"), LootFrame:GetScript("OnUpdate") }
	local before, strata, shown = keys(), LootFrame:GetFrameStrata(), LootFrame:IsShown()
	M.fire("LOOT_OPENED", false, false); settle()
	V.frame:SetFrameLevel(LootFrame:GetFrameLevel() + 2); tick(n)
	V.frame:SetFrameLevel(LootFrame:GetFrameLevel() + 2); tick(n)
	check(M.loot.raises == 2, "(setup) brought forward twice")
	check(keys() == before, "nothing is written on the game's loot window")
	check(LootFrame:GetFrameStrata() == strata and LootFrame:IsShown() == shown, "its layer and whether it shows are left to the game")
	check(LootFrame:GetScript("OnShow") == scripts[1] and LootFrame:GetScript("OnHide") == scripts[2] and LootFrame:GetScript("OnUpdate") == scripts[3], "none of its scripts is set or hooked")
	closeLoot(M, settle)
	-- a client whose loot window can't be brought forward: tried once, not again and again
	M.loot.stuck = true
	M.loot.raises = 0
	LootFrame:SetFrameLevel(5); V.frame:SetFrameLevel(9)
	openLoot(M, settle)
	for _ = 1, 20 do tick(n) end
	check(M.loot.raises == 1, "a raise that changes nothing isn't repeated twenty times over (" .. M.loot.raises .. ")")
	V.frame:SetFrameLevel(12)
	for _ = 1, 5 do tick(n) end
	check(M.loot.raises == 2, "until the bags move again: one more try")
	closeLoot(M, settle)
	M.loot.stuck = nil
	-- in the code: the only things asked of the game's frame
	local src = readAll("BagSmith/Frames/Window.lua")
	local sec = src:sub((src:find("-- The game's loot window stays in front of BagSmith's windows (2.7.0-beta2)", 1, true)))
	-- (by design since 2.7.0-beta5: another addon's loot window has a part of its own after this one, with its own set;
	-- what is asked of the game's frame is this part, up to that one's heading)
	local nextPart = sec:find("-- Any other loot window, in front of BagSmith's windows too (2.7.0-beta6; beta5's way is gone)", 1, true)   -- (by design since 2.7.0-beta6: that part's heading)
	check(nextPart ~= nil, "(setup) the game's part ends where the part for any other loot window begins")
	if nextPart then sec = sec:sub(1, nextPart - 1) end
	local code = sec:gsub("%-%-[^\n]*", "")
	local asked = {}
	for name in code:gmatch("loot[%.:]([%a_]+)") do asked[name] = true end
	for name in code:gmatch("[^%w_]f%.([%a_]+)%) ~= \"function\"") do asked[name] = true end
	local list = {}
	for k in pairs(asked) do list[#list + 1] = k end
	table.sort(list)
	check(table.concat(list, " ") == "GetFrameLevel GetFrameStrata IsProtected IsShown Raise", "all it asks of the game's frame: whether it shows, its layer and level, whether it is protected, and Raise (" .. table.concat(list, " ") .. ")")
	check(not code:find("hooksecurefunc", 1, true) and not code:find("HookScript", 1, true) and not code:find("LootFrame%s*[%.:]") and not code:find("SetFrameStrata", 1, true) and not code:find("SetFrameLevel", 1, true),
		"no hook, no script, no layer or level of BagSmith's choosing")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Combat, a client without the window, a gamepad; and the build
------------------------------------------------------------------------
do
	local n, M, V, settle = boot()
	V.frame:SetFrameLevel(3)
	openLoot(M, settle)
	M.combat = true
	V.frame:SetFrameLevel(LootFrame:GetFrameLevel() + 2); tick(n)
	check(M.loot.raises == 1, "in combat: the game's loot window is not a protected frame, so it is brought forward as ever")
	LootFrame.protected = true
	V.frame:SetFrameLevel(LootFrame:GetFrameLevel() + 2); tick(n)
	check(M.loot.raises == 1, "were it a protected frame, it would be left alone in combat")
	M.combat = false
	tick(n)
	check(M.loot.raises == 2, "and brought forward once combat is over")
	LootFrame.protected = nil
	closeLoot(M, settle)
	check((n.errors or 0) == 0, "no errors")
end
do
	local n, M, V, settle = boot({ loot = false })
	M.fire("LOOT_OPENED", false, false); settle()
	tick(n)
	check(n.LootFront:Check() == false and n.LootFront:Frame() == nil, "a client with no loot window of that name: nothing happens")
	M.fire("LOOT_CLOSED"); settle()
	check((n.errors or 0) == 0, "and no errors")
end
do
	local n, M, V, settle = boot({ pad = true })
	V.frame:SetFrameLevel(9)
	openLoot(M, settle)
	check(M.loot.raises == 1 and LootFrame:GetFrameLevel() > V.frame:GetFrameLevel(), "with a gamepad: the same")
	closeLoot(M, settle)
	check((n.errors or 0) == 0, "no errors")
end
do
	local log = readAll("BagSmith/CHANGELOG.md")
	local sec = log:sub((log:sub(1, 9) == "## 2.7.0\n" and 1) or ((log:find("\n## 2.7.0\n", 1, true) or 0) + 1), (log:find("\n## 2.6.0\n", 1, true)))   -- (by design since 2.7.1-beta2: 2.7.0's own section, from its heading; a patch's section now sits above it with headings and words of its own)
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("\nChanged:\n- The loot window now stays in front of your bags, whether it is the game's own or another addon's. If the two share a spot on your screen, your loot is always in plain view.\n", 1, true) ~= nil,
		"the changelog, under Changed: the loot window stays in front of your bags")   -- (by design since 2.7.0-beta6: reworded for any loot window, the game's own or another addon's)
	check(flat:find("\nNew:\n- With a gamepad, put anything you can use", 1, true) ~= nil and flat:find("\nNew:\n", 1, true) < flat:find("\nChanged:\n", 1, true), "after New, which is as it was")
	for line in sec:gmatch("[^\n]+") do if #line > 116 then check(false, "a changelog line too long: " .. line) end end
	check(not sec:find("\226\128\148", 1, true) and not sec:find("add%-on") and not sec:find("in a fight", 1, true), "in the words players know")
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.7%.0%-beta[2-9]") or toc:find("\n## Version: 2%.7%.0%-beta%d%d") or toc:find("\n## Version: 2%.7%.%d+\n") or toc:find("\n## Version: 2%.7%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[8-9]") or toc:find("## Version: [3-9]%."), "the version: 2.7.0-beta2 or later")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
end
