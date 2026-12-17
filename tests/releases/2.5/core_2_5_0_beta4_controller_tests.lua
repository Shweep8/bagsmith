-- ======== 2.5.0-beta4: controller support, the choice kept, B, pop-ups, windows, List view, the Controller card ========
-- Shweep on beta3 (9 Dec): "swapping from list to icons view, where it is focused seems to get lost for a bit till you
-- move focus"; B cancelling a spell waiting for an item first ("including what you suggested at end for B on
-- controller"); then "build": Filters and the yes/no question with the controller, moving between the bank and the bags
-- (the game's own triggers, with its hints on BagSmith's windows), List view (the row's small buttons passed over, the
-- choice counting as a hover), and Settings' Controller card (Core/Controller.lua: Link, Back, WatchPopup, PopupOpened,
-- the jump hints, HasFocus, PassInner; Frames/SettingsPanel.lua: the card and MiniNote's color).

local function boot(prof)
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	for i = 1, 5 do M.put(0, i, { id = 3000 + i, name = "Cloth" .. i, q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 }) end
	M.put(0, 6, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	M.put(0, 7, { id = 2589, name = "Linen Bandage", q = 1, count = 3, stack = 20, class = 0, subclass = 8, type = "Consumable", sub = "Bandage", price = 5 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 4 do M.runTimers() end
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function blocked(pad) for _, c in ipairs(pad.calls) do if c:find("^BLOCKED") then return c end end end
local function shownIn(pad, f) for _, x in ipairs(pad.shown) do if x == f then return true end end return false end
local function logged(pad, s) for _, c in ipairs(pad.calls) do if c == s then return true end end return false end

------------------------------------------------------------------------
-- 1. The choice stays where you pressed; the item chosen stays in view
------------------------------------------------------------------------
local n, M, pad = boot()
local C, V = n.Controller, n.Window.main
pad.select(V.frame, V.btnViewIcon)
V.btnViewIcon:GetScript("OnClick")(V.btnViewIcon, "LeftButton")
settle(M)
check(V:Pref("view") == "list" and pad.current == V.btnViewIcon, "List / Icons pressed: the view changes and the choice stays on the button (it used to jump to the first item)")
V.btnViewIcon:GetScript("OnClick")(V.btnViewIcon, "LeftButton")
settle(M)
check(V:Pref("view") == "icons" and pad.current == V.btnViewIcon, "and back to Icons: still on the button")
-- an item chosen, out of sight after a redraw: brought back into view
local heads = C:SectionHeads(V)
local lastHead = heads[#heads].b
local far
for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.inLane == lastHead.laneId then far = b end end
pad.select(V.frame, far)
V.scroll.h = 30
V.ScrollRange = function() return 1000 end
V.scroll:SetVerticalScroll(0)
n:RefreshViews(true); settle(M)
local _, y, _, h = C.Place(far)
check(V.scroll:GetVerticalScroll() > 0 and y + h <= V.scroll:GetVerticalScroll() + 30, "an item chosen, scrolled away by a redraw: brought back into view")
V.ScrollRange = nil; V.scroll.h = nil

------------------------------------------------------------------------
-- 2. B: a spell waiting for an item is cancelled first
------------------------------------------------------------------------
-- (by design since 2.5.0-beta7: the game's own secure "stop" cancels it, B bound to it while the spell waits; BagSmith's
-- B no longer calls SpellStopTargeting itself: core_2_5_0_beta7_tests.lua)
pad.targeting = true
M.fire("CURRENT_SPELL_CAST_CHANGED")
check(pad.back(V.frame) == true and V.frame:IsShown() and not logged(pad, "SpellStopTargeting"), "a spell waiting for an item: B leaves the bags open, and BagSmith doesn't stop the spell itself")
check(pad.bindings.PAD2 and pad.bindings.PAD2.name == C.STOP_BUTTON, "(B is the game's own stop while it waits)")
pad.targeting = nil
M.fire("CURRENT_SPELL_CAST_CHANGED")

------------------------------------------------------------------------
-- 3. The yes/no question and Filters, with the controller
------------------------------------------------------------------------
local yes
pad.calls = {}
n.Confirm(nil, "Delete the section \"Shelf\"?", function() yes = true end)
local q = n.Popups.confirm
check(q:IsShown() and q.ctlOpen and logged(pad, "shown BagSmithConfirm popup") and pad.focused == q, "the question: handed to the controller as a pop-up")
check(pad.current == q.no, "it starts on Cancel")
pad.back(q)
check(not q:IsShown() and not yes and pad.focused == V.frame, "B: cancelled, back on the bags")
n.Confirm(nil, "Sure?", function() yes = true end)
q.yes:GetScript("OnClick")(q.yes, "LeftButton")
check(yes and not q:IsShown() and not shownIn(pad, q), "Yes: done, and the game is told it's gone")
-- the controller elsewhere: the question is the mouse's
C:UnbindKeys(); C.boundView = nil
n.Confirm(nil, "Sure?", function() end)
check(q:IsShown() and not q.ctlOpen, "the controller elsewhere: left to the mouse")
q:Hide(); C:BindKeys(V)
-- Filters
n.Popups:ToggleFilters(V)
local f = n.Popups.filters and n.Popups.filters[V]
check(f and f:IsShown() and f.ctlOpen and pad.focused == f, "Filters: handed to the controller")
check(pad.current == f.checks[1], "it starts on its first choice")
-- (by design since 2.5.0-beta10: typing came; A on it opens BagSmith's keyboard)
check(not pad.ignored[f.search] and f.search.OnSmartNavClick ~= nil, "its search box is a stop: A opens the keyboard")
pad.back(f)
check(not f:IsShown() and pad.focused == V.frame, "B: closed, back on the bags")
-- a fight with the question open
n.Confirm(nil, "Sure?", function() yes = "fight" end)
pad.calls = {}
pad.fight(true); settle(M)
check(not q:IsShown() and not shownIn(pad, q) and yes ~= "fight" and not blocked(pad), "a fight starts: the question is cancelled before the game's lock, nothing refused")
pad.fight(false); settle(M)
n.Window:Show(); settle(M)

------------------------------------------------------------------------
-- 4. Moving between windows: the game's triggers, its hints on BagSmith's windows, a prompt
------------------------------------------------------------------------
check(type(V.frame.ShowRightJumpHint) == "function" and type(V.frame.HideLeftJumpHint) == "function" and type(V.frame.ShowFocusJumpHint) == "function", "the game finds the hint calls it makes on a window")
V.frame.ShowRightJumpHint()
local hint = V.ctlHints.right
check(hint and hint:IsShown(), "a hint shown when the game asks")
local p1 = hint.points[1]
check(p1 and p1[1] == "CENTER" and p1[2] == V.frame and p1[3] == "BOTTOM" and p1[4] == 0, "at the middle of the window's bottom edge, as the game's own windows have it")
V.frame.HideRightJumpHint()
check(not hint:IsShown(), "and hidden when it asks")
local ft = V.ctlPrompts
local function shows(label) for _, s in ipairs(pad.prompts(ft)) do if s:find(label, 1, true) then return true end end return false end
check(not shows("Switch Window"), "the bags alone: no Switch Window prompt")
local other = CreateFrame("Frame", "OtherWindow", UIParent)
pad.shown[#pad.shown + 1] = other
check(shows("PADLTRIGGER/PADRTRIGGER Switch Window"), "another window open: the triggers' prompt, Switch Window")
for i, x in ipairs(pad.shown) do if x == other then table.remove(pad.shown, i) end end
check((n.errors or 0) == 0, "no errors")
do
	local n2, M2 = boot({ tabStyle = "text", tabPosition = "bottom", tabBottom = "below", tabsCollapsible = true, tabsFolded = true })
	local V2 = n2.Window.main
	check(V2.tabsHandleAt == "bottom" and V2.tabHandle:IsShown(), "(setup) the tabs folded to their handle at the bottom")
	V2.frame.ShowLeftJumpHint()
	local q2 = V2.ctlHints.left.points[1]
	check(q2 and q2[4] > 0, "the hint sits beside the handle, not over it")
	check((n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. List view: the row is what the controller stops on; the choice counts as a hover
------------------------------------------------------------------------
do
	local n3, M3, pad3 = boot({ view = "list" })
	local C3, V3 = n3.Controller, n3.Window.main
	local rowA, rowB
	for _, b in ipairs(V3.used) do
		if b:IsShown() and b.rec and b.kebab then if not rowA then rowA = b elseif not rowB then rowB = b end end
	end
	check(rowA and rowB, "(setup) List view rows with their dots")
	check(pad3.ignored[rowA.kebab] == true, "a row's dots are passed over (More Actions does what they do)")
	local cell
	for _, c in ipairs({ rowA:GetChildren() }) do if c ~= rowA.kebab and c:GetObjectType() == "Button" then cell = c end end
	check(not cell or pad3.ignored[cell] == true, "and its other small buttons")
	-- a section header's own small buttons (Clear Recent, say) stay within reach
	local hdr
	for _, b in ipairs(V3.used) do if b:IsShown() and not b.rec and b.laneId ~= nil then hdr = b; break end end
	local hb = CreateFrame("Button", nil, hdr)
	hb.kind = "Button"
	n3:RefreshViews(true); settle(M3)
	check(hdr and not pad3.ignored[hb], "a header's own small button is not passed over")
	pad3.select(V3.frame, rowA)
	check(rowA.kebab:GetAlpha() == 0.85, "the row chosen: its dots light up as on a hover")
	pad3.select(V3.frame, rowB)
	check(rowA.kebab:GetAlpha() == 0.35 and rowB.kebab:GetAlpha() == 0.85, "another chosen: the first dims again")
	-- Brighten on Mouseover: the window with the controller counts as pointed at
	n3.db.fadeMoving, n3.db.movingHover, n3.db.movingAlpha = true, true, 0.5
	n3.moving = true
	n3:ApplyCombatFade(false)
	check(V3.frame:GetAlpha() == 1, "moving, faded windows: the bags with the controller stay bright")
	pad3.press("PAD4")   -- (Y on the chosen row: the menu takes the controller)
	n3:ApplyCombatFade(false)
	check(n3.menuFrame:IsShown() and V3.frame:GetAlpha() == 0.5, "the controller in the menu: the bags fade as any window")
	n3.menuFrame:Hide()
	n3.moving = false
	check((n3.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. Settings > Windows > Controller
------------------------------------------------------------------------
do
	local n4, M4 = boot()
	local P = n4.SettingsPanel
	local function more(title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
	P:Show(); M4.runTimers(); P:ShowPage("window"); M4.runTimers()
	local card = more("Gamepad")   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")
	check(card and card.summary == "Controller UI is on", "the Gamepad card on Windows: its line says the Controller UI is on")
	P:OpenMore("window/Gamepad", true); P:Refresh(); M4.runTimers()   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")
	local cmds = {}
	for _, w in ipairs(P.pools.cmd or {}) do if w:IsShown() then cmds[#cmds + 1] = w.cmd.text end end
	check(table.concat(cmds, ",") == "Select,Use,More Actions,Shoulders,Triggers,Back,View", "what each button does, by name (" .. table.concat(cmds, ",") .. ")")   -- (by design since 2.7.1-beta2, Shweep: "add a View line to the Gamepad card")
	local note
	for _, w in ipairs(P.pools.mininote or {}) do if w:IsShown() and w.label == "In Combat" then note = w end end   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
	local L = n4.SettingsPanel.CONTROLLER_COLOR
	check(note and note.title.textColor[1] == L[1] and note.title.textColor[3] == L[3], "the fight rule in a soft lavender note")
	check(note and tostring(note.icon.texture):find("ui%-controller%.tga$"), "with a controller picture")
	check(note and note.text.text == n4.Controller.COMBAT_NOTE, "its words: the rule players read in chat")
	-- found by searching either word
	for _, word in ipairs({ "controller", "gamepad" }) do
		P:SetQuery(word); M4.runTimers()
		local found, said = false, false
		for _, h in ipairs(P.pools.head or {}) do if h:IsShown() and tostring(h.text and h.text.text):find("Gamepad", 1, true) then found = true end end   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")
		for _, w in ipairs(P.pools.cmd or {}) do if w:IsShown() and w.cmd.text == "More Actions" then said = true end end
		check(found and said, "a search for \"" .. word .. "\" finds the card, with what the buttons do")
	end
	P:SetQuery(""); M4.runTimers()
	-- the Controller UI switched off: the card's line says so
	_G.InputUtil.IsGamepadUIEnabled = function() return false end
	P:Refresh(); M4.runTimers()
	card = more("Gamepad")   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")
	check(card and card.summary == "Controller UI is off", "the Controller UI off: the card's line says so")
	check((n4.errors or 0) == 0, "no errors")
end
