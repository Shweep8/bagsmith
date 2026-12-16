-- ======== 2.7.0-beta4: the chooser has the gamepad (the bags let go), and an icon on every entry of the item's menu ========
-- Shweep, on his first look at the chooser in the game (16 Dec, beta3, the Classic look): "this doesn't 'feel' good / the
-- main bag window is left in focus and the item selected with tool tip, but you are now in the Bind Window and anything
-- you press does actions there"; and of the icon ideas for the item's menu: "all those icons sound good and a red X is
-- preferred".
-- The game's own UI code, read first (Gethe/wow-ui-source, branch forever): its own bind screen takes the focus from the
-- window under it and gives it back on closing; a window handed over with nothing to select has the game hide its own
-- cursor; the flags its own screens set on themselves for this are not an addon's to set.
--   1. While the chooser is open it has the gamepad, and the bags have let go.
--   2. Nothing in it for the game's cursor, in either look; the game's own flags left alone.
--   3. Closing gives the bags the gamepad back, on the item.
--   4. No window says a trigger would go to it meanwhile.
--   5. The gamepad taken from it: it closes, with nothing changed.
--   6. A client that hands nothing over: as it was.
--   7. The item's menu: an icon on every entry.
--   8. The build.

local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local POTION, CLOTH, HEARTH, JERKY, KEY, BAG = 13446, 2589, 6948, 117, 11000, 14046
local FROST_NOVA = 122
local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function has(list, t) for _, x in ipairs(list) do if x == t then return true end end return false end
local FIRST = 181
local function storage(page, unit)
	if page < 1 or page > 3 or unit < 1 or unit > 32 or (unit >= 5 and unit <= 8) then return nil end
	local s = FIRST + 32 * (page - 1) + (unit - 1) - 4 * (page - 1)
	if unit >= 5 then s = s - 4 end
	return s
end

