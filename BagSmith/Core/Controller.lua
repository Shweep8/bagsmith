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
local L = ns.L
local C = {}
ns.Controller = C

C.COMBAT_NOTE = L["With a gamepad, your bags close when combat starts, since the game won't let an addon's bags work with a gamepad in combat. You can open them again once combat ends."]   -- (2.5.0-beta28: gamepad, his word)
C.COMBAT_ERROR = L["Your bags can't open with a gamepad in combat."]
-- The retired Gamepad companion still turned on: it drives the controller its own way (its own bindings, highlight and
-- combat driver), so BagSmith stays out of its way rather than both answering the same buttons.
C.COMPANION = "BagSmith_Gamepad"
C.COMPANION_NOTE = L["Gamepad support is built into BagSmith now. The BagSmith Gamepad add-on is still on, so BagSmith leaves your gamepad to it. To use the built-in support, disable BagSmith Gamepad in the game's AddOns list."]
-- (2.6.0-beta1) Modern's focus glow is BagSmith's own (C:ModernGlow); before, the game's diamond metal dialog frame
-- ("Dialog"). Classic keeps the game's glow for its framed windows (C:GlowShape).
C.GLOW_LAYOUT = nil

local DIRS = { "UP", "DOWN", "LEFT", "RIGHT" }
local function canBindKeys() return type(SetOverrideBindingClick) == "function" and type(SetOverrideBinding) == "function" and type(ClearOverrideBindings) == "function" end
C.registered = {}   -- view -> true: announced to the game's frame manager
C.pendingHide = {}  -- view -> true: hidden in a fight, to be announced hidden once it ends
C.links = setmetatable({}, { __mode = "k" })   -- button -> { UP = target, ... } as last set (ours, never on the button)
C.lastPos = setmetatable({}, { __mode = "k" })  -- button -> { x, y } where it was at the last link
C.linked = setmetatable({}, { __mode = "k" })   -- view -> { [button] = true } linked last time
C.topLinked = setmetatable({}, { __mode = "k" })   -- (2.5.0-beta6) view -> { [button] = true }: the buttons above the list
C.edgeLinked = setmetatable({}, { __mode = "k" })   -- view -> { [button] = { [dir] = true } }: the ways the tabs, their handle, the footer's buttons were linked last time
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

