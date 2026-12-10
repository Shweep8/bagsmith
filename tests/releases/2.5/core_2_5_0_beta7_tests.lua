-- ======== 2.5.0-beta7: the readable mark, B's stop, /bs taint ========
-- Shweep (10 Dec): "build w/ those 3 changes", after a tester's report on beta6: after moving an item, opening the
-- character screen from the controller's radial failed, "attempt to compare a secret number value (execution tainted
-- by 'BagSmith')". Baganator (ideas only) leaves the game's item button's readable mark alone with a controller: "This
-- taints the SmartNav, so we skip it". So: no readable mark on the game's item buttons with the Controller UI on
-- (Core/Buttons.lua: Fill, ClearReadable); B cancels a waiting spell through the game's own secure "stop", never
-- SpellStopTargeting from BagSmith's code (Core/Controller.lua: StopButton, TargetingChanged, Back); and /bs taint, the
-- game's own check over its controller, bag, character and player frame state (TaintScan, TaintReport). And the build.

local function boot()
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	M.put(0, 1, { id = 3001, name = "Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 })
	M.put(0, 2, { id = 9001, name = "A Letter", q = 1, count = 1, stack = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 0 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.4.0" }
	local real = C_Container.GetContainerItemInfo
	_G.C_Container.GetContainerItemInfo = function(bag, slot)
		local info = real(bag, slot)
		if info then info.isReadable = (info.itemID == 9001) end   -- (the game says false for the rest)
		return info
	end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function find(V, id) for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == id then return b end end end
local function logged(pad, s) for _, c in ipairs(pad.calls) do if c == s then return true end end return false end
local function lastLog(M) return M.log[#M.log] or "" end

------------------------------------------------------------------------
-- 1. The readable mark: never on the game's item buttons with the Controller UI on
------------------------------------------------------------------------
local n, M, pad = boot()
local C, V, B = n.Controller, n.Window.main, n.Buttons
local letter, cloth = find(V, 9001), find(V, 3001)
check(letter and letter.secure and letter.rec.isReadable == true, "(setup) a readable letter on one of the game's item buttons")
check(rawget(letter, "readable") == nil and rawget(cloth, "readable") == nil, "Controller UI on: no readable mark on the game's item buttons")
-- (2.5.0-beta8, by design) BagSmith's own flag is filled now; the game's hasItem is never written on its buttons
check(letter.filled == true and rawget(letter, "hasItem") == nil, "(the rest of the button's state as before; beta8: its own flag)")
pad.switch(false); C:Disable()
M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED"); settle(M)
letter, cloth = find(V, 9001), find(V, 3001)
-- (2.5.0-beta8, by design) not even with the Controller UI off: never written on the game's item buttons at all
check(rawget(letter, "readable") == nil, "Controller UI off: (beta8) no mark either")
check(rawget(cloth, "readable") == nil, "and an item that isn't readable gets none at all (not even false)")
pad.switch(true); C:Enable()
check(rawget(letter, "readable") == nil, "the Controller UI turned on: the mark is taken off at once")
M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED"); settle(M)
letter = find(V, 9001)
check(rawget(letter, "readable") == nil, "and not written again")

------------------------------------------------------------------------
-- 2. B while a spell waits: the game's own secure stop
------------------------------------------------------------------------
pad.select(V.frame, find(V, 3001))
check(pad.bindings.PAD2 == nil, "no spell waiting: B is the game's own (BagSmith binds nothing to it)")
pad.targeting = true
M.fire("CURRENT_SPELL_CAST_CHANGED")
local stop = _G[C.STOP_BUTTON]
check(pad.bindings.PAD2 and pad.bindings.PAD2.name == C.STOP_BUTTON and stop and stop:GetAttribute("type") == "stop", "a spell waiting: B is bound to a secure button whose action is the game's own stop")
check(pad.back(V.frame) == true and V.frame:IsShown() and not logged(pad, "SpellStopTargeting"), "BagSmith's own B never calls SpellStopTargeting, and leaves the bags open")
pad.targeting = nil
M.fire("CURRENT_SPELL_CAST_CHANGED")
check(pad.bindings.PAD2 == nil, "the spell stopped waiting: B is the game's again")
-- the window loses the controller while a spell waits: let go; back: bound again
pad.targeting = true
M.fire("CURRENT_SPELL_CAST_CHANGED")
check(pad.bindings.PAD2 and pad.bindings.PAD2.name == C.STOP_BUTTON, "(a spell waiting again: bound)")
C:UnbindKeys(V)
check(pad.bindings.PAD2 == nil, "the bags lose the controller: B let go")
M.fire("CURRENT_SPELL_CAST_CHANGED")
check(pad.bindings.PAD2 == nil, "and not bound while they don't have it")
C:BindKeys(V)
check(pad.bindings.PAD2 and pad.bindings.PAD2.name == C.STOP_BUTTON, "the bags have it again, the spell still waiting: bound again")
pad.fight(true)
check(pad.bindings.PAD2 == nil, "a fight: let go before the lock")
pad.fight(false); settle(M)
pad.targeting = nil

------------------------------------------------------------------------
-- 3. /bs taint
------------------------------------------------------------------------
local marks = setmetatable({}, { __mode = "k" })
local function mark(t, k, owner) marks[t] = marks[t] or {}; marks[t][k] = owner end
_G.issecurevariable = function(t, k)
	if type(t) == "string" then t, k = _G, t end
	local owner = marks[t] and marks[t][k]
	if owner then return false, owner end
	return true
end
local SN = _G.SmartNavigation
C:TaintReport()
check(lastLog(M):find(C.TAINT_CLEAN, 1, true), "nothing marked: it says so")
SN.currentButtonMark = true
mark(SN, "currentButtonMark", "BagSmith")
local chosen = find(V, 3001)
pad.select(V.frame, chosen)
chosen.readable = true
mark(chosen, "readable", "BagSmith")
mark(chosen, "rec", "BagSmith")   -- BagSmith's own field on its own button: not the game's, not listed
_G.SomeGameGlobal = 1
mark(_G, "SomeGameGlobal", "BagSmith")
_G.AnotherAddonGlobal = 1
mark(_G, "AnotherAddonGlobal", "OtherAddon")
_G.BagSmithSomething = 1
mark(_G, "BagSmithSomething", "BagSmith")
local found = C:TaintScan()
local joined = table.concat(found, " | ")
check(joined:find("SmartNavigation.currentButtonMark (BagSmith)", 1, true) ~= nil, "a mark on the game's navigation: named, with who made it (" .. joined .. ")")
check(joined:find("the chosen button.readable (BagSmith)", 1, true) ~= nil and not joined:find("chosen button.rec", 1, true), "the chosen button: only the game's own fields")
check(joined:find("_G.SomeGameGlobal (BagSmith)", 1, true) ~= nil and not joined:find("AnotherAddonGlobal", 1, true) and not joined:find("BagSmithSomething", 1, true), "globals: BagSmith's marks on others' names only")
local before = #M.log
SlashCmdList.BAGSMITH("taint")
check(#M.log > before + 1 and M.log[before + 1]:find("Marked by an add-on", 1, true), "/bs taint: a heading, then a line each")
for i = 1, 40 do local k = "Mark" .. i; SN[k] = i; mark(SN, k, "BagSmith") end
check(#C:TaintScan() == C.TAINT_MAX, "never more than " .. C.TAINT_MAX .. " lines")
_G.issecurevariable = nil
C:TaintReport()
check(lastLog(M):find("can't check that", 1, true), "a client without the check: it says so")
chosen.readable = nil

------------------------------------------------------------------------
-- 4. The build
------------------------------------------------------------------------
local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.5.0-beta7" or ver:find("^2%.5%.0%-beta[8-9]") or ver:find("^2%.5%.0%-beta%d%d") or ver:find("^2%.5%.%d+$") or ver:find("^2%.[6-9]"), "the TOC's version is 2.5.0-beta7 (or later): " .. ver)
local ctl = slurp("BagSmith/Core/Controller.lua")
local calls = 0
for line in ctl:gmatch("[^\n]+") do
	local code = line:gsub("%-%-.*$", "")
	if code:find("SpellStopTargeting%s*%(") then calls = calls + 1 end
end
check(calls == 0, "BagSmith's controller code never calls SpellStopTargeting itself (" .. calls .. ")")
local buttons = slurp("BagSmith/Core/Buttons.lua")
check(not buttons:find("b.readable = rec, true, rec.isReadable", 1, true) and not buttons:find("SetReadable", 1, true), "the readable mark only through the controller's rule")
local said = {}
for _, path in ipairs({ "BagSmith/Core/Controller.lua", "BagSmith/Core/Buttons.lua", "BagSmith/Core/Slash.lua" }) do
	for s in slurp(path):gmatch('"([^"\n]*)"') do said[#said + 1] = s end
end
local bad
for _, s in ipairs(said) do if s:find("\226\128\148") or s:find("\226\128\147") then bad = s end end
check(not bad, "no em or en dashes in their strings (" .. tostring(bad) .. ")")