local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	if o.layout then dofile("tests/layout.lua").install(M) end
	local pad = dofile("tests/controller.lua")(M, { on = true })
	_G.ContainerFrameCombinedBags = CreateFrame("Frame", "ContainerFrameCombinedBags", ContainerFrameContainer)
	ContainerFrameCombinedBags:Hide()
	M.screen = {}
	_G.UIErrorsFrame = { AddMessage = function(_, msg) M.screen[#M.screen + 1] = msg end }
	M.sizes[0] = 16
	M.put(0, 1, { id = POTION, name = "Major Healing Potion", q = 1, count = 5, stack = 5, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 1000 })
	M.put(0, 2, { id = CLOTH, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	M.put(0, 3, { id = HEARTH, name = "Hearthstone", q = 1, count = 1, stack = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 0 })
	M.put(0, 4, { id = JERKY, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 6 })
	M.bar = { page = 1, slots = {}, calls = {}, usable = { [POTION] = true, [HEARTH] = true, [JERKY] = true }, down = {} }
	local bar = M.bar
	_G.Constants = _G.Constants or {}
	Constants.GamepadActionBarConstants = { NUM_STANDARD_PAGES_PER_GAMEPAD_ACTION_BAR_PAGE_UNIT = 3 }
	_G.GamepadActionBarBindingUtil = { GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID = function(page, unit) return storage(page, unit) end }
	_G.GamepadMainActionBarFrame = { PageUnit = { GetCurrentPage = function() return bar.page end } }
	local clear0, info0 = ClearCursor, GetCursorInfo
	_G.ClearCursor = function() bar.cursor = nil; if clear0 then return clear0() end end
	_G.GetCursorInfo = function() if bar.cursor then return bar.cursor[1], bar.cursor[2] end if info0 then return info0() end end
	C_Item.PickupItem = function(id) bar.cursor = { "item", id } end
	_G.C_Spell = _G.C_Spell or {}
	C_Spell.PickupSpell = function(id) bar.cursor = { "spell", id } end
	C_Spell.GetSpellName = function(id) return ({ [FROST_NOVA] = "Frost Nova", [6991] = "Feed Pet" })[id] end
	_G.GetActionInfo = function(slot) local a = bar.slots[slot]; if a then return a[1], a[2], a[3] end end
	_G.GetActionTexture = function(slot) local a = bar.slots[slot]; return a and ("icon-" .. a[1] .. "-" .. tostring(a[2])) or nil end
	_G.PlaceAction = function(slot)
		if M.combat or not bar.cursor then return end
		bar.cursor, bar.slots[slot] = bar.slots[slot], bar.cursor
	end
	_G.PickupAction = function(slot) if M.combat then return end bar.cursor, bar.slots[slot] = bar.slots[slot], nil end
	C_Item.IsUsableItem = function(id) return bar.usable[id] and true or false end
	C_Item.GetItemCount = function(id)
		local n = 0
		for _, slots in pairs(M.bags) do for _, it in pairs(slots) do if it.id == id then n = n + (it.count or 1) end end end
		return n
	end
	_G.IsKeyDown = function(key) return bar.down[key] and true or false end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local prof = { skin = o.skin or "modern", view = "icons", grp = "type" }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = prof }, whatsNewSeen = "9.9.9", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	n.Window:Show(); settle()
	return n, M, n.Window.main, settle, pad
end
local function itemBtn(V, id) for _, b in ipairs(V.used or {}) do if b.rec and b.rec.itemID == id and b:IsShown() then return b end end end
local function menuRow(n, text) for _, r in ipairs(n.menuFrame and n.menuFrame.rows or {}) do if r:IsShown() and r.text and r.text:GetText() == text then return r end end end
-- Y on an item: BagSmith's item menu
local function openMenu(n, V, pad, settle, id)
	local b = itemBtn(V, id)
	pad.select(V.frame, b); n.Controller:CursorChanged()
	pad.press("PAD4"); pad.release("PAD4"); settle()
	return b
end
local function openChooser(n, V, pad, settle, id)
	local b = openMenu(n, V, pad, settle, id or POTION)
	local row = menuRow(n, "Bind to Action Bar")
	if row then row:GetScript("OnClick")(row); settle() end
	return n.BindBar, b
end
local function tap(pad, key) pad.press(key); pad.release(key) end
local function slotsText(M) local t = {}; for s, a in pairs(M.bar.slots) do t[#t + 1] = s .. "=" .. a[1] .. ":" .. tostring(a[2]) end table.sort(t); return table.concat(t, ",") end
local function glowing(f) local face = f.ctlFace; return (face and face.ctlGlow and face.ctlGlow:IsShown()) and true or false end
local function isShown(pad, f) for _, x in ipairs(pad.shown) do if x == f then return true end end return false end
local function hintShown(view) for _, h in pairs(view.ctlHints or {}) do if h:IsShown() then return true end end return false end
-- the game's own rule for a frame its navigation passes over (SmartNavigation_IsFrameIgnored: the frame's own mark, or a
-- parent's, unless a parent says its mark stops with it)
local function ignoredByGame(frame)
	if not frame then return true end
	if frame.smartNavigationIgnored == true or frame.smartNavigationIgnoredDontPropagate == true then return true end
	local parent = frame.GetParent and frame:GetParent()
	if parent then
		if parent.smartNavigationIgnoredDontPropagate == true then return false end
		return ignoredByGame(parent)
	end
	return false
end
-- every frame under f the game's navigation could stop on (a button, a box for typing, a frame with a mouse script)
local function stopsUnder(f, out, depth)
	out, depth = out or {}, depth or 0
	if depth > 14 or not f.GetChildren then return out end
	for _, c in ipairs({ f:GetChildren() }) do
		local kind = c.GetObjectType and c:GetObjectType()
		local mouse = c.GetScript and (c:GetScript("OnMouseUp") or c:GetScript("OnMouseDown"))
		if kind == "Button" or kind == "EditBox" or mouse then out[#out + 1] = c end
		stopsUnder(c, out, depth + 1)
	end
	return out
end

------------------------------------------------------------------------
-- 1. While the chooser is open it has the gamepad, and the bags have let go
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local btn = itemBtn(V, POTION)
	pad.select(V.frame, btn); C:CursorChanged()
	GameTooltip:SetOwner(btn, "ANCHOR_RIGHT"); GameTooltip:Show()
	check(pad.focused == V.frame and pad.current == btn and V.ctlFocused == true and C.boundView == V and V.ctlPromptsShown and GameTooltip:IsShown(),
		"(setup) the bags have the gamepad: lit, the game's cursor on the potion, its tooltip up, the bags' strip under them")
	local at = #pad.calls
	local shows, show0 = 0, C.ShowStrip
	C.ShowStrip = function(self, fr, ...) if fr and fr.GetName and fr:GetName() == "BagSmithBindBar" then shows = shows + 1 end return show0(self, fr, ...) end
	local B = openChooser(n, V, pad, settle, POTION)
	C.ShowStrip = show0
	local f = B.frame
	check(B.st ~= nil and f and f:IsShown(), "Y, then 'Bind to Action Bar': the chooser opens")
	check(pad.focused == f and pad.active == f and isShown(pad, f), "the game is told, and gives it the gamepad: the game's focus is on the chooser")
	check(C.popupFocus == f and C:BindBarHasGamepad(f) and C:InBagSmith() and C.popups[f] == true and f.ctlOpen == true, "BagSmith knows the chooser has it")
	check(pad.popupReturn[f] == V.frame, "handed over as a window opened from the bags: the game will give the gamepad back to the bags")
	-- the order the game was told: the menu gone first (the bags have the gamepad again), then the chooser
	local hidMenu, shownChooser
	for i = at + 1, #pad.calls do
		if pad.calls[i] == "hidden BagSmithMenu" then hidMenu = i end
		if pad.calls[i] == "shown BagSmithBindBar popup" then shownChooser = i end
	end
	check(hidMenu and shownChooser and hidMenu < shownChooser, "the menu is gone before the chooser is handed over, so the chooser comes from the bags, not from the menu")
	-- what Shweep saw left behind in beta3
	check(pad.current == nil, "the game's cursor is off the item: nothing in the bags is selected")
	check(V.ctlFocused == false and not (V.ctlGlow and V.ctlGlow:IsShown()), "the bags are no longer lit as the window with the gamepad")
	check(not GameTooltip:IsShown(), "the item's tooltip is gone")
	check(C.boundView == nil and not V.ctlPromptsShown, "the bags' keys and strip are put away")
	check(glowing(f) and f.ctlFace and f.ctlFace.ctlFocused == true, "the chooser is lit instead, as BagSmith's other windows are while they have the gamepad")
	check(f.ctlStripShown and has(pad.prompts(f.ctlStrip), "PAD2 Back"), "its own strip under it (" .. table.concat(pad.prompts(f.ctlStrip), ", ") .. ")")
	check(f.ctlStrip and f.ctlStrip.shown == true and shows == 1, "the strip shown once, by the handover (" .. shows .. ")")
	-- the presses are still the chooser's
	tap(pad, "PADDUP"); settle()
	check(M.bar.slots[storage(1, 2)] and M.bar.slots[storage(1, 2)][2] == POTION and B.st and B.st.mode == "done",
		"a press is still the chooser's: D-pad Up puts the potion on that button (" .. slotsText(M) .. ")")
	check(pad.focused == f and pad.current == nil, "and it still has the gamepad, nothing selected")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Nothing in it for the game's cursor, in either look; the game's own flags left alone
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, V, settle, pad = boot({ skin = skin })
	local C = n.Controller
	local B = openChooser(n, V, pad, settle, POTION)
	local f = B.frame
	check(f.smartNavigationIgnored == true and pad.ignored[f] == true, skin .. ": the chooser is marked for the game's navigation to pass over, the game's own way (its children with it)")
	local stops = stopsUnder(f)
	local open = 0
	for _, c in ipairs(stops) do if not ignoredByGame(c) then open = open + 1 end end
	check(open == 0, skin .. ": nothing in it is a stop (" .. #stops .. " button(s) in it, " .. open .. " the game could stop on): with nothing to select the game puts its own cursor away")
	if skin == "classic" then
		local st = f.classicState
		check(st and st.close and #stops >= 1 and ignoredByGame(st.close), "classic: the frame's red X is in it, and passed over too")
	end
	check(f.ctlNoStops == true and f.SmartNavigationOnSelect == nil and f.ctlFollow == nil, skin .. ": BagSmith links nothing in it and doesn't look for its buttons again")
	local linked = 0
	for b in pairs(pad.links) do
		local p, d = b, 0
		while p and d < 20 do if p == f then linked = linked + 1; break end p = p.GetParent and p:GetParent(); d = d + 1 end
	end
	check(linked == 0, skin .. ": no links set on anything inside it")
	-- the flags the game's own screens set on themselves are not an addon's to set (the game reads them without a guard)
	check(rawget(f, "useCustomNavigation") == nil and rawget(f, "disableFrameFocusPagingWhenFocused") == nil and rawget(f, "skipFrameDeactivation") == nil
		and rawget(f, "dismissOnUnfocus") == nil and rawget(f, "returnToPlayerControl") == nil and rawget(f, "skipGamepadAutoFocus") == nil,
		skin .. ": none of the game's own focus flags is written on the chooser")
	check(type(f.SmartNavigationCloseHandler) == "function" and type(f.StartFocus) == "function" and type(f.EndFocus) == "function", skin .. ": only what the game calls on an addon's window: its Back, and its focus coming and going")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Closing gives the bags the gamepad back, on the item
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local function back(why)
		local f = n.BindBar.frame
		return n.BindBar.st == nil and not f:IsShown() and pad.focused == V.frame and pad.active == V.frame and not isShown(pad, f)
			and C.popupFocus == nil and C.popups[f] == nil and not f.ctlOpen and not glowing(f) and not f.ctlStripShown
			and V.ctlFocused == true and C.boundView == V and V.ctlPromptsShown and C.bindBar == nil
	end
	-- B while picking
	local B, btn = openChooser(n, V, pad, settle, POTION)
	tap(pad, "PAD2"); settle()
	check(back(), "B: the chooser closes; the bags have the gamepad again, lit, with their keys and strip")
	check(pad.current == btn, "and the game's cursor is back on the potion")
	check(next(M.bar.slots) == nil, "nothing was changed")
	-- placed, then A
	B, btn = openChooser(n, V, pad, settle, POTION)
	tap(pad, "PADDLEFT"); settle()
	check(B.st and B.st.mode == "done" and pad.focused == B.frame, "(setup) placed: the chooser still has the gamepad while it says where the potion went")
	tap(pad, "PAD1"); settle()
	check(back() and pad.current == btn, "A, Back to Bags: the same, on the potion")
	-- B through the game (a client whose presses reach the game first): the chooser's own Back
	B, btn = openChooser(n, V, pad, settle, POTION)
	check(pad.back(B.frame) == true, "B through the game is answered by the chooser")
	settle()
	check(back() and pad.current == btn, "and closes it: the bags, on the potion")
	-- a button that holds something: B through the game steps back to picking, and the chooser keeps the gamepad
	M.bar.slots[storage(1, 3)] = { "spell", FROST_NOVA }
	B, btn = openChooser(n, V, pad, settle, POTION)
	tap(pad, "PADDRIGHT"); settle()
	check(B.st and B.st.mode == "ask", "(setup) a button with Frost Nova on it: the chooser asks")
	check(pad.back(B.frame) == true and B.st and B.st.mode == "pick" and B.frame:IsShown() and pad.focused == B.frame, "B through the game: back to picking, still open, still with the gamepad")
	tap(pad, "PAD2"); settle()
	check(back(), "B again: closed, the bags have it")
	-- closed by anything else (Escape, the Classic X): the same handing back
	B, btn = openChooser(n, V, pad, settle, POTION)
	B.frame:Hide(); settle()
	check(back() and pad.current == btn, "hidden by anything else: the bags have the gamepad again, on the potion")
	-- combat starting: closed before the game locks, so the game is told at once
	B, btn = openChooser(n, V, pad, settle, POTION)
	pad.fight(true); settle()
	check(n.BindBar.st == nil and not B.frame:IsShown() and not isShown(pad, B.frame) and C.popups[B.frame] == nil, "combat starts: the chooser closes and the game is told it is gone")
	check(has(M.screen, n.BindBar.WORDS.COMBAT), "and says why")
	pad.fight(false); settle()
	if not V.frame:IsShown() then n.Window:Show(); settle() end   -- (the bags close when a fight starts, by their own setting)
	check(pad.focused == V.frame and C.boundView == V and C.bindBar == nil and V.ctlPromptsShown, "after the fight the bags have the gamepad, with their keys and strip")
	local again = openChooser(n, V, pad, settle, POTION)
	check(again.st ~= nil and pad.focused == again.frame and C.popupFocus == again.frame, "and the chooser opens with the gamepad again")
	tap(pad, "PAD2"); settle()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. No window says a trigger would go to it meanwhile
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	-- the bags' own pictures work (the game asks a window beside the focused one to show its LT or RT picture)
	V.frame:ShowLeftJumpHint()
	check(V.ctlHints and V.ctlHints.left and V.ctlHints.left:IsShown(), "(setup) asked by the game, the bags show its LT picture")
	V.frame:HideLeftJumpHint()
	check(not hintShown(V), "(setup) and put it away")
	local B = openChooser(n, V, pad, settle, POTION)
	local f = B.frame
	check(f.ctlNoJump == true, "the chooser keeps the triggers for itself")
	pad.refreshHints()
	check(not hintShown(V), "the game asks the bags, the window beside the chooser, for a trigger's picture: none shows (the triggers pick a box, they don't switch windows)")
	V.frame:ShowLeftJumpHint(); V.frame:ShowRightJumpHint(); V.frame:ShowFocusJumpHint()
	check(not hintShown(V), "however it is asked")
	-- held, a trigger lights its box and the bags stay as they are
	M.bar.down.PADLTRIGGER = true; pad.press("PADLTRIGGER"); settle()
	check(pad.focused == f and B:HeldSet() == 2 and not hintShown(V), "LT held: the chooser's own (the box for LT), the gamepad stays on it")
	M.bar.down.PADLTRIGGER = nil; pad.release("PADLTRIGGER"); settle()
	tap(pad, "PAD2"); settle()
	check(B.st == nil and pad.focused == V.frame, "(setup) closed")
	V.frame:ShowRightJumpHint()
	check(V.ctlHints.right and V.ctlHints.right:IsShown(), "closed: the bags answer the game's call again")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The gamepad taken from it: it closes, with nothing changed
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local B = openChooser(n, V, pad, settle, POTION)
	local f = B.frame
	-- another window opens and the game gives it the gamepad
	local other = CreateFrame("Frame", "SomeOtherWindow", UIParent); other:Show()
	pad.fcm:FrameShown(other)
	check(pad.focused == other and B.st ~= nil and B.st.leaving == true, "another window takes the gamepad: the chooser is told, and waits a moment (never inside the game's own change of focus)")
	check(not f.ctlStripShown and not glowing(f), "its strip and glow go at once")
	settle()
	check(B.st == nil and not f:IsShown() and not isShown(pad, f) and C.bindBar == nil, "then it closes")
	check(next(M.bar.slots) == nil, "with nothing changed")
	check(pad.focused == other and C.boundView == nil and not V.ctlPromptsShown and V.ctlFocused == false, "the other window keeps the gamepad: the bags are not given keys behind its back")
	local idle = pad.kept.PAD1
	tap(pad, "PAD1"); settle()
	check(next(M.bar.slots) == nil and B.st == nil, "and a press now is no longer the chooser's")
	pad.fcm:FrameHidden(other); other:Hide(); settle()
	check(pad.focused == V.frame and C.boundView == V and V.ctlPromptsShown, "that window closed: the bags have the gamepad as ever")
	-- taken and given back within the same moment: it stays
	B = openChooser(n, V, pad, settle, POTION)
	f = B.frame
	f:EndFocus(); f:StartFocus()
	settle()
	check(B.st ~= nil and f:IsShown() and C.popupFocus == f and f.ctlStripShown and glowing(f) and B.st.leaving == nil, "the gamepad taken and given straight back: the chooser stays open, lit, with its strip")
	-- the player goes back to their character (the game leaves its windows): the game ends the chooser's focus
	f:EndFocus()
	settle()
	check(B.st == nil and not f:IsShown() and next(M.bar.slots) == nil, "the game leaves the chooser (back to the character): it closes, nothing changed")
	-- told twice in one moment: one close
	B = openChooser(n, V, pad, settle, POTION)
	f = B.frame
	local timers = 0
	local after0 = C_Timer.After
	C_Timer.After = function(t, fn) timers = timers + 1; return after0(t, fn) end
	f:EndFocus(); f:EndFocus()
	C_Timer.After = after0
	check(timers == 1, "told twice in one moment: it waits once (" .. timers .. ")")
	settle()
	check(B.st == nil and (n.errors or 0) == 0, "and closes once, with no errors")
end

------------------------------------------------------------------------
-- 6. A client that hands nothing over: as it was
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local btn = itemBtn(V, POTION)
	local shown0, popup0 = pad.fcm.FrameShown, pad.fcm.HandlePopupShown
	openMenu(n, V, pad, settle, POTION)
	local row = menuRow(n, "Bind to Action Bar")
	-- the game takes no pop-up from an addon here
	n.menuFrame:Hide(); settle()
	pad.fcm.HandlePopupShown, pad.fcm.FrameShown = nil, nil
	local B = n.BindBar
	check(B:Open(btn.rec, V) == true and B.st ~= nil and B.frame:IsShown(), "the game takes no window from BagSmith: the chooser opens all the same")
	local f = B.frame
	check(not C:BindBarHasGamepad(f) and f.ctlStripShown and has(pad.prompts(f.ctlStrip), "PAD2 Back"), "its strip is shown by the chooser itself")
	check(not GameTooltip:IsShown() and C.boundView == nil and not V.ctlPromptsShown, "the item's tooltip is hidden and the bags' keys and strip put away, as before")
	tap(pad, "PADDUP"); settle()
	check(M.bar.slots[storage(1, 2)] and M.bar.slots[storage(1, 2)][2] == POTION, "its presses work as before")
	tap(pad, "PAD1"); settle()
	check(B.st == nil and not f:IsShown() and C.bindBar == nil and C.boundView == V and V.ctlPromptsShown, "closed: the bags have their keys and strip again")
	pad.fcm.FrameShown, pad.fcm.HandlePopupShown = shown0, popup0
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. The item's menu: an icon on every entry
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot({ layout = true })
	local C, S = n.Controller, n.SectionsUI or n.Sections
	local RED = S.DESTROY_COLOR
	local function near(a, b) return math.abs((a or -99) - b) < 0.01 end
	local function tint(r) local c = r.icon.color or {}; return c[1], c[2], c[3] end
	local function iconOf(text) local r = menuRow(n, text); return r, r and r.icon:IsShown() and r.icon.texture or nil end
	check(type(S.ICONS) == "table" and S.ICONS.bind == MEDIA .. "ui-controller.tga" and S.ICONS.split == MEDIA .. "ui-merge-off.tga"
		and S.ICONS.sections == MEDIA .. "ui-set-sections.tga" and S.ICONS.feed == MEDIA .. "ui-paw.tga" and S.ICONS.swap == MEDIA .. "ui-bagbar.tga"
		and S.ICONS.key == MEDIA .. "ui-key.tga" and S.ICONS.gearSet == MEDIA .. "ui-sword-shield.tga" and S.ICONS.destroy == MEDIA .. "ui-close.tga",
		"Shweep's picks: the gamepad, two separate squares, Settings' Sections icon, a pawprint, the bag bar's mark, the key, the sword and shield, an X")
	check(n.BindBar.ICON == S.ICONS.bind, "Bind to Action Bar's own icon is the gamepad")
	for key, path in pairs(S.ICONS) do
		local file = "BagSmith/Media/" .. path:match("([^\\]+)$")
		local fh = io.open(file, "rb")
		check(fh ~= nil, key .. ": the picture is in the addon (" .. file .. ")")
		if fh then fh:close() end
	end
	-- Y on a stack of potions
	openMenu(n, V, pad, settle, POTION)
	local r, tex = iconOf("Bind to Action Bar")
	check(r and tex == S.ICONS.bind and near(r.icon:GetWidth(), 14) and near(r.icon:GetHeight(), 14), "Bind to Action Bar: the gamepad, at the menu's own icon size")
	r, tex = iconOf("Split Stack")
	check(r and tex == S.ICONS.split, "Split Stack: two separate squares")
	r, tex = iconOf("Move to Section")
	check(r and tex == S.ICONS.sections and r.subArrow and r.subArrow:IsShown() and r.value and r.value:IsShown(), "Move to Section: Settings' Sections icon, with its section and its arrow as before")
	r, tex = iconOf("Destroy")
	local cr, cg, cb = tint(r)
	check(r and tex == S.ICONS.destroy and near(cr, RED[1]) and near(cg, RED[2]) and near(cb, RED[3]), "Destroy: an X in the entry's own red")
	local plain = menuRow(n, "Favorite")
	check(plain and plain.icon:IsShown() and plain.icon.texture == MEDIA .. "ui-star.tga", "the icons the menu had are as they were (Favorite's star)")
	local missing = {}
	for _, row in ipairs(n.menuFrame.rows) do
		if row:IsShown() and row.fn and not row.icon:IsShown() then missing[#missing + 1] = tostring(row.text:GetText()) end
	end
	check(#missing == 0, "every entry of the menu that does something has an icon (" .. (#missing == 0 and "all" or "missing: " .. table.concat(missing, ", ")) .. ")")
	n.menuFrame:Hide(); settle()
	-- in combat the greyed entry keeps its icon, greyed with its words
	local skin = n.Skins:Current()
	M.combat = true
	local entry = n.BindBar:MenuEntry(itemBtn(V, POTION).rec, itemBtn(V, POTION))
	M.combat = false
	check(entry and entry.disabled and entry.icon == S.ICONS.bind and entry.text == n.BindBar.WORDS.ENTRY_COMBAT, "in combat: the greyed entry has the gamepad too")
	n.ShowMenu({ { text = "Name", title = true }, entry, { text = "Mark as Junk", icon = MEDIA .. "ui-pouch.tga", disabled = true }, { text = "Other", icon = MEDIA .. "ui-star.tga", onClick = function() end } }, V.frame)
	settle()
	r = menuRow(n, n.BindBar.WORDS.ENTRY_COMBAT)
	cr, cg, cb = tint(r)
	check(r and near(cr, skin.muted[1]) and near(cg, skin.muted[2]) and near(cb, skin.muted[3]), "a greyed entry's icon is greyed with its words")
	r = menuRow(n, "Other")
	cr, cg, cb = tint(r)
	check(r and near(cr, 0.9) and near(cg, 0.88) and near(cb, 0.82), "an entry that can be chosen keeps the menu's usual icon color")
	n.menuFrame:Hide(); settle()
	-- a hunter's pet food
	local realClass, realExists, realDead = _G.UnitClass, _G.UnitExists, _G.UnitIsDead
	_G.UnitClass = function() return "Hunter", "HUNTER" end
	_G.UnitExists = function(u) return u == "pet" end
	_G.UnitIsDead = function() return false end
	openMenu(n, V, pad, settle, JERKY)
	r, tex = iconOf("Feed Pet")
	check(r and tex == S.ICONS.feed and r.macro ~= nil, "Feed Pet (a hunter, the pet out, some jerky): a pawprint, and it still feeds the pet")
	n.menuFrame:Hide(); settle()
	_G.UnitClass, _G.UnitExists, _G.UnitIsDead = realClass, realExists, realDead
	-- the note on a key, the gear set's line, a bag to swap in: the rows drawn
	local realSets, realOffer = n.GearSets.SetsOf, n.SwapHint.CanOfferFor
	n.GearSets.SetsOf = function() return { "Tank" } end
	n.SwapHint.CanOfferFor = function() return true end
	S:ItemMenu({ itemID = KEY, name = "Shadowforge Key", quality = 2, ownCat = "Keys", bag = 0, slot = 9 }, V.frame)
	settle()
	r, tex = iconOf(S.KEY_NOTE)
	cr, cg, cb = tint(r)
	check(r and tex == S.ICONS.key and near(r.icon:GetWidth(), 7) and near(r.icon:GetHeight(), 14), "a key's note: the key, tall and narrow as it is drawn (7 by 14)")
	check(near(cr, skin.muted[1]) and near(cg, skin.muted[2]) and near(cb, skin.muted[3]), "greyed, as the note is")
	check(near(r.icon:GetLeft() - r:GetLeft(), 6 + (14 - 7) / 2), "in the middle of the place a square icon takes")
	r, tex = iconOf("In gear set Tank")
	check(r and tex == S.ICONS.gearSet and near(r.icon:GetWidth(), 14), "In gear set: the Gear Sets button's sword and shield")
	r, tex = iconOf(n.SwapHint.MENU_ENTRY)
	check(r and tex == S.ICONS.swap and near(r.icon:GetWidth(), 16) and near(r.icon:GetHeight(), 4), "Swap In For...: the bag bar's mark, wide and low as it is drawn (16 by 4)")
	check(near(r.icon:GetLeft() - r:GetLeft(), 6 + (14 - 16) / 2), "in the middle of the same place")
	n.GearSets.SetsOf, n.SwapHint.CanOfferFor = realSets, realOffer
	n.menuFrame:Hide(); settle()
	-- a row that wore a picture with a shape of its own wears a square one again
	n.ShowMenu({ { text = "Name", title = true }, { text = "First", icon = S.ICONS.key, iconSize = S.ICON_SIZES.key, onClick = function() end } }, V.frame); settle()
	local row2 = menuRow(n, "First")
	check(near(row2.icon:GetWidth(), 7), "(setup) a row with the key")
	n.menuFrame:Hide(); settle()
	n.ShowMenu({ { text = "Name", title = true }, { text = "Second", icon = MEDIA .. "ui-star.tga", onClick = function() end } }, V.frame); settle()
	local row3 = menuRow(n, "Second")
	check(row3 == row2 and near(row3.icon:GetWidth(), 14) and near(row3.icon:GetHeight(), 14) and near(row3.icon:GetLeft() - row3:GetLeft(), 6), "the same row reused for a square icon: square again, in its usual place")
	n.menuFrame:Hide(); settle()
	-- the mouse's menu (Alt+click) has them too
	S:ItemMenu(itemBtn(V, CLOTH).rec, itemBtn(V, CLOTH)); settle()
	r, tex = iconOf("Move to Section")
	check(r and tex == S.ICONS.sections and not menuRow(n, "Destroy") and not menuRow(n, "Split Stack"), "the mouse's menu: Move to Section has its icon too (Split Stack and Destroy are the gamepad's entries)")
	n.menuFrame:Hide(); settle()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 8. The build
------------------------------------------------------------------------
do
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.7%.0%-beta[4-9]") or toc:find("\n## Version: 2%.7%.0%-beta%d%d") or toc:find("\n## Version: 2%.7%.%d+\n") or toc:find("\n## Version: 2%.7%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[8-9]") or toc:find("## Version: [3-9]%."), "the version: 2.7.0-beta4 or later")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
	local ctl = readAll("BagSmith/Core/Controller.lua")
	check(ctl:find("function C:BindBarShown(f)", 1, true) and ctl:find("SmartNavigation_MarkFrameIgnored, f)", 1, true) and ctl:find("self:PopupOpened(f, nil)", 1, true), "the chooser is handed over the way BagSmith's other windows are, with nothing to stop on")
	-- nothing writes the game's own focus flags, anywhere in the addon
	for _, file in ipairs({ "Core/Controller.lua", "Frames/BindBar.lua" }) do
		local src = readAll("BagSmith/" .. file)
		local code = {}
		for line in src:gmatch("[^\n]+") do code[#code + 1] = (line:gsub("%-%-.*$", "")) end
		local body = table.concat(code, "\n")
		check(not body:find("useCustomNavigation", 1, true) and not body:find("disableFrameFocusPagingWhenFocused", 1, true) and not body:find("UseCustomNavigation", 1, true)
			and not body:find("DisableFrameFocusPagingWhenFocused", 1, true), file .. ": the game's own focus flags are named only in its notes, never set or called")
	end
	local log = readAll("BagSmith/CHANGELOG.md")
	local top = log:sub(1, (log:find("\n## 2%.6%.0\n") or #log))
	local flat = top:gsub("\n  ", " ")
	check((top:find("^## 2%.7%.0\n") or top:find("\n## 2%.7%.0\n")) and flat:find("\n- Every entry in an item's menu has its own icon now", 1, true) ~= nil, "the changelog's 2.7.0 says the menu's entries have icons")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
	check(not top:find("\226\128\148", 1, true), "no em dash in it")
end
