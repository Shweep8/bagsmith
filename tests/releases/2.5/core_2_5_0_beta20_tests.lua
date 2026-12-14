-- ======== 2.5.0-beta20: a fresh install on a smaller screen, Move & Size from Quick Setup, the Sections switch ========
-- Shweep (12 Dec), first play on a handheld, with a screenshot: "On fresh load the default setup and bag window are hard
-- to see each other as they overlap and bag window is kinda wide could they be more separated left and right? And bag
-- window less wide?"; "move and size ... hard to figure out how to leave out and get back into quick setup"; and the
-- toolbar's Sections switch reading "CombineBy SectionBy Bag". Then: "yes build beta20 with all three".
-- Core/Settings.lua: fixW 540 for new players. Frames/QuickSetup.lua: QS:Beside's left edge and the bags' nudge
-- (QS.BagsUntouched, QS.BagsBack, View's asideX), QS:Here, QS:PlaceNow's round trip, QS.FirstStop. Core/Controller.lua:
-- Move & Size clears the nudge; Done's word from Quick Setup (C.MS_BACK_SETUP). Frames/View.lua: View:FitSegments;
-- Frames/Classic.lua: Classic.LayoutSegments from the fitted widths.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function has(list, t) for _, x in ipairs(list) do if x == t then return true end end return false end

------------------------------------------------------------------------
-- 1. New players start 540 wide; a saved width stays
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB, _G.BagSmithDB = nil, nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers()
	check(n.db.fixW == 540 and n.db.fixH == 560 and n.db.sizeMode == "fixed", "a fresh install: the bags start 540 wide (" .. tostring(n.db.fixW) .. ")")
	check(n.DEFAULTS.fixW == 540, "the default is 540 (a new profile, Reset)")
	package.loaded.mock = nil
	local M2 = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { sizeMode = "fixed", fixW = 620, fixH = 560 } }, whatsNewSeen = "2.4.0", quickOffered = true }
	local n2 = M2.loadAddon("BagSmith")
	M2.fire("ADDON_LOADED", "BagSmith"); M2.fire("PLAYER_ENTERING_WORLD"); M2.runTimers()
	check(n2.db.fixW == 620, "a saved width stays as it is (every profile saves all its settings)")
end

------------------------------------------------------------------------
-- 2. Quick Setup and the bags on a smaller screen
------------------------------------------------------------------------
local function bootLaid(screenW, profile)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.install(M)
	if screenW then G.screen(screenW, 768) end
	M.sizes[0] = 16
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, G
end
local function settleM(M) for _ = 1, 4 do M.runTimers() end end
do
	-- the handheld's screen: about 1,365 across at its UI scale
	local n, M = bootLaid(1365)
	local QS, P = n.QuickSetup, n.SettingsPanel
	local V = n.Window.main
	QS:Open(false); settleM(M)
	local f, b = P.frame, V.frame
	check(f:IsShown() and b:IsShown(), "(setup) Quick Setup open, the bags beside it")
	check(math.abs(f:GetLeft() - 8) < 1, "no room left of the bags: Quick Setup at the screen's left edge (" .. math.floor(f:GetLeft()) .. ")")
	-- Quick Setup is 820 wide (its Your Setup column): 8 + 820 + 12 + 540 + 8 is more than 1,365, so the bags go as far
	-- right as the screen allows and the rest (23) still overlaps, against all of it before
	check(math.abs(b:GetRight() - (1365 - 8)) < 1, "the bags as far right as the screen allows (" .. math.floor(b:GetRight()) .. ")")
	local over = f:GetRight() + 12 - b:GetLeft()
	check(over <= 24, "what's left over: at most the screen's shortfall (" .. math.floor(over) .. ")")
	check(V.asideX and V.asideX > 0, "the bags nudged right for this showing (" .. tostring(V.asideX) .. ")")
	local d = n.DEFAULTS.point
	check(n.db.point[1] == d[1] and n.db.point[4] == d[4] and n.db.point[5] == d[5], "nothing saved: their place is as it was")
	P:Hide(); settleM(M)
	check(V.asideX == nil and math.abs(b:GetRight() - (1365 - 80)) < 1, "Quick Setup closes: the bags back in their own place")
	-- bags the player placed: left where they are
	n:Set("point", { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -30, 200 }); settleM(M)
	QS:Open(false); settleM(M)
	check(V.asideX == nil and math.abs(b:GetRight() - (1365 - 30)) < 1, "bags the player placed: never nudged")
	check(math.abs(f:GetLeft() - 8) < 1, "Quick Setup at the left edge all the same")
	P:Hide(); settleM(M)
	check((n.errors or 0) == 0, "smaller screen: no errors")
