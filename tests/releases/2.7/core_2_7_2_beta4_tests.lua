-- ======== 2.7.2-beta4: the game's hidden bank window is no longer shrunk ========
-- Shweep on 2.7.2-beta3, which had sent that window off the screen's left: "they are still smaller at bank if you use
-- blizz bags and open bank". Then, asked to turn the shrink off by hand at the bank (BagSmith.Bank.TINY = 1): "That
-- command worked".
-- Two things the game does, read in its own UI source and said here in this file's words:
--   * it puts its bank window back at its usual place whenever it lays its windows out, 16 from the screen's left, and
--     it sets that place DIVIDED BY THE WINDOW'S OWN SCALE, so the window stays where it was on the screen;
--   * it lays out its own bags by that window while it is shown: when a column of them would stand left of the
--     window's right edge less 25, all of them are drawn smaller, down to three quarters. It reads that edge in the
--     window's own units and sets it against the screen's width.
-- 2.5.3 had shrunk the hidden window to a thousandth. Placed by the game at that scale, its left edge was 16,000 of
-- its own units in, its right edge past that: right of everything, so every bag at 75%.
-- Frames/Bank.lua: Bank:Hold no longer sets a scale (Bank.TINY and Bank.savedScale are gone); the place is checked
-- every frame (Bank.WATCH 0); the parts are walked whenever the window had to be sent back.
--   1. The sums: why a thousandth made the bags small, and what the game sees now.
--   2. A bank visit: the scale never touched, sent back on the next frame, parts looked over with that.
--   3. The build.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot()
	package.loaded.mock = nil
	local M = require("mock")
	for b, size in pairs({ [0] = 16, [1] = 6, [6] = 10, [7] = 12, [8] = 14 }) do M.sizes[b] = size end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	return n, M
end
local SCREEN, BANK_W = 1366, 425
-- the game's placing of its left window: 16 in and 116 down on the screen, divided by the window's own scale
local function gamePlaces(f) local s = f:GetScale(); f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16 / s, -116 / s) end
-- where the window's right edge is in its own units, from the one point it is held by
local function rightEdge(f)
	local p, _, rp, x = f:GetPoint(1)
	local s = f:GetScale()
	local at = (rp:find("RIGHT") and SCREEN / s or (rp:find("LEFT") and 0 or SCREEN / s / 2)) + x
	if p:find("RIGHT") then return at elseif p:find("LEFT") then return at + BANK_W end
	return at + BANK_W / 2
end
-- the game's rule for its own bags: smaller when the leftmost column would stand left of that edge less 25
local function gameShrinks(bankRight, leftmost) return leftmost < bankRight - 25 end
-- two columns of the game's bags beside the right action bars, and one
local TWO_COLUMNS, ONE_COLUMN = SCREEN - 60 - 2 * 190, SCREEN - 60
-- a frame with the game's mouse, wheel and scale, and every SetScale counted
local function real(f, mouse, wheel)
	f.mouseOn, f.wheelOn, f.scaleNow, f.scaled = mouse, wheel, 1, 0
	f.EnableMouse = function(self, on) self.mouseOn = on and true or false end
	f.IsMouseEnabled = function(self) return self.mouseOn == true end
	f.EnableMouseWheel = function(self, on) self.wheelOn = on and true or false end
	f.IsMouseWheelEnabled = function(self) return self.wheelOn == true end
	f.SetScale = function(self, s) self.scaleNow = s; self.scaled = self.scaled + 1 end
	f.GetScale = function(self) return self.scaleNow end
	return f
end

