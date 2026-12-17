-- ======== 2.7.1-beta1: the on-screen keyboard is lit while it has the gamepad, and the game's pointer shows over its frame ========
-- A player's post, with a screenshot of the Classic keyboard (16 Dec): "keyboard also have border problems and dont have
-- highlight outline". Shweep: "add the focus outline to the keyboard and the other isue is the pointer triangle for
-- gamepad is under the frame".
-- The game's own UI code, read first (Gethe/wow-ui-source, branch forever). Its gamepad pointer is a frame of its own
-- in the TOOLTIP layer, drawn to the left of the control it is on (SmartNavigation: cursorOffsetX 10 on a frame 32
-- wide, so its art starts 22 to the left). The keyboard was in TOOLTIP too, and the game's window frame template draws
-- its border high in its layer: on the keyboard's first column the pointer lay across the window's edge with the
-- border over it. The per-button offsets the pointer reads are not among the keys an addon may set, so the keyboard
-- moves instead: one layer down, where every other window of BagSmith's already is under the pointer.
--   1. The layer: under the game's pointer, over BagSmith's windows, brought to the front of it as it opens.
--   2. Lit while it has the gamepad, in both looks; the bags let go and take it back.
--   3. Its glow follows a change of look, and goes however the keyboard closes.
--   4. Typing is as it was; no tooltip is left over it; none of the game's own flags set.
--   5. The build.

