-- ======== 2.5.0-beta16: a tester's three reports on beta15, answered ========
-- Shweep: "add all three to beta16 and build", after a tester's reports on beta15 (Discord): "[BETA][Controller] Put on
-- action bar option is not working" ("it's instantly cause action block"), "[BETA][Controller] Linking item in chat
-- cause action block" (Share in Chat, then the next chat open, or closing and opening the bags) and "[BETA][Controller]
-- RT button and select overlay of bag window" (the bags' outline "barely visible ... inside window"; the RT hint "blocked
-- by window border"). Frames/SectionsUI.lua: ControllerActions (no Put on Action Bar), ShareInChat, TypingChatBox,
-- LinkToChat, HoldLink, PassHeldLink; Core/Buttons.lua: Shift+click through LinkToChat; Core/Controller.lua: GlowLook,
-- one glow per look, RaiseFocusArt, ShowGlow, LookChanged; Frames/View.lua: ApplySkin tells the controller.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local n, M, pad = S.boot({ skin = "modern" })
local V, C, Sec = n.Window.main, n.Controller, n.Sections
local function itemButton(id)
	for _, e in ipairs(C:Elements(V)) do if e.b.rec and e.b.rec.itemID == id then return e.b end end
end
local function menuRow(s)
	for _, r in ipairs(n.menuFrame and n.menuFrame.rows or {}) do
		if r:IsShown() and r.text and (r.text:GetText() or ""):gsub("^%s+", "") == s then return r end
	end
end
local function openMenu(b) pad.select(V.frame, b); C:MoreActions(); settle(M) end
local jerky = itemButton(117)
check(jerky and jerky.rec and jerky.rec.link, "(setup) the Tough Jerky in the bags, with its link")