------------------------------------------------------------------------
-- 1. The sums
------------------------------------------------------------------------
do
	local n = boot()
	local BF = real(BankFrame, true, false)
	-- as the game's own window, at its own size: beside it, the bags keep theirs
	BF.scaleNow = 1; gamePlaces(BF)
	check(rightEdge(BF) == 16 + BANK_W and not gameShrinks(rightEdge(BF), TWO_COLUMNS) and not gameShrinks(rightEdge(BF), ONE_COLUMN), "the game's bank window at its usual place, its own size: its right edge 441 in, and the bags beside it keep their size")
	-- shrunk to a thousandth, as 2.5.3 to 2.7.2-beta3 had it, and placed by the game: right of everything
	BF.scaleNow = 0.001; gamePlaces(BF)
	local p, _, _, x = BF:GetPoint(1)
	check(p == "TOPLEFT" and math.abs(x - 16000) < 1e-6, "at a thousandth, the game's placing puts its left edge 16,000 of its own units in (" .. tostring(x) .. ")")
	check(rightEdge(BF) > SCREEN and gameShrinks(rightEdge(BF), ONE_COLUMN) and gameShrinks(rightEdge(BF), TWO_COLUMNS), "its right edge is then right of the whole screen: every column counts as standing on it, every bag at three quarters")
	-- which is why sending it somewhere else a moment later (beta3) could not help: the bags were laid out with the game's own placing
	BF.scaleNow = 1
	check(n.Bank.TINY == nil and n.Bank.savedScale == nil, "BagSmith has no shrunk size for it any more, and none to remember")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 2. A bank visit
------------------------------------------------------------------------
for _, own in ipairs({ 1, 0.9 }) do
	local T = ("the window at %s of its size: "):format(tostring(own))
	local n, M = boot()
	local Bank = n.Bank
	local BF = real(BankFrame, true, false)
	real(BankFrame.BankPanel, false, false)
	local scroll = real(CreateFrame("Frame", nil, BankFrame.BankPanel), false, true)
	local slots = {}
	for i = 1, 3 do slots[i] = real(CreateFrame("Button", nil, scroll), true, false) end
	BF.scaleNow = own; BF.scaled = 0
	gamePlaces(BF)
	local function away() local p, _, rp, x, y = BF:GetPoint(1); return p == "TOPRIGHT" and rp == "BOTTOMLEFT" and x == -4000 and y == -4000 end
	local function anyMouse() for _, s in ipairs(slots) do if s.mouseOn then return true end end return false end
	check(Bank.WATCH == 0 and Bank.WALK == 1 and Bank.AWAY == 4000, T .. "its place is looked at every frame, its parts every second")
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	check(Bank.concealed == true and away(), T .. "at the bank: concealed, off the screen's bottom left")
	check(BF.scaleNow == own and BF.scaled == 0, T .. "its scale is not set (" .. BF.scaled .. " times)")
	check(BF:GetAlpha() == 0 and not BF.mouseOn and not anyMouse() and not scroll.wheelOn, T .. "see-through, and nothing in it takes the mouse or the wheel, as since 2.5.3")
	check(not gameShrinks(rightEdge(BF), ONE_COLUMN) and not gameShrinks(rightEdge(BF), 0), T .. "held there, its right edge is left of the screen: no column of bags counts")
	-- the game lays its windows out: back at its usual place, by its own scale
	gamePlaces(BF)
	check(not gameShrinks(rightEdge(BF), TWO_COLUMNS) and not gameShrinks(rightEdge(BF), ONE_COLUMN), T .. "the game puts it back and lays its bags out at once: they keep their size (its right edge " .. tostring(rightEdge(BF)) .. ")")
	-- and a part the game turned back on in that same pass
	slots[1].mouseOn = true
	local late = real(CreateFrame("Button", nil, scroll), true, false)
	M.tick()
	check(away(), T .. "one frame later: off the bottom left again")
	check(not slots[1].mouseOn and not late.mouseOn, T .. "and its parts were looked over with that: one turned back on, and one made since, take no mouse")
	check(BF.scaleNow == own and BF.scaled == 0, T .. "its scale still not set")
	-- in place: nothing done to it, frame after frame
	local sets, walks = 0, 0
	local realSet, realKids = BF.SetPoint, BF.GetChildren
	BF.SetPoint = function(self, ...) sets = sets + 1; return realSet(self, ...) end
	BF.GetChildren = function(self, ...) walks = walks + 1; return realKids(self, ...) end
	for _ = 1, 40 do M.tick() end
	check(sets == 0 and BF.scaled == 0, T .. "in place: not placed again, though looked at every frame (" .. sets .. ")")
	check(walks <= 1, T .. "and its parts are not walked every frame: once a second (" .. walks .. " in 40 frames)")
	BF.SetPoint, BF.GetChildren = realSet, realKids
	-- the game makes it seen again while it is held: see-through again on the next frame
	BF:SetAlpha(1)
	M.tick()
	check(BF:GetAlpha() == 0, T .. "made visible again by the game: see-through again on the next frame")
	-- a part turned on while it is in place: off within the second, as before
	slots[2].mouseOn = true
	for _ = 1, 70 do M.tick() end
	check(not slots[2].mouseOn, T .. "a part turned on while it is held: off again within a second")
	-- many layouts in a row: each undone on the next frame, the scale never set
	for _ = 1, 5 do gamePlaces(BF); M.tick() end
	check(away() and BF.scaled == 0 and BF.scaleNow == own, T .. "placed by the game five times over: sent back each time, its scale untouched")
	-- never in combat
	gamePlaces(BF)
	M.combat = true
	for _ = 1, 10 do M.tick() end
	check(not away(), T .. "in combat: left where the game put it")
	M.combat = false
	M.tick()
	check(away(), T .. "the fight over: off the bottom left on the next frame")
	-- leaving the bank
	M.fire("BANKFRAME_CLOSED"); M.runTimers()
	local p, _, rp, x, y = BF:GetPoint(1)
	check(not Bank.concealed and p == "TOPLEFT" and rp == "TOPLEFT" and math.abs(x - 16 / own) < 1e-6 and math.abs(y + 116 / own) < 1e-6, T .. ("the bank closed: back where the game had it (%s, %s)"):format(tostring(x), tostring(y)))
	check(BF.scaleNow == own and BF.scaled == 0 and BF:GetAlpha() == 1 and BF.mouseOn, T .. "at its own size, never changed through the visit, seen and taking the mouse again")
	check(slots[1].mouseOn and slots[3].mouseOn and scroll.wheelOn, T .. "its parts take the mouse and the wheel again")
	check(not Bank.watch:GetScript("OnUpdate"), T .. "and nothing watches it any more")
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end
do
	local src = slurp("BagSmith/Frames/Bank.lua")
	check(not src:find("SetScale", 1, true) and not src:find("Bank.TINY", 1, true) and not src:find("savedScale", 1, true), "the source: the bank code sets no scale, and keeps none")
	check(src:find("Bank.WATCH, Bank.WALK, Bank.AWAY = 0, 1, 4000", 1, true) ~= nil, "the place every frame, the parts every second, 4000 away")
	check(src:find("\t\twalk = true   -- (2.7.2-beta4)", 1, true) ~= nil, "sent back: its parts looked over at once")
	check(not src:find("ContainerFrame", 1, true), "and still nothing of the game's bag windows is touched")
