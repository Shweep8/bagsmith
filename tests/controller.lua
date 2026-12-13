-- (2.5.0-beta1) A stand-in for the game's Controller UI, as the client's own UI code (1.60.1) has it: InputUtil's
-- controller-mode check and its switch callbacks, the frame manager (GamepadMode.FrameControlsManager), the navigation
-- (SmartNavigation) and its link setters. It records what BagSmith tells the game, and lets a set switch controller
-- mode, select a button, press B, and fight. Load it before BagSmith:
--   local pad = dofile("tests/controller.lua")(M, { on = true })
-- Nothing here runs unless a set loads it: without it the client has no controller system, as most sets assume.
return function(M, opts)
	opts = opts or {}
	-- { uninstall = true }: none of the game's controller pieces (an older client), and none left from an earlier boot
	if opts.uninstall then
		for _, k in ipairs({ "InputUtil", "GamepadMode", "SmartNavigation", "SMART_NAV_INPUT_DIRECTION", "SmartNavigation_AddJumpNavigationOverride", "SetOverrideBindingClick", "SetOverrideBinding", "ClearOverrideBindings",
			"SmartNavigation_ClearJumpNavigationOverridesInDirection", "SmartNavigation_ClearJumpNavigationOverrides", "SmartNavigation_MarkFrameIgnored",
			"SmartNavigation_ClearIgnoreStatus", "SmartNavigation_IsCurrentButtonClickable", "GamepadSharedUtility", "PromptedBindingMixin",
			"SpellIsTargeting", "SpellStopTargeting", "SpellCanTargetItem" }) do _G[k] = nil end
		return nil
	end
	local pad = { on = opts.on and true or false, shown = {}, focused = nil, calls = {}, current = nil, active = nil, refreshes = 0 }
	local subs = {}
	local function log(s) pad.calls[#pad.calls + 1] = s end
	_G.SMART_NAV_INPUT_DIRECTION = { UP = "up", DOWN = "down", LEFT = "left", RIGHT = "right" }
	_G.InputUtil = {
		IsGamepadUIEnabled = function() return pad.on end,
		RegisterForInterfaceTransitions = function(sub) subs[sub] = subs[sub] or {} end,
		RegisterGamepadInit = function(sub, cb) subs[sub].init = cb; if pad.on then cb() end end,
		RegisterGamepadUninit = function(sub, cb) subs[sub].uninit = cb end,
		RegisterGamepadSetup = function(sub, cb) subs[sub].setup = cb; if pad.on then cb() end end,
	}
	-- the switch in the game's settings: the manager and navigation forget everything, then each subscriber's callback
	function pad.switch(on)
		if pad.on == on then return end
		pad.on = on
		pad.shown, pad.focused, pad.current, pad.active = {}, nil, nil, nil
		pad.focusedIdle = nil
		for _, s in pairs(subs) do
			if on then if s.init then s.init() end else if s.uninit then s.uninit() end end
		end
	end
	local function blocked(what) if InCombatLockdown() then log("BLOCKED " .. what); return true end end
	local FCM = { isUIFocused = false }
	FCM.shownFrames = pad.shown
	-- (2.5.0-beta25) the game's own field for the window with the focus (C:TakeFocus reads it)
	-- (2.5.0-beta29) and, as the game's, the first window shown while the game is off its windows after a window marked
	-- to return to player control closed (pad.focusedIdle)
	setmetatable(FCM, { __index = function(_, k) if k == "focusedFrame" then return pad.focused or (not rawget(FCM, "isUIFocused") and pad.focusedIdle) or nil end end })
	-- (2.5.0-beta3) the selection each window had when another took the focus: it gets it back on its return
	pad.lastButton = setmetatable({}, { __mode = "k" })
	pad.popupReturn = setmetatable({}, { __mode = "k" })
	function FCM:FrameShown(frame, isPopup, shouldFocus)
		if blocked("FrameShown") or not pad.on then return end
		for _, f in ipairs(pad.shown) do if f == frame then return false end end
		pad.shown[#pad.shown + 1] = frame
		FCM.shownFrames = pad.shown
		log("shown " .. tostring(frame.GetName and frame:GetName() or frame) .. (shouldFocus == false and " nofocus" or "") .. (isPopup and " popup" or ""))
		if shouldFocus ~= false then
			if pad.focused and pad.focused.EndFocus then pad.focused:EndFocus() end
			if pad.active then pad.lastButton[pad.active] = pad.current end
			pad.current = nil
			pad.focused = frame; FCM.isUIFocused = true; pad.active = frame
			pad.focusedIdle = nil
			if pad.panelCb and pad.panelCb[frame] then pad.panelCb[frame]({}) end
			if frame.StartFocus then frame:StartFocus() end
		elseif not FCM.isUIFocused then FCM.isUIFocused = true end
		return true
	end
	function FCM:FrameHidden(frame)
		if blocked("FrameHidden") then return end
		local was = false
		for i, f in ipairs(pad.shown) do if f == frame then table.remove(pad.shown, i); was = true; log("hidden " .. tostring(frame.GetName and frame:GetName() or frame)) break end end
		local ret = pad.popupReturn[frame]
		pad.popupReturn[frame] = nil
		if was and pad.focused == frame then
			if frame.EndFocus and not pad.skipEndFocus then frame:EndFocus() end
			-- a pop-up gives the focus back to the window it came from, still shown; else the first window shown
			local back
			for _, f in ipairs(pad.shown) do if f == ret then back = ret end end
			pad.focused, pad.active, pad.current = nil, nil, nil
			back = back or pad.shown[1]
			-- (2.5.0-beta29) a window marked to return to player control (the game's loot window): the game leaves its
			-- windows, focusedFrame the first shown but nothing focused (the game's FrameHidden, SetUIFocusState(false))
			if frame.returnToPlayerControl then
				pad.focusedIdle = back
				FCM.isUIFocused = false
				back = nil
				pad.returnedToPlayer = true
				return
			end
			if back then
				pad.focused, pad.active, FCM.isUIFocused = back, back, true
				pad.current = pad.lastButton[back]
				if back.StartFocus then back:StartFocus() end
			else
				FCM.isUIFocused = false
			end
		end
	end
	-- (2.5.0-beta3) pop-ups: they take the focus, and give it back to the window focused before them when they go
	function FCM:HandlePopupShown(popup)
		if blocked("HandlePopupShown") then return end
		local ret = pad.focused
		if FCM:FrameShown(popup, true) then pad.popupReturn[popup] = ret end
	end
	function FCM:HandlePopupHide(popup) if blocked("HandlePopupHide") then return end FCM:FrameHidden(popup) end
	-- (2.5.0-beta19) LT / RT, as the game's FrameControlsManager (FocusPreviousFrame / FocusNextFrame): every window shown,
	-- pop-ups too, ordered left to right by centre (FrameLessThanCmp; the same x: the higher first), one step, no wrap
	function pad.ordered()
		local list = {}
		for _, f in ipairs(pad.shown) do list[#list + 1] = f end
		local function centre(f)
			local ok, x, y = pcall(f.GetCenter, f)
			return (ok and x) or 0, (ok and y) or 0
		end
		table.sort(list, function(a, b)
			local ax, ay = centre(a)
			local bx, by = centre(b)
			if ax == bx then return ay > by end
			return ax < bx
		end)
		return list
	end
	local function indexIn(list, f) for i, x in ipairs(list) do if x == f then return i end end end
	-- the game's RefreshJumpHints: every window's hints off, then "LT" on the window left of the focused one and "RT" on
	-- the one right of it (only those that have the calls)
	function pad.refreshHints()
		local list = pad.ordered()
		for _, f in ipairs(list) do
			for _, m in ipairs({ "HideLeftJumpHint", "HideRightJumpHint", "HideFocusJumpHint" }) do if f[m] then f[m](f) end end
		end
		local i = indexIn(list, pad.focused)
		if not i then return end
		local prev, nxt = list[i - 1], list[i + 1]
		if prev and prev.ShowLeftJumpHint then prev:ShowLeftJumpHint() end
		if nxt and nxt.ShowRightJumpHint then nxt:ShowRightJumpHint() end
	end
	function pad.trigger(dir)
		if InCombatLockdown() then return false end
		local list = pad.ordered()
		local i = indexIn(list, pad.focused)
		if not i then return false end
		local to = list[dir == "right" and i + 1 or i - 1]
		if not to then return false end
		if pad.focused.EndFocus then pad.focused:EndFocus() end
		if pad.active then pad.lastButton[pad.active] = pad.current end
		pad.focused, pad.active, FCM.isUIFocused = to, to, true
		pad.current = pad.lastButton[to]
		if to.StartFocus then to:StartFocus() end
		pad.refreshHints()
		return true
	end
	_G.GamepadMode = { FrameControlsManager = FCM }
	pad.fcm = FCM
	pad.panelCb = {}
	local SN = {}
	function SN:SetSmartNavPanelInfoAddedCallback(frame, cb) if blocked("PanelInfoCallback") then return end pad.panelCb[frame] = cb end
	function SN:RefreshButtonGroups(frame) if blocked("RefreshButtonGroups") then return end pad.refreshes = pad.refreshes + 1; log("refresh " .. tostring(frame.GetName and frame:GetName() or frame)) end
	function SN:SetTargetButtonForFrame(frame, btn) if blocked("SetTargetButtonForFrame") then return end pad.target = btn; if pad.active == frame then pad.current = btn end end
	function SN:GetCurrentButton() return pad.current end
	-- (2.5.0-beta15) the scroll frame the right stick scrolls in each window (SmartNavigation.lua's SetScrollFrameForFrame)
	pad.scrollFor = setmetatable({}, { __mode = "k" })
	function SN:SetScrollFrameForFrame(frame, sf) if blocked("SetScrollFrameForFrame") then return end pad.scrollFor[frame] = sf end
	function SN:GetActiveFrame() return pad.active end
	function SN:HandlePanelClose(frame)
		pad.panelsClosed = (pad.panelsClosed or 0) + 1
		pad.lastButton[frame] = nil
		if pad.active == frame then pad.active = nil; pad.current = nil end
	end
	_G.SmartNavigation = SN
	pad.sn = SN
	-- links, stored where the game keeps them (on the button, through its secure helper): here a table of our own
	pad.links = setmetatable({}, { __mode = "k" })
	pad.setCalls = 0
	_G.SmartNavigation_AddJumpNavigationOverride = function(b, dir, target)
		if blocked("AddJumpNavigationOverride") then return end
		pad.setCalls = pad.setCalls + 1
		pad.links[b] = pad.links[b] or {}; pad.links[b][dir] = target
	end
	_G.SmartNavigation_ClearJumpNavigationOverridesInDirection = function(b, dir)
		if blocked("ClearJumpNavigationOverridesInDirection") then return end
		pad.setCalls = pad.setCalls + 1
		if pad.links[b] then pad.links[b][dir] = nil end
	end
	_G.SmartNavigation_ClearJumpNavigationOverrides = function(b) if blocked("ClearJumpNavigationOverrides") then return end pad.links[b] = nil end
	pad.ignored = {}
	-- (2.5.0-beta6) and the flag the game's helper sets on the frame (its navigation reads it, the frame's children too)
	-- (2.5.0-beta14) and, as the game's, passed over alone (dontPropagate: its children still stops)
	_G.SmartNavigation_MarkFrameIgnored = function(f, dontPropagate)
		pad.ignored[f] = true
		if dontPropagate then f.smartNavigationIgnoredDontPropagate = true else f.smartNavigationIgnored = true end
	end
	_G.SmartNavigation_ClearIgnoreStatus = function(f) pad.ignored[f] = nil; f.smartNavigationIgnored = nil; f.smartNavigationIgnoredDontPropagate = nil end
	_G.SmartNavigation_IsCurrentButtonClickable = function() return pad.current ~= nil end
	-- where a direction goes from a button
	-- (2.5.0-beta25) a way round is a function the game calls when the press is made (C:WrapLink): its answer, as the
	-- game would have it. Other functions (a press that scrolls or opens something) stay as they are, for their sets.
	-- (2.5.0-beta34) and a way into the list decided when pressed (C:IntoList): the same
	function pad.isWrap(o)
		local C = M.addon and M.addon.Controller
		return type(o) == "function" and C and ((C.wrapFns and C.wrapFns[o]) or (C.intoFns and C.intoFns[o])) or false
	end
	function pad.go(b, dir)
		local o = pad.links[b] and pad.links[b][dir] or nil
		if pad.isWrap(o) then o = o() end
		return o
	end
	-- the game selects a button (focus moves there): the panel's own select handler runs
	function pad.select(frame, b)
		pad.current = b
		if frame.SmartNavigationOnSelect then frame:SmartNavigationOnSelect(b) end
	end
	-- B on the focused window
	function pad.back(frame) if frame.SmartNavigationCloseHandler then return frame:SmartNavigationCloseHandler(frame) end end
	-- a fight: lockdown begins after PLAYER_REGEN_DISABLED has run (as in the game), ends before PLAYER_REGEN_ENABLED
	function pad.fight(on)
		if on then M.fire("PLAYER_REGEN_DISABLED"); M.combat = true
		else M.combat = false; M.fire("PLAYER_REGEN_ENABLED") end
	end
	-- (2.5.0-beta2) override bindings, as BagSmith sets them for the shoulder buttons and Use: by key, the button clicked
	-- and with which mouse button; press(key) clicks it as the game would
	pad.bindings = {}
	pad.bindCalls = 0
	_G.SetOverrideBindingClick = function(owner, prio, key, name, mouse)
		if InCombatLockdown() then log("BLOCKED SetOverrideBindingClick"); return end
		pad.bindCalls = pad.bindCalls + 1
		pad.bindings[key] = { owner = owner, name = name, mouse = mouse or "LeftButton" }
	end
	_G.SetOverrideBinding = function(owner, prio, key, cmd)
		if InCombatLockdown() then log("BLOCKED SetOverrideBinding"); return end
		pad.bindCalls = pad.bindCalls + 1
		pad.bindings[key] = cmd and { owner = owner, cmd = cmd } or nil
	end
	_G.ClearOverrideBindings = function(owner)
		if InCombatLockdown() then log("BLOCKED ClearOverrideBindings"); return end
		for k, v in pairs(pad.bindings) do if v.owner == owner then pad.bindings[k] = nil end end
	end
	_G.GAMEPAD_SHOULDER_LEFT, _G.GAMEPAD_SHOULDER_RIGHT, _G.GAMEPAD_FACE_LEFT = "PADLSHOULDER", "PADRSHOULDER", "PAD3"
	_G.GAMEPAD_FACE_TOP, _G.GAMEPAD_FACE_BOTTOM, _G.GAMEPAD_FACE_RIGHT = "PAD4", "PAD1", "PAD2"
	_G.GAMEPAD_TRIGGER_LEFT, _G.GAMEPAD_TRIGGER_RIGHT = "PADLTRIGGER", "PADRTRIGGER"
	_G.GAMEPAD_MENU_LEFT = "PADBACK"   -- (2.5.0-beta10) the View button
	_G.GAMEPAD_DPAD = "DIRPAD"   -- (2.5.0-beta13) the game's key for the whole D-pad, drawn as one picture
	-- (2.5.0-beta10) A, as the game's navigation does it on the button chosen: the button's own OnSmartNavClick when it
	-- has one (BagSmith's boxes for typing), else its click
	function pad.click(b)
		b = b or pad.current
		if not b then return false end
		if b.OnSmartNavClick and b.OnSmartNavClick(b) then return true end
		local s = b.GetScript and b:GetScript("OnClick")
		if s then s(b, "LeftButton", false); return true end
		return false
	end
	-- (2.5.0-beta4) a spell waiting for an item to be chosen (a sharpening stone, an enchant): pad.targeting
	_G.SpellIsTargeting = function() return pad.targeting and true or false end
	_G.SpellStopTargeting = function() pad.targeting = nil; log("SpellStopTargeting") end
	-- (2.5.0-beta18) what the waiting spell wants: an item (the default, as above), or a place on the ground (pad.place: a
	-- campfire, a sleeping bag)
	_G.SpellCanTargetItem = function() return (pad.targeting and not pad.place) and true or false end
	-- (2.5.0-beta3) the game's prompt strip (GamepadSharedUtility's prompted-binding footer): what BagSmith adds to it,
	-- where it is placed, whether it shows, and whether anything in it would bind a key (none should)
	pad.footers = {}
	_G.PromptedBindingMixin = { VISIBILITY_TYPE = { ALWAYS = 1, ONLY_IF_USABLE = 2, NEVER = 3 } }
	local function legend()
		return { points = {}, SetPoint = function(l, ...) l.points[#l.points + 1] = { ... } end, ClearAllPoints = function(l) l.points = {} end }
	end
	_G.GamepadSharedUtility = {
		CreatePromptedBindingFooter = function(parent, name)
			local ft = { parent = parent, name = name, prompts = {}, shown = false, refreshes = 0, functionBindings = 0 }
			function ft:AddPromptedBinding(p) self.prompts[#self.prompts + 1] = p end
			function ft:AddFunctionBinding() self.functionBindings = self.functionBindings + 1 end
			function ft:SetCustomAnchor(a) self.customAnchor = a end
			ft.applies = 0
			function ft:ApplyInputLegendAttachment()
				if not self.legend then return end
				self.applies = self.applies + 1
				self.legend:ClearAllPoints()
				if self.customAnchor then self.customAnchor:SetPoint(self.legend) else self.legend:SetPoint("TOPLEFT", self.parent, "BOTTOMLEFT", 0, 0) end
			end
			function ft:Finalize()
				-- (2.5.0-beta13) as the game: a prompt draws one or two keys (PromptedBindingMixin:GetInputIconTemplate); with more,
				-- its legend's refresh fails on a missing template, and the whole strip with it (beta12's Move & Size strip)
				for _, p in ipairs(self.prompts) do
					if #p.keys > 2 then error("a prompt draws one or two keys, not " .. #p.keys .. " (" .. tostring(p.name) .. ")") end
				end
				self.finalized = true
				for _, p in ipairs(self.prompts) do if p.functions > 0 then self.requiresBindingGroup = true end end
				self.legend = legend(); self:ApplyInputLegendAttachment(); self:Refresh()
			end
			function ft:Refresh() self.refreshes = self.refreshes + 1 end
			function ft:ShowAndActivateBindings() if not self.shown then self.shown = true; self:Refresh() end end
			function ft:HideAndDeactivateBindings() self.shown = false end
			pad.footers[#pad.footers + 1] = ft
			return ft
		end,
		CreateExtensiblePromptedBinding = function(keys, name)
			if type(keys) ~= "table" then keys = { keys } end
			local p = { keys = keys, name = name, functions = 0, conditions = {} }
			function p:AddFooterBinding(o)
				o = o or {}
				self.label, self.vis = o.label, o.visibilityType or 1
				self.conditions = type(o.conditions) == "function" and { o.conditions } or o.conditions or {}
			end
			function p:AddFooterFunction() self.functions = self.functions + 1 end
			return p
		end,
	}
	-- the strip as the game would draw it now: each prompt that shows ("ALWAYS", or usable now), "KEY[/KEY] Label"
	function pad.prompts(ft)
		local out = {}
		if not ft then return out end
		for _, p in ipairs(ft.prompts) do
			local usable = true
			for _, c in ipairs(p.conditions) do if not c() then usable = false end end
			if p.vis == 1 or (p.vis == 2 and usable) then
				local label = type(p.label) == "function" and p.label() or p.label
				out[#out + 1] = table.concat(p.keys, "/") .. " " .. tostring(label)
			end
		end
		return out
	end
	-- (2.5.0-beta8) as the client does: a shown frame taking controller presses (EnableGamePadButton) has the press first,
	-- highest strata first; it goes on to the bindings only if the frame left it to propagate
	local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
	pad.kept = {}
	local function catchers()
		local list = {}
		for _, f in ipairs(M.frames) do
			if f.gamePadButtons and f:IsShown() and f.scripts and (f.scripts.OnGamePadButtonDown or f.scripts.OnGamePadButtonUp) then list[#list + 1] = f end
		end
		table.sort(list, function(a, b) return (STRATA[a:GetFrameStrata()] or 3) > (STRATA[b:GetFrameStrata()] or 3) end)
		return list
	end
	local function offer(key, down)
		for _, f in ipairs(catchers()) do
			local s = f.scripts[down and "OnGamePadButtonDown" or "OnGamePadButtonUp"]
			if s then
				f.propagate = true
				s(f, key)
				if f.propagate == false then pad.kept[#pad.kept + 1] = (down and "down " or "up ") .. key; return true end
			end
		end
		return false
	end
	function pad.press(key)
		if offer(key, true) then return true end
		local b = pad.bindings[key]
		local f = b and b.name and _G[b.name]
		if f and f.GetScript and f:GetScript("OnClick") then f:GetScript("OnClick")(f, b.mouse, true); return true end
		return false
	end
	-- (2.5.0-beta6) letting the key go: a button registered for both gets its release too
	function pad.release(key)
		if offer(key, false) then return true end
		local b = pad.bindings[key]
		local f = b and b.name and _G[b.name]
		if f and f.GetScript and f:GetScript("OnClick") then f:GetScript("OnClick")(f, b.mouse, false); return true end
		return false
	end
	_G.ClearCursor = function() M.cursorItem, M.cursorCount = nil, nil end
	_G.UIErrorsFrame = _G.UIErrorsFrame or { messages = {} }
	_G.UIErrorsFrame.messages = {}
	_G.UIErrorsFrame.AddMessage = function(self, text) self.messages[#self.messages + 1] = text end
	return pad
end
