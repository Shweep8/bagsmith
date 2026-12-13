-- ======== 2.5.0-beta9: Place Split, the mouse's cursors back, the bag windows' Shift+click split ========
-- Shweep (11 Dec): "Build", on the list agreed after beta8: X's prompt says "Place Split" while the item in hand is a split
-- just made ("go with place split", after "should it maybe say drop split?"; Core/Controller.lua: useLabel, PLACE_SPLIT);
-- the game's own hasItem and readable written again on BagSmith's item buttons in a session that began without the
-- Controller UI, so the mouse has the magnifying glass and the Ctrl dressing-room cursor again ("Will we ever be able to
-- put those magnifyers back"), never once it's on (Core/Buttons.lua: GameFields, ControllerOn, Fill, Blank); and with
-- the Controller UI on, a Shift+click in a single bag window opens BagSmith's own Split Stack, never the game's split box
-- from BagSmith's code, the amount with the mouse wheel too (Frames/SectionsUI.lua: StepSplit, the row's wheel and tip;
-- Core/Buttons.lua: the bag windows' click). And the build.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(on)
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = on })
	M.sizes[0] = 16
	M.put(0, 1, { id = 3001, name = "Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 })
	M.put(0, 2, { id = 9001, name = "A Letter", q = 1, count = 1, stack = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 0 })
	M.put(0, 3, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.4.0" }
	local real = C_Container.GetContainerItemInfo
	_G.C_Container.GetContainerItemInfo = function(bag, slot)
		local info = real(bag, slot)
		if info then info.isReadable = (info.itemID == 9001) end
		return info
	end
	-- a split that takes part of a stack into your hand, and the game's news of it
	_G.C_Container.SplitContainerItem = function(bag, slot, k)
		local it = M.bags[bag][slot]; it.count = it.count - k
		M.cursorItem, M.cursorCount = it.id, k
		M.fire("CURSOR_CHANGED")
	end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function find(V, id) for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == id then return b end end end
local function rowText(r) return ((r.text and r.text:GetText()) or ""):gsub("^%s+", "") end
local function row(m, s) for _, r in ipairs(m.rows or {}) do if r:IsShown() and rowText(r) == s then return r end end end
local function says(pad, ft, key) for _, s in ipairs(pad.prompts(ft)) do if s:find("^" .. key .. " ") then return s:sub(#key + 2) end end end
local function count(M, s) local c = 0; for _, l in ipairs(M.log) do if l:find(s, 1, true) then c = c + 1 end end return c end

------------------------------------------------------------------------
-- 1. Place Split
------------------------------------------------------------------------
local n, M, pad = boot(true)
local C, V, S = n.Controller, n.Window.main, n.Sections
local ft = V.ctlPrompts
local cloth = find(V, 3001)
pad.select(V.frame, cloth)
check(says(pad, ft, "PAD3") ~= "Place Split" and says(pad, ft, "PAD3") ~= "Put Down", "(an empty hand: X is the item's own)")
S:SplitFromMenu(cloth.rec, 2); settle(M)
check(M.cursorItem == 3001 and n.splitPending and n.splitPending.itemID == 3001, "(setup) a split just made, in your hand")
check(says(pad, ft, "PAD3") == "Place Split", "a split just made: X says Place Split (" .. table.concat(pad.prompts(ft), " | ") .. ")")
check(pad.bindings.PAD3 and pad.bindings.PAD3.name == C.PUT_DOWN_BUTTON, "and X still puts it down (the same button as Put Down)")
check(says(pad, ft, "PAD2") == "Put Back", "B: Put Back, as before")
M.cursorItem = 117; M.fire("CURSOR_CHANGED")
check(says(pad, ft, "PAD3") == "Put Down", "another item in your hand: Put Down")
n.splitPending = nil; M.cursorItem = 3001; M.fire("CURSOR_CHANGED")
check(says(pad, ft, "PAD3") == "Put Down", "the same item, no split pending (picked up whole): Put Down")
M.cursorItem, M.cursorCount = nil, nil; M.fire("CURSOR_CHANGED")
check(C.PLACE_SPLIT == "Place Split" and not C.PLACE_SPLIT:lower():find("drop", 1, true), "the word: Place Split, never Drop (in the game, dropping an item gets rid of it)")

------------------------------------------------------------------------
-- 2. The game's two fields: only in a session that began without the Controller UI
------------------------------------------------------------------------
local B = n.Buttons
local function fields(list) local c = 0; for _, b in ipairs(list or {}) do if rawget(b, "hasItem") ~= nil or rawget(b, "readable") ~= nil then c = c + 1 end end return c end
check(B.GameFields() == false and fields(B.all) == 0, "a session that began with the Controller UI on: none written")
local realOn = InputUtil.IsGamepadUIEnabled
B.gameFields = nil; InputUtil.IsGamepadUIEnabled = function() error("no") end
check(B.GameFields() == false, "a controller check that fails counts as on: nothing written")
B.gameFields = nil; InputUtil.IsGamepadUIEnabled = realOn
check(B.GameFields() == false, "(asked again: on)")
pad.switch(false); C:Disable(); M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED"); settle(M)
check(B.GameFields() == false and fields(B.all) == 0, "the Controller UI turned off later: still none (until a /reload)")
pad.switch(true); C:Enable(); settle(M)

n, M, pad = boot(false)
C, V, B = n.Controller, n.Window.main, n.Buttons
cloth = find(V, 3001)
local letter = find(V, 9001)
check(B.GameFields() == true, "a session that began without the Controller UI: the mouse's fields are written")
check(cloth.secure and cloth.hasItem == true and rawget(cloth, "readable") == nil, "an item: hasItem (the Ctrl dressing-room cursor); no readable mark on what isn't readable")
check(letter.hasItem == true and letter.readable == true, "a letter: readable too (the magnifying glass)")
check(cloth.filled == true, "and BagSmith's own flag, as always")
B:Blank(cloth, { empty = true, bag = 0, slot = 1 })
check(rawget(cloth, "hasItem") == nil and rawget(cloth, "readable") == nil and not cloth.filled, "a blanked slot: both cleared")
M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED"); settle(M)
local host = CreateFrame("Frame", nil, UIParent)
local mirror = B:GetMirror(host, 1); mirror:SetID(1); mirror.bag = 0
B:Fill(mirror, find(V, 3001).rec)
check(not mirror.secure and rawget(mirror, "hasItem") == nil and rawget(mirror, "readable") == nil, "a bag window's own button (not the game's): never")
-- the Controller UI turned on mid-session: never again, cleared, a /reload asked for once
local before = #M.log
pad.switch(true)
check(B.gameFields == false, "decided at once, before anything is redrawn: off for the rest of the session (from the breaks)")
settle(M)
check(B.GameFields() == false and fields(B.all) == 0 and fields(B.recent) == 0, "the Controller UI turned on: every button's two fields cleared")
check(count(M, B.RELOAD_NOTE) == 1 and #M.log > before, "chat says once that a /reload finishes the switch")
-- (from the breaks) turned off again before anything is redrawn: still none, until a /reload
pad.switch(false); C:Disable(); M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED"); settle(M)
check(B.GameFields() == false and fields(B.all) == 0, "turned off again: still none, until a /reload")
pad.switch(true); settle(M)
M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED"); settle(M)
check(fields(B.all) == 0, "and none written again")
check(count(M, B.RELOAD_NOTE) == 1, "turned on again: no second note")

------------------------------------------------------------------------
-- 3. A bag window's Shift+click with the Controller UI on: BagSmith's own Split Stack
------------------------------------------------------------------------
n, M, pad = boot(true)
C, V, B, S = n.Controller, n.Window.main, n.Buttons, n.Sections
local opened = 0
_G.StackSplitFrame = { OpenStackSplitFrame = function() opened = opened + 1 end }
local mods = {}
local realMod = IsModifiedClick
_G.IsModifiedClick = function(k) return mods[k] == true end
host = CreateFrame("Frame", nil, UIParent)
mirror = B:GetMirror(host, 1); mirror:SetID(1); mirror.bag = 0
B:Fill(mirror, find(V, 3001).rec)
mods = { SPLITSTACK = true }
mirror:GetScript("OnClick")(mirror, "LeftButton")
mods = {}
local m = n.menuFrame
local r = m and m:IsShown() and row(m, "Split Stack")
check(opened == 0 and r ~= nil, "the Controller UI on: Shift+click opens BagSmith's own menu at Split Stack, never the game's split box")
check(r and r.tipText == S.SPLIT_TIP, "the row says how to change the amount")
check(r and r.value:GetText() == "LB  1 of 5  RB" and r.mouseWheel == true, "its amount from 1, and the mouse wheel on for that row")
local other = row(m, "Move to Section:")
check(other == nil or other.mouseWheel ~= true, "(and only that row)")
r.scripts.OnMouseWheel(r, 1); r.scripts.OnMouseWheel(r, 1)
check(r.value:GetText() == "LB  3 of 5  RB", "wheel up: more")
for _ = 1, 6 do r.scripts.OnMouseWheel(r, 1) end
check(r.value:GetText() == "LB  4 of 5  RB", "never more than one less than the stack")
r.scripts.OnMouseWheel(r, -1)
check(r.value:GetText() == "LB  3 of 5  RB", "wheel down: less")
local splits = {}
_G.C_Container.SplitContainerItem = function(bag, slot, k) splits[#splits + 1] = k end
r:GetScript("OnClick")(r, "LeftButton")
check(#splits == 1 and splits[1] == 3 and not m:IsShown(), "a click splits that many off, BagSmith's own call")
-- the shoulders still step it the same way (shared)
mods = { SPLITSTACK = true }; mirror:GetScript("OnClick")(mirror, "LeftButton"); mods = {}
m = n.menuFrame; r = row(m, "Split Stack")
pad.select(m, r); pad.press("PADRSHOULDER"); pad.release("PADRSHOULDER")
check(r.value:GetText() == "LB  2 of 5  RB", "the shoulders: the same steps")
m:Hide(); settle(M)
-- with the Controller UI off: the game's own split box, as always
pad.switch(false); C:Disable()
mods = { SPLITSTACK = true }; mirror:GetScript("OnClick")(mirror, "LeftButton"); mods = {}
check(opened == 1, "the Controller UI off: Shift+click opens the game's split box, as before")
_G.IsModifiedClick = realMod

------------------------------------------------------------------------
-- 4. The build
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.5.0-beta9" or ver:find("^2%.5%.0%-beta%d%d") or ver:find("^2%.5%.%d+$") or ver:find("^2%.[6-9]"), "the TOC's version is 2.5.0-beta9 (or later): " .. ver)
local cl = slurp("BagSmith/CHANGELOG.md")
local v25 = (("\n" .. cl):match("\n## 2%.5%.0\n(.-)\n## 2%.4%.1\n") or ""):gsub("\n  ", " ")
check(RELEASED_25 or v25:find("Place Split", 1, true) and v25:find("With the Controller UI on, the magnifying glass", 1, true) and v25:find("mouse wheel", 1, true),   -- (by design since 2.5.0: RELEASED_25)
	"2.5.0's notes: Place Split, the cursors only with the Controller UI on, the bag windows' split with the mouse wheel")
local said = {}
for _, path in ipairs({ "BagSmith/Core/Controller.lua", "BagSmith/Core/Buttons.lua", "BagSmith/Frames/SectionsUI.lua" }) do
	for s in slurp(path):gmatch('"([^"\n]*)"') do said[#said + 1] = s end
end
local dash = 0
for _, s in ipairs(said) do if s:find("\226\128\148", 1, true) then dash = dash + 1 end end
check(dash == 0, "no em dash in what BagSmith says")