end

------------------------------------------------------------------------
-- 3. The build
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n\r]+)") or ""
	local major, minor, patch, beta = ver:match("^(%d+)%.(%d+)%.(%d+)%-?b?e?t?a?(%d*)$")
	major, minor, patch, beta = tonumber(major), tonumber(minor), tonumber(patch), tonumber(beta)
	local later = major and (major > 2 or (major == 2 and (minor > 7 or (minor == 7 and (patch > 2 or (patch == 2 and (beta == nil or beta >= 4)))))))
	check(later, "the version: 2.7.2-beta4 or later (" .. ver .. ")")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.7%.2\n(.-)\n## 2%.7%.1\n") or ""
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("\nFixed:\n- Blizzard's own bags no longer open smaller at the bank while BagSmith's bank window is open.", 1, true) ~= nil, "the changelog's fix, which this build makes true")
	check(select(2, flat:gsub("no longer open smaller", "")) == 1, "told once")
	local card
	for _, e in ipairs((function() local n = boot(); local t = n.WhatsNew.ENTRIES; _G.BagSmithDB = nil; return t end)()) do if e.v == "2.7.2" then card = e end end
	check(card and #card.items == 4 and card.items[3]:find("^|cfffac775Blizzard's Bags at the Bank:|r if you use Blizzard's own bags with BagSmith's bank window, they no longer open smaller while the bank is open%.$") ~= nil, "and the card's third item, unchanged")   -- (by design since 2.7.2-beta5: a fourth follows it)
end