-- The windows that join the game's controller navigation: the bags and the bank, and (2.5.0-beta14) each bag's own
-- window once it's built (they were never announced: none of their items could be reached with a controller).
local function byName(a, b) return tostring(a.name) < tostring(b.name) end
function C:Views()
	local out, W = {}, ns.Window
	if W and W.main then out[#out + 1] = W.main end
	if W and W.bank then out[#out + 1] = W.bank end
	local own = {}
	for _, t in ipairs({ W and W.bagViews, W and W.bankBagViews }) do
		for _, v in pairs(t or {}) do own[#own + 1] = v end   -- (pairs: only the windows built; indexing would build one)
	end
	table.sort(own, byName)
	for _, v in ipairs(own) do out[#out + 1] = v end
	return out
end
-- A window that joins: told when it shows and hides (once; a bag's own window joins when it's built).
function C:AddView(view)
	if not (view and view.frame) or view.ctlViewHooked or not self.started or self.standingAside then return end
	view.ctlViewHooked = true
	view.frame:HookScript("OnShow", function() C:Shown(view) end)
	view.frame:HookScript("OnHide", function() C:Hidden(view) end)
end
local function viewOf(frame) for _, v in ipairs(C:Views()) do if v.frame == frame then return v end end end

------------------------------------------------------------------------
-- Set up once per window, the first time controller mode is on
------------------------------------------------------------------------
-- The focused window's glow: the game's own (FrameGlowTemplate), on a holder frame of ours that names the glow's shape,
-- so nothing is written on the window itself beyond the handlers the game asks windows for.
-- (2.5.0-beta16, a tester on beta15: the bags' outline "barely visible ... inside window", the RT hint "blocked by window
-- border") One glow per look, made the first time that look has the focus. Modern: its own rounded edge, outside the
-- window (C:ModernGlow, 2.6.0-beta1; the game's diamond ring before). Classic: laid out as the game lays out its own windows' (FrameGlowMixin: the frame's layout, on its
-- border, the NineSlice), the bright ring the game's quest log wears. And both, with the hints, raised above the
-- window's art each time they show (C:RaiseFocusArt).
C.GLOW_LEVEL, C.HINT_LEVEL = 505, 515   -- the game's (FocusFramesInterfaceTemplate), over the window's own level
C.LEVEL_MAX = 10000
function C:GlowLook(view)
	local chrome = view.classicApplied and view.classicChrome or nil   -- the bags and the bank (Classic:Apply)
	if not chrome then   -- a bag's own window (Classic:Dress)
		local st = view.frame and view.frame.classicState
		chrome = st and st.on and st.chrome or nil
	end
	if chrome then return "classic", C:GlowShape(chrome), chrome.NineSlice end
	return "modern", nil, nil
end
-- (2.6.0-beta1, Shweep: "in gamepad mode I've noticed the highlight for modern has these weird corners that make no sense
-- on any window when it is in focus", then "use the game's color") Modern's focus glow: Modern's own rounded edge drawn
-- again just outside the window, in the game's gamepad focus color and opacity (Settings > Gamepad in the game, as the
-- game's own glow reads them: FrameGlowMixin), with no ornaments. It was the game's art for its diamond metal dialog
-- boxes, whose studs sat at every Modern window's corners.
C.MODERN_GLOW_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"   -- Modern's own edge (Core/Skins.lua)
C.MODERN_GLOW_OUT, C.MODERN_GLOW_SIZE = 3, 16   -- how far outside the window it starts, and the edge's width
C.FOCUS_COLORS = { [1] = { 1, 0.9, 0.4 }, [2] = { 0, 0, 0 }, [3] = { 0.3, 0.5, 1 } }   -- the game's: gold, black, blue
C.FOCUS_DEFAULT = { 1, 0.9, 0.4 }   -- none chosen: gold, as the game's glow art is
function C:FocusColor()
	local get = C_CVar and C_CVar.GetCVar
	local c, a
	if type(get) == "function" then
		local ok, v = pcall(get, "GamepadFocusStateColor"); c = ok and tonumber(v) or nil
		local okA, o = pcall(get, "GamepadFocusStateOpacity"); a = okA and tonumber(o) or nil
	end
	local rgb = C.FOCUS_COLORS[c] or C.FOCUS_DEFAULT
	return rgb[1], rgb[2], rgb[3], (a and a >= 0 and a <= 1) and a or 1
end
function C:ModernGlow(holder)
	local g = CreateFrame("Frame", nil, holder, BackdropTemplateMixin and "BackdropTemplate" or nil)
	g:SetPoint("TOPLEFT", holder, "TOPLEFT", -C.MODERN_GLOW_OUT, C.MODERN_GLOW_OUT)
	g:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", C.MODERN_GLOW_OUT, -C.MODERN_GLOW_OUT)
	if g.SetBackdrop then g:SetBackdrop({ edgeFile = C.MODERN_GLOW_EDGE, edgeSize = C.MODERN_GLOW_SIZE }) end
	g.bsModernGlow = true
	g.Recolor = function(self)
		local r, gg, b, a = C:FocusColor()
		if self.SetBackdropBorderColor then self:SetBackdropBorderColor(r, gg, b, 1) end
		self:SetAlpha(a)
	end
	g:SetScript("OnShow", function(self) self:Recolor() end)
	-- the game's own color and opacity settings, followed while it shows (as the game's glow does)
	local reg = rawget(_G, "CVarCallbackRegistry")
	if type(reg) == "table" and type(reg.RegisterCallback) == "function" then
		local function follow() if g:IsShown() then g:Recolor() end end
		pcall(reg.RegisterCallback, reg, "GamepadFocusStateColor", follow, g)
		pcall(reg.RegisterCallback, reg, "GamepadFocusStateOpacity", follow, g)
	end
	return g
end
-- (2.5.0-beta24, Shweep on beta23, a screenshot of the Loot Helper: "weird glow around loot helper") The Classic glow's
-- shape is the frame's layout name, and a window of BagSmith's that wears the game's window frame without its portrait
-- (the Helpers and the rest: Classic:Dress hides it, ButtonFrameTemplate_HidePortrait) keeps the name
-- PortraitFrameTemplate: the glow bulged round a portrait that isn't there. The game gives that border its own shape.
C.GLOW_NO_PORTRAIT = "ButtonFrameTemplateNoPortrait"
-- (2.5.0-beta25, Shweep on beta24: "loot helper still has wrong glow") The game's ButtonFrameTemplate_HidePortrait hides
-- the portrait's texture (SetPortraitShown, GetPortrait()), and its container stays shown: beta24 read the container
-- only. Now BagSmith's own mark (Classic.lua's hidePortrait), else the texture, else the container.
function C:GlowShape(chrome)
	if chrome.bsNoPortrait then return C.GLOW_NO_PORTRAIT end
	local tex
	if chrome.GetPortrait then local ok, t = pcall(chrome.GetPortrait, chrome); if ok then tex = t end end
	tex = tex or (chrome.PortraitContainer and chrome.PortraitContainer.portrait) or chrome.portrait
	local pc = chrome.PortraitContainer
	if (tex and tex.IsShown and not tex:IsShown()) or (pc and pc.IsShown and not pc:IsShown()) then return C.GLOW_NO_PORTRAIT end
	return chrome.layoutType or "PortraitFrameTemplate"
end
local function glowHolder(view, key, layout, nine)
	view.ctlGlowHolders = view.ctlGlowHolders or {}
	local holder = view.ctlGlowHolders[key]
	if holder then return holder end
	holder = CreateFrame("Frame", nil, view.frame)
	holder:SetAllPoints(view.frame)
	holder.layoutType, holder.NineSlice = layout, nine   -- what FrameGlowMixin reads: the shape, and what it frames
	view.ctlGlowHolders[key] = holder
	return holder
end
local function makeGlow(view)
	view.ctlGlows = view.ctlGlows or {}
	local key, layout, nine = C:GlowLook(view)
	if view.ctlGlows[key] == nil then
		view.ctlGlows[key] = false
		local holder = glowHolder(view, key, layout, nine)
		local ok, glow
		if key == "modern" then ok, glow = pcall(C.ModernGlow, C, holder)   -- (2.6.0-beta1) BagSmith's own
		else ok, glow = pcall(CreateFrame, "Frame", nil, holder, "FrameGlowTemplate") end
		if ok and glow then glow:Hide(); view.ctlGlows[key] = glow end
	end
	view.ctlGlow = view.ctlGlows[key] or nil
	view.ctlGlowHolder = view.ctlGlowHolder or glowHolder(view, "modern", C.GLOW_LAYOUT, nil)   -- the hints' home
	return view.ctlGlow
end
C.makeGlow = makeGlow
-- The highest frame level in the window, BagSmith's focus pieces aside (as Classic.TopLevel, three frames deep).
local function topLevel(frame, skip, depth)
	depth = depth or 0
	local top = frame.GetFrameLevel and frame:GetFrameLevel() or 0
	if depth < 3 and frame.GetChildren then
		for _, child in ipairs({ frame:GetChildren() }) do
			if not skip[child] then top = math.max(top, topLevel(child, skip, depth + 1)) end
		end
	end
	return top
end
C.TopLevel = topLevel
-- The glow at the game's height over the window (above its border and everything BagSmith draws in it; the Classic
-- frame's title strip, close button and tabs' handle stay over it, as the game's own title and close button do); the
-- hints above everything in the window. In the window's own strata.
function C:RaiseFocusArt(view)
	local f = view.frame
	local base = (f.GetFrameLevel and f:GetFrameLevel()) or 0
	local strata = f.GetFrameStrata and f:GetFrameStrata() or nil
	local skip = {}
	for _, holder in pairs(view.ctlGlowHolders or {}) do skip[holder] = true end
	local glowAt = math.min(base + C.GLOW_LEVEL, C.LEVEL_MAX - 20)
	for _, holder in pairs(view.ctlGlowHolders or {}) do
		if strata then holder:SetFrameStrata(strata) end
		holder:SetFrameLevel(glowAt - 1)
	end
	for _, glow in pairs(view.ctlGlows or {}) do
		if glow then
			if strata then glow:SetFrameStrata(strata) end
			glow:SetFrameLevel(glowAt)
		end
	end
	local hintAt = math.min(math.max(base + C.HINT_LEVEL, topLevel(f, skip) + 1), C.LEVEL_MAX)
	for _, h in pairs(view.ctlHints or {}) do
		if strata then h:SetFrameStrata(strata) end
		h:SetFrameLevel(hintAt)
	end
end
-- The glow for the window's look, shown while it has the focus (the other look's hidden).
function C:ShowGlow(view, show)
	view.ctlFocused = show and true or false
	local glow = show and makeGlow(view) or nil
	for _, g in pairs(view.ctlGlows or {}) do if g and g ~= glow then g:Hide() end end
	if glow then self:RaiseFocusArt(view); glow:Show(); if glow.Recolor then glow:Recolor() end end
end
-- (2.5.0-beta16) The look switched: the focused window's glow follows it, and the hints shown are placed again.
function C:LookChanged(view)
	if not (view and view.ctlSetup) then return end
	if view.ctlFocused then self:ShowGlow(view, true) end
	for which, h in pairs(view.ctlHints or {}) do
		if h:IsShown() then self:ShowHint(view, which, true) end
	end
end
-- (2.5.0-beta4) The game's hints for moving between windows (its triggers, while a window has the focus): a picture of the
-- trigger on the window the press would go to, as the game's own windows show (FrameLeftJumpHintTemplate and its
-- kin), at the middle of the bottom edge, beside the tabs' handle when it hangs there. The game calls these by name.
C.HINTS = { left = "FrameLeftJumpHintTemplate", right = "FrameRightJumpHintTemplate", focus = "FrameFocusJumpHintTemplate" }
function C:PlaceHint(view, h)
	h:ClearAllPoints()
	local x = 0
	local handle = view.tabHandle
	if view.tabsHandleAt == "bottom" and handle and handle:IsShown() then x = (handle:GetWidth() or 0) / 2 + 22 end
	h:SetPoint("CENTER", view.frame, "BOTTOM", x, 4)
end
function C:ShowHint(view, which, show)
	local h = view.ctlHints and view.ctlHints[which]
	if not h then return end
	-- (2.7.0-beta4) a window that keeps the triggers for itself has the gamepad (Bind to Action Bar's chooser, f.ctlNoJump):
	-- no window says a trigger would go to it (the game asks for these from the windows beside the one it is on)
	local pf = self.popupFocus
	if show and pf and pf.ctlNoJump then show = false end
	if show then self:PlaceHint(view, h); self:RaiseFocusArt(view); h:Show() else h:Hide() end
end
local function makeHints(view)
	view.ctlHints = {}
	for which, tmpl in pairs(C.HINTS) do
		local ok, h = pcall(CreateFrame, "Frame", nil, view.ctlGlowHolder or view.frame, tmpl)
		if ok and h then h:Hide(); view.ctlHints[which] = h end
	end
	local f = view.frame
	f.ShowLeftJumpHint = function() C:ShowHint(view, "left", true) end
	f.HideLeftJumpHint = function() C:ShowHint(view, "left", false) end
	f.ShowRightJumpHint = function() C:ShowHint(view, "right", true) end
	f.HideRightJumpHint = function() C:ShowHint(view, "right", false) end
	f.ShowFocusJumpHint = function() C:ShowHint(view, "focus", true) end
	f.HideFocusJumpHint = function() C:ShowHint(view, "focus", false) end
end
function C:Setup(view)
	if view.ctlSetup then return end
	view.ctlSetup = true
	local f = view.frame
	makeGlow(view)
	makeHints(view)
	-- what the game's frame manager calls on the window it focuses and unfocuses: the glow
	-- (2.5.0-beta2) its keys; (2.5.0-beta3) its button prompts
	f.StartFocus = function() C:ShowGlow(view, true); C:BindKeys(view); C:ShowPrompts(view) end
	f.EndFocus = function() C:ShowGlow(view, false); C:UnbindKeys(view); C:HidePrompts(view) end
	-- B: put back what you're holding; otherwise close the window (the game's own bags do the same)
	f.SmartNavigationCloseHandler = function() return C:Back(view) end
	-- a selection the game made: keep it in view in BagSmith's scroll area (the game's links never scroll it)
	f.SmartNavigationOnSelect = function(_, btn) C:ScrollIntoView(view, btn); C:NoteSelected(view, btn) end
	-- the game asks for its navigation info when it first focuses the window: start on the first item
	local SN = nav()
	if SN and type(SN.SetSmartNavPanelInfoAddedCallback) == "function" then
		pcall(SN.SetSmartNavPanelInfoAddedCallback, SN, f, function() C:Target(view, C:FirstItem(view)) end)
	end
	-- not for a controller: the resize grip. (2.5.0-beta10) The search box is a stop now: A on it (or the View button
	-- anywhere in the window) opens BagSmith's keyboard.
	if type(SmartNavigation_MarkFrameIgnored) == "function" then
		if view.grip then pcall(SmartNavigation_MarkFrameIgnored, view.grip) end
	end
	if view.search then self:TypingBox(view.search) end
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
	if (self:AutoOpened(view) or view.ctlNoFocus) and M.isUIFocused then pcall(M.FrameShown, M, view.frame, false, false)
	else pcall(M.FrameShown, M, view.frame) end
	self.registered[view] = true
	-- (2.5.0-beta5) the right stick scrolls the list (the game's own; BagSmith's scroll guard takes it as the player's)
	local SN = nav()
	if SN and type(SN.SetScrollFrameForFrame) == "function" and view.scroll then pcall(SN.SetScrollFrameForFrame, SN, view.frame, view.scroll) end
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
	-- (2.6.1-beta1) not during a visit to Blizzard's bags (Core/Hooks.lua): they are on the screen then, the player's to
	-- steer, whichever of BagSmith's other windows opens beside them
	if not (ns.Hooks and ns.Hooks.visiting) then hide(_G.ContainerFrameCombinedBags) end
end
-- A window hidden: the game is told at once, or once the fight is over.
function C:Hidden(view)
	view.ctlShowToken = (view.ctlShowToken or 0) + 1
	if self:MovingSizing(view) then self:MoveSizeEnd(true) end   -- (2.5.0-beta12) closed while moving or sizing: kept
	if self.bindBar and ns.BindBar then ns.BindBar:Close() end   -- (2.7.0-beta1) closed while choosing a bar button
	if not self.registered[view] then return end
	if self:Locked() then self.pendingHide[view] = true; return end
	self:Unannounce(view)
end
function C:Unannounce(view)
	local place = self:PlaceWanted(view)   -- (2.5.0-beta18) read before X and B are let go
	self:UnbindKeys(view)
	if place then self:StartPlace(place) end
	self:HidePrompts(view)
	local M = fcm()
	self.registered[view], self.pendingHide[view] = nil, nil
	self:ShowGlow(view, false)
	if M and type(M.FrameHidden) == "function" then pcall(M.FrameHidden, M, view.frame) end
	local SN = nav()
	if SN and type(SN.GetActiveFrame) == "function" and SN:GetActiveFrame() == view.frame and type(SN.HandlePanelClose) == "function" then
		pcall(SN.HandlePanelClose, SN, view.frame)
	end
end

------------------------------------------------------------------------
-- B
------------------------------------------------------------------------
-- (2.5.0-beta14) The button the game's navigation is on now (nil if none).
function C:CurrentButton()
	local SN = nav()
	return SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
end
-- Global Inventory's rows per character open under the item a button is (the item's row, or one of its characters'):
-- the item's id, else nil.
function C:GlobalRowsOf(b)
	local rec = b and b.rec
	if not (rec and (rec.globalKids or rec.globalChild) and ns.ui and ns.ui.global and ns.ui.globalOpen) then return nil end
	return ns.ui.globalOpen[rec.itemID] and rec.itemID or nil
end
-- B (or A on a character's row) there: the rows hidden, and the choice back on the item. True when it did.
function C:GlobalRowsBack(view, b)
	view = view or self.boundView
	local id = self:GlobalRowsOf(b)
	if not (id and view and self.enabled) or self:Locked() then return false end
	ns.ui.globalOpen[id] = nil
	self.globalBack = { view = view, itemID = id }
	ns:RefreshViews(true)
	self:GlobalBackTarget(view)
	return true
end
-- After the redraw: the item's own row chosen (once).
function C:GlobalBackTarget(view)
	local g = self.globalBack
	if not (g and g.view == view) then return end
	for _, e in ipairs(self:Elements(view)) do
		local r = e.b.rec
		if r and r.itemID == g.itemID and r.globalKids then self.globalBack = nil; self:Target(view, e.b); return end
	end
end
function C:Back(view)
	if self:MovingSizing(view) then self:MoveSizeEnd(false); return true end   -- (2.5.0-beta12) Move & Size: put back
	if self.bindBar and ns.BindBar then ns.BindBar:Back(); return true end   -- (2.7.0-beta1) Bind to Action Bar: its own Back
	if self:GlobalRowsBack(view, self:CurrentButton()) then return true end   -- (2.5.0-beta14) Global Inventory's rows
	-- (2.5.0-beta4, Baganator's way, agreed by Shweep) a spell waiting for an item (a sharpening stone, an enchant): B
	-- cancels it first, and the bags stay open
	-- (2.5.0-beta7, Baganator's way) the game's own secure "stop" does it while a spell waits (B is bound to it then,
	-- C:TargetingChanged); BagSmith never calls SpellStopTargeting itself. Here B leaves the bags as they are.
	if SpellIsTargeting and SpellIsTargeting() then return true end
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
-- (2.5.0-beta10) a box for typing that A opens the keyboard on: a stop like a button
local function isTypingBox(b)
	return b and b.GetObjectType and b:GetObjectType() == "EditBox" and b.OnSmartNavClick ~= nil and not b.bsNoTyping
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
-- (2.5.0-beta25, Shweep on beta24: "loading Globasl Seems to take a bit longer") Global Inventory draws a row for every
-- item, and C:Neighbours and C:AtRowEdge compared every one with every other (2,528 rows in the mock: about 10 s a pass,
-- two or three passes as it opens). The same answers, by the rows' own order: the list sorted once by its top and by its
-- bottom (C.RowIndex, kept for that list), and each look only at the rows that can count: those beside it (a band no
-- taller than the tallest), the next ones down, the next ones up. Ties go as before, to the first in the list's order.
local rowIndexes = setmetatable({}, { __mode = "k" })
function C.RowIndex(els)
	local ix = rowIndexes[els]
	if ix then return ix end
	local byTop, byBottom, maxH = {}, {}, 0
	for i, e in ipairs(els) do
		e.bsOrder = i
		byTop[i], byBottom[i] = e, e
		if e.h > maxH then maxH = e.h end
	end
	table.sort(byTop, function(a, b) if a.y ~= b.y then return a.y < b.y end return a.bsOrder < b.bsOrder end)
	table.sort(byBottom, function(a, b) local ab, bb = a.y + a.h, b.y + b.h; if ab ~= bb then return ab < bb end return a.bsOrder < b.bsOrder end)
	ix = { byTop = byTop, byBottom = byBottom, maxH = maxH }
	rowIndexes[els] = ix
	return ix
end
-- the first position in list (sorted by key) whose key is > v (strict) or >= v
local function firstAbove(list, key, v, orEqual)
	local lo, hi = 1, #list + 1
	while lo < hi do
		local mid = math.floor((lo + hi) / 2)
		local k = key(list[mid])
		if (orEqual and k >= v) or (not orEqual and k > v) then hi = mid else lo = mid + 1 end
	end
	return lo
end
local function topOf(e) return e.y end
local function bottomOf(e) return e.y + e.h end
local function byOrder(a, b) return a.bsOrder < b.bsOrder end
-- the rows level with e (overlapsV), in the list's order
local function beside(ix, e)
	local out = {}
	local list = ix.byTop
	local i = firstAbove(list, topOf, e.y - ix.maxH + TOL - 1e-6, false)
	while i <= #list and list[i].y < e.y + e.h - TOL do
		local o = list[i]
		if o ~= e and overlapsV(e, o) then out[#out + 1] = o end
		i = i + 1
	end
	table.sort(out, byOrder)
	return out
end
-- (2.5.0-beta26, Shweep after beta25: "there is some oddity to how it decides where to move you to when in icons view >
-- split view where you don't always end up where you next expect to", then "option A") opts.split (Split View, two
-- columns of sections): Left and Right go along the line across both columns, never up or down a row inside a column.
-- A row's end with nothing level beside it goes to the other column's nearest line (an item from an item, a section's
-- name from a name); none that way: nothing here (the line rule, the tabs or drawer beside, or round). One column: as
-- before (reading order: a row's end on to the next row's first).
function C:Neighbours(els, opts)
	local split = opts and opts.split
	-- each section's column: its header's span; an item takes its section header's
	local lane, laneTop = {}, {}
	for _, e in ipairs(els) do if not e.item and e.b.laneId ~= nil then lane[e.b.laneId] = { e.x, e.w }; laneTop[e.b.laneId] = e.y end end
	for _, e in ipairs(els) do
		if e.item then e.col = e.b.inLane ~= nil and lane[e.b.inLane] or nil; e.secTop = e.b.inLane ~= nil and laneTop[e.b.inLane] or nil
		else e.col = e.b.laneId ~= nil and lane[e.b.laneId] or nil; e.secTop = e.b.laneId ~= nil and laneTop[e.b.laneId] or nil end
	end
	local function sameCol(a, b) return spansOverlap(a.col, b.col) end
	local ix = C.RowIndex(els)
	local byTop, byBottom = ix.byTop, ix.byBottom
	local out = {}
	local besideSec = {}   -- (2.5.0-beta27) Split View: [button] = { LEFT/RIGHT = the stop across in the section beside it }
	for _, e in ipairs(els) do
		local n = {}
		local r, l
		for _, o in ipairs(beside(ix, e)) do
			if o.x > e.x + TOL and (not r or o.x < r.x) then r = o end
			if o.x < e.x - TOL and (not l or o.x > l.x) then l = o end
		end
		-- the nearest row that way: in e's column where it has one, else any; then the one over e, else the nearest across
		local function pick(pool, dyOf)
			local minDy
			for _, o in ipairs(pool) do local dy = dyOf(o); if not minDy or dy < minDy then minDy = dy end end
			local near = {}
			for _, o in ipairs(pool) do if dyOf(o) <= minDy + TOL then near[#near + 1] = o end end
			table.sort(near, byOrder)
			local best, bestKey
			for _, o in ipairs(near) do
				local key = (overlapsH(e, o) and 0 or 1) * 1e6 + math.abs(o.x - e.x)
				if not bestKey or key < bestKey then best, bestKey = o, key end
			end
			return best
		end
		local function down()
			local dyOf = function(o) return o.y - (e.y + e.h) end
			local start = firstAbove(byTop, topOf, e.y + e.h - TOL, true)
			local firstAny, firstCol
			for i = start, #byTop do
				local o = byTop[i]
				if o ~= e then
					firstAny = firstAny or o
					if sameCol(e, o) then firstCol = o; break end
				end
			end
			local lead = firstCol or firstAny
			if not lead then return nil end
			local pool, limit = {}, lead.y + 2 * TOL
			for i = start, #byTop do
				local o = byTop[i]
				if o.y > limit then break end
				if o ~= e and (not firstCol or sameCol(e, o)) then pool[#pool + 1] = o end
			end
			return pick(pool, dyOf)
		end
		local function up()
			local dyOf = function(o) return e.y - (o.y + o.h) end
			local stop = firstAbove(byBottom, bottomOf, e.y + TOL, false) - 1
			local firstAny, firstCol
			for i = stop, 1, -1 do
				local o = byBottom[i]
				if o ~= e then
					firstAny = firstAny or o
					if sameCol(e, o) then firstCol = o; break end
				end
			end
			local lead = firstCol or firstAny
			if not lead then return nil end
			local pool, limit = {}, lead.y + lead.h - 2 * TOL
			for i = stop, 1, -1 do
				local o = byBottom[i]
				if o.y + o.h < limit then break end
				if o ~= e and (not firstCol or sameCol(e, o)) then pool[#pool + 1] = o end
			end
			return pick(pool, dyOf)
		end
		local d, u = down(), up()
		-- (2.5.0-beta26) Split View: the other column's nearest line that way, the same kind (item or section name)
		-- (2.5.0-beta27, Shweep on beta26: "in this situation it would feel better if it went to the bandage in the section
		-- beside it") the section beside it first (the other column's section in the same row of sections: its name level
		-- with e's section's name), then the nearest line anywhere
		local function across(sign)
			local cy = e.y + e.h / 2
			local best, bestDy, bestDx, bestBy
			for _, o in ipairs(els) do
				if o ~= e and not sameCol(e, o) and (o.item and true or false) == (e.item and true or false)
					and ((sign > 0 and o.x > e.x + TOL) or (sign < 0 and o.x < e.x - TOL)) then
					local dy = math.abs(o.y + o.h / 2 - cy)
					local dx = math.abs(o.x - e.x)
					local by = (e.secTop and o.secTop and math.abs(o.secTop - e.secTop) <= TOL) and 1 or 0
					if not bestDy or by > bestBy or (by == bestBy and (dy < bestDy - TOL or (math.abs(dy - bestDy) <= TOL and dx < bestDx - TOL)
						or (math.abs(dy - bestDy) <= TOL and math.abs(dx - bestDx) <= TOL and o.bsOrder < best.bsOrder))) then
						best, bestDy, bestDx, bestBy = o, dy, dx, by
					end
				end
			end
			return best, bestBy == 1
		end
		if split then
			local rb, lb
			if not r then r, rb = across(1) end
			if not l then l, lb = across(-1) end
			if rb or lb then besideSec[e.b] = { RIGHT = rb and r.b or nil, LEFT = lb and l.b or nil } end
		end
		if not r and not split then
			-- the next row of e's column: its first item
			local start = firstAbove(byTop, topOf, e.y + TOL, false)
			local y0
			for i = start, #byTop do local o = byTop[i]; if o ~= e and sameCol(e, o) then y0 = o.y; break end end
			if y0 then
				local cands = {}
				for i = start, #byTop do
					local o = byTop[i]
					if o.y > y0 + 2 * TOL then break end
					if o ~= e and sameCol(e, o) then cands[#cands + 1] = o end
				end
				table.sort(cands, byOrder)
				local nx
				for _, o in ipairs(cands) do
					if not nx or o.y < nx.y - TOL or (math.abs(o.y - nx.y) <= TOL and o.x < nx.x) then nx = o end
				end
				r = nx
			end
		end
		if not l and not split then
			-- the row before, in e's column: its last item
			local stop = firstAbove(byTop, topOf, e.y - TOL, true) - 1
			local y0
			for i = stop, 1, -1 do local o = byTop[i]; if o ~= e and sameCol(e, o) then y0 = o.y; break end end
			if y0 then
				local cands = {}
				for i = stop, 1, -1 do
					local o = byTop[i]
					if o.y < y0 - 2 * TOL then break end
					if o ~= e and sameCol(e, o) then cands[#cands + 1] = o end
				end
				table.sort(cands, byOrder)
				local pv
				for _, o in ipairs(cands) do
					if not pv or o.y > pv.y + TOL or (math.abs(o.y - pv.y) <= TOL and o.x > pv.x) then pv = o end
				end
				l = pv
			end
		end
		n.RIGHT, n.LEFT, n.DOWN, n.UP = r and r.b, l and l.b, d and d.b, u and u.b
		out[e.b] = n
	end
	return out, besideSec
end
-- Set the links on the game's navigation, only where they changed; buttons no longer in the list lose theirs. Then
-- the game finds the window's buttons again, and a selection whose button went keeps its place (the nearest button).
function C:Link(view, refresh)
	if not self.enabled or self:Locked() or not view.frame:IsShown() then return end
	local add, clearDir, clearAll = SmartNavigation_AddJumpNavigationOverride, SmartNavigation_ClearJumpNavigationOverridesInDirection, SmartNavigation_ClearJumpNavigationOverrides
	if type(add) ~= "function" then return end
	local els = self:Elements(view)
	local split = view.twoColumn and true or false   -- (2.5.0-beta26) Split View
	local want, besideSec = self:Neighbours(els, { split = split })
	-- (2.5.0-beta14) every stop the window shows, for this pass: the line rule's (C:LineFrom, C:LinkViewLines)
	local stops = self:ViewStops(view)
	local isEl, byB, outside = {}, {}, {}
	for _, e in ipairs(els) do isEl[e.b] = true end
	for _, st in ipairs(stops) do
		byB[st.b] = st
		if not isEl[st.b] then outside[#outside + 1] = st end
	end
	local area = self:ListArea(view, stops, isEl)   -- (2.5.0-beta24) a note's buttons in the list area
	view.ctlPass = { stops = stops, byB = byB, outside = outside, isEl = isEl, els = els, area = area, listBottom = self:ListBottomShown(view, els, area) }
	view.ctlArea = area   -- (2.5.0-beta34) kept for the ways into the list decided when pressed (C:AreaNow)
	-- (2.5.0-beta2) a row's first (tabs on the left) or last (on the right) button leads out to the tabs' handle, or the
	-- current tab, instead of wrapping within the list
	-- (2.5.0-beta23) to the piece beside it on its line (C:SideLines), the handle or current tab where none can be read
	local side, door = self:EdgeDoor(view)
	local doorDir = door and ((side == "left" and "LEFT") or (side == "right" and "RIGHT")) or nil
	local lines   -- (2.5.0-beta28) kept for the way round to the tabs (Wrap Around To: Your Tabs)
	if doorDir then
		lines = self:SideLines(view, els)
		local at = side
		for _, e in ipairs(els) do
			-- (2.5.0-beta27) Split View: not where the section beside it is that way (C:Neighbours' across, besideSec): the
			-- far column's row ends go across to it, not out past it. A section with none beside it still goes out
			if self:AtRowEdge(els, e, at) and not (besideSec[e.b] and besideSec[e.b][doorDir]) then want[e.b][doorDir] = (lines and lines.fromList[e.b]) or door end
		end
	end
	-- (2.5.0-beta14) out of the list by the line rule: a row's end leads to what's beside the list on its line (the
	-- drawer, a sidebar), the bottom row down to what's under it (the tabs, the footer); else as before (the icons wrap
	-- to the next row, which List view's rows, one to a line, don't: there, nothing on the line keeps the choice)
	local listView = view.Pref and view:Pref("view") == "list"
	local dl = self:DrawerLines(view, els)   -- (2.5.0-beta24) the Currency Drawer beside, by lines
	local drawerDir = dl and ((dl.side == "left" and "LEFT") or "RIGHT") or nil
	for _, e in ipairs(els) do
		local n = want[e.b]
		for _, d in ipairs({ "LEFT", "RIGHT" }) do
			-- (2.5.0-beta27) Split View: the same, the drawer or what's beside the list only from the column nearest it
			if d ~= doorDir and not (besideSec[e.b] and besideSec[e.b][d]) and self:AtRowEdge(els, e, d == "LEFT" and "left" or "right") then
				local t = (d == drawerDir and dl.fromList[e.b]) or self:LineFrom(view, e.b, d)
				-- (2.5.0-beta26) Split View: a section's name is no sideways stop from an item, nor an item from a name
				if split and t and isEl[t] and ((e.item and C.IsName(t)) or (not e.item and not C.IsName(t))) then t = nil end
				if t then n[d] = t elseif listView then n[d] = C.STAY end
			end
		end
		-- (2.5.0-beta24) a note's button under the list's items (Gear Sets' New Gear Set), else the line rule, else what's
		-- under the list area (C:BelowList)
		-- (2.7.2-beta1) A row out of the list's sight stands, on the screen, among whatever is under the list (the tabs,
		-- the footer), so the line rule from where it stands could pass the tabs for a footer button beside it: which
		-- of the two it found turned on how tall the list happened to be (shorter sections moved the 2.5.0-beta24 set's
		-- last row from under the footer to beside it). For such a row, straight to what is right under the list; in
		-- sight, the line rule as before. (The link is made again when the row is chosen and scrolled into view.)
		if n.DOWN == nil then
			local st = byB[e.b]
			local seen = not (st and st.inView == false)
			n.DOWN = self:AreaBelow(view, e, area) or (seen and self:LineFrom(view, e.b, "DOWN")) or self:BelowList(view, self:ListX(view, e))
		end
	end
	-- (2.5.0-beta6) the buttons above the list, in rows; the list's first row leads up to them
	local changed = self:LinkTop(view, els, want) and true or false
	-- (2.5.0-beta24) wraparound: a way that goes nowhere (or is held) goes round to the far end of its row or column
	local listStops = {}   -- (2.5.0-beta26) the list's own, in sight
	for _, e in ipairs(els) do local st = byB[e.b]; if st and st.inView ~= false then listStops[#listStops + 1] = st end end
	for _, e in ipairs(els) do
		local n = want[e.b]
		local me = byB[e.b]
		if n and me and me.inView ~= false then
			for _, d in ipairs(DIRS) do
				if n[d] == nil or n[d] == C.STAY then
					local sideways = d == "LEFT" or d == "RIGHT"
					local skip = split and sideways and (e.item and C.SKIP_NAMES or C.SKIP_ITEMS) or nil   -- (2.5.0-beta26)
					local t
					if sideways then
						-- (2.5.0-beta26) Split View: round within the list's own line (never out to the tabs), what's on the line
						-- that way the only thing that stops it. (2.5.0-beta28) Every view the same (Wrap Around To: Your Bags; one
						-- column's two ends went round over every stop, a tab among them); or, with Your Tabs and the tabs at the
						-- other side, out to the tab on its line (or the handle): where its row's end toward them goes
						if not C.ConeHas(me, d, stops, skip) then
							-- (2.5.0-beta30) the tab on its own line while the tabs show (C:SideLines' wrapTo), the handle folded
							if doorDir and d ~= doorDir and self:WrapToTabs() then t = (lines and lines.wrapTo and lines.wrapTo[e.b]) or door
							else t = self:WrapTarget(me, d, listStops, skip) end
						end
					else
						t = self:WrapTarget(me, d, stops)
					end
					if t then n[d] = self:WrapLink(e.b, d, t, view.frame, skip) end
				end
			end
		end
	end
	-- (2.5.0-beta8) a section header's own buttons (Clear Recent among them), in a row of their own
	if self:LinkHeaderRows(els, want) then changed = true end
	local now = {}
	local before = self.linked[view] or {}
	for _, e in ipairs(els) do
		local b = e.b
		now[b] = true
		self:PassInner(b)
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
	-- (2.5.0-beta14) the window's other pieces, by the line rule
	if self:LinkViewLines(view, now) then changed = true end
	view.ctlPass = nil
	local SN = nav()
	if SN and (changed or refresh) and type(SN.RefreshButtonGroups) == "function" then pcall(SN.RefreshButtonGroups, SN, view.frame) end
	-- the selection: its button gone, the nearest one where it was. (2.5.0-beta4, Shweep on beta3: "swapping from list to
	-- icons view, where it is focused seems to get lost for a bit till you move focus") Only a button of the list that
	-- went: a button outside the list (the toolbar's List / Icons, Sort, a tab) keeps the choice; and the item chosen is
	-- kept in view after a redraw.
	if SN and type(SN.GetActiveFrame) == "function" and SN:GetActiveFrame() == view.frame and type(SN.GetCurrentButton) == "function" then
		local cur = SN:GetCurrentButton()
		if cur and now[cur] then self:ScrollIntoView(view, cur) end
		if cur and before[cur] and not now[cur] then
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
	if self.globalBack then self:GlobalBackTarget(view) end   -- (2.5.0-beta14)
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
-- (2.5.0-beta14, a tester on beta13: "Can't navigate to tabs section if they inside bag window") The tabs inside the
-- window too (on a side, or along the bottom above the footer): they were left to the game's guess, which a row's own
-- links never let it make. The fifth answer, inside: whether they're inside the window.
function C:EdgePieces(view)
	local h = view.tabHandle
	if not (h and h.IsShown and h:IsShown()) then h = nil end
	local tabs, current = {}, nil
	if not view.tabsAway and view.tabs and view.tabs.IsShown and view.tabs:IsShown() then
		for _, b in ipairs(view.tabButtons or {}) do
			if b:IsShown() then
				tabs[#tabs + 1] = b
				if view.st and b.sheet ~= nil and b.sheet == view.st.sheet then current = b end
			end
		end
	end
	local side = (h and view.tabsHandleAt) or (#tabs > 0 and (view.tabsSide or view.tabsInSide or "bottom")) or nil
	if not side then return nil end
	return side, h, current or tabs[1], tabs, not view.tabsOut
end
-- The first piece out from the list: the handle, else the current tab.
function C:EdgeDoor(view)
	local side, h, tab = self:EdgePieces(view)
	return side, h or tab
end
-- A button at the start (left) or end (right) of its row: nothing beside it on that side.
function C:AtRowEdge(els, e, side)
	-- (2.5.0-beta25) the rows level with it only (C.RowIndex), not the whole list
	local ix = C.RowIndex(els)
	if e.bsOrder and ix.byTop[1] and els[e.bsOrder] == e then
		for _, o in ipairs(beside(ix, e)) do
			if side == "left" and o.x < e.x - TOL then return false end
			if side == "right" and o.x > e.x + TOL then return false end
		end
		return true
	end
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
	-- (2.5.0-beta4) the choice does what a hover does: List view's dots light up on the row chosen
	local old = self.chosen
	self.chosen = btn
	local kebab = ns.Buttons and ns.Buttons.KebabAlpha
	if kebab then
		if old and old ~= btn and old.kebab then kebab(old) end
		if btn and btn.kebab then kebab(btn) end
	end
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
function C:SetLink(b, d, target) return setEdge(b, d, target) end
-- (2.5.0-beta8, a tester on beta7: "Can't navigate to 'Clear Recent' button. Currently it's impossible to do it with dpad
-- navigation") A section header's own buttons sit inside the header, where neither BagSmith's links (the list's headers
-- and items) nor the game's guess reached them (the coin only by chance). Now they're a short row: right from the header
-- goes to the first, right again to the next, and on from the last to wherever the header's right led; left goes back
-- the same way; up and down go where the header's do. In the order they sit, left to right.
C.HEADER_KEYS = { "clearRecent", "clearShards", "equipSet", "valCoin" }
function C:HeaderRow(h)
	local row = {}
	for _, k in ipairs(C.HEADER_KEYS) do
		local b = h[k]
		if b and b.IsShown and b:IsShown() and isButton(b) then row[#row + 1] = b end
	end
	return row
end
function C:LinkHeaderRows(els, want)
	local changed = false
	for _, e in ipairs(els) do
		local n = not e.item and want[e.b] or nil
		local row = n and self:HeaderRow(e.b) or {}
		if #row > 0 then
			local out = n.RIGHT
			n.RIGHT = row[1]
			for i, b in ipairs(row) do
				if setEdge(b, "LEFT", row[i - 1] or e.b) then changed = true end
				if setEdge(b, "RIGHT", row[i + 1] or out) then changed = true end
				if setEdge(b, "UP", n.UP) then changed = true end
				if setEdge(b, "DOWN", n.DOWN) then changed = true end
			end
		end
	end
	return changed
end
-- (2.5.0-beta4) A row's own small buttons (List view's dots and its Junk, Favorite and Currency marks) are passed over:
-- the row is what the controller stops on, and More Actions does what they do.
C.innerPassed = setmetatable({}, { __mode = "k" })
function C:PassInner(b)
	-- (items only: a section header's own small buttons, Clear Recent among them, stay within reach)
	if not (b.rec and b.GetChildren and type(SmartNavigation_MarkFrameIgnored) == "function") then return end
	for _, c in ipairs({ b:GetChildren() }) do
		if not C.innerPassed[c] and isButton(c) then
			C.innerPassed[c] = true
			pcall(SmartNavigation_MarkFrameIgnored, c)
		end
	end
end
-- The handle's, the tabs' and (tabs below) the footer's links. True when any changed.
-- (2.5.0-beta14) Only the ways these set are theirs (edgeLinked: button -> { dir = true }); a piece's other ways are the
-- line rule's (C:LinkViewLines), and a way no longer set here is cleared alone, never the piece's others.
function C:LinkEdges(view, els, now)
	if type(SmartNavigation_AddJumpNavigationOverride) ~= "function" then return false end
	local side, h, tab, tabs, inside = self:EdgePieces(view)
	local changed, seen = false, {}
	local function edge(b, d, target)
		seen[b] = seen[b] or {}
		seen[b][d] = true
		if setEdge(b, d, target) then changed = true end
	end
	if side then
		local toList = (side == "left" and "RIGHT") or (side == "right" and "LEFT") or "UP"
		local away = (side == "left" and "LEFT") or (side == "right" and "RIGHT") or "DOWN"
		local back = self:BackTarget(view, now)
		-- (2.5.0-beta23) tabs at a side: by their lines (C:SideLines); else, or where nothing can be read, as before
		local lines = (side == "left" or side == "right") and self:SideLines(view, els) or nil
		local into = lines and lines.toList or {}
		-- (nothing in the list to go back to: a search that finds nothing, an empty bank; the line rule's then)
		if h then
			local hb = into[h] or back
			if hb then edge(h, toList, hb) end
			edge(h, away, (lines and lines.away) or tab)
		end
		for _, t in ipairs(tabs or {}) do
			local tb = into[t] or h or back
			if tb then edge(t, toList, tb) end
		end
		-- the list's own way out (C:Link's), read again: it follows the scroll. Only where it leads out to a piece now
		-- (a section header's own buttons keep theirs; the last of them leads out instead).
		if lines and now then
			local isPiece = {}
			if h then isPiece[h] = true end
			for _, t in ipairs(tabs or {}) do isPiece[t] = true end
			for b, piece in pairs(lines.fromList) do
				if now[b] then
					local from = b
					local row = (away == "RIGHT") and self:HeaderRow(b) or {}
					if #row > 0 then from = row[#row] end
					local had = self.links[from]
					if had and isPiece[had[away]] and had[away] ~= piece then setEdge(from, away, piece) end
				end
			end
		end
		-- tabs below the window: the footer's buttons lead down to them (the list's own bottom row goes to the footer);
		-- inside the window they're above the footer, and the line rule takes the footer up to them
		if side == "bottom" and not inside and view.footer and view.footer.GetChildren then
			for _, c in ipairs({ view.footer:GetChildren() }) do
				if c.IsShown and c:IsShown() and isButton(c) then edge(c, "DOWN", h or tab) end
			end
		end
	end
	-- (2.5.0-beta24) the Currency Drawer beside the bags, by lines (C:DrawerLines): its edge's stops into the list, and the
	-- list's way out to it read again (it follows the scroll), only where it leads to the drawer now
	local dl = self:DrawerLines(view, els)
	if dl then
		local into = dl.side == "left" and "RIGHT" or "LEFT"
		local out = dl.side == "left" and "LEFT" or "RIGHT"
		for p, t in pairs(dl.toList) do edge(p, into, t) end
		if now then
			for b, piece in pairs(dl.fromList) do
				if now[b] then
					local from = b
					local row = (out == "RIGHT") and self:HeaderRow(b) or {}
					if #row > 0 then from = row[#row] end
					local had = self.links[from]
					if had and dl.pieceSet[had[out]] and had[out] ~= piece then setEdge(from, out, piece) end
				end
			end
		end
	end
	-- ways no longer set here (the tabs folded, moved or hidden) are cleared
	for b, dirs in pairs(self.edgeLinked[view] or {}) do
		for d in pairs(type(dirs) == "table" and dirs or {}) do
			if not (seen[b] and seen[b][d]) and setEdge(b, d, nil) then changed = true end
		end
	end
	self.edgeLinked[view] = seen
	return changed
end
------------------------------------------------------------------------
-- The buttons above the list (2.5.0-beta6, a tester on beta5: "dpad right from Sections type buttons move gamepad
-- cursor down to items"; "'By Section' and 'Sort' just ignores input")
------------------------------------------------------------------------
-- The game's own guess took every move up there: from By Section, right went down to a section's coin rather than to
-- By Bag, and the buttons at the top right could only be reached from the items. And in the Classic look each button
-- wears its art as a second button laid over it (mouse off), which the game's navigation counted as a place to stop:
-- A there did nothing. Now the art is passed over, and BagSmith links those buttons in rows, from where they stand:
-- left and right along a row, stopping at its ends; up and down to the nearest button in the next row; the lowest row
-- down into the list, and the list's first row back up to it. Plain links only (a button, or "stay"): never a function
-- on the game's navigation, whose answer the game takes as an addon's.
C.STAY = true   -- a link that keeps the choice where it is
C.artPassed = setmetatable({}, { __mode = "k" })
function C:PassArt(f)
	if C.artPassed[f] or type(SmartNavigation_MarkFrameIgnored) ~= "function" or self:Locked() then return end
	C.artPassed[f] = true
	pcall(SmartNavigation_MarkFrameIgnored, f)
end
-- (as the game's SmartNavigation_IsFrameIgnored: a frame passed over alone doesn't pass its children over)
local function ignoredNav(f)
	if f.smartNavigationIgnored == true or f.smartNavigationIgnoredDontPropagate == true then return true end
	local p, n = f.GetParent and f:GetParent() or nil, 0
	while p and n < 20 do
		if p.smartNavigationIgnoredDontPropagate == true then return false end
		if p.smartNavigationIgnored == true then return true end
		p = p.GetParent and p:GetParent() or nil
		n = n + 1
	end
	return false
end
C.IgnoredNav = ignoredNav
local function rectOf(b)
	if not (b.GetRect and b.IsVisible and b:IsVisible()) then return nil end
	local ok, l, bt, w, h = pcall(b.GetRect, b)
	if not (ok and l and bt and w and h) or w <= 0 or h <= 0 then return nil end
	return l, bt, w, h
end
-- (2.5.0-beta23, legendiguess on beta22: "Navigation with dpad skips some item sections", with Split View's two columns
-- of sections; Shweep: "moving from tabs into sections is a little odd, it's not a true left to right feeling", "yes
-- build beta23") Tabs at a side: every tab led into the list to the item chosen last (or the handle), wherever it was,
-- passing over the sections beside the tab; and the list's edge led out to the current tab, not the one beside it.
-- Now by their lines, as the screen shows them: a tab (or the handle) goes to what's beside it on its line, the list's
-- stop nearest the tabs that shows in its scroll area (the handle first, from a tab on its line, as it sits between);
-- a row's end goes to the piece beside it on its line; with nothing on the line, the nearest line. The list's places
-- from its own layout less the scroll (where the game will draw them), so they're read again on every choice, as the
-- list scrolls with the choice. Tabs along the bottom are as before.
-- Of cands ({ b, x, w, h, my }, my the middle's height on the screen), the one on the line at height my (h tall)
-- with the least key (the nearest across), the nearest line among those; with none on it, the nearest line's (the
-- least key among the nearest).
local function lineBest(cands, my, h, key)
	local best, bestK, bestD, near, nearD, nearK
	for _, c in ipairs(cands) do
		local d, k = math.abs(c.my - my), key(c)
		if d <= math.max(c.h, h) / 2 and (not bestK or k < bestK - TOL or (math.abs(k - bestK) <= TOL and d < bestD)) then
			best, bestK, bestD = c, k, d
		end
		if not nearD or d < nearD - TOL or (math.abs(d - nearD) <= TOL and k < nearK) then near, nearD, nearK = c, d, k end
	end
	return best or near
end
C.LineBest = lineBest
local function pieceOf(b)
	local l, bt, w, h = rectOf(b)
	if not l then return nil end
	return { b = b, x = l, w = w, h = h, my = bt + h / 2 }
end
-- For tabs at a side: { fromList = { [list button] = piece }, toList = { [piece] = button }, away = the handle's tab,
-- wrapTo = { [list button] = the tab on its line } (2.5.0-beta30) };
-- nil when the tabs aren't at a side or where things are can't be read.
function C:SideLines(view, els)
	local side, h, _, tabs = self:EdgePieces(view)
	if side ~= "left" and side ~= "right" then return nil end
	local sf = view.scroll
	if not (sf and sf.GetLeft and sf.GetTop and sf.GetHeight) then return nil end
	local okL, sl = pcall(sf.GetLeft, sf)
	local okT, st = pcall(sf.GetTop, sf)
	local okH, sh = pcall(sf.GetHeight, sf)
	if not (okL and sl and okT and st and okH and sh and sh > 0) then return nil end
	local off = (sf.GetVerticalScroll and sf:GetVerticalScroll()) or 0
	local hp = h and pieceOf(h) or nil
	local tabP = {}
	for _, t in ipairs(tabs or {}) do local p = pieceOf(t); if p then tabP[#tabP + 1] = p end end
	local pieces = {}
	if hp then pieces[1] = hp end
	for _, p in ipairs(tabP) do pieces[#pieces + 1] = p end
	if #pieces == 0 then return nil end
	-- nearest the list first (the pieces), nearest the tabs first (the list)
	local outKey = side == "left" and function(c) return -(c.x + c.w) end or function(c) return c.x end
	local inKey = side == "left" and function(c) return c.x end or function(c) return -(c.x + c.w) end
	local shown = {}
	els = els or self:Elements(view)
	-- (2.5.0-beta30, Shweep on beta29: "wrap around to tabs goes to handle if set to collapse (regardless if open or not)
	-- and not all the way to tabs when shown", and "when tabs are inside ... seems to want to go to the top tab instead of
	-- one across") wrapTo: for every list button, the tab on its own line (the nearest line where none is level), the
	-- tabs only, never the handle: where Wrap Around To: Your Tabs goes round to from the far side. fromList is only the
	-- row ends on the tabs' side, so the far side's fell back to the handle, or the current tab. Folded, there are no
	-- tabs shown: none (the handle, C:Link's door).
	local out = { fromList = {}, toList = {}, wrapTo = {} }
	for _, e in ipairs(els) do
		local mid = e.y + e.h / 2
		local c = { b = e.b, x = sl + e.x, w = e.w, h = e.h, my = st - (e.y - off) - e.h / 2 }
		if mid >= off - TOL and mid <= off + sh + TOL then shown[#shown + 1] = c end
		if self:AtRowEdge(els, e, side) then
			local p = lineBest(pieces, c.my, c.h, outKey)
			out.fromList[e.b] = p and p.b or nil
		end
		if #tabP > 0 then
			local p = lineBest(tabP, c.my, c.h, outKey)
			out.wrapTo[e.b] = p and p.b or nil
		end
	end
	if #shown > 0 then
		if hp then
			local t = lineBest(shown, hp.my, hp.h, inKey)
			out.toList[hp.b] = t and t.b or nil
		end
		local withHandle = {}
		for _, c in ipairs(shown) do withHandle[#withHandle + 1] = c end
		if hp then withHandle[#withHandle + 1] = hp end
		for _, p in ipairs(tabP) do
			local t = lineBest(withHandle, p.my, p.h, inKey)
			out.toList[p.b] = t and t.b or nil
		end
	end
	if hp and #tabP > 0 then
		local t = lineBest(tabP, hp.my, hp.h, outKey)
		out.away = t and t.b or nil
	end
	return out
end
-- (2.5.0-beta24, Shweep on beta23: "when currency panel is open you need to move somewhat down the bag before you can
-- move left / right into it") The Currency Drawer beside the bags, as the side tabs (C:SideLines): a row's end toward
-- it goes to the drawer's stop on its line, the nearest line where none is (the line rule found one only level with
-- the drawer's rows or its Add box); the drawer's stops at its edge toward the bags go into the list on their lines.
-- Not with the tabs on that side: they stand between, and lead on to it. { side, fromList, toList, pieceSet } or nil.
function C:DrawerLines(view, els)
	local Dr = view and view.isMain and ns.Drawer
	local D = Dr and Dr.frame
	if not (D and D.IsShown and D:IsShown()) then return nil end
	local side = Dr.side
	if side ~= "left" and side ~= "right" then return nil end
	if self:EdgePieces(view) == side then return nil end
	local pieces, set, landing = {}, {}, {}
	for _, st in ipairs(self:StopsIn(D)) do
		if st.inView ~= false then
			local p = { b = st.b, x = st.x, w = st.w, h = st.h, my = st.y + st.h / 2 }
			pieces[#pieces + 1] = p
			set[st.b] = true
			-- (2.5.0-beta25) from the bags, a currency's row, never one of its own buttons
			if not st.b.bsDrawerWord then landing[#landing + 1] = p end
		end
	end
	if #pieces == 0 then return nil end
	local sf = view.scroll
	if not (sf and sf.GetLeft and sf.GetTop and sf.GetHeight) then return nil end
	local okL, sl = pcall(sf.GetLeft, sf)
	local okT, stp = pcall(sf.GetTop, sf)
	local okH, sh = pcall(sf.GetHeight, sf)
	if not (okL and sl and okT and stp and okH and sh and sh > 0) then return nil end
	local off = (sf.GetVerticalScroll and sf:GetVerticalScroll()) or 0
	-- nearest the list first (the drawer's), nearest the drawer first (the list's)
	local outKey = side == "left" and function(c) return -(c.x + c.w) end or function(c) return c.x end
	local inKey = side == "left" and function(c) return c.x end or function(c) return -(c.x + c.w) end
	local nearKey = side == "left" and function(c) return -(c.x + c.w / 2) end or function(c) return c.x + c.w / 2 end
	els = els or self:Elements(view)
	local out = { side = side, fromList = {}, toList = {}, pieceSet = set }
	local shown = {}
	for _, e in ipairs(els) do
		local mid = e.y + e.h / 2
		local c = { b = e.b, x = sl + e.x, w = e.w, h = e.h, my = stp - (e.y - off) - e.h / 2 }
		if mid >= off - TOL and mid <= off + sh + TOL then shown[#shown + 1] = c end
		if self:AtRowEdge(els, e, side) then
			local p = lineBest(landing, c.my, c.h, outKey)
			out.fromList[e.b] = p and p.b or nil
		end
	end
	if #shown > 0 then
		for _, p in ipairs(pieces) do
			-- only a stop level with the list area (one above or below it, the drawer's close button or its Add box, has
			-- the window's title, tool rows or footer on its line: the line rule's), at the drawer's edge toward the bags
			-- (nothing of the drawer beside it on its line that way)
			local edge = p.my <= stp + TOL and p.my >= stp - sh - TOL
			for _, q in ipairs(pieces) do
				-- (2.5.0-beta25) the one nearest the bags on its line by its middle (a row's last button, inside the row), not
				-- the one farthest
				if q ~= p and math.abs(q.my - p.my) <= math.max(q.h, p.h) / 2 and nearKey(q) < nearKey(p) - TOL then edge = false end
			end
			if edge then
				local t = lineBest(shown, p.my, p.h, inKey)
				out.toList[p.b] = t and t.b or nil
			end
		end
	end
	return out
end
-- The buttons above the list (the title, search and tool rows), in rows from the top, each row left to right. The
-- list, the tabs, the bottom bar and the button prompts are not among them (only their art is passed over).
function C:TopRows(view)
	local f = view.frame
	local away = {}
	for _, k in ipairs({ "scroll", "tabs", "footer", "tabHandle", "dropOverlay", "ctlGlow", "ctlPrompts", "grip" }) do
		if type(view[k]) == "table" then away[view[k]] = true end
	end
	-- (2.5.0-beta14) nor the pieces beside the window that hang from it (the Currency Drawer, the Characters list)
	for _, x in ipairs(self:Beside(view)) do away[x] = true end
	for _, h in pairs(view.ctlHints or {}) do away[h] = true end
	for _, hd in pairs(view.ctlGlowHolders or {}) do away[hd] = true end   -- (2.5.0-beta16) one glow per look
	local okTop, listTop = false, nil
	if view.scroll and view.scroll.GetTop then okTop, listTop = pcall(view.scroll.GetTop, view.scroll) end
	if not okTop then listTop = nil end
	local found = {}
	local function walk(fr, depth, take)
		if depth > 10 or not fr.GetChildren then return end
		for _, c in ipairs({ fr:GetChildren() }) do
			if c.bsArt then
				self:PassArt(c)
			elseif take and not away[c] and c.IsShown and c:IsShown() and (isButton(c) or isTypingBox(c)) then
				local l, bt, w, h = rectOf(c)
				if l and not ignoredNav(c) and (not listTop or bt + h / 2 > listTop) then
					found[#found + 1] = { b = c, x = l, y = bt, w = w, h = h }
				end
				for _, cc in ipairs({ c:GetChildren() }) do if cc.bsArt then self:PassArt(cc) end end
			elseif not (away[c] and c == view.scroll) then
				walk(c, depth + 1, take and not away[c])
			end
		end
	end
	walk(f, 0, true)
	table.sort(found, function(a, b)
		local ca, cb = a.y + a.h / 2, b.y + b.h / 2
		if math.abs(ca - cb) > TOL then return ca > cb end
		return a.x < b.x
	end)
	local rows = {}
	for _, e in ipairs(found) do
		local row = rows[#rows]
		local c = e.y + e.h / 2
		if row and c >= row.bottom - TOL and c <= row.top + TOL then
			row[#row + 1] = e
			row.top, row.bottom = math.max(row.top, e.y + e.h), math.min(row.bottom, e.y)
		else
			rows[#rows + 1] = { e, top = e.y + e.h, bottom = e.y }
		end
	end
	for _, row in ipairs(rows) do table.sort(row, function(a, b) return a.x < b.x end) end
	return rows
end
local function nearestX(list, cx)
	local best, bestD
	for _, e in ipairs(list or {}) do
		local d = math.abs(e.x + e.w / 2 - cx)
		if not bestD or d < bestD then best, bestD = e, d end
	end
	return best
end
-- (2.5.0-beta24, Shweep on beta23: "when you open Gear Sets, if you are in the top header button and go down you go
-- straight to footer ... and go straight past the Create Button") The list area's own stops that aren't its items: a
-- note's buttons (the Gear Sets tab's Create Gear Set and New Gear Set). Each { b, x (the screen's), y (its top in the
-- list, as the items' are), w, h, inView }: in the list's own terms, so the scroll doesn't change where they are.
function C:ListArea(view, stops, isEl)
	local out = {}
	local sf, child = view.scroll, view.child
	if not (sf and child and child.GetTop) then return out end
	local ok, childTop = pcall(child.GetTop, child)
	if not (ok and childTop) then return out end
	for _, st in ipairs(stops or {}) do
		if st.sf == sf and not (isEl and isEl[st.b]) then
			out[#out + 1] = { b = st.b, x = st.x, y = childTop - (st.y + st.h), w = st.w, h = st.h, inView = st.inView, area = true }
		end
	end
	return out
end
-- An item's middle across, on the screen (from its place in the list).
function C:ListX(view, e)
	local sf = view.scroll
	local ok, sLeft = false, nil
	if sf and sf.GetLeft then ok, sLeft = pcall(sf.GetLeft, sf) end
	return ((ok and sLeft) or 0) + e.x + e.w / 2
end
-- Down from an item with nothing under it among the items: the nearest of the list area's own stops below it (a note's
-- button under the sets), the one nearest across; nil if none.
function C:AreaBelow(view, e, area)
	local best, bestY
	for _, a in ipairs(area or {}) do
		if a.y >= e.y + e.h - TOL and (not bestY or a.y < bestY - TOL) then best, bestY = a, a.y end
	end
	if not best then return nil end
	local row = {}
	for _, a in ipairs(area) do if math.abs(a.y - bestY) <= TOL + 4 then row[#row + 1] = a end end
	local near = nearestX(row, self:ListX(view, e))
	return near and near.b or nil
end
-- (2.5.0-beta24, Shweep on beta23: "in list view, can't seem to go down to get to anything in footer") What's under the
-- list area: of the stops below the scroll area's bottom and inside the window (the tabs along the bottom, the footer),
-- the nearest row, and in it the stop nearest across cx. From where those stops stand, never where the list's items
-- are, so a list scrolled away from its last row still leads there (the line rule's way down was read with that row out
-- of sight, and found nothing).
function C:BelowList(view, cx)
	local pass, sf = view.ctlPass, view.scroll
	if not (pass and sf and sf.GetBottom and view.frame) then return nil end
	local okB, low = pcall(sf.GetBottom, sf)
	local okL, fl = pcall(view.frame.GetLeft, view.frame)
	local okR, fr = pcall(view.frame.GetRight, view.frame)
	if not (okB and low and okL and fl and okR and fr) then return nil end
	local cands, top = {}, nil
	for _, st in ipairs(pass.outside or {}) do
		local mx = st.x + st.w / 2
		if st.sf ~= sf and st.inView ~= false and st.y + st.h <= low + TOL and mx >= fl and mx <= fr then
			cands[#cands + 1] = st
			if not top or st.y + st.h > top then top = st.y + st.h end
		end
	end
	if not top then return nil end
	local row = {}
	for _, st in ipairs(cands) do if st.y + st.h >= top - 6 then row[#row + 1] = st end end
	local near = nearestX(row, cx)
	return near and near.b or nil
end
-- The list's first row that shows in its scroll area: where Down from the lowest tool row goes. From where BagSmith laid
-- each button out (its place in the list, less the scroll), across from the screen's x of the scroll area's left edge.
function C:ListTopShown(view, els, area)
	local sf = view.scroll
	if not sf then return {} end
	local okL, sLeft = pcall(sf.GetLeft, sf)
	local okH, sH = pcall(sf.GetHeight, sf)
	local off = (sf.GetVerticalScroll and sf:GetVerticalScroll()) or 0
	if not (okL and sLeft and okH and sH) then return {} end
	local shown, top = {}, nil
	for _, e in ipairs(els or {}) do
		if e.b.IsShown and e.b:IsShown() and e.y >= off - TOL and e.y + e.h <= off + sH + TOL then
			shown[#shown + 1] = { b = e.b, x = sLeft + e.x, y = e.y, w = e.w, h = e.h }
			if not top or e.y < top then top = e.y end
		end
	end
	-- (2.5.0-beta24) and a note's buttons in the list area (an empty Gear Sets tab's Create Gear Set)
	for _, a in ipairs(area or {}) do
		if a.inView ~= false then
			shown[#shown + 1] = a
			if not top or a.y < top then top = a.y end
		end
	end
	local out = {}
	for _, s in ipairs(shown) do if s.y <= top + TOL then out[#out + 1] = s end end
	return out
end
-- (2.5.0-beta17) The list's last row that shows in its scroll area (fully): where Up from below the list goes.
function C:ListBottomShown(view, els, area)
	local sf = view.scroll
	if not sf then return {} end
	local okL, sLeft = pcall(sf.GetLeft, sf)
	local okH, sH = pcall(sf.GetHeight, sf)
	local off = (sf.GetVerticalScroll and sf:GetVerticalScroll()) or 0
	if not (okL and sLeft and okH and sH) then return {} end
	local shown, low = {}, nil
	for _, e in ipairs(els or {}) do
		if e.b.IsShown and e.b:IsShown() and e.y >= off - TOL and e.y + e.h <= off + sH + TOL then
			shown[#shown + 1] = { b = e.b, x = sLeft + e.x, y = e.y, w = e.w, h = e.h }
			if not low or e.y > low then low = e.y end
		end
	end
	for _, a in ipairs(area or {}) do   -- (2.5.0-beta24) a note's buttons, below the items or alone
		if a.inView ~= false then
			shown[#shown + 1] = a
			if not low or a.y > low then low = a.y end
		end
	end
	local out = {}
	for _, s in ipairs(shown) do if s.y >= low - TOL then out[#out + 1] = s end end
	return out
end
-- (2.5.0-beta34, a tester on beta32, through Shweep: "see how cursor from bottom buttons jumps to left top right section
-- when i'm pressing dpad up"; then Shweep: "Any issue with down from header after a scroll?") Into the list from a button
-- outside it: Up from below it (the footer) to its last row in view, Down from above it (the lowest tool row, List view's
-- headings) to its first row in view, the one nearest across. Those were set when the bags were laid out, from what
-- showed then: once the list scrolled (moving through it, the right stick) they led to the row that was there before,
-- now higher or lower, or out of sight (the game still follows a link to a button scrolled out of sight, and the bags
-- scroll back to it). Now the link is a function the game calls when the press is made (as a way round, C:WrapLink),
-- reading the rows in view as they are then; nil (nothing in view) leaves the press to the game's own guess. One per
-- button, way and window, kept, so linking again changes nothing.
C.intoLinks = setmetatable({}, { __mode = "k" })
C.intoFns = setmetatable({}, { __mode = "k" })   -- (each such function, for the checks)
-- A note's buttons in the list area (C:ListArea, kept from the last linking: their places are the list's own), in view
-- as the list is scrolled now.
function C:AreaNow(view)
	local area = view.ctlArea
	if not (area and #area > 0) then return area end
	local sf = view.scroll
	local okH, sH = pcall(sf.GetHeight, sf)
	local off = (sf.GetVerticalScroll and sf:GetVerticalScroll()) or 0
	if not (okH and sH) then return area end
	local out = {}
	for _, a in ipairs(area) do
		out[#out + 1] = { b = a.b, x = a.x, y = a.y, w = a.w, h = a.h, area = true, inView = (a.y >= off - TOL and a.y + a.h <= off + sH + TOL) }
	end
	return out
end
function C:IntoList(view, b, dir)
	local byDir = C.intoLinks[b]
	if not byDir then byDir = {}; C.intoLinks[b] = byDir end
	local key = dir
	local w = byDir[key]
	if w and w.view == view then return w.fn end
	w = { view = view }
	w.fn = function()
		if not (view.frame and view.frame.IsShown and view.frame:IsShown() and view.scroll) then return nil end
		local l, _, wd = rectOf(b)
		if not l then return nil end
		local els, area = C:Elements(view), C:AreaNow(view)
		local row = (dir == "UP") and C:ListBottomShown(view, els, area) or C:ListTopShown(view, els, area)
		local near = nearestX(row, l + wd / 2)
		return near and near.b or nil
	end
	byDir[key] = w
	C.intoFns[w.fn] = true
	return w.fn
end
-- Whether a button is one of the list's (an item, a section's name, a note's button in the list area), in this pass.
function C:InListPass(view, t)
	local pass = view.ctlPass
	if not (pass and type(t) == "table") then return false end
	if pass.isEl and pass.isEl[t] then return true end
	for _, a in ipairs(pass.area or {}) do if a.b == t then return true end end
	return false
end
-- A way round (C:WrapLink) from a button outside the list that lands in it: its far end found when pressed too, among
-- the window's stops as they are then (the list's in view), by the same rule (C:WrapTarget): round to the far end of
-- the same column. Nothing while Wrap Around at the Edges is off, or with something that way now (the game's guess).
function C:WrapIntoList(view, b, dir, fn)
	if type(fn) ~= "function" or not C.wrapFns[fn] then return fn end
	local w = C.wrapLinks[b] and C.wrapLinks[b][dir]
	if not (w and w.fn == fn and self:InListPass(view, w.target) and not self:InListPass(view, b)) then return fn end
	local byDir = C.intoLinks[b]
	if not byDir then byDir = {}; C.intoLinks[b] = byDir end
	local key = dir .. "/round"
	local r = byDir[key]
	if r and r.view == view then return r.fn end
	r = { view = view }
	r.fn = function()
		if not C:WrapOn() then return nil end
		if not (view.frame and view.frame.IsShown and view.frame:IsShown()) then return nil end
		local stops = C:StopsIn(view.frame)
		local me
		for _, st in ipairs(stops) do if st.b == b then me = st; break end end
		return me and C:WrapTarget(me, dir, stops) or nil
	end
	byDir[key] = r
	C.intoFns[r.fn] = true
	return r.fn
end
-- Links the buttons above the list; fills in want (the list's links) for its first row's Up. True when any changed.
function C:LinkTop(view, els, want)
	if type(SmartNavigation_AddJumpNavigationOverride) ~= "function" then return false end
	local rows = self:TopRows(view)
	local changed, seen = false, {}
	local listTop = self:ListTopShown(view, els, view.ctlPass and view.ctlPass.area)
	for i, row in ipairs(rows) do
		for j, e in ipairs(row) do
			local b = e.b
			seen[b] = true
			local cx = e.x + e.w / 2
			local up = rows[i - 1] and nearestX(rows[i - 1], cx)
			local down = rows[i + 1] and nearestX(rows[i + 1], cx) or (i == #rows and nearestX(listTop, cx)) or nil
			-- (2.5.0-beta14) the line rule first: up and down to the button in the same column, where one is (the
			-- nearest across sent a press over to another column); a row's ends on to what's beside it on the line (the
			-- tabs on that side); and a search that finds nothing, or an empty bank, no longer holds the lowest row's
			-- Down (the tabs and footer below couldn't be reached): it goes on to whatever is below it now
			local lineUp, lineDown = self:LineFrom(view, b, "UP", true), self:LineFrom(view, b, "DOWN", true)
			local below = (not down and i == #rows) and self:LineFrom(view, b, "DOWN") or nil
			-- (2.5.0-beta24) a row's ends: round to its other end (they were held)
			local pstops = view.ctlPass and view.ctlPass.stops or {}
			local me = view.ctlPass and view.ctlPass.byB[b] or e
			local left = row[j - 1] and row[j - 1].b or self:LineFrom(view, b, "LEFT") or self:WrapLink(b, "LEFT", self:WrapTarget(me, "LEFT", pstops), view.frame) or C.STAY
			local right = row[j + 1] and row[j + 1].b or self:LineFrom(view, b, "RIGHT") or self:WrapLink(b, "RIGHT", self:WrapTarget(me, "RIGHT", pstops), view.frame) or C.STAY
			if setEdge(b, "LEFT", left) then changed = true end
			if setEdge(b, "RIGHT", right) then changed = true end
			-- (2.5.0-beta24) the top row's Up: round to the bottom of its column (it was held)
			-- (2.5.0-beta34) round into the list: decided when pressed (C:WrapIntoList)
			local wrapUp = self:WrapIntoList(view, b, "UP", self:WrapLink(b, "UP", self:WrapTarget(me, "UP", pstops), view.frame))
			if setEdge(b, "UP", lineUp or (up and up.b) or wrapUp or C.STAY) then changed = true end
			-- (the lowest row over an empty list, nothing under it on its line: the game's own guess, not held)
			local hold = C.STAY
			if i == #rows and #listTop == 0 then hold = nil end
			-- (2.5.0-beta17, a tester on beta15: "Moving from down buttons group to up skips nearest item section", and the
			-- same downwards) into the list: its first row in view, the button nearest across (a first section shorter
			-- than the row, its items at the left, was skipped: the line rule went on down the button's column)
			-- (2.5.0-beta34) decided when pressed: the first row in view then (C:IntoList)
			local into = (i == #rows and down) and self:IntoList(view, b, "DOWN") or nil
			-- (2.5.0-beta34) a higher row's button with nothing under it in the rows below: the line rule took it straight
			-- into the list, to what showed there then; decided when pressed too
			if lineDown and not into and self:InListPass(view, lineDown) then lineDown = self:IntoList(view, b, "DOWN") end
			local wrapDown = (not (into or lineDown or down or below)) and self:WrapLink(b, "DOWN", self:WrapTarget(me, "DOWN", pstops), view.frame) or nil
			if setEdge(b, "DOWN", into or lineDown or (down and down.b) or below or wrapDown or hold) then changed = true end
		end
	end
	-- the list's first row: Up to the nearest button of the lowest tool row
	local lowest = rows[#rows]
	if lowest and want then
		local okL, sLeft = pcall(view.scroll.GetLeft, view.scroll)
		sLeft = okL and sLeft or 0
		for _, e in ipairs(els or {}) do
			local n = want[e.b]
			if n and n.UP == nil then
				local near = nearestX(lowest, sLeft + e.x + e.w / 2)
				n.UP = self:LineFrom(view, e.b, "UP") or (near and near.b) or nil   -- (2.5.0-beta14) the line rule first
			end
		end
	end
	for b in pairs(self.topLinked[view] or {}) do
		if not seen[b] then
			if type(SmartNavigation_ClearJumpNavigationOverrides) == "function" then pcall(SmartNavigation_ClearJumpNavigationOverrides, b) end
			self.links[b] = nil
			changed = true
		end
	end
	self.topLinked[view] = seen
	return changed
end

------------------------------------------------------------------------
-- Rows and columns everywhere (2.5.0-beta14, Shweep after the fourth report in a row of a place the controller couldn't
-- reach or a press that went the wrong way: "Can we look across the entire addon so we stop fixing this one at a time")
------------------------------------------------------------------------
-- Where BagSmith set no link, the game's navigation guessed: the nearest stop within 45 degrees of the way pressed,
-- middle to middle (its own code: SmartNavigation.lua's GetButtonInfoInDirection). Rows of buttons of different widths
-- (the keyboard's bottom row, the footer, a Helper's buttons) and columns side by side (Settings' list and its page)
-- sent a press up a row, over to the other column, or nowhere. One rule now links every stop BagSmith shows that has no
-- link of its own (its windows and pop-ups; in the bags, the tabs, the footer, the drawer): a press goes to the nearest
-- stop on the same row (left, right) or column (up, down) that way, a stop's middle within half the larger one's height
-- (or width) of the line; where none is, the game guesses as before. Inside a scroll area only stops in view are linked
-- (as the game only goes to those), and a choice made there is kept in its middle (as the game's own moves keep it), so
-- the stops around it are in view. Plain links only (a button), set only when they change.
C.LINE_SLANT = math.cos(math.rad(80))   -- a stop further off the way pressed than this is never that way
local VEC = { UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }
C.VEC = VEC
local STOP_TYPES = { Button = true, CheckButton = true, EditBox = true, ItemButton = true }
-- Whether the game's navigation stops on a frame (Utility.lua's FindButtons, SmartNavigation_CanFocusFrame): a button
-- or a box, or any frame with a mouse script.
local function isStop(c)
	if c.smartNavigationIgnoredContainerFrame then return false end
	local t = c.GetObjectType and c:GetObjectType()
	if STOP_TYPES[t] then return true end
	if c.GetScript then
		local ok, up = pcall(c.GetScript, c, "OnMouseUp")
		if ok and up then return true end
		local ok2, down = pcall(c.GetScript, c, "OnMouseDown")
		if ok2 and down then return true end
	end
	return false
end
C.IsStop = isStop
-- The stops under a frame, as the game finds them: shown, laid out and not passed over (a frame passed over takes its
-- children with it, unless it was passed over alone). Each { b = button, x, y, w, h = its rectangle, sf = the scroll
-- area it's in, inView = whether its middle is inside that area }.
local function scrollRect(sf, cache)
	local r = cache[sf]
	if r == nil then
		local l, b, w, h = rectOf(sf)
		r = l and { l, b, w, h } or false
		cache[sf] = r
	end
	return r or nil
end
function C:StopsIn(root, out, sf, depth, cache)
	out, depth, cache = out or {}, depth or 0, cache or {}
	if depth > 14 or not (root and root.GetChildren) then return out end
	for _, c in ipairs({ root:GetChildren() }) do
		-- (2.5.0-beta24) a Classic button's art, laid over it (the look only): never a stop, wherever it is (the tool rows
		-- passed theirs over since beta6; a note's button in the list area, Gear Sets' Create Gear Set, kept its copy)
		if c.bsArt then
			self:PassArt(c)
		elseif c.ctlOpen and self.popups[c] then
			-- (2.5.2) a pop-up handed to the game inside this window (the Characters list): its stops are its own,
			-- never linked with the window's (which would lead from it to what's behind it)
		elseif c.IsShown and c:IsShown() and c.smartNavigationIgnored ~= true then
			if c.smartNavigationIgnoredDontPropagate ~= true and isStop(c) then
				local l, bt, w, h = rectOf(c)
				if l then
					local s = { b = c, x = l, y = bt, w = w, h = h, mx = l + w / 2, my = bt + h / 2, sf = sf, inView = true }
					local r = sf and scrollRect(sf, cache)
					if sf then
						local mx, my = l + w / 2, bt + h / 2
						s.inView = (r and mx > r[1] and mx < r[1] + r[3] and my > r[2] and my < r[2] + r[4]) and true or false
					end
					out[#out + 1] = s
				end
			end
			local isScroll = c.GetObjectType and c:GetObjectType() == "ScrollFrame"
			self:StopsIn(c, out, isScroll and c or sf, depth + 1, cache)
		end
	end
	return out
end
local function middle(s) return s.mx or (s.x + s.w / 2), s.my or (s.y + s.h / 2) end
-- Where a press goes from stop s by the line rule, among stops: the nearest on its row (or column) that way, in view;
-- nil when none is. (Squared lengths, and a stop behind passed at once: it runs for every stop's every way.)
-- (2.5.0-beta24, Shweep on beta23: "I could get to the Disenchant Anyway button but pressing it did nothing") Two stops
-- in the same place (the Disenchant Helper's Disenchant Anyway, laid over the greyed Disenchant button): the one on
-- top. The first found won, the greyed one under it, where Select does nothing.
local function levelOf(b) return (b.GetFrameLevel and b:GetFrameLevel()) or 0 end
function C:LinePick(s, dir, stops)
	local v = VEC[dir]
	local vx, vy = v[1], v[2]
	local sx, sy = middle(s)
	local slant2 = C.LINE_SLANT * C.LINE_SLANT
	local best, bestLen
	for _, t in ipairs(stops) do
		if t.b ~= s.b and t.inView ~= false then
			local tx, ty = middle(t)
			local dx, dy = tx - sx, ty - sy
			local along = dx * vx + dy * vy
			if along > 0 then
				local off = vx ~= 0 and (dy < 0 and -dy or dy) or (dx < 0 and -dx or dx)
				local tol = vx ~= 0 and math.max(s.h, t.h) / 2 or math.max(s.w, t.w) / 2
				if off <= tol then
					local len2 = dx * dx + dy * dy
					if along * along > slant2 * len2 then
						if not bestLen or len2 < bestLen - 0.5 then best, bestLen = t, len2
						elseif len2 <= bestLen + 0.5 and levelOf(t.b) > levelOf(best.b) then best, bestLen = t, math.min(len2, bestLen) end
					end
				end
			end
		end
	end
	return best
end
-- (2.7.1-beta2, Shweep: "in search using a controller it's difficult to scroll thru a settings page without being forced
-- right to footer buttons") A page that scrolls is one column of rows, most of them out of sight, and on the screen the
-- rows out of sight lie behind whatever sits under the page (Settings' footer). The line rule above looks only at what
-- is in view, so from the last row showing, Down found the footer, in view and in line, though the page went on (and
-- a row with nothing in view in its column got no link at all, and fell to the game's guess). For a window that asks
-- (f.ctlPage: Settings), Up and Down from a stop inside a scroll area keep to the area's own rows while it has any that
-- way, in view or not: the nearest row past this stop's own, and on it the stop nearest across. A link may lead to a
-- row scrolled away (the game follows any link to a button that is shown: SmartNavigation's Navigate), and
-- C:WindowChosen brings the row chosen to the middle. Nil when the area has no row that way: the press leaves it as
-- before (the footer under the last row, the search box over the first). Stops in the same scroll area only: another
-- area's rows, one inside this one too, are its own.
function C:PagePick(s, dir, stops)
	local sf, v = s.sf, VEC[dir]
	if not sf or v[1] ~= 0 then return nil end
	local vy = v[2]
	local sx, sy = middle(s)
	local near, nearH
	for _, t in ipairs(stops) do
		if t.b ~= s.b and t.sf == sf then
			local _, ty = middle(t)
			local along = (ty - sy) * vy
			if along > math.max(s.h, t.h) / 2 and (not near or along < near) then near, nearH = along, t.h end
		end
	end
	if not near then return nil end
	local best, bestOff
	for _, t in ipairs(stops) do
		if t.b ~= s.b and t.sf == sf then
			local tx, ty = middle(t)
			local along = (ty - sy) * vy
			if along > math.max(s.h, t.h) / 2 and along - near <= math.max(nearH, t.h) / 2 then
				local off = tx - sx
				if off < 0 then off = -off end
				-- (two in the same place: the one on top, as C:LinePick)
				if not bestOff or off < bestOff - 0.5 then best, bestOff = t, off
				elseif off <= bestOff + 0.5 and levelOf(t.b) > levelOf(best.b) then best, bestOff = t, math.min(off, bestOff) end
			end
		end
	end
	return best
end
-- (2.5.0-beta24, Shweep: "if you get to a far edge, woudl a wraparound behavior be easy to do, this would apply
-- everywere"; then "Yes", for both ways) Where a press goes nowhere (no stop in the game's own 45 degrees that way, its
-- guess finding nothing too), or is held at a row's end with nothing that way either: round to the far end of the same
-- row (left, right) or column (up, down). Nil if anything is that way, or nothing else is on that line.
C.WRAP_CONE = math.cos(math.rad(45))
-- (2.5.0-beta28, Shweep: "can we make wraparound a setting", then "Yes to all above") Wrap Around at the Edges (ctlWrap,
-- on unless turned off): off, no way round anywhere (each place as before beta24: held at the edge, or the game's own
-- guess); Wrap Around To (ctlWrapTo), with the tabs at a side: "bags", within the list, or "tabs", out to the tab on
-- the line (C:Link). Settings > Windows > Gamepad and Quick Setup's Gamepad Setup.
function C:WrapOn() local db = ns.db; return not (db and db.ctlWrap == false) end
function C:WrapToTabs() local db = ns.db; return self:WrapOn() and db ~= nil and db.ctlWrapTo == "tabs" end
-- anything in sight within the game's own 45 degrees that way
-- (2.5.0-beta26) skip(stop): stops left out (Split View: a section's name going sideways from an item, an item from a name)
local function coneHas(s, dir, stops, skip)
	local v = VEC[dir]
	local vx, vy = v[1], v[2]
	local sx, sy = middle(s)
	for _, t in ipairs(stops) do
		if t.b ~= s.b and t.inView ~= false and not (skip and skip(t, s)) then
			local tx, ty = middle(t)
			local dx, dy = tx - sx, ty - sy
			local len = math.sqrt(dx * dx + dy * dy)
			if len > 0 and (dx * vx + dy * vy) / len >= C.WRAP_CONE - 1e-9 then return true end
		end
	end
	return false
end
C.ConeHas = coneHas
function C:WrapTarget(s, dir, stops, skip)
	if not s then return nil end
	local v = VEC[dir]
	local vx, vy = v[1], v[2]
	local sx, sy = middle(s)
	if coneHas(s, dir, stops, skip) then return nil end
	local best, bestAlong
	for _, t in ipairs(stops) do
		if t.b ~= s.b and t.inView ~= false and not (skip and skip(t, s)) then
			local tx, ty = middle(t)
			local dx, dy = tx - sx, ty - sy
			local back = -(dx * vx + dy * vy)
			local off = vx ~= 0 and (dy < 0 and -dy or dy) or (dx < 0 and -dx or dx)
			local tol = vx ~= 0 and math.max(s.h, t.h) / 2 or math.max(s.w, t.w) / 2
			if back > 0 and off <= tol then
				-- (two in the same place: the one on top, as C:LinePick)
				if not bestAlong or back > bestAlong + 0.5 then best, bestAlong = t, back
				elseif back >= bestAlong - 0.5 and levelOf(t.b) > levelOf(best.b) then best, bestAlong = t, math.max(back, bestAlong) end
			end
		end
	end
	return best and best.b or nil
end
-- (2.5.0-beta25, Shweep on beta24: "Can't get to Currency Panel anymore after opening it") A way round is decided when
-- it's pressed. Set while the bags were linked with the Currency Drawer shut, it kept the press from the drawer once
-- it opened (an empty way let the game's own guess find it). Now the link is a function the game calls on the press
-- (SmartNavigation_GetNavigationOverrideFrame): it looks at the window as it is then, and with anything in sight
-- within the game's own 45 degrees that way it answers nothing, so the game's guess takes the press there; else round.
-- One function for a button and way, kept while it leads to the same place in the same window (nothing changes for
-- the game to read again).
C.wrapLinks = setmetatable({}, { __mode = "k" })
C.wrapFns = setmetatable({}, { __mode = "k" })   -- (each such function: a way round, for the checks)
function C:WrapLink(from, dir, target, win, skip)
	if not C:WrapOn() then return nil end   -- (2.5.0-beta28) Wrap Around at the Edges off
	if not (from and target and win) then return target end
	local byDir = C.wrapLinks[from]
	if not byDir then byDir = {}; C.wrapLinks[from] = byDir end
	local w = byDir[dir]
	if w and w.target == target and w.win == win and w.skip == skip then return w.fn end
	w = { target = target, win = win, skip = skip }
	w.fn = function()
		if not C:WrapOn() then return nil end   -- (2.5.0-beta28) turned off since (linked again then: C:WrapChanged)
		if not (target.IsVisible and target:IsVisible()) then return nil end
		if C:SomethingThatWay(from, dir, win, skip) then return nil end
		return target
	end
	byDir[dir] = w
	C.wrapFns[w.fn] = true
	return w.fn
end
-- Is anything in sight that way from button b, in window win as it is now?
function C:SomethingThatWay(b, dir, win, skip)
	if not (win and win.IsVisible and win:IsVisible()) then return false end
	local stops = self:StopsIn(win)
	local s
	for _, st in ipairs(stops) do if st.b == b then s = st; break end end
	if not s then
		local l, bt, w, h = rectOf(b)
		if not l then return false end
		s = { b = b, x = l, y = bt, w = w, h = h }
	end
	return coneHas(s, dir, stops, skip)
end
-- (2.5.0-beta26) a section's name in the bags (its header: a lane of its own, no item) and the two skips for Split View's
-- sideways ways round: only what's on the row's own line counts (the tabs or the footer below don't), and from an item no
-- section's name, from a name no item
function C.IsName(b) return b ~= nil and b ~= true and type(b) == "table" and b.laneId ~= nil and not b.rec end
local function offLine(t, s)
	if not s then return false end
	local _, ty = middle(t)
	local _, sy = middle(s)
	return math.abs(ty - sy) > math.max(t.h or 0, s.h or 0) / 2
end
C.SKIP_NAMES = function(st, s) return C.IsName(st.b) or offLine(st, s) end
C.SKIP_ITEMS = function(st, s) return (st.b and st.b.inLane ~= nil) or offLine(st, s) end
-- Every stop's links by the line rule: { [button] = { UP = button or nil, ... } }; from: only these stops' (else all).
-- win: the window they're in (a way round is decided there when pressed, C:WrapLink).
-- (2.7.1-beta2) page: Up and Down inside a scroll area keep to its rows while it has any that way (C:PagePick), unless
-- the line rule already found one of them in view.
function C:LineWant(stops, from, win, page)
	local want = {}
	for _, s in ipairs(from or stops) do
		local n = {}
		for _, d in ipairs(DIRS) do
			local t = self:LinePick(s, d, stops)
			if page and s.sf and not (t and t.sf == s.sf) then t = self:PagePick(s, d, stops) or t end
			n[d] = (t and t.b) or self:WrapLink(s.b, d, self:WrapTarget(s, d, stops), win)   -- (2.5.0-beta24) round, where nothing is that way
		end
		want[s.b] = n
	end
	return want
end
-- Set what the line rule wants, for one owner (a window; a bags window's pieces), only where it changed; a way the rule
-- set before and wants no more is cleared. skip(b, d): a way another part of BagSmith links (a list's own, the tool
-- rows', the tabs' way back to the list), left alone. True when any changed.
C.lineLinked = setmetatable({}, { __mode = "k" })   -- owner -> { [button] = { [dir] = true } }
function C:ApplyLines(owner, want, skip)
	if type(SmartNavigation_AddJumpNavigationOverride) ~= "function" then return false end
	local before = self.lineLinked[owner] or {}
	local now, changed = {}, false
	for b, n in pairs(want) do
		for _, d in ipairs(DIRS) do
			if not (skip and skip(b, d)) then
				local t = n[d]
				if t ~= nil then
					if setEdge(b, d, t) then changed = true end
					now[b] = now[b] or {}
					now[b][d] = true
				elseif before[b] and before[b][d] then
					if setEdge(b, d, nil) then changed = true end
				end
			end
		end
	end
	for b, dirs in pairs(before) do
		if not want[b] then
			for d in pairs(dirs) do
				if not (skip and skip(b, d)) and setEdge(b, d, nil) then changed = true end
			end
		end
	end
	self.lineLinked[owner] = now
	return changed
end
-- (2.5.0-beta14) A button with one of its own laid over it (the bank's slot for sale and its purchase overlay): the
-- button passed over alone while the one on it shows, so the controller stops on that one.
C.underPassed = setmetatable({}, { __mode = "k" })
function C:PassUnder(b, on)
	if not b or self:Locked() then return end
	if on and not C.underPassed[b] then
		if type(SmartNavigation_MarkFrameIgnored) == "function" then C.underPassed[b] = true; pcall(SmartNavigation_MarkFrameIgnored, b, true) end
	elseif not on and C.underPassed[b] then
		C.underPassed[b] = nil
		if type(SmartNavigation_ClearIgnoreStatus) == "function" then pcall(SmartNavigation_ClearIgnoreStatus, b) end
	end
end
-- The scroll area a button is in, inside frame f (nil if none).
function C:ScrollOf(b, f)
	local p, n = b and b.GetParent and b:GetParent(), 0
	while p and p ~= f and n < 20 do
		if p.GetObjectType and p:GetObjectType() == "ScrollFrame" then return p end
		p = p.GetParent and p:GetParent() or nil
		n = n + 1
	end
	return nil
end
-- (2.7.3-beta2, Shweep: "Yes fix them for the rare cases and the DE issue with the corner buttons") A list with its
-- buttons under it in the window's corners (the Disenchant Helper's Results and Close): from the list's last row they
-- are far out of line with the row's middle, so Down went round to the top of the window, and Up from Close passed the
-- list for a button above it. For a window that names its list (f.ctlUnder, a scroll area): Down from a stop of the
-- list with none of the list's stops under it goes to the nearest stop under the list (of the nearest row of them, the
-- one nearest across), before any way round; and Up from each stop on that row goes into the list, to its lowest row
-- that shows (the stop on it nearest across). Nothing when the list shows no row, or nothing is under it.
local function nearestAcross(row, x)
	local best, bestOff
	for _, st in ipairs(row) do
		local off = math.abs((st.x + st.w / 2) - x)
		if not bestOff or off < bestOff - 0.5 then best, bestOff = st, off end
	end
	return best
end
function C:UnderList(f, want, stops)
	local sf = f and f.ctlUnder
	if not sf then return end
	local l, low = rectOf(sf)   -- (nil while it isn't shown)
	if not l then return end
	local under, top = {}, nil
	for _, st in ipairs(stops) do
		if st.sf ~= sf and st.inView ~= false and st.y + st.h <= low + TOL then
			under[#under + 1] = st
			if not top or st.y + st.h > top then top = st.y + st.h end
		end
	end
	if not top then return end
	local row = {}
	for _, st in ipairs(under) do if st.y + st.h >= top - 6 then row[#row + 1] = st end end
	local inList, lowest = {}, nil
	for _, st in ipairs(stops) do
		if st.sf == sf then
			inList[#inList + 1] = st
			if st.inView ~= false and (not lowest or st.y < lowest) then lowest = st.y end
		end
	end
	for _, s in ipairs(inList) do
		local _, sy = middle(s)
		local below = false
		for _, t in ipairs(inList) do
			if t.b ~= s.b then
				local _, ty = middle(t)
				if sy - ty > math.max(s.h, t.h) / 2 then below = true; break end
			end
		end
		if not below then
			local t = nearestAcross(row, middle(s))
			if t then want[s.b] = want[s.b] or {}; want[s.b].DOWN = t.b end
		end
	end
	if not lowest then return end
	local bottom = {}
	for _, st in ipairs(inList) do if st.inView ~= false and st.y <= lowest + 6 then bottom[#bottom + 1] = st end end
	for _, u in ipairs(row) do
		local t = nearestAcross(bottom, middle(u))
		if t then want[u.b] = want[u.b] or {}; want[u.b].UP = t.b end
	end
end
-- A window's or pop-up's stops, linked by the line rule; its own links on top (f.ctlLinks(f, want, stops), which may
-- change want) and any it sets itself left alone (f.ctlSkipLink(b, d)). True when any changed. (2.7.3-beta2) With the
-- list its corner buttons stand under, where it names one (C:UnderList), before its own links.
function C:LinkLines(f)
	if not (self.enabled and f and f.IsShown and f:IsShown()) or self:Locked() then return false end
	local stops = self:StopsIn(f)
	local want = self:LineWant(stops, nil, f, f.ctlPage)
	if f.ctlUnder then self:UnderList(f, want, stops) end
	if f.ctlLinks then f.ctlLinks(f, want, stops) end
	return self:ApplyLines(f, want, f.ctlSkipLink)
end
-- A choice the game made in a window: inside a scroll area it's kept in the area's middle (SmartNavigation.lua's
-- HandleScroll, which the game's own moves do and a link doesn't), and the links follow.
function C:WindowChosen(f, btn)
	if not (btn and f and f.ctlOpen) or self:Locked() then return end
	self:RefreshStrip(f)   -- (2.5.0-beta19) its words follow the choice (Settings' Back: Fold inside a card, else Close)
	local sf = self:ScrollOf(btn, f)
	if sf and sf.GetVerticalScroll and sf.SetVerticalScroll and sf.GetCenter and btn.GetCenter then
		local _, sMid = sf:GetCenter()
		local _, bMid = btn:GetCenter()
		if sMid and bMid then
			local range = 0
			if sf.GetVerticalScrollRange then range = sf:GetVerticalScrollRange() or 0
			elseif sf.child or (sf.GetScrollChild and sf:GetScrollChild()) then
				local c = sf.GetScrollChild and sf:GetScrollChild() or sf.child
				range = math.max(0, (c:GetHeight() or 0) - (sf:GetHeight() or 0))
			end
			local cur = sf:GetVerticalScroll() or 0
			local want = math.max(0, math.min(range, cur + (sMid - bMid)))
			if math.abs(want - cur) > 0.5 then sf:SetVerticalScroll(want) end
		end
	end
	self:LinkLines(f)
	if f.ctlChosen then f.ctlChosen(f, btn) end
end
-- The pieces that hang beside a bags window, from it (the Currency Drawer beside the bags, the Characters list): the
-- line rule's too, and never the tool rows.
function C:Beside(view)
	local out = {}
	if not (view and view.frame) then return out end
	local d = view.isMain and ns.Drawer and ns.Drawer.frame
	if d then out[#out + 1] = d end
	local chars = view.isMain and ns.Popups and ns.Popups.chars
	if chars then out[#out + 1] = chars end
	return out
end
-- (2.5.0-beta25, Shweep on beta24: "Can't get to Currency Panel anymore after opening it", "at least from a header item")
-- Nothing linked the bags again when the drawer opened: its ways in waited for the next relink, and the ways round
-- (wraparound, set while it was shut) kept a press from finding it. Now a piece beside the bags that opens, closes or
-- changes has them linked again the next frame (as a new layout does).
function C:BesideChanged(view)
	view = view or (ns.Window and ns.Window.main)
	if not (view and view.frame and self.enabled and self.registered[view]) then return end
	ns:NextFrame("controller:link:" .. tostring(view.name), function()
		if view.frame:IsShown() and not C:Locked() then C:Link(view) end
	end)
end
-- (2.5.0-beta28) Wrap Around at the Edges or Wrap Around To changed: the bags and bank, and every window open now (Settings
-- itself among them), linked again
function C:WrapChanged()
	if not self.enabled then return end
	for view in pairs(self.registered or {}) do self:BesideChanged(view) end
	for f in pairs(self.windows or {}) do
		if f.ctlOpen and f.IsShown and f:IsShown() then
			ns:NextFrame("controller:lines:" .. tostring(f), function() if f.ctlOpen and f:IsShown() and not C:Locked() then C:LinkLines(f) end end)
		end
	end
end
ns:OnSignal("SETTINGS_CHANGED", function(key)
	if key == nil or key == "ctlWrap" or key == "ctlWrapTo" then C:WrapChanged() end
end)
-- A bags window's stops (the list's buttons among them), kept for one linking pass (C:Link).
function C:ViewStops(view)
	return self:StopsIn(view.frame)
end
-- Where a press goes from button b of a bags window, by the line rule among the stops outside the list (all: among
-- every stop, the list's shown in view among them); nil if none.
function C:LineFrom(view, b, dir, all)
	local pass = view.ctlPass
	if not pass then return nil end
	local s = pass.byB[b]
	if not s then
		local l, bt, w, h = rectOf(b)
		if not l then return nil end
		s = { b = b, x = l, y = bt, w = w, h = h }
	end
	local t = self:LinePick(s, dir, all and pass.stops or pass.outside)
	return t and t.b or nil
end
-- A bags window's pieces outside the list and the tool rows (the tabs and their handle, the footer, the drawer, the
-- bank's buttons): linked by the line rule, apart from the ways their own code sets (the tabs' way back to the list,
-- the footer's way down to tabs below the window). True when any changed.
function C:LinkViewLines(view, now)
	local pass = view.ctlPass
	if not pass then return false end
	local top, edges = self.topLinked[view] or {}, self.edgeLinked[view] or {}
	local headRow = {}
	for b in pairs(now or {}) do
		if not b.rec then for _, x in ipairs(self:HeaderRow(b)) do headRow[x] = true end end
	end
	local from = {}
	for _, s in ipairs(pass.stops) do
		if not (now and now[s.b]) and not top[s.b] and not headRow[s.b] then from[#from + 1] = s end
	end
	local want = self:LineWant(pass.stops, from, view.frame)
	if view.isMain and ns.Drawer and ns.Drawer.frame and ns.Drawer.frame:IsShown() then self:DrawerRowLinks(want) end   -- (2.5.0-beta25)
	-- (2.5.0-beta24) a note's buttons in the list area, as one of its rows: Up to the nearest item above (nearest
	-- across), else the lowest tool row; Down to the next of them below, else what's under the list area
	if pass.area and #pass.area > 0 then
		local rows = self:TopRows(view)
		local lowest = rows[#rows]
		local okL, sLeft = false, nil
		if view.scroll and view.scroll.GetLeft then okL, sLeft = pcall(view.scroll.GetLeft, view.scroll) end
		sLeft = (okL and sLeft) or 0
		for _, a in ipairs(pass.area) do
			local n = want[a.b]
			if n then
				local cx = a.x + a.w / 2
				local above, aboveY = {}, nil
				for _, e in ipairs(pass.els or {}) do
					local bottom = e.y + e.h
					if bottom <= a.y + TOL and (not aboveY or bottom > aboveY + TOL) then above, aboveY = {}, bottom end
					if aboveY and math.abs(bottom - aboveY) <= TOL and bottom <= a.y + TOL then above[#above + 1] = { b = e.b, x = sLeft + e.x, w = e.w } end
				end
				local up = nearestX(above, cx) or (lowest and nearestX(lowest, cx))
				if up then n.UP = up.b end
				local below, belowY = nil, nil
				for _, o in ipairs(pass.area) do
					if o ~= a and o.y >= a.y + a.h - TOL and (not belowY or o.y < belowY) then below, belowY = o, o.y end
				end
				n.DOWN = (below and below.b) or self:BelowList(view, cx) or n.DOWN
			end
		end
	end
	-- (2.5.0-beta17, a tester on beta15: "Moving from down buttons group to up skips nearest item section") Up from below
	-- the list into it (the footer's buttons): its last row in view, the button nearest across. The line rule went on up
	-- the button's column, past a last section whose items sit at the left, into the one above.
	local bottom = pass.listBottom
	local okB, listLow = false, nil
	if view.scroll and view.scroll.GetBottom then okB, listLow = pcall(view.scroll.GetBottom, view.scroll) end
	-- (2.5.0-beta24) the list area's own stops are its rows here too (a note's button), and a way up that went past the
	-- whole list area (to the tool rows, over an empty tab's note) comes into it instead
	local areaB = {}
	for _, a in ipairs(pass.area or {}) do areaB[a.b] = true end
	local okT, listTop = false, nil
	if view.scroll and view.scroll.GetTop then okT, listTop = pcall(view.scroll.GetTop, view.scroll) end
	local okFL, fLeft = pcall(view.frame.GetLeft, view.frame)
	local okFR, fRight = pcall(view.frame.GetRight, view.frame)
	local function past(t, st)
		local ts = pass.byB[t]
		local mx = st.x + st.w / 2
		-- (only for a stop under the window's own list: never the pieces beside it, the Currency Drawer)
		return ts and okT and listTop and okFL and fLeft and okFR and fRight and mx >= fLeft and mx <= fRight and ts.y >= listTop - TOL
	end
	if bottom and #bottom > 0 and okB and listLow then
		for _, st in ipairs(from) do
			local n = want[st.b]
			local t = n and n.UP
			if t and ((pass.isEl and pass.isEl[t]) or areaB[t] or past(t, st)) and not areaB[st.b] and st.y + st.h / 2 < listLow then
				-- (2.5.0-beta34) decided when pressed: the last row in view then (C:IntoList)
				if nearestX(bottom, st.x + st.w / 2) then n.UP = self:IntoList(view, st.b, "UP") end
			end
		end
	end
	-- (2.5.0-beta34) a way round from a piece outside the list that lands in it (Up round from the top, Down round from
	-- the bottom): decided when pressed (C:WrapIntoList), as the ways straight into it are
	for _, st in ipairs(from) do
		local n = want[st.b]
		if n then
			for _, d in ipairs({ "UP", "DOWN" }) do
				if n[d] then n[d] = self:WrapIntoList(view, st.b, d, n[d]) end
			end
		end
	end
	return self:ApplyLines(view, want, function(b, d) return edges[b] and edges[b][d] or false end)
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
C.KEY_PREV_WINDOW = GAMEPAD_TRIGGER_LEFT or "PADLTRIGGER"     -- (2.5.0-beta4) the game's own: the window before / after
C.KEY_NEXT_WINDOW = GAMEPAD_TRIGGER_RIGHT or "PADRTRIGGER"
C.WINDOWS_LABEL = L["Switch Window"]
-- (2.5.0-beta6) a shoulder button's name as the game writes it for this controller (LB, L1...), else LB and RB
C.KEY_FALLBACK = { PREV = "LB", NEXT = "RB" }
function C:KeyName(which)
	local key = which == "PREV" and C.KEY_PREV or C.KEY_NEXT
	if type(GetBindingText) == "function" then
		local ok, t = pcall(GetBindingText, key, "KEY_", true)
		if ok and type(t) == "string" and t ~= "" and t ~= key and (#t <= 6 or t:find("^|[AT]")) then return t end
	end
	return C.KEY_FALLBACK[which] or "LB"
end
-- More than one window the game's controller moves between (the triggers then switch).
function C:OtherWindows()
	local M = fcm()
	return (M and type(M.shownFrames) == "table" and #M.shownFrames > 1) and true or false
end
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
	local put = CreateFrame("Button", C.PUT_DOWN_BUTTON, UIParent)   -- (2.5.0-beta6) Use while holding an item
	put:Hide()
	put:SetScript("OnClick", function() C:PutDown() end)
	return self.bindOwner
end
-- (2.5.0-beta7) While a spell waits for an item (a sharpening stone, an enchant) and a BagSmith window has the controller,
-- B is bound to a secure button whose action is the game's own "stop", so the game cancels it, not BagSmith's code
-- (Baganator does the same). Let go when the spell no longer waits, the window loses the controller, a fight starts or
-- controller mode goes off.
C.STOP_BUTTON = "BagSmithControllerStopTargeting"
function C:StopButton()
	if self.stopButton ~= nil then return self.stopButton end
	self.stopButton = false
	local ok, b = pcall(CreateFrame, "Button", C.STOP_BUTTON, UIParent, "SecureActionButtonTemplate")
	if not (ok and b) then return false end
	b:Hide()
	b:SetAttribute("type", "stop")
	if b.RegisterForClicks then b:RegisterForClicks("AnyUp", "AnyDown") end
	self.stopKeys = self.stopKeys or CreateFrame("Frame", "BagSmithControllerStopKeys", UIParent)
	self.stopButton = b
	return b
end
function C:TargetingChanged()
	if not self.enabled or self:Locked() or not canBindKeys() then return end
	local want = (SpellIsTargeting and SpellIsTargeting() and self.boundView ~= nil) and true or false
	if want == (self.stopBound and true or false) then return end
	if not want then self:UnbindStop(); return end
	local b = self:StopButton()
	if not b then return end
	pcall(SetOverrideBindingClick, self.stopKeys, true, C.KEY_BACK, C.STOP_BUTTON)
	self.stopBound = true
end
function C:UnbindStop()
	if not self.stopBound then return end
	self.stopBound = nil
	if self.stopKeys and canBindKeys() and not self:Locked() then pcall(ClearOverrideBindings, self.stopKeys) end
end
-- (2.5.0-beta18, a tester on beta17: "it's kind of wacky to put campfire and sleepin bag ... pressing X do nothing, so you
-- need to open bag again, use item again"; Shweep: "add all to beta18") An item you place on the ground, used with X:
-- the game shows where it will go and closes the bags, and the closing let go of X and B (C:Unannounce), so neither
-- did anything while the circle waited. Using the item again is the game's way to put it down. So when a window
-- closes while a spell that X just started waits for a place (not for an item: a sharpening stone keeps the bags),
-- X stays on that same bag slot (a secure button: the game's own "item" action) and B on the game's stop, with a
-- small prompt near the bottom of the screen, until the spell stops waiting, a window takes the controller again, a
-- fight starts or the Controller UI goes off.
-- (2.5.0-beta22, the same tester on beta18 and later: "Can't place sleeping bag and campfire ... after using placeable
-- items you get aura but pressing X don't start placing it and game keep saying "you don't have target to attack"",
-- "cursor is gloving so you then put bag/campfire by mouse"; Shweep: "yes add it") Using the item again doesn't put it
-- down on Forever: the second use looks for a target. So X now uses it at your feet (a secure macro, "/use [@player]"
-- on that same bag slot), the place the game takes for a spell put on the ground when it's given a unit.
-- (2.5.0-beta23, Shweep on beta22: "now no way to drop it onto the ground to use"; "A doesn't place it or RT"; his chat
-- tests with it out: "/use [@cursor]" nothing, "/stopspelltarget" "yes goes away", "/use [@player]" "nope"; then "did
-- some research and found general issues w/ this reported by players", "yes build beta23") On Forever nothing but a
-- mouse click puts these down since a game update: no macro, no button. So Use is no longer kept for it (it's the
-- game's own again once the bags close); Back stays on the game's stop, which works, and the prompt says the mouse puts
-- it down.
C.PLACE_NOTE = L["Click the ground with your mouse to put it down."]
C.USE_FRESH = 1   -- seconds: a spell that starts waiting this soon after X used an item is that item's
C.PLACE_PROMPT_Y = 200   -- the prompt's height above the bottom of the screen
-- The item buttons' right-click (Core/Buttons.lua, after the game's own click): which slot was just used.
function C:NoteUse(rec)
	if not (self.enabled and rec and rec.bag and rec.slot and rec.itemID) then return end
	self.lastUse = { bag = rec.bag, slot = rec.slot, itemID = rec.itemID, at = GetTime() }
end
-- CURRENT_SPELL_CAST_CHANGED: a spell starts or stops waiting
function C:SpellWaitChanged()
	local waiting = (SpellIsTargeting and SpellIsTargeting()) and true or false
	if waiting and not self.spellWaiting then
		local u = self.lastUse
		self.waitFrom = (u and GetTime() - u.at <= C.USE_FRESH) and u or nil
		self.lastUse = nil
	elseif not waiting then
		self.waitFrom = nil
		self:EndPlace()
	end
	self.spellWaiting = waiting
end
-- What a window closing now leaves waiting: the slot X used, while its spell waits for a place; else nil
function C:PlaceWanted(view)
	local u = self.waitFrom
	if not (u and self.enabled and view and self.boundView == view) or self:Locked() or not canBindKeys() then return nil end
	if not (SpellIsTargeting and SpellIsTargeting()) then return nil end
	if SpellCanTargetItem and SpellCanTargetItem() then return nil end   -- waiting for an item: not a place
	local info = C_Container and C_Container.GetContainerItemInfo and C_Container.GetContainerItemInfo(u.bag, u.slot)
	if not (info and info.itemID == u.itemID) then return nil end
	return u
end
function C:StartPlace(u)
	local stop = self:StopButton()
	if not stop then return false end
	self.placeKeys = self.placeKeys or CreateFrame("Frame", "BagSmithControllerPlaceKeys", UIParent)
	pcall(SetOverrideBindingClick, self.placeKeys, true, C.KEY_BACK, C.STOP_BUTTON)   -- (2.5.0-beta23: Back alone)
	self.placing = u
	self:ShowPlacePrompt(true)
	return true
end
function C:EndPlace()
	if not self.placing then return end
	self.placing = nil
	self:ShowPlacePrompt(false)
	if self.placeKeys and canBindKeys() and not self:Locked() then pcall(ClearOverrideBindings, self.placeKeys) end
end
function C:ShowPlacePrompt(show)
	if not show then
		if self.placeStripShown and self.placeStrip then pcall(self.placeStrip.HideAndDeactivateBindings, self.placeStrip) end
		self.placeStripShown = nil
		if self.placeNote then self.placeNote:Hide() end
		return
	end
	if self.placeStrip == nil then
		local holder = CreateFrame("Frame", "BagSmithPlacePromptHolder", UIParent)
		holder:SetSize(1, 1)
		holder:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, C.PLACE_PROMPT_Y)
		self.placeHolder = holder
		-- (2.5.0-beta23) Back: Cancel, and above it a line saying the mouse puts it down
		self.placeStrip = self:MakeStrip(holder, "BagSmithPlacePrompts", { { id = "Cancel", keys = C.KEY_BACK, label = CANCEL or L["Cancel"] } })
		local note = UIParent:CreateFontString("BagSmithPlacePromptNote", "OVERLAY", "GameFontHighlight")
		note:SetPoint("BOTTOM", holder, "BOTTOM", 0, C.PROMPT_H + 6)
		note:SetText(C.PLACE_NOTE)
		note:Hide()
		self.placeNote = note
	end
	if self.placeNote then self.placeNote:Show() end
	local ft, holder = self.placeStrip, self.placeHolder
	if not ft then return end
	pcall(ft.SetCustomAnchor, ft, { SetPoint = function(_, region) region:SetPoint("BOTTOM", holder, "BOTTOM", 0, 0) end })
	pcall(ft.ApplyInputLegendAttachment, ft)
	if pcall(ft.ShowAndActivateBindings, ft) then self.placeStripShown = true end
	pcall(ft.Refresh, ft)
end
function C:BindKeys(view)
	if not (self.enabled and canBind()) or self:Locked() then return end
	if self.moveSize then return end   -- (2.5.0-beta12) Move & Size has the controller
	if self.bindBar then return end    -- (2.7.0-beta1) and so has Bind to Action Bar's chooser
	self:EndPlace()   -- (2.5.0-beta18) a window has the controller again: X and B are its own
	local o = self:BindOwner()
	pcall(ClearOverrideBindings, o)
	pcall(SetOverrideBindingClick, o, true, C.KEY_PREV, "BagSmithControllerPrevSection")
	pcall(SetOverrideBindingClick, o, true, C.KEY_NEXT, "BagSmithControllerNextSection")
	self.boundView, self.useBound, self.useKey = view, nil, nil
	local SN = nav()
	local cur = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	self:BindUse(view, cur)
	self:TargetingChanged()   -- (2.5.0-beta7) a spell already waiting: B is the game's stop
	self:CatcherRefresh()   -- (2.5.0-beta8) the shoulders through BagSmith's own catcher too
end
-- view nil: whichever window has them
function C:UnbindKeys(view)
	if view and self.boundView ~= view then return end
	if not (self.boundView or self.useBound) then return end
	self:LetGoBlizzard()   -- (2.6.1-beta3) standing ready for Blizzard's bags: no more
	if canBind() and self.bindOwner and not self:Locked() then pcall(ClearOverrideBindings, self.bindOwner) end
	self.boundView, self.useBound, self.useKey = nil, nil, nil
	self:UnbindStop()   -- (2.5.0-beta7)
	self:CatcherRefresh()   -- (2.5.0-beta8)
end
-- The chosen button's item button name, when it holds an item (not an empty slot, a header, a tab).
function C:ItemName(btn)
	return btn and btn.rec and not btn.rec.empty and btn.GetName and btn:GetName() or nil
end
-- Use and (2.5.0-beta3) More Actions follow the chosen button: on an item, Use is that item's own button and More
-- Actions BagSmith's menu for it; elsewhere nothing of ours (the game's own handling)
-- (2.5.0-beta6) An item in your hand that this window could take (Put Down).
C.PUT_DOWN_BUTTON = "BagSmithControllerPutDown"
function C:Holding(view)
	if not (CursorHasItem and CursorHasItem()) then return false end
	local D = ns.Drop
	return (view and D and D.CanTake and D.CanTake(view)) and true or false
end
-- Put Down: the item in your hand into the first free slot that fits (a split never back onto its own stack; a special
-- bag first for what it holds), the mouse's drop-anywhere rule. No room: chat says so and it stays in your hand.
function C:PutDown()
	local view = self.boundView
	if not (view and self.enabled) or self:Locked() then return false end
	local D = ns.Drop
	return (D and D.PutDown and D:PutDown(view)) and true or false
end
-- (2.5.0-beta5) What Y opens on the chosen button: "item", "section" (a section header that has a menu) or "tab".
function C:MoreKind(view, btn)
	if not btn then return nil end
	if self:ItemName(btn) then return "item" end
	-- (2.5.0-beta15) a bag's own window: its cells are plain (never secure), so Use stays the main window's, but its
	-- item menu is BagSmith's own (as Alt+click there)
	-- (2.6.0-beta7, the self-audit, finding 1) only a live one: a saved item has no slot of its own to act on
	if view and view.kind == "bag" and not (view.IsCached and view:IsCached()) and btn.rec and not btn.rec.empty and btn.rec.itemID then return "item" end
	-- (2.5.0-beta15) a bag slot on the bag strip or the bank's: Take Out, Open Its Window
	if btn.bsBagSlot then return "bagslot" end
	if btn.bsDrawerRow and btn.key and not btn.kid then return "currency" end   -- (2.5.0-beta24) a Currency Drawer row
	if btn.bsDrawerWord and btn.GetParent and btn:GetParent().bsDrawerRow then return "currency" end   -- (beta25) its buttons
	if not btn.rec and btn.laneId ~= nil and btn.laneId ~= "" and btn.laneId ~= "~all" then return "section" end
	for _, t in ipairs(view and view.tabButtons or {}) do if t == btn and t.sheet ~= nil then return "tab" end end
	-- (2.5.0-beta12) a button above the list (or the search box): the window's own menu (Move & Size)
	if view and self.topLinked[view] and self.topLinked[view][btn] then return "window" end
	return nil
end
-- (2.6.1-beta3, Shweep on beta2 with a controller: "are you sure there is no better way to do this, this kinda sucks
-- tbh") The Blizzard's Bags button with a gamepad, in one press. While the choice rests on it, BagSmith stands ready
-- (Core/Hooks.lua, Hooks:Arm) and A is the game's own bag command: the player's press runs the game's own opening,
-- with nothing of BagSmith's in it (beta1's own call of it was refused; beta2 left the press to the player's bags
-- button). An override binding on this window's keys, as the item menu's entries the game must do itself have (C.MENU_ACTION);
-- any other choice lets go, and A is the game's own Select again. If the game doesn't take the binding, A presses the
-- button as before and BagSmith says which button opens Blizzard's bags.
C.BAG_COMMAND = "OPENALLBAGS"
function C:OnBlizzardButton(view, btn)
	if not (view and btn and view.btnBlizzard ~= nil and btn == view.btnBlizzard) then return false end
	-- (the window itself on the screen: a choice left on the button of a window just closed is no choice)
	return (btn.IsShown and btn:IsShown() and view.frame and view.frame:IsShown() and self:On()) and true or false
end
function C:LetGoBlizzard()
	if not self.armedKey then return end
	self.armedKey = nil
	if self.bindOwner then pcall(SetOverrideBinding, self.bindOwner, true, C.KEY_SELECT, nil) end
	local H = ns.Hooks
	if H and H.armed then H:Disarm() end
end
-- Combat starting lets go at once (the binding can still be changed then); when it ends, or a visit ends with the
-- choice still on the button, the keys follow the choice again.
ns:OnSignal("COMBAT_STARTED", function() C:LetGoBlizzard() end)
local function rebind()
	if not (C.boundView and canBind()) or C:Locked() then return end
	C.useKey = nil
	C:BindUse(C.boundView, C:CurrentButton())
end
ns:OnSignal("COMBAT_ENDED", function() C_Timer.After(0, rebind) end)   -- (a frame on: once everything that waited for combat's end has run)
ns:OnSignal("BLIZZARD_VISIT_ENDED", rebind)
function C:BindUse(view, btn)
	if self.boundView ~= view or not canBind() or self:Locked() then return end
	-- (2.5.0-beta6) holding an item: Use puts it down in a free slot of this window (By Section and List view have no empty
	-- slot to aim at), and More Actions waits until your hand is empty
	local held = self:Holding(view)
	local name = not held and self:ItemName(btn) or nil
	local more = not held and self:MoreKind(view, btn) or nil
	local arm = not held and self:OnBlizzardButton(view, btn)
	local key = tostring(name) .. ":" .. tostring(more) .. ":" .. tostring(held) .. ":" .. tostring(arm)
	if key == self.useKey then return end
	self.useKey = key
	-- (2.6.1-beta3) A on the Blizzard's Bags button: the game's own bag command while BagSmith stands ready
	local H = ns.Hooks
	if arm and H and H.Arm and H:Arm() then
		pcall(SetOverrideBinding, self.bindOwner, true, C.KEY_SELECT, C.BAG_COMMAND)
		self.armedKey = true
	else
		self:LetGoBlizzard()
	end
	if held then pcall(SetOverrideBindingClick, self.bindOwner, true, C.KEY_USE, C.PUT_DOWN_BUTTON)
	elseif name then pcall(SetOverrideBindingClick, self.bindOwner, true, C.KEY_USE, name, "RightButton")
	else pcall(SetOverrideBinding, self.bindOwner, true, C.KEY_USE, nil) end
	if more then pcall(SetOverrideBindingClick, self.bindOwner, true, C.KEY_MORE, C.MORE_BUTTON)
	else pcall(SetOverrideBinding, self.bindOwner, true, C.KEY_MORE, nil) end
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
	self:ScrollIntoView(view, target, "top")   -- (2.5.0-beta29) the section's name at the top, its items under it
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
-- Share in Chat; 2.5.0-beta4: Split Stack, Disenchant, Feed Pet and Destroy too), opened beside the chosen item and
-- handed to the game as a pop-up: the controller moves through its entries, A picks one, B closes it, and either way the
-- selection goes back to the item. The rows with nothing to do (titles, greyed entries) are passed over.
function C:MoreActions()
	local view = self.boundView
	if not (view and self.enabled) or self:Locked() then return end
	local SN = nav()
	local btn = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	local kind = self:MoreKind(view, btn)
	local S = ns.Sections
	-- (2.5.0-beta4) placed and handed over in ns.ShowMenu, as every BagSmith menu is now (MenuShown); (2.5.0-beta5) a
	-- section header's own menu (as its right-click), a tab's (as its right-click)
	if kind == "item" then
		if not (S and S.ItemMenu) then return end
		return S:ItemMenu(btn.rec, btn, { controller = true })
	elseif kind == "section" then
		if S and S.SectionMenu then S:SectionMenu(btn.laneId, btn) end
		return ns.menuFrame and ns.menuFrame:IsShown() and ns.menuFrame or nil
	elseif kind == "tab" then
		if view.TabMenu then view:TabMenu(btn) end
		return ns.menuFrame and ns.menuFrame:IsShown() and ns.menuFrame or nil
	elseif kind == "window" then
		return self:WindowMenu(view, btn)   -- (2.5.0-beta12)
	elseif kind == "bagslot" then
		return self:BagSlotMenu(view, btn)   -- (2.5.0-beta15)
	elseif kind == "currency" then
		return self:CurrencyMenu(view, btn.bsDrawerWord and btn:GetParent() or btn)   -- (2.5.0-beta24; its buttons, beta25)
	end
end
-- (2.5.0-beta24, Shweep on beta23: "can't seem to select pins in curreny panel to toggle them on or off") A Currency
-- Drawer row is the stop, as List view's rows are (since 2.5.0-beta4): Select pins or unpins it, and More Actions does
-- what its small buttons do (Pin or Unpin, Move Up, Move Down, Stop Tracking); those are passed over with a controller.
-- In Global Inventory, Select on a currency more than one character has shows or hides their rows, as a click does.
C.CUR_PIN, C.CUR_UNPIN, C.CUR_UP, C.CUR_DOWN, C.CUR_UNTRACK = L["Pin to Footer"], L["Unpin"], L["Move Up"], L["Move Down"], L["Stop Tracking"]
C.CUR_PIN_WORD = L["Pin"]
-- (2.5.0-beta25, Shweep on beta24: "in currency panl, can't travel from pin to up, down, or delete", "not obvious when
-- you see UI elements to move to and can't") The row stays the pin's stop (Select pins or unpins); Right goes along it
-- to its own buttons, Move Up and Move Down (a pinned one) or Stop Tracking (an item you track), each a stop that Select
-- presses (OnSmartNavClick: the game's press is a mouse down and up, and these act on a click), Left back. Up and Down
-- from one go to the same button on the row above or below, else that row (C:DrawerRowLinks).
C.DRAWER_BTNS = { { "up", C.CUR_UP }, { "down", C.CUR_DOWN }, { "remove", C.CUR_UNTRACK } }
function C:DrawerRowMade(r)
	if not r then return end
	r.bsDrawerRow = true
	r.OnSmartNavClick = function(row) return C:DrawerSelect(row) end
	for _, kw in ipairs(C.DRAWER_BTNS) do
		local b = r[kw[1]]
		if b then
			b.bsDrawerWord, b.bsDrawerKind = kw[2], kw[1]
			b.OnSmartNavClick = function(btn) return C:DrawerButton(btn) end
		end
	end
	self:PassDrawerRow(r)
end
-- the row's pin, passed over by the game's navigation (once): the row is its stop
function C:PassDrawerRow(r)
	if type(SmartNavigation_MarkFrameIgnored) ~= "function" or self:Locked() then return end
	for _, k in ipairs({ "star" }) do
		local b = r[k]
		if b and not C.innerPassed[b] then C.innerPassed[b] = true; pcall(SmartNavigation_MarkFrameIgnored, b) end
	end
end
-- the row showing key now (the drawer redrew, its rows reused), chosen; which: one of its buttons, where it shows
function C:DrawerRetarget(key, which)
	local D = ns.Drawer and ns.Drawer.frame
	local view = ns.Window and ns.Window.main
	if not (D and view and key) then return end
	for _, r in ipairs(D.rows or {}) do
		if r:IsShown() and r.key == key and not r.kid then
			local b = which and r[which]
			self:Target(view, (b and b:IsShown()) and b or r)
			return
		end
	end
end
-- the drawer's shown rows, top to bottom (not a character's row under a currency)
function C:DrawerRows()
	local D = ns.Drawer and ns.Drawer.frame
	local out = {}
	for _, r in ipairs((D and D.rows) or {}) do if r:IsShown() and r.key and not r.kid then out[#out + 1] = r end end
	table.sort(out, function(a, b) local _, ab = rectOf(a); local _, bb = rectOf(b); return (ab or 0) > (bb or 0) end)
	return out
end
-- Select on a row's own button: what a click does; the choice stays on that button where the currency went (Move Up,
-- Move Down), or goes to the row now in its place (Stop Tracking: the one after it, else the one before)
function C:DrawerButton(b)
	local r = b and b:GetParent()
	if not (r and r.bsDrawerRow and b:IsShown()) then return true end
	local kind, key = b.bsDrawerKind, r.key
	local rows, at = self:DrawerRows(), nil
	for i, x in ipairs(rows) do if x == r then at = i end end
	local click = b:GetScript("OnClick")
	if click then click(b, "LeftButton") end
	if kind == "remove" then
		local after = self:DrawerRows()
		local next = at and (after[at] or after[at - 1])
		local view = ns.Window and ns.Window.main
		if next and view then self:Target(view, next) end
	else
		self:DrawerRetarget(key, kind)
	end
	return true
end
-- (2.5.0-beta25) along a currency's row: the row, then its own buttons; Up and Down from a button to the same one on the
-- row above or below, else that row
function C:DrawerRowLinks(want)
	local rows = self:DrawerRows()
	local function btnsOf(r)
		local out = {}
		for _, kw in ipairs(C.DRAWER_BTNS) do local b = r[kw[1]]; if b and b:IsShown() then out[#out + 1] = b end end
		return out
	end
	for i, r in ipairs(rows) do
		local btns = btnsOf(r)
		if #btns > 0 then
			want[r] = want[r] or {}
			want[r].RIGHT = btns[1]
			for j, b in ipairs(btns) do
				local n = want[b] or {}
				want[b] = n
				n.LEFT = btns[j - 1] or r
				if btns[j + 1] then n.RIGHT = btns[j + 1] end
				local above, below = rows[i - 1], rows[i + 1]
				if above then local o = above[b.bsDrawerKind]; n.UP = (o and o:IsShown()) and o or above end
				if below then local o = below[b.bsDrawerKind]; n.DOWN = (o and o:IsShown()) and o or below end
			end
		end
	end
end
function C:DrawerSelect(r)
	if not r or r.kid then return true end
	if r.kids then
		local up = r:GetScript("OnMouseUp")
		if up then up(r, "LeftButton") end
		return true
	end
	local Cur = ns.Currency
	if r.key and r.star and r.star:IsShown() and Cur and Cur.ToggleFavorite then
		local key = r.key
		Cur:ToggleFavorite(key)
		if ns.Drawer and ns.Drawer.Refresh then ns.Drawer:Refresh() end
		self:DrawerRetarget(key)
	end
	return true
end
function C:CurrencyMenu(view, r)
	local Cur = ns.Currency
	if not (Cur and ns.ShowMenu and r and r.key) then return nil end
	local key, id = r.key, r.id
	local name = r.nameText or (r.name and r.name.GetText and r.name:GetText()) or L["Currency"]
	name = tostring(name):gsub("|T.-|t%s*", "")
	local items = { { text = name, title = true } }
	local function redraw() if ns.Drawer and ns.Drawer.Refresh then ns.Drawer:Refresh() end; C:DrawerRetarget(key) end
	if r.star and r.star:IsShown() then
		local pinned = Cur.IsFavorite and Cur:IsFavorite(key)
		items[#items + 1] = { text = pinned and C.CUR_UNPIN or C.CUR_PIN, onClick = function() Cur:ToggleFavorite(key); redraw() end }
	end
	if r.up and r.up:IsShown() and Cur.MoveFavorite then
		items[#items + 1] = { text = C.CUR_UP, onClick = function() Cur:MoveFavorite(key, -1); redraw() end }
		items[#items + 1] = { text = C.CUR_DOWN, onClick = function() Cur:MoveFavorite(key, 1); redraw() end }
	end
	if r.remove and r.remove:IsShown() and id and ns.Marks and ns.Marks.Untrack then
		items[#items + 1] = { text = C.CUR_UNTRACK, onClick = function() ns.Marks:Untrack(id); if ns.Drawer and ns.Drawer.Refresh then ns.Drawer:Refresh() end end }
	end
	if #items == 1 then return nil end
	ns.ShowMenu(items, r)
	return ns.menuFrame and ns.menuFrame:IsShown() and ns.menuFrame or nil
end
-- (2.5.0-beta15, Shweep: "anything else we may have missed?") A bag slot's menu: Take Out (only a drag did it), and its
-- bag's own window. Taken out, the bag is held as any item is: A on a free slot puts it there, X in the first free
-- one, B back.
C.BAG_TAKE_OUT = L["Take Out"]
C.BAG_TAKE_OUT_FULL = L["It has things in it: holding it, you can put it in another bag slot, but it has to be empty to go in your bags."]
C.BAG_OPEN_WINDOW, C.BAG_CLOSE_WINDOW = L["Open Its Window"], L["Close Its Window"]
function C:BagSlotMenu(view, btn)
	if not (btn and ns.ShowMenu) then return nil end
	local inv = btn.inv or btn.invID
	local id = inv and GetInventoryItemID and GetInventoryItemID("player", inv) or nil
	local bag = btn.bag
	local name = id and ((C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(id)) or (GetItemInfo and GetItemInfo(id))) or nil
	local items = { { text = name or (bag == 0 and (BACKPACK_TOOLTIP or L["Backpack"])) or L["Bag Slot"], title = true } }
	if id and bag ~= 0 then
		local size = bag and C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag) or 0
		local okF, free = pcall(function() return C_Container.GetContainerNumFreeSlots(bag) end)
		local full = size > 0 and okF and tonumber(free) and tonumber(free) < size
		items[#items + 1] = { text = C.BAG_TAKE_OUT, tip = full and C.BAG_TAKE_OUT_FULL or nil,
			onClick = function() if not InCombatLockdown() and PickupBagFromSlot then PickupBagFromSlot(inv) end end }
	end
	local BB = ns.BagBar
	if not view.isBank and BB and BB.ToggleWindow and bag and ns.bagInfo and ns.bagInfo[bag] and (ns.bagInfo[bag].size or 0) > 0 then
		local v = (ns.IsReagentBag and ns:IsReagentBag(bag)) and nil or rawget(ns.Window.bagViews, bag)
		items[#items + 1] = { text = (v and v:IsShown()) and C.BAG_CLOSE_WINDOW or C.BAG_OPEN_WINDOW, onClick = function() BB:ToggleWindow(bag) end }
	end
	if #items == 1 then return nil end
	ns.ShowMenu(items, btn)
	return ns.menuFrame and ns.menuFrame:IsShown() and ns.menuFrame or nil
end
-- (2.5.0-beta15) Where a menu for the bag in bag, slot opens with the controller: beside its button in the window the
-- controller is in (nil without a controller in BagSmith: the menu opens at the pointer, as with the mouse).
function C:MenuAnchorFor(bag, slot)
	if not (self:InBagSmith() and bag and slot) then return nil end
	local view = self.boundView or (ns.Window and ns.Window.main)
	local function at(b)
		local r = b and b.rec
		if not r then return false end
		if r.bag == bag and r.slot == slot then return true end
		for _, m in ipairs(r.members or {}) do if m.bag == bag and m.slot == slot then return true end end
		return false
	end
	local cur = self:CurrentButton()
	if at(cur) then return cur end
	for _, e in ipairs(view and self:Elements(view) or {}) do if at(e.b) then return e.b end end
	return nil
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
-- A row the controller stops on: one with something to do (the whole menu's scroll arrows too, on a screen too short
-- for it; the section list's own arrows are for the mouse: with a controller that list scrolls as you move).
local function liveRow(r) return r:IsShown() and (r.fn ~= nil or (r.arrowDir ~= nil and r.arrowWhole == true)) and true or false end
C.LiveRow = liveRow
function C:MarkMenuRows(m)
	local mark, clear = SmartNavigation_MarkFrameIgnored, SmartNavigation_ClearIgnoreStatus
	if type(mark) ~= "function" or type(clear) ~= "function" then return end
	for _, r in ipairs(m.rows or {}) do
		if liveRow(r) then pcall(clear, r) else pcall(mark, r) end
	end
end

------------------------------------------------------------------------
-- BagSmith's pop-ups with a controller (2.5.0-beta3 the item menu; 2.5.0-beta4 every menu, the yes/no question and
-- the Filters panel: Shweep, "when you open alt dropdown it doesn't keep focus there to select things, it wants to
-- select items under it - check for similar elsewhere")
------------------------------------------------------------------------
-- (2.5.0-beta5) The game scrolling a window's list with the right stick now (Frames/Scroll.lua takes the move as the
-- player's own, as a wheel turn). Read from the game's navigation, guarded.
function C:StickScrolling(view)
	local SN = nav()
	if not (self.enabled and SN and view and view.scroll) then return false end
	local ok, yes = pcall(function()
		return SN.rightStickScrolling and (SN.scrollSpeed or 0) ~= 0 and SN.activeInfo and SN.activeInfo.currentScrollFrame == view.scroll
	end)
	return (ok and yes) and true or false
end
-- (2.5.0-beta4) A window with the controller's focus counts as pointed at (Brighten on Mouseover: Frames/Window.lua).
function C:HasFocus(frame)
	return (self.enabled and self.boundView ~= nil and self.boundView.frame == frame) and true or false
end
-- Whether the controller is in BagSmith now: one of its windows, or one of its pop-ups, has the focus.
C.popups = {}    -- pop-up -> true: handed to the game now
C.pending = {}   -- pop-up -> true: closed while the game's lock was on, to be told once the fight is over
function C:InBagSmith() return (self.enabled and (self.boundView ~= nil or self.popupFocus ~= nil)) and true or false end
-- Handed to the game as a pop-up: it takes the controller, B closes it, and when it closes the game gives the
-- controller back to the window it came from. first: the control the controller starts on.
function C:PopupOpened(f, first)
	f.ctlOpen = true
	self.popups[f] = true
	f.SmartNavigationCloseHandler = function()
		if f.ctlBack then return f.ctlBack() end   -- (2.5.0-beta10) the keyboard's own B
		f:Hide(); return true
	end
	f.StartFocus = function()
		C.popupFocus = f
		-- the menu again (the triggers brought the controller back): A on the entry chosen, as before
		if f == C.menu then
			local SN = nav()
			C:MenuChosen(f, SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil)
		end
		C:ShowStrip(f)   -- (2.5.0-beta10) its own button strip, while it has the controller
		local face = f.ctlWindow and C:WindowFace(f)
		if face then C:ShowGlow(face, true) end   -- (2.5.0-beta19) lit, as the bags are
		if f.ctlShoulder then C:CatcherRefresh() end   -- (2.5.0-beta14) a window that takes the shoulders
	end
	f.EndFocus = function()
		if C.popupFocus == f then C.popupFocus = nil end
		-- the controller gone to another window with the menu still open: A is the game's own there
		if f == C.menu then C:UnbindMenuAction() end
		C:HideStrip(f)
		if f.ctlFace then C:ShowGlow(f.ctlFace, false) end   -- (2.5.0-beta19)
		if f.ctlShoulder then C:CatcherRefresh() end
		if f.ctlLostFocus then f.ctlLostFocus(f) end   -- (2.7.0-beta4) one that can't stay without the gamepad
	end
	if not f.ctlHooked then
		f.ctlHooked = true
		f:HookScript("OnHide", function(fr) C:PopupClosed(fr) end)
	end
	-- (2.5.0-beta10) its strip made now, before the game has the pop-up (never made inside one it has open); its boxes
	-- for typing are stops (A opens the keyboard)
	self:PopupStrip(f)
	if f ~= self.kb then self:PassTyping(f) end
	-- (2.5.0-beta14) its stops linked by the line rule (a menu has its own; the keyboard links its keys itself), and a
	-- choice in a scroll area kept in view
	if f == self.kb then
		self:KeyLinks(f)
		C_Timer.After(0, function() if f.ctlOpen then C:KeyLinks(f) end end)   -- (once it's laid out)
	elseif f.ctlNoStops then
		-- (2.7.0-beta4) nothing in it to stop on (Bind to Action Bar's chooser): nothing to link or to follow
	elseif f ~= self.menu and not f.ctlMenu then
		f.SmartNavigationOnSelect = function(_, btn) C:WindowChosen(f, btn) end
		self:LinkLines(f)
		C_Timer.After(0, function() if f.ctlOpen then C:LinkLines(f) end end)   -- (once it's laid out)
		if not f.ctlWindow then self:FollowWindow(f) end
	end
	local M = fcm()
	if M and type(M.HandlePopupShown) == "function" then pcall(M.HandlePopupShown, M, f)
	elseif M and type(M.FrameShown) == "function" then pcall(M.FrameShown, M, f, true) end
	if first then self:TargetIn(f, first) end
end
function C:PopupClosed(f)
	if not f.ctlOpen then return end
	f.ctlOpen = nil
	self.popups[f] = nil
	self:HideStrip(f)   -- (2.5.0-beta10)
	if f.ctlFace then self:ShowGlow(f.ctlFace, false) end   -- (2.5.0-beta19)
	if self.popupFocus == f then self.popupFocus = nil end
	if f.ctlShoulder then self:CatcherRefresh() end   -- (2.5.0-beta14)
	if f == self.menu then self:UnbindMenuAction() end
	if self:Locked() then self.pending[f] = true; return end
	self:ForgetPopup(f)
end
-- The game told the pop-up is gone (it gives the controller back to the window it came from), and forgets its place.
function C:ForgetPopup(f)
	local M = fcm()
	if M and type(M.HandlePopupHide) == "function" then pcall(M.HandlePopupHide, M, f)
	elseif M and type(M.FrameHidden) == "function" then pcall(M.FrameHidden, M, f) end
	local SN = nav()
	if SN and type(SN.HandlePanelClose) == "function" then pcall(SN.HandlePanelClose, SN, f) end
end
-- A pop-up of BagSmith's other than a menu (the yes/no question, Filters): handed over whenever it shows while the
-- controller is in BagSmith. first: the control to start on, or a function that finds it. (2.5.0-beta10) kind: its own
-- button strip ("ask": Select and Cancel; "basic": Select and Back), nil for none.
function C:WatchPopup(f, first, kind)
	if f.ctlWatched then return end
	f.ctlWatched = true
	f.ctlStripKind = f.ctlStripKind or kind
	f:HookScript("OnShow", function(fr) C:PopupShown(fr, first) end)
end
function C:PopupShown(f, first)
	if f.ctlOpen or not self:InBagSmith() or self:Locked() then return end
	if type(first) == "function" then first = first(f) end
	self:PopupOpened(f, first)
end

-- (2.5.0-beta5) BagSmith's other windows (Settings with Quick Setup, the Disenchant Helper and its lists, the Loot
-- Helper, What's New, Sections on a Tab, Moved Items, the icon picker), handed to the controller whenever controller
-- mode is on, however they open: the game's own navigation inside each (Baganator's way with its settings), B closes it,
-- boxes that need typing are passed over (typing comes later). While one has the controller, its buttons are found
-- again every half second (its rows change as you use it: a page, a step, a list).
C.WINDOW_REFRESH = 0.5
-- (2.5.0-beta19, Shweep on the Loot Helper: "make sure moving between things is intuitive for all them") Each of these
-- windows is shown as the bags are: the glow while it has the controller (C:WindowFace, the bags' own pieces), its own
-- strip under it (Select, Switch Window on the triggers when there's another window, and what Back does there: Close,
-- or its own word, f.ctlBackWord), and the game's LT / RT pictures on it while it's the window a trigger would go to (the
-- game's FrameControlsManager steps through every window shown, pop-ups too, left to right). A window that opened in a
-- fight, or before the Controller UI was on, is handed over once it can be (C:HandOverWindows). f.ctlFirst: where the
-- controller starts in it (a button, or a function that finds one), else wherever the game starts.
C.windows = setmetatable({}, { __mode = "k" })
C.FOLD_WORD = L["Fold"]   -- Settings: Back folds the card you're in
function C:WatchWindow(f)
	if f.ctlWatched then return end
	f.ctlWatched, f.ctlWindow = true, true
	-- f.ctlPlain: no glow, hints or strip (the key capture, which covers the screen)
	if f.ctlStripKind == nil and not f.ctlPlain then f.ctlStripKind = "window" end
	self.windows[f] = true
	f:HookScript("OnShow", function(fr) C:WindowShown(fr) end)
end
-- The bags' focus pieces for a window of BagSmith's: its glow (makeGlow) and the game's jump hints (makeHints)
function C:WindowFace(f)
	if f.ctlPlain then return nil end
	local face = f.ctlFace
	if face then return face end
	face = { frame = f, isWindow = true, ctlSetup = true }
	f.ctlFace = face
	makeGlow(face)
	makeHints(face)
	return face
end
function C:WindowFirst(f)
	local first = f.ctlFirst
	if type(first) == "function" then local ok, b = pcall(first, f); first = ok and b or nil end
	if first and first.IsShown and first:IsShown() then return first end
	return nil
end
function C:WindowShown(f)
	if f.ctlOpen or not self.enabled or self:Locked() then return end
	self:WindowFace(f)   -- (2.5.0-beta19) before the game has it: its hints are asked for at once
	self:PassTyping(f)
	self:PopupOpened(f, self:WindowFirst(f))
	self:WindowScroll(f)   -- (2.5.0-beta15)
	self:FollowWindow(f)
	-- (2.5.0-beta19) its first stop once it's laid out (a window that fills itself as it opens: the Loot Helper's rows)
	if f.ctlFirst then
		C_Timer.After(0, function()
			if f.ctlOpen and self.popupFocus == f and not self:Locked() then
				local b = self:WindowFirst(f)
				if b then self:TargetIn(f, b) end
			end
		end)
	end
end
-- (2.5.0-beta25) A window of BagSmith's that should have the controller now, though the game gave it to one of its own
-- (the Loot Helper, opening a moment after the loot window): handed over again the game's own secure way (as a pop-up
-- hidden and shown, so Back returns to the game's window), on its first stop. Only while the controller is on the UI.
function C:TakeFocus(f)
	if not (self.enabled and f and f.IsShown and f:IsShown() and f.ctlOpen) or self:Locked() then return end
	local M = fcm()
	if not (M and M.isUIFocused) or M.focusedFrame == f then return end
	if type(M.HandlePopupHide) ~= "function" or type(M.HandlePopupShown) ~= "function" then return end
	pcall(M.HandlePopupHide, M, f)
	pcall(M.HandlePopupShown, M, f)
	self.popupFocus = f
	local b = self:WindowFirst(f)
	if b then self:TargetIn(f, b) end
end
-- (2.5.0-beta29, Shweep on beta28: "after a disenchant you lose focus of the DE helper") The loot window a disenchant opens
-- takes the gamepad, and when it closes the game hands it back to the player, not to the window it came from (it is
-- marked to return to player control: the game's FrameHidden, then SetUIFocusState(false)). A window that had the gamepad
-- when that began (C:WindowHasGamepad) gets it back the same secure way as C:TakeFocus, even with the game no longer
-- focused on its windows: the player was in it, the game took it away. Only then: with the game still on its windows
-- (the player went to another one meanwhile), nothing is taken.
function C:WindowHasGamepad(f)
	local M = fcm()
	return (self.enabled and f ~= nil and M ~= nil and M.isUIFocused and M.focusedFrame == f) and true or false
end
-- (2.5.0-beta30, Shweep on beta29: "we are now retaining focus after each Disenchant but not staying on the Disenchant
-- button if it is still available for next item") prefer(f): the stop to land on (the Disenchant Helper's own,
-- DE:GamepadStop), else the window's first stop as before.
function C:ReturnFocus(f, prefer)
	if not (self.enabled and f and f.IsShown and f:IsShown() and f.ctlOpen) or self:Locked() then return end
	local M = fcm()
	-- only when the game left its windows (the player has the gamepad): a window the player moved to since keeps it
	if not M or M.isUIFocused then return end
	if type(M.HandlePopupHide) ~= "function" or type(M.HandlePopupShown) ~= "function" then return end
	pcall(M.HandlePopupHide, M, f)
	pcall(M.HandlePopupShown, M, f)
	self.popupFocus = f
	local b = type(prefer) == "function" and prefer(f) or nil
	if not (b and b.IsShown and b:IsShown()) then b = self:WindowFirst(f) end
	if b then self:TargetIn(f, b) end
end
-- (2.5.0-beta19) Windows still showing that the controller doesn't have yet (opened in a fight, or before the Controller
-- UI came on): handed over now, after the bags, so the last one opened has the controller.
function C:HandOverWindows()
	if not self.enabled or self:Locked() then return end
	for f in pairs(self.windows) do
		if f:IsShown() and not f.ctlOpen then self:WindowShown(f) end
	end
end
-- (2.5.0-beta19) The look switched while a window has the controller: its glow follows (after the window's own repaint)
ns:OnSignal("SETTINGS_CHANGED", function(key)
	if not (key == nil or key == "skin") then return end
	C_Timer.After(0, function()
		for f in pairs(C.windows) do
			local face = f.ctlFace
			if face and face.ctlFocused then C:LookChanged(face) end
		end
	end)
end)
-- (2.5.0-beta15, Shweep: "anything else we may have missed?") The right stick scrolled the bags only: the game scrolls
-- the scroll frame it's told a window has (SetScrollFrameForFrame), and BagSmith told it the bags' alone. A window's is
-- its largest one shown (Settings' page, What's New's card, a Helper's list), told again when that changes (the
-- Disenchant Helper's list and its results). Text with nothing to stop on in it can be read to its end now.
function C:MainScrollOf(f)
	local best, area
	local function walk(x, depth)
		if depth > 12 or not x.GetChildren then return end
		for _, c in ipairs({ x:GetChildren() }) do
			if c.IsShown and c:IsShown() then
				if c.GetObjectType and c:GetObjectType() == "ScrollFrame" then
					local l, _, w, h = rectOf(c)
					if l and (not area or w * h > area) then best, area = c, w * h end
				end
				walk(c, depth + 1)
			end
		end
	end
	walk(f, 0)
	return best
end
function C:WindowScroll(f)
	local SN = nav()
	if not (f and f.ctlOpen and SN and type(SN.SetScrollFrameForFrame) == "function") or self:Locked() then return end
	local sf = self:MainScrollOf(f)
	if sf ~= f.ctlScrollFor then
		f.ctlScrollFor = sf
		pcall(SN.SetScrollFrameForFrame, SN, f, sf)
	end
end
-- Boxes for typing, anywhere in the window: (2.5.0-beta10) stops, A opens BagSmith's keyboard on them; a box only to
-- copy from (a link, a profile's code) is still passed over (each once).
C.typingPassed = setmetatable({}, { __mode = "k" })
function C:TypingBox(c)
	if not c then return end
	if c.bsNoTyping then
		if not C.typingPassed[c] and type(SmartNavigation_MarkFrameIgnored) == "function" then C.typingPassed[c] = true; pcall(SmartNavigation_MarkFrameIgnored, c) end
		return
	end
	-- what the game's navigation does on A, where a button has it (BagSmith's own box: never a field on the game's frames)
	if c.OnSmartNavClick == nil then c.OnSmartNavClick = function(b) return C:TypeIn(b) end end
	-- a search box's own little x: the keyboard deletes instead (the game's own search box passes it over too)
	local x = c.clearButton
	if x and not C.typingPassed[x] and type(SmartNavigation_MarkFrameIgnored) == "function" then C.typingPassed[x] = true; pcall(SmartNavigation_MarkFrameIgnored, x) end
end
function C:PassTyping(f, depth)
	depth = depth or 0
	if depth > 12 or not f.GetChildren then return end
	for _, c in ipairs({ f:GetChildren() }) do
		if c.bsNoNav then
			-- (2.5.0-beta14) a frame the game's navigation would stop on (a mouse script) where A does nothing: a resize
			-- grip, a box's frame, a scroll bar's track
			if not C.typingPassed[c] and type(SmartNavigation_MarkFrameIgnored) == "function" then C.typingPassed[c] = true; pcall(SmartNavigation_MarkFrameIgnored, c) end
		elseif c.GetObjectType and c:GetObjectType() == "EditBox" then
			self:TypingBox(c)
		elseif c.bsArt then
			self:PassArt(c)   -- (2.5.0-beta6) a Classic look's art laid over a control (Settings' Font list)
		else
			self:PassTyping(c, depth + 1)
		end
	end
end
function C:FollowWindow(f)
	local token = (f.ctlFollow or 0) + 1
	f.ctlFollow = token
	local function step()
		if f.ctlFollow ~= token or not (f.ctlOpen and f:IsShown() and self.enabled) then return end
		if self.popupFocus == f and not self:Locked() then
			self:PassTyping(f)
			self:LinkLines(f)   -- (2.5.0-beta14)
			if f.ctlWindow then self:WindowScroll(f) end   -- (2.5.0-beta15)
			local SN = nav()
			if SN and type(SN.RefreshButtonGroups) == "function" then pcall(SN.RefreshButtonGroups, SN, f) end
		end
		C_Timer.After(C.WINDOW_REFRESH, step)
	end
	C_Timer.After(C.WINDOW_REFRESH, step)
end

-- Every BagSmith menu (ns.ShowMenu calls this each time it draws one): handed over when it opens while the controller is
-- in BagSmith (the Alt+click item menu, the Sections menu, the bag bar's sorting, More Tabs, Y's More Actions...), or
-- found again when it's drawn again while handed over.
function C:MenuShown(m, anchor, keepPlace)
	if m.ctlOpen then return self:MenuDrawn(m) end
	if not self:InBagSmith() or self:Locked() then return end
	if anchor and not keepPlace and type(anchor) == "table" and anchor.GetCenter then self:PlaceMenu(m, anchor) end
	self:MenuOpened(m)
end
function C:MenuOpened(m)
	self.menu = m
	m.ctlStripKind = "menu"   -- (2.5.0-beta10) Select, Amount on Split Stack's row, Back
	m.ctlInList, m.ctlStripUnder = nil, nil   -- (2.5.0-beta17)
	self:MarkMenuRows(m)
	self:LinkListOpeners(m)
	-- the choice inside the menu: A on an entry the game must do itself (Disenchant, Feed Pet) clicks BagSmith's secure button
	m.SmartNavigationOnSelect = function(_, btn) C:MenuChosen(m, btn) end
	local first
	for _, r in ipairs(m.rows or {}) do if r:IsShown() and r.fn then first = r; break end end
	self:PopupOpened(m, first)
	self:LinkMenuList(m)
end
-- Drawn again while open (scrolled): the rows found again; a choice on a row with nothing to do now moves to the nearest
-- entry.
function C:MenuDrawn(m)
	if not (m.ctlOpen and self.enabled) or self:Locked() then return end
	self:MarkMenuRows(m)
	self:LinkListOpeners(m)   -- (2.5.0-beta17)
	local SN = nav()
	if SN and type(SN.RefreshButtonGroups) == "function" then pcall(SN.RefreshButtonGroups, SN, m) end
	self:LinkMenuList(m)
	if m.ctlStripShown then self:ShowStrip(m) end   -- (2.5.0-beta10) placed again: the menu may have changed size
	local cur = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	local rows = m.rows or {}
	local at
	for i, r in ipairs(rows) do if r == cur then at = i end end
	if not at then return end
	if liveRow(rows[at]) then self:MenuChosen(m, rows[at]); return end
	for d = 1, #rows do
		for _, i in ipairs({ at + d, at - d }) do
			if rows[i] and liveRow(rows[i]) then self:TargetIn(m, rows[i]); self:MenuChosen(m, rows[i]); return end
		end
	end
end
-- (2.5.0-beta4, Shweep on beta3: "how do you use scroll arrows in dropdowns?") The section list scrolls as you move past
-- its ends: up from its first row shown or down from its last, the list moves by one and the choice stays on that row
-- (the game's links may name a function that answers where to go, true for "stay"). At the list's ends, the move goes on
-- as usual. The arrows stay for the mouse.
function C:LinkMenuList(m)
	if type(SmartNavigation_AddJumpNavigationOverride) ~= "function" then return end
	local first, last
	for _, r in ipairs(m.rows or {}) do
		if r:IsShown() and r.listRow then first = first or r; last = r end
	end
	for r in pairs(m.ctlListEdges or {}) do
		if r ~= first then self:SetLink(r, "UP", nil) end
		if r ~= last then self:SetLink(r, "DOWN", nil) end
	end
	m.ctlListEdges = {}
	if not (first and m.listMax) then return end
	local function redraw() if m.Redraw then m:Redraw() else ns.ShowMenu(m.items, nil, true) end end   -- (2.5.0-beta17: a list beside a menu too)
	self:SetLink(first, "UP", function()
		if (m.listOffset or 0) <= 0 then return nil end
		m.listOffset = m.listOffset - 1
		redraw()
		return true
	end)
	self:SetLink(last, "DOWN", function()
		if (m.listOffset or 0) >= (m.listMax or 0) then return nil end
		m.listOffset = (m.listOffset or 0) + 1
		redraw()
		return true
	end)
	m.ctlListEdges[first], m.ctlListEdges[last] = true, true
end
-- (2.5.0-beta17, a tester on beta15: "i need to press down a lot in this to get to share or disenchant opt") A row's own
-- list beside the menu (Move to Section's sections, Frames/SectionsUI.lua: ns.MenuOpenSub): a child of the menu, so for
-- the game it's the same pop-up. On the row, A or the way the list opens (Right; Left when it opens on the left) steps
-- into it, on the row marked (the item's section), else its first; in it, the other way or B (ns.MenuBack) goes back to
-- the row and the list closes. Up from its first row and down from its last stay (or scroll it, as the menu's own list).
-- Plain links but for those that open or close it (decided when pressed, as the list's scrolling).
function C:ListEntry(sub)
	if not (sub and sub:IsShown()) then return nil end
	local first
	for _, r in ipairs(sub.rows or {}) do
		if liveRow(r) then
			first = first or r
			if r.radio and r.ringed then return r end
		end
	end
	return first
end
function C:LinkListOpeners(m)
	for _, r in ipairs(m.rows or {}) do
		if r.subItems and r:IsShown() then
			r.ctlOpener = true
			for _, d in ipairs({ "RIGHT", "LEFT" }) do
				self:SetLink(r, d, function()
					local sub = ns.MenuOpenSub(m, r, false)
					if not sub then return true end
					if (d == "RIGHT") ~= (sub.side ~= "left") then ns.MenuCloseSub(m); return true end
					local entry = C:ListEntry(sub)
					return entry or true
				end)
			end
		elseif r.ctlOpener then
			r.ctlOpener = nil
			self:SetLink(r, "RIGHT", nil)
			self:SetLink(r, "LEFT", nil)
		end
	end
end
function C:MenuListShown(m, sub, row, enter)
	if not (m and m.ctlOpen and sub and self.enabled) or self:Locked() then return end
	self:MarkMenuRows(sub)
	local back = sub.side == "left" and "RIGHT" or "LEFT"
	local out = back == "LEFT" and "RIGHT" or "LEFT"
	local first, last
	for _, r in ipairs(sub.rows or {}) do
		for _, d in ipairs(DIRS) do self:SetLink(r, d, nil) end
		if liveRow(r) then
			first = first or r; last = r
			self:SetLink(r, back, function()
				local o = m.subOpener
				ns.MenuCloseSub(m)
				return o or true
			end)
			self:SetLink(r, out, C.STAY)
		end
	end
	sub.ctlListEdges = nil
	if first then self:SetLink(first, "UP", C.STAY) end
	if last then self:SetLink(last, "DOWN", C.STAY) end
	self:LinkMenuList(sub)   -- (a list too long for the screen scrolls as you move past its ends)
	local SN = nav()
	if SN and type(SN.RefreshButtonGroups) == "function" then pcall(SN.RefreshButtonGroups, SN, m) end
	if enter then
		local entry = self:ListEntry(sub)
		if entry then self:TargetIn(m, entry); self:MenuChosen(m, entry) end
	end
end
-- A on an entry the game must do itself: bound to BagSmith's secure button with that entry's macro while it's chosen;
-- any other choice lets go (the game's own A again).
C.MENU_ACTION = "BagSmithControllerMenuAction"
function C:MenuActionButton()
	if self.menuAction ~= nil then return self.menuAction end
	self.menuAction = false
	local ok, b = pcall(CreateFrame, "Button", C.MENU_ACTION, UIParent, "SecureActionButtonTemplate")
	if not (ok and b) then return false end
	b:Hide()
	if b.RegisterForClicks then b:RegisterForClicks("AnyUp", "AnyDown") end
	b:SetAttribute("type", "macro")
	-- once the game has run the macro (on the press or the release, as its own action buttons are set), the menu closes
	b:HookScript("OnClick", function(_, _, down)
		local useDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false
		if (down and true or false) ~= (useDown and true or false) then return end
		C_Timer.After(0, function() if C.menu and C.menu:IsShown() then C.menu:Hide() end end)
	end)
	self.menuAction = b
	return b
end
function C:MenuChosen(m, btn)
	if not (m.ctlOpen and canBindKeys()) or self:Locked() then return end
	-- (2.5.0-beta17) in a row's list beside the menu: the strip goes under the list and says what A does there
	local inList = (btn and m.sub and m.sub:IsShown() and btn.GetParent and btn:GetParent() == m.sub) and true or false
	if inList ~= (m.ctlInList or false) then
		m.ctlInList = inList or nil
		m.ctlStripUnder = inList and m.sub or nil
		if m.ctlStripShown then self:ShowStrip(m) end
	end
	local macro = btn and btn.macro or nil
	-- (2.5.0-beta6) Split Stack's row: the shoulders change its amount while it's chosen
	local split = btn and btn.split or nil
	if macro == self.menuMacro and split == self.menuSplit then return end
	self:UnbindMenuAction()
	local b = macro and self:MenuActionButton()
	if (macro and b) or split then self.menuKeys = self.menuKeys or CreateFrame("Frame", "BagSmithControllerMenuKeys", UIParent) end
	if macro and b then
		b:SetAttribute("macrotext", macro)
		pcall(SetOverrideBindingClick, self.menuKeys, true, C.KEY_SELECT, C.MENU_ACTION)
		self.menuMacro = macro
	end
	if split then
		self:SplitButtons()
		pcall(SetOverrideBindingClick, self.menuKeys, true, C.KEY_PREV, C.SPLIT_LESS)
		pcall(SetOverrideBindingClick, self.menuKeys, true, C.KEY_NEXT, C.SPLIT_MORE)
		self.menuSplit, self.menuSplitRow = split, btn
	end
	self:CatcherRefresh()   -- (2.5.0-beta8) the shoulders through BagSmith's own catcher too
	self:RefreshStrip(m)   -- (2.5.0-beta10) Amount shows on Split Stack's row only
end
function C:UnbindMenuAction()
	self:StopSplitRepeat()
	if not (self.menuMacro or self.menuSplit) then return end
	self.menuMacro, self.menuSplit, self.menuSplitRow = nil, nil, nil
	if self.menuKeys and canBindKeys() and not self:Locked() then pcall(ClearOverrideBindings, self.menuKeys) end
	self:CatcherRefresh()   -- (2.5.0-beta8)
	if self.menu then self:RefreshStrip(self.menu) end   -- (2.5.0-beta10)
end
-- (2.5.0-beta6, a tester on beta5) Split Stack's amount, on its row: the shoulders step it while the row is chosen
-- (BagSmith's own bindings, as the shoulders' section jumps in the bags: never the D-pad, which is the game's own, and
-- never a function on the game's navigation), and holding one speeds up: 1 at a time, then 5, then 10.
C.SPLIT_LESS, C.SPLIT_MORE = "BagSmithControllerSplitLess", "BagSmithControllerSplitMore"
C.SPLIT_REPEAT_START, C.SPLIT_REPEAT_EVERY = 0.4, 0.1
C.SPLIT_STEP_5, C.SPLIT_STEP_10 = 1.2, 2.4   -- seconds held before the steps grow
function C:SplitButtons()
	if self.splitButtonsMade then return end
	self.splitButtonsMade = true
	for _, j in ipairs({ { C.SPLIT_LESS, -1 }, { C.SPLIT_MORE, 1 } }) do
		local b = CreateFrame("Button", j[1], UIParent)
		b:Hide()
		if b.RegisterForClicks then b:RegisterForClicks("AnyUp", "AnyDown") end
		local dir = j[2]
		b:SetScript("OnClick", function(_, _, down) C:SplitPress(dir, down) end)
	end
end
function C:SplitStep(dir, size)
	local split = self.menuSplit
	if not split then return false end
	local S = ns.Sections
	return (S and S.StepSplit and S.StepSplit(split, self.menuSplitRow, dir * (size or 1))) and true or false   -- (2.5.0-beta9, shared)
end
function C:SplitHeldSize(held)
	if held >= C.SPLIT_STEP_10 then return 10 elseif held >= C.SPLIT_STEP_5 then return 5 end
	return 1
end
-- down: the press (true) or the release (false); nil from a client that gives one click a press: one step
function C:SplitPress(dir, down)
	if down == false then self:StopSplitRepeat(); return end
	if not self.menuSplit then return end
	self:SplitStep(dir, 1)
	if down == nil then return end
	local now = GetTime and GetTime() or 0
	self.splitHold = { dir = dir, since = now, nextAt = now + C.SPLIT_REPEAT_START }
	self.splitTicker = self.splitTicker or CreateFrame("Frame")
	self.splitTicker:SetScript("OnUpdate", function() C:SplitTick() end)
end
function C:SplitTick()
	local h = self.splitHold
	if not (h and self.menuSplit) then self:StopSplitRepeat(); return end
	local now = GetTime and GetTime() or 0
	if now < h.nextAt then return end
	h.nextAt = now + C.SPLIT_REPEAT_EVERY
	self:SplitStep(h.dir, self:SplitHeldSize(now - h.since))
end
function C:StopSplitRepeat()
	self.splitHold = nil
	if self.splitTicker then self.splitTicker:SetScript("OnUpdate", nil) end
end
-- (2.5.0-beta8, a tester on beta7: on the item next to one just put back, LB/RB did nothing on Split Stack's row) The
-- shoulders through BagSmith's own input catcher (BagPad's way, ideas only), not only its key bindings: the game binds
-- LB/RB for its own button bars whenever they refresh (the chat tabs, the bags' bag jumps), and a later binding of a key
-- takes it from an earlier one. An invisible frame above everything has each shoulder press first and keeps it (it
-- doesn't go on to the game) only while BagSmith has a use for it: Split Stack's row chosen in a menu, or a BagSmith
-- window with the controller (the section jumps); every other press goes on as before. Shown only then, and never in a
-- fight (what goes on to the game can't be changed in one). The key bindings stay, for a client that gives frames no
-- controller presses; a press the catcher kept never reaches them.
C.CATCHER = "BagSmithControllerShoulders"
function C:Catcher()
	if self.catcher ~= nil then return self.catcher or nil end
	local f = CreateFrame("Frame", C.CATCHER, UIParent)
	if not (f.EnableGamePadButton and f.SetPropagateKeyboardInput and f.SetScript) then self.catcher = false; return nil end
	f:SetFrameStrata("TOOLTIP")
	f:Hide()
	f:SetScript("OnGamePadButtonDown", function(fr, key) C:ShoulderDown(fr, key) end)
	f:SetScript("OnGamePadButtonUp", function(fr, key) C:ShoulderUp(fr, key) end)
	self.catcher, self.shoulderKept = f, {}
	return f
end
-- what a press is for now: "split" (Split Stack's row) or "jump" (the sections), and which way; nil: the game's.
-- (2.5.0-beta10) While BagSmith's keyboard is open: X "delete", Y "space" (letters), the shoulders "step" (a number);
-- in a BagSmith window with the controller, the View button "search" (the window's search box, as in the game's bags).
C.KEY_SEARCH = GAMEPAD_MENU_LEFT or "PADBACK"
-- (2.6.0-beta1, Shweep, after his note to ItemTree's author: "a bridge to support item tree once they make that change")
-- ItemTree's gamepad mode uses View too: beside windows it counts as bags (the game's, Baganator's), View switches
-- between them and ItemTree's window. So while ItemTree's window is open, and ItemTree's own check counts this window
-- as bags, View is ItemTree's: BagSmith lets the press go on. Read only, through ItemTree's public window
-- (ItemTreeAPI.GetWindow, 1.4.2) and its own check (ItemTree.UI.Frame.PadIsBag, not part of its API: if it's renamed
-- or gone, View stays BagSmith's search). Until ItemTree counts BagSmith's windows, nothing changes.
function C:ItemTreeTakesView(view)
	local api = rawget(_G, "ItemTreeAPI")
	if type(api) ~= "table" or type(rawget(api, "GetWindow")) ~= "function" then return false end
	local okW, win = pcall(api.GetWindow)
	if not okW or type(win) ~= "table" or type(win.IsShown) ~= "function" then return false end
	local okS, shown = pcall(win.IsShown, win)
	if not (okS and shown == true) then return false end
	local it = rawget(_G, "ItemTree")
	local ui = type(it) == "table" and rawget(it, "UI") or nil
	local fr = type(ui) == "table" and rawget(ui, "Frame") or nil
	local isBag = type(fr) == "table" and rawget(fr, "PadIsBag") or nil
	if type(isBag) ~= "function" or not (view and view.frame) then return false end
	local ok, yes = pcall(isBag, view.frame)
	return ok and yes == true
end
-- (2.7.1-beta2, a player's report through Shweep: View opening the keyboard goes against what that button does everywhere
-- else in the game's Controller UI; Shweep: "build the setting", "let's default it off so players gt back games default
-- behavior") View Button Opens Search (ctlViewSearch, Settings > Windows > Gamepad), off unless a player turns it on.
-- Off, BagSmith leaves View alone in its windows and the press goes on to the game (its legend calls it Focus UI); on,
-- View opens the window's search as it did from 2.5 to 2.7.0. Choosing a search box and pressing A opens the keyboard
-- either way (C:TypingBox).
function C:ViewSearches() local db = ns.db; return (db ~= nil and db.ctlViewSearch == true) and true or false end
function C:ShoulderUse(key)
	if not self.enabled or self:Locked() then return nil end
	-- (2.7.0-beta1) Bind to Action Bar: the chooser's own presses while it is open (the bar's eight buttons, the two
	-- triggers, the shoulders for its pages, A, B, X and Y by where it is, and View: Frames/BindBar.lua); any other
	-- button is the game's as ever
	if self.bindBar then
		if ns.BindBar and ns.BindBar:Wants(key) then return "bb", key end
		return nil
	end
	-- (2.5.0-beta12) Move & Size: the D-pad, A, B, X and Y are its own, the shoulders, triggers and View do nothing
	if self.moveSize then
		local d = C.MS_DIRS[key]
		if d then return "ms", d end
		if key == C.KEY_SELECT then return "msdone", 1 end
		if key == C.KEY_BACK then return "msback", 1 end
		if key == C.KEY_USE then return "msreset", 1 end
		if key == C.KEY_MORE then return "msmode", 1 end
		if key == C.KEY_PREV or key == C.KEY_NEXT or key == C.KEY_PREV_WINDOW or key == C.KEY_NEXT_WINDOW or key == C.KEY_SEARCH then return "msnone", 1 end
		return nil
	end
	local k = self.keyboard
	if k and k.open then
		if key == C.KEY_USE then return "delete", -1 end
		if key == C.KEY_MORE and not k.numbers then return "space", 1 end
		if (key == C.KEY_PREV or key == C.KEY_NEXT) and k.numbers then return "step", key == C.KEY_PREV and -1 or 1 end
		if key == C.KEY_NEXT and self:KeySuggested() then return "complete", 1 end   -- (2.5.0-beta12) the first suggestion
	end
	if key == C.KEY_SEARCH and self:ViewSearches() and self.boundView and self:SearchBox(self.boundView) and not self:ItemTreeTakesView(self.boundView) then return "search", 1 end
	-- (2.5.0-beta14) a window with a use of its own for the shoulders or X (the icon picker: a page; Use Icon)
	local pf = self.popupFocus
	if pf and pf.ctlUse and key == C.KEY_USE then return "windowuse", 1 end
	if key ~= C.KEY_PREV and key ~= C.KEY_NEXT then return nil end
	if pf and pf.ctlShoulder and not self.menuSplit then return "window", key == C.KEY_PREV and -1 or 1 end
	local dir = key == C.KEY_PREV and -1 or 1
	if self.menuSplit then return "split", dir end
	if self.boundView then return "jump", dir end
	return nil
end
local function propagate(f, on)
	if not InCombatLockdown() then pcall(f.SetPropagateKeyboardInput, f, on) end
end
function C:ShoulderDown(f, key)
	local use, dir = self:ShoulderUse(key)
	propagate(f, not use)
	if not use then return end
	self.shoulderKept[key] = true
	if use == "split" then self:SplitPress(dir, true)
	elseif use == "jump" then self:JumpSection(dir)
	elseif use == "search" then self:TypeIn(self:SearchBox(self.boundView))
	elseif use == "window" then local pf = self.popupFocus; if pf and pf.ctlShoulder then pf.ctlShoulder(pf, dir) end
	elseif use == "windowuse" then local pf = self.popupFocus; if pf and pf.ctlUse then pf.ctlUse(pf) end
	elseif use == "space" then self:KeyFlash(self:KeyFor("space")); self:KeyType(" ")
	elseif use == "complete" then local k = self.keyboard; self:KeyComplete(k and k.suggestions and k.suggestions[1])
	elseif use == "bb" then if ns.BindBar then ns.BindBar:Key(dir, true) end   -- (2.7.0-beta1) the chooser's (dir: the key)
	elseif use == "ms" then self:MoveSizePress(dir, true)   -- (2.5.0-beta12) Move & Size
	elseif use == "msdone" then self:MoveSizeEnd(true)
	elseif use == "msback" then self:MoveSizeEnd(false)
	elseif use == "msreset" then self:MoveSizeReset()
	elseif use == "msmode" then self:MoveSizeMode()
	elseif use == "msnone" then return
	else
		if use == "delete" then self:KeyFlash(self:KeyFor("delete")) end   -- (2.5.0-beta11) X and Y show on their keys
		self:KeyHold(use, dir, true)   -- delete, step: held, they go on
	end
end
function C:ShoulderUp(f, key)
	local kept = self.shoulderKept[key]
	propagate(f, not kept)
	if not kept then return end
	self.shoulderKept[key] = nil
	if self.bindBar and ns.BindBar then ns.BindBar:Key(key, false) end   -- (2.7.0-beta1) a trigger let go
	self:SplitPress(1, false)   -- a held step ends (a section jump has nothing to end)
	self:MoveSizeRelease()   -- (2.5.0-beta12) a held move or size step too
	self:StopKeyHold()   -- (2.5.0-beta10) a held delete or number step too
	-- (2.5.0-beta25) what waited for this press to end (Quick Setup back after Move & Size), and the catcher let go
	if not next(self.shoulderKept) then
		local after = self.afterPress
		self.afterPress = nil
		if after then after() end
		self:CatcherRefresh()
	end
end
-- shown while a press is BagSmith's (a window with the controller, Split Stack's row, or its keyboard), hidden otherwise
function C:CatcherRefresh()
	local kb = self.keyboard and self.keyboard.open
	local pf = self.popupFocus
	local held = self.shoulderKept and next(self.shoulderKept) and self.catcher and self.catcher:IsShown()   -- (2.5.0-beta25) a press it took, still down
	local want = (self.enabled and not self:Locked() and (self.boundView or self.menuSplit or kb or self.moveSize or self.bindBar or (pf and pf.ctlShoulder) or held)) and true or false
	local f = want and self:Catcher() or self.catcher
	if not f then return end
	if want then
		if not f:IsShown() then pcall(f.EnableGamePadButton, f, true); f:Show() end
	elseif f:IsShown() or self.shoulderKept and next(self.shoulderKept) then
		self.shoulderKept = {}
		self:StopSplitRepeat()
		self:StopKeyHold()
		propagate(f, true)
		pcall(f.EnableGamePadButton, f, false)
		f:Hide()
	end
end
------------------------------------------------------------------------
-- Typing with a controller (2.5.0-beta10): BagSmith's own keyboard
------------------------------------------------------------------------
-- (Shweep: "build + typing", then "for pure number fields let's follow mobile inspiration and only provide numbers or a
-- simple way to modify") A on one of BagSmith's boxes for typing (a search, a name, a number), or the View button in a
-- BagSmith window for its search, opens BagSmith's own keyboard at the bottom of the screen, as a phone's does: the
-- letters, the digits and the few signs searches use (q:rare, il>20). A box for numbers only gets a number pad instead,
-- and the shoulders step its number down or up. A types the key chosen; X deletes (held, it keeps deleting); Y is a
-- space; Shift makes the next letter a capital (on at the start of an empty name); Done does what Enter does in the box
-- (saves a name, applies a number) and closes; B closes with what you typed kept, except a number not yet applied,
-- which goes back to what it was. What's typed shows in the box itself as you go (a search filters as you type) and on
-- the keyboard's own line. The game's navigation moves around the keys, as in any pop-up; BagSmith's input catcher has
-- X, Y and the shoulders while it's open. Every key is made once, before the game ever has the keyboard (BagPad's rule;
-- its ideas only, none of its code). Nothing is typed in a fight: the keyboard closes with the other pop-ups.
C.KB_NAME = "BagSmithKeyboard"
-- (2.5.0-beta11, Shweep on beta10: "the font on the keyboard could be capitals and bold to be seen easier. think we can
-- also improve it's overall look a tad?", then "go with that look, add it to beta11", on the mockup) Keys of BagSmith's
-- own (not its text buttons, so no Classic red button art): dark faces with a thin edge, a little larger, labels in
-- bold capitals about half again as big (what is typed still follows Shift; the line shows it as typed); the key the
-- controller is on lit by BagSmith itself (a ring in gold, or the Modern look's accent color, and a lighter face), so the
-- game's pointer can't hide it; a short flash when a key types; Done in green; Shift lit while it's on; a bigger line
-- with a hint while it's empty. The number pad the same way.
C.KB_KEY, C.KB_KEY_H, C.KB_NUM_KEY, C.KB_NUM_KEY_H = 40, 38, 64, 46
C.KB_GAP, C.KB_NUM_GAP, C.KB_PAD, C.KB_LINE_H = 5, 6, 14, 36
C.KB_BOTTOM = 72   -- above the screen's bottom edge, with room under it for its button strip
-- (2.7.1-beta1, Shweep, from a player's screenshot of the Classic keyboard: "the pointer triangle for gamepad is under
-- the frame") The game's pointer is a frame of the game's in the TOOLTIP layer, drawn 22 to the left of the control it
-- is on (its source: SmartNavigation, cursorOffsetX). The keyboard was in TOOLTIP too, so on its first column the
-- pointer lay across the window's left edge with the Classic frame's border, which the game's template draws high in
-- its layer, over the middle of it. One layer down, as every other window of BagSmith's is below the pointer: it shows
-- over the frame, border and all. Still above BagSmith's windows and menus and the boxes it types into (C:TypeIn brings
-- it to the front of its layer as it opens).
C.KB_STRATA = "FULLSCREEN_DIALOG"
C.KB_LETTERS = {
	{ "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" },
	{ "q", "w", "e", "r", "t", "y", "u", "i", "o", "p" },
	{ "a", "s", "d", "f", "g", "h", "j", "k", "l", ":" },
	{ "z", "x", "c", "v", "b", "n", "m", "'", "-", ">" },
	{ { "shift", 2 }, ",", ".", { "space", 2 }, { "delete", 2 }, { "done", 2 } },
}
C.KB_NUMBERS = { { "1", "2", "3" }, { "4", "5", "6" }, { "7", "8", "9" }, { "delete", "0", "done" } }
C.KB_WORDS = { shift = L["Shift"], space = L["Space"], delete = L["Delete"], done = L["Done"], clear = L["Clear"] }
-- (2.5.0-beta24, Shweep: "can't get to the clear button in search, should we allow that?", then "Clear key, but show me a
-- mockup", and on it "Yes, I like A") Clear at the end of the line: empties the box in one press (the keys below as they
-- were; the number pad has it too, the line being the same), dimmed while there's nothing to clear.
C.KB_CLEAR_W, C.KB_CLEAR_NUM_W = 2 * 40 + 5, 64
C.KB_DIM = { 0.45, 0.42, 0.36 }
C.KB_FIRST_LETTER, C.KB_FIRST_NUMBER = "q", "1"
C.KB_FONT = "Fonts\\FRIZQT__.TTF"   -- the game's own Friz Quadrata
C.KB_LETTER_FS, C.KB_WORD_FS, C.KB_NUM_FS, C.KB_LINE_FS = 17, 12, 22, 18
C.KB_FACE, C.KB_EDGE, C.KB_TEXT = { 0.114, 0.094, 0.071 }, { 0.353, 0.290, 0.188 }, { 0.953, 0.890, 0.690 }
C.KB_CHOSEN_FACE, C.KB_LIT_FACE = { 0.353, 0.271, 0.125 }, { 0.30, 0.23, 0.08 }
C.KB_DONE_FACE, C.KB_DONE_EDGE = { 0.141, 0.384, 0.184 }, { 0.310, 0.682, 0.373 }
C.KB_WHITE, C.KB_DARK, C.KB_GOLD = { 1, 1, 1 }, { 0.106, 0.086, 0.067 }, { 1, 0.847, 0.302 }
C.KB_HINT_COLOR = "8f8676"
C.KB_HINT_SEARCH, C.KB_HINT_TYPE = L["Search"], L["Type here"]
C.KB_FLASH = 0.12   -- seconds a key shows it typed
local WHITE8 = "Interface\\Buttons\\WHITE8X8"
-- a text in BagSmith's keyboard font (the game's own font for the size; if the client refuses it, the game's large font)
local function kbFont(fs, size, outline)
	if fs.SetFontObject and GameFontHighlightLarge then fs:SetFontObject(GameFontHighlightLarge) end
	if fs.SetFont then pcall(fs.SetFont, fs, C.KB_FONT, size, outline and "OUTLINE" or "") end
end
local function kbKey(f, set, id, x, y, w, h, size)
	local b = CreateFrame("Button", nil, f, "BackdropTemplate")
	b:SetSize(w, h)
	b.kbX, b.kbY, b.kbW = x, y, w   -- (2.5.0-beta12) its place in the key area; C:KeyLayout points it under the line (and the suggestions)
	b:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
	if b.SetBackdrop then b:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 }) end
	local word = C.KB_WORDS[id]
	b.label = b:CreateFontString(nil, "OVERLAY")
	b.label:SetPoint("CENTER", 0, 0)
	kbFont(b.label, word and C.KB_WORD_FS or size, true)
	b.label:SetText((word or id):upper())   -- always capitals (Shift decides what's typed)
	b.kbId = id
	b:SetScript("OnClick", function(self) C:KeyPressed(id, self) end)
	b:SetScript("OnEnter", function(self) C:KeyChosen(self) end)   -- the mouse, and the game's navigation (its focus runs OnEnter)
	set[#set + 1] = b
	set[id] = set[id] or b
	return b
end
function C:Keyboard()
	if self.kb ~= nil then return self.kb or nil end
	self.kb = false
	if not CreateFrame then return nil end
	local f = CreateFrame("Frame", C.KB_NAME, UIParent, "BackdropTemplate")
	f:SetFrameStrata(C.KB_STRATA); f:SetClampedToScreen(true); f:EnableMouse(true)
	f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, C.KB_BOTTOM)
	local P, G = C.KB_PAD, C.KB_GAP
	local top = 0   -- (2.5.0-beta12) keys are placed in their own area; C:KeyLayout puts it under the line
	-- the line: what's in the box now, or a hint while it's empty
	f.line = CreateFrame("Frame", nil, f, "BackdropTemplate")
	f.line:SetPoint("TOPLEFT", P, -P); f.line:SetPoint("TOPRIGHT", -P, -P); f.line:SetHeight(C.KB_LINE_H)
	if f.line.SetBackdrop then f.line:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 }) end
	if f.line.SetBackdropColor then f.line:SetBackdropColor(0.043, 0.035, 0.027, 1); f.line:SetBackdropBorderColor(0.541, 0.427, 0.231, 1) end
	f.text = f.line:CreateFontString(nil, "OVERLAY")
	kbFont(f.text, C.KB_LINE_FS, false)
	f.text:SetPoint("LEFT", 10, 0); f.text:SetPoint("RIGHT", -10, 0); f.text:SetJustifyH("LEFT")
	f.letters, f.numbers = {}, {}
	for r, row in ipairs(C.KB_LETTERS) do
		local col = 0
		for _, e in ipairs(row) do
			local id, span = e, 1
			if type(e) == "table" then id, span = e[1], e[2] end
			kbKey(f, f.letters, id, P + col * (C.KB_KEY + G), -(top + (r - 1) * (C.KB_KEY_H + G)), span * C.KB_KEY + (span - 1) * G, C.KB_KEY_H, C.KB_LETTER_FS)
			col = col + span
		end
	end
	local NG = C.KB_NUM_GAP
	for r, row in ipairs(C.KB_NUMBERS) do
		for c, id in ipairs(row) do
			kbKey(f, f.numbers, id, P + (c - 1) * (C.KB_NUM_KEY + NG), -(top + (r - 1) * (C.KB_NUM_KEY_H + NG)), C.KB_NUM_KEY, C.KB_NUM_KEY_H, C.KB_NUM_FS)
		end
	end
	f.lineKeys = {}
	f.clear = kbKey(f, f.lineKeys, "clear", 0, 0, C.KB_CLEAR_W, C.KB_LINE_H, C.KB_LETTER_FS)   -- placed by C:KeyLayout
	f.lettersW, f.lettersAreaH = P * 2 + 10 * C.KB_KEY + 9 * G, #C.KB_LETTERS * (C.KB_KEY_H + G) - G
	f.numbersW, f.numbersAreaH = P * 2 + 3 * C.KB_NUM_KEY + 2 * NG, #C.KB_NUMBERS * (C.KB_NUM_KEY_H + NG) - NG
	-- (2.5.0-beta12) the suggestions' row: up to four, between the line and the keys
	f.chips = {}
	for i = 1, C.KB_SUGGEST_MAX do
		local b = CreateFrame("Button", nil, f, "BackdropTemplate")
		b:SetHeight(C.KB_CHIP_H)
		if b.SetBackdrop then b:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 }) end
		b.label = b:CreateFontString(nil, "OVERLAY")
		b.label:SetPoint("LEFT", 6, 0); b.label:SetPoint("RIGHT", -6, 0)
		kbFont(b.label, C.KB_CHIP_FS, true)
		if b.label.SetWordWrap then b.label:SetWordWrap(false) end
		b.kbId, b.kbChip, b.kbIndex = "suggest", true, i
		b:SetScript("OnClick", function(self) C:KeyComplete(self.kbWord, self) end)
		b:SetScript("OnEnter", function(self) C:KeyChosen(self) end)
		b:Hide()
		f.chips[i] = b
	end
	-- the ring round the key the controller is on (one, moved from key to key; it takes no clicks)
	f.ring = CreateFrame("Frame", nil, f, "BackdropTemplate")
	if f.ring.SetBackdrop then f.ring:SetBackdrop({ edgeFile = WHITE8, edgeSize = 2 }) end
	if f.ring.SetFrameLevel and f.GetFrameLevel then f.ring:SetFrameLevel((f:GetFrameLevel() or 1) + 5) end
	f.ring:Hide()
	f.ctlStripKind = "keys"
	-- (2.7.1-beta1, Shweep: "add the focus outline to the keyboard"; the player: it "dont have highlight outline") lit
	-- while it has the gamepad, as BagSmith's other windows are (C:PopupOpened's StartFocus: C:WindowFace, the glow)
	f.ctlWindow = true
	f.ctlBack = function() return C:KeyBack() end   -- B (PopupOpened's close handler asks this first)
	f.SmartNavigationOnSelect = function(_, btn) C:KeyChosen(btn) end   -- the game's navigation chose a key
	f:SetScript("OnHide", function() C:KeyboardHidden() end)
	-- the box gone from the screen (its window closed): the keyboard goes too
	f:SetScript("OnUpdate", function(fr)
		local k = C.keyboard
		if k and k.open and not (k.box and k.box.IsVisible and k.box:IsVisible()) then fr:Hide() end
	end)
	local Skins = ns.Skins
	-- (2.5.0-beta12, Shweep: "can we also use the same frame for classic keyboard as the bag uses?") In Classic, the bags'
	-- own window frame (the game's window frame without its portrait, the stone background, the corner ornaments; Filters
	-- wears it too), its title strip saying what's being typed into, its X closing it like Back (2.5.0-beta31: a stop, Up
	-- from Clear). Modern keeps its flat panel (no X; Back closes it).
	f.classicSpec = { title = function() return C:KeyTitle() end, close = function() C:KeyBack() end, restore = function()
		if Skins then Skins:ApplyBackdrop(f); local s = Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end
	end }
	if Skins and Skins.Register then
		Skins:Register(f, function(fr)
			Skins:ApplyBackdrop(fr); local s = Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
			if ns.Classic and ns.Classic.Dress then ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn()) end
			-- (2.5.0-beta31, Shweep on beta30: "can't navigate up to close button in keyboard") the X a stop again (it was
			-- passed over since beta12, B doing the same): Up from Clear reaches it (C:KeyLinks), Select closes the keyboard
			local x = fr.classicState and fr.classicState.close
			if x then x.kbClose = true end
			if C.keyboard and C.keyboard.open then C:KeyLayout(fr); C:KeyPaint() end   -- the frame and the light follow the look
			local face = fr.ctlFace
			if face and face.ctlFocused then C:LookChanged(face) end   -- (2.7.1-beta1) and its glow
		end)
	end
	f:Hide()
	self.kb = f
	return f
end
-- A box for numbers only (Settings' number boxes, Filters' numbers): BagSmith's own mark, or the game's numeric setting
function C:Numeric(box)
	if box.bsNumeric then return true end
	if box.IsNumeric then
		local ok, on = pcall(box.IsNumeric, box)
		if ok and on then return true end
	end
	return false
end
-- A window's search box, when it shows
function C:SearchBox(view)
	local b = view and view.search
	if b and b.IsShown and b:IsShown() and not b.bsNoTyping then return b end
	return nil
end
-- The keyboard on a box (what A does on it; the View button for a window's search). True when it opened.
function C:TypeIn(box)
	if not (box and self.enabled) or self:Locked() then return false end
	local f = self:Keyboard()
	if not f then return false end
	if f:IsShown() then f:Hide() end   -- typing in another box first: that one ends, its text kept
	local numbers = self:Numeric(box)
	local t = box.GetText and box:GetText() or ""
	-- as a phone does: an empty name starts with a capital; a search doesn't
	local search = box.bsSearch or box.clearButton ~= nil
	self.keyboard = { open = true, box = box, numbers = numbers, search = search and true or false, shift = (not numbers) and t == "" and not search }
	-- (2.5.0-beta12) a search with words to suggest: its source read once now (what's in the bags, the list...)
	local src = (not numbers) and self:SuggestSource(box) or nil
	if src then self.keyboard.suggest, self.keyboard.index = true, self:SuggestIndex(src) end
	for _, b in ipairs(f.letters) do if numbers then b:Hide() else b:Show() end end
	for _, b in ipairs(f.numbers) do if numbers then b:Show() else b:Hide() end end
	self:KeyLayout(f)
	local st = f.classicState
	if st and st.on and st.title then st.title:SetText(self:KeyTitle()) end
	local first = numbers and f.numbers[C.KB_FIRST_NUMBER] or f.letters[C.KB_FIRST_LETTER]
	f.chosen = nil
	self:KeySuggest()
	self:KeyPaint()
	f:Show()
	if f.Raise then f:Raise() end   -- (2.7.1-beta1) the front of its layer: over a menu or a box's own window it shares it with
	self:WindowFace(f)              -- (2.7.1-beta1) its glow made before the game has it
	self:PopupOpened(f, first)
	-- (2.7.1-beta1) tooltips are a layer above the keyboard now: the one on what the gamepad was on goes as the game's
	-- pointer leaves it; a client that handed nothing over hides it here (as the chooser does)
	if GameTooltip and GameTooltip.Hide then pcall(GameTooltip.Hide, GameTooltip) end
	self:KeyChosen(first)   -- (2.5.0-beta11) lit from the start, whatever the game's navigation says when
	self:CatcherRefresh()
	return true
end
function C:KeyboardHidden()
	local k = self.keyboard
	if k then k.open = false end
	local f = self.kb
	if f then f.chosen = nil; if f.ring then f.ring:Hide() end end
	self:StopKeyHold()
	self:CatcherRefresh()
end
-- (2.5.0-beta11) The light color: gold in the Classic look, the accent color in Modern
function C:KeyGold()
	local Cl = ns.Classic
	if not (Cl and Cl.IsOn and Cl.IsOn()) then
		local S = ns.Skins
		if S and S.Color then
			local ok, r, g, b = pcall(S.Color, S, "accent")
			if ok and r then return { r, g, b } end
		end
	end
	return C.KB_GOLD
end
-- One key's look: its face, edge and label, by what it is and what's happening to it
function C:KeyLook(b)
	local f, k = self.kb, self.keyboard
	if not (f and b) then return end
	local id = b.kbId
	local face, edge, text = C.KB_FACE, C.KB_EDGE, C.KB_TEXT
	local gold = self:KeyGold()
	local lit = id == "shift" and k and k.shift and true or false
	if b.kbChip then
		-- (2.5.0-beta12) a suggestion: the first, which RB takes, edged in the light
		face, edge = C.KB_CHIP_FACE, (b.kbIndex == 1) and gold or C.KB_CHIP_EDGE
	end
	if id == "done" then face, edge, text = C.KB_DONE_FACE, C.KB_DONE_EDGE, C.KB_WHITE end
	if lit then face, edge, text = C.KB_LIT_FACE, gold, gold end
	if f.chosen == b then face, edge, text = C.KB_CHOSEN_FACE, gold, lit and gold or C.KB_WHITE end   -- Shift on: its word stays lit
	if id == "clear" and k and k.box and (k.box:GetText() or "") == "" then text = C.KB_DIM end   -- (2.5.0-beta24) nothing to clear, chosen or not
	if b.kbFlash then face, edge, text = gold, gold, C.KB_DARK end
	b.kbFace, b.kbLit, b.kbText = face, lit, text   -- (what it shows, for the tests)
	if b.SetBackdropColor then b:SetBackdropColor(face[1], face[2], face[3], 1); b:SetBackdropBorderColor(edge[1], edge[2], edge[3], 1) end
	if b.label then b.label:SetTextColor(text[1], text[2], text[3]) end
end
-- The key the controller (or the mouse) is on: lit, with the ring round it
-- The Classic frame's X, while it shows (2.5.0-beta31)
function C:KeyClose(f)
	f = f or self.kb
	local x = f and f.classicState and f.classicState.close
	return (x and x.IsShown and x:IsShown()) and x or nil
end
function C:KeyChosen(b)
	local f = self.kb
	-- (2.5.0-beta31) the X: the ring round it, the strip's Select word Close
	local x = self:KeyClose(f)
	if f and b and b == x then
		local was = f.chosen
		f.chosen, f.onClose = nil, true
		if was then self:KeyLook(was) end
		local ring = f.ring
		if ring then
			local g = self:KeyGold()
			ring:ClearAllPoints()
			ring:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 3); ring:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
			if ring.SetBackdropBorderColor then ring:SetBackdropBorderColor(g[1], g[2], g[3], 0.9) end
			ring:Show()
		end
		self:RefreshStrip(f)
		return
	end
	if not (f and b and b.kbId and b:GetParent() == f) then return end
	if f.onClose then f.onClose = nil; self:RefreshStrip(f) end
	local was = f.chosen
	f.chosen = b
	if was and was ~= b then self:KeyLook(was) end
	self:KeyLook(b)
	local ring = f.ring
	if ring then
		local g = self:KeyGold()
		ring:ClearAllPoints()
		ring:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 3); ring:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
		if ring.SetBackdropBorderColor then ring:SetBackdropBorderColor(g[1], g[2], g[3], 0.9) end
		ring:Show()
	end
end
-- A key that just typed shows it, for a moment
function C:KeyFlash(b)
	if not b then return end
	local token = (b.kbFlashToken or 0) + 1
	b.kbFlashToken, b.kbFlash = token, true
	self:KeyLook(b)
	C_Timer.After(C.KB_FLASH, function()
		if b.kbFlashToken ~= token then return end
		b.kbFlash = nil
		C:KeyLook(b)
	end)
end
-- The key for an action on the keyboard in use (Delete or Space, for X and Y's flash)
function C:KeyFor(id)
	local f, k = self.kb, self.keyboard
	if not (f and k) then return nil end
	return (k.numbers and f.numbers or f.letters)[id]
end
-- The keyboard's line (what's typed, or a hint while it's empty) and every key's look
function C:KeyPaint()
	local f, k = self.kb, self.keyboard
	if not (f and k and k.box) then return end
	local g = self:KeyGold()
	-- (2.5.0-beta12, Shweep on beta11: "why the pipe r '|r' at start of search?") the bar is written "||" and the color's
	-- end "|r": "||r" read as a bar then a plain r
	local caret = ("|cff%02x%02x%02x|||r"):format(math.floor(g[1] * 255 + 0.5), math.floor(g[2] * 255 + 0.5), math.floor(g[3] * 255 + 0.5))
	local t = k.box:GetText() or ""
	if t ~= "" then
		f.text:SetText(t:gsub("|", "||") .. caret)
	else
		local hint = k.box.bsHint
		if type(hint) == "function" then hint = hint() end
		if hint == nil then hint = k.numbers and "" or (k.search and C.KB_HINT_SEARCH) or C.KB_HINT_TYPE end
		f.text:SetText(caret .. (hint ~= "" and ("|cff" .. C.KB_HINT_COLOR .. hint .. "|r") or ""))
	end
	for _, b in ipairs(k.numbers and f.numbers or f.letters) do self:KeyLook(b) end
	for _, c in ipairs(f.chips or {}) do if c:IsShown() then self:KeyLook(c) end end
	if f.clear then self:KeyLook(f.clear) end
	self:RefreshStrip(f)
end
function C:KeyPressed(id, b)
	local k = self.keyboard
	if not (k and k.open) then return end
	if id ~= "done" then self:KeyFlash(b or self:KeyFor(id)) end
	if id == "shift" then k.shift = not k.shift; self:KeyPaint()
	elseif id == "space" then self:KeyType(" ")
	elseif id == "delete" then self:KeyDelete()
	elseif id == "clear" then self:KeyClear()
	elseif id == "done" then self:KeyDone()
	else self:KeyType(id) end
end
-- (2.5.0-beta12) The keyboard laid out for this opening: the line under the title strip (Classic's frame has one), the
-- suggestions' row when the box has words to suggest, then the keys; the frame sized to fit.
C.KB_CLASSIC_TOP = 22   -- Classic: the frame's title strip
function C:KeyLayout(f)
	f = f or self.kb
	local k = self.keyboard
	if not (f and k) then return end
	local P, G = C.KB_PAD, C.KB_GAP
	local classic = ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn() and true or false
	local top = P + (classic and C.KB_CLASSIC_TOP or 0)
	-- (2.5.0-beta24) Clear at the line's right end, a number key wide on the number pad
	local cw = k.numbers and C.KB_CLEAR_NUM_W or C.KB_CLEAR_W
	if f.clear then
		f.clear:SetSize(cw, C.KB_LINE_H)
		f.clear:ClearAllPoints(); f.clear:SetPoint("TOPRIGHT", f, "TOPRIGHT", -P, -top)
		f.clear:Show()
	end
	f.line:ClearAllPoints(); f.line:SetPoint("TOPLEFT", P, -top); f.line:SetPoint("TOPRIGHT", -(P + (f.clear and (cw + G) or 0)), -top)
	local keysTop = top + C.KB_LINE_H + 8
	local w = k.numbers and f.numbersW or f.lettersW
	if f.clear then f.clear.kbX, f.clear.kbW = w - P - cw, cw end   -- (across, as the keys' places are read: kbMid)
	f.chipsY = nil
	if k.suggest then f.chipsY = keysTop; keysTop = keysTop + C.KB_CHIP_H + G end
	for _, b in ipairs(k.numbers and f.numbers or f.letters) do
		b:ClearAllPoints(); b:SetPoint("TOPLEFT", f, "TOPLEFT", b.kbX, b.kbY - keysTop)
	end
	if not k.suggest then for _, c in ipairs(f.chips) do c:Hide() end end
	f.keysTop = keysTop
	f:SetSize(w, keysTop + (k.numbers and f.numbersAreaH or f.lettersAreaH) + P)
end
-- What the frame's title strip says (Classic): the box's own words, else what kind of box it is
C.KB_TITLE, C.KB_TITLE_SEARCH = L["Keyboard"], L["Search"]
function C:KeyTitle()
	local k = self.keyboard
	local box = k and k.box
	local t = box and box.bsTitle
	if type(t) == "function" then local ok, v = pcall(t); t = ok and v or nil end
	if type(t) == "string" and t ~= "" then return t end
	return (k and k.search) and C.KB_TITLE_SEARCH or C.KB_TITLE
end

------------------------------------------------------------------------
-- Suggestions (2.5.0-beta12)
------------------------------------------------------------------------
-- (Shweep: "ty can we also add auto-complete?", then on the mockup "love it", then "add it to beta12 and build") A row
-- of up to four suggestions between the line and the keys, as a phone's keyboard has, for the boxes that search: they
-- finish the word being typed from what is really there (the items in your bags or bank and their kinds, BagSmith's
-- search words, a list's names, Settings' names), and only ones that would find something, best first (what finds the
-- most). After a space, the next word from what's still showing. RB takes the first; Up from the number row reaches the
-- others, A takes one. Taking one puts it in place of the word being typed, then a space. Names and numbers get none.
C.KB_SUGGEST_MAX, C.KB_CHIP_H, C.KB_CHIP_FS = 4, 32, 14
C.KB_SUGGEST_LOOK = 24   -- the candidates weighed at most (the likeliest first), so a keypress stays quick
C.KB_CHIP_FACE, C.KB_CHIP_EDGE = { 0.165, 0.129, 0.086 }, { 0.541, 0.427, 0.231 }
C.KB_SEARCH_WORDS = { "boe", "bop", "new", "food", "drink", "potion", "elixir", "flask", "scroll", "bandage",
	"q:poor", "q:common", "q:uncommon", "q:rare", "q:epic", "q:legendary" }
-- The box's words: { recs = item records } (searched as BagSmith's search does) or { names = strings, phrase = true when
-- the box finds its whole text in a name (the Helpers' lists), else each word (Settings) }
function C:SuggestSource(box)
	local s = box and box.bsSuggest
	if type(s) ~= "function" then return nil end
	local ok, v = pcall(s)
	if ok and type(v) == "table" and (type(v.recs) == "table" or type(v.names) == "table") then return v end
	return nil
end
local function addWord(t, w) if #w >= 2 then t[w] = (t[w] or 0) + 1 end end
local function wordsOf(text, into) for w in tostring(text or ""):lower():gmatch("[%w':]+") do addWord(into, w) end end
function C:SuggestIndex(src)
	local idx = { words = {}, phrases = {}, src = src }
	if src.recs then
		for _, r in ipairs(src.recs) do
			if type(r) == "table" and not r.empty and r.name then
				local n = r.name:lower()
				if n:find(" ", 1, true) then idx.phrases[n] = (idx.phrases[n] or 0) + 1 end
				wordsOf(n, idx.words); wordsOf(r.itemSubType, idx.words); wordsOf(r.itemType, idx.words)
			end
		end
		for _, w in ipairs(C.KB_SEARCH_WORDS) do idx.words[w] = idx.words[w] or 0 end
	else
		for _, nm in ipairs(src.names) do
			local n = tostring(nm):lower()
			if n:find(" ", 1, true) then idx.phrases[n] = (idx.phrases[n] or 0) + 1 end
			wordsOf(n, idx.words)
		end
	end
	return idx
end
-- what a search would find: each record or name it matches, as the box itself matches
local function hits(src, text, each)
	if src.recs then
		local ok, fn = pcall(ns.ParseSearch, ns, text)
		if not (ok and type(fn) == "function") then return end
		for _, r in ipairs(src.recs) do if type(r) == "table" and not r.empty and r.name and fn(r) then each(r.name) end end
		return
	end
	local q = text:lower():gsub("^%s+", ""):gsub("%s+$", "")
	for _, nm in ipairs(src.names) do
		local l = tostring(nm):lower()
		local hit = true
		if src.phrase then hit = l:find(q, 1, true) ~= nil
		else for w in q:gmatch("%S+") do if not l:find(w, 1, true) then hit = false; break end end end
		if hit then each(nm) end
	end
end
function C:SuggestFinds(src, text)
	local n = 0
	hits(src, text, function() n = n + 1 end)
	return n
end
-- Up to four words for this text, best first
function C:Suggest(text)
	local k = self.keyboard
	if not (k and k.suggest and k.index and not k.numbers) then return {} end
	local idx = k.index
	text = tostring(text or "")
	local low = text:lower()
	local cur = low:match("(%S*)$") or ""
	local before = low:sub(1, #low - #cur)
	local pool = {}
	if cur == "" then
		if before:match("^%s*$") then return {} end   -- nothing typed yet: nothing to finish
		-- the next word: the words of what the search finds now that aren't typed yet
		local typed, seen = {}, {}
		for w in before:gmatch("%S+") do typed[w] = true end
		hits(idx.src, before, function(name) wordsOf(name, seen) end)
		for w, n in pairs(seen) do if not typed[w] then pool[#pool + 1] = { t = w, w = n } end end
	else
		for w, n in pairs(idx.words) do if w ~= cur and w:sub(1, #cur) == cur then pool[#pool + 1] = { t = w, w = n } end end
		for p, n in pairs(idx.phrases) do if p ~= cur and p:sub(1, #cur) == cur then pool[#pool + 1] = { t = p, w = n } end end
	end
	-- the likeliest first (the most items have it), then weighed by what each would really find with what's typed before it
	table.sort(pool, function(a, b) if a.w ~= b.w then return a.w > b.w end return a.t < b.t end)
	local scored = {}
	for i = 1, math.min(#pool, C.KB_SUGGEST_LOOK) do
		local c = pool[i]
		local n = self:SuggestFinds(idx.src, before .. c.t)
		if n > 0 then scored[#scored + 1] = { t = c.t, n = n } end
	end
	table.sort(scored, function(a, b)
		if a.n ~= b.n then return a.n > b.n end
		if #a.t ~= #b.t then return #a.t < #b.t end
		return a.t < b.t
	end)
	local out = {}
	for i = 1, math.min(#scored, C.KB_SUGGEST_MAX) do out[i] = scored[i].t end
	return out
end
-- The row: the suggestions for the box's text now, the chips sized to share the row
function C:KeySuggest()
	local f, k = self.kb, self.keyboard
	if not (f and k) then return end
	k.suggestions = k.suggest and self:Suggest(k.box and k.box:GetText() or "") or {}
	local list = k.suggestions
	if not (k.suggest and f.chipsY) then for _, c in ipairs(f.chips) do c:Hide() end; self:KeyLinks(f); return end
	local n = #list
	local room = f.lettersW - 2 * C.KB_PAD
	local w = n > 0 and math.floor((room - (n - 1) * C.KB_GAP) / n) or 0
	for i, c in ipairs(f.chips) do
		local word = list[i]
		c.kbWord = word
		if word then
			c:SetWidth(w)
			c.kbX, c.kbW = C.KB_PAD + (i - 1) * (w + C.KB_GAP), w   -- (2.5.0-beta13) where it is along the row (C:KeyLinks)
			c:ClearAllPoints(); c:SetPoint("TOPLEFT", f, "TOPLEFT", c.kbX, -f.chipsY)
			c.label:SetText(word)
			c:Show()
			self:KeyLook(c)
		else
			if f.chosen == c then f.chosen = nil; if f.ring then f.ring:Hide() end end
			c:Hide()
		end
	end
	self:KeyLinks(f)   -- (2.5.0-beta13)
	local SN = nav()
	if SN and type(SN.RefreshButtonGroups) == "function" and f.ctlOpen and not self:Locked() then pcall(SN.RefreshButtonGroups, SN, f) end
end
-- (2.5.0-beta13, Shweep on beta12, a screenshot of "linen " with two suggestions: "Can't move up to bandage from 7, but I
-- can from 8", then "I mean't to say I can't go left and right between suggestions") The game's navigation goes to the
-- nearest button within 45 degrees of the way pressed, middle to middle. The suggestions share the row's width, so with
-- fewer than four their middles sit far from most keys (from 7, bandage was 48 degrees off), and the number keys just
-- under a suggestion are nearer than the next one along the row (Left from bandage dropped to 6). BagSmith links them
-- itself, as the rows above the bags' list: Up from each number key to the suggestion over it; Left and Right along the row, staying put at its ends; Down to the number
-- key under the suggestion's middle. Set whenever the row changes; let go when it's empty (the number keys' Up back to
-- the game's own, which finds nothing above them).
local function kbMid(b) return (b.kbX or 0) + (b.kbW or 0) / 2 end
function C:KeyLinks(f)
	f = f or self.kb
	if not f or self:Locked() then return end
	local k = self.keyboard
	local shown = {}
	if not (k and k.numbers) then
		for _, c in ipairs(f.chips or {}) do if c:IsShown() and c.kbWord then shown[#shown + 1] = c end end
	end
	local top = {}
	for _, id in ipairs(C.KB_LETTERS[1]) do local b = f.letters and f.letters[id]; if b then top[#top + 1] = b end end
	-- (2.5.0-beta14) every key by the line rule first (the bottom row's narrow keys beside the wide ones: Left from ","
	-- went up to X, Right from "." up to B), apart from the suggestions and the top row's way up to them, set below
	local isChip, isTop = {}, {}
	for _, c in ipairs(f.chips or {}) do isChip[c] = true end
	-- (2.5.0-beta24) the number pad's top row too, for Up to Clear
	if k and k.numbers then
		top = {}
		for _, id in ipairs(C.KB_NUMBERS[1]) do local b = f.numbers and f.numbers[id]; if b then top[#top + 1] = b end end
	end
	for _, b in ipairs(top) do isTop[b] = true end
	local clear = f.clear and f.clear:IsShown() and f.clear or nil
	local closeX = self:KeyClose(f)   -- (2.5.0-beta31) the Classic frame's X, linked here
	f.ctlSkipLink = function(b, d) return (isChip[b] or (d == "UP" and isTop[b]) or b == clear or (closeX and b == closeX)) and true or false end
	self:LinkLines(f)
	-- (the suggestions are equal widths side by side, so the one whose middle is nearest is the one over the key)
	for _, b in ipairs(top) do
		local m, near, nd = kbMid(b), nil, nil
		for _, c in ipairs(shown) do
			local d = math.abs(kbMid(c) - m)
			if not nd or d < nd then near, nd = c, d end
		end
		setEdge(b, "UP", near or clear)   -- (2.5.0-beta24) no suggestions: up to Clear
	end
	local at = {}
	for j, c in ipairs(shown) do at[c] = j end
	local kstopsAll = self:StopsIn(f)
	for _, c in ipairs(f.chips or {}) do
		local j = at[c]
		if j then
			-- (2.5.0-beta24) at the row's ends, round (where nothing lies that way: C:WrapTarget)
			local me
			for _, st in ipairs(kstopsAll) do if st.b == c then me = st end end
			setEdge(c, "LEFT", shown[j - 1] or (j == 1 and #shown > 1 and me and self:WrapLink(c, "LEFT", self:WrapTarget(me, "LEFT", kstopsAll), f)) or C.STAY)
			setEdge(c, "RIGHT", shown[j + 1] or (j == #shown and #shown > 1 and me and self:WrapLink(c, "RIGHT", self:WrapTarget(me, "RIGHT", kstopsAll), f)) or C.STAY)
			setEdge(c, "UP", clear or C.STAY)   -- (2.5.0-beta24) up to Clear
			local m, near, nd = kbMid(c), nil, nil
			for _, b in ipairs(top) do local d = math.abs(kbMid(b) - m); if not nd or d < nd then near, nd = b, d end end
			setEdge(c, "DOWN", near)
		else
			for _, d in ipairs(DIRS) do setEdge(c, d, nil) end
		end
	end
	-- (2.5.0-beta24) Clear: down to the suggestion under it (the last), else the top row's key nearest under it; held
	-- the other ways (the line beside it is no stop)
	if clear then
		local below = shown[#shown]
		if not below then
			local m, nd = kbMid(clear), nil
			for _, b in ipairs(top) do local d = math.abs(kbMid(b) - m); if not nd or d < nd then below, nd = b, d end end
		end
		setEdge(clear, "DOWN", below or C.STAY)
		-- (2.5.0-beta24) Up from Clear: round to the bottom of its column (Done)
		local kstops = self:StopsIn(f)
		local me
		for _, st in ipairs(kstops) do if st.b == clear then me = st end end
		-- (2.5.0-beta31) Up from Clear: the X above it (Classic), else round to the bottom of its column (Done)
		setEdge(clear, "UP", closeX or self:WrapLink(clear, "UP", self:WrapTarget(me, "UP", kstops), f) or C.STAY)
		setEdge(clear, "LEFT", C.STAY); setEdge(clear, "RIGHT", C.STAY)
	end
	-- (2.5.0-beta31, Shweep on beta30: "can't navigate up to close button in keyboard") the X: Down to Clear (else the top
	-- row's key nearest under it), Up round to the bottom of its column, held sideways (nothing else in the title strip)
	if closeX then
		local below = clear
		if not below then
			local cx = closeX.GetCenter and select(1, closeX:GetCenter()) or 0
			local nd
			for _, b in ipairs(top) do
				local bx = b.GetCenter and select(1, b:GetCenter()) or 0
				local d = math.abs(bx - cx)
				if not nd or d < nd then below, nd = b, d end
			end
		end
		setEdge(closeX, "DOWN", below or C.STAY)
		local kstops = self:StopsIn(f)
		local me
		for _, st in ipairs(kstops) do if st.b == closeX then me = st end end
		setEdge(closeX, "UP", (me and self:WrapLink(closeX, "UP", self:WrapTarget(me, "UP", kstops), f)) or C.STAY)
		setEdge(closeX, "LEFT", C.STAY); setEdge(closeX, "RIGHT", C.STAY)
	end
end
-- Whether there's a suggestion RB would take now
function C:KeySuggested()
	local k = self.keyboard
	return (k and k.open and not k.numbers and k.suggestions and k.suggestions[1] ~= nil) and true or false
end
-- Taking a suggestion: it replaces the word being typed (or follows the space), then a space
function C:KeyComplete(word, b)
	local k = self.keyboard
	if not (k and k.open and k.box and type(word) == "string" and word ~= "") then return false end
	local t = k.box:GetText() or ""
	local cur = t:match("(%S*)$") or ""
	self:KeyFlash(b or (self.kb and self.kb.chips[1]))
	self:KeySet(t:sub(1, #t - #cur) .. word .. " ")
	return true
end
-- The box's text, as if typed: its own handlers that take only what's typed take this too (ns.typedByKeyboard)
function C:KeySet(t)
	local k = self.keyboard
	if not (k and k.box) then return false end
	ns.typedByKeyboard = true
	local ok = pcall(k.box.SetText, k.box, t)
	ns.typedByKeyboard = nil
	self:KeySuggest()   -- (2.5.0-beta12) the suggestions follow what's typed
	self:KeyPaint()
	return ok
end
local function lettersIn(t)
	if type(strlenutf8) == "function" then return strlenutf8(t) end
	return #t
end
function C:KeyType(ch)
	local k = self.keyboard
	if not (k and k.open and k.box and type(ch) == "string") then return end
	if k.numbers and not ch:match("^%d$") then return end
	if k.shift and ch:match("%a") then ch = ch:upper(); k.shift = false end
	local t = k.box:GetText() or ""
	if k.numbers and t == "0" then t = "" end   -- no leading zero
	local max = k.box.GetMaxLetters and k.box:GetMaxLetters() or 0
	if type(max) == "number" and max > 0 and lettersIn(t) >= max then return end
	self:KeySet(t .. ch)
end
function C:KeyDelete()
	local k = self.keyboard
	if not (k and k.open and k.box) then return end
	local t = k.box:GetText() or ""
	if t == "" then return end
	local cut = #t
	while cut > 1 do   -- back to the start of the last letter (a letter can take more than one byte)
		local b = t:byte(cut)
		if b < 128 or b >= 192 then break end
		cut = cut - 1
	end
	self:KeySet(t:sub(1, cut - 1))
end
-- (2.5.0-beta24) Clear: the box emptied in one press (a name box starts with a capital again, as when it opens empty)
function C:KeyClear()
	local k = self.keyboard
	if not (k and k.open and k.box) then return end
	if (k.box:GetText() or "") == "" then return end
	if not k.numbers and not k.search then k.shift = true end
	self:KeySet("")
end
-- A number one step down or up (its own step: Settings' rows have theirs), never below 0 or past what the box holds
function C:KeyStep(dir, size)
	local k = self.keyboard
	if not (k and k.open and k.numbers and k.box) then return end
	local n = tonumber(k.box:GetText() or "") or 0
	n = n + dir * (tonumber(k.box.bsStep) or 1) * (size or 1)
	local max = k.box.GetMaxLetters and k.box:GetMaxLetters() or 0
	if n < 0 then n = 0 end
	if type(max) == "number" and max > 0 and n > 10 ^ max - 1 then n = 10 ^ max - 1 end
	self:KeySet(tostring(math.floor(n)))
end
-- X and the shoulders held: a delete, or a step, again and again (the steps grow as Split Stack's do)
function C:KeyHold(what, dir, down)
	if down == false then self:StopKeyHold(); return end
	local function act(size) if what == "delete" then C:KeyDelete() else C:KeyStep(dir, size) end end
	act(1)
	if down == nil then return end
	local now = GetTime and GetTime() or 0
	self.keyHeld = { act = act, since = now, nextAt = now + C.SPLIT_REPEAT_START, grows = what == "step" }
	self.keyTicker = self.keyTicker or CreateFrame("Frame")
	self.keyTicker:SetScript("OnUpdate", function() C:KeyTick() end)
end
function C:KeyTick()
	local h = self.keyHeld
	if not (h and self.keyboard and self.keyboard.open) then self:StopKeyHold(); return end
	local now = GetTime and GetTime() or 0
	if now < h.nextAt then return end
	h.nextAt = now + C.SPLIT_REPEAT_EVERY
	h.act(h.grows and self:SplitHeldSize(now - h.since) or 1)
end
function C:StopKeyHold()
	self.keyHeld = nil
	if self.keyTicker then self.keyTicker:SetScript("OnUpdate", nil) end
end
-- Done: what Enter does in the box (a name saved, a number applied), after the keyboard has closed
function C:KeyDone()
	local k = self.keyboard
	if not (k and k.open) then return end
	k.done = true
	local box = k.box
	if self.kb and self.kb:IsShown() then self.kb:Hide() end
	local enter = box and box.GetScript and box:GetScript("OnEnterPressed")
	if enter then pcall(enter, box) end
end
-- B: closed, what's typed kept; a number not applied goes back to what it was (the box's own Escape, as for Settings'
-- number boxes; a box that applies as you type keeps it)
function C:KeyBack()
	local k = self.keyboard
	if k and k.open and k.numbers and not k.done then
		local box = k.box
		local esc = box and box.GetScript and box:GetScript("OnEscapePressed")
		if esc then pcall(esc, box) end
	end
	if self.kb and self.kb:IsShown() then self.kb:Hide() end
	return true
end
function C:TargetIn(frame, btn)
	local SN = nav()
	if btn and SN and type(SN.SetTargetButtonForFrame) == "function" and not self:Locked() then pcall(SN.SetTargetButtonForFrame, SN, frame, btn) end
end

------------------------------------------------------------------------
-- Move & Size (2.5.0-beta12)
------------------------------------------------------------------------
-- (Shweep: "how does baganator and bagpad handle letting a player move their bag window and size it w/ a gamepad?
-- anything we can learn there", then on the mockup "can we make sure this is handled in Quick Setup too for Controller
-- players fresh downloading", then "add it to beta12 and build") Neither has a way: Baganator leaves it to the mouse,
-- BagPad has number rows for its spot. BagSmith moves the real window. Three ways in: Y on the window's toolbar (its own
-- menu: Move & Size, Lock Windows, Settings), the button in Settings > Windows, and Quick Setup's Place Your Bags step.
-- While it's on, the window is lit in gold and its own strip says what each button does: the D-pad moves it a little
-- each press (held, it speeds up), never off the screen; Y switches to sizing and back, where right and left make it
-- wider or narrower, up and down taller or shorter, in the window's own size settings (Fit to Items: Icons Across or Max
-- Width, and Max Height; Scalable: the size; the bank: its own), the line on the window saying what's set as you go; X
-- puts back the default (the place while moving, the size while sizing); A keeps it all, B puts everything back. Every
-- press is BagSmith's own input catcher's while it's on (nothing reaches the game's navigation), with key bindings of its
-- own under it for a client that gives frames no controller presses. Never in a fight (a fight ends it, kept as it is);
-- with Lock Windows on it asks first.
C.MS_MOVE_STEP, C.MS_SIZE_STEP = 10, 20
C.MS_REPEAT_START, C.MS_REPEAT_EVERY, C.MS_SIZE_EVERY = 0.35, 0.08, 0.15
C.MS_FAST_2, C.MS_FAST_4 = 1.0, 2.0   -- seconds held before a move step doubles, then doubles again
C.MS_MOVE, C.MS_SIZE, C.MS_RESET, C.MS_DONE = L["Move"], L["Size"], L["Reset"], L["Done"]
C.MS_BACK_SETUP = L["Back to Quick Setup"]   -- (2.5.0-beta20) Done's word when Quick Setup sent you
C.MS_MENU, C.MS_LOCK, C.MS_SETTINGS = L["Move & Size"], L["Lock Windows"], L["Settings"]
C.MS_LOCKED = L["Lock Windows is on. Unlock your windows to move and size them?"]
C.MS_MOVING = L["Move with the D-pad"]
C.MS_DIRS = { PADDUP = "UP", PADDDOWN = "DOWN", PADDLEFT = "LEFT", PADDRIGHT = "RIGHT" }
-- (2.5.0-beta13, Shweep on beta12: "not seeeing a button strip in move and size") The strip's D-pad prompt: the game's own
-- key for the whole D-pad (one picture of it). Beta12 gave it the four D-pad keys, and the game draws a prompt with one or
-- two keys only (PromptedBindingMixin:GetInputIconTemplate): the strip failed to build, every prompt with it.
C.KEY_DPAD = GAMEPAD_DPAD or "DIRPAD"
C.MS_KEYS = { "point", "bankPoint", "iconsAcross", "maxW", "maxH", "fixW", "fixH", "bankW", "bankH" }
C.MS_RING = 3
local function copyValue(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = x end
	return t
end
local function same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in pairs(a) do if b[k] ~= v then return false end end
	for k, v in pairs(b) do if a[k] ~= v then return false end end
	return true
end
-- The window's own menu: Y on its toolbar (a button above the list, or the search box)
function C:WindowMenu(view, btn)
	if not (view and ns.ShowMenu) then return nil end
	local items = {
		{ text = view.isBank and L["Bank"] or L["Bags"], title = true },
		{ text = C.MS_MENU, onClick = function() C:MoveSizeStart(view) end },
		{ text = C.MS_LOCK, checked = ns:WindowsLocked(), onClick = function() ns:Set("lockWindows", not ns:WindowsLocked()) end },
		{ text = C.MS_SETTINGS, onClick = function() if ns.SettingsPanel and ns.SettingsPanel.Open then ns.SettingsPanel:Open("window") end end },
	}
	-- (2.5.0-beta15, Shweep: "anything else we may have missed?") what only a right-click did: Clean Up (the bag icon's,
	-- with the broom hidden), and the game's sorting choices for each bag (the broom's)
	-- (2.6.0-beta7, the self-audit, finding 2) the bank's only while it shows your own
	if view.CleanUp and ((view.isBank and not (view.Owner and view:Owner())) or (not view.isBank and not (ns.ui.owner or ns.ui.global))) then
		table.insert(items, 2, { text = view.isBank and C.CLEAN_UP_BANK or C.CLEAN_UP_BAGS, onClick = function() view:CleanUp() end })
	end
	local BS = ns.BagSorting
	if not view.isBank and BS and BS.ListMenu and BS.Available and BS:Available() and BS.Bags and #BS:Bags() > 0 then
		table.insert(items, 3, { text = C.BAG_SORTING, gap = true, onClick = function() BS:ListMenu(btn or view.frame) end })
	end
	ns.ShowMenu(items, btn or view.frame)
	return ns.menuFrame and ns.menuFrame:IsShown() and ns.menuFrame or nil
end
C.CLEAN_UP_BAGS, C.CLEAN_UP_BANK, C.BAG_SORTING = L["Clean Up Bags"], L["Clean Up Bank"], L["Bag Sorting..."]
-- Whether the mode is on (for one window, when given)
function C:MovingSizing(view)
	local ms = self.moveSize
	return (ms ~= nil and (view == nil or ms.view == view)) and true or false
end
-- opts: fromSetup (Quick Setup or Settings started it: the controller stays there; the bags open for it if closed and
-- close again after), onEnd (called when it ends), doneWord (A's word in its strip: Quick Setup's "Back to Quick Setup";
-- else Done. 2.5.0-beta25, Shweep: from Settings "it says Back to Quick Setup instread of Done")
function C:MoveSizeStart(view, opts)
	opts = opts or {}
	view = view or (ns.Window and ns.Window.main)
	if not (view and self.enabled) or self.moveSize then return false end
	if self:Locked() then
		if UIErrorsFrame and UIErrorsFrame.AddMessage then UIErrorsFrame:AddMessage(C.COMBAT_ERROR, 1, 0.1, 0.1) end
		return false
	end
	if ns:WindowsLocked() and not opts.unlocked then
		local again = {}
		for k, v in pairs(opts) do again[k] = v end
		again.unlocked = true
		if ns.Confirm then
			ns.Confirm(view.frame, C.MS_LOCKED, function() ns:Set("lockWindows", false); C:MoveSizeStart(view, again) end)
			return false
		end
		return false
	end
	local opened = false
	if not view.frame:IsShown() then
		view.ctlNoFocus = opts.fromSetup and true or nil   -- (opened for the mode: the controller stays where it is)
		view:Show()
		opened = view.frame:IsShown()
		if not opened then view.ctlNoFocus = nil; return false end
	end
	-- (2.5.0-beta20) placed for real: a nudge aside for Quick Setup's showing ends
	if view.asideX then view.asideX = nil; if view.ApplySize then view:ApplySize() end end
	local saved = {}
	for _, k in ipairs(C.MS_KEYS) do saved[k] = copyValue(ns.db[k]) end
	local gw, gh = view.GlobalSize and view:GlobalSize()
	self.moveSize = { view = view, mode = "move", saved = saved, global = gw and { gw, gh } or nil, opened = opened,
		fromSetup = opts.fromSetup, onEnd = opts.onEnd, doneWord = opts.doneWord }
	self:UnbindKeys(view)
	self:HidePrompts(view)
	self:MoveSizeBind()
	self:MoveSizeShow()
	self:CatcherRefresh()
	return true
end
-- The gold ring round the window, its line (what's being set), and its strip
function C:MoveSizeFrames(view)
	if view.ctlMove then return view.ctlMove end
	local f = view.frame
	local h = CreateFrame("Frame", view.isBank and "BagSmithBankMove" or "BagSmithBagsMove", f, "BackdropTemplate")
	h:SetPoint("TOPLEFT", f, "TOPLEFT", -C.MS_RING, C.MS_RING); h:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", C.MS_RING, -C.MS_RING)
	if h.SetBackdrop then h:SetBackdrop({ edgeFile = WHITE8, edgeSize = 2 }) end
	if h.SetFrameLevel and f.GetFrameLevel then h:SetFrameLevel((f:GetFrameLevel() or 1) + 40) end
	h.ctlStripKind = "move"
	h.label = CreateFrame("Frame", nil, h, "BackdropTemplate")
	-- (2.5.0-beta14, Shweep on beta13, screenshots of both looks: "can't see everything") in the middle of the window, over
	-- everything: at its top, Classic's title art covered it and Modern's character menu sat on it
	h.label:SetPoint("CENTER", f, "CENTER", 0, 0)
	if h.label.SetFrameStrata then h.label:SetFrameStrata("FULLSCREEN_DIALOG") end
	h.label:SetHeight(26)
	if h.label.SetBackdrop then h.label:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 }) end
	if h.label.SetBackdropColor then h.label:SetBackdropColor(0.043, 0.035, 0.027, 0.92) end
	h.label.text = h.label:CreateFontString(nil, "OVERLAY")
	kbFont(h.label.text, 14, true)
	h.label.text:SetPoint("CENTER")
	h:Hide()
	view.ctlMove = h
	return h
end
function C:MoveSizeShow()
	local ms = self.moveSize
	if not ms then return end
	local h = self:MoveSizeFrames(ms.view)
	local g = self:KeyGold()
	if h.SetBackdropBorderColor then h:SetBackdropBorderColor(g[1], g[2], g[3], 1) end
	if h.label.SetBackdropBorderColor then h.label:SetBackdropBorderColor(g[1], g[2], g[3], 1) end
	h.label.text:SetTextColor(g[1], g[2], g[3])
	h:Show()
	self:MoveSizeLabel()
	self:ShowStrip(h)
end
-- What the line says: the size as it's set (sizing), else how to move it
function C:MoveSizeText()
	local ms = self.moveSize
	if not ms then return "" end
	if ms.mode ~= "size" then return C.MS_MOVING end
	local view, db = ms.view, ns.db
	if view.isBank then return L["%d wide and %d tall"]:format(tonumber(db.bankW) or 0, tonumber(db.bankH) or 0) end
	local gw, gh = view.GlobalSize and view:GlobalSize()
	if gw then return L["%d wide and %d tall"]:format(gw, gh) end
	local P = ns.SettingsPanel
	if P and P.SizeSummary then local ok, t = pcall(P.SizeSummary, db); if ok and t then return t end end
	return ""
end
function C:MoveSizeLabel()
	local ms = self.moveSize
	local h = ms and ms.view.ctlMove
	if not h then return end
	local t = self:MoveSizeText()
	h.label.text:SetText(t)
	local w = (h.label.text.GetStringWidth and h.label.text:GetStringWidth()) or 0
	h.label:SetWidth(math.max(120, w + 24))
	self:RefreshStrip(h)
end
-- Y: moving or sizing
function C:MoveSizeMode()
	local ms = self.moveSize
	if not ms then return end
	self:MoveSizeRelease()
	ms.mode = ms.mode == "size" and "move" or "size"
	self:MoveSizeLabel()
end
-- One step of the D-pad. Moving: the window by n steps, kept on the screen; sizing: its size settings.
function C:MoveSizeStep(dir, n)
	local ms = self.moveSize
	if not (ms and dir) then return false end
	if ms.mode == "size" then return self:MoveSizeResize(dir) end
	local d = C.MS_MOVE_STEP * (n or 1)
	local dx = (dir == "RIGHT" and d) or (dir == "LEFT" and -d) or 0
	local dy = (dir == "UP" and d) or (dir == "DOWN" and -d) or 0
	return self:MoveSizeMove(dx, dy)
end
function C:MoveSizeMove(dx, dy)
	local ms = self.moveSize
	local view = ms and ms.view
	if not view then return false end
	local f = view.frame
	local left, B, W, H = f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight()
	if not (left and B and W and H) then return false end
	local s = (f.GetEffectiveScale and f:GetEffectiveScale()) or 1
	local us = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
	local UW, UH = UIParent:GetWidth() * us / s, UIParent:GetHeight() * us / s
	local nl = math.max(0, math.min(UW - W, left + dx))
	local nb = math.max(0, math.min(UH - H, B + dy))
	if math.abs(nl - left) < 0.5 and math.abs(nb - B) < 0.5 then return false end
	f:ClearAllPoints()
	f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", nl, nb)
	-- saved from the corner its saved place uses (it grows from the same corner as before), as a resize saves it; Auto
	-- Height's lowering for now is not part of the place
	if view.SaveSizedPosition then view:SaveSizedPosition() end
	local drop = view.isMain and view.autoDrop or 0
	local p = ns.db[view.isBank and "bankPoint" or "point"]
	if drop and drop > 0 and type(p) == "table" and tostring(p[1]):find("BOTTOM") then p[5] = p[5] + drop end
	if ns.RepositionPanels then ns:RepositionPanels() end
	ms.changed = true
	return true
end
-- Sizing: right / left wider or narrower, up / down taller or shorter, in the window's own settings
local function clampTo(v, lo, hi) return math.max(lo, math.min(hi, v)) end
function C:MoveSizeResize(dir)
	local ms = self.moveSize
	local view = ms and ms.view
	if not view then return false end
	local db = ns.db
	local wide = (dir == "RIGHT" and 1) or (dir == "LEFT" and -1) or 0
	local tall = (dir == "UP" and 1) or (dir == "DOWN" and -1) or 0
	local S = C.MS_SIZE_STEP
	local key, value
	if view.isBank then
		if wide ~= 0 then key, value = "bankW", clampTo((db.bankW or 620) + wide * S, math.max(500, view.minWidth or 500), 1400)
		else key, value = "bankH", clampTo((db.bankH or 520) + tall * S, 300, 1200) end
	elseif view.GlobalSize and view:GlobalSize() then
		local G = ns.Inventory:Settings()
		local gw, gh = view:GlobalSize()
		if wide ~= 0 then G.w = clampTo(gw + wide * S, view.minWidth or 440, 1400) else G.h = clampTo(gh + tall * S, 300, 1200) end
		if G.w == gw and (G.h or gh) == gh then return false end
		view:ApplySize(); view:Refresh(true)
		ms.changed = true
		self:MoveSizeLabel()
		return true
	elseif db.sizeMode == "auto" then
		if wide ~= 0 then
			if db.autoWidth then
				if not (ns.View and ns.View.IconsAcross and ns.View.FewestAcross) then return false end
				key, value = "iconsAcross", clampTo(ns.View.IconsAcross() + wide, math.max(8, ns.View.FewestAcross()), 40)
			else
				local least = (view.MinWidthNow and view:MinWidthNow()) or 440
				key, value = "maxW", clampTo((db.maxW or 680) + wide * S, math.max(440, least), 1400)
			end
		else
			if db.autoHeight then return false end   -- as tall as needed: nothing to set
			key, value = "maxH", clampTo((db.maxH or 720) + tall * S, 300, 1200)
		end
	else
		if wide ~= 0 then
			local least = (view.MinWidthNow and view:MinWidthNow()) or 440
			key, value = "fixW", clampTo((db.fixW or 620) + wide * S, math.max(440, least), 1400)
		else key, value = "fixH", clampTo((db.fixH or 560) + tall * S, 300, 1200) end
	end
	if not key or db[key] == value then return false end
	self:MoveSizeSet(view, key, value)
	ms.changed = true
	self:MoveSizeLabel()
	return true
end
-- A size or place set: the bags' through their settings (the window and Settings follow), the bank's straight to it
function C:MoveSizeSet(view, key, value)
	if view.isBank then
		ns:Set(key, value, true)
		view:ApplySize()
		if key ~= "bankPoint" then view:Refresh(true) end
	else
		ns:Set(key, value)
	end
end
-- X: the default place (moving) or size (sizing)
function C:MoveSizeReset()
	local ms = self.moveSize
	local view = ms and ms.view
	if not view then return false end
	self:MoveSizeRelease()
	local D = ns.DEFAULTS or {}
	if ms.mode == "size" then
		if view.isBank then
			ns:Set("bankW", D.bankW, true); self:MoveSizeSet(view, "bankH", D.bankH)
		elseif view.GlobalSize and view:GlobalSize() then
			local G = ns.Inventory:Settings(); G.w, G.h = nil, nil
			view:ApplySize(); view:Refresh(true)
		elseif ns.db.sizeMode == "auto" then
			ns:Set("maxW", D.maxW, true); ns:Set("iconsAcross", D.iconsAcross, true); ns:Set("maxH", D.maxH)
		else
			ns:Set("fixW", D.fixW, true); ns:Set("fixH", D.fixH)
		end
	else
		local key = view.isBank and "bankPoint" or "point"
		self:MoveSizeSet(view, key, copyValue(D[key]))
		if ns.RepositionPanels then ns:RepositionPanels() end
	end
	ms.changed = true
	self:MoveSizeLabel()
	return true
end
-- A held D-pad press: a step at once, then more while it's held (moving: bigger steps the longer it's held)
function C:MoveSizePress(dir, down)
	if down == false then self:MoveSizeRelease(); return end
	local ms = self.moveSize
	if not ms then return end
	self:MoveSizeStep(dir, 1)
	if down == nil then return end
	local now = GetTime and GetTime() or 0
	ms.hold = { dir = dir, since = now, nextAt = now + C.MS_REPEAT_START }
	self.msTicker = self.msTicker or CreateFrame("Frame")
	self.msTicker:SetScript("OnUpdate", function() C:MoveSizeTick() end)
end
function C:MoveSizeHeldSteps(held)
	if held >= C.MS_FAST_4 then return 4 elseif held >= C.MS_FAST_2 then return 2 end
	return 1
end
function C:MoveSizeTick()
	local ms = self.moveSize
	local h = ms and ms.hold
	if not h then self:MoveSizeRelease(); return end
	local now = GetTime and GetTime() or 0
	if now < h.nextAt then return end
	local sizing = ms.mode == "size"
	h.nextAt = now + (sizing and C.MS_SIZE_EVERY or C.MS_REPEAT_EVERY)
	self:MoveSizeStep(h.dir, sizing and 1 or self:MoveSizeHeldSteps(now - h.since))
end
function C:MoveSizeRelease()
	if self.moveSize then self.moveSize.hold = nil end
	if self.msTicker then self.msTicker:SetScript("OnUpdate", nil) end
end
-- Key bindings of its own while it's on, under the catcher (a client that gives frames no controller presses)
C.MS_OWNER = "BagSmithMoveSizeKeys"
function C:MoveSizeButtons()
	if self.msButtonsMade then return end
	self.msButtonsMade = true
	self.msOwner = CreateFrame("Frame", C.MS_OWNER, UIParent)
	for key, dir in pairs(C.MS_DIRS) do
		local b = CreateFrame("Button", "BagSmithMoveSize" .. dir, UIParent)
		b:Hide()
		if b.RegisterForClicks then b:RegisterForClicks("AnyUp", "AnyDown") end
		b:SetScript("OnClick", function(_, _, down) C:MoveSizePress(dir, down) end)
	end
	for _, j in ipairs({ { "Done", function() C:MoveSizeEnd(true) end }, { "Back", function() C:MoveSizeEnd(false) end },
		{ "Reset", function() C:MoveSizeReset() end }, { "Mode", function() C:MoveSizeMode() end } }) do
		local b = CreateFrame("Button", "BagSmithMoveSize" .. j[1], UIParent)
		b:Hide()
		b:SetScript("OnClick", j[2])
	end
end
function C:MoveSizeBind()
	if not canBindKeys() or self:Locked() then return end
	self:MoveSizeButtons()
	local o = self.msOwner
	pcall(ClearOverrideBindings, o)
	for key, dir in pairs(C.MS_DIRS) do pcall(SetOverrideBindingClick, o, true, key, "BagSmithMoveSize" .. dir) end
	pcall(SetOverrideBindingClick, o, true, C.KEY_SELECT, "BagSmithMoveSizeDone")
	pcall(SetOverrideBindingClick, o, true, C.KEY_BACK, "BagSmithMoveSizeBack")
	pcall(SetOverrideBindingClick, o, true, C.KEY_USE, "BagSmithMoveSizeReset")
	pcall(SetOverrideBindingClick, o, true, C.KEY_MORE, "BagSmithMoveSizeMode")
	self.msBound = true
end
function C:MoveSizeUnbind()
	if not self.msBound then return end
	self.msBound = nil
	if self.msOwner and canBindKeys() and not self:Locked() then pcall(ClearOverrideBindings, self.msOwner) end
end
-- keep: A (true) keeps it all; B (false) puts back what was there when it started
function C:MoveSizeEnd(keep)
	local ms = self.moveSize
	if not ms then return false end
	self:MoveSizeRelease()
	self.moveSize = nil
	local view = ms.view
	if not keep then
		local db, back = ns.db, {}
		for _, k in ipairs(C.MS_KEYS) do if not same(db[k], ms.saved[k]) then back[#back + 1] = k end end
		if view.isBank then
			for _, k in ipairs(back) do ns:Set(k, copyValue(ms.saved[k]), true) end
			if #back > 0 then view:ApplySize(); view:Refresh(true) end
		else
			for i, k in ipairs(back) do ns:Set(k, copyValue(ms.saved[k]), i < #back) end   -- one redraw, on the last
		end
		if ms.global and ns.Inventory then
			local G = ns.Inventory:Settings()
			if G.w ~= ms.global[1] or G.h ~= ms.global[2] then G.w, G.h = ms.global[1], ms.global[2]; view:ApplySize(); view:Refresh(true) end
		end
		if ns.RepositionPanels then ns:RepositionPanels() end
	elseif ms.changed and not ms.onEnd and view.ShowSizeInSettings and not (view.GlobalSize and view:GlobalSize()) then
		view:ShowSizeInSettings()
	end
	local h = view.ctlMove
	if h then self:HideStrip(h); h:Hide() end
	self:MoveSizeUnbind()
	view.ctlNoFocus = nil
	if ms.opened and view.frame:IsShown() then view:Hide()
	elseif view.frame:IsShown() and self.enabled and not self:Locked() then
		local SN = nav()
		local active = SN and type(SN.GetActiveFrame) == "function" and SN:GetActiveFrame() or nil
		if active == view.frame or (active == nil and self.registered[view]) then self:BindKeys(view); self:ShowPrompts(view) end
	end
	-- (2.5.0-beta25, Shweep on beta24: "'Back to Quick Setup' (tied to A) ... doesn't seem to work", then "Ends, no
	-- Quick Setup") what comes next (Quick Setup back) once the press that ended it is let go: the catcher keeps that press
	-- to its end, so none of it reaches a window opening under it. An error there is shown (it was swallowed).
	if ms.onEnd then
		local function after()
			local ok, err = pcall(ms.onEnd, keep)
			if not ok and type(geterrorhandler) == "function" then geterrorhandler()(err) end
		end
		if self.shoulderKept and next(self.shoulderKept) then
			self.afterPress = after
			C_Timer.After(0.6, function() if C.afterPress == after then C.afterPress = nil; after() end end)   -- (never let go?)
		else
			after()
		end
	end
	self:CatcherRefresh()
	return true
end

------------------------------------------------------------------------
-- Bind to Action Bar (2.7.0-beta1): the chooser has the gamepad
------------------------------------------------------------------------
-- (Shweep: "let's make this 2.7 a special holiday surprise update for gamepad users") While the chooser is open
-- (Frames/BindBar.lua) every press is its own, as Move & Size's are: the window's keys and strip are put away, the
-- catcher keeps each press and hands it over (C:ShoulderUse, "bb"), and the same keys are bound to hidden buttons for
-- a client that gives frames no gamepad presses (a press the catcher kept never reaches them). The triggers are not
-- bound: the chooser reads them as they are held. When it closes the window has its keys and strip again.
--
-- (2.7.0-beta4, Shweep on beta3: "this doesn't 'feel' good / the main bag window is left in focus and the item selected
-- with tool tip, but you are now in the Bind Window and anything you press does actions there") The chooser was a mode
-- laid over the bags, as Move & Size is: the bags kept the game's focus, so its cursor stayed on the item with the
-- item's tooltip up, while every press went to the chooser. Now the chooser has the gamepad, as the game's own bind
-- screen has it (read in the game's UI code: its ActionBarEditFrame takes the focus from the window under it and gives
-- it back on closing, so that window shows no cursor and no tooltip meanwhile). BagSmith's is handed over the way its
-- other windows are (C:PopupOpened, the game's HandlePopupShown), lit as they are while it has the gamepad
-- (C:WindowFace), and marked as holding nothing to stop on (SmartNavigation_MarkFrameIgnored, which covers its children:
-- the Classic look's close button too): a window with nothing to select has the game hide its own cursor
-- (SmartNavigation.lua's SelectFirstButton: "If there is no button then hide the smart nav cursor"). The bags lose the
-- glow, the cursor and the tooltip for as long as it is open, and when it closes the game gives them the gamepad
-- back on the item it left. The presses are the chooser's as before (the catcher, and the keys as bindings).
-- Only the game's own calls for an addon's window are used: the flags its own screens set on themselves for this
-- (useCustomNavigation, disableFrameFocusPagingWhenFocused) are not on the list of keys an addon may set, and the game
-- reads them without a guard, so BagSmith sets neither.
--   f.ctlNoStops: nothing in it for the game's cursor (not linked, not followed)
--   f.ctlNoJump:  it keeps the triggers, so no window shows the game's LT / RT picture while it has the gamepad
--   f.ctlLostFocus: told when the game takes the gamepad from it while it is open (another window opened, or the
--                   player went back to their character): the chooser closes, with nothing changed
C.BB_OWNER = "BagSmithBindBarKeys"
function C:BindBarStart(view)
	if not (view and self.enabled) or self.bindBar or self.moveSize or self:Locked() then return false end
	self.bindBar = view
	self:UnbindKeys(view)
	self:HidePrompts(view)
	self:BindBarBind()
	self:CatcherRefresh()
	return true
end
-- The chooser, on the screen: the game is told (it takes the gamepad from the bags). True when it has it.
function C:BindBarShown(f)
	if not (f and self.enabled and self.bindBar and f.IsShown and f:IsShown()) or f.ctlOpen or self:Locked() then return false end
	f.ctlWindow = true
	if not f.ctlPassed and type(SmartNavigation_MarkFrameIgnored) == "function" then f.ctlPassed = pcall(SmartNavigation_MarkFrameIgnored, f) and true or nil end
	self:WindowFace(f)
	self:PopupOpened(f, nil)
	-- the item's tooltip goes with the game's cursor (its leaving runs the item's own OnLeave); a client that handed
	-- nothing over hides it here
	if GameTooltip and GameTooltip.Hide then pcall(GameTooltip.Hide, GameTooltip) end
	return self.popupFocus == f
end
-- Whether the chooser has the gamepad now (the game's focus is on it)
function C:BindBarHasGamepad(f)
	return (self.enabled and f ~= nil and f.ctlOpen and self.popupFocus == f) and true or false
end
function C:BindBarBind()
	if not canBindKeys() or self:Locked() then return end
	local B = ns.BindBar
	if not B then return end
	if not self.bbOwner then self.bbOwner, self.bbButtons = CreateFrame("Frame", C.BB_OWNER, UIParent), {} end
	pcall(ClearOverrideBindings, self.bbOwner)
	for i, key in ipairs(B:BoundKeys()) do
		local name = "BagSmithBindBarKey" .. i
		local b = self.bbButtons[i]
		if not b then
			b = CreateFrame("Button", name, UIParent)
			b:Hide()
			if b.RegisterForClicks then b:RegisterForClicks("AnyUp", "AnyDown") end
			b:SetScript("OnClick", function(btn, _, down) if down ~= false and ns.BindBar then ns.BindBar:Key(btn.bbKey, true) end end)
			self.bbButtons[i] = b
		end
		b.bbKey = key
		pcall(SetOverrideBindingClick, self.bbOwner, true, key, name)
	end
	self.bbBound = true
end
function C:BindBarUnbind()
	if not self.bbBound then return end
	self.bbBound = nil
	if self.bbOwner and canBindKeys() and not self:Locked() then pcall(ClearOverrideBindings, self.bbOwner) end
end
function C:BindBarEnd()
	local view = self.bindBar
	if not view then return false end
	self.bindBar = nil
	self:BindBarUnbind()
	if view.frame:IsShown() and self.enabled and not self:Locked() then
		local SN = nav()
		local active = SN and type(SN.GetActiveFrame) == "function" and SN:GetActiveFrame() or nil
		if active == view.frame or (active == nil and self.registered[view]) then self:BindKeys(view); self:ShowPrompts(view) end
	end
	self:CatcherRefresh()
	return true
end

------------------------------------------------------------------------
-- Button prompts (2.5.0-beta3): what the buttons do, under the window
------------------------------------------------------------------------
-- The game's own prompt strip, with its own pictures of the controller's buttons, showing only: Select, Use, More
-- Actions, the shoulders for the sections, Back or Close. None of them binds a key (the game's own handling, and
-- BagSmith's own bindings above, do the work), so the strip never changes the game's A and B. With the tabs hanging
-- below the window it sits under them (Shweep: a custom anchor), else under the window (or the tabs' handle).
C.PROMPT_GAP = 4
C.PROMPT_H = 40   -- (2.5.0-beta5) the strip's height, near enough: the room it needs under the window
C.SECTIONS_LABEL = L["Sections"]
-- (2.5.0-beta5, the plan's own words) Deposit on a bag item and Withdraw on a bank item while the bank is open; Open on
-- an item with loot in it; Read on one with words to read (the game's own words where it has them)
C.DEPOSIT, C.WITHDRAW = L["Deposit"], L["Withdraw"]
-- (2.5.0-beta6) holding an item: A puts it here (an empty slot, or the same item) or swaps it (another item), X puts it
-- down in a free slot, B puts it back where it came from
C.PUT_HERE, C.SWAP, C.PUT_DOWN, C.PUT_BACK = L["Put Here"], L["Swap"], L["Put Down"], L["Put Back"]
-- (2.5.0-beta9, Shweep: "should it maybe say drop split?", then "go with place split") a split you just made, in your
-- hand: X's word says so, since that's what it does with it (not "Drop": in the game that's getting rid of an item)
C.PLACE_SPLIT = L["Place Split"]
C.SHOW_CHARS, C.HIDE_CHARS = L["Show Characters"], L["Hide Characters"]   -- (2.5.0-beta14) Global Inventory's rows
C.PUT_IN_BAG = L["Put in Bag"]   -- (2.5.0-beta15) an item held over a bag slot
local function heldItem()
	if not (CursorHasItem and CursorHasItem()) then return nil end
	if type(GetCursorInfo) ~= "function" then return true end
	local kind, id = GetCursorInfo()   -- (both values: "a and f()" would keep only the first)
	return (kind == "item" and id) or true
end
local function useLabel()
	local held = heldItem()
	if held then
		local p = ns.splitPending
		return (p and held ~= true and p.itemID == held) and C.PLACE_SPLIT or C.PUT_DOWN
	end
	if MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown() then return CONTEXT_ACTION_LABEL_SELL or L["Sell"] end
	local SN = nav()
	local b = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	local W = ns.Window
	if W and W.bank and W.bank.frame and W.bank.frame:IsShown() then
		return (b and W.bank.frame and b.inView == W.bank) and C.WITHDRAW or C.DEPOSIT
	end
	local rec = b and b.rec
	local info = rec and rec.bag and rec.slot and C_Container and C_Container.GetContainerItemInfo and C_Container.GetContainerItemInfo(rec.bag, rec.slot)
	if info and info.hasLoot then return CONTEXT_ACTION_LABEL_OPEN or L["Open"] end
	if info and info.isReadable then return CONTEXT_ACTION_LABEL_READ or L["Read"] end
	local id = b and b.rec and b.rec.itemID
	local eq = (C_Item and C_Item.IsEquippableItem) or IsEquippableItem
	if id and type(eq) == "function" then
		local ok, yes = pcall(eq, id)
		if ok and yes then return CONTEXT_ACTION_LABEL_EQUIP or L["Equip"] end
	end
	return CONTEXT_ACTION_LABEL_USE or L["Use"]
end
C.UseLabel = useLabel
local function backLabel()
	if CursorHasItem and CursorHasItem() then return C.PUT_BACK end
	if C:GlobalRowsOf(C:CurrentButton()) then return C.HIDE_CHARS end   -- (2.5.0-beta14)
	return FRAME_ACTION_CLOSE or L["Close"]
end
C.BackLabel = backLabel
local function onItem()
	local SN = nav()
	local b = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	return C:ItemName(b) ~= nil
end
-- (2.5.0-beta5) More Actions on an item, a section header with a menu, or a tab
local function hasMore()
	local SN = nav()
	local b = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	return C:MoreKind(C.boundView, b) ~= nil
end
-- (2.5.0-beta5) Select on a section header says what it does there: Open a folded section, Close an open one
C.OPEN_SECTION, C.CLOSE_SECTION = L["Open"], L["Close"]
local function selectLabel()
	local SN = nav()
	local b = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	local view = C.boundView
	local held = heldItem()
	if held and b and b.rec then
		if b.rec.empty or (held ~= true and b.rec.itemID == held) then return C.PUT_HERE end
		return C.SWAP
	end
	-- (2.5.0-beta15) a bag slot while holding: a bag goes in (Put Here) or swaps with the one there (Swap); anything
	-- else goes into the bag there (Put in Bag)
	if held and b and b.bsBagSlot then
		local inv = b.inv or b.invID
		local worn = (b.bag == 0) or (inv and GetInventoryItemID and GetInventoryItemID("player", inv) ~= nil) or false
		local H = ns.SwapHint
		local isBag = held ~= true and H and H.IsBag and H.IsBag(held)
		if isBag and b.bag ~= 0 then return worn and C.SWAP or C.PUT_HERE end
		if worn then return C.PUT_IN_BAG end
	end
	-- (2.5.0-beta24) a Currency Drawer row: Pin or Unpin (in Global Inventory, a currency more than one character has:
	-- Show or Hide its characters)
	if b and b.bsDrawerWord and not held then return b.bsDrawerWord end   -- (2.5.0-beta25) Move Up, Move Down, Stop Tracking
	if b and b.bsDrawerRow and not held then
		if b.kids then return (ns.Drawer and ns.Drawer.open and ns.Drawer.open[b.key]) and C.HIDE_CHARS or C.SHOW_CHARS end
		if b.key and b.star and b.star:IsShown() and ns.Currency and ns.Currency.IsFavorite then
			return ns.Currency:IsFavorite(b.key) and C.CUR_UNPIN or C.CUR_PIN_WORD
		end
	end
	-- (2.5.0-beta14, Shweep: "what about global inventory rows with more character info") Global Inventory: A on an item
	-- more than one character has shows a row per character, and hides them again (on a character's row too)
	if b and b.rec and b.rec.globalKids then
		return (ns.ui and ns.ui.globalOpen and ns.ui.globalOpen[b.rec.itemID]) and C.HIDE_CHARS or C.SHOW_CHARS
	end
	if b and b.rec and b.rec.globalChild and C:GlobalRowsOf(b) then return C.HIDE_CHARS end
	if b and not b.rec and b.laneId ~= nil and view and view.CollapsedList then
		local ok, list = pcall(view.CollapsedList, view)
		if ok and type(list) == "table" then
			for _, id in ipairs(list) do if id == b.laneId then return C.OPEN_SECTION end end
			return C.CLOSE_SECTION
		end
	end
	return ACTION_LABEL_SELECT or L["Select"]
end
C.SelectLabel = selectLabel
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
		prompt(C.KEY_SELECT, "BagSmithSelectPrompt", selectLabel, clickable, always)
		prompt(C.KEY_USE, "BagSmithUsePrompt", useLabel, function() return C:Holding(view) or onItem() end, ifUsable)
		prompt(C.KEY_MORE, "BagSmithMoreActionsPrompt", CONTEXT_ACTION_LABEL_MORE_ACTIONS or L["More Actions"], function() return not heldItem() and hasMore() end, ifUsable)
		prompt({ C.KEY_PREV, C.KEY_NEXT }, "BagSmithSectionsPrompt", C.SECTIONS_LABEL, function() return #C:SectionHeads(view) > 0 end, ifUsable)
		-- (2.5.0-beta4) the triggers, when there's another window to move to (the bank, the bags, a vendor...)
		prompt({ C.KEY_PREV_WINDOW, C.KEY_NEXT_WINDOW }, "BagSmithWindowsPrompt", C.WINDOWS_LABEL, function() return C:OtherWindows() end, ifUsable)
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
	-- (2.5.0-beta5, asked on beta3) no room under the window for the strip (the window near the screen's bottom): above
	-- its top edge instead
	local point, relPoint = "TOPLEFT", "BOTTOMLEFT"
	local okB, bottom = pcall(rel.GetBottom, rel)
	if okB and bottom and bottom + y - C.PROMPT_H < 0 then rel, point, relPoint, y = f, "BOTTOMLEFT", "TOPLEFT", C.PROMPT_GAP end
	if view.ctlPromptsRel == rel and view.ctlPromptsY == y and view.ctlPromptsPoint == point then return end
	view.ctlPromptsRel, view.ctlPromptsY, view.ctlPromptsPoint = rel, y, point
	pcall(ft.SetCustomAnchor, ft, { SetPoint = function(_, region) region:SetPoint(point, rel, relPoint, 0, y) end })
	pcall(ft.ApplyInputLegendAttachment, ft)
end
function C:ShowPrompts(view)
	if not self.enabled or self:Locked() then return end
	if self:MovingSizing(view) then return end   -- (2.5.0-beta12) its own strip shows instead
	if self.bindBar then return end   -- (2.7.0-beta1) the chooser's strip shows instead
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
------------------------------------------------------------------------
-- Pop-ups' own button strips (2.5.0-beta10)
------------------------------------------------------------------------
-- (Shweep on beta9: "when in a Y menu, you lose sight of the button strip at bottom of bags to see what buttons do",
-- then "problem tho is dropdown also coverrs a good portion of bottom of bags most of the time"; after the mockup, "add
-- it to beta10") A pop-up that takes the controller from a window carries a strip of its own, the same kind as the
-- window's (the game's own prompt strip: its button pictures and words, no key bindings, so nothing about A or B
-- changes): joined to its bottom edge, or its top when there's no room below (the windows' own rule), so it moves with
-- the pop-up and nothing covers it. Each shows only what works where you are. The window's strip still hides meanwhile.
C.STRIP_AMOUNT, C.STRIP_TYPE, C.STRIP_DELETE, C.STRIP_SPACE, C.STRIP_CHANGE = L["Amount"], L["Type@keyboard"], L["Delete"], L["Space"], L["Change"]
C.STRIP_COMPLETE = L["Complete"]   -- (2.5.0-beta12) RB takes the first suggestion
C.STRIP_NAMES = { menu = "BagSmithMenuPrompts", ask = "BagSmithConfirmPrompts", basic = "BagSmithPopupPrompts", keys = "BagSmithKeyboardPrompts",
	picker = "BagSmithIconPickerPrompts" }
C.STRIP_PAGE = L["Page"]   -- (2.5.0-beta14) the icon picker's LB and RB
C.STRIP_USE_ICON = L["Use Icon"]   -- (2.5.0-beta14) and its X
local function selectWord() return ACTION_LABEL_SELECT or L["Select"] end
local function backWord() return BACK or L["Back"] end
function C:StripList(kind, f)
	local sel = { id = "Select", keys = C.KEY_SELECT, label = selectWord }
	local back = { id = "Back", keys = C.KEY_BACK, label = backWord }
	-- (2.5.0-beta19) the triggers, while there's another window to go to (as under the bags)
	local windows = { id = "Windows", keys = { C.KEY_PREV_WINDOW, C.KEY_NEXT_WINDOW }, label = C.WINDOWS_LABEL, cond = function() return C:OtherWindows() end }
	if kind == "window" then
		-- (2.5.0-beta19) one of BagSmith's windows: Back closes it, or does what the window says it does there
		local close = { id = "Back", keys = C.KEY_BACK, label = function()
			local word = f and f.ctlBackWord and f.ctlBackWord(f)
			return word or FRAME_ACTION_CLOSE or L["Close"]
		end }
		return { sel, windows, close }
	end
	if kind == "menu" then
		-- (2.5.0-beta17) in a row's list beside the menu, A's word is the list's own (Move to Section's: Move Here)
		local menuSel = { id = "Select", keys = C.KEY_SELECT, label = function()
			local m = C.menu
			local word = m and m.ctlInList and m.sub and m.sub.items and m.sub.items.selectWord
			return word or selectWord()
		end }
		return { menuSel, { id = "Amount", keys = { C.KEY_PREV, C.KEY_NEXT }, label = C.STRIP_AMOUNT, cond = function() return C.menuSplit ~= nil end }, back }
	elseif kind == "ask" then
		-- (2.8.0-beta3) Back does what the question's second button says ("Later")
		local function noWord() local q = ns.Popups and ns.Popups.confirm; return q and q.noWord or CANCEL or L["Cancel"] end
		return { sel, { id = "Cancel", keys = C.KEY_BACK, label = noWord } }
	elseif kind == "keys" then
		local function letters() return C.keyboard ~= nil and not C.keyboard.numbers end
		local function numbers() return C.keyboard ~= nil and C.keyboard.numbers and true or false end
		-- (2.5.0-beta31) on the Classic frame's X, Select closes the keyboard
		local function typeWord() return (C.kb and C.kb.onClose) and (FRAME_ACTION_CLOSE or L["Close"]) or C.STRIP_TYPE end
		return { { id = "Type", keys = C.KEY_SELECT, label = typeWord }, { id = "Delete", keys = C.KEY_USE, label = C.STRIP_DELETE },
			{ id = "Space", keys = C.KEY_MORE, label = C.STRIP_SPACE, cond = letters },
			{ id = "Change", keys = { C.KEY_PREV, C.KEY_NEXT }, label = C.STRIP_CHANGE, cond = numbers },
			{ id = "Complete", keys = C.KEY_NEXT, label = C.STRIP_COMPLETE, cond = function() return C:KeySuggested() end }, back }
	end
	if kind == "picker" then
		-- (2.5.0-beta14) the icon picker: LB and RB a page of icons, while there's more than one
		local function pages() local P = ns.IconPicker; return (P and P.MaxOffset and P:MaxOffset() > 0) and true or false end
		local function picked() local P = ns.IconPicker; return (P and P.selected ~= nil) and true or false end
		return { sel, { id = "Use", keys = C.KEY_USE, label = C.STRIP_USE_ICON, cond = picked },
			{ id = "Page", keys = { C.KEY_PREV, C.KEY_NEXT }, label = C.STRIP_PAGE, cond = pages }, windows, back }
	end
	if kind == "bindbar" then
		-- (2.7.0-beta1) Bind to Action Bar's chooser: what A, X, B and the shoulders do where it is (Frames/BindBar.lua)
		local B = ns.BindBar
		local function mode(m) return function() return B ~= nil and B.st ~= nil and B.st.mode == m end end
		return { { id = "Replace", keys = C.KEY_SELECT, label = B and B.WORDS.REPLACE or L["Replace"], cond = mode("ask") },
			{ id = "Done", keys = C.KEY_SELECT, label = B and B.WORDS.TO_BAGS or L["Back to Bags"], cond = mode("done") },
			{ id = "Undo", keys = C.KEY_USE, label = B and B.WORDS.UNDO or L["Undo"], cond = function() return B ~= nil and B:CanUndo() end },
			{ id = "Page", keys = { C.KEY_PREV, C.KEY_NEXT }, label = C.STRIP_PAGE, cond = mode("pick") },
			{ id = "Back", keys = C.KEY_BACK, label = function()
				if B and B.st and B.st.mode == "ask" then return B.WORDS.PICK_ANOTHER end
				return backWord()
			end, cond = function() return not (B ~= nil and B.st ~= nil and B.st.mode == "done") end } }
	end
	if kind == "move" then
		local function sizing() return C.moveSize ~= nil and C.moveSize.mode == "size" end
		return { { id = "Pad", keys = C.KEY_DPAD, label = function() return sizing() and C.MS_SIZE or C.MS_MOVE end },
			{ id = "Mode", keys = C.KEY_MORE, label = function() return sizing() and C.MS_MOVE or C.MS_SIZE end },
			{ id = "Reset", keys = C.KEY_USE, label = C.MS_RESET },
			{ id = "Done", keys = C.KEY_SELECT, label = function() return (C.moveSize and C.moveSize.doneWord) or C.MS_DONE end }, back }
	end
	return { sel, back }
end
-- One strip: the game's footer with prompts only (no function on any, so it never builds a binding group)
function C:MakeStrip(parent, name, list)
	local G = GamepadSharedUtility
	if not (G and type(G.CreatePromptedBindingFooter) == "function" and type(G.CreateExtensiblePromptedBinding) == "function") then return false end
	local VIS = PromptedBindingMixin and PromptedBindingMixin.VISIBILITY_TYPE or {}
	local always, ifUsable = VIS.ALWAYS or 1, VIS.ONLY_IF_USABLE or 2
	local ok, ft = pcall(function()
		local ft = G.CreatePromptedBindingFooter(parent, name)
		for _, e in ipairs(list) do
			local p = G.CreateExtensiblePromptedBinding(e.keys, name .. e.id)
			p:AddFooterBinding({ label = e.label, conditions = e.cond, visibilityType = e.cond and ifUsable or always })
			ft:AddPromptedBinding(p)
		end
		ft:Finalize()
		return ft
	end)
	return (ok and ft) or false
end
function C:PopupStrip(f)
	if f.ctlStrip ~= nil then return f.ctlStrip or nil end
	local kind = f.ctlStripKind
	if not kind then return nil end
	-- (2.5.0-beta19) named after its window; a window without a name of its own gets a numbered one
	local name = C.STRIP_NAMES[kind]
	if not name then
		local own = f.GetName and f:GetName()
		if type(own) ~= "string" or own == "" then C.stripCount = (C.stripCount or 0) + 1; own = "BagSmithWindow" .. C.stripCount end
		name = own .. "Prompts"
	end
	f.ctlStrip = self:MakeStrip(f, name, self:StripList(kind, f))
	return f.ctlStrip or nil
end
-- Under the frame, or over its top edge when there's no room below
function C:StripPlace(f)
	-- (2.5.0-beta17) under a menu's list while the choice is in it
	local under = f.ctlStripUnder
	if under and under.IsShown and under:IsShown() then f = under end
	local rel, point, relPoint, y = f, "TOPLEFT", "BOTTOMLEFT", -C.PROMPT_GAP
	local okB, bottom = pcall(f.GetBottom, f)
	if okB and bottom and bottom + y - C.PROMPT_H < 0 then point, relPoint, y = "BOTTOMLEFT", "TOPLEFT", C.PROMPT_GAP end
	return rel, point, relPoint, y
end
function C:ShowStrip(f)
	if not (f and self.enabled) or self:Locked() then return end
	local ft = self:PopupStrip(f)
	if not ft then return end
	local rel, point, relPoint, y = self:StripPlace(f)
	f.ctlStripAt = point
	pcall(ft.SetCustomAnchor, ft, { SetPoint = function(_, region) region:SetPoint(point, rel, relPoint, 0, y) end })
	pcall(ft.ApplyInputLegendAttachment, ft)
	if pcall(ft.ShowAndActivateBindings, ft) then f.ctlStripShown = true end
	pcall(ft.Refresh, ft)
end
function C:HideStrip(f)
	local ft = f and f.ctlStrip
	if not (ft and f.ctlStripShown) then return end
	f.ctlStripShown = nil
	pcall(ft.HideAndDeactivateBindings, ft)
end
function C:RefreshStrip(f)
	if f and f.ctlStripShown and f.ctlStrip then pcall(f.ctlStrip.Refresh, f.ctlStrip) end
end
-- view nil: every window's
function C:CursorChanged()
	local view = self.boundView
	if view and self.enabled and not self:Locked() then
		local SN = nav()
		self:BindUse(view, SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil)
	end
	self:RefreshPrompts()
end
function C:RefreshPrompts(view)
	for _, v in ipairs(view and { view } or self:Views()) do
		if v.ctlPromptsShown and v.ctlPrompts then pcall(v.ctlPrompts.Refresh, v.ctlPrompts) end
	end
end

------------------------------------------------------------------------
-- Keep the selection in view (the game's links don't scroll BagSmith's list)
------------------------------------------------------------------------
-- (2.5.0-beta29, Shweep on beta28: "if something is in recent when bags load first item in that section is selected but you
-- don't see the recent header above it", and "when you travel the bags by section once it gets to the last section
-- header you don't actually see what is in it") The choice's section comes with it: how "top", a section's name at the top
-- of the list area (a jump by section, C:JumpSection), as far as the list scrolls; otherwise just far enough, as before,
-- but up to an item in its section's first row its name comes into view too, and down onto a name its first row does.
local function sectionName(view, b)
	local lane = b.rec and b.inLane
	if lane == nil then return nil end
	for _, o in ipairs(view.used or {}) do
		if o ~= b and not o.rec and o.laneId == lane and o:IsShown() then return o end
	end
	return nil
end
local function firstRowBottom(view, name)
	local best, bottom
	for _, o in ipairs(view.used or {}) do
		if o.rec and o.inLane == name.laneId and o:IsShown() then
			local _, t, _, h = place(o)
			if t and (not best or t < best - 0.5) then best, bottom = t, t + h
			elseif t and best and math.abs(t - best) <= 0.5 then bottom = math.max(bottom, t + h) end
		end
	end
	return bottom
end
C.SectionName, C.FirstRowBottom = sectionName, firstRowBottom
function C:ScrollIntoView(view, btn, how)
	local sf = view.scroll
	if not (sf and btn and sf.GetVerticalScroll) then return end
	local _, rel = btn:GetPoint(1)
	if rel ~= view.child then return end
	local _, top, _, h = place(btn)
	if not top then return end
	local cur, visible = sf:GetVerticalScroll() or 0, sf:GetHeight() or 0
	local margin = 4
	local want
	if how == "top" then want = top - margin
	elseif top - margin < cur then
		want = top - margin
		-- (2.5.0-beta29) an item in its section's first row: its name too (the row starting right under it)
		local name = sectionName(view, btn)
		local nt, nh
		if name then local _; _, nt, _, nh = place(name) end   -- (all four: "a and f()" keeps only the first)
		if nt and top < nt + nh + h / 2 and top + h + margin - (nt - margin) <= visible then want = nt - margin end
	else
		if top + h + margin > cur + visible then want = top + h + margin - visible end
		-- (2.5.0-beta29) a section's name: its first row too, the name kept in view (also a name already in view with
		-- its first row cut off below it, as at the list's bottom edge)
		if not btn.rec and btn.laneId ~= nil then
			local rb = firstRowBottom(view, btn)
			if rb and rb + margin > cur + visible then want = math.min(math.max(want or cur, rb + margin - visible), top - margin) end
		end
	end
	if not want then return end
	local range = view.ScrollRange and view:ScrollRange() or want
	want = math.max(0, math.min(want, range or want))
	-- (2.5.0-beta4) a move the player made with the controller, as a wheel turn is: a redraw's second look back to where
	-- the list was (Frames/Scroll.lua, RestoreScroll) leaves it alone
	view.userScrollAt = GetTime and GetTime() or view.userScrollAt
	if view.SetScrollTagged then view:SetScrollTagged(want, "controller") else sf:SetVerticalScroll(want) end
	if view.SyncScrollBar then view:SyncScrollBar() end
end

------------------------------------------------------------------------
-- Combat, with a controller
------------------------------------------------------------------------
function C:CombatStarted()
	-- (2.5.0-beta3) the item menu first, while the game still takes the news (its window closes just after); (2.5.0-beta4)
	-- every pop-up handed over (a menu, the yes/no question, Filters), and A let go
	local open = {}
	for f in pairs(self.popups) do open[#open + 1] = f end
	for _, f in ipairs(open) do if f:IsShown() then f:Hide() end end
	self:UnbindMenuAction()
	-- (2.5.0-beta12) Move & Size ends with its window, which closes below (C:Hidden), before the fight's lock
	self:UnbindKeys()   -- (2.5.0-beta2) before the fight's lock: bindings can't be changed in it
	self:UnbindStop()
	self:EndPlace()   -- (2.5.0-beta18)
	self:CatcherRefresh()   -- (2.5.0-beta8) the catcher let go before the fight's lock too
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
	for f in pairs(self.pending) do self.pending[f] = nil; self:ForgetPopup(f) end
	for view in pairs(self.pendingHide) do
		if not view.frame:IsShown() then self:Unannounce(view) else self.pendingHide[view] = nil end
	end
	if not self.enabled then return end
	for _, view in ipairs(self:Views()) do
		if view.frame:IsShown() and not self.registered[view] then self:Announce(view) end
	end
	self:HandOverWindows()   -- (2.5.0-beta19) a window that opened in the fight (the Loot Helper, looting in combat)
end

------------------------------------------------------------------------
-- Controller mode on and off, live (the game's own callbacks)
------------------------------------------------------------------------
-- (2.5.0-beta12) Quick Setup's steps follow the Controller UI (Place Your Bags is there only with it on)
local function setupSteps()
	local QS = ns.QuickSetup
	if QS and QS.ControllerChanged then pcall(QS.ControllerChanged, QS) end
end
function C:Enable()
	self.enabled = true
	setupSteps()
	-- (2.7.3-beta1) BagSmith no longer opens Blizzard's bags itself (Core/Hooks.lua), so 2.7.0's stronger /reload line
	-- for that is gone: the buttons' own line is the one said
	if ns.Buttons and ns.Buttons.ControllerOn then ns.Buttons:ControllerOn() end   -- (2.5.0-beta9) the mouse's two fields stop
	if self:Locked() then return end   -- (announced when the fight ends)
	for _, view in ipairs(self:Views()) do
		if view.frame:IsShown() and not self.registered[view] then self:Announce(view) end
	end
	self:HandOverWindows()   -- (2.5.0-beta19) BagSmith's windows already open
end
function C:Disable()
	self:MoveSizeEnd(true)   -- (2.5.0-beta12)
	if self.bindBar and ns.BindBar then ns.BindBar:Close() end   -- (2.7.0-beta1)
	if self.kb and self.kb:IsShown() then self.kb:Hide() end   -- (2.5.0-beta10) the keyboard, and every pop-up's strip
	for f in pairs(self.popups) do self:HideStrip(f) end
	self:UnbindKeys()
	self:UnbindStop()
	self:EndPlace()   -- (2.5.0-beta18)
	for _, view in ipairs(self:Views()) do self:HidePrompts(view) end
	self:UnbindMenuAction()
	for f in pairs(self.popups) do f.ctlOpen = nil end
	self.popups, self.pending, self.popupFocus = {}, {}, nil
	self.enabled = false
	-- the game's frame manager and navigation forget everything themselves when controller mode goes off
	for view in pairs(self.registered) do self:ShowGlow(view, false) end
	self.registered, self.pendingHide = {}, {}
	self:CatcherRefresh()   -- (2.5.0-beta8)
	setupSteps()   -- (2.5.0-beta12)
end
function C:CompanionLoaded()
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	if type(loaded) ~= "function" then return false end
	local ok, yes = pcall(loaded, C.COMPANION)
	return ok and yes and true or false
end
------------------------------------------------------------------------
-- (2.5.0-beta6) /bs debug: where a refusal came from
------------------------------------------------------------------------
-- When the game refuses something ("Interface action failed because of an AddOn"), chat says where it came from with
-- /bs debug on: the lines of the game's code that led there, and the function when the game names one. The game's
-- message is watched only after it has run (hooksecurefunc, the safe way to watch a game function), and its own
-- events are only read, so the watch itself can't cause one. Off unless /bs debug is on; one report a second at most.
C.BLOCK_GAP = 1
C.BLOCK_LINES = 6
function C:WatchBlocks()
	if self.blocksWatched then return end
	self.blocksWatched = true
	if type(hooksecurefunc) == "function" and type(DisplayInterfaceActionBlockedMessage) == "function" then
		pcall(hooksecurefunc, "DisplayInterfaceActionBlockedMessage", function() C:BlockSeen() end)
	end
	ns:On("ADDON_ACTION_BLOCKED", function(addon, fn) C:BlockSeen(addon, fn) end)
	ns:On("ADDON_ACTION_FORBIDDEN", function(addon, fn) C:BlockSeen(addon, fn) end)
end
-- The game's own files and lines in a call stack, nearest first ("SmartNavigation.lua:661").
function C.StackPlaces(stack, most)
	local out = {}
	for line in tostring(stack or ""):gmatch("[^\n]+") do
		local file, num = line:match("([%w_%-]+%.lua)[\"%]]*:(%d+)")
		if file and #out < (most or C.BLOCK_LINES) then out[#out + 1] = file .. ":" .. num end
	end
	return out
end
function C:BlockSeen(addon, fn)
	if not (ns.db and ns.db.debug) then return end
	local now = GetTime and GetTime() or 0
	if self.lastBlockAt and now - self.lastBlockAt < C.BLOCK_GAP then return end
	self.lastBlockAt = now
	local places = C.StackPlaces(type(debugstack) == "function" and debugstack(2) or "")
	local what = fn and ("%s tried %s. "):format(tostring(addon or "An add-on"), tostring(fn)) or ""
	ns:Print("Blocked: %s%s", what, #places > 0 and table.concat(places, " < ") or L["(no trace)"])
end

-- (2.5.0-beta7) /bs taint: whether any of the game's controller, bag, character or player frame state was written by an
-- add-on (the game's own check, issecurevariable: it only reads), so a tester can name what marked the game's handling
-- as BagSmith's. The button the controller is on: only the game's own fields. The game's globals: only BagSmith's marks
-- (other add-ons' own globals are theirs to have). At most C.TAINT_MAX lines.
C.TAINT_MAX = 20
C.TAINT_BUTTON_KEYS = { "readable", "hasItem", "count", "bagID", "hasStackSplit", "SplitStack", "isBag", "itemLocation", "BattlepayItemTexture", "NewItemTexture", "buttonContext" }
-- (2.5.0-beta8) typed in chat, the chat box's own state is marked by the typing itself: from a macro it isn't
C.TAINT_MACRO = "Tip: run /bs taint from a macro; typed in chat, the chat box's own lines come from the typing."
C.TAINT_CLEAN = "Nothing in the game's gamepad, bag, character or player frame state was marked by an add-on."
function C:TaintTargets()
	local SN = nav()
	local G = GamepadSharedUtility
	local health
	if type(PlayerFrame_GetHealthBar) == "function" then local ok, h = pcall(PlayerFrame_GetHealthBar); if ok then health = h end end
	-- (2.5.0-beta8) first: the game's own bag window's button bar (it read BagSmith's item buttons on every click, beta7)
	-- and the character screen's, whose new key bindings showed the mark after it
	local bags, char = _G.ContainerFrameCombinedBags, CharacterFrame
	return {
		{ "the game's bag window's button bar", type(bags) == "table" and bags.gamepadFooter or nil, 1 },
		{ "the character screen's left button bar", type(char) == "table" and char.leftFooter or nil, 1 },
		{ "the character screen's right button bar", type(char) == "table" and char.rightFooter or nil, 1 },
		{ "SmartNavigation", SN, 2 },
		{ "FrameControlsManager", GamepadMode and GamepadMode.FrameControlsManager, 1 },
		{ "PopupHandler", GamepadMode and GamepadMode.PopupHandler, 1 },
		{ "InputBindingManager", G and G.InputBindingManager, 2 },
		{ "GamepadRadial", GamepadRadial, 1 },
		{ "CharacterFrame", CharacterFrame, 0 },
		{ "PaperDollFrame", PaperDollFrame, 0 },
		{ "PlayerFrame's health bar", health, 0 },
		{ "StackSplitFrame", StackSplitFrame, 0 },
		{ "MerchantFrame", MerchantFrame, 0 },
		{ "GameTooltip", GameTooltip, 0 },
	}
end
function C:TaintScan()
	local found, seen = {}, {}
	local check = issecurevariable
	if type(check) ~= "function" then return nil end
	local function add(label, owner)
		if #found < C.TAINT_MAX then found[#found + 1] = label .. " (" .. tostring(owner or "an add-on") .. ")" end
	end
	local function scan(label, t, depth)
		if type(t) ~= "table" or seen[t] or #found >= C.TAINT_MAX then return end
		seen[t] = true
		for k in pairs(t) do
			if #found >= C.TAINT_MAX then return end
			local kt = type(k)
			if kt == "string" or kt == "number" then
				local ok, secure, owner = pcall(check, t, k)
				if ok and secure == false then add(label .. "." .. tostring(k), owner) end
				if depth > 0 then
					local v = rawget(t, k)
					if type(v) == "table" then scan(label .. "." .. tostring(k), v, depth - 1) end
				end
			end
		end
	end
	local function buttonKeys(label, btn)
		if type(btn) ~= "table" then return end
		for _, k in ipairs(C.TAINT_BUTTON_KEYS) do
			if rawget(btn, k) ~= nil then
				local ok, secure, owner = pcall(check, btn, k)
				if ok and secure == false then add(label .. "." .. k, owner) end
			end
		end
	end
	local targets = self:TaintTargets()
	for i = 1, 3 do scan(targets[i][1], targets[i][2], targets[i][3]) end
	-- (2.5.0-beta8) one of BagSmith's own item buttons (the game's item button): none of the game's fields written on it
	local B = ns.Buttons
	for _, b in ipairs(B and B.all or {}) do
		if b.IsShown and b:IsShown() then buttonKeys("a BagSmith item button", b); break end
	end
	for i = 4, #targets do scan(targets[i][1], targets[i][2], targets[i][3]) end
	local SN = nav()
	local btn = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	buttonKeys("the chosen button", btn)
	for k in pairs(_G) do
		if #found >= C.TAINT_MAX then break end
		if type(k) == "string" and not k:find("^BagSmith") and not k:find("^SLASH_BAGSMITH") and not k:find("^BINDING_") then
			local ok, secure, owner = pcall(check, k)
			if ok and secure == false and owner == "BagSmith" then add("_G." .. k, owner) end
		end
	end
	return found
end
function C:TaintReport()
	local found = self:TaintScan()
	if not found then ns:Print(L["This game client can't check that."]); return end
	if #found == 0 then ns:Print(C.TAINT_CLEAN); return end
	ns:Print("Marked by an add-on (%d%s):", #found, #found >= C.TAINT_MAX and ", the first ones" or "")   -- english: support output, the same in every language
	for _, line in ipairs(found) do ns:Print("  %s", line) end
	ns:Print(C.TAINT_MACRO)
end

function C:Start()
	if self.started then return end
	self.started = true
	self:WatchBlocks()
	self:Catcher()   -- (2.5.0-beta8) made once, at the start, never inside a window the game's navigation is reading
	-- (the Gamepad companion, retired: still turned on, it keeps the controller, and the player is told once)
	if self:CompanionLoaded() then
		self.standingAside = true
		if BagSmithDB and not BagSmithDB.companionRetiredNoted then
			BagSmithDB.companionRetiredNoted = true
			ns:Print(C.COMPANION_NOTE)
		end
		return
	end
	for _, view in ipairs(self:Views()) do self:AddView(view) end
	ns:OnSignal("VIEW_LAYOUT", function(view)
		if not (C.enabled and C.registered[view]) then return end
		ns:NextFrame("controller:link:" .. tostring(view.name), function() C:Link(view) end)
	end)
	ns:On("PLAYER_REGEN_DISABLED", function() C:CombatStarted() end)
	-- (2.5.0-beta3) B's prompt says Back while you hold an item, Close otherwise
	-- (2.5.0-beta6) an item picked up or put down: Use becomes Put Down (and back), and the prompts say so
	ns:On("CURSOR_CHANGED", function() C:CursorChanged() end)
	ns:On("CURSOR_UPDATE", function() C:CursorChanged() end)
	-- (2.5.0-beta7) a spell starts or stops waiting; (2.5.0-beta18) and whether X started it, for an item put down
	ns:On("CURRENT_SPELL_CAST_CHANGED", function() C:SpellWaitChanged(); C:TargetingChanged() end)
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
