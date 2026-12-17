-- ======== 2.5.3 (Shweep, 14 Dec US Eastern: "yes we need a hotfix") ========
-- Shweep at the bank: "when I'm at bank and I move my cursor out into the top left area of screen I see tool tips and if
-- I click i even grab items... is this is the games hidden bank window - this is BAD! we can't have that", and his /run
-- there: "TOPLEFT table: ... TOPLEFT 16 -116" (the game had put its bank window back at its own place). Bank:Conceal kept
-- the game's window shown (hiding it ends the bank visit), see-through with the mouse off on the window alone, moved off
-- the screen once; its item slots kept the mouse, and the game's window layout put it back. Frames/Bank.lua: while
-- concealed, every part that takes the mouse or the wheel off (back on as it was when revealed), scaled to almost
-- nothing, and sent off the screen again whenever the game brings it back (Bank:Hold; never in combat).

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

------------------------------------------------------------------------
-- 1. The game's own bank window, hidden behind BagSmith's: nothing in it takes the mouse
------------------------------------------------------------------------
-- (Shweep at the bank: "when I'm at bank and I move my cursor out into the top left area of screen I see tool tips and
-- if I click i even grab items ... this is BAD! we can't have that")
do
	local n, M = boot()
	-- the mock's frames: give these the game's mouse, wheel and scale
	local function real(f, mouse, wheel)
		f.mouseOn, f.wheelOn, f.scaleNow = mouse, wheel, 1
		f.EnableMouse = function(self, on) self.mouseOn = on and true or false end
		f.IsMouseEnabled = function(self) return self.mouseOn == true end
		f.EnableMouseWheel = function(self, on) self.wheelOn = on and true or false end
		f.IsMouseWheelEnabled = function(self) return self.wheelOn == true end
		f.SetScale = function(self, s) self.scaleNow = s end
		f.GetScale = function(self) return self.scaleNow end
		return f
	end
	local BF = real(BankFrame, true, false)
	real(BankFrame.BankPanel, false, false)
	local scroll = real(CreateFrame("Frame", nil, BankFrame.BankPanel), false, true)
	local slots = {}
	for i = 1, 3 do slots[i] = real(CreateFrame("Button", nil, scroll), true, false) end
	local buy = real(BankFrame.BankPanel.PurchaseButton, true, false)
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)   -- (the game's place for it)
	-- (by design since 2.7.2-beta3, a player's report through Shweep: Blizzard's own bags were drawn at three quarters
	-- beside BagSmith's bank window, because the game lays them out by its bank window's right edge: the hidden window
	-- is parked off the screen's bottom left now, its top right corner there; it was off the bottom right)
	local function away() local p, _, rp, x = BF:GetPoint(1); return p == "TOPRIGHT" and rp == "BOTTOMLEFT" and x == -n.Bank.AWAY end
	local function anyMouse() for _, s in ipairs(slots) do if s.mouseOn then return true end end return buy.mouseOn end
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	check(n.Bank.concealed and away(), "at the bank: the game's bank window off the screen")
	-- (by design since 2.7.2-beta4, Shweep on beta3: "they are still smaller at bank if you use blizz bags and open bank",
	-- and of turning the shrink off by hand, "That command worked": the hidden window is no longer shrunk, because the
	-- game places it by its own scale and its bag layout then took it for standing right of everything; its scale is
	-- never touched now. It is still see-through, mouse off, and sent off the screen, on the next frame)
	check(BF.scaleNow == 1 and n.Bank.TINY == nil and (BF.alpha or BF:GetAlpha()) == 0, "its size left as the game has it, and see-through")
	check(not anyMouse() and not BF.mouseOn and not scroll.wheelOn, "nothing in it takes the mouse (its slots, its buy button) or the wheel")
	-- the game's layout puts it back at its place: off the screen again a moment later
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116); BF:SetScale(1)
	for _ = 1, 15 do M.tick() end
	check(away() and BF.scaleNow == 1, "the game put it back: off the screen again a moment later, its size untouched")
	-- a slot the game makes later, or turns back on: off on the next walk
	local late = real(CreateFrame("Button", nil, scroll), true, false)
	slots[1].mouseOn = true
	for _ = 1, 70 do M.tick() end
	check(not late.mouseOn and not slots[1].mouseOn, "a slot made later, or turned back on: the mouse off again")
	-- in combat it isn't moved (it can't be), and is once combat ends
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
	M.combat = true
	for _ = 1, 15 do M.tick() end
	check(not away(), "in combat: left alone")
	M.combat = false
	for _ = 1, 15 do M.tick() end
	check(away(), "after combat: off the screen again")
	-- leaving the bank: as the game had it
	M.fire("BANKFRAME_CLOSED"); M.runTimers()
	local p, _, _, x, y = BF:GetPoint(1)
	check(not n.Bank.concealed and p == "TOPLEFT" and x == 16 and y == -116 and BF.scaleNow == 1 and BF:GetAlpha() == 1, "the bank closed: the game's window back at its place and size")
	check(slots[2].mouseOn and slots[3].mouseOn and buy.mouseOn and late.mouseOn and scroll.wheelOn and BF.mouseOn, "its parts take the mouse and the wheel again")
	check(not n.Bank.watch:GetScript("OnUpdate"), "and nothing watches it any more")
	-- BagSmith not standing in for the bank: never touched
	n.db.replaceBank = false
	M.fire("BANKFRAME_OPENED"); M.runTimers()
	check(not n.Bank.concealed and BF.scaleNow == 1 and slots[2].mouseOn, "with the game's own bank in use: left as it is")
	M.fire("BANKFRAME_CLOSED"); M.runTimers()
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 2. The release
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	check(ver == "2.5.3" or ver:find("^2%.5%.[4-9]") or ver:find("^2%.[6-9]") or ver:find("^[3-9]%."), "the version: 2.5.3 or later (" .. ver .. ")")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.5%.3\n(.-)\n## 2%.5%.2\n")
	check(sec and sec:find("bank", 1, true) and sec:find("top left", 1, true), "the changelog's 2.5.3 section tells of the game's bank window at the top left")
	local long = 0
	for line in ((sec or "") .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = long + 1 end end
	check(sec and long == 0 and not sec:find("\226\128\148", 1, true), "no line longer than 116, no dashes")
end