------------------------------------------------------------------------
-- 1. Put on Action Bar: gone; BagSmith never calls the game's controller action bar code
------------------------------------------------------------------------
do
	local bound
	_G.GamepadActionBarEditFrame = { BindItem = function(_, id) bound = id end }
	local realSpell = C_Item.GetItemSpell
	C_Item.GetItemSpell = function() return "Food", 1 end
	openMenu(jerky)
	check(n.menuFrame:IsShown() and menuRow("Share in Chat") and not menuRow("Put on Action Bar") and bound == nil,
		"food in the item's menu, the game's action bar edit frame there: no Put on Action Bar, and the game's frame never called")
	n.menuFrame:Hide(); settle(M)
	_G.GamepadActionBarEditFrame, C_Item.GetItemSpell = nil, realSpell
	-- every Lua file the addon loads (its TOC), comments aside: no call into the game's gamepad action bar editing
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	local files, found = 0, {}
	for path in toc:gmatch("[^\r\n]+") do
		if path:match("%.lua$") and not path:match("^#") then
			local fh = io.open("BagSmith/" .. path:gsub("\\", "/"))
			if fh then
				files = files + 1
				local ln = 0
				for line in fh:lines() do
					ln = ln + 1
					local code = line:gsub("%-%-.*$", "")
					if code:find("GamepadActionBarEditFrame", 1, true) or code:find("BindItem", 1, true) then found[#found + 1] = path .. ":" .. ln end
				end
				fh:close()
			end
		end
	end
	check(files > 40 and #found == 0, "no BagSmith file calls the game's action bar edit mode (" .. files .. " files; " .. table.concat(found, ", ") .. ")")
end

------------------------------------------------------------------------
-- 2. Share in Chat, with the Controller UI on: never opens chat; a held link goes in when the player opens it
------------------------------------------------------------------------
local calls, active, printed = {}, nil, {}
local box = { focus = false, setText = 0 }
function box:HasFocus() return self.focus end
function box:Insert(l) calls[#calls + 1] = "Insert"; self.got = (self.got or "") .. l end
function box:SetFocus() calls[#calls + 1] = "SetFocus" end
local function chatReset() calls, box.got, box.focus, box.setText, active = {}, nil, false, 0, nil end
_G.ChatFrameUtil = {
	GetActiveWindow = function() return active end,
	InsertLink = function() calls[#calls + 1] = "InsertLink"; return false end,
	OpenChat = function() calls[#calls + 1] = "OpenChat" end,
}
_G.ChatEdit_InsertLink = function() calls[#calls + 1] = "ChatEdit_InsertLink"; return false end
_G.ChatFrame_OpenChat = function() calls[#calls + 1] = "ChatFrame_OpenChat" end
local realPrint = n.Print
n.Print = function(self, fmt, ...) printed[#printed + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end
local link = jerky.rec.link
-- a frame as the game draws it: OnUpdate runs only on a frame that's shown (the mock's M.tick runs them all)
local function tick() for _, f in ipairs(M.frames) do local u = f.scripts and f.scripts.OnUpdate; if u and f:IsVisible() then u(f, 0.016) end end end
local function share() openMenu(jerky); local r = menuRow("Share in Chat"); r:GetScript("OnClick")(r, "LeftButton"); settle(M) end
do
	check(C:On(), "(setup) the Controller UI is on")
	chatReset(); share()
	check(#calls == 0, "no chat box open: BagSmith opens none, nor calls the game's InsertLink (" .. table.concat(calls, ", ") .. ")")
	check(printed[#printed] == "Open your chat and the link will be waiting there." and Sec.heldLink == link and Sec.chatWatch:IsShown(),
		"it says so in plain words, and holds the link")
	for _ = 1, 3 do tick() end
	check(Sec.heldLink == link and box.got == nil, "while no chat is open, the link waits")
	-- the player opens chat with their own button; the game sets its own text on the box's next frame (setText)
	active, box.focus, box.setText = box, true, 1
	tick()
	check(box.got == nil and Sec.heldLink == link, "not over the game's own text still to be set")
	box.setText = 0
	tick()
	check(box.got == link and #calls == 1 and calls[1] == "Insert", "then the link goes in: inserted only, never focused or opened by BagSmith (" .. table.concat(calls, ", ") .. ")")
	check(Sec.heldLink == nil and not Sec.chatWatch:IsShown(), "and BagSmith stops watching")
	tick()
	check(#calls == 1, "once only")
	-- held for a minute, no longer
	chatReset(); share()
	check(Sec.heldLink == link and Sec.chatWatch:IsShown(), "held again: BagSmith watches again")
	M.gameTime = M.gameTime + 61
	tick()
	check(Sec.heldLink == nil and not Sec.chatWatch:IsShown(), "after a minute the held link is let go")
	active, box.focus = box, true
	tick()
	check(box.got == nil and #calls == 0, "so a chat opened later stays empty")
	-- a chat box being typed in: the link goes straight in
	chatReset(); active, box.focus = box, true
	share()
	check(box.got == link and #calls == 1 and calls[1] == "Insert" and Sec.heldLink == nil, "a chat box being typed in: the link goes straight in, nothing held (" .. table.concat(calls, ", ") .. ")")
	-- a chat box open but not being typed in: never focused by BagSmith (the game's InsertLink would)
	chatReset(); active = box
	share()
	check(#calls == 0 and Sec.heldLink == link, "a chat box open but not typed in: never focused by BagSmith; the link is held (" .. table.concat(calls, ", ") .. ")")
	Sec.heldLink = nil; Sec.chatWatch:Hide()
end

------------------------------------------------------------------------
-- 3. Shift+click links, the same way while the Controller UI is on; as before when it's off
------------------------------------------------------------------------
do
	local realMod = _G.IsModifiedClick
	_G.IsModifiedClick = function(k) return k == "CHATLINK" end
	local cb = n.Buttons:GetCached(V.frame, 901); cb.rec = { link = link }
	local mb = n.Buttons:GetMirror(V.frame, 901); mb.rec = { link = link }
	local function click(b) b:GetScript("OnClick")(b, "LeftButton") end
	chatReset(); active, box.focus = box, true
	click(cb)
	check(box.got == link and #calls == 1 and calls[1] == "Insert", "Shift+click, a chat box being typed in: the link goes in, no focus from BagSmith (" .. table.concat(calls, ", ") .. ")")
	chatReset(); active = box
	click(cb); click(mb)
	check(#calls == 0, "a chat box open but not typed in: left alone (" .. table.concat(calls, ", ") .. ")")
	chatReset()
	click(cb)
	check(#calls == 1 and calls[1] == "ChatEdit_InsertLink", "no chat box open: the game's InsertLink as before (a macro being written, the Currency Drawer's box)")
	-- the Controller UI off: everything as before
	local realOn = C.On
	C.On = function() return false end
	chatReset(); active = box
	click(cb)
	check(#calls == 1 and calls[1] == "ChatEdit_InsertLink", "Controller UI off: Shift+click hands the link to the game, as before")
	chatReset()
	Sec:ShareInChat(jerky.rec)
	check(calls[1] == "InsertLink" and calls[2] == "OpenChat" and Sec.heldLink == nil, "Controller UI off: Share in Chat as before (into an open box, else a new one)")
	C.On = realOn
	_G.IsModifiedClick = realMod
end
n.Print = realPrint
_G.ChatFrameUtil, _G.ChatEdit_InsertLink, _G.ChatFrame_OpenChat = nil, nil, nil

------------------------------------------------------------------------
-- 4. The focused window's glow and the hints: above the window's art, in both looks; the Classic glow as the game's
------------------------------------------------------------------------
-- frame levels as the game gives them: a frame BagSmith never leveled sits one over its parent (the mock leaves all at 1)
local function gameLevels(f)
	for _, c in ipairs({ f:GetChildren() }) do
		if c.level == nil then c.level = f:GetFrameLevel() + 1 end
		gameLevels(c)
	end
end
-- the game raising the window: everything in it moves up together
local function shiftLevels(f, d)
	f.level = f:GetFrameLevel() + d
	for _, c in ipairs({ f:GetChildren() }) do shiftLevels(c, d) end
end
local function focusPieces()
	local set = {}
	for _, h in pairs(V.ctlGlowHolders or {}) do set[h] = true end
	for _, g in pairs(V.ctlGlows or {}) do if g then set[g] = true end end
	for _, h in pairs(V.ctlHints or {}) do set[h] = true end
	return set
end
-- the highest frame in the window, all the way down, but what's skipped
local function topOf(skip)
	local top, who = -1, nil
	local function walk(x)
		for _, c in ipairs({ x:GetChildren() }) do
			if not skip[c] then
				if c:GetFrameLevel() > top then top, who = c:GetFrameLevel(), c end
				walk(c)
			end
		end
	end
	walk(V.frame)
	return top, who
end
local function refocus() V.frame:EndFocus(); V.frame:StartFocus() end
do
	check(V.ctlFocused and V.ctlGlow and V.ctlGlow:IsShown(), "(setup) the bags have the focus and glow")
	gameLevels(V.frame); refocus()
	local glow, base = V.ctlGlow, V.frame:GetFrameLevel()
	local holder = glow:GetParent()
	check(holder.layoutType == nil and holder.NineSlice == nil and M.parentOf(holder) == V.frame and V.ctlGlow and V.ctlGlow.bsModernGlow,
		"Modern: BagSmith's own glow round the window, on a holder of BagSmith's (nothing written on the window)")   -- (by design since 2.6.0-beta1, Shweep: "weird corners": the diamond dialog ring is gone)
	local top, who = topOf(focusPieces())
	check(glow:GetFrameLevel() == base + 505 and glow:GetFrameLevel() > top and glow:GetFrameStrata() == V.frame:GetFrameStrata(),
		("Modern: the glow at the game's height over the window (%d), above all the window draws (%d), in its strata"):format(glow:GetFrameLevel() - base, top - base))
	V.frame:ShowRightJumpHint()
	local hint = V.ctlHints.right
	check(hint:IsShown() and hint:GetFrameLevel() > glow:GetFrameLevel() and hint:GetFrameLevel() > top and hint:GetFrameStrata() == V.frame:GetFrameStrata(),
		"Modern: the RT hint above everything in the window, the glow too")
	-- raised (a click brings the window forward): shown again, they're placed over its new height
	shiftLevels(V.frame, 40); refocus(); V.frame:ShowRightJumpHint()
	base = V.frame:GetFrameLevel(); top = topOf(focusPieces())
	check(V.ctlGlow:GetFrameLevel() == base + 505 and hint:GetFrameLevel() > top, "after the window is raised: the glow and the hint over its new height")
	V.frame:HideRightJumpHint()
	check(not hint:IsShown(), "the hint hides when the game says")
end
do
	-- the game's window frame, as its template builds it (SharedUIPanelTemplates.xml, PortraitFrameBaseTemplate): its
	-- layout, its border (NineSlice), the portrait at level 400, its own glow at 505 and title strip at 510, its own
	-- trigger hints at 515, the glow and hints hidden (the mock's frames are bare). With the window low (level 1), the
	-- frame's art reaches above the window's level plus 515: BagSmith sets its close button and tabs' handle over it.
	shiftLevels(V.frame, 1 - V.frame:GetFrameLevel())
	local realCreate = _G.CreateFrame
	_G.CreateFrame = function(kind, name, parent, template)
		local f = realCreate(kind, name, parent, template)
		if template == "PortraitFrameTemplate" then
			f.layoutType = "PortraitFrameTemplate"
			f.NineSlice = realCreate("Frame", nil, f)
			f.PortraitContainer = realCreate("Frame", nil, f); f.PortraitContainer:SetFrameLevel(400)
			f.FrameGlow = realCreate("Frame", nil, f); f.FrameGlow:SetFrameLevel(505); f.FrameGlow:Hide()
			f.TitleContainer = realCreate("Frame", nil, f); f.TitleContainer:SetFrameLevel(510)
			f.TitleContainer.TitleText = f.TitleContainer:CreateFontString()
			for _, k in ipairs({ "LeftJumpHint", "RightJumpHint", "FocusJumpHint" }) do f[k] = realCreate("Frame", nil, f); f[k]:SetFrameLevel(515); f[k]:Hide() end
		end
		return f
	end
	local modernGlow = V.ctlGlow
	-- switched to Classic while the bags have the focus
	n.db.skin = "classic"; V:ApplySkin(); settle(M)
	_G.CreateFrame = realCreate
	local chrome = V.classicChrome
	check(V.classicApplied and chrome and chrome.NineSlice, "(setup) Classic, its frame from the game's template")
	local glow = V.ctlGlow
	local holder = glow and glow:GetParent()
	check(glow ~= modernGlow and glow:IsShown() and not modernGlow:IsShown(), "the look switched while focused: Classic's glow shows, Modern's hides")
	check(holder.layoutType == "PortraitFrameTemplate" and holder.NineSlice == chrome.NineSlice and M.parentOf(holder) == V.frame,
		"Classic: laid out as the game lays out its own windows' glow (the frame's layout, round its border)")
	gameLevels(V.frame); refocus()
	local base = V.frame:GetFrameLevel()
	-- above the border, the portrait and all BagSmith draws; the title strip, the close button with the Travel and
	-- Global Inventory buttons beside it, and the tabs' handle stay over it (BagSmith puts these over the frame's art,
	-- Classic.lua and View.lua; the game's title is over its own glow)
	-- the frame's own glow and hints stay hidden (BagSmith shows its own, laid out the same way)
	local function framesOwn(set)
		for _, k in ipairs({ "FrameGlow", "LeftJumpHint", "RightJumpHint", "FocusJumpHint" }) do set[chrome[k]] = true end
		return set
	end
	check(not chrome.FrameGlow:IsShown() and not chrome.RightJumpHint:IsShown(), "(the frame's own glow and hints stay hidden)")
	local skip = framesOwn(focusPieces())
	skip[chrome.TitleContainer] = true
	if V.classicClose then skip[V.classicClose] = true end
	if V.tabHandle then skip[V.tabHandle] = true end
	if V.btnTravel then skip[V.btnTravel] = true end
	if V.btnGlobal then skip[V.btnGlobal] = true end
	if V.btnBlizzard then skip[V.btnBlizzard] = true end   -- (by design since 2.6.1-beta1: the Blizzard's Bags button is a red button beside them, at their level)
	local top, who = topOf(skip)
	check(glow:GetFrameLevel() == base + 505 and glow:GetFrameLevel() > top and glow:GetFrameLevel() > chrome.NineSlice:GetFrameLevel() and glow:GetFrameLevel() > chrome.PortraitContainer:GetFrameLevel(),
		("Classic: the glow over the frame's border and the portrait (%d over the window; the art up to %d)"):format(glow:GetFrameLevel() - base, top - base))
	V.frame:ShowRightJumpHint()
	local hint = V.ctlHints.right
	local all, allWho = topOf(framesOwn(focusPieces()))
	check(V.classicClose and V.classicClose:GetFrameLevel() > base + 515, "(setup) the close button over the frame's art, above the window's level plus 515")
	check(hint:IsShown() and hint:GetFrameLevel() > all and hint:GetFrameStrata() == V.frame:GetFrameStrata(),
		("Classic: the RT hint above everything in the window, the frame's border, title strip and close button too (%d, the window's top %d)"):format(hint:GetFrameLevel() - base, all - base))
	-- the game shows the hint on the window the trigger would go to, one without the focus: raised then too
	V.frame:HideRightJumpHint(); V.frame:EndFocus()
	shiftLevels(V.frame, 30)
	V.frame:ShowRightJumpHint()
	all = topOf(framesOwn(focusPieces()))
	check(hint:IsShown() and hint:GetFrameLevel() > all, "on a window without the focus (where the trigger would go), raised since: the hint above everything")
	V.frame:HideRightJumpHint()
	-- a window that never had the focus (its glow and hints as made, one over their holder, the holder one over the
	-- window): the tester's case, the trigger's hint on the window the press would go to
	for _, hd in pairs(V.ctlGlowHolders) do hd.level = nil end
	for _, g in pairs(V.ctlGlows) do if g then g.level = nil end end
	for _, h in pairs(V.ctlHints) do h.level = nil end
	gameLevels(V.frame)
	check(hint:GetFrameLevel() < all, "(setup) the hint as made, under the frame's art")
	V.frame:ShowRightJumpHint()
	all = topOf(framesOwn(focusPieces()))
	check(hint:IsShown() and hint:GetFrameLevel() > all, "a window that never had the focus: the trigger's hint the game shows on it, above everything")
	V.frame:HideRightJumpHint(); V.frame:StartFocus()
	-- and back to Modern, still focused
	n.db.skin = "modern"; V:ApplySkin(); settle(M)
	check(V.ctlGlow == modernGlow and modernGlow:IsShown() and not glow:IsShown(), "back to Modern while focused: Modern's glow again, Classic's hidden")
	V.frame:EndFocus()
	check(not modernGlow:IsShown() and not glow:IsShown() and not V.ctlFocused, "focus gone: no glow in either look")
	-- a bag's own window in Classic (Classic:Dress): its frame's layout and border too
	local nine = {}
	local look, layout, on = C:GlowLook({ frame = { classicState = { on = true, chrome = { layoutType = "PortraitFrameTemplate", NineSlice = nine } } } })
	check(look == "classic" and layout == "PortraitFrameTemplate" and on == nine, "a bag's own window in Classic: the frame's layout, round its border")
	look = C:GlowLook({ frame = { classicState = { on = false, chrome = { NineSlice = nine } } } })
	check(look == "modern", "and in Modern, the diamond ring")
end

------------------------------------------------------------------------
-- 5. The notes
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(RELEASED_25 or flat:find("track it as currency or share it in chat. Open your chat after sharing and the link is waiting there.", 1, true) ~= nil, "the notes: share, then open your chat")   -- (by design since 2.5.0: RELEASED_25)
	check(RELEASED_25 or flat:find("The window you're on glows, just like the game's own.", 1, true) ~= nil, "the notes: the window you're on glows")   -- (by design since 2.5.0: RELEASED_25)
	check(not flat:find("Action Bar", 1, true), "the notes never offered Put on Action Bar")
	local quoted = false
	for line in sec:gmatch("[^\n]+") do if line:match("^%s*>") then quoted = true end end
	check(not quoted, "no line of 2.5.0's notes starts with > (it would show as a quote)")
end
do
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 16, "the version: 2.5.0-beta16 (or a later beta)")   -- (by design since 2.5.0: RELEASED_25)
end

------------------------------------------------------------------------
-- 6. Closed while focused, the game not calling EndFocus: the glow still goes (C:Unannounce)
------------------------------------------------------------------------
do
	V.frame:StartFocus()
	check(V.ctlGlow:IsShown(), "(setup) focused, glowing")
	pad.skipEndFocus = true
	V.frame:Hide(); settle(M)
	pad.skipEndFocus = nil
	local lit = false
	for _, g in pairs(V.ctlGlows) do if g and g:IsShown() then lit = true end end
	check(not lit and not V.ctlFocused, "the bags closed: no glow left on, though the game never said the focus went")
end
check((n.errors or 0) == 0, "no errors")
