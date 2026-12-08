--[[ Controller support, built in (2.5.0-beta1; Shweep, 6 Dec 2026: "Baganator works perfectly as it is written with
a gamepad. So we need to do what they did including any edge cases they specifically handled for").

BagSmith's bags and bank work with the game's own Controller UI, the way the game's own bags do: each window tells the
game when it opens and closes (GamepadMode.FrameControlsManager), the game's navigation (SmartNavigation) moves a
selection over its buttons and does A (the button's own click) and B, and BagSmith adds what only it knows: which item
is next to which, from its own layout (sections, uneven rows, sections side by side), and keeping the selection in
view in its scroll area. Everything is off unless the game's Controller UI is on; mouse and keyboard play is unchanged.
The Gamepad companion (BagSmith_Gamepad) is retired.

How the game's controller code may be called from an addon (read in the client's own UI code, 1.60.1): the calls that
announce windows and set navigation links are designed for addons (wrapped by the game's SecureHelper), but are refused
in combat; never a field written on the game's own frames or managers, never a hook on a frame's own method (this
client breaks hooked frame methods). So:
- a window is announced one frame after it shows (its buttons exist by then), and its buttons found again one frame
  after that (the game's own bags do the same, "to avoid race conditions");
- in controller mode the bags and bank close when a fight starts and don't open during one (the game won't let an
  addon's window work with a controller in combat); what a fight interrupted is finished when it ends;
- controller mode switching on or off is followed live, through the game's own callbacks (InputUtil).

Words (Shweep, 6 Dec: "yes close and update our callout - slightly - to explain that we must do this per the client"):
"With a controller, your bags close when a fight starts, since the game won't let an addon's bags work with a
controller in combat. You can open them again once the fight is over."
]]
local ADDON, ns = ...
ns.filesRead = ns.filesRead or {}; ns.filesRead["Core/Controller.lua"] = true   -- (2.5.0-beta1) this file was read: Core/Init.lua's load check
local C = {}
ns.Controller = C

C.COMBAT_NOTE = "With a controller, your bags close when a fight starts, since the game won't let an addon's bags work with a controller in combat. You can open them again once the fight is over."
C.COMBAT_ERROR = "Your bags can't open with a controller during a fight."
-- The retired Gamepad companion still turned on: it drives the controller its own way (its own bindings, highlight and
-- combat driver), so BagSmith stays out of its way rather than both answering the same buttons.
C.COMPANION = "BagSmith_Gamepad"
C.COMPANION_NOTE = "Controller support is built into BagSmith now. The BagSmith Gamepad add-on is still on, so BagSmith leaves your controller to it. To use the built-in support, disable BagSmith Gamepad in the game's AddOns list."
C.GLOW_LAYOUT = "Dialog"   -- the game's focus glow shape (its diamond metal frame, close to the window's edge)

local DIRS = { "UP", "DOWN", "LEFT", "RIGHT" }
C.registered = {}   -- view -> true: announced to the game's frame manager
C.pendingHide = {}  -- view -> true: hidden in a fight, to be announced hidden once it ends
C.links = setmetatable({}, { __mode = "k" })   -- button -> { UP = target, ... } as last set (ours, never on the button)
C.lastPos = setmetatable({}, { __mode = "k" })  -- button -> { x, y } where it was at the last link
C.linked = setmetatable({}, { __mode = "k" })   -- view -> { [button] = true } linked last time
C.edgeLinked = setmetatable({}, { __mode = "k" })   -- view -> { [button] = true }: the tabs, their handle, the footer's buttons linked last time
C.back = setmetatable({}, { __mode = "k" })     -- view -> the list's button selected last: where the tabs and handle lead back to

-- The game's pieces, or nil on a client without them.
local function fcm() return GamepadMode and GamepadMode.FrameControlsManager or nil end
local function nav() return SmartNavigation end
local function dirKey(d) return SMART_NAV_INPUT_DIRECTION and SMART_NAV_INPUT_DIRECTION[d] or d end

-- Whether the game would refuse its controller calls from an addon now: in a fight.
function C:Locked()
	if InCombatLockdown() then return true end
	if C_RestrictedActions and type(C_RestrictedActions.IsAddOnRestrictionActive) == "function" and Enum and Enum.AddOnRestrictionType then
		local ok, on = pcall(C_RestrictedActions.IsAddOnRestrictionActive, Enum.AddOnRestrictionType.Combat)
		if ok and on then return true end
	end
	return false
end

-- Controller mode: the game's Controller UI is on (and the client has one).
function C:On()
	if not (InputUtil and type(InputUtil.IsGamepadUIEnabled) == "function") then return false end
	local ok, on = pcall(InputUtil.IsGamepadUIEnabled)
	return ok and on and true or false
end

-- The windows that join the game's controller navigation: the bags and the bank.
function C:Views()
	local out, W = {}, ns.Window
	if W and W.main then out[#out + 1] = W.main end
	if W and W.bank then out[#out + 1] = W.bank end
	return out
end
local function viewOf(frame) for _, v in ipairs(C:Views()) do if v.frame == frame then return v end end end

------------------------------------------------------------------------
-- Set up once per window, the first time controller mode is on
------------------------------------------------------------------------
-- The focused window's glow: the game's own (FrameGlowTemplate), on a holder frame of ours that names the glow's shape,
-- so nothing is written on the window itself beyond the handlers the game asks windows for.
local function makeGlow(view)
	if view.ctlGlow ~= nil then return view.ctlGlow end
	view.ctlGlow = false
	local holder = CreateFrame("Frame", nil, view.frame)
	holder:SetAllPoints(view.frame)
	holder.layoutType = C.GLOW_LAYOUT
	local ok, glow = pcall(CreateFrame, "Frame", nil, holder, "FrameGlowTemplate")
	if ok and glow then
		glow:Hide()
		view.ctlGlow = glow
	end
	view.ctlGlowHolder = holder
	return view.ctlGlow
end
function C:Setup(view)
	if view.ctlSetup then return end
	view.ctlSetup = true
	local f = view.frame
	makeGlow(view)
	-- what the game's frame manager calls on the window it focuses and unfocuses: the glow
	-- (2.5.0-beta2) its keys; (2.5.0-beta3) its button prompts
	f.StartFocus = function() if view.ctlGlow then view.ctlGlow:Show() end; C:BindKeys(view); C:ShowPrompts(view) end
	f.EndFocus = function() if view.ctlGlow then view.ctlGlow:Hide() end; C:UnbindKeys(view); C:HidePrompts(view) end
	-- B: put back what you're holding; otherwise close the window (the game's own bags do the same)
	f.SmartNavigationCloseHandler = function() return C:Back(view) end
	-- a selection the game made: keep it in view in BagSmith's scroll area (the game's links never scroll it)
	f.SmartNavigationOnSelect = function(_, btn) C:ScrollIntoView(view, btn); C:NoteSelected(view, btn) end
	-- the game asks for its navigation info when it first focuses the window: start on the first item
	local SN = nav()
	if SN and type(SN.SetSmartNavPanelInfoAddedCallback) == "function" then
		pcall(SN.SetSmartNavPanelInfoAddedCallback, SN, f, function() C:Target(view, C:FirstItem(view)) end)
	end
	-- not for a controller (yet): the search box (typing comes with the View button, a later beta) and the resize grip
	if type(SmartNavigation_MarkFrameIgnored) == "function" then
		if view.search then pcall(SmartNavigation_MarkFrameIgnored, view.search) end
		if view.grip then pcall(SmartNavigation_MarkFrameIgnored, view.grip) end
	end
end

------------------------------------------------------------------------
-- Windows the game knows about
------------------------------------------------------------------------
-- Whether the bags window is open because one of the game's windows opened (a vendor, a bank...): it doesn't take
-- the controller's focus from that window (Core/Hooks.lua knows).
function C:AutoOpened(view)
	return view and view.isMain and ns.BagsAutoOpened and ns:BagsAutoOpened() or false
end
-- A window shown: in a fight, with a controller, it can't stay open; otherwise it's announced one frame later.
function C:Shown(view)
	if not self.enabled then return end
	if self:Locked() then
		view.ctlRefused = true
		view:Hide()
		if UIErrorsFrame and UIErrorsFrame.AddMessage then UIErrorsFrame:AddMessage(C.COMBAT_ERROR, 1, 0.1, 0.1) end
		return
	end
	local token = (view.ctlShowToken or 0) + 1
	view.ctlShowToken = token
	C_Timer.After(0, function()
		if token ~= view.ctlShowToken or not (self.enabled and view.frame:IsShown()) or self:Locked() then return end
		self:Announce(view)
	end)
end
function C:Announce(view)
	local M = fcm()
	if not M or type(M.FrameShown) ~= "function" then return end
	self:Setup(view)
	-- opened by the game's window while the player is already using the controller there: shown, not focused
	if self:AutoOpened(view) and M.isUIFocused then pcall(M.FrameShown, M, view.frame, false, false)
	else pcall(M.FrameShown, M, view.frame) end
	self.registered[view] = true
	self:HideGameFrames(view)
	-- its buttons found once they're all in place, and linked
	C_Timer.After(0, function() if view.frame:IsShown() and not self:Locked() then self:Link(view, true) end end)
end
-- The game's own frames BagSmith stands in for must not hold the controller's focus: the bank frame BagSmith keeps
-- shown but out of sight, and the game's bags if the game opened them.
function C:HideGameFrames(view)
	local M = fcm()
	if not (M and type(M.FrameHidden) == "function") then return end
	local listed = type(M.shownFrames) == "table" and M.shownFrames or nil
	local function hide(frame)
		if not frame then return end
		if listed then
			local found = false
			for _, f in ipairs(listed) do if f == frame then found = true end end
			if not found then return end
		end
		pcall(M.FrameHidden, M, frame)
	end
	if view.isBank and ns.Bank and ns.Bank.Replacing and ns.Bank:Replacing() then hide(_G.BankFrame) end
	hide(_G.ContainerFrameCombinedBags)
end
-- A window hidden: the game is told at once, or once the fight is over.
function C:Hidden(view)
	view.ctlShowToken = (view.ctlShowToken or 0) + 1
	if not self.registered[view] then return end
	if self:Locked() then self.pendingHide[view] = true; return end
	self:Unannounce(view)
end
function C:Unannounce(view)
	self:UnbindKeys(view)
	self:HidePrompts(view)
	local M = fcm()
	self.registered[view], self.pendingHide[view] = nil, nil
	if view.ctlGlow then view.ctlGlow:Hide() end
	if M and type(M.FrameHidden) == "function" then pcall(M.FrameHidden, M, view.frame) end
	local SN = nav()
	if SN and type(SN.GetActiveFrame) == "function" and SN:GetActiveFrame() == view.frame and type(SN.HandlePanelClose) == "function" then
		pcall(SN.HandlePanelClose, SN, view.frame)
	end
end

------------------------------------------------------------------------
-- B
------------------------------------------------------------------------
function C:Back(view)
	if CursorHasItem and CursorHasItem() then if ClearCursor then ClearCursor() end; return true end
	view:Hide()
	return true
end

------------------------------------------------------------------------
-- Which button is next to which (from BagSmith's own layout)
------------------------------------------------------------------------
local function isButton(b)
	local t = b and b.GetObjectType and b:GetObjectType()
	return t == "Button" or t == "ItemButton" or t == "CheckButton"
end
-- A button's place in its window's list: left, top, width, height (from where the layout put it).
local function place(b)
	local p, _, _, x, y = b:GetPoint(1)
	if p ~= "TOPLEFT" or not x then return nil end
	return x, -(y or 0), b:GetWidth() or 0, b:GetHeight() or 0
end
C.Place = place
-- The buttons of a window's list that a controller moves over: its section headers and items, as laid out.
function C:Elements(view)
	local out = {}
	for _, b in ipairs(view.used or {}) do
		if b:IsShown() and isButton(b) then
			local x, y, w, h = place(b)
			if x then out[#out + 1] = { b = b, x = x, y = y, w = w, h = h, item = b.rec ~= nil } end
		end
	end
	return out
end
-- The first item in reading order (top row first, then left), else the first button.
function C:FirstItem(view)
	local best
	for _, e in ipairs(self:Elements(view)) do
		if e.item and (not best or e.y < best.y - 0.5 or (math.abs(e.y - best.y) <= 0.5 and e.x < best.x)) then best = e end
	end
	if not best then best = self:Elements(view)[1] end
	return best and best.b or nil
end
-- Each button's neighbour in each direction, within its own column of sections first (sections side by side are
-- blocks side by side; an item's column is its section header's width):
-- - right / left: the nearest button on the same row band (vertical spans overlap) on that side, which may be in the
--   section beside it; at a row's end, the first button of the next row down (right) or the last of the row above
--   (left), in the same column;
-- - down / up: the nearest row on that side in the same column (any column if none), and in it the button whose
--   span overlaps this one's, else the closest across (so a short last row is reached from any column, and a section
--   header goes down to its first item);
-- - nothing: the game's own navigation takes over (the toolbar above, the footer below, the tabs at the sides).
local TOL = 1
local function overlapsV(a, b) return a.y < b.y + b.h - TOL and b.y < a.y + a.h - TOL end
local function overlapsH(a, b) return a.x < b.x + b.w - TOL and b.x < a.x + a.w - TOL end
local function spansOverlap(a, b) return (not a) or (not b) or (a[1] < b[1] + b[2] - TOL and b[1] < a[1] + a[2] - TOL) end
function C:Neighbours(els)
	-- each section's column: its header's span; an item takes its section header's
	local lane = {}
	for _, e in ipairs(els) do if not e.item and e.b.laneId ~= nil then lane[e.b.laneId] = { e.x, e.w } end end
	for _, e in ipairs(els) do
		if e.item then e.col = e.b.inLane ~= nil and lane[e.b.inLane] or nil
		else e.col = e.b.laneId ~= nil and lane[e.b.laneId] or nil end
	end
	local function sameCol(a, b) return spansOverlap(a.col, b.col) end
	local out = {}
	for _, e in ipairs(els) do
		local n = {}
		local r, l
		for _, o in ipairs(els) do
			if o ~= e and overlapsV(e, o) then
				if o.x > e.x + TOL and (not r or o.x < r.x) then r = o end
				if o.x < e.x - TOL and (not l or o.x > l.x) then l = o end
			end
		end
		local function vertical(sign)
			local cands, inCol = {}, {}
			for _, o in ipairs(els) do
				if o ~= e then
					local dy = sign > 0 and (o.y - (e.y + e.h)) or (e.y - (o.y + o.h))
					if dy >= -TOL then
						local c = { o = o, dy = dy }
						cands[#cands + 1] = c
						if sameCol(e, o) then inCol[#inCol + 1] = c end
					end
				end
			end
			local pool = #inCol > 0 and inCol or cands
			local minDy
			for _, c in ipairs(pool) do if not minDy or c.dy < minDy then minDy = c.dy end end
			local best, bestKey
			for _, c in ipairs(pool) do
				if c.dy <= minDy + TOL then
					local key = (overlapsH(e, c.o) and 0 or 1) * 1e6 + math.abs(c.o.x - e.x)
					if not bestKey or key < bestKey then best, bestKey = c.o, key end
				end
			end
			return best
		end
		local d, u = vertical(1), vertical(-1)
		if not r then
			local nx
			for _, o in ipairs(els) do
				if o ~= e and sameCol(e, o) and o.y > e.y + TOL and (not nx or o.y < nx.y - TOL or (math.abs(o.y - nx.y) <= TOL and o.x < nx.x)) then nx = o end
			end
			r = nx
		end
		if not l then
			local pv
			for _, o in ipairs(els) do
				if o ~= e and sameCol(e, o) and o.y < e.y - TOL and (not pv or o.y > pv.y + TOL or (math.abs(o.y - pv.y) <= TOL and o.x > pv.x)) then pv = o end
			end
			l = pv
		end
		n.RIGHT, n.LEFT, n.DOWN, n.UP = r and r.b, l and l.b, d and d.b, u and u.b
		out[e.b] = n
	end
	return out
end
-- Set the links on the game's navigation, only where they changed; buttons no longer in the list lose theirs. Then
-- the game finds the window's buttons again, and a selection whose button went keeps its place (the nearest button).
function C:Link(view, refresh)
	if not self.enabled or self:Locked() or not view.frame:IsShown() then return end
	local add, clearDir, clearAll = SmartNavigation_AddJumpNavigationOverride, SmartNavigation_ClearJumpNavigationOverridesInDirection, SmartNavigation_ClearJumpNavigationOverrides
	if type(add) ~= "function" then return end
	local els = self:Elements(view)
	local want = self:Neighbours(els)
	-- (2.5.0-beta2) a row's first (tabs on the left) or last (on the right) button leads out to the tabs' handle, or the
	-- current tab, instead of wrapping within the list
	local side, door = self:EdgeDoor(view)
	if door and (side == "left" or side == "right") then
		local dir = side == "left" and "LEFT" or "RIGHT"
		for _, e in ipairs(els) do if self:AtRowEdge(els, e, side) then want[e.b][dir] = door end end
	end
	local changed = false
	local now = {}
	for _, e in ipairs(els) do
		local b = e.b
		now[b] = true
		local had = self.links[b] or {}
		local n = want[b]
		for _, d in ipairs(DIRS) do
			if had[d] ~= n[d] then
				changed = true
				if n[d] then pcall(add, b, dirKey(d), n[d]) elseif type(clearDir) == "function" then pcall(clearDir, b, dirKey(d)) end
			end
		end
		self.links[b] = n
	end
	for b in pairs(self.linked[view] or {}) do
		if not now[b] then
			changed = true
			if type(clearAll) == "function" then pcall(clearAll, b) end
			self.links[b] = nil
		end
	end
	self.linked[view] = now
	if self:LinkEdges(view, els, now) then changed = true end
	local SN = nav()
	if SN and (changed or refresh) and type(SN.RefreshButtonGroups) == "function" then pcall(SN.RefreshButtonGroups, SN, view.frame) end
	-- the selection: its button gone, the nearest one where it was
	if SN and type(SN.GetActiveFrame) == "function" and SN:GetActiveFrame() == view.frame and type(SN.GetCurrentButton) == "function" then
		local cur = SN:GetCurrentButton()
		if cur and not now[cur] then
			local at = self.lastPos[cur]
			local best, bestD
			if at then
				for _, e in ipairs(els) do
					local dd = (e.x - at[1]) ^ 2 + (e.y - at[2]) ^ 2
					if not bestD or dd < bestD then best, bestD = e, dd end
				end
			end
			self:Target(view, best and best.b or self:FirstItem(view))
		end
	end
	for _, e in ipairs(els) do self.lastPos[e.b] = { e.x, e.y } end
	-- (2.5.0-beta3) the prompts: under whatever hangs below the window now, and for the button chosen now
	self:PlacePrompts(view)
	self:RefreshPrompts(view)
end
------------------------------------------------------------------------
-- The tabs and their handle (2.5.0-beta2, Shweep on beta1: "moving to the collapsed tab handle wasn't easy")
------------------------------------------------------------------------
-- The collapse handle sits on the window's edge, partly outside it, and the tabs outside the window beyond it. The list's
-- own links never left the list (a row's first button wrapped to the row above), and the game's own guess passed the
-- small handle by. So: the list's edge leads to the handle (or the current tab, with no handle), the handle on to the
-- current tab when the tabs are out, and both back to the list's button selected last; with the tabs below, the
-- footer's buttons lead down to them.
-- The side ("left", "right" or "bottom"), the handle if shown, the current tab (else the first) and the tabs shown.
function C:EdgePieces(view)
	local h = view.tabHandle
	if not (h and h.IsShown and h:IsShown()) then h = nil end
	local tabs, current = {}, nil
	if view.tabsOut and not view.tabsAway and view.tabs and view.tabs.IsShown and view.tabs:IsShown() then
		for _, b in ipairs(view.tabButtons or {}) do
			if b:IsShown() then
				tabs[#tabs + 1] = b
				if view.st and b.sheet ~= nil and b.sheet == view.st.sheet then current = b end
			end
		end
	end
	local side = (h and view.tabsHandleAt) or (#tabs > 0 and (view.tabsSide or "bottom")) or nil
	if not side then return nil end
	return side, h, current or tabs[1], tabs
end
-- The first piece out from the list: the handle, else the current tab.
function C:EdgeDoor(view)
	local side, h, tab = self:EdgePieces(view)
	return side, h or tab
end
-- A button at the start (left) or end (right) of its row: nothing beside it on that side.
function C:AtRowEdge(els, e, side)
	for _, o in ipairs(els) do
		if o ~= e and overlapsV(e, o) then
			if side == "left" and o.x < e.x - TOL then return false end
			if side == "right" and o.x > e.x + TOL then return false end
		end
	end
	return true
end
-- Where the tabs and handle lead back to: the list's button selected last, while it's still shown there; else the first
-- item.
function C:BackTarget(view, now)
	local b = self.back[view]
	if b and b.IsShown and b:IsShown() and (not now or now[b]) then return b end
	return self:FirstItem(view)
end
function C:NoteSelected(view, btn)
	self:BindUse(view, btn)
	if not (btn and self.linked[view] and self.linked[view][btn]) then return end
	if self.back[view] == btn then return end
	self.back[view] = btn
	if not self:Locked() then self:LinkEdges(view, nil, self.linked[view]) end
end
-- One link on a button outside the list, set only when it changed. True when it did.
local function setEdge(b, d, target)
	local had = C.links[b] or {}
	if had[d] == target then return false end
	if target then
		if type(SmartNavigation_AddJumpNavigationOverride) == "function" then pcall(SmartNavigation_AddJumpNavigationOverride, b, dirKey(d), target) end
	elseif type(SmartNavigation_ClearJumpNavigationOverridesInDirection) == "function" then
		pcall(SmartNavigation_ClearJumpNavigationOverridesInDirection, b, dirKey(d))
	end
	had[d] = target; C.links[b] = had
	return true
end
-- The handle's, the tabs' and (tabs below) the footer's links. True when any changed.
function C:LinkEdges(view, els, now)
	if type(SmartNavigation_AddJumpNavigationOverride) ~= "function" then return false end
	local side, h, tab, tabs = self:EdgePieces(view)
	local changed, seen = false, {}
	if side then
		local toList = (side == "left" and "RIGHT") or (side == "right" and "LEFT") or "UP"
		local away = (side == "left" and "LEFT") or (side == "right" and "RIGHT") or "DOWN"
		local back = self:BackTarget(view, now)
		if h then
			seen[h] = true
			if setEdge(h, toList, back) then changed = true end
			if setEdge(h, away, tab) then changed = true end
		end
		for _, t in ipairs(tabs or {}) do
			seen[t] = true
			if setEdge(t, toList, h or back) then changed = true end
		end
		-- tabs below the window: the footer's buttons lead down to them (the list's own bottom row goes to the footer)
		if side == "bottom" and view.footer and view.footer.GetChildren then
			for _, c in ipairs({ view.footer:GetChildren() }) do
				if c.IsShown and c:IsShown() and isButton(c) then
					seen[c] = true
					if setEdge(c, "DOWN", h or tab) then changed = true end
				end
			end
		end
	end
	-- pieces no longer there (the tabs folded, moved or hidden) lose their links
	for b in pairs(self.edgeLinked[view] or {}) do
		if not seen[b] then
			if type(SmartNavigation_ClearJumpNavigationOverrides) == "function" then pcall(SmartNavigation_ClearJumpNavigationOverrides, b) end
			self.links[b] = nil
			changed = true
		end
	end
	self.edgeLinked[view] = seen
	return changed
end
------------------------------------------------------------------------
-- The shoulder buttons and Use (2.5.0-beta2; the plan, item 14: "LB / RB: agreed": the previous / next section inside the
-- window you're in; X Use, as the game's own bags)
------------------------------------------------------------------------
-- The game's own bags take these through the game's binding groups, and its Use is a click the game makes on the item
-- button. Neither is open to an addon without risk: switching a group off sets the game's own A and B handling again from
-- addon code, and the game's click is its own (read in the client's UI code, 8 Dec). So BagSmith binds the keys itself,
-- to buttons of its own, only while one of its windows has the controller's focus and never in a fight (with a
-- controller the bags close then anyway): the shoulders to two hidden buttons that move the selection
-- (SetTargetButtonForFrame), and Use straight to the item button chosen, as a right-click, the same click a mouse makes.
-- (2.5.0-beta3) More Actions the same way: to a hidden button that opens BagSmith's own item menu (the game's More
-- Actions menu is its own: it suspends the window with a call the game refuses from an addon).
C.KEY_PREV = GAMEPAD_SHOULDER_LEFT or "PADLSHOULDER"
C.KEY_NEXT = GAMEPAD_SHOULDER_RIGHT or "PADRSHOULDER"
C.KEY_USE = GAMEPAD_FACE_LEFT or "PAD3"
C.KEY_MORE = GAMEPAD_FACE_TOP or "PAD4"
C.KEY_SELECT = GAMEPAD_FACE_BOTTOM or "PAD1"
C.KEY_BACK = GAMEPAD_FACE_RIGHT or "PAD2"
C.MORE_BUTTON = "BagSmithControllerMoreActions"
local function canBind() return type(SetOverrideBindingClick) == "function" and type(SetOverrideBinding) == "function" and type(ClearOverrideBindings) == "function" end
function C:BindOwner()
	if self.bindOwner then return self.bindOwner end
	self.bindOwner = CreateFrame("Frame", "BagSmithControllerKeys", UIParent)
	for _, j in ipairs({ { "BagSmithControllerPrevSection", -1 }, { "BagSmithControllerNextSection", 1 } }) do
		local b = CreateFrame("Button", j[1], UIParent)
		b:Hide()
		local step = j[2]
		b:SetScript("OnClick", function() C:JumpSection(step) end)
	end
	local more = CreateFrame("Button", C.MORE_BUTTON, UIParent)
	more:Hide()
	more:SetScript("OnClick", function() C:MoreActions() end)
	return self.bindOwner
end
function C:BindKeys(view)
	if not (self.enabled and canBind()) or self:Locked() then return end
	local o = self:BindOwner()
	pcall(ClearOverrideBindings, o)
	pcall(SetOverrideBindingClick, o, true, C.KEY_PREV, "BagSmithControllerPrevSection")
	pcall(SetOverrideBindingClick, o, true, C.KEY_NEXT, "BagSmithControllerNextSection")
	self.boundView, self.useBound = view, nil
	local SN = nav()
	local cur = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	self:BindUse(view, cur)
end
-- view nil: whichever window has them
function C:UnbindKeys(view)
	if view and self.boundView ~= view then return end
	if not (self.boundView or self.useBound) then return end
	if canBind() and self.bindOwner and not self:Locked() then pcall(ClearOverrideBindings, self.bindOwner) end
	self.boundView, self.useBound = nil, nil
end
-- The chosen button's item button name, when it holds an item (not an empty slot, a header, a tab).
function C:ItemName(btn)
	return btn and btn.rec and not btn.rec.empty and btn.GetName and btn:GetName() or nil
end
-- Use and (2.5.0-beta3) More Actions follow the chosen button: on an item, Use is that item's own button and More
-- Actions BagSmith's menu for it; elsewhere nothing of ours (the game's own handling)
function C:BindUse(view, btn)
	if self.boundView ~= view or not canBind() or self:Locked() then return end
	local name = self:ItemName(btn)
	if name == self.useBound then return end
	if name then
		pcall(SetOverrideBindingClick, self.bindOwner, true, C.KEY_USE, name, "RightButton")
		pcall(SetOverrideBindingClick, self.bindOwner, true, C.KEY_MORE, C.MORE_BUTTON)
	else
		pcall(SetOverrideBinding, self.bindOwner, true, C.KEY_USE, nil)
		pcall(SetOverrideBinding, self.bindOwner, true, C.KEY_MORE, nil)
	end
	self.useBound = name
end
-- The sections' headers in reading order (top first, then left).
function C:SectionHeads(view)
	local heads = {}
	for _, e in ipairs(self:Elements(view)) do
		if not e.item and e.b.laneId ~= nil then heads[#heads + 1] = e end
	end
	table.sort(heads, function(a, b) if math.abs(a.y - b.y) > 0.5 then return a.y < b.y end return a.x < b.x end)
	return heads
end
-- The shoulders: the previous / next section's header, round from the last to the first; brought into view first.
function C:JumpSection(step)
	local view = self.boundView
	if not (view and self.enabled) or self:Locked() then return end
	local heads = self:SectionHeads(view)
	if #heads == 0 then return end
	local SN = nav()
	local cur = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	local lane = cur and (cur.rec and cur.inLane or cur.laneId)
	local at
	for i, e in ipairs(heads) do if lane ~= nil and e.b.laneId == lane then at = i end end
	local i
	if not at then i = step > 0 and 1 or #heads
	elseif cur and not cur.rec and step < 0 then i = at - 1   -- on a header: the one before it
	elseif cur and cur.rec and step < 0 then i = at           -- inside a section: back to its own header first
	else i = at + step end
	if i < 1 then i = #heads elseif i > #heads then i = 1 end
	local target = heads[i].b
	self:ScrollIntoView(view, target)
	self:Target(view, target)
end
function C:Target(view, btn)
	local SN = nav()
	if btn and SN and type(SN.SetTargetButtonForFrame) == "function" and not self:Locked() then pcall(SN.SetTargetButtonForFrame, SN, view.frame, btn) end
end

------------------------------------------------------------------------
-- More Actions (2.5.0-beta3; Shweep: "Y opens More Actions using BagSmith's own item menu")
------------------------------------------------------------------------
-- BagSmith's item menu (Move to Section, Favorite, Mark as Junk, Track as Currency, Reset to Its Original Section, and
-- Share in Chat), opened beside the chosen item and handed to the game as a pop-up: the controller moves through its
-- entries, A picks one, B closes it, and either way the selection goes back to the item. The rows with nothing to do
-- (titles, greyed entries) are passed over.
function C:MoreActions()
	local view = self.boundView
	if not (view and self.enabled) or self:Locked() then return end
	local SN = nav()
	local btn = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	if not self:ItemName(btn) then return end
	local S = ns.Sections
	if not (S and S.ItemMenu) then return end
	local m = S:ItemMenu(btn.rec, btn, { controller = true })
	if not m then return end
	self:PlaceMenu(m, btn)
	self:MenuOpened(m, view)
	return m
end
-- Beside the item, on the side with more room (the game's own menus do the same).
function C:PlaceMenu(m, btn)
	m:ClearAllPoints()
	local right = false
	local ok, x = pcall(btn.GetCenter, btn)
	if ok and x and UIParent then
		local sw = (UIParent:GetWidth() or 0) * (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1)
		right = x * (btn.GetEffectiveScale and btn:GetEffectiveScale() or 1) > sw / 2
	end
	if right then m:SetPoint("TOPRIGHT", btn, "TOPLEFT", -4, 0) else m:SetPoint("TOPLEFT", btn, "TOPRIGHT", 4, 0) end
end
local function liveRow(r) return r:IsShown() and (r.fn ~= nil or r.arrowDir ~= nil) end
function C:MarkMenuRows(m)
	local mark, clear = SmartNavigation_MarkFrameIgnored, SmartNavigation_ClearIgnoreStatus
	if type(mark) ~= "function" or type(clear) ~= "function" then return end
	for _, r in ipairs(m.rows or {}) do
		if liveRow(r) then pcall(clear, r) else pcall(mark, r) end
	end
end
function C:MenuOpened(m, view)
	self.menu = m
	m.ctlOpen = true
	m.SmartNavigationCloseHandler = function() m:Hide(); return true end
	if not m.ctlHooked then
		m.ctlHooked = true
		m:HookScript("OnHide", function(fr) C:MenuClosed(fr) end)
	end
	self:MarkMenuRows(m)
	local M = fcm()
	if M and type(M.HandlePopupShown) == "function" then pcall(M.HandlePopupShown, M, m)
	elseif M and type(M.FrameShown) == "function" then pcall(M.FrameShown, M, m, true) end
	-- start on its first entry
	for _, r in ipairs(m.rows or {}) do
		if r:IsShown() and r.fn then self:TargetIn(m, r); break end
	end
end
-- Drawn again while open (a scroll arrow): the rows found again; a selection on an arrow that is spent moves to the
-- nearest entry.
function C:MenuDrawn(m)
	if not (m.ctlOpen and self.enabled) or self:Locked() then return end
	self:MarkMenuRows(m)
	local SN = nav()
	if SN and type(SN.RefreshButtonGroups) == "function" then pcall(SN.RefreshButtonGroups, SN, m) end
	local cur = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	local rows = m.rows or {}
	local at
	for i, r in ipairs(rows) do if r == cur then at = i end end
	if not at or liveRow(rows[at]) then return end
	for d = 1, #rows do
		for _, i in ipairs({ at + d, at - d }) do
			if rows[i] and liveRow(rows[i]) then self:TargetIn(m, rows[i]); return end
		end
	end
end
function C:MenuClosed(m)
	if not m.ctlOpen then return end
	m.ctlOpen = nil
	if self:Locked() then self.menuPending = m; return end
	self:ForgetMenu(m)
end
-- The game told the pop-up is gone (it gives the controller back to the window it came from), and forgets its place.
function C:ForgetMenu(m)
	local M = fcm()
	if M and type(M.HandlePopupHide) == "function" then pcall(M.HandlePopupHide, M, m)
	elseif M and type(M.FrameHidden) == "function" then pcall(M.FrameHidden, M, m) end
	local SN = nav()
	if SN and type(SN.HandlePanelClose) == "function" then pcall(SN.HandlePanelClose, SN, m) end
end
function C:TargetIn(frame, btn)
	local SN = nav()
	if btn and SN and type(SN.SetTargetButtonForFrame) == "function" and not self:Locked() then pcall(SN.SetTargetButtonForFrame, SN, frame, btn) end
end

------------------------------------------------------------------------
-- Button prompts (2.5.0-beta3): what the buttons do, under the window
------------------------------------------------------------------------
-- The game's own prompt strip, with its own pictures of the controller's buttons, showing only: Select, Use, More
-- Actions, the shoulders for the sections, Back or Close. None of them binds a key (the game's own handling, and
-- BagSmith's own bindings above, do the work), so the strip never changes the game's A and B. With the tabs hanging
-- below the window it sits under them (Shweep: a custom anchor), else under the window (or the tabs' handle).
C.PROMPT_GAP = 4
C.SECTIONS_LABEL = "Sections"
local function useLabel()
	if MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown() then return CONTEXT_ACTION_LABEL_SELL or "Sell" end
	local W = ns.Window
	if W and W.bank and W.bank.frame and W.bank.frame:IsShown() then return CONTEXT_ACTION_LABEL_MOVE or "Move" end
	local SN = nav()
	local b = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	local id = b and b.rec and b.rec.itemID
	local eq = (C_Item and C_Item.IsEquippableItem) or IsEquippableItem
	if id and type(eq) == "function" then
		local ok, yes = pcall(eq, id)
		if ok and yes then return CONTEXT_ACTION_LABEL_EQUIP or "Equip" end
	end
	return CONTEXT_ACTION_LABEL_USE or "Use"
end
C.UseLabel = useLabel
local function backLabel()
	if CursorHasItem and CursorHasItem() then return FRAME_ACTION_BACK or "Back" end
	return FRAME_ACTION_CLOSE or "Close"
end
C.BackLabel = backLabel
local function onItem()
	local SN = nav()
	local b = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	return C:ItemName(b) ~= nil
end
function C:MakePrompts(view)
	if view.ctlPrompts ~= nil then return view.ctlPrompts end
	view.ctlPrompts = false
	local G = GamepadSharedUtility
	if not (G and type(G.CreatePromptedBindingFooter) == "function" and type(G.CreateExtensiblePromptedBinding) == "function") then return false end
	local VIS = PromptedBindingMixin and PromptedBindingMixin.VISIBILITY_TYPE or {}
	local always, ifUsable = VIS.ALWAYS or 1, VIS.ONLY_IF_USABLE or 2
	local ok, footer = pcall(function()
		local ft = G.CreatePromptedBindingFooter(view.frame, view.isBank and "BagSmithBankPrompts" or "BagSmithBagsPrompts")
		local function prompt(keys, name, label, cond, vis)
			local p = G.CreateExtensiblePromptedBinding(keys, name)
			p:AddFooterBinding({ label = label, conditions = cond, visibilityType = vis })
			ft:AddPromptedBinding(p)
		end
		local clickable = type(SmartNavigation_IsCurrentButtonClickable) == "function" and SmartNavigation_IsCurrentButtonClickable or nil
		prompt(C.KEY_SELECT, "BagSmithSelectPrompt", ACTION_LABEL_SELECT or "Select", clickable, always)
		prompt(C.KEY_USE, "BagSmithUsePrompt", useLabel, onItem, ifUsable)
		prompt(C.KEY_MORE, "BagSmithMoreActionsPrompt", CONTEXT_ACTION_LABEL_MORE_ACTIONS or "More Actions", onItem, ifUsable)
		prompt({ C.KEY_PREV, C.KEY_NEXT }, "BagSmithSectionsPrompt", C.SECTIONS_LABEL, function() return #C:SectionHeads(view) > 0 end, ifUsable)
		prompt(C.KEY_BACK, "BagSmithBackPrompt", backLabel, nil, always)
		ft:Finalize()
		return ft
	end)
	if ok and footer then view.ctlPrompts = footer end
	return view.ctlPrompts
end
-- How far a piece hangs below the window's bottom edge.
local function dropBelow(f, piece)
	local okF, fb = pcall(f.GetBottom, f)
	local okP, pb = pcall(piece.GetBottom, piece)
	if okF and okP and fb and pb then return math.max(0, fb - pb) end
	return 0
end
function C:PlacePrompts(view)
	local ft = view.ctlPrompts
	if not ft then return end
	local f = view.frame
	local rel, y = f, -C.PROMPT_GAP
	if view.tabsOut and not view.tabsSide and not view.tabsAway and view.tabs and view.tabs:IsShown() then
		rel = view.tabs   -- the tabs hang below the window: under them
	elseif view.tabsHandleAt == "bottom" and view.tabHandle and view.tabHandle:IsShown() then
		y = -(dropBelow(f, view.tabHandle) + C.PROMPT_GAP)   -- their handle does: under it
	end
	if view.ctlPromptsRel == rel and view.ctlPromptsY == y then return end
	view.ctlPromptsRel, view.ctlPromptsY = rel, y
	pcall(ft.SetCustomAnchor, ft, { SetPoint = function(_, region) region:SetPoint("TOPLEFT", rel, "BOTTOMLEFT", 0, y) end })
	pcall(ft.ApplyInputLegendAttachment, ft)
end
function C:ShowPrompts(view)
	if not self.enabled or self:Locked() then return end
	local ft = self:MakePrompts(view)
	if not ft then return end
	self:PlacePrompts(view)
	if pcall(ft.ShowAndActivateBindings, ft) then view.ctlPromptsShown = true end
end
function C:HidePrompts(view)
	local ft = view.ctlPrompts
	if not (ft and view.ctlPromptsShown) then return end
	view.ctlPromptsShown = nil
	pcall(ft.HideAndDeactivateBindings, ft)
end
-- view nil: every window's
function C:RefreshPrompts(view)
	for _, v in ipairs(view and { view } or self:Views()) do
		if v.ctlPromptsShown and v.ctlPrompts then pcall(v.ctlPrompts.Refresh, v.ctlPrompts) end
	end
end

------------------------------------------------------------------------
-- Keep the selection in view (the game's links don't scroll BagSmith's list)
------------------------------------------------------------------------
function C:ScrollIntoView(view, btn)
	local sf = view.scroll
	if not (sf and btn and sf.GetVerticalScroll) then return end
	local _, rel = btn:GetPoint(1)
	if rel ~= view.child then return end
	local _, top, _, h = place(btn)
	if not top then return end
	local cur, visible = sf:GetVerticalScroll() or 0, sf:GetHeight() or 0
	local margin = 4
	local want
	if top - margin < cur then want = top - margin
	elseif top + h + margin > cur + visible then want = top + h + margin - visible end
	if not want then return end
	local range = view.ScrollRange and view:ScrollRange() or want
	want = math.max(0, math.min(want, range or want))
	if view.SetScrollTagged then view:SetScrollTagged(want, "controller") else sf:SetVerticalScroll(want) end
	if view.SyncScrollBar then view:SyncScrollBar() end
end

------------------------------------------------------------------------
-- Combat, with a controller
------------------------------------------------------------------------
function C:CombatStarted()
	-- (2.5.0-beta3) the item menu first, while the game still takes the news (its window closes just after)
	if self.menu and self.menu.ctlOpen and self.menu:IsShown() then self.menu:Hide() end
	self:UnbindKeys()   -- (2.5.0-beta2) before the fight's lock: bindings can't be changed in it
	if not self.enabled then return end
	local closed = false
	for _, view in ipairs(self:Views()) do
		if view.frame:IsShown() then view:Hide(); closed = true end
	end
	if closed and BagSmithDB and not BagSmithDB.controllerCombatNoted then
		BagSmithDB.controllerCombatNoted = true
		ns:Print(C.COMBAT_NOTE)
	end
end
function C:CombatEnded()
	if self.menuPending then local m = self.menuPending; self.menuPending = nil; self:ForgetMenu(m) end
	for view in pairs(self.pendingHide) do
		if not view.frame:IsShown() then self:Unannounce(view) else self.pendingHide[view] = nil end
	end
	if not self.enabled then return end
	for _, view in ipairs(self:Views()) do
		if view.frame:IsShown() and not self.registered[view] then self:Announce(view) end
	end
end

------------------------------------------------------------------------
-- Controller mode on and off, live (the game's own callbacks)
------------------------------------------------------------------------
function C:Enable()
	self.enabled = true
	if self:Locked() then return end   -- (announced when the fight ends)
	for _, view in ipairs(self:Views()) do
		if view.frame:IsShown() and not self.registered[view] then self:Announce(view) end
	end
end
function C:Disable()
	self:UnbindKeys()
	for _, view in ipairs(self:Views()) do self:HidePrompts(view) end
	if self.menu then self.menu.ctlOpen = nil end
	self.menuPending = nil
	self.enabled = false
	-- the game's frame manager and navigation forget everything themselves when controller mode goes off
	for view in pairs(self.registered) do if view.ctlGlow then view.ctlGlow:Hide() end end
	self.registered, self.pendingHide = {}, {}
end
function C:CompanionLoaded()
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	if type(loaded) ~= "function" then return false end
	local ok, yes = pcall(loaded, C.COMPANION)
	return ok and yes and true or false
end
function C:Start()
	if self.started then return end
	self.started = true
	-- (the Gamepad companion, retired: still turned on, it keeps the controller, and the player is told once)
	if self:CompanionLoaded() then
		self.standingAside = true
		if BagSmithDB and not BagSmithDB.companionRetiredNoted then
			BagSmithDB.companionRetiredNoted = true
			ns:Print(C.COMPANION_NOTE)
		end
		return
	end
	for _, view in ipairs(self:Views()) do
		view.frame:HookScript("OnShow", function() C:Shown(view) end)
		view.frame:HookScript("OnHide", function() C:Hidden(view) end)
	end
	ns:OnSignal("VIEW_LAYOUT", function(view)
		if not (C.enabled and C.registered[view]) then return end
		ns:NextFrame("controller:link:" .. tostring(view.name), function() C:Link(view) end)
	end)
	ns:On("PLAYER_REGEN_DISABLED", function() C:CombatStarted() end)
	-- (2.5.0-beta3) B's prompt says Back while you hold an item, Close otherwise
	ns:On("CURSOR_CHANGED", function() C:RefreshPrompts() end)
	ns:On("PLAYER_REGEN_ENABLED", function() C:CombatEnded() end)
	local IU = InputUtil
	if IU and type(IU.RegisterForInterfaceTransitions) == "function" and type(IU.RegisterGamepadInit) == "function" then
		pcall(IU.RegisterForInterfaceTransitions, C, nil)
		if type(IU.RegisterGamepadUninit) == "function" then pcall(IU.RegisterGamepadUninit, C, function() C:Disable() end) end
		pcall(IU.RegisterGamepadInit, C, function() C:Enable() end)   -- (runs at once if controller mode is on now)
	elseif self:On() then
		self:Enable()
	end
end
ns:OnSignal("ADDON_READY", function() C:Start() end)
