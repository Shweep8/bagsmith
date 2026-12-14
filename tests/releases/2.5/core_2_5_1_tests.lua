-- ======== 2.5.1 (Shweep, 14 Dec US Eastern: "build 2.5.1 with just this fix - prod hotfix") ========
-- Players' reports on 2.5.0, "bags autoclosing on them", and Shweep's /bs debug in game with a gamepad: each time the
-- bags opened, "CloseAllBags acted; window open -> closed (called from: CloseAllBags < ...ContainerFrame.lua:588)".
-- Line 588 is where the game's ContainerFrame_OnEvent starts; its CURRENT_SPELL_CAST_CHANGED branch calls
-- CloseAllBags(self) whenever a cast starts, stops or changes and no spell waits for an item (the combined bags frame
-- listens for it in gamepad mode only). By the game's own rule, CloseAllBags(frame) closes nothing unless that frame
-- opened the bags (FRAME_THAT_OPENED_BAGS); BagSmith closed on any frame's call. Now a close from one of the game's own
-- bag frames acts only if that frame's OpenAllBags(self) opened BagSmith (a spell waiting for an item to target).
-- Core/Hooks.lua: hook("OpenAllBags") notes the frame that opened BagSmith; hook("CloseAllBags") passes over a close
-- from another of the game's bag frames. Every other close (Escape, the bag key, a vendor, the mailbox, the bank) as
-- before.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function frame(name) return { GetName = function() return name end } end
local COMBINED, BAG1, VENDOR = frame("ContainerFrameCombinedBags"), frame("ContainerFrame1"), frame("MerchantFrame")

local function boot(opt)
	opt = opt or {}
	package.loaded.mock = nil
	local M = require("mock")
	-- separate bags: the game's OpenAllBags opens them through its own toggle, which BagSmith hears first
	if opt.separate then _G.OpenAllBags = function() ToggleBackpack() end end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type", closeOnLeave = opt.leave } }, whatsNewSeen = "2.5.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	return n, M
end
local function said(M, from) local t = {}; for i = from, #M.log do t[#t + 1] = tostring(M.log[i]) end return table.concat(t, " // ") end

------------------------------------------------------------------------
-- 1. Casting with your bags open: they stay open
------------------------------------------------------------------------
do
	local n, M = boot()
	ToggleAllBags(); M.runTimers()
	check(n.Window:IsShown(), "(setup) the bag key opened the bags")
	-- the game's combined bags, in gamepad mode, on CURRENT_SPELL_CAST_CHANGED with no spell waiting for an item
	CloseAllBags(COMBINED); M.runTimers()
	check(n.Window:IsShown(), "a cast starts: the game's own bags ask to close all bags, but they didn't open them: still open")
	CloseAllBags(COMBINED); CloseAllBags(BAG1); M.runTimers()
	check(n.Window:IsShown(), "more casts, and a separate bag frame's call: still open")
	-- every other close as before
	CloseAllBags(); M.runTimers()
	check(not n.Window:IsShown(), "Escape or the game menu (no frame named): closed")
	ToggleAllBags(); M.runTimers()
	CloseAllBags(VENDOR); M.runTimers()
	check(not n.Window:IsShown(), "a vendor closing, When I Leave on Always Close: closed, as before")
	-- the debug line says why
	n.db.debug = true
	ToggleAllBags(); M.runTimers()
	local at = #M.log + 1
	CloseAllBags(COMBINED); M.runTimers()
	check(n.Window:IsShown() and said(M, at):find("the game's own bags (ContainerFrameCombinedBags) didn't open them", 1, true), "/bs debug says why it stayed open (" .. said(M, at) .. ")")
	n.db.debug = false
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 2. A spell waiting for an item: the bags open for it and close after, as the game's own do
------------------------------------------------------------------------
do
	local n, M = boot()
	check(not n.Window:IsShown(), "(setup) the bags shut")
	OpenAllBags(COMBINED); M.runTimers()
	check(n.Window:IsShown(), "a spell waits for an item (a poison, a sharpening stone): the bags open for it")
	CloseAllBags(BAG1); M.runTimers()
	check(n.Window:IsShown(), "another of the game's bag frames can't close them")
	CloseAllBags(COMBINED); M.runTimers()
	check(not n.Window:IsShown(), "the item picked: the frame that opened them closes them")
	-- open already when the spell waits: they stay open after
	ToggleAllBags(); M.runTimers()
	OpenAllBags(COMBINED); M.runTimers()
	CloseAllBags(COMBINED); M.runTimers()
	check(n.Window:IsShown(), "open already when the spell waited: still open after")
	-- the frame that opened them is forgotten once they close
	CloseAllBags(); M.runTimers()
	ToggleAllBags(); M.runTimers()
	CloseAllBags(COMBINED); M.runTimers()
	check(n.Window:IsShown(), "after closing and opening with the bag key: the game's bags can't close them again")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

-- separate bags: the game's own toggle inside its OpenAllBags opens BagSmith first; still the frame that opened them
do
	local n, M = boot({ separate = true })
	OpenAllBags(COMBINED); M.runTimers()
	check(n.Window:IsShown(), "separate bags: a spell waiting for an item opens the bags (through the game's toggle)")
	CloseAllBags(COMBINED); M.runTimers()
	check(not n.Window:IsShown(), "separate bags: the item picked, they close")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. When I Leave keeps its say over what the game's bags opened
------------------------------------------------------------------------
do
	local n, M = boot({ leave = "never" })
	OpenAllBags(COMBINED); M.runTimers()
	CloseAllBags(COMBINED); M.runTimers()
	check(n.Window:IsShown(), "When I Leave on Never Close: left open, as in 2.5.0")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. The release
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	check(ver == "2.5.1" or ver:find("^2%.5%.[2-9]") or ver:find("^2%.[6-9]") or ver:find("^[3-9]%."), "the version: 2.5.1 or later (" .. ver .. ")")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.5%.1\n(.-)\n## 2%.5%.0\n")
	check(sec and sec:find("gamepad", 1, true) and sec:find("close", 1, true), "the changelog's 2.5.1 section tells of the gamepad fix")
	local long = 0
	for line in ((sec or "") .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = long + 1 end end
	check(sec and long == 0 and not sec:find("\226\128\148", 1, true), "no line longer than 116, no dashes")
end
