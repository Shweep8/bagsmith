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
			"SmartNavigation_ClearJumpNavigationOverridesInDirection", "SmartNavigation_ClearJumpNavigationOverrides", "SmartNavigation_MarkFrameIgnored" }) do _G[k] = nil end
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
		for _, s in pairs(subs) do
			if on then if s.init then s.init() end else if s.uninit then s.uninit() end end
		end
	end
	local function blocked(what) if InCombatLockdown() then log("BLOCKED " .. what); return true end end
	local FCM = { isUIFocused = false }
	FCM.shownFrames = pad.shown
	function FCM:FrameShown(frame, isPopup, shouldFocus)
		if blocked("FrameShown") or not pad.on then return end
		for _, f in ipairs(pad.shown) do if f == frame then return false end end
		pad.shown[#pad.shown + 1] = frame
		FCM.shownFrames = pad.shown
		log("shown " .. tostring(frame.GetName and frame:GetName() or frame) .. (shouldFocus == false and " nofocus" or ""))
		if shouldFocus ~= false then
			if pad.focused and pad.focused.EndFocus then pad.focused:EndFocus() end
			pad.focused = frame; FCM.isUIFocused = true; pad.active = frame
			if pad.panelCb and pad.panelCb[frame] then pad.panelCb[frame]({}) end
			if frame.StartFocus then frame:StartFocus() end
		elseif not FCM.isUIFocused then FCM.isUIFocused = true end
		return true
	end
	function FCM:FrameHidden(frame)
		if blocked("FrameHidden") then return end
		for i, f in ipairs(pad.shown) do if f == frame then table.remove(pad.shown, i); log("hidden " .. tostring(frame.GetName and frame:GetName() or frame)) break end end
		if pad.focused == frame then
			if frame.EndFocus and not pad.skipEndFocus then frame:EndFocus() end
			pad.focused = pad.shown[1]; pad.active = pad.focused
			if not pad.focused then FCM.isUIFocused = false end
		end
	end
	_G.GamepadMode = { FrameControlsManager = FCM }
	pad.fcm = FCM
	pad.panelCb = {}
	local SN = {}
	function SN:SetSmartNavPanelInfoAddedCallback(frame, cb) if blocked("PanelInfoCallback") then return end pad.panelCb[frame] = cb end
	function SN:RefreshButtonGroups(frame) if blocked("RefreshButtonGroups") then return end pad.refreshes = pad.refreshes + 1; log("refresh " .. tostring(frame.GetName and frame:GetName() or frame)) end
	function SN:SetTargetButtonForFrame(frame, btn) if blocked("SetTargetButtonForFrame") then return end pad.target = btn; if pad.active == frame then pad.current = btn end end
	function SN:GetCurrentButton() return pad.current end
	function SN:GetActiveFrame() return pad.active end
	function SN:HandlePanelClose(frame) if pad.active == frame then pad.active = nil; pad.current = nil end end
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
	_G.SmartNavigation_MarkFrameIgnored = function(f) pad.ignored[f] = true end
	-- where a direction goes from a button
	function pad.go(b, dir) return pad.links[b] and pad.links[b][dir] or nil end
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
	function pad.press(key)
		local b = pad.bindings[key]
		local f = b and b.name and _G[b.name]
		if f and f.GetScript and f:GetScript("OnClick") then f:GetScript("OnClick")(f, b.mouse, true); return true end
		return false
	end
	_G.ClearCursor = function() M.cursorItem, M.cursorCount = nil, nil end
	_G.UIErrorsFrame = _G.UIErrorsFrame or { messages = {} }
	_G.UIErrorsFrame.messages = {}
	_G.UIErrorsFrame.AddMessage = function(self, text) self.messages[#self.messages + 1] = text end
	return pad
end
