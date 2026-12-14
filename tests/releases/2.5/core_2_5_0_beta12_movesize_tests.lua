-- ======== 2.5.0-beta12: Move & Size with a controller ========
-- Shweep: "how does baganator and bagpad handle letting a player move their bag window and size it w/ a gamepad?
-- anything we can learn there", then on the mockup (its fifth board) "can we make sure this is handled in Quick Setup too
-- for Controller players fresh downloading", then "add it to beta12 and build". Core/Controller.lua: WindowMenu (Y on the
-- toolbar), MoveSizeStart, MoveSizeStep/Move/Resize/Set/Reset/Mode, MoveSizePress/Tick/Release, MoveSizeBind (key
-- bindings under the catcher), MoveSizeEnd; the catcher's uses; C:Back, C:Hidden, CombatStarted and Disable end it.
-- Frames/SettingsPanel.lua: Panel.ControllerMoveSize (Settings > Windows), Panel:Kicker. Frames/QuickSetup.lua: Place
-- Your Bags (shown only with the Controller UI on: QS.ALL_STEPS, QS.RefreshSteps, QS:PlaceRows, QS.PlaceWhere).

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
package.loaded.mock = nil
local M = require("mock")
local G = dofile("tests/layout.lua"); G.install(M)
M.faithfulEditBox = true
local pad = dofile("tests/controller.lua")(M, { on = true })
M.sizes[0] = 16
M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
M.put(0, 2, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type", fixW = 620 } }, whatsNewSeen = "2.4.0" }   -- (by design since 2.5.0-beta20: new players start 540 wide; this set's sizes are from 620, saved)
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
n.Window:Show(); for _ = 1, 6 do M.runTimers() end
local C, V = n.Controller, n.Window.main
local f = V.frame
local db = n.db
local function settle() for _ = 1, 4 do M.runTimers() end end
local function tap(key) pad.press(key); pad.release(key) end
local function has(list, t) for _, x in ipairs(list) do if x == t then return true end end return false end
local function kept(key) return has(pad.kept, "down " .. key) end
local function rect() return math.floor(f:GetLeft() + 0.5), math.floor(f:GetBottom() + 0.5), math.floor(f:GetWidth() + 0.5), math.floor(f:GetHeight() + 0.5) end
local function menuRow(text)
	for _, r in ipairs(n.menuFrame and n.menuFrame.rows or {}) do if r:IsShown() and r.text and r.text:GetText() == text then return r end end
end
check(pad.focused == f and C.boundView == V, "(setup) the bags have the controller")

------------------------------------------------------------------------
-- 1. Y on the toolbar: the window's own menu
------------------------------------------------------------------------
local tool
for b in pairs(C.topLinked[V] or {}) do if b == V.btnFilter then tool = b end end
check(tool ~= nil, "(setup) Filter is among the buttons above the list")
pad.select(f, tool); C:CursorChanged()
check(C:MoreKind(V, tool) == "window" and pad.bindings[C.KEY_MORE] and pad.bindings[C.KEY_MORE].name == C.MORE_BUTTON, "on a toolbar button, Y opens the window's menu")
check(has(pad.prompts(V.ctlPrompts), "PAD4 More Actions"), "the strip says More Actions there")
check(C:MoreKind(V, V.search) == "window", "on the search box too")
tap("PAD4"); settle()
local m = n.menuFrame
check(m and m:IsShown() and menuRow("Move & Size") and menuRow("Lock Windows") and menuRow("Settings"), "Move & Size, Lock Windows, Settings")
local title = m.rows[1]
check(title.text:GetText() == "Bags" and title.fn == nil, "titled Bags")
check(C.popups[m], "handed to the game as a pop-up")
local lock = menuRow("Lock Windows")
check(not lock.check:IsShown(), "Lock Windows: not ticked while it's off")
-- Move & Size
menuRow("Move & Size"):GetScript("OnClick")(menuRow("Move & Size")); settle()
check(not m:IsShown() and C:MovingSizing(V), "Move & Size: the menu goes, the mode is on")

------------------------------------------------------------------------
-- 2. The mode: lit, its own strip, every button its own
------------------------------------------------------------------------
local h = V.ctlMove
check(h and h:IsShown() and h.borderColor and h.points[1][4] == -C.MS_RING, "the window ringed (a little outside its edge)")
check(h.label.text:GetText() == C.MS_MOVING, "its line: Move with the D-pad")
local strip = h.ctlStrip
local words = pad.prompts(strip)
check(strip and h.ctlStripShown and has(words, "DIRPAD Move") and has(words, "PAD4 Size") and has(words, "PAD3 Reset")
	and has(words, "PAD1 Done") and has(words, "PAD2 Back"), "its strip: Move, Size, Reset, Done, Back (" .. table.concat(words, "; ") .. ")")   -- (by design since 2.5.0-beta13: the game's whole-D-pad key)
check(strip.functionBindings == 0 and not strip.requiresBindingGroup, "prompts only, as every strip")
check(not V.ctlPromptsShown and C.boundView == nil, "the window's own strip and keys let go")
check(C.catcher and C.catcher:IsShown(), "the catcher has the presses")
check(pad.bindings.PADDUP and pad.bindings.PADDUP.name == "BagSmithMoveSizeUP" and pad.bindings.PAD1.name == "BagSmithMoveSizeDone", "key bindings of its own under it")
-- the window's own handlers don't bring the keys back meanwhile
f:StartFocus()
check(C.boundView == nil and not V.ctlPromptsShown, "the game focusing the window again: still the mode's")

------------------------------------------------------------------------
-- 3. Moving
------------------------------------------------------------------------
local L0, B0, W0, H0 = rect()
check(L0 == 1920 - 80 - W0 and B0 == 140, "(setup) where it starts: the default spot (" .. L0 .. ", " .. B0 .. ")")
pad.kept = {}
tap("PADDLEFT")
local L1, B1 = rect()
check(L1 == L0 - 10 and B1 == B0 and kept("PADDLEFT"), "left: 10 to the left, and the press kept from the game")
check(db.point[1] == "BOTTOMRIGHT" and db.point[4] == -90 and db.point[5] == 140, "saved from the same corner as before (it grows from it as before)")
tap("PADDUP")
check(select(2, rect()) == B0 + 10, "up: 10 up")
tap("PADDDOWN"); tap("PADDRIGHT")
check(select(1, rect()) == L0 and select(2, rect()) == B0, "down and right: back")
-- held: it keeps going, faster the longer it's held
pad.press("PADDLEFT")
local hold = C.moveSize.hold
check(hold and hold.dir == "LEFT" and C.msTicker and C.msTicker.scripts.OnUpdate, "held: it repeats")
local start = select(1, rect())
M.gameTime = hold.since + 0.5; C.msTicker.scripts.OnUpdate(C.msTicker)
local a = select(1, rect())
M.gameTime = hold.since + 1.5; C.msTicker.scripts.OnUpdate(C.msTicker)
local b = select(1, rect())
M.gameTime = hold.since + 2.5; C.msTicker.scripts.OnUpdate(C.msTicker)
local c = select(1, rect())
check(start - a == 10 and a - b == 20 and b - c == 40, "10, then 20, then 40 a step (" .. (start - a) .. ", " .. (a - b) .. ", " .. (b - c) .. ")")
pad.release("PADDLEFT")
check(C.moveSize.hold == nil and C.msTicker.scripts.OnUpdate == nil, "let go: it stops")
-- never off the screen
C:MoveSizeMove(5000, 5000)
local L2, B2, W2, H2 = rect()
check(L2 + W2 == 1920 and B2 + H2 == 1080, "never past the screen's edge (right, top)")
C:MoveSizeMove(-5000, -5000)
check(select(1, rect()) == 0 and select(2, rect()) == 0, "nor the left and bottom")
-- the shoulders, triggers and View do nothing now, and don't reach the game
pad.kept = {}
local target = pad.target
tap("PADLSHOULDER"); tap("PADRTRIGGER"); tap("PADBACK")
check(kept("PADLSHOULDER") and kept("PADRTRIGGER") and kept("PADBACK") and pad.target == target and not (C.kb and C.kb:IsShown()), "the shoulders, triggers and View: kept, nothing happens")

------------------------------------------------------------------------
-- 4. Sizing: Y switches; Scalable sets the size
------------------------------------------------------------------------
check(db.sizeMode == "fixed" and db.fixW == 620 and db.fixH == 560, "(setup) Scalable, 620 by 560")
tap("PAD4")
check(C.moveSize.mode == "size" and h.label.text:GetText() == "620 wide and 560 tall", "Y: sizing, its line says the size (" .. h.label.text:GetText() .. ")")
words = pad.prompts(strip)
check(has(words, "DIRPAD Size") and has(words, "PAD4 Move"), "the strip: the D-pad sizes, Y goes back to moving")   -- (by design since 2.5.0-beta13: the game's whole-D-pad key)
tap("PADDRIGHT"); settle()
check(db.fixW == 640 and select(3, rect()) == 640, "right: 20 wider, the window too")
tap("PADDUP"); settle()
check(db.fixH == 580 and select(4, rect()) == 580, "up: 20 taller")
tap("PADDDOWN"); tap("PADDLEFT"); tap("PADDLEFT"); settle()
check(db.fixH == 560 and db.fixW == 600 and h.label.text:GetText() == "600 wide and 560 tall", "down and left: shorter and narrower, the line as it goes")
local realLeast = V.MinWidthNow
V.MinWidthNow = function() return 520 end   -- (a footer or tabs that need more than the 440 every window allows)
for _ = 1, 40 do C:MoveSizeStep("LEFT") end
V.MinWidthNow = realLeast
check(db.fixW == 520, "never narrower than the window can be, here 520 (" .. db.fixW .. ")")
-- X: the default size while sizing
tap("PAD3"); settle()
check(db.fixW == 540 and db.fixH == 560, "X while sizing: the default size")   -- (by design since 2.5.0-beta20: the default is 540)
-- X: the default place while moving
tap("PAD4")
C:MoveSizeMove(-300, 200)
tap("PAD3"); settle()
local p = db.point
check(p[1] == "BOTTOMRIGHT" and p[4] == -80 and p[5] == 140 and select(1, rect()) == 1920 - 80 - select(3, rect()), "X while moving: the default place")

------------------------------------------------------------------------
-- 5. B puts everything back; A keeps it
------------------------------------------------------------------------
-- B
C:MoveSizeMove(-200, 100)
tap("PAD4"); tap("PADDRIGHT"); settle()
check(db.fixW == 560, "(setup) moved and sized")   -- (by design since 2.5.0-beta20: from the default, 540 now)
local back = { db.point[1], db.point[4], db.point[5] }
tap("PAD2"); settle()
check(not C:MovingSizing() and db.fixW == 620 and db.fixH == 560, "B: the size as it was when it started")
check(db.point[1] == "BOTTOMRIGHT" and db.point[4] == -80 and db.point[5] == 140 and back[2] ~= -80, "and the place (where it was when it started)")
check(not h:IsShown() and not h.ctlStripShown, "the ring and its strip go")
check(C.boundView == V and V.ctlPromptsShown and pad.bindings.PADDUP == nil, "the window's keys and strip back, the mode's keys gone")
check(f:IsShown(), "the window stays open")
-- A
local was = { db.point[4], db.point[5] }
C:MoveSizeStart(V); settle()
tap("PADDLEFT"); tap("PADDLEFT")
tap("PAD1"); settle()
check(not C:MovingSizing() and db.point[4] == was[1] - 20 and db.point[5] == was[2], "A: kept where it was put")
-- the window's own B (when the catcher didn't have it) puts back too
C:MoveSizeStart(V); settle()
tap("PADDUP")
local moved = db.point[5]
pad.back(f); settle()
check(not C:MovingSizing() and db.point[5] == moved - 10 and f:IsShown(), "B through the window's own handler: put back, the window stays")
-- the key bindings under the catcher, for a client that gives frames no controller presses
C:MoveSizeStart(V); settle()
C.catcher:Hide()
local x0 = select(1, rect())
pad.press("PADDLEFT"); pad.release("PADDLEFT")
check(select(1, rect()) == x0 - 10, "no catcher: the bindings move it")
pad.press("PAD1")
check(not C:MovingSizing(), "and A ends it")
C:CatcherRefresh()

------------------------------------------------------------------------
-- 6. Fit to Items: Icons Across or Max Width, Max Height
------------------------------------------------------------------------
n:Set("sizeMode", "auto"); settle()
n:Set("autoWidth", true); n:Set("autoHeight", true); settle()
C:MoveSizeStart(V); settle()
tap("PAD4")
local across = n.View.IconsAcross()
tap("PADDRIGHT"); settle()
check(n.View.IconsAcross() == across + 1, "Auto Width: right adds an icon across")
check(h.label.text:GetText() == ("%d icons across, as tall as needed"):format(across + 1), "its line as Settings says it (" .. h.label.text:GetText() .. ")")
local mh = db.maxH
check(C:MoveSizeStep("UP") == false and db.maxH == mh, "Auto Height: up and down have nothing to set")
for _ = 1, 60 do C:MoveSizeStep("LEFT") end
check(n.View.IconsAcross() >= n.View.FewestAcross(), "never fewer than the window holds")
tap("PAD1"); settle()
n:Set("autoWidth", false); n:Set("autoHeight", false); settle()
C:MoveSizeStart(V); settle()
tap("PAD4")
local mw = db.maxW
tap("PADDRIGHT"); tap("PADDUP"); settle()
check(db.maxW == mw + 20 and db.maxH == mh + 20, "without them: Max Width and Max Height")
tap("PAD2"); settle()
check(db.maxW == mw and db.maxH == mh, "B: both back")
n:Set("sizeMode", "fixed"); settle()

------------------------------------------------------------------------
-- 7. Lock Windows, fights, the window closing
------------------------------------------------------------------------
n:Set("lockWindows", true); settle()
check(C:MoveSizeStart(V) == false and not C:MovingSizing(), "Lock Windows on: it asks first")
local cf = _G.BagSmithConfirm
check(cf and cf:IsShown() and cf.text:GetText() == C.MS_LOCKED, "Unlock your windows to move and size them?")
cf.yes:GetScript("OnClick")(cf.yes); settle()
check(not db.lockWindows and C:MovingSizing(V), "Yes: unlocked, and on")
tap("PAD1"); settle()
-- the menu's Lock Windows
pad.select(f, tool); C:CursorChanged(); tap("PAD4"); settle()
menuRow("Lock Windows"):GetScript("OnClick")(menuRow("Lock Windows")); settle()
check(db.lockWindows == true, "the menu's Lock Windows locks them")
pad.select(f, tool); C:CursorChanged(); tap("PAD4"); settle()
check(menuRow("Lock Windows").check:IsShown(), "and shows it ticked")
menuRow("Lock Windows"):GetScript("OnClick")(menuRow("Lock Windows")); settle()
check(not db.lockWindows, "again: unlocked")
-- a fight ends it, kept
C:MoveSizeStart(V); settle()
tap("PADDLEFT")
local inFight = db.point[4]
pad.fight(true); settle()
check(not C:MovingSizing() and db.point[4] == inFight and pad.bindings.PADDUP == nil, "a fight: it ends, kept as it is, its keys let go first")
V.ctlRefused = nil
check(C:MoveSizeStart(V) == false and has(UIErrorsFrame.messages, C.COMBAT_ERROR) and not V.ctlRefused, "and doesn't start in one (it doesn't even try to open the bags)")
pad.fight(false); settle()
n.Window:Show(); settle()
-- the window closing ends it
C:MoveSizeStart(V); settle()
V:Hide(); settle()
check(not C:MovingSizing() and not (V.ctlMove and V.ctlMove:IsShown()), "the window closed: it ends")
n.Window:Show(); settle()

------------------------------------------------------------------------
-- 8. The bank, from its own toolbar
------------------------------------------------------------------------
M.fire("BANKFRAME_OPENED"); settle()
local B = n.Window.bank
check(B and B.frame:IsShown(), "(setup) the bank open")
local bw, bh = db.bankW, db.bankH
C:MoveSizeStart(B); settle()
check(C:MovingSizing(B) and B.ctlMove and B.ctlMove:IsShown() and B.ctlMove:GetName() == "BagSmithBankMove", "the bank: its own ring")
tap("PAD4")
check(B.ctlMove.label.text:GetText() == ("%d wide and %d tall"):format(bw, bh), "its own size")
tap("PADDRIGHT"); tap("PADDUP"); settle()
check(db.bankW == bw + 20 and db.bankH == bh + 20 and math.floor(B.frame:GetWidth() + 0.5) == bw + 20, "sized: the bank's own settings, the window too")
tap("PAD4"); tap("PADDLEFT")
check(db.bankPoint[4] ~= nil and C:MovingSizing(B), "moved: its own place")
tap("PAD2"); settle()
check(db.bankW == bw and db.bankH == bh and db.bankPoint[1] == n.DEFAULTS.bankPoint[1] and db.bankPoint[4] == n.DEFAULTS.bankPoint[4], "B: all back")
M.fire("BANKFRAME_CLOSED"); settle()

------------------------------------------------------------------------
-- 9. Settings > Windows
------------------------------------------------------------------------
local P = n.SettingsPanel
P:Open("window"); settle()
local function settingsButton()
	for _, w in ipairs(P.pools.btn or {}) do if w:IsShown() and w.label:GetText() == "Move & Size Your Bags" then return w end end
end
local function controllerNote()
	for _, w in ipairs(P.pools.mininote or {}) do if w:IsShown() and w.label == "With a Gamepad" then return w end end   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")
end
local sb = settingsButton()
check(sb and controllerNote(), "with the Controller UI on: a lavender note and Move & Size Your Bags")
check(P.MOVE_SIZE_TEXT:find("More Actions on the bags' toolbar", 1, true), "the note says where else it starts")
local sf = P.frame
local focusBefore = pad.focused
sb.onClick(sb); settle()
check(C:MovingSizing(V) and pad.focused == focusBefore, "the button: the bags move and size, the controller stays on Settings")
tap("PAD1"); settle()
check(not C:MovingSizing() and P.frame:IsShown(), "A: back to Settings")
InputUtil.IsGamepadUIEnabled = function() return false end
P:Refresh(); settle()
check(settingsButton() == nil, "the Controller UI off: not there (the mouse drags the title and the corner)")
InputUtil.IsGamepadUIEnabled = function() return pad.on end
P:Hide(); settle()

------------------------------------------------------------------------
-- 10. Quick Setup: Place Your Bags, for controller players only
------------------------------------------------------------------------
local QS = n.QuickSetup
QS:Open(false); settle()
local at
for i, st in ipairs(QS.STEPS) do if st.key == "place" then at = i end end
check(at and QS.STEPS[at - 1].key == "autosize" and QS.STEPS[at + 1].key == "gamepad" and QS.STEPS[at + 2].key == "sections" and #QS.STEPS == 17, "with the Controller UI on: Place Your Bags, under Windows after Auto Size (17 steps, Gamepad Setup after it)")   -- (by design since 2.5.0-beta28: Gamepad Setup, his "with the other controller only setting")
QS:Go(at); settle()
check(QS.count:GetText() == ("Step %d of 17"):format(at), "counted with the rest")   -- (by design since 2.5.0-beta28)
local kick
for _, w in ipairs(P.pools.kicker or {}) do if w:IsShown() then kick = w end end
local lav = P.CONTROLLER_COLOR
check(kick and kick.text:GetText() == "WITH A GAMEPAD" and math.abs(kick.text.textColor[1] - lav[1]) < 0.01, "WITH A GAMEPAD over the question, in lavender")   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")
local go
for _, w in ipairs(P.pools.btn or {}) do if w:IsShown() and w.label:GetText() == "Move & Size Now" then go = w end end
check(go ~= nil, "Move & Size Now")
local function nowLine()
	for _, w in ipairs(P.pools.text or {}) do if w:IsShown() and (w.text:GetText() or ""):find("^Your bags now: ") then return w.text:GetText() end end
end
check(nowLine() == "Your bags now: bottom right, 620 wide and 560 tall.", "where they are now (" .. tostring(nowLine()) .. ")")
local row = QS.col.rows[at]
check(row and row:IsShown() and row.name:GetText() == "Place Your Bags" and row.value:GetText() == "Bottom right" and row.inset == QS.SUB_IN, "Your Setup: under Windows, Bottom right")
check(not row.guideLast and QS.col.rows[at + 1].guideLast and not QS.col.rows[at - 1].guideLast, "the guide runs on to it and on to Gamepad Setup, the last under Windows")   -- (by design since 2.5.0-beta28: Gamepad Setup after it)
local qsFocus = pad.focused
go.onClick(go); settle()
check(C:MovingSizing(V) and not P.frame:IsShown(), "Move & Size Now: the bags move and size, Quick Setup steps aside")   -- (by design since 2.5.0-beta20, Shweep on a handheld: Quick Setup steps aside while you move and size, and comes back on its step)
C:MoveSizeMove(-1500, 0)
tap("PAD1"); settle()
check(not C:MovingSizing() and nowLine() == "Your bags now: bottom left, 620 wide and 560 tall." and QS.col.rows[at].value:GetText() == "Bottom left", "A: back here, the line and Your Setup updated (" .. tostring(nowLine()) .. ")")
-- the bags closed: opened for it without the controller, closed again after
V:Hide(); settle()
pad.calls = {}
qsFocus = pad.focused
go.onClick(go); settle()
local nofocus = false
for _, s in ipairs(pad.calls) do if s:find(" nofocus", 1, true) then nofocus = true end end
check(f:IsShown() and C:MovingSizing(V) and not P.frame:IsShown(), "the bags opened for it, Quick Setup aside")   -- (by design since 2.5.0-beta20, Shweep on a handheld: Quick Setup steps aside while you move and size, and comes back on its step)
tap("PAD2"); settle()
check(n.Window.main.ctlNoFocus == nil and P.frame:IsShown() and QS.step == at and f:IsShown(), "B: Quick Setup back on its step, your bags beside it as whenever it opens")   -- (by design since 2.5.0-beta20, Shweep on a handheld: Quick Setup steps aside while you move and size, and comes back on its step)
-- the Controller UI switched off with Quick Setup open: the step goes, the step in hand stays
QS:Go(at + 2); settle()   -- (by design since 2.5.0-beta28: Sections two on, past Gamepad Setup)
pad.switch(false); settle()
check(#QS.STEPS == 15 and QS.STEPS[QS.step].key == "sections" and QS.count:GetText() == ("Step %d of 15"):format(at), "the Controller UI off: 15 steps, still on Sections")
check(not QS.col.byKey.place:IsShown() and QS.col.rows[at - 1].guideLast, "its line gone from Your Setup, Auto Size the last under Windows again")
pad.switch(true); C:Enable(); settle()
check(#QS.STEPS == 17 and QS.STEPS[QS.step].key == "sections", "on again: back, still on Sections")   -- (by design since 2.5.0-beta28)
P:Hide(); settle()

------------------------------------------------------------------------
-- 11. As written
------------------------------------------------------------------------
local src = slurp("BagSmith/Core/Controller.lua")
for _, fn in ipairs({ "MoveSizeStep", "MoveSizeMove", "MoveSizeResize", "MoveSizeEnd", "MoveSizeStart" }) do
	local body = src:match("function C:" .. fn .. "%(.-\nend")
	check(body and not body:find("CreateFrame", 1, true), fn .. " makes no frame (made once: MoveSizeFrames, MoveSizeButtons)")
end
check(src:find("if self.moveSize then return end   -- (2.5.0-beta12) Move & Size has the controller", 1, true), "BindKeys waits while it's on")
local cl = slurp("BagSmith/CHANGELOG.md"):match("## 2%.5%.0\n(.-)\n## 2%.4%.1") or ""
check(cl:gsub("\n  ", " "):find("Move & Size", 1, true) and cl:gsub("\n  ", " "):find("Place Your Bags", 1, true), "the changelog: Move & Size, and Quick Setup's Place Your Bags")
check(not cl:find("\226\128\148", 1, true), "no em dash in 2.5.0's notes")