local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local S = dofile("tests/navsweep.lua")
local settle = S.settle
local LAYERS = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local POINTER = "TOOLTIP"   -- (the game's: SmartNavigationMixin:OnLoad, self:SetFrameStrata("TOOLTIP"))
local function glowing(f) local face = f.ctlFace; return (face and face.ctlGlow and face.ctlGlow:IsShown()) and true or false end
local function open(skin)
	local n, M, pad, N = S.boot({ skin = skin })
	local V, C = n.Window.main, n.Controller
	return n, M, pad, N, V, C
end

------------------------------------------------------------------------
-- 1. The layer
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local T = skin .. ": "
	local n, M, pad, N, V, C = open(skin)
	check(C.KB_STRATA == "FULLSCREEN_DIALOG", T .. "the keyboard's layer is FULLSCREEN_DIALOG")
	check(C:TypeIn(V.search) == true, T .. "(setup) the keyboard opens on the bags' search")
	settle(M, 3)
	local kb = C.kb
	check(kb and kb:IsShown() and kb:GetFrameStrata() == C.KB_STRATA, T .. "the keyboard is in that layer (" .. tostring(kb and kb:GetFrameStrata()) .. ")")
	check(LAYERS[kb:GetFrameStrata()] < LAYERS[POINTER], T .. "under the game's pointer, whose own layer is TOOLTIP: the pointer shows over its frame, border and all")
	check(LAYERS[kb:GetFrameStrata()] > LAYERS[V.frame:GetFrameStrata() or "HIGH"], T .. "and over the bags (" .. tostring(V.frame:GetFrameStrata()) .. ")")
	check(kb.raisedAt ~= nil, T .. "brought to the front of its layer as it opens (a menu or a name box can share it)")
	local was = kb.raisedAt
	C:KeyBack(); settle(M, 2)
	C:TypeIn(V.search); settle(M, 2)
	check(kb.raisedAt ~= nil and kb.raisedAt > was, T .. "each time it opens")
	if skin == "classic" then
		local st = kb.classicState
		check(st and st.on and st.chrome ~= nil, T .. "(setup) it wears the bags' window frame")
	end
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 2. Lit while it has the gamepad    3. Its glow follows the look, and goes with the keyboard
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local T = skin .. ": "
	local n, M, pad, N, V, C = open(skin)
	check(pad.focused == V.frame and V.ctlFocused == true and V.ctlGlow and V.ctlGlow:IsShown(), T .. "(setup) the bags have the gamepad and are lit")
	C:TypeIn(V.search); settle(M, 3)
	local kb = C.kb
	check(pad.focused == kb and C.popupFocus == kb, T .. "(setup) the keyboard has the gamepad")
	check(kb.ctlWindow == true and kb.ctlFace ~= nil, T .. "the keyboard is one of BagSmith's windows to the gamepad")
	check(glowing(kb) and kb.ctlFace.ctlFocused == true, T .. "it is lit, as BagSmith's other windows are while they have the gamepad")
	check(V.ctlFocused == false and not V.ctlGlow:IsShown(), T .. "and the bags are not, meanwhile")
	local face = kb.ctlFace
	local key = (skin == "classic") and "classic" or "modern"
	check(face.ctlGlow == face.ctlGlows[key], T .. "the glow is this look's")
	check(face.ctlGlow:GetFrameStrata() == kb:GetFrameStrata(), T .. "in the keyboard's own layer, so under the game's pointer too (" .. tostring(face.ctlGlow:GetFrameStrata()) .. ")")
	if skin == "classic" then
		local holder = face.ctlGlowHolders and face.ctlGlowHolders.classic
		check(holder and holder.layoutType == C.GLOW_NO_PORTRAIT, T .. "shaped for the window frame without its portrait (" .. tostring(holder and holder.layoutType) .. ")")
	end
	-- Back: the keyboard goes, its glow with it, and the bags have the gamepad and their glow again
	pad.back(kb); settle(M, 3)
	check(not kb:IsShown() and not glowing(kb) and face.ctlFocused == false, T .. "Back: the keyboard closes and its glow goes")
	check(pad.focused == V.frame and V.ctlFocused == true and V.ctlGlow:IsShown(), T .. "the bags have the gamepad again, and are lit")
	-- open again; the look changes under it
	C:TypeIn(V.search); settle(M, 3)
	check(glowing(kb), T .. "(setup) open again, lit again")
	local other = (skin == "classic") and "modern" or "classic"
	local before = face.ctlGlow
	n:Set("skin", other); settle(M, 4)
	check(kb:IsShown() and glowing(kb) and face.ctlGlow == face.ctlGlows[other] and face.ctlGlow ~= before and not before:IsShown(),
		T .. "the look changed while it is open: the other look's glow shows, this one's hides")
	n:Set("skin", skin); settle(M, 4)
	check(glowing(kb) and face.ctlGlow == before, T .. "and back")
	-- closed some other way (the box it types into went away)
	kb:Hide(); settle(M, 3)
	check(not glowing(kb) and face.ctlFocused == false, T .. "hidden some other way: its glow still goes")
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 4. Typing as it was; no tooltip left over it; the game's flags left alone
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C = open("classic")
	GameTooltip:SetOwner(V.frame, "ANCHOR_RIGHT"); GameTooltip:Show()
	check(GameTooltip:IsShown(), "(setup) a tooltip is showing")
	C:TypeIn(V.search); settle(M, 3)
	local kb = C.kb
	check(not GameTooltip:IsShown(), "no tooltip is left showing as the keyboard opens (tooltips are a layer above it now)")
	local first = kb.letters[C.KB_FIRST_LETTER]
	check(kb.chosen == first and kb.ring:IsShown() and pad.target == first, "the keyboard starts on its first letter, the ring round it, as before")
	check(kb.ctlStripShown and kb.ctlStripKind == "keys", "its own button strip shows, as before")
	local x = C:KeyClose(kb)
	check(x ~= nil and not x.smartNavigationIgnored, "Classic's X is still a stop")
	for _, flag in ipairs({ "useCustomNavigation", "disableFrameFocusPagingWhenFocused", "skipGamepadAutoFocus", "returnToPlayerControl" }) do
		check(kb[flag] == nil, "the game's own " .. flag .. " is not set on the keyboard")
	end
	local offsets = true
	for _, b in ipairs(kb.letters) do if b.customSmartNavOffsetX ~= nil or b.customSmartNavOffsetY ~= nil then offsets = false end end
	check(offsets, "nor the pointer's own offsets on any key (they are not an addon's to set)")
	-- typing a letter still reaches the box
	C:KeyChosen(first); pad.select(kb, first)
	if kb.SmartNavigationOnSelect then kb:SmartNavigationOnSelect(first) end
	check(kb:IsShown(), "choosing a key keeps the keyboard open")
	C:KeyBack(); settle(M, 2)
	check(not kb:IsShown() and pad.focused == V.frame, "Back closes it and the bags have the gamepad")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end
------------------------------------------------------------------------
-- 5. The build
------------------------------------------------------------------------
do
	local toc = readAll("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	check(ver:find("^2%.7%.[1-9]") or ver:find("^2%.[8-9]") or ver:find("^[3-9]%."), "the version: 2.7.1-beta1 or later (" .. ver .. ")")
	local log = readAll("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.7%.1\n(.-)\n## 2%.7%.0\n")
	check(sec ~= nil, "the changelog has a 2.7.1 section, right above 2.7.0")
	local flat = ("\n" .. (sec or "")):gsub("\n  ", " ")
	check(flat:find("\nFixed:\n", 1, true) and flat:find("\n- With a gamepad, BagSmith's on-screen keyboard now has the same focus outline as its other windows while you type.", 1, true) ~= nil,
		"it says the keyboard has the focus outline")
	check(flat:find("\n- In the Classic look, the gamepad's pointer now shows over the keyboard's frame instead of hiding under its border.", 1, true) ~= nil,
		"and that the pointer shows over the keyboard's frame")
	local long, dash = false, false
	for line in ((sec or "") .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no line over 116 characters, no dashes")
	-- (by design since 2.7.1-beta2: the section now names where a setting is, Settings > Windows > Gamepad, the card's own name)
	check(not flat:find("GamePad", 1, true) and not flat:gsub("Settings > Windows > Gamepad", ""):find("Gamepad", 1, true), "\"gamepad\" with a small p (but for the Gamepad card's own name)")
	local src = readAll("BagSmith/Core/Controller.lua")
	check(src:find('C.KB_STRATA = "FULLSCREEN_DIALOG"', 1, true) ~= nil and src:find('f:SetFrameStrata(C.KB_STRATA)', 1, true) ~= nil, "the keyboard's layer is set in one place")
end