end
do
	-- a wider screen: Quick Setup left of the bags, as before
	local n, M = bootLaid(1920)
	local QS, P, V = n.QuickSetup, n.SettingsPanel, n.Window.main
	QS:Open(false); settleM(M)
	check(P.frame:GetRight() <= V.frame:GetLeft() - 12 + 0.5 and P.frame:GetLeft() > 8 + 1 and V.asideX == nil, "a wider screen: Quick Setup just left of the bags, the bags where they are")
	P:Hide(); settleM(M)
end

------------------------------------------------------------------------
-- 3. Move & Size from Quick Setup: a round trip
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.install(M)
	M.faithfulEditBox = true
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.4.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local C, V, P, QS = n.Controller, n.Window.main, n.SettingsPanel, n.QuickSetup
	local function settle() settleM(M) end
	local function tap(key) pad.press(key); pad.release(key) end
	local function goButton()
		for _, w in ipairs(P.pools.btn or {}) do if w:IsShown() and w.label:GetText() == "Move & Size Now" then return w end end
	end
	local function moveWords() local h = V.ctlMove; return (h and h.ctlStrip) and pad.prompts(h.ctlStrip) or {} end
	QS:Open(false); settle()
	local at
	for i, st in ipairs(QS.STEPS) do if st.key == "place" then at = i end end
	QS:Go(at - 1); settle(); QS:Next(); settle()
	check(QS.step == at and QS.picked[at - 1], "(setup) on Place Your Bags, the step before gone through with Next")
	local go = goButton()
	check(go ~= nil, "(setup) Move & Size Now")
	go.onClick(go); settle()
	check(C:MovingSizing(V) and not P.frame:IsShown() and not QS:IsOpen(), "Move & Size Now: Quick Setup steps aside, nothing over your bags")
	check(has(moveWords(), "PAD1 Back to Quick Setup"), "Done says Back to Quick Setup (" .. table.concat(moveWords(), ", ") .. ")")
	C:MoveSizeMove(-300, 0)
	tap("PAD1"); settle()
	check(not C:MovingSizing() and P.frame:IsShown() and QS:IsOpen() and QS.step == at, "Done: Quick Setup back, on Place Your Bags")
	check(QS.picked[at - 1], "the steps gone through still marked")
	check(pad.focused == P.frame and pad.current == QS.buttons.next, "the controller on Next")
	check(n.db.point[4] ~= n.DEFAULTS.point[4], "and the bags stay where you put them")
	-- Back: the same way back, the bags as they were
	local before = n.db.point[4]
	go = goButton(); go.onClick(go); settle()
	C:MoveSizeMove(-200, 0)
	tap("PAD2"); settle()
	check(not C:MovingSizing() and QS:IsOpen() and QS.step == at and n.db.point[4] == before, "Back: Quick Setup back on the step, the bags as they were")
	-- a fight while placing: back once it's over
	local fighting = false
	_G.UnitAffectingCombat = function() return fighting end
	go = goButton(); go.onClick(go); settle()
	fighting = true
	pad.fight(true); settle()
	check(not C:MovingSizing() and not P.frame:IsShown(), "a fight: Move & Size ends, Quick Setup not opened in it")
	fighting = false
	pad.fight(false); settle()
	check(QS:IsOpen() and QS.step == at and P.frame:IsShown(), "the fight over: Quick Setup back on the step")
	_G.UnitAffectingCombat = nil
	-- Lock Windows on: the question first, Quick Setup stays where it is
	n:Set("lockWindows", true); settle()
	local hides, realHide = 0, P.frame.Hide
	P.frame.Hide = function(self, ...) hides = hides + 1; return realHide(self, ...) end
	go = goButton(); go.onClick(go); settle()
	P.frame.Hide = realHide
	check(not C:MovingSizing() and P.frame:IsShown() and QS:IsOpen(), "Lock Windows on: the question comes first, Quick Setup stays")
	check(hides == 0, "Lock Windows on: Quick Setup never stepped aside, not even for a moment (" .. hides .. ")")
	if n.ConfirmFrame and n.ConfirmFrame.Hide then n.ConfirmFrame:Hide() end
	n:Set("lockWindows", false); settle()
	-- Move & Size from anywhere else: Done says Done
	P:Hide(); settle()
	C:MoveSizeStart(V); settle()
	check(has(moveWords(), "PAD1 Done"), "Move & Size from the bags' own menu: Done says Done")
	tap("PAD1"); settle()
	-- the smaller screen, the bags nudged aside for Quick Setup, then Move & Size from the bags' own menu with Quick Setup
	-- still open: placed for real, the nudge ends first (else it would count twice once saved)
	G.screen(1365, 768)
	n:Set("point", { n.DEFAULTS.point[1], n.DEFAULTS.point[2], n.DEFAULTS.point[3], n.DEFAULTS.point[4], n.DEFAULTS.point[5] }); settle()
	QS:Open(false); settle()
	check(V.asideX and V.asideX > 0, "(setup) the smaller screen: the bags nudged aside for Quick Setup")
	C:MoveSizeStart(V); settle()
	check(C:MovingSizing(V) and V.asideX == nil and math.abs(V.frame:GetRight() - (1365 - 80)) < 1, "Move & Size from the bags' own menu: the nudge ends, the bags in their own place (" .. math.floor(V.frame:GetRight()) .. ")")
	tap("PAD1"); settle()
	P:Hide(); settle()
	check((n.errors or 0) == 0, "Move & Size: no errors")
