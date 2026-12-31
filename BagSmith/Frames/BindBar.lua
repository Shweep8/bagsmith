--[[
	BagSmith - Frames/BindBar.lua (2.7.0-beta1)
	Bind to Action Bar, with a gamepad (Shweep: "let's make this 2.7 a special holiday surprise update for gamepad
	users"; the name, "Bind to Action Bar", and the words are his).

	Y on an item you can use, then 'Bind to Action Bar' (Frames/SectionsUI.lua, the item menu's gamepad entries):
	a chooser opens over the bags showing one page of the gamepad's action bar, all of it at once. The page is four
	sets of eight buttons, each two diamonds (the D-pad, then the face buttons): the buttons on their own, with the
	left trigger held, with the right trigger held, with both. Every button shows what it holds now, a free one its
	own name, and each set says how many are free. Press the button you want the item on, holding the triggers you
	want, and it is there: the same press that will use it afterwards.

	- A free button takes the item at once. Then: where it went and how to use it, A back to the bags, X to undo.
	- A button that holds something changes nothing until answered: what is on it, A to replace, B to pick another.
	- The four face buttons on their own are the game's (interact, inspect, back, jump): X, Y or A alone only says
	  so, B alone is Back.
	- The shoulders turn the page (three pages); it opens on the page the bar shows.
	- Never in combat: the entry is greyed then, and combat starting closes the chooser with nothing changed.

	Why BagSmith draws its own: the game's own screen for this can only be started from the game's own bags (started
	from an addon's menu the game blocked its gamepad bars until a /reload: 2.5.0-beta16). Putting an action on a bar
	button is something an addon may do out of combat, so the chooser is BagSmith's and the placing is three plain
	calls (pick the item up by its ID, place it on the button, drop what came off). Checked in the game by Shweep on
	15 Dec: placed, and put back, with no blocked action; the triggers read as held, and a press reached BagSmith with
	a trigger held.

	Read from the game's own UI code, as facts (its names, none of its code): a button's storage number comes from
	GamepadActionBarBindingUtil.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID(page, 1..32), which gives nothing
	for the four reserved ones (5 to 8); the page shown is GamepadMainActionBarFrame.PageUnit:GetCurrentPage(); the
	triggers are the bindings GAMEPADLEFTMOD and GAMEPADRIGHTMOD and the eight buttons GAMEPADACTIONBUTTON1 to 8
	(1 to 4 the D-pad's left, up, right, down; 5 to 8 the face buttons' left, up, right, down). BagSmith only calls
	those and reads what they return: it writes nothing on the game's frames or tables.

	The gamepad's side of it (who has the presses, the keys as bindings too, the strip) is in Core/Controller.lua
	(C:BindBarStart, C:BindBarEnd; "bb" in C:ShoulderUse), as Move & Size's is.

	(2.7.0-beta4, Shweep on beta3: "this doesn't 'feel' good / the main bag window is left in focus and the item
	selected with tool tip, but you are now in the Bind Window and anything you press does actions there") The
	chooser has the gamepad now, and the bags don't: it is handed to the game as BagSmith's other windows are
	(C:BindBarShown), lit while it has the gamepad, and holds nothing for the game's cursor, so the game puts its
	cursor away. The bags lose their glow, the cursor on the item and the item's tooltip while it is open, and get
	them back on that item when it closes. If the game takes the gamepad from it (another window opened, or the
	player went back to their character) it closes, with nothing changed (B:LostFocus).
--]]
local ADDON, ns = ...
ns.filesRead = ns.filesRead or {}; ns.filesRead["Frames/BindBar.lua"] = true   -- this file was read: Core/Init.lua's load check
local L = ns.L
local Skins = ns.Skins
local B = {}
ns.BindBar = B

-- Shweep's words (15 Dec), numbered as he settled them; the button names in them are the player's own
B.WORDS = {
	ENTRY = L["Bind to Action Bar"],
	ENTRY_COMBAT = L["Bind to Action Bar (not in combat)"],
	TITLE = L["Bind to Action Bar"],
	IN_BAGS = L["%d in your bags"],
	PRESS = L["Press the button you want it on."],
	HOLD = L["Hold %s, %s or both for more buttons."],
	SET_PLAIN = L["No Triggers"], SET_HOLD = L["Hold %s"], SET_BOTH = L["Hold Both %s and %s"],   -- (2.7.0-beta3, Shweep: "No Triggers | Hold Both LT and RT / Hold LT | Hold RT")
	FREE = L["%d free"], FULL = "full",
	-- (2.7.0-beta5, Shweep on beta4 in the game, both looks: "The way we display the explanation for locked ones, I kind
	-- of feel like a clearly seen key in the window would be better than the words under them") The key's words, beside
	-- a lock like the buttons'; "The game reserves these four" under the first box is gone.
	KEY_LOCK = L["Reserved by the game"],
	PAGE = L["Page"],
	ALREADY = L["Already on %s"],
	RESERVED_PRESS = L["The game reserves these buttons for itself. Hold %s or %s and press again."],
	DONE = L["Done."], DONE_ON = L["%s is on %s."],
	USE_PLAIN = L["Press %s to use it, any time."],
	USE_HOLD = L["Hold %s and press %s to use it, any time."],
	USE_BOTH = L["Hold %s and %s and press %s to use it, any time."],
	TO_BAGS = L["Back to Bags"], UNDO = L["Undo"],
	TAKEN_BACK_FREE = L["Taken back. %s is free again."],
	TAKEN_BACK = L["Taken back. %s is on %s again."],
	HAS = L["%s has %s on it."],
	REPLACE_Q = L["Replace it with %s?"],
	KEEP_SPELL = L["%s stays in your spellbook, so you can put it back any time."],
	KEEP_ITEM = L["%s stays in your bags, so you can put it back any time."],
	KEEP_MACRO = L["Your macro is still saved, so you can put it back any time."],
	KEEP_OTHER = L["You can put it back any time."],
	REPLACE = L["Replace"], PICK_ANOTHER = L["Pick Another Button"],
	COMBAT = L["Combat started, so nothing was changed. Try again once combat ends."],
	CORNER = "%s + %s", CORNER_OWN = L["The game's own"],   -- (2.7.0-beta3) the two corner spots, as the mock he liked
	REFUSED = L["The game wouldn't put it there, so nothing was changed."],
	GONE = L["That item is no longer in your bags."],
	SOMETHING = "something",
}
local W = B.WORDS
B.DONE_COLOR = "8fe07f"

------------------------------------------------------------------------
-- The game's side: read, and three plain calls
------------------------------------------------------------------------
local function util()
	local U = rawget(_G, "GamepadActionBarBindingUtil")
	return type(U) == "table" and U or nil
end
-- everything it needs is there (a client without the gamepad's bars: no entry)
function B:Available()
	local U = util()
	return (U ~= nil and type(U.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID) == "function"
		and type(PlaceAction) == "function" and type(PickupAction) == "function" and type(GetActionInfo) == "function"
		and type(ClearCursor) == "function" and type(GetCursorInfo) == "function"
		and C_Item ~= nil and type(C_Item.PickupItem) == "function") and true or false
end
B.SETS, B.PER_SET = 4, 8          -- a page: four sets of eight buttons
B.RESERVED_FROM, B.RESERVED = 5, 4   -- the game's own four: the face buttons with no trigger
function B:Pages()
	local K = Constants and Constants.GamepadActionBarConstants
	local n = type(K) == "table" and K.NUM_STANDARD_PAGES_PER_GAMEPAD_ACTION_BAR_PAGE_UNIT
	return (type(n) == "number" and n >= 1) and n or 3
end
-- the page the game's bar shows now (a special page, or none: the first)
function B:GamePage()
	local F = rawget(_G, "GamepadMainActionBarFrame")
	local U = type(F) == "table" and F.PageUnit or nil
	if type(U) == "table" and type(U.GetCurrentPage) == "function" then
		local ok, p = pcall(U.GetCurrentPage, U)
		if ok and type(p) == "number" and p >= 1 and p <= self:Pages() then return p end
	end
	return 1
end
function B:IsReserved(unit) return unit >= B.RESERVED_FROM and unit < B.RESERVED_FROM + B.RESERVED end
-- a button's storage number: page 1.., unit 1..32 (set by set); nil for one the game reserves
function B:Slot(page, unit)
	local U = util()
	if not U or self:IsReserved(unit) then return nil end
	local ok, s = pcall(U.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID, page, unit)
	return (ok and type(s) == "number") and s or nil
end
-- what a button holds: { kind, id, sub } or nil (empty)
function B:Action(slot)
	local ok, kind, id, sub = pcall(GetActionInfo, slot)
	if not ok or kind == nil then return nil end
	return { kind = kind, id = id, sub = sub }
end
function B:ActionIcon(slot)
	local get = rawget(_G, "GetActionTexture") or (C_ActionBar and C_ActionBar.GetActionTexture)
	if type(get) ~= "function" then return nil end
	local ok, tex = pcall(get, slot)
	return ok and tex or nil
end
local function first(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, v = pcall(fn, ...)
	return ok and v or nil
end
function B:ItemName(id)
	local n = first(C_Item and C_Item.GetItemNameByID, id) or first(rawget(_G, "GetItemInfo"), id)
	return (type(n) == "string" and n ~= "") and n or nil
end
function B:ItemCount(id)
	local n = first(C_Item and C_Item.GetItemCount, id) or first(rawget(_G, "GetItemCount"), id)
	return type(n) == "number" and n or 0
end
function B:ActionName(a, slot)
	local n
	if a.kind == "spell" then n = first(C_Spell and C_Spell.GetSpellName, a.id) or first(rawget(_G, "GetSpellInfo"), a.id)
	elseif a.kind == "item" then n = self:ItemName(a.id)
	elseif a.kind == "macro" then n = first(rawget(_G, "GetMacroInfo"), a.id) end
	if not (type(n) == "string" and n ~= "") then n = first(rawget(_G, "GetActionText"), slot) end
	return (type(n) == "string" and n ~= "") and n or W.SOMETHING
end
-- an item you can use, as the game's own bags ask it (C_Item.IsUsableItem)
function B:Usable(id)
	local fn = (C_Item and C_Item.IsUsableItem) or rawget(_G, "IsUsableItem")
	if type(fn) ~= "function" then return false end
	local ok, yes = pcall(fn, id)
	return (ok and yes) and true or false
end
-- Whether the item's menu offers it: a gamepad, the game's bars, an item of yours in your bags that can be used
function B:Offer(rec)
	local C = ns.Controller
	if not (C and C.enabled and rec and rec.itemID and rec.bag and rec.slot) or rec.global or rec.empty then return false end
	if rec.bag < 0 or rec.bag > (NUM_BAG_SLOTS or 4) then return false end   -- your bags (the words say so), not the bank
	if ns.ui and (ns.ui.owner or ns.ui.global) then return false end        -- nor another character's
	return self:Available() and self:Usable(rec.itemID)
end
-- The menu's entry, or nil; greyed in combat (the game locks the bars then)
B.ICON = "Interface\\AddOns\\BagSmith\\Media\\ui-controller.tga"
function B:MenuEntry(rec, owner)
	if not self:Offer(rec) then return nil end
	local C = ns.Controller
	-- (2.7.0-beta4) the gamepad's icon beside it, as the menu's other entries have theirs (Frames/SectionsUI.lua)
	if InCombatLockdown() or (C and C.Locked and C:Locked()) then return { text = W.ENTRY_COMBAT, icon = B.ICON, disabled = true } end
	return { text = W.ENTRY, icon = B.ICON, onClick = function() B:Open(rec) end }
end
local function cursor()
	local ok, kind, id = pcall(GetCursorInfo)
	if not ok then return nil end
	return kind, id
end
-- The item onto a button: true once the button holds it. What came off the button is dropped (the caller kept what
-- it was, for Undo); if the game refuses, the button is as it was.
function B:PutItem(slot, itemID)
	if InCombatLockdown() then return false end
	pcall(ClearCursor)
	pcall(C_Item.PickupItem, itemID)
	local kind, id = cursor()
	if not (kind == "item" and (id == nil or id == itemID)) then pcall(ClearCursor); return false end
	pcall(PlaceAction, slot)
	pcall(ClearCursor)
	local a = self:Action(slot)
	return (a ~= nil and a.kind == "item" and a.id == itemID) and true or false
end
-- what puts a kind of action back in the hand (the game's own calls)
B.PICKUP = {
	spell = function(id) local f = (C_Spell and C_Spell.PickupSpell) or rawget(_G, "PickupSpell"); if type(f) == "function" then f(id) end end,
	item = function(id) C_Item.PickupItem(id) end,
	macro = function(id) local f = rawget(_G, "PickupMacro"); if type(f) == "function" then f(id) end end,
}
-- had: what the button held before (nil: it was free). Whether Undo can bring that back.
function B:CanRestore(had)
	return (had == nil or B.PICKUP[had.kind] ~= nil) and true or false
end
-- The button as it was: true once it is
function B:PutBack(slot, had)
	if InCombatLockdown() then return false end
	pcall(ClearCursor)
	if not had then
		pcall(PickupAction, slot)
		pcall(ClearCursor)
		return self:Action(slot) == nil
	end
	local pick = B.PICKUP[had.kind]
	if not pick then return false end
	pcall(pick, had.id)
	if not cursor() then pcall(ClearCursor); return false end
	pcall(PlaceAction, slot)
	pcall(ClearCursor)
	local a = self:Action(slot)
	return (a ~= nil and a.kind == had.kind and a.id == had.id) and true or false
end

------------------------------------------------------------------------
-- The keys
------------------------------------------------------------------------
-- the eight buttons as the game binds them by default (its Bindings.xml: 1 to 4 the D-pad's left, up, right, down;
-- 5 to 8 the face buttons' left, up, right, down)
B.DEFAULT_KEYS = { "PADDLEFT", "PADDUP", "PADDRIGHT", "PADDDOWN", "PAD3", "PAD4", "PAD2", "PAD1" }
B.DEFAULT_L, B.DEFAULT_R = "PADLTRIGGER", "PADRTRIGGER"
local function boundKey(name, fallback)
	if type(GetBindingKey) == "function" then
		local ok, key = pcall(GetBindingKey, name)
		if ok and type(key) == "string" and key ~= "" then return key end
	end
	return fallback
end
-- { L, R, btn = { key x8 }, index = { key -> 1..8 } }: the player's own keys for the triggers and the bar's buttons
function B:Keys()
	local k = { btn = {}, index = {} }
	k.L, k.R = boundKey("GAMEPADLEFTMOD", B.DEFAULT_L), boundKey("GAMEPADRIGHTMOD", B.DEFAULT_R)
	for i = 1, B.PER_SET do
		local key = boundKey("GAMEPADACTIONBUTTON" .. i, B.DEFAULT_KEYS[i])
		k.btn[i] = key
		if k.index[key] == nil then k.index[key] = i end
	end
	return k
end
-- every key the chooser reads but the triggers (Core/Controller.lua binds them too, for a client that gives frames no
-- gamepad presses)
function B:BoundKeys()
	local C = ns.Controller
	local k = (self.st and self.st.keys) or self:Keys()
	local out, seen = {}, {}
	local function add(key) if key and not seen[key] then seen[key] = true; out[#out + 1] = key end end
	for i = 1, B.PER_SET do add(k.btn[i]) end
	if C then add(C.KEY_SELECT); add(C.KEY_BACK); add(C.KEY_USE); add(C.KEY_MORE); add(C.KEY_PREV); add(C.KEY_NEXT) end
	return out
end
-- Whether a press is the chooser's: the triggers, the bar's buttons, A, B, X, Y, the shoulders, and View (which would
-- otherwise reach the game with the bags' own search put away). Anything else goes on to the game as ever.
function B:Wants(key)
	local st = self.st
	local C = ns.Controller
	if not (st and C) then return false end
	local K = st.keys
	return (key == K.L or key == K.R or K.index[key] ~= nil or key == C.KEY_SELECT or key == C.KEY_BACK or key == C.KEY_USE
		or key == C.KEY_MORE or key == C.KEY_PREV or key == C.KEY_NEXT or key == C.KEY_SEARCH) and true or false
end
-- A button's name as the game writes it for this gamepad (short, or its picture), else a plain one
B.KEY_NAMES = { PADLTRIGGER = "LT", PADRTRIGGER = "RT", PADLSHOULDER = "LB", PADRSHOULDER = "RB", PAD1 = "A", PAD2 = "B", PAD3 = "X", PAD4 = "Y",
	PADDUP = L["D-pad Up"], PADDDOWN = L["D-pad Down"], PADDLEFT = L["D-pad Left"], PADDRIGHT = L["D-pad Right"] }
B.KEY_SHORT = { PADDUP = L["Up"], PADDDOWN = L["Down"], PADDLEFT = L["Left"], PADDRIGHT = L["Right"] }   -- on a button's square
function B:KeyLabel(key, short)
	if type(GetBindingText) == "function" then
		local ok, t = pcall(GetBindingText, key, "KEY_", true)
		if ok and type(t) == "string" and t ~= "" and t ~= key and (#t <= 6 or t:find("^|[AT]")) then return t end
	end
	return (short and B.KEY_SHORT[key]) or B.KEY_NAMES[key] or key
end
-- "LT + Y": set 1 the button alone, 2 with the left trigger, 3 with the right, 4 with both
function B:Combo(set, i, keys)
	keys = keys or (self.st and self.st.keys) or self:Keys()
	local b = self:KeyLabel(keys.btn[i])
	if set == 2 then return self:KeyLabel(keys.L) .. " + " .. b end
	if set == 3 then return self:KeyLabel(keys.R) .. " + " .. b end
	if set == 4 then return self:KeyLabel(keys.L) .. " + " .. self:KeyLabel(keys.R) .. " + " .. b end
	return b
end
function B:UseLine(set, i, keys)
	local b, L, R = self:KeyLabel(keys.btn[i]), self:KeyLabel(keys.L), self:KeyLabel(keys.R)
	if set == 2 then return W.USE_HOLD:format(L, b) end
	if set == 3 then return W.USE_HOLD:format(R, b) end
	if set == 4 then return W.USE_BOTH:format(L, R, b) end
	return W.USE_PLAIN:format(b)
end
local function keyDown(key)
	if type(IsKeyDown) ~= "function" or not key then return false end
	local ok, down = pcall(IsKeyDown, key)
	return (ok and down) and true or false
end
-- which triggers are held: as the presses came (the gamepad's catcher), or as the game says the key is now
function B:Held()
	local st = self.st
	if not st then return false, false end
	local d = st.down or {}
	return (d[st.keys.L] or keyDown(st.keys.L)) and true or false, (d[st.keys.R] or keyDown(st.keys.R)) and true or false
end
-- the set the held triggers choose, as the game's bars do: both the fourth, the left the second, the right the third
function B:HeldSet()
	local l, r = self:Held()
	if l and r then return 4 elseif l then return 2 elseif r then return 3 end
	return 1
end

------------------------------------------------------------------------
-- Opening, closing
------------------------------------------------------------------------
function B:Say(text)
	if UIErrorsFrame and UIErrorsFrame.AddMessage then UIErrorsFrame:AddMessage(text, 0.98, 0.78, 0.46) end
end
function B:IsOpen() return self.st ~= nil end
function B:CanUndo()
	local st = self.st
	return (st ~= nil and st.mode == "done" and st.done ~= nil and st.done.canUndo) and true or false
end
function B:Open(rec, view)
	local C = ns.Controller
	if self.st or not (C and C.enabled and rec and rec.itemID) or not self:Available() then return false end
	if InCombatLockdown() or C:Locked() then return false end
	view = view or C.boundView or (ns.Window and ns.Window.main)
	if not (view and view.frame and view.frame:IsShown()) then return false end
	if not C:BindBarStart(view) then return false end
	local id = rec.itemID
	self.st = { itemID = id, name = rec.name or self:ItemName(id) or ("Item " .. id), quality = rec.quality,
		icon = rec.icon or first(C_Item and C_Item.GetItemIconByID, id), view = view, page = self:GamePage(), mode = "pick", keys = self:Keys(), down = {} }
	local f = self:Create()
	f:Show()
	self:Draw()
	-- (2.7.0-beta4) the chooser has the gamepad: the bags let go of their glow, the cursor on the item and its tooltip
	C:BindBarShown(f)
	if not f.ctlStripShown then C:ShowStrip(f) end   -- (a client that handed nothing over: its strip all the same)
	return true
end
-- Closed: the bags have the gamepad again, on the item it was opened from
function B:Close()
	local st = self.st
	if not st then return false end
	self.st = nil
	local C = ns.Controller
	local f = self.frame
	if f then
		if C then C:HideStrip(f) end
		f:Hide()
	end
	if C then C:BindBarEnd() end
	return true
end
-- (2.7.0-beta4) The game took the gamepad from the chooser while it is open (another window opened and has it, or the
-- player went back to their character): it closes with nothing changed, a moment later (never inside the game's own
-- change of focus), and only if it didn't get the gamepad back meanwhile.
function B:LostFocus()
	local st = self.st
	if not st or st.leaving then return end
	st.leaving = true
	C_Timer.After(0, function()
		if B.st ~= st then return end
		st.leaving = nil
		local C = ns.Controller
		if C and C.BindBarHasGamepad and C:BindBarHasGamepad(B.frame) then return end
		B:Close()
	end)
end
-- B, through the window's own Back (a client whose presses reach the game first)
function B:Back()
	local st = self.st
	if not st then return end
	if st.mode == "ask" then self:Unask() else self:Close() end
end
ns:OnSignal("COMBAT_STARTED", function()
	if B.st then B:Close(); B:Say(W.COMBAT) end
end)

------------------------------------------------------------------------
-- The presses
------------------------------------------------------------------------
-- key: the gamepad key; down: true pressed, false let go (only the triggers' matter)
function B:Key(key, down)
	local st = self.st
	if not st then return end
	local K = st.keys
	if key == K.L or key == K.R then
		st.down[key] = down and true or nil
		self:Lights()
		return
	end
	if not down then return end
	local C = ns.Controller
	if st.mode == "ask" then
		if key == C.KEY_SELECT then self:Replace() elseif key == C.KEY_BACK then self:Unask() end
		return
	elseif st.mode == "done" then
		if key == C.KEY_USE then self:Undo() elseif key == C.KEY_SELECT or key == C.KEY_BACK then self:Close() end
		return
	end
	if key == C.KEY_PREV or key == C.KEY_NEXT then self:TurnPage(key == C.KEY_PREV and -1 or 1); return end
	local i = K.index[key]
	if not i then
		if key == C.KEY_BACK then self:Close() end
		return
	end
	local set = self:HeldSet()
	local unit = (set - 1) * B.PER_SET + i
	local slot = self:Slot(st.page, unit)
	if not slot then
		-- one the game reserves: B on its own is Back, the others only say so
		if key == C.KEY_BACK then self:Close(); return end
		st.note = W.RESERVED_PRESS:format(self:KeyLabel(K.L), self:KeyLabel(K.R))
		self:Draw()
		return
	end
	self:Choose(set, i, slot)
end
function B:TurnPage(dir)
	local st = self.st
	if not st or st.mode ~= "pick" then return end
	local n = self:Pages()
	st.page = (st.page - 1 + dir) % n + 1
	st.note = nil
	self:Draw()
end
-- The button pressed: free, the item goes on at once; holding something else, it asks first
function B:Choose(set, i, slot)
	local st = self.st
	if InCombatLockdown() then self:Close(); self:Say(W.COMBAT); return end
	if self:ItemCount(st.itemID) <= 0 then self:Close(); self:Say(W.GONE); return end
	local a = self:Action(slot)
	if a and not (a.kind == "item" and a.id == st.itemID) then
		st.mode, st.note = "ask", nil
		st.ask = { set = set, i = i, slot = slot, had = a, name = self:ActionName(a, slot), icon = self:ActionIcon(slot) }
		self:Draw()
		self:Strip()
		return
	end
	self:Commit(set, i, slot, a, a ~= nil)
end
-- had: what the button held; same: it already held this very item (nothing to undo)
function B:Commit(set, i, slot, had, same)
	local st = self.st
	if not st then return end
	st.ask = nil
	if not same and not self:PutItem(slot, st.itemID) then
		st.mode, st.note = "pick", W.REFUSED
		self:Say(W.REFUSED)
		self:Draw()
		self:Strip()
		return
	end
	st.mode, st.note = "done", nil
	st.done = { set = set, i = i, slot = slot, had = had, canUndo = (not same) and self:CanRestore(had) }
	self:Draw()
	self:Strip()
end
function B:Replace()
	local st = self.st
	local a = st and st.ask
	if not a then return end
	if InCombatLockdown() then self:Close(); self:Say(W.COMBAT); return end
	self:Commit(a.set, a.i, a.slot, a.had, false)
end
function B:Unask()
	local st = self.st
	if not st then return end
	st.mode, st.ask = "pick", nil
	self:Draw()
	self:Strip()
end
function B:Undo()
	local st = self.st
	local d = st and st.done
	if not (d and d.canUndo) then return end
	if InCombatLockdown() then self:Close(); self:Say(W.COMBAT); return end
	local combo = self:Combo(d.set, d.i, st.keys)
	local hadName = d.had and self:ActionName(d.had, d.slot) or nil
	local ok = self:PutBack(d.slot, d.had)
	st.mode, st.done = "pick", nil
	if not ok then st.note = W.REFUSED; self:Say(W.REFUSED)
	elseif d.had then st.note = W.TAKEN_BACK:format(hadName, combo)
	else st.note = W.TAKEN_BACK_FREE:format(combo) end
	self:Draw()
	self:Strip()
end
function B:Strip()
	local C = ns.Controller
	if C and self.frame then C:RefreshStrip(self.frame) end
end

------------------------------------------------------------------------
-- The page, read
------------------------------------------------------------------------
-- [unit 1..32] = { reserved = true } or { slot, a = { kind, id, sub } or nil, icon, count }
function B:ReadPage(page)
	local out = {}
	for unit = 1, B.SETS * B.PER_SET do
		if self:IsReserved(unit) then
			out[unit] = { reserved = true }
		else
			local slot = self:Slot(page, unit)
			local e = { slot = slot }
			if slot then
				e.a = self:Action(slot)
				if e.a then
					e.icon = self:ActionIcon(slot)
					if e.a.kind == "item" then e.count = self:ItemCount(e.a.id) end
				end
			end
			out[unit] = e
		end
	end
	return out
end
-- whether a page holds anything (the page marks: a page with something on it reads brighter)
function B:PageHolds(page)
	for unit = 1, B.SETS * B.PER_SET do
		if not self:IsReserved(unit) then
			local slot = self:Slot(page, unit)
			if slot and self:Action(slot) then return true end
		end
	end
	return false
end

------------------------------------------------------------------------
-- The window
------------------------------------------------------------------------
local WHITE8 = "Interface\\Buttons\\WHITE8X8"
local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local SPOT, GAP, DGAP = 34, 1, 14
local DIA = SPOT * 3 + GAP * 2
local SET_PAD, SET_HEAD, SET_NOTE = 10, 20, 0    -- (2.7.0-beta5: no line under the top box any more; it was 14)
local SET_W = SET_PAD * 2 + DIA * 2 + DGAP
local SET_H = 6 + SET_HEAD + DIA + SET_NOTE + 6
local PAD, TITLE_H, HEAD_H, SET_GAP = 16, 26, 80, 8
-- (2.7.0-beta3) The wide window: three boxes across, the four sets nested as the game's own bar is. (2.7.0-beta5) The
-- line about the reserved four under the top box is a key beside it now, so all four boxes are the same height and
-- the side boxes sit exactly half way down.
local SET_H2 = SET_H - SET_NOTE
local NEST_W = SET_W * 3 + SET_GAP * 2
local NEST_DROP = 72                              -- how far down the two side boxes start: beside the top box, not under it
local NEST_H = SET_H + SET_GAP + SET_H2           -- the top box, then the bottom one under it
local CORNER_Y = NEST_DROP + SET_H2 + SET_GAP     -- the two corner spots: under the side boxes
local CORNER_W, CORNER_H = 118, NEST_H - CORNER_Y
local WIN_W = PAD * 2 + NEST_W
local WIN_H = PAD + TITLE_H + HEAD_H + NEST_H + PAD
B.SIZE = { WIN_W, WIN_H }
-- (2.7.0-beta5) The key for the lock: in the room the nested boxes leave beside the top one (over the right-hand
-- box), level with the top one's first locked button, so it reads as that box's own key
local KEY_X, KEY_Y, KEY_SIZE, KEY_GAP = 10, 6 + SET_HEAD + (SPOT - 16) / 2, 16, 7
B.KEY_AT = { KEY_X, KEY_Y }
-- a button's place in its diamond: 1 left, 2 up, 3 right, 4 down (col, row from the diamond's top left)
local PLACE = { { 0, 1 }, { 1, 0 }, { 2, 1 }, { 1, 2 } }
-- (2.7.0-beta3, Shweep, before his first test: "for the boxes can we change it to No Triggers | Hold Both LT and RT /
-- Hold LT | Hold RT"; with a picture of the game's own bar, "stack the boxes one on top one on bottom and two side by
-- side in middle to mimic the real layout"; then "can it be a wider window and the buttons be more nested with each
-- other like the real UI?", and of the mock of that, "yes I like that!") Where each set's box sits, { column 0 to 2, how
-- far down }, as the game lays its bar out: no triggers at the top in the middle, the left and the right trigger either
-- side of it and a little lower, both at the bottom in the middle, between them.
B.SET_PLACE = { { 1, 0 }, { 0, NEST_DROP }, { 2, NEST_DROP }, { 1, SET_H + SET_GAP } }
-- (2.7.0-beta3, Shweep: "also could have small boxes in the two bottm corners for the LB + LT and RB + RT"; "maybe a
-- pawprint then for the graphic inside the left one?", and of claw marks for the right one, "yes I like that!") The
-- two corner spots are the game's own, not buttons of the bar: read in its UI code, it fills them itself by class
-- (the left: a Hunter's or Warlock's pet's commands, a Druid's or Paladin's own list; the right: the pet's spells, a
-- Warrior's own list) and nothing can be bound there. So the chooser shows them only to look like the real bar: small,
-- dimmed, with a lock, and only while the game shows its own (its two buttons are asked whether they show; nothing
-- else is asked of them). A pawprint and claw marks for the pet classes, a plain list mark for the others.
B.CORNERS = {
	{ side = "left", button = "LeftClassAction", mod = "GAMEPADLEFTTARGETMODIFIER", fallback = "PADLSHOULDER", trigger = "L", pet = MEDIA .. "ui-paw.tga" },
	{ side = "right", button = "RightClassAction", mod = "GAMEPADRIGHTTARGETMODIFIER", fallback = "PADRSHOULDER", trigger = "R", pet = MEDIA .. "ui-claws.tga" },
}
B.CORNER_LIST = MEDIA .. "ui-list.tga"
B.PET_CLASSES = { HUNTER = true, WARLOCK = true }
-- (2.7.0-beta3, Shweep, with a picture of the game's own bar: "some should be circles and some shouldbe squares based on
-- position") As the game draws them: the D-pad's four buttons square, the four face buttons round.
B.ROUND_FROM = 5
B.DISC = MEDIA .. "ui-disc.tga"
B.ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"   -- the game's own round mask (Frames/Classic.lua uses it too)
B.MARKS = { new = { 0.56, 0.88, 0.5 }, ask = { 1, 0.7, 0.28 }, here = "accent" }
local function text(parent, template, justify)
	local s = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
	s:SetJustifyH(justify or "LEFT")
	if s.SetWordWrap then s:SetWordWrap(false) end
	return s
end
local function ring(parent)
	local r = {}
	for k = 1, 4 do r[k] = parent:CreateTexture(nil, "OVERLAY"); r[k]:SetTexture(WHITE8) end
	r[1]:SetPoint("TOPLEFT", -3, 3); r[1]:SetPoint("TOPRIGHT", 3, 3); r[1]:SetHeight(2)
	r[2]:SetPoint("BOTTOMLEFT", -3, -3); r[2]:SetPoint("BOTTOMRIGHT", 3, -3); r[2]:SetHeight(2)
	r[3]:SetPoint("TOPLEFT", -3, 3); r[3]:SetPoint("BOTTOMLEFT", -3, -3); r[3]:SetWidth(2)
	r[4]:SetPoint("TOPRIGHT", 3, 3); r[4]:SetPoint("BOTTOMRIGHT", 3, -3); r[4]:SetWidth(2)
	return r
end
local function makeSpot(parent, x, y, round)
	local s = CreateFrame("Frame", nil, parent)
	s:SetSize(SPOT, SPOT)
	s:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	s.round = round and true or false
	s.bg = s:CreateTexture(nil, "BACKGROUND"); s.bg:SetTexture(round and B.DISC or WHITE8); s.bg:SetAllPoints()
	s.icon = s:CreateTexture(nil, "ARTWORK"); s.icon:SetPoint("TOPLEFT", 1, -1); s.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	if s.icon.SetTexCoord then s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
	-- a round button's picture is cut round, where the client has masks (without them it sits square on its disc)
	if round and s.CreateMaskTexture and s.icon.AddMaskTexture then
		local mask = s:CreateMaskTexture()
		mask:SetAllPoints(s.icon)
		if pcall(mask.SetTexture, mask, B.ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") then
			s.icon:AddMaskTexture(mask); s.masked = true
		end
	end
	s.lock = s:CreateTexture(nil, "ARTWORK"); s.lock:SetSize(14, 14); s.lock:SetPoint("CENTER")
	s.lock:SetTexture(MEDIA .. "ui-lock.tga")
	s.key = text(s, "GameFontHighlightSmall", "CENTER")       -- a free button: its own name, in the middle
	s.key:SetPoint("CENTER")
	s.tag = text(s, "GameFontHighlightSmall", "RIGHT")        -- a taken one: its name in the corner
	s.tag:SetPoint("BOTTOMRIGHT", -1, 1)
	s.count = text(s, "GameFontHighlightSmall", "RIGHT")
	s.count:SetPoint("TOPRIGHT", -1, -1)
	if round then
		-- its mark is a ring too: a disc a little larger, behind it
		local halo = s:CreateTexture(nil, "BACKGROUND", nil, -1)
		halo:SetTexture(B.DISC)
		halo:SetPoint("TOPLEFT", -3, 3); halo:SetPoint("BOTTOMRIGHT", 3, -3)
		s.ring = { halo }
	else
		s.ring = ring(s)
	end
	return s
end
-- Whether the game shows its own button for a corner spot now (a pet out, or a class with a list of its own)
function B:CornerShown(c)
	local F = rawget(_G, "GamepadMainActionBarFrame")
	local U = type(F) == "table" and F.PageUnit or nil
	local b = type(U) == "table" and U[c.button] or nil
	if type(b) ~= "table" or type(b.IsShown) ~= "function" then return false end
	local ok, shown = pcall(b.IsShown, b)
	return (ok and shown) and true or false
end
-- its picture: the pawprint or the claw marks for a class with a pet there, a list mark for the others
function B:CornerIcon(c)
	local class
	if type(UnitClassBase) == "function" then class = UnitClassBase("player")
	elseif type(UnitClass) == "function" then class = select(2, UnitClass("player")) end
	return B.PET_CLASSES[class or ""] and c.pet or B.CORNER_LIST
end
function B:Create()
	if self.frame then return self.frame end
	local f = CreateFrame("Frame", "BagSmithBindBar", UIParent, "BackdropTemplate")
	f:SetSize(WIN_W, WIN_H)
	f:SetFrameStrata("DIALOG")
	if f.SetToplevel then f:SetToplevel(true) end
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
	f.ctlStripKind = "bindbar"
	-- (2.7.0-beta4) with the gamepad (Core/Controller.lua, C:BindBarShown): B through the game is its own Back; nothing
	-- in it for the game's cursor; the triggers are its own, so no window shows a jump hint; and it can't stay open
	-- without the gamepad
	f.ctlBack = function() B:Back(); return true end
	f.ctlNoStops, f.ctlNoJump = true, true
	f.ctlLostFocus = function() B:LostFocus() end
	f:Hide()
	f.title = text(f, "GameFontNormalLarge"); f.title:SetText(W.TITLE)
	-- the pages, top right: "Page" and a mark for each
	f.pips = {}
	local n = self:Pages()
	for p = n, 1, -1 do
		local pip = CreateFrame("Frame", nil, f, "BackdropTemplate")
		pip:SetSize(18, 18)
		pip.back = n - p   -- (how many marks from the right edge; placed in B:Place)
		if pip.SetBackdrop then pip:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 }) end
		pip.num = text(pip, "GameFontHighlightSmall", "CENTER"); pip.num:SetPoint("CENTER"); pip.num:SetText(tostring(p))
		f.pips[p] = pip
	end
	f.pageWord = text(f, "GameFontHighlightSmall", "RIGHT")
	f.pageWord:SetPoint("RIGHT", f.pips[1], "LEFT", -6, 0); f.pageWord:SetText(W.PAGE)
	-- the head: the item (or what is being replaced, then the item), and up to four lines
	f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetSize(40, 40)
	f.oldIcon = f:CreateTexture(nil, "ARTWORK"); f.oldIcon:SetSize(32, 32)
	f.arrow = f:CreateTexture(nil, "ARTWORK"); f.arrow:SetSize(12, 12)
	f.arrow:SetTexture(MEDIA .. "ui-chev-right.tga")
	f.arrow:SetPoint("LEFT", f.oldIcon, "RIGHT", 4, 0)
	f.l1 = text(f, "GameFontHighlight"); f.l2 = text(f, "GameFontNormal"); f.l3 = text(f); f.l4 = text(f)
	for _, l in ipairs({ f.l1, f.l2, f.l3, f.l4 }) do if l.SetWordWrap then l:SetWordWrap(true) end end
	-- the four sets, nested as the game's bar is
	f.sets = {}
	for set = 1, B.SETS do
		local col, down = B.SET_PLACE[set][1], B.SET_PLACE[set][2]
		local box = CreateFrame("Frame", nil, f, "BackdropTemplate")
		box.col, box.down = col, down
		box:SetSize(SET_W, set == 1 and SET_H or SET_H2)
		if box.SetBackdrop then box:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 }) end
		box.head = text(box, "GameFontHighlightSmall"); box.head:SetPoint("TOPLEFT", SET_PAD, -7)
		box.free = text(box, "GameFontHighlightSmall", "RIGHT"); box.free:SetPoint("TOPRIGHT", -SET_PAD, -7)
		box.spots = {}
		for i = 1, B.PER_SET do
			local face = i > 4
			local at = PLACE[face and i - 4 or i]
			local x = SET_PAD + (face and DIA + DGAP or 0) + at[1] * (SPOT + GAP)
			local y = -6 - SET_HEAD - at[2] * (SPOT + GAP)
			box.spots[i] = makeSpot(box, x, y, i >= B.ROUND_FROM)
		end
		f.sets[set] = box
	end
	-- (2.7.0-beta5) the key: a lock as the locked buttons wear, and what it means, in plain view beside the top box
	f.key = CreateFrame("Frame", nil, f)
	f.key:SetSize(SET_W - KEY_X, KEY_SIZE)
	f.key.lock = f.key:CreateTexture(nil, "ARTWORK"); f.key.lock:SetSize(KEY_SIZE, KEY_SIZE); f.key.lock:SetPoint("LEFT", 0, 0)
	f.key.lock:SetTexture(MEDIA .. "ui-lock.tga")
	f.key.text = text(f.key, "GameFontHighlight"); f.key.text:SetPoint("LEFT", f.key.lock, "RIGHT", KEY_GAP, 0)
	f.key.text:SetText(W.KEY_LOCK)
	-- the two corner spots: the game's own
	f.corners = {}
	for k, c in ipairs(B.CORNERS) do
		local box = CreateFrame("Frame", nil, f, "BackdropTemplate")
		box.info = c
		box:SetSize(CORNER_W, CORNER_H)
		if box.SetBackdrop then box:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 }) end
		box:SetAlpha(0.75)
		box.head = text(box, "GameFontHighlightSmall"); box.head:SetPoint("TOPLEFT", 8, -6)
		local sp = CreateFrame("Frame", nil, box)
		sp:SetSize(SPOT, SPOT)
		sp:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -22)
		sp.bg = sp:CreateTexture(nil, "BACKGROUND"); sp.bg:SetTexture(B.DISC); sp.bg:SetAllPoints()
		sp.glyph = sp:CreateTexture(nil, "ARTWORK"); sp.glyph:SetSize(20, 20); sp.glyph:SetPoint("CENTER")
		sp.lock = sp:CreateTexture(nil, "OVERLAY"); sp.lock:SetSize(11, 11); sp.lock:SetPoint("BOTTOMRIGHT", 2, -2)
		sp.lock:SetTexture(MEDIA .. "ui-lock.tga")
		box.spot = sp
		box.own = text(box, "GameFontHighlightSmall")
		if box.own.SetWordWrap then box.own:SetWordWrap(true) end
		box.own:SetPoint("LEFT", sp, "RIGHT", 7, 0)
		box.own:SetWidth(CORNER_W - 8 - SPOT - 7 - 6)
		box.own:SetText(W.CORNER_OWN)
		box:Hide()
		f.corners[k] = box
	end
	-- the triggers, as they are held: a look a few times a second (the presses themselves come through B:Key)
	f:SetScript("OnUpdate", function(_, elapsed)
		f.since = (f.since or 0) + (elapsed or 0)
		if f.since < 0.05 then return end
		f.since = 0
		B:Lights()
	end)
	f:SetScript("OnHide", function() if B.st then B:Close() end end)
	if ns.CloseOnEscape then ns:CloseOnEscape(f, function() B:Close() end) end
	-- (2.7.0-beta3, Shweep: "use the same frames for this per style as we use for the keyboard") The window's frame is the
	-- keyboard's in each look: Modern its flat panel; Classic the bags' own window frame (Frames/Classic.lua), its title
	-- strip saying Bind to Action Bar (so the window's own title is put away) and its X closing the chooser, as B does.
	f.classicSpec = { title = function() return W.TITLE end, close = function() B:Close() end, restore = function()
		if Skins then Skins:ApplyBackdrop(f); local s = Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end
	end }
	self.frame = f
	if Skins and Skins.Register then
		Skins:Register(f, function(fr)
			Skins:ApplyBackdrop(fr); local s = Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
			if ns.Classic and ns.Classic.Dress then ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn()) end
			B:Place()
			if B.st then B:Draw() end
		end)
	else
		self:Place()
	end
	return f
end
-- Where everything sits, by the look: in Classic the frame's title strip is above it all (as the keyboard's is)
B.CLASSIC_TOP = 22
function B:Place()
	local f = self.frame
	if not f then return end
	local classic = (ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()) and true or false
	local off = classic and B.CLASSIC_TOP or 0
	f.classicOn = classic
	f:SetSize(WIN_W, WIN_H + off)
	f.title:SetShown(not classic)
	f.title:ClearAllPoints(); f.title:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -PAD + 2 - off)
	for _, pip in pairs(f.pips) do
		pip:ClearAllPoints(); pip:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD - pip.back * 21, -PAD + 2 - off)
	end
	local top = -PAD - TITLE_H - off
	f.top = top
	f.oldIcon:ClearAllPoints(); f.oldIcon:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, top - 6)
	for _, box in ipairs(f.sets) do
		box:ClearAllPoints(); box:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + box.col * (SET_W + SET_GAP), top - HEAD_H - box.down)
	end
	for _, box in ipairs(f.corners) do
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + (box.info.side == "left" and 0 or NEST_W - CORNER_W), top - HEAD_H - CORNER_Y)
	end
	-- (2.7.0-beta5) the key: right of the top box, over the right-hand one
	f.key:ClearAllPoints()
	f.key:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + 2 * (SET_W + SET_GAP) + KEY_X, top - HEAD_H - KEY_Y)
end
local function accent()
	if Skins and Skins.Accent then return Skins:Accent() end
	return 0.98, 0.78, 0.46
end
local function skin()
	return (Skins and Skins.Current and Skins:Current()) or { bg = { 0.1, 0.1, 0.1, 1 }, text = { 0.87, 0.87, 0.87 }, muted = { 0.6, 0.58, 0.55 }, heading = { 1, 0.82, 0 }, line = { 0.23, 0.22, 0.2, 1 }, chip = { 0.13, 0.12, 0.11, 1 } }
end
local function colored(hexOrRGB, s)
	if type(hexOrRGB) == "string" then return "|cff" .. hexOrRGB .. s .. "|r" end
	return ("|cff%02x%02x%02x%s|r"):format(math.floor(hexOrRGB[1] * 255 + 0.5), math.floor(hexOrRGB[2] * 255 + 0.5), math.floor(hexOrRGB[3] * 255 + 0.5), s)
end
-- which set stands out: the one held while picking; the one the answer is about otherwise (nil: none)
function B:FocusSet()
	local st = self.st
	if not st then return nil end
	if st.mode == "ask" and st.ask then return st.ask.set end
	if st.mode == "done" and st.done then return st.done.set end
	local set = self:HeldSet()
	return set > 1 and set or nil
end
-- Only the sets' light (called often): the held one lit, the others dimmed
function B:Lights()
	local f, st = self.frame, self.st
	if not (f and st) then return end
	local focus = self:FocusSet()
	if f.lit == (focus or 0) and f.litMode == st.mode then return end
	f.lit, f.litMode = focus or 0, st.mode
	local s = skin()
	local ar, ag, ab = accent()
	local keys = st.keys
	local modL, R = self:KeyLabel(keys.L), self:KeyLabel(keys.R)
	local heads = { W.SET_PLAIN, W.SET_HOLD:format(modL), W.SET_HOLD:format(R), W.SET_BOTH:format(modL, R) }
	for set, box in ipairs(f.sets) do
		local on = focus == set
		box.lit = on
		box:SetAlpha((focus and not on) and 0.4 or 1)
		if box.SetBackdropColor then box:SetBackdropColor(s.chip[1], s.chip[2], s.chip[3], 1) end
		if box.SetBackdropBorderColor then
			if on then box:SetBackdropBorderColor(ar, ag, ab, 1) else box:SetBackdropBorderColor(s.line[1], s.line[2], s.line[3], 1) end
		end
		box.head:SetText(heads[set])
		-- (2.7.0-beta5, Shweep on beta4, both looks: "each boxes header kinda blends into the card, maybe pure white font
		-- or an off-white?") its name in the look's own off-white (it was the grey of a quiet line)
		if on then box.head:SetTextColor(ar, ag, ab) else box.head:SetTextColor(s.text[1], s.text[2], s.text[3]) end
	end
end
-- Everything, from what the bar holds now
function B:Draw()
	local f, st = self.frame, self.st
	if not (f and st) then return end
	local s = skin()
	local ar, ag, ab = accent()
	f.title:SetTextColor(s.heading[1], s.heading[2], s.heading[3])
	local keys = st.keys
	local page = self:ReadPage(st.page)
	st.read = page
	-- the pages
	f.pageWord:SetTextColor(s.muted[1], s.muted[2], s.muted[3])
	for p, pip in pairs(f.pips) do
		local on = p == st.page
		local holds = on or self:PageHolds(p)
		pip.on, pip.holds = on, holds
		if pip.SetBackdropColor then
			if on then pip:SetBackdropColor(ar, ag, ab, 1) else pip:SetBackdropColor(0, 0, 0, 0) end
			if on then pip:SetBackdropBorderColor(ar, ag, ab, 1) else pip:SetBackdropBorderColor(s.muted[1], s.muted[2], s.muted[3], holds and 0.9 or 0.4) end
		end
		if on then pip.num:SetTextColor(0.1, 0.09, 0.08)
		elseif holds then pip.num:SetTextColor(s.text[1], s.text[2], s.text[3])
		else pip.num:SetTextColor(s.muted[1], s.muted[2], s.muted[3]) end
	end
	-- where this item already is on the page (the first place)
	local here
	for unit = 1, B.SETS * B.PER_SET do
		local e = page[unit]
		if e.a and e.a.kind == "item" and e.a.id == st.itemID then here = unit; break end
	end
	st.here = here
	local marks = {}
	if st.mode == "pick" and here then marks[here] = "here" end
	if st.mode == "ask" and st.ask then marks[(st.ask.set - 1) * B.PER_SET + st.ask.i] = "ask" end
	if st.mode == "done" and st.done then marks[(st.done.set - 1) * B.PER_SET + st.done.i] = "new" end
	-- the buttons
	for set, box in ipairs(f.sets) do
		local free = 0
		for i, sp in ipairs(box.spots) do
			local unit = (set - 1) * B.PER_SET + i
			local e = page[unit]
			sp.unit, sp.state = unit, (e.reserved and "reserved") or (e.a and "taken") or "free"
			sp.lock:SetShown(e.reserved and true or false)
			sp.icon:SetShown(e.a ~= nil)
			local label = self:KeyLabel(keys.btn[i], true)
			if e.reserved then
				sp.bg:SetVertexColor(0, 0, 0, 0.35)
				sp.lock:SetVertexColor(s.muted[1], s.muted[2], s.muted[3], 0.7)
				sp.key:SetText(""); sp.tag:SetText(""); sp.count:SetText("")
			elseif e.a then
				sp.bg:SetVertexColor(0, 0, 0, 0.9)
				sp.icon:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
				sp.key:SetText(""); sp.tag:SetText(label)
				sp.count:SetText((e.count and e.count > 1) and tostring(e.count) or "")
			else
				free = free + 1
				sp.bg:SetVertexColor(s.muted[1], s.muted[2], s.muted[3], 0.16)
				sp.key:SetText(label); sp.key:SetTextColor(s.text[1], s.text[2], s.text[3])
				sp.tag:SetText(""); sp.count:SetText("")
			end
			local mark = marks[unit]
			sp.mark = mark
			local c = mark and B.MARKS[mark]
			if c == "accent" then c = { ar, ag, ab } end
			for _, t in ipairs(sp.ring) do
				t:SetShown(c ~= nil)
				if c then t:SetVertexColor(c[1], c[2], c[3], 1) end
			end
		end
		box.freeCount = free
		box.free:SetText(free > 0 and W.FREE:format(free) or W.FULL)
		-- (2.7.0-beta5) the header's other half: off-white while the box has room, quiet when it is full
		if free > 0 then box.free:SetTextColor(s.text[1], s.text[2], s.text[3]) else box.free:SetTextColor(s.muted[1], s.muted[2], s.muted[3]) end
	end
	-- (2.7.0-beta5) the key, clearly seen: its lock and its words in the look's off-white
	if f.key then
		f.key.lock:SetVertexColor(s.text[1], s.text[2], s.text[3], 1)
		f.key.text:SetTextColor(s.text[1], s.text[2], s.text[3])
	end
	-- the two corner spots: there only while the game shows its own
	for _, box in ipairs(f.corners or {}) do
		local c = box.info
		local shown = self:CornerShown(c)
		box:SetShown(shown)
		if shown then
			if box.SetBackdropColor then
				box:SetBackdropColor(s.chip[1], s.chip[2], s.chip[3], 1)
				box:SetBackdropBorderColor(s.line[1], s.line[2], s.line[3], 1)
			end
			box.head:SetText(W.CORNER:format(self:KeyLabel(boundKey(c.mod, c.fallback)), self:KeyLabel(c.trigger == "L" and keys.L or keys.R)))
			box.head:SetTextColor(s.text[1], s.text[2], s.text[3])   -- (2.7.0-beta5) its name off-white, as the boxes'
			box.own:SetTextColor(s.muted[1], s.muted[2], s.muted[3])
			box.icon = self:CornerIcon(c)
			if ns.SetIcon then ns.SetIcon(box.spot.glyph, box.icon, MEDIA .. "ui-lock.tga") else box.spot.glyph:SetTexture(box.icon) end
			box.spot.glyph:SetVertexColor(s.muted[1], s.muted[2], s.muted[3], 1)
			box.spot.bg:SetVertexColor(0, 0, 0, 0.35)
			box.spot.lock:SetVertexColor(s.muted[1], s.muted[2], s.muted[3], 0.9)
		end
	end
	f.lit, f.litMode = nil, nil
	self:Lights()
	-- the head
	local top = f.top or (-PAD - TITLE_H)
	local q = st.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[st.quality]
	local name = q and colored({ q.r, q.g, q.b }, st.name) or st.name
	local modL, R = self:KeyLabel(keys.L), self:KeyLabel(keys.R)
	local l1, l2, l3, l4 = "", "", "", ""
	local asking = st.mode == "ask" and st.ask
	f.oldIcon:SetShown(asking and true or false)
	f.arrow:SetShown(asking and true or false)
	f.icon:ClearAllPoints()
	f.icon:SetTexture(st.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
	local textX
	if asking then
		f.oldIcon:SetTexture(st.ask.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
		f.icon:SetSize(32, 32)
		f.icon:SetPoint("LEFT", f.arrow, "RIGHT", 4, 0)
		textX = PAD + 32 + 4 + 12 + 4 + 32 + 12
		l1 = W.HAS:format(self:Combo(st.ask.set, st.ask.i, keys), st.ask.name)
		l2 = W.REPLACE_Q:format(st.name)
		local had = st.ask.had
		if had.kind == "spell" then l3 = W.KEEP_SPELL:format(st.ask.name)
		elseif had.kind == "item" and self:ItemCount(had.id) > 0 then l3 = W.KEEP_ITEM:format(st.ask.name)
		elseif had.kind == "macro" then l3 = W.KEEP_MACRO
		else l3 = W.KEEP_OTHER end
	else
		f.icon:SetSize(40, 40)
		f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, top - 2)
		textX = PAD + 40 + 12
		if st.mode == "done" and st.done then
			l1 = colored(B.DONE_COLOR, W.DONE) .. " " .. W.DONE_ON:format(name, self:Combo(st.done.set, st.done.i, keys))
			l3 = self:UseLine(st.done.set, st.done.i, keys)
		else
			l1 = name .. "  " .. colored(s.muted, W.IN_BAGS:format(self:ItemCount(st.itemID)))
			l2 = W.PRESS
			l3 = W.HOLD:format(modL, R)
			l4 = st.note or (here and W.ALREADY:format(self:Combo(math.floor((here - 1) / B.PER_SET) + 1, (here - 1) % B.PER_SET + 1, keys))) or ""
		end
	end
	st.lines = { l1, l2, l3, l4 }
	local w = WIN_W - textX - PAD
	local y = top
	for k, l in ipairs({ f.l1, f.l2, f.l3, f.l4 }) do
		local t = st.lines[k]
		l:ClearAllPoints()
		l:SetWidth(w)
		l:SetText(t)
		l:SetShown(t ~= "")
		if t ~= "" then
			l:SetPoint("TOPLEFT", f, "TOPLEFT", textX, y)
			y = y - math.max(14, math.ceil((l.GetStringHeight and l:GetStringHeight()) or 14)) - 3
		end
	end
	f.l1:SetTextColor(s.text[1], s.text[2], s.text[3])
	f.l2:SetTextColor(ar, ag, ab)
	f.l3:SetTextColor(s.muted[1], s.muted[2], s.muted[3])
	f.l4:SetTextColor(ar, ag, ab)
end