end

------------------------------------------------------------------------
-- 4. The Sections switch: each button as wide as its words need
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0] = 16
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type", sizeMode = "fixed", fixW = 900 } }, whatsNewSeen = "2.4.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); settleM(M)
	local V = n.Window.main
	local btns = V.grpSegBtns
	local PAD = n.View.SEG_PAD
	local function roomy()
		for _, b in ipairs(btns) do
			if b:GetWidth() + 0.5 < b.label:GetStringWidth() + PAD * 2 then return false, b.label:GetText() end
		end
		return true
	end
	local function boxOf() for _, box in ipairs(V.segBoxes) do if box.btns == btns then return box end end end
	local function item(box) for _, it in ipairs(V.toolItems) do if it.frame == box then return it end end end
	check(btns and #btns == 3, "(setup) Combined, By Section, By Bag")
	check(roomy(), "Modern: every button holds its words with room each side")
	check(btns[1]:GetWidth() == 60 and btns[3]:GetWidth() == 54, "never narrower than before (Combined 60, By Bag 54)")
	local function widths() local t = {}; for i, b in ipairs(btns) do t[i] = b:GetWidth() end; return t end
	-- larger words (a bigger font, a client's larger text): measured again
	local grow = 1.5
	for _, b in ipairs(btns) do
		local real = b.label.GetStringWidth
		b.label.GetStringWidth = function(s) return real(s) * grow end
	end
	n:Fire("FONTS_CHANGED"); settleM(M)
	local ok, which = roomy()
	check(ok, "larger words: the buttons grow to hold them (" .. tostring(which) .. ")")
	local w = widths()
	local box = boxOf()
	check(math.abs(box:GetWidth() - (w[1] + w[2] + w[3] + 2)) < 0.5 and item(box).width == box:GetWidth(), "the group and the toolbar's measure grow with them")
	-- Classic: separate buttons, every one still holds its words
	n:Set("skin", "classic"); settleM(M)
	ok, which = roomy()
	check(V.classicApplied and ok, "Classic: every button holds its words (" .. tostring(which) .. ")")
	-- larger still while in Classic: measured again there too
	grow = 2
	n:Fire("FONTS_CHANGED"); settleM(M)
	ok, which = roomy()
	check(V.classicApplied and ok, "Classic, larger words again: every button grows to hold them (" .. tostring(which) .. ")")
	n:Set("skin", "modern"); settleM(M)
	ok, which = roomy()
	check(not V.classicApplied and ok, "back to Modern: the same (" .. tostring(which) .. ")")
	check((n.errors or 0) == 0, "the Sections switch: no errors")
end

------------------------------------------------------------------------
-- 5. The notes and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(RELEASED_25 or flat:find("Back to Quick Setup", 1, true) ~= nil, "the notes: Move & Size's way back to Quick Setup")   -- (by design since 2.5.0: RELEASED_25)
	check(flat:find("540", 1, true) ~= nil or flat:find("narrower", 1, true) ~= nil, "the notes: the bags start narrower")
	check(not flat:find("%f[%a][ABXY]%f[%A]") and not flat:find("LT", 1, true) and not flat:find("RT", 1, true), "no button letters")
	local toc = slurp("BagSmith/BagSmith.toc")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 20, "the version: 2.5.0-beta20 (or a later beta)")   -- (by design since 2.5.0: RELEASED_25)
end
