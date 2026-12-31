--[[
	Frames/SectionsUI.lua

	The UI around custom sections (Core/Sections.lua):
	- a small menu (ns.ShowMenu) and a name prompt (ns.Prompt);
	- the item menu: Alt+Left-click an item, or the Move to Section
	  keybinding (Move to Section, Reset to Its Original Section, Favorite, Mark as
	  Junk, Track as Currency); with a controller, More Actions (Core/Controller.lua)
	  opens it too, with Share in Chat;
	- section titles (Sections By Section): drop a dragged item on one to move it
	  there (the item goes straight back to its slot); right-click one for Show
	  at Vendor / Show at AH, and Rename / Delete for your own sections;
	- the moved-items window (Settings > Custom Sections > Manage...).
--]]
local ADDON, ns = ...
local L = ns.L
local S = ns.Sections
local Skins = ns.Skins

------------------------------------------------------------------------
-- A small menu. items: { text, onClick, checked, disabled, title, gap }
------------------------------------------------------------------------
local MENU_W, ROW_H, MENU_MAX = 220, 20, 300
local MENU_ICON = 14   -- a row's icon: a square this size, where a tick would go
ns.MENU_TWO_STEP = 5   -- (2.5.0-beta4) seconds a two-press entry waits for its second press
-- (1.8.0) it.font: the row's text in that font file, at the row's size. Without one, the text goes back to its font
-- object's own face: a face set directly stays until set again (the font object alone doesn't undo it, beta2's bug:
-- Default Font kept the last font picked), and rows are reused.
-- (1.9.0-beta19, after FlareUI 6.10.1) A font the game hasn't drawn yet loads only when a drawn text asks for it: until
-- then SetFont answers false and the text keeps its old face. Such a text asks again every half second, up to 30
-- seconds, until the game has the file (a row reused for another face drops its old wish).
local pendingFaces = setmetatable({}, { __mode = "k" })
local faceTicks
local function retryFaces()
	faceTicks = (faceTicks or 0) + 1
	for fs, want in pairs(pendingFaces) do
		local ok, res = pcall(fs.SetFont, fs, want[1], want[2], want[3])
		if ok and res ~= false then pendingFaces[fs] = nil end
	end
	if next(pendingFaces) and faceTicks < 60 then
		C_Timer.After(0.5, retryFaces)
	else
		for fs in pairs(pendingFaces) do pendingFaces[fs] = nil end
		faceTicks = nil
	end
end
ns.MENU_FACES_PENDING = pendingFaces   -- (for the tests)
-- (2.8.0-beta1) While BagSmith's language is in letters the game's isn't (Fonts:Families), a text is never given a file of
-- its own: that file's letters would be all it has, and a row reused later would keep it. A name shown in its own font
-- gets a font object of that font instead, and every other row the game's, which has every alphabet.
local faceObjects = {}
local function faceObject(path, object)
	local key = path .. "\n" .. object
	local font = faceObjects[key]
	if font == nil then
		local _, size, flags = _G[object]:GetFont()
		faceObjects.n = (faceObjects.n or 0) + 1
		font = CreateFont("BagSmithMenuFace" .. faceObjects.n)
		local ok, res = pcall(font.SetFont, font, path, size, flags or "")
		if not ok or res == false then font = false end
		faceObjects[key] = font
	end
	return font or nil
end
function ns.MenuFace(fs, path, object)
	if not (fs.SetFont and fs.GetFont) then return end
	if ns.Fonts and ns.Fonts:Families() and object and _G[object] then
		local r, g, b, a
		if fs.GetTextColor then r, g, b, a = fs:GetTextColor() end
		fs:SetFontObject(path and faceObject(path, object) or _G[object])
		if r then fs:SetTextColor(r, g, b, a) end
		return
	end
	pendingFaces[fs] = nil
	local obj = object and _G[object]
	local objPath, objSize, objFlags
	if obj and obj.GetFont then objPath, objSize, objFlags = obj:GetFont() end
	local _, size, flags = fs:GetFont()
	size, flags = objSize or size, objFlags or flags
	path = path or objPath
	if not (path and size) then return end
	local ok, res = pcall(fs.SetFont, fs, path, size, flags or "")
	if ok and res == false then
		pendingFaces[fs] = { path, size, flags or "" }
		if faceTicks then faceTicks = 0   -- (already asking: a fresh 30 seconds)
		elseif C_Timer and C_Timer.After then faceTicks = 0; C_Timer.After(0.5, retryFaces) end
	end
end
-- (2.0.0-beta13) The art for a menu row's box to tick: the game's own menu box and its tick, each where this client
-- has it (nil where it has not, and the old checkbox is drawn instead).
function ns.MenuBoxArt()
	local function has(name)
		if type(C_Texture) ~= "table" or type(C_Texture.GetAtlasInfo) ~= "function" then return nil end
		local ok, info = pcall(C_Texture.GetAtlasInfo, name)
		return (ok and info) and name or nil
	end
	local box = has("common-dropdown-ticksquare")
	return box, box and has("common-dropdown-icon-checkmark-yellow") or nil
end
function ns.ShowMenu(items, anchor, keepPlace)
	local m = ns.menuFrame
	if not m then
		m = CreateFrame("Frame", "BagSmithMenu", UIParent, "BackdropTemplate")
		m:SetFrameStrata("FULLSCREEN_DIALOG"); m:SetClampedToScreen(true); m:EnableMouse(true)
		m.rows = {}
		-- A click anywhere else closes it.
		m.catcher = CreateFrame("Button", nil, UIParent)
		-- (1.5.0-beta3) just under the menu, above dialogs like Settings: a click anywhere else always lands here
		m.catcher:SetAllPoints(UIParent); m.catcher:SetFrameStrata("FULLSCREEN")
		m.catcher:RegisterForClicks("AnyUp")
		m.catcher:SetScript("OnClick", function() m:Hide() end)
		m.catcher:Hide()
		m:EnableKeyboard(true)
		m:SetScript("OnKeyDown", function(self, key)
			if key == "ESCAPE" then self:SetPropagateKeyboardInput(false); self:Hide()
			else self:SetPropagateKeyboardInput(true) end
		end)
		m:SetScript("OnHide", function(self)
			self.catcher:Hide(); self.owner = nil; self.armed = nil
			if self.sub then self.sub:Hide() end; self.subOpener = nil   -- (2.5.0-beta17) its row's list goes with it
		end)
		m.Redraw = function(self) ns.ShowMenu(self.items, nil, true) end
		m.ctlBack = function() return ns.MenuBack(m) end   -- (2.5.0-beta17) a controller's B: out of the list first
		-- Opened from an item, its dots or a section title: when that's no
		-- longer on screen (the window closed), the menu goes too.
		m:SetScript("OnUpdate", function(self)
			if self.owner and not (self.owner.IsVisible and self.owner:IsVisible()) then self:Hide() end
		end)
		m.classicSpec = { template = "DialogBorderTemplate",
			restore = function() Skins:ApplyBackdrop(m); local s = Skins:Current(); m:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end }
		Skins:Register(m, function(fr)
			Skins:ApplyBackdrop(fr); local s = Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
			ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
		end)
		m:Hide()
		ns.menuFrame = m
	end
	if anchor or not keepPlace then m.owner = anchor end   -- (2.0.0-beta12: a menu opened again in place by one of its own rows keeps its owner; a click on a row hides the menu first, which forgets it)
	-- (2.5.0-beta17) another menu, or this one placed anew: a row's list open beside it closes
	if m.sub and m.sub:IsShown() and (m.items ~= items or not keepPlace) then ns.MenuCloseSub(m) end
	ns.DrawMenu(m, items)
	if not keepPlace then
		m:ClearAllPoints()
		local x, cy = GetCursorPosition()
		local sc = UIParent:GetEffectiveScale()
		m:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / sc + 4, cy / sc - 4)
	end
	m.catcher:Show(); m:Show()
	-- (2.5.0-beta3) opened with a controller: its rows drawn again (a scroll arrow), the game's navigation finds them again.
	-- (2.5.0-beta4, Shweep: "when you open alt dropdown it doesn't keep focus there ... check for similar elsewhere") any
	-- of BagSmith's menus, however it was opened, is handed to the controller while one of BagSmith's windows has it
	if ns.Controller and ns.Controller.MenuShown then ns.Controller:MenuShown(m, anchor, keepPlace) end
	return m
end
-- (2.5.0-beta17) A menu's rows drawn on a frame: the menu itself, or a row's list beside it (m.rootMenu: the menu it
-- belongs to). Sized to its rows.
function ns.DrawMenu(m, items)
	local classic = ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()
	local pad = classic and 14 or 6
	if m.items ~= items then m.listOffset, m.offset = nil, 0 end
	m.items, m.pad = items, pad
	-- Width: wide enough for the longest row, up to MENU_MAX; a row still
	-- too long wraps to two lines.
	m.measure = m.measure or m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	local widest = 0
	for _, it in ipairs(items) do
		if it.text then
			m.measure:SetFontObject(it.big and "GameFontNormal" or "GameFontHighlightSmall")
			ns.MenuFace(m.measure, it.font, it.big and "GameFontNormal" or "GameFontHighlightSmall")
			m.measure:SetText(it.text)
			local w = m.measure:GetStringWidth()
			-- (2.5.0-beta6) a value on the row's right (Split Stack's amount): room for it, at its widest
			if it.value then m.measure:SetText(it.valueWidest or it.value); w = w + m.measure:GetStringWidth() + 12 end
			if it.sub then w = w + 16 end   -- (2.5.0-beta17) a row with its own list: its arrow
			widest = math.max(widest, w + (it.icon and 28 or 22) + 10)
		end
	end
	m.measure:SetText("")
	local innerW = math.max(MENU_W - 12, math.min(MENU_MAX, math.ceil(widest)))
	local textRoom = innerW - 32
	for _, it in ipairs(items) do
		local need = 0
		if it.text then
			m.measure:SetFontObject(it.big and "GameFontNormal" or "GameFontHighlightSmall")
			ns.MenuFace(m.measure, it.font, it.big and "GameFontNormal" or "GameFontHighlightSmall")
			m.measure:SetText(it.text); need = m.measure:GetStringWidth()
			if it.value then m.measure:SetText(it.valueWidest or it.value); need = need + m.measure:GetStringWidth() + 12 end
			if it.sub then need = need + 16 end
		end
		it.wrap = need > textRoom
	end
	m.measure:SetText("")
	-- Rows marked group = true (a run of them, like the list of sections)
	-- scroll inside the menu, LIST_MAX at a time, with up/down arrows;
	-- everything before and after them stays put (the item's name, the
	-- actions). The checked one starts in view.
	local first, last
	for i, it in ipairs(items) do if it.group then first = first or i; last = i end end
	local display = {}
	local screenH = (UIParent:GetHeight() or 768) - 40
	-- How many section rows fit: the screen, less every fixed row (title,
	-- gaps), both arrows and the padding. At most 12; if not even 3 fit, the
	-- whole menu scrolls instead (below), so every action stays reachable.
	-- (1.8.0-beta22, after FlareUI) a menu may ask for a taller list (items.listRows: the Font list, 20)
	local LIST_MAX = items.listRows or 12
	if first then
		local fixedH = pad * 2 + 32
		for i, it in ipairs(items) do
			if not it.group then fixedH = fixedH + (it.big and ROW_H + 4 or ROW_H) + (it.wrap and 12 or 0) end
			if it.gap then fixedH = fixedH + 6 end
		end
		-- The tallest section row (a wrapped one is taller) sets how many fit.
		local tallest = ROW_H
		for i = first, last do if items[i].wrap then tallest = ROW_H + 12 end end
		local room = math.floor((screenH - fixedH) / tallest)
		if room < 3 then first = nil else LIST_MAX = math.min(items.listRows or 12, room) end
	end
	if first and (last - first + 1) > LIST_MAX then
		local count = last - first + 1
		local maxOff = count - LIST_MAX
		if not m.listOffset then
			local checked
			for i = first, last do if items[i].checked then checked = i - first + 1 end end
			m.listOffset = checked and math.max(0, math.min(maxOff, checked - math.floor(LIST_MAX / 2))) or 0
		end
		m.listOffset = math.max(0, math.min(maxOff, m.listOffset))
		m.listMax = maxOff
		for i = 1, first - 1 do display[#display + 1] = items[i] end
		display[#display + 1] = { arrow = -1, enabled = m.listOffset > 0 }
		for i = first + m.listOffset, first + m.listOffset + LIST_MAX - 1 do display[#display + 1] = items[i] end
		display[#display + 1] = { arrow = 1, enabled = m.listOffset < maxOff }
		for i = last + 1, #items do display[#display + 1] = items[i] end
	else
		m.listMax = nil
		for i = 1, #items do display[#display + 1] = items[i] end
	end
	-- Anything else too long for the screen (or a screen too short for the
	-- fixed rows) scrolls as a whole. With a section list, it fits as sized.
	local tallestRow = ROW_H
	for _, it in ipairs(display) do
		local h = (it.big and ROW_H + 4 or ROW_H) + (it.wrap and 12 or 0) + (it.gap and 6 or 0)
		if h > tallestRow then tallestRow = h end
	end
	local maxRows = m.listMax and #display or math.max(4, math.floor((screenH - pad * 2) / tallestRow))
	local visible = math.min(#display, maxRows)
	m.maxOffset = m.listMax and 0 or math.max(0, #display - visible)
	-- (1.11.0-beta1, Shweep: "Do we have to worry about any of those drop-downs being too long and not fitting on
	-- the page") A menu that scrolls as a whole showed no sign of it: the wheel moved it, and nothing said there was
	-- more (at the game's largest UI scale the Filters window's + Add a Rule lost its last two entries that way). It
	-- gets the arrows the section list has, in two of its rows: lit when there is more that way, and a click moves it.
	local rowsNow = display
	if m.maxOffset > 0 then
		local room = math.max(2, visible - 2)   -- (the arrows take two of the rows the screen has room for)
		m.maxOffset = #display - room
		m.offset = math.max(0, math.min(m.offset or 0, m.maxOffset))
		rowsNow = { { arrow = -1, enabled = m.offset > 0, whole = true } }
		for i = m.offset + 1, m.offset + room do rowsNow[#rowsNow + 1] = display[i] end
		rowsNow[#rowsNow + 1] = { arrow = 1, enabled = m.offset < m.maxOffset, whole = true }
		visible = #rowsNow
	else
		m.offset = 0
	end
	local y = pad
	for i = 1, visible do
		local it = rowsNow[i]
		local r = m.rows[i]
		if not r then
			r = CreateFrame("Button", nil, m)
			r:SetHeight(ROW_H)
			r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, 0.08)
			r.check = r:CreateTexture(nil, "OVERLAY"); r.check:SetSize(12, 12); r.check:SetPoint("LEFT", 6, 0)
			r.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
			r.arrow = r:CreateTexture(nil, "OVERLAY"); r.arrow:SetSize(16, 16); r.arrow:SetPoint("CENTER")
			r.icon = r:CreateTexture(nil, "OVERLAY"); r.icon:SetSize(14, 14); r.icon:SetPoint("LEFT", 6, 0)
			r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.text:SetPoint("LEFT", 22, 0); r.text:SetPoint("RIGHT", -6, 0)
			r.text:SetJustifyH("LEFT"); r.text:SetWordWrap(false)
			r:SetScript("OnClick", function(self)
				if self.arrowDir then
					if self.arrowWhole then m.offset = (m.offset or 0) + self.arrowDir * 3   -- (1.11.0-beta1: the whole menu's)
					else m.listOffset = (m.listOffset or 0) + self.arrowDir * 3 end
					m:Redraw()
					return
				end
				-- (1.9.0-beta17) a greyed entry with a tip: nothing to do. (2.5.0-beta3) Nor any row with nothing to do (a
				-- title, a greyed entry, a spent arrow): a controller's A reaches rows the mouse can't, and leaves the menu open.
				if not self.fn then return end
				-- (2.5.0-beta17) a row with its own list (Move to Section): a click opens it beside the menu (with a
				-- controller, the choice goes into it); the menu stays
				if self.subItems then ns.MenuOpenSub(m, self, true) return end
				-- (2.5.0-beta4) a two-press entry (Destroy, with a controller): the first press asks on the row itself, a second
				-- within ns.MENU_TWO_STEP seconds does it (as the Loot Helper's own Destroy button: the game refuses a delete
				-- from a pop-up's Yes)
				if self.twoStep then
					local now = GetTime and GetTime() or 0
					if not (m.armed == self.twoItem and now <= (m.armedUntil or 0)) then
						m.armed, m.armedUntil = self.twoItem, now + ns.MENU_TWO_STEP
						self.text:SetText(self.twoStep); self.text:SetTextColor(1, 0.35, 0.3)
						return
					end
				end
				local fn = self.fn; (m.rootMenu or m):Hide(); fn()   -- (2.5.0-beta17: a row of a list beside the menu closes the menu)
			end)
			-- (1.9.0-beta17) an entry's tip on hover (it.tip, with it.tipNote above it), greyed entries included
			r:SetScript("OnEnter", function(self)
				ns.MenuHover(m, self)   -- (2.5.0-beta17) the mouse on a row with its own list opens it; on another, it closes
				if not (self.tipText and ns.TooltipsOK()) then return end
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				ns.TipText(GameTooltip, self.tipTitle or "")
				if self.tipNote then ns.TipLine(GameTooltip, self.tipNote, 1, 0.82, 0) end
				ns.TipLine(GameTooltip, self.tipText, 0.8, 0.8, 0.8, true)
				GameTooltip:Show()
			end)
			r:SetScript("OnLeave", function(self) if self.tipText then GameTooltip:Hide() end end)
			-- (2.5.0-beta9) the mouse wheel over Split Stack's row changes its amount (the wheel is on for that row only)
			r:SetScript("OnMouseWheel", function(self, delta) if self.split then S.StepSplit(self.split, self, delta > 0 and 1 or -1) end end)
			m.rows[i] = r
		end
		r:ClearAllPoints(); r:SetPoint("TOPLEFT", pad, -y); r:SetPoint("TOPRIGHT", -pad, -y)
		r.topOff = y   -- (2.5.0-beta17) from the frame's top: where a list beside it starts
		local s = Skins:Current()
		if it.arrow then
			-- A scroll arrow for the list: lit when there's more that way.
			r.arrowDir = it.enabled and it.arrow or nil
			r.arrowWhole = it.whole and true or nil
			r.arrow:SetTexture(it.arrow < 0 and "Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-Up" or "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
			r.arrow:SetAlpha(it.enabled and 1 or 0.25); r.arrow:Show()
			r.text:SetText(""); r.check:Hide(); r.icon:Hide()
			-- (2.0.0-beta15, Shweep, of an item's menu in beta14: "what's this checkbox box here for at top?") the row
			-- may last have been a choice with a box (a section's Show at Vendor sits on the row the up arrow takes
			-- here), or a pick-one row: an arrow's row wears none of it
			if r.box then r.box:Hide() end
			if r.ring then r.ring:Hide() end
			r.boxed, r.radio, r.ringed = nil, nil, nil
			r.fn = nil
			r.listRow, r.twoStep, r.twoItem, r.macro, r.split, r.subItems = nil, nil, nil, nil, nil, nil
			if r.value then r.value:Hide() end
			if r.subArrow then r.subArrow:Hide() end
			r:SetHeight(16)
			r:EnableMouse(it.enabled and true or false)
			r.hl:SetShown(it.enabled and true or false)
			r:Show()
			y = y + 16
		else
			r.arrowDir, r.arrowWhole = nil, nil
			r.arrow:Hide()
			-- An icon on the left (undo, star, pouch, wallet), where a check would go.
			if it.icon then
				r.icon:SetTexture(it.icon)
				-- (2.7.0-beta4) a greyed row's icon is greyed with its words (unless it has a color of its own)
				if it.iconTint then r.icon:SetVertexColor(it.iconTint[1], it.iconTint[2], it.iconTint[3])
				elseif it.disabled then r.icon:SetVertexColor(s.muted[1], s.muted[2], s.muted[3])
				else r.icon:SetVertexColor(0.9, 0.88, 0.82) end
				-- (2.7.0-beta4) a picture that isn't square keeps its shape (it.iconSize: the key, the bag bar), in the
				-- middle of the place a square one takes
				local iw, ih = MENU_ICON, MENU_ICON
				if it.iconSize then iw, ih = it.iconSize[1], it.iconSize[2] end
				r.icon:SetSize(iw, ih)
				r.icon:ClearAllPoints(); r.icon:SetPoint("LEFT", 6 + (MENU_ICON - iw) / 2, 0)
				r.icon:Show()
			else
				r.icon:Hide()
			end
			r.text:ClearAllPoints(); r.text:SetPoint("LEFT", it.icon and 26 or 22, 0)
			-- (2.5.0-beta6) a value on the right (Split Stack's amount, in the accent's color), the name beside it
			-- (2.5.0-beta17) a row with its own list: the game's own arrow for a menu's list at its right
			local rightPad = 6
			if it.sub then
				if not r.subArrow then
					r.subArrow = r:CreateTexture(nil, "OVERLAY"); r.subArrow:SetSize(12, 12); r.subArrow:SetPoint("RIGHT", -2, 0)
					r.subArrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
				end
				r.subArrow:Show()
				rightPad = 18
			elseif r.subArrow then
				r.subArrow:Hide()
			end
			if it.value then
				if not r.value then
					r.value = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
					r.value:SetJustifyH("RIGHT"); r.value:SetWordWrap(false)
				end
				r.value:ClearAllPoints(); r.value:SetPoint("RIGHT", -rightPad, 0)
				r.value:SetText(it.value); r.value:SetTextColor(Skins:Accent()); r.value:Show()
				r.text:SetPoint("RIGHT", r.value, "LEFT", -6, 0)
			else
				if r.value then r.value:Hide() end
				r.text:SetPoint("RIGHT", -rightPad, 0)
			end
			-- The item's name: one size larger, in its quality color.
			r.text:SetFontObject(it.big and "GameFontNormal" or "GameFontHighlightSmall")
			ns.MenuFace(r.text, it.font, it.big and "GameFontNormal" or "GameFontHighlightSmall")   -- (1.8.0) a row in its own face (the Font setting)
			r.text:SetWordWrap(it.wrap and true or false)
			r:SetHeight((it.big and ROW_H + 4 or ROW_H) + (it.wrap and 12 or 0))
			r.text:SetText(it.text or "")
			-- (1.8.0-beta22, after FlareUI) a pick-one list (it.radio) shows round marks, the chosen one filled; a toggle a tick
			if it.radio then
				r.check:SetTexture("Interface\\Buttons\\UI-RadioButton")
				if it.checked then r.check:SetTexCoord(0.25, 0.5, 0, 1) else r.check:SetTexCoord(0, 0.25, 0, 1) end
				r.check:SetSize(14, 14); r.check:Show()
			else
				r.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check"); r.check:SetTexCoord(0, 1, 0, 1)
				r.check:SetSize(12, 12); r.check:SetShown(it.checked and true or false)
			end
			r.radio = it.radio and true or nil
			-- (2.0.0-beta15, Shweep, of the filled mark in beta14's pick-one lists: "these radio buttons when selected
			-- don't have a circle around them like the empty") the game's filled mark is the dot alone, made to sit
			-- on its ring: the ring is drawn under it, where the empty mark's ring is
			local ringed = (it.radio and it.checked) and true or nil
			if ringed then
				if not r.ring then
					r.ring = r:CreateTexture(nil, "ARTWORK"); r.ring:SetTexture("Interface\\Buttons\\UI-RadioButton")
					r.ring:SetTexCoord(0, 0.25, 0, 1); r.ring:SetSize(14, 14); r.ring:SetPoint("LEFT", 6, 0)
				end
				r.ring:Show()
			elseif r.ring then
				r.ring:Hide()
			end
			r.ringed = ringed
			-- (2.0.0-beta13, Shweep, of the bag sorting menus: "we could use some boxes to check in those menus for
			-- this, otherwise it's not a good UX") a toggle that asks for one (it.box) has a box to tick, empty when
			-- off: the game's own menu box and tick where the client has them, its old checkbox otherwise (whose
			-- picture has a margin, so it is drawn a little larger and further left).
			local boxed = (it.box and not it.radio) and true or nil
			r.check:ClearAllPoints()
			if boxed then
				if not r.box then r.box = r:CreateTexture(nil, "ARTWORK") end
				local boxAtlas, tickAtlas = ns.MenuBoxArt()
				local size = boxAtlas and 14 or 20
				r.box:ClearAllPoints(); r.box:SetPoint("LEFT", boxAtlas and 4 or 1, 0); r.box:SetSize(size, size)
				if boxAtlas then r.box:SetAtlas(boxAtlas) else r.box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up"); r.box:SetTexCoord(0, 1, 0, 1) end
				if tickAtlas then r.check:SetAtlas(tickAtlas) end
				r.check:SetSize(size, size)
				r.check:SetPoint("CENTER", r.box, "CENTER", boxAtlas and 1 or 0, boxAtlas and 1 or 0)
				r.box:Show()
			else
				if r.box then r.box:Hide() end
				r.check:SetPoint("LEFT", 6, 0)
			end
			r.boxed = boxed
			r.fn = (not it.disabled and not it.title) and (it.onClick or (it.sub and ns.MenuNoop)) or nil
			r.subItems = (r.fn and it.sub) or nil   -- (2.5.0-beta17) its own list (a function that gives its rows)
			-- (2.5.0-beta4) for a controller: a row of the section list (it scrolls as you move past its ends), a two-press
			-- entry, and an entry the game must do itself (A is bound to BagSmith's secure button while it's chosen)
			r.listRow = it.group and true or nil
			r.twoStep, r.twoItem = it.twoStep, it.twoStep and it or nil
			r.macro = (r.fn and it.macro) or nil
			r.split = (r.fn and it.split) or nil   -- (2.5.0-beta6) Split Stack's amount: the shoulders change it while chosen
			if r.EnableMouseWheel then r:EnableMouseWheel(r.split ~= nil) end   -- (2.5.0-beta9) and the mouse wheel over it
			r.tipTitle, r.tipNote, r.tipText = it.text, it.tipNote, it.tip
			r:EnableMouse(r.fn ~= nil or it.tip ~= nil)
			if it.color then r.text:SetTextColor(it.color[1], it.color[2], it.color[3])
			elseif it.title then r.text:SetTextColor(Skins:Accent())
			elseif it.disabled then r.text:SetTextColor(unpack(s.muted))
			else r.text:SetTextColor(unpack(s.text)) end
			r.hl:SetShown(r.fn ~= nil)
			r:Show()
			y = y + (it.big and ROW_H + 4 or ROW_H) + (it.wrap and 12 or 0) + (it.gap and 6 or 0)
		end
	end
	for j = visible + 1, #m.rows do m.rows[j]:Hide() end
	if not m.wheelSet then
		m:EnableMouseWheel(true)
		m:SetScript("OnMouseWheel", function(self, delta)
			if self.listMax then
				self.listOffset = math.max(0, math.min(self.listMax, (self.listOffset or 0) - delta * 3))
			elseif (self.maxOffset or 0) > 0 then
				self.offset = math.max(0, math.min(self.maxOffset, (self.offset or 0) - delta * 3))
			else
				return
			end
			self:Redraw()
		end)
		m.wheelSet = true
	end
	m:SetSize(innerW + pad * 2, y + pad)
end
-- (2.5.0-beta17, a tester on beta15: "i need to press down a lot in this to get to share or disenchant opt"; Shweep:
-- "maybe a subpop out menu and condense? can bring this to mouse users too", then "yes flyout") A row's own list (it.sub,
-- a function that gives its rows; Move to Section's sections) opens beside the menu, as the game's own menus do: with the
-- mouse when pointed at, staying while the pointer goes over to it; with a controller on A or the way it opened (the
-- list is part of the menu for the game's navigation: a child of it). Its first row level with the row that opened it, on
-- the right, or on the left with no room there. A row of it picked closes the menu.
ns.MENU_LIST_LINGER = 0.3   -- seconds the list stays after the pointer moves to another row of the menu
function ns.MenuNoop() end
local function listFrameOf(m)
	if m.sub then return m.sub end
	local sub = CreateFrame("Frame", "BagSmithMenuList", m, "BackdropTemplate")
	sub:SetFrameStrata("FULLSCREEN_DIALOG"); sub:SetFrameLevel((m:GetFrameLevel() or 1) + 20)
	sub:SetClampedToScreen(true); sub:EnableMouse(true)
	sub.rows, sub.rootMenu = {}, m
	sub.Redraw = function(self)
		ns.DrawMenu(self, self.items)
		if ns.Controller and ns.Controller.MenuListShown then ns.Controller:MenuListShown(m, self, m.subOpener, false) end
	end
	sub.classicSpec = { template = "DialogBorderTemplate",
		restore = function() Skins:ApplyBackdrop(sub); local s = Skins:Current(); sub:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end }
	Skins:Register(sub, function(fr)
		Skins:ApplyBackdrop(fr); local s = Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
	end)
	sub:Hide()
	m.sub = sub
	return sub
end
-- Opens row's list beside menu m (enter: a click or A; with a controller the choice goes into it). The list, or nil.
function ns.MenuOpenSub(m, row, enter)
	local make = row and row.subItems
	if not (make and m and m:IsShown()) then return nil end
	local sub = listFrameOf(m)
	m.subCloseToken = (m.subCloseToken or 0) + 1   -- a close on its way: off
	if not (sub:IsShown() and m.subOpener == row) then
		local items = type(make) == "function" and make() or make
		if type(items) ~= "table" then return nil end
		ns.DrawMenu(sub, items)
		m.subOpener = row
		local dy = -(row.topOff or 0) + (sub.pad or 6)
		local okR, right = pcall(m.GetRight, m)
		local sw = UIParent and UIParent.GetWidth and UIParent:GetWidth() or 0
		sub:ClearAllPoints()
		if okR and right and sw > 0 and right + (sub:GetWidth() or 0) + 2 > sw then
			sub:SetPoint("TOPRIGHT", m, "TOPLEFT", -2, dy); sub.side = "left"
		else
			sub:SetPoint("TOPLEFT", m, "TOPRIGHT", 2, dy); sub.side = "right"
		end
		sub:Show()
	end
	if ns.Controller and ns.Controller.MenuListShown then ns.Controller:MenuListShown(m, sub, row, enter) end
	return sub
end
function ns.MenuCloseSub(m)
	if not m then return end
	m.subCloseToken = (m.subCloseToken or 0) + 1
	if m.sub then m.sub:Hide() end
	m.subOpener = nil
end
-- A controller's B on the menu: out of the list back to its row, else the menu closes.
function ns.MenuBack(m)
	if m.sub and m.sub:IsShown() then
		local row = m.subOpener
		ns.MenuCloseSub(m)
		if row and ns.Controller and ns.Controller.TargetIn then
			ns.Controller:TargetIn(m, row)
			if ns.Controller.MenuChosen then ns.Controller:MenuChosen(m, row) end
		end
		return true
	end
	m:Hide()
	return true
end
-- The mouse on a row of the menu (not with a controller, which opens the list with A and leaves it with B): a row with a
-- list opens it; another row closes it after a moment, unless the pointer is on the list by then.
function ns.MenuHover(m, row)
	if m.rootMenu or m.ctlOpen then return end
	if row.subItems then ns.MenuOpenSub(m, row); return end
	local sub = m.sub
	if not (sub and sub:IsShown()) then return end
	local token = (m.subCloseToken or 0) + 1
	m.subCloseToken = token
	C_Timer.After(ns.MENU_LIST_LINGER, function()
		if m.subCloseToken ~= token or not sub:IsShown() then return end
		if sub.IsMouseOver and sub:IsMouseOver() then return end
		ns.MenuCloseSub(m)
	end)
end

------------------------------------------------------------------------
-- A name prompt.
------------------------------------------------------------------------
-- maxLetters (optional, default 40) and note (an optional muted line under the box).
function ns.Prompt(title, default, onOK, maxLetters, note)
	local f = ns.promptFrame
	if not f then
		f = CreateFrame("Frame", "BagSmithPrompt", UIParent, "BackdropTemplate")
		f:SetSize(320, 124); f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
		f:SetMovable(true); f:RegisterForDrag("LeftButton")   -- movable like every other dialog (1.1.0)
		f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
		f:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
		f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 16, -14)
		f.edit = CreateFrame("EditBox", "BagSmithPromptBox", f, "InputBoxTemplate")
		f.edit:SetHeight(22); f.edit:SetPoint("TOPLEFT", 22, -44); f.edit:SetPoint("TOPRIGHT", -18, -44)
		f.edit:SetAutoFocus(false); f.edit:SetMaxLetters(40)
		f.err = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.err:SetPoint("TOPLEFT", 18, -72); f.err:SetPoint("TOPRIGHT", -18, -72)
		f.err:SetJustifyH("LEFT"); f.err:SetTextColor(1, 0.4, 0.4)
		local function ok()
			local fn = f.onOK
			local done, why = true, nil
			if fn then done, why = fn(f.edit:GetText()) end
			if done then f:Hide() else f.err:SetTextColor(1, 0.4, 0.4); f.err:SetText(why or "") end
		end
		f.ok = ns.TextButton(f, L["Save"], 70, ok); f.ok:SetHeight(24); f.ok:SetPoint("BOTTOMRIGHT", -14, 12)
		f.cancel = ns.TextButton(f, L["Cancel"], 70, function() f:Hide() end); f.cancel:SetHeight(24)
		f.cancel:SetPoint("RIGHT", f.ok, "LEFT", -6, 0)
		f.edit:SetScript("OnEnterPressed", ok)
		f.edit:SetScript("OnEscapePressed", function() f:Hide() end)
		f:SetScript("OnHide", function() f.edit:ClearFocus() end)
		f.classicSpec = ns.Classic.DialogSpec(f, { restore = function() Skins:ApplyBackdrop(f); local s = Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end })
		Skins:Register(f, function(fr)
			Skins:ApplyBackdrop(fr); local s = Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
			fr.title:SetTextColor(unpack(s.heading))
			ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
		end)
		f:Hide()
		ns.promptFrame = f
		-- (2.5.0-beta10) with a controller, it takes it (Select and Back on its strip), starting on its box
		if ns.Controller and ns.Controller.WatchPopup then
			ns.Controller:WatchPopup(f, function(fr) return fr.edit end, "basic")
			ns.Controller:TypingBox(f.edit)
			f.edit.bsTitle = function() return f.title:GetText() end   -- (2.5.0-beta12) the keyboard's title strip (Classic)
		end
	end
	f.title:SetText(title)
	if ns.Classic then ns.Classic:RefreshTitle(f) end
	if note then local s = Skins:Current(); f.err:SetTextColor(s.muted[1], s.muted[2], s.muted[3]); f.err:SetText(note)
	else f.err:SetText("") end
	f.edit:SetMaxLetters(maxLetters or 40)
	f.onOK = onOK
	f.edit:SetText(default or "")
	f:Show()
	-- (2.5.0-beta10) handed to the controller: its keyboard opens on the box at once, as a phone's does
	local C = ns.Controller
	if f.ctlOpen and C and C.TypeIn and C:TypeIn(f.edit) then return f end
	f.edit:SetFocus(); f.edit:HighlightText()
	return f
end

------------------------------------------------------------------------
-- New / rename / delete a custom section
------------------------------------------------------------------------
function S:PromptNew(thenMove)
	local db = ns.db
	return ns.Prompt(L["New Section"], "", function(text)
		if ns.db ~= db then return true end   -- the profile changed: this was for the old one
		local id, why = S:Create(text)
		if not id then return false, why end
		if thenMove then S:Move(thenMove, id) end
		return true
	end)
end
function S:PromptRename(id)
	local db = ns.db
	return ns.Prompt(L["Rename Section"], S:Label(id), function(text) if ns.db ~= db then return true end return S:Rename(id, text) end)
end
function S:ConfirmDelete(id, anchor)
	local n = S:ItemCount(id)
	local what = n > 0 and ns.LN("Its %d item goes back to its own section.", "Its %d items go back to their own sections.", n):format(n) or L["It has no items."]
	local db = ns.db
	ns.Confirm(anchor or UIParent, L["Delete the section \"%s\"? %s"]:format(S:Label(id), what), function() if ns.db == db then S:Delete(id) end end)
	if ns.Popups.confirm then ns.Popups.confirm.sections = true end
end

------------------------------------------------------------------------
-- The item menu (Alt+Left-click, or the Move to Section keybinding)
------------------------------------------------------------------------
local UNDO = "Interface\\AddOns\\BagSmith\\Media\\ui-undo.tga"
local STAR = "Interface\\AddOns\\BagSmith\\Media\\ui-star.tga"
local POUCH = "Interface\\AddOns\\BagSmith\\Media\\ui-pouch.tga"
local WALLET = "Interface\\AddOns\\BagSmith\\Media\\ui-wallet.tga"
local CHAT = "Interface\\AddOns\\BagSmith\\Media\\ui-chat.tga"   -- (2.5.0-beta4, Shweep: "Share in Chat needs a Chat bubble icon")
local DE_ICON = "Interface\\AddOns\\BagSmith\\Media\\ui-disenchant.tga"
-- (2.7.0-beta4, Shweep on the item's menu: "can we give the other actions here their own icons / move to section would us
-- the same icon as sections in settings / give me ideas for others", then of the ideas: "all those icons sound good and a
-- red X is preferred") Every entry of the item's menu has an icon now, each one a picture BagSmith already uses for the
-- same thing: the gamepad for Bind to Action Bar (Frames/BindBar.lua), two separate squares for Split Stack (the stacks'
-- "not merged" mark), Settings' own Sections icon for Move to Section, a pawprint for Feed Pet, the bag bar's mark for
-- swapping a bag in, the key for the note on a key, the Gear Sets button's sword and shield for "In gear set", and a red
-- X for Destroy. The key and the bag bar's mark are not square, so they keep their shape (iconSize).
local M_ICON = "Interface\\AddOns\\BagSmith\\Media\\"
S.ICONS = {
	bind = M_ICON .. "ui-controller.tga", split = M_ICON .. "ui-merge-off.tga", sections = M_ICON .. "ui-set-sections.tga",
	feed = M_ICON .. "ui-paw.tga", swap = M_ICON .. "ui-bagbar.tga", key = M_ICON .. "ui-key.tga",
	gearSet = M_ICON .. "ui-sword-shield.tga", destroy = M_ICON .. "ui-close.tga",
}
S.ICON_SIZES = { key = { 7, 14 }, swap = { 16, 4 } }
S.KEY_NOTE = L["Keys always stay in Keys."]
S.MOVE_ROW = L["Move to Section"]   -- (2.5.0-beta17) one row; its sections in a list beside the menu
S.MOVE_HERE = L["Move Here"]
S.SHARE = L["Share in Chat"]
-- (2.5.0-beta3) An item's link into the chat box being typed in, else a new one (as the game's own bags do).
-- (2.5.0-beta16, a tester on beta15: "Linking item in chat cause action block") With the Controller UI on, BagSmith never
-- opens chat itself: opened from an addon's code, the game's chat open runs its controller code under BagSmith's mark and
-- keeps the chat box it chose (ACTIVE_CHAT_EDIT_BOX, LAST_ACTIVE_CHAT_EDIT_BOX) with that mark, so every later open by
-- the player's own button read it and the game blocked its controller bars (SetPreferredGamepadInteractTarget) until a
-- /reload. Nor the game's InsertLink: on a chat box open but not being typed in, it calls SetFocus, the same open. So:
-- the link goes straight into a chat box being typed in (Insert only); otherwise BagSmith holds it for a minute and puts
-- it in when the player opens chat by their own press (the game's Open Chat passes no text, so nothing overwrites it).
S.SHARE_WAIT = L["Open your chat and the link will be waiting there."]
S.SHARE_HOLD = 60
-- The chat box being typed in, if any: the game's active one, with the keyboard's focus, and no text of the game's own
-- about to be set (OpenChat with text sets it on the box's next frame).
function S:TypingChatBox()
	local U = ChatFrameUtil
	local box
	if U and type(U.GetActiveWindow) == "function" then box = U.GetActiveWindow()
	elseif type(ChatEdit_GetActiveWindow) == "function" then box = ChatEdit_GetActiveWindow() end
	if box and box.HasFocus and box:HasFocus() and box.setText ~= 1 and type(box.Insert) == "function" then return box end
	return nil
end
local function controllerUI() return ns.Controller and ns.Controller.On and ns.Controller:On() and true or false end
-- An item's link, put into whatever is being typed in (the Shift+click of BagSmith's item buttons, 1.4.1). True when it
-- went somewhere. With the Controller UI on, a chat box is only written into while it's being typed in, never focused
-- by BagSmith (the game's InsertLink would). The global ChatEdit_InsertLink first, as before: the Currency Drawer's
-- box listens to it.
function S:LinkToChat(link)
	if not link then return false end
	if controllerUI() then
		local box = S:TypingChatBox()
		if box then box:Insert(link) return true end
		local U = ChatFrameUtil
		local open = (U and type(U.GetActiveWindow) == "function" and U.GetActiveWindow())
			or (type(ChatEdit_GetActiveWindow) == "function" and ChatEdit_GetActiveWindow())
		if open then return false end
	end
	local insert = (type(ChatEdit_InsertLink) == "function" and ChatEdit_InsertLink)
		or (ChatFrameUtil and type(ChatFrameUtil.InsertLink) == "function" and ChatFrameUtil.InsertLink)
	return insert and insert(link) and true or false
end
-- The held link goes in from BagSmith's own frame, a frame after the player's open, never from inside the game's.
function S:PassHeldLink()
	local w = S.chatWatch
	if not S.heldLink or (GetTime() > (S.heldUntil or 0)) then
		S.heldLink, S.heldUntil = nil, nil
		if w then w:Hide() end
		return false
	end
	local box = S:TypingChatBox()
	if not box then return false end
	local link = S.heldLink
	S.heldLink, S.heldUntil = nil, nil
	if w then w:Hide() end
	box:Insert(link)
	return true
end
function S:HoldLink(link)
	S.heldLink, S.heldUntil = link, GetTime() + S.SHARE_HOLD
	if not S.chatWatch then
		S.chatWatch = CreateFrame("Frame")
		S.chatWatch:SetScript("OnUpdate", function() S:PassHeldLink() end)
	end
	S.chatWatch:Show()
	ns:Print(S.SHARE_WAIT)
end
function S:ShareInChat(rec)
	local link = rec and rec.link
	if not link and rec and rec.bag and rec.slot and C_Container and C_Container.GetContainerItemLink then
		link = C_Container.GetContainerItemLink(rec.bag, rec.slot)
	end
	if not link then return false end
	if controllerUI() then
		local box = S:TypingChatBox()
		if box then box:Insert(link) else S:HoldLink(link) end
		return true
	end
	local U = ChatFrameUtil
	if U and type(U.InsertLink) == "function" then
		if not U.InsertLink(link) and type(U.OpenChat) == "function" then U.OpenChat(link) end
		return true
	end
	if type(ChatEdit_InsertLink) == "function" then
		if not ChatEdit_InsertLink(link) and type(ChatFrame_OpenChat) == "function" then ChatFrame_OpenChat(link) end
		return true
	end
	return false
end
-- (2.5.0-beta4) More Actions' own entries with a controller. What the game must do itself (Disenchant, Feed Pet: spells
-- on the item) carry a macro: while one is chosen, A is bound to BagSmith's secure button (Core/Controller.lua); the
-- row's own click is only reached if the game kept A for itself, and says so.
S.DESTROY = L["Destroy"]
S.DESTROY_AGAIN = L["Press again to destroy it"]
S.DESTROY_COLOR = { 1, 0.35, 0.3 }
S.MENU_REFUSED = L["The game didn't let BagSmith's menu do that. %s"]
local function spellName(id, fallback)
	local get = (C_Spell and C_Spell.GetSpellName) or GetSpellInfo
	local ok, name = pcall(get, id)
	return (ok and type(name) == "string" and name ~= "") and name or fallback
end
S.DISENCHANT_SPELL, S.FEED_PET_SPELL = 13262, 6991
function S:ControllerActions(rec, owner)
	local out = {}
	if not (rec and rec.bag and rec.slot and not rec.empty) then return out end
	local info = C_Container and C_Container.GetContainerItemInfo and C_Container.GetContainerItemInfo(rec.bag, rec.slot)
	-- (2.6.0-beta7, the self-audit, finding 1) These act on a bag slot (Disenchant and Feed Pet by a macro that names only
	-- the slot), so they are offered only for an item that is in that slot of your own bags now: never for a saved
	-- item of another character, a Global Inventory row, or a slot that holds something else by now.
	if rec.global or (C_Container and C_Container.GetContainerItemInfo and not (info and info.itemID == rec.itemID)) then return out end
	-- (2.7.0-beta1, Shweep: "Bind to Action Bar", the holiday surprise for gamepad players) first, for an item you can
	-- use: BagSmith's own chooser of a bar button (Frames/BindBar.lua); greyed in combat, when the game locks the bars
	local bind = ns.BindBar and ns.BindBar.MenuEntry and ns.BindBar:MenuEntry(rec, owner)
	if bind then out[#out + 1] = bind end
	local count = (info and info.stackCount) or rec.count or 1
	if count > 1 and not (info and info.isLocked) and owner then
		-- (2.5.0-beta6) the amount on the row, from 1; A splits that many off
		local split = { amount = 1, count = count, max = count - 1 }
		local it = { text = S.SPLIT, icon = S.ICONS.split, split = split, tip = S.SPLIT_TIP, onClick = function() S:SplitFromMenu(rec, split.amount) end }
		it.value = S.SplitValue(split)
		it.valueWidest = S.SplitValue({ amount = split.max, count = count })
		split.item = it
		out[#out + 1] = it
	end
	local q = rec.quality or 0
	if ns.Disenchant and ns.Disenchant.Known and ns.Disenchant:Known() and q >= 2 and q <= 4 and (rec.classID == 2 or rec.classID == 4) then
		out[#out + 1] = { text = L["Disenchant"], icon = DE_ICON,
			macro = ("/cast %s\n/use %d %d"):format(spellName(S.DISENCHANT_SPELL, "Disenchant"), rec.bag, rec.slot),
			onClick = function() ns:Print(S.MENU_REFUSED, L["Try the Disenchant Helper instead."]) end }
	end
	-- (2.5.0-beta16, a tester on beta15: "Put on action bar option is not working, it's instantly cause action block")
	-- The game's own way is not used (beta5 to beta15 did): its action bar edit mode (BindItem) only works from the
	-- game's own bag menu. Started from an addon's menu, its controller bars ran under BagSmith's mark and the game
	-- blocked them (SetPreferredGamepadInteractTarget), and a pcall can't catch that. (2.7.0-beta1) Bind to Action Bar,
	-- above, is BagSmith's own chooser instead and never opens that screen.
	local class = UnitClass and select(2, UnitClass("player"))
	if class == "HUNTER" and UnitExists and UnitExists("pet") and not (UnitIsDead and UnitIsDead("pet")) and rec.classID == 0 and rec.subclassID == 5 then
		out[#out + 1] = { text = L["Feed Pet"], icon = S.ICONS.feed,
			macro = ("/cast %s\n/use %d %d"):format(spellName(S.FEED_PET_SPELL, "Feed Pet"), rec.bag, rec.slot),
			onClick = function() ns:Print(S.MENU_REFUSED, L["Use Feed Pet from your spellbook or action bar instead."]) end }
	end
	return out
end
-- (2.5.0-beta6, a tester on beta5: "any item move in bag ... and then press split on anything", the game "very upset
-- right when split menu opens") With a controller BagSmith never opens the game's own split box: opened from an addon's
-- code it left the game's controller handling refusing the D-pad ("Interface action failed") until a /reload. The amount
-- is chosen on the menu's row (the shoulders, while the row is chosen; Core/Controller.lua) and the split is BagSmith's
-- own call, which the game allows. From 1 to one less than the stack (all of it is just picking it up).
S.SPLIT = L["Split Stack"]
S.SPLIT_MOVED = L["That stack moved, so nothing was split."]
function S.SplitValue(split)
	local C = ns.Controller
	local less, more = C and C.KeyName and C:KeyName("PREV") or "LB", C and C.KeyName and C:KeyName("NEXT") or "RB"
	return L["%s  %d of %d  %s"]:format(less, split.amount, split.count, more)
end
-- (2.5.0-beta9) One step of the amount on Split Stack's row, from the shoulders (Core/Controller.lua: SplitStep) or the
-- mouse wheel over the row: from 1 to one less than the stack. True when it changed.
S.SPLIT_TIP = L["The shoulder buttons or the mouse wheel change the amount."]
function S.StepSplit(split, row, by)
	if not split then return false end
	local n = math.max(1, math.min(split.max or 1, (split.amount or 1) + (by or 0)))
	if n == split.amount then return false end
	split.amount = n
	local text = S.SplitValue(split)
	if split.item then split.item.value = text end
	if row and row.split == split and row.value then row.value:SetText(text) end
	return true
end
function S:SplitFromMenu(rec, amount)
	if not (rec and rec.bag and rec.slot) or InCombatLockdown() or CursorHasItem() then return false end
	local info = C_Container.GetContainerItemInfo(rec.bag, rec.slot)
	local count = info and info.stackCount or 0
	if not info or info.isLocked or count < 2 or (rec.itemID and info.itemID ~= rec.itemID) then ns:Print(S.SPLIT_MOVED); return false end
	local n = math.max(1, math.min(count - 1, math.floor(amount or 1)))
	if ns.NoteSplit then ns:NoteSplit(rec.bag, rec.slot, info.itemID) end   -- (2.4.0-beta1) the stack split off keeps its own row
	C_Container.SplitContainerItem(rec.bag, rec.slot, n)
	return true
end
-- Destroy, from the controller's menu, on its second press: the item picked up from its slot (still the same item)
-- and deleted, and checked gone; if the game refuses, it goes back to its slot and chat says so (the Loot Helper's way).
S.DESTROY_BLOCKED = L["The game wouldn't let BagSmith destroy that, so it's back in your bags. You can still drag it out of your bags to destroy it yourself."]
S.DESTROY_MOVED = L["That item moved, so nothing was destroyed."]
function S:DestroyFromMenu(rec)
	if not (rec and rec.bag and rec.slot and rec.itemID) then return false end
	if InCombatLockdown() then ns:Print(L["Not in combat."]); return false end
	local info = C_Container.GetContainerItemInfo(rec.bag, rec.slot)
	if not (info and info.itemID == rec.itemID) or info.isLocked then ns:Print(S.DESTROY_MOVED); return false end
	ClearCursor()
	C_Container.PickupContainerItem(rec.bag, rec.slot)
	local kind, id = GetCursorInfo()
	if not (kind == "item" and id == rec.itemID) then ClearCursor(); ns:Print(S.DESTROY_MOVED); return false end
	local ok = pcall(DeleteCursorItem)
	kind, id = GetCursorInfo()
	if ok and not (kind == "item" and id == rec.itemID) then return true end
	ClearCursor()
	ns:Print(S.DESTROY_BLOCKED)
	return false
end
-- opts.controller (2.5.0-beta3, More Actions on a controller): Share in Chat at the end (a mouse shift-clicks for that);
-- (2.5.0-beta10) the entries that need typing are back (the controller's keyboard)
function S:ItemMenu(rec, owner, opts)
	local ctl = opts and opts.controller
	if not (rec and rec.itemID) then return end
	local id = rec.itemID
	local db = ns.db
	local function guard(fn) return function() if ns.db == db then fn() end end end
	local moved = S:MovedTo(id)
	local own = rec.ownCat or ns:Categorize(rec)
	-- (1.10.0-beta5) the section it's in on the tab the menu was opened from (a section can show on some tabs only)
	local sheet
	do
		local x, depth = owner, 0
		while x and depth < 10 do
			if type(x.view) == "table" and x.view.st then sheet = x.view.st.sheet; break end
			x = x.GetParent and x:GetParent(); depth = depth + 1
		end
	end
	local current = S:Apply(rec, own, sheet)   -- (1.10.0-beta1) where you put it, or the section whose rules it fits
	local q = rec.quality or 1
	local qc = (ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]) or nil
	local items = { { text = rec.name or ("Item " .. id), title = true, big = true, gap = not moved, color = qc and { qc.r, qc.g, qc.b } or nil } }
	-- (2.4.1) a key stays in Keys: no section choices, no new sections from it, no new star (one it already has can still
	-- be taken off); its junk and currency marks as for any item
	local isKey = own == "Keys"
	if isKey then
		items[1].gap = false
		items[#items + 1] = { text = S.KEY_NOTE, icon = S.ICONS.key, iconSize = S.ICON_SIZES.key, disabled = true, gap = true }
	end
	-- In a gear set: it shows in the set's section whatever its section is,
	-- so say so right under the name.
	local sets = ns.GearSets and ns.GearSets:SetsOf(rec)
	if sets then
		items[1].gap = false
		local names = ns.AndList(sets)
		items[#items + 1] = { text = (#sets == 1 and L["In gear set %s"] or L["In gear sets %s"]):format(names), icon = S.ICONS.gearSet, disabled = true, gap = not moved }
	end
	-- (2.5.0-beta4) with a controller, what the game's own bags offer first: Split Stack, Disenchant, Feed Pet
	if ctl then
		local acts = S:ControllerActions(rec, owner)
		if #acts > 0 then
			items[#items].gap = false
			for _, a in ipairs(acts) do items[#items + 1] = a end
			items[#items].gap = true
		end
	end
	-- (2.5.0-beta15, Shweep on beta14) a bag with every bag slot full: which worn bag to swap it in for, the list a
	-- refused right-click offers (Core/SwapHint.lua); your own bags only
	local H = ns.SwapHint
	if H and H.CanOfferFor and not rec.global and not ns.ui.owner and H:CanOfferFor(rec.bag, rec.slot, id) then
		items[#items].gap = false
		items[#items + 1] = { text = H.MENU_ENTRY, icon = S.ICONS.swap, iconSize = S.ICON_SIZES.swap, onClick = guard(function() H:OfferFor(rec.bag, rec.slot, id, owner) end), gap = true }
	end
	-- Moved: the way back comes first, right under the name.
	if moved and not isKey then
		items[#items + 1] = { text = L["Reset to Its Original Section (%s)"]:format(S:Label(own)), icon = UNDO, onClick = guard(function() S:Clear(id) end), gap = true }
	end
	-- (2.5.0-beta17, a tester on beta15: "i need to press down a lot in this to get to share or disenchant opt"; Shweep:
	-- "maybe a subpop out menu and condense? can bring this to mouse users too", then "yes flyout") Move to Section is one
	-- row, the item's section on its right; its sections open in a list beside the menu (ns.MenuOpenSub), with the mouse
	-- when pointed at, with a controller on A or Right. The list is what the menu listed before: a round mark on the
	-- section that holds it, (default), (on a tab), New Section... and New Section From This Item... at its end.
	if not isKey then
		local function sectionList()
			local list = {}
			for _, sec in ipairs(S:Targets()) do
				-- The item's default section is marked; picking it moves the item back.
				local label = sec == own and L["%s (default)"]:format(S:Label(sec)) or S:Label(sec)
				-- (1.10.0-beta5) a section that isn't shown on this tab says where it is
				local sc = S:Custom(sec)
				if sc and sc.sheets and not S:OnSheet(sc, sheet) then label = L["%s (on %s)"]:format(label, S:SheetsText(sc.sheets)) end
				-- (2.0.0-beta14, Shweep: "Round marks on the four pick-one lists") one section holds the item: a round mark
				list[#list + 1] = { text = label, radio = true, checked = sec == current, group = true, onClick = guard(function() S:Move(id, sec) end) }
			end
			if #list > 0 then list[#list].gap = true end
			-- (2.5.0-beta10) with a controller too, now that it can type a name (its keyboard)
			list[#list + 1] = { text = L["New Section..."], onClick = guard(function() S:PromptNew(id) end) }
			-- (1.10.0-beta1) a section that fills itself with items like this one
			list[#list + 1] = { text = L["New Section From This Item..."], onClick = guard(function() S:PromptFromItem(rec) end) }
			-- with a controller, as many sections as the screen has room for (the list scrolls as you move past its ends)
			if ctl then list.listRows = 99 end
			list.selectWord = S.MOVE_HERE   -- the controller's strip, while in the list
			return list
		end
		items[#items + 1] = { text = S.MOVE_ROW, icon = S.ICONS.sections, value = current and S:Label(current) or nil, sub = sectionList, gap = true }
	end
	if ns.Marks then
		local fav = ns.Marks:IsFavorite(id)
		if fav or not isKey then
			items[#items + 1] = { text = fav and L["Remove from Favorites"] or L["Favorite"], icon = STAR, iconTint = fav and { 1, 0.82, 0 } or nil, onClick = guard(function() ns.Marks:ToggleFavorite(rec) end) }
		end
	end
	if ns.Junk then
		local marked = ns.Junk:Marked(id)
		local can = marked or (ns.Junk.Markable and ns.Junk:Markable(rec))
		items[#items + 1] = { text = marked and L["Unmark as Junk"] or L["Mark as Junk"], icon = POUCH, disabled = not can, onClick = guard(function() ns.Junk:Toggle(rec) end) }
	end
	if ns.Marks then
		local tracked = ns.Marks:IsTracked(id)
		items[#items + 1] = { text = tracked and L["Stop Tracking as Currency"] or L["Track as Currency"], icon = WALLET, onClick = guard(function() ns.Marks:ToggleCurrency(rec) end) }
	end
	if ctl then
		items[#items + 1] = { text = S.SHARE, icon = CHAT, onClick = function() S:ShareInChat(rec) end }
		-- (2.5.0-beta4) Destroy, last and apart: a press asks on the row, a second does it
		items[#items].gap = true
		items[#items + 1] = { text = S.DESTROY, icon = S.ICONS.destroy, iconTint = S.DESTROY_COLOR, color = S.DESTROY_COLOR, twoStep = S.DESTROY_AGAIN, onClick = function() S:DestroyFromMenu(rec) end }
	end
	local m = ns.ShowMenu(items, owner)
	-- (2.5.0-beta17) the Move to Section key: the menu with its sections already out
	if opts and opts.sections and m then
		for _, r in ipairs(m.rows or {}) do
			if r:IsShown() and r.subItems then ns.MenuOpenSub(m, r); break end
		end
	end
	return m
end

-- The hovered item, for the keybinding.
local function hovered()
	local foci = GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }
	for _, f in ipairs(foci or {}) do
		local x = f
		for _ = 1, 3 do
			if not x then break end
			if x.rec and x.filled then return x.rec, x end
			x = x.GetParent and x:GetParent()
		end
	end
end
S.Hovered = hovered
function BagSmith_MoveToSection() if ns.ready then local rec, btn = hovered(); if rec then S:ItemMenu(rec, btn, { sections = true }) end end end

------------------------------------------------------------------------
-- Section titles: drops and the right-click menu
------------------------------------------------------------------------
-- What dropping an item on this section does: "move", "favorite", "junk" or nil.
-- (By Bag titles are "bag:N" and Sections: None has no titles, so neither takes drops.)
function S:DropKind(laneId)
	if laneId == "~fav" then return "favorite" end
	if laneId == "~all" then return "home" end   -- (1.4.0-beta3) All Items: back out of a pinned section
	if laneId == "Junk" then return "junk" end
	if S:CanTake(laneId) then return "move" end
end
local function cursorItem()
	local kind, id, link = GetCursorInfo()
	if kind == "item" and id then return id, link end
end
S.CursorItem = cursorItem
-- (2.4.1) Whether an item is a key (it stays in Keys: no section takes it): asked of the item in your bags or bank,
-- else of the game's item class.
function S:IsKeyItem(id)
	if not id then return false end
	for _, list in ipairs({ ns.items or {}, ns.bankItems or {} }) do
		for _, r in ipairs(list) do if r.itemID == id and not r.empty then return ns:IsKey(r) end end
	end
	local classID = C_Item and C_Item.GetItemInfoInstant and select(6, C_Item.GetItemInfoInstant(id))
	return classID ~= nil and ns:IsKey({ classID = classID })
end
function S:DropHint(laneId)
	local id, link = cursorItem()
	if id and self:IsKeyItem(id) then return nil end   -- (2.4.1) a key: no section takes it
	local kind = id and self:DropKind(laneId)
	if not kind then return end
	local name = (link and link:match("%[(.-)%]")) or (C_Item.GetItemInfo and C_Item.GetItemInfo(id)) or L["this item"]
	if kind == "home" then return L["Drop to move %s back to All Items"]:format(name) end
	if kind == "favorite" then return L["Drop to favorite %s"]:format(name)
	elseif kind == "junk" then return L["Drop to mark %s as junk"]:format(name) end
	return L["Drop to move %s to %s"]:format(name, self:Label(laneId))
end
-- Returns true if it took the item (which goes straight back to its slot).
function S:DropOnSection(laneId)
	local id = cursorItem()
	-- (2.4.1, Shweep: "you can swap keys into other sections which makes no sense") a key dropped on a section's title:
	-- nothing happens (the click is taken, so the section doesn't fold either); the key stays on the cursor
	if id and self:IsKeyItem(id) then return true end
	local kind = id and self:DropKind(laneId)
	if not kind then return false end
	local rec
	if kind == "home" then
		-- All Items is everything that isn't pinned. An item moved into a pinned custom section goes back to its own
		-- section (moving an item to its own section undoes the move), unless that section is pinned too. An item
		-- that isn't in a pinned section is already in All Items: nothing to do.
		local own, cur
		for _, list in ipairs({ ns.items or {}, ns.bankItems or {} }) do
			for _, r in ipairs(list) do if r.itemID == id then rec = r; break end end
			if rec then break end
		end
		if not rec then return false end
		own = self:OwnCategory(rec)
		cur = self:MovedTo(id) or own
		if not self:Pinned(cur) then return false end
		local name = rec.name or L["That item"]
		if self:Pinned(own) then
			if cur ~= own then
				ns:Print(L["%s stays in a pinned section: its own section, %s, is pinned too. Unpin %s, or move it to another section."], name, self:Label(own), self:Label(own))
			else
				ns:Print(L["%s belongs in %s, which is pinned. Unpin %s, or move it to another section."], name, self:Label(own), self:Label(own))
			end
			return false
		end
		ClearCursor()   -- the item goes back where it came from: nothing moves in your bags
		S:Move(id, own)
		return true
	end
	if kind == "junk" then
		-- Bags or bank; only take the drop if it can be marked.
		for _, list in ipairs({ ns.items or {}, ns.bankItems or {} }) do
			for _, r in ipairs(list) do if r.itemID == id then rec = r; break end end
			if rec then break end
		end
		if not (ns.Junk and rec) or ns.Junk:Marked(id) or (ns.Junk.Markable and not ns.Junk:Markable(rec)) then return false end
	end
	ClearCursor()   -- the item goes back where it came from: nothing moves in your bags
	if kind == "favorite" then
		if ns.Marks and not ns.Marks:IsFavorite(id) then ns.Marks:ToggleFavorite({ itemID = id }) end
	elseif kind == "junk" then
		ns.Junk:Toggle(rec)
	else
		S:Move(id, laneId)
	end
	return true
end
-- Every click or drag on a bag slot is a new gesture (1.4.0-beta7); a pending drop check from an older gesture
-- ends when it sees a newer one.
function S:NoteGesture() self.dropGen = (self.dropGen or 0) + 1; return self.dropGen end
-- A drop or click onto a slot among All Items in All view (1.4.0-beta6, bound to its gesture in beta7): the game acts
-- first, then the slot is read. The check expects one item (the one this gesture carried) and acts only when that
-- item, and only that item, lands in the slot. It belongs to its gesture, its profile, its view and the item's
-- pinned section at the time: if a newer gesture starts, the profile changes, the view leaves All, or the item's
-- section changes, it stops. The slot may settle a moment later, so a few short looks follow, then it gives up.
function S:WatchAllItemsDrop(btn, expected, gen)
	if not (btn and expected) then return end
	gen = gen or self.dropGen
	if btn.inLane ~= "~all" and btn.inLane ~= "" then return end
	local view = btn.inView
	if not (view and view.Pref and view:Pref("grp") == "none") then return end
	local to = self:MovedTo(expected)
	if not (to and self:IsCustom(to) and self:Pinned(to)) then return end   -- only an item in a pinned custom section
	local rec = btn.rec
	local bag = (rec and rec.bag) or btn.bag
	local slot = (rec and rec.slot) or (btn.GetID and btn:GetID())
	if not (bag and slot) then return end
	local before = (rec and not rec.empty) and rec.itemID or nil
	if before == expected then return end   -- a merge onto the same item: nothing to judge
	local db0 = ns.db
	local function current()
		return gen == self.dropGen and ns.db == db0 and view:Pref("grp") == "none" and self:MovedTo(expected) == to
	end
	local function look()
		if not current() then return true end   -- superseded: stop looking
		local info = C_Container.GetContainerItemInfo(bag, slot)
		if info and info.itemID == expected then S:IntoAllItems(expected); return true end
		return false
	end
	if look() then return end
	local tries = 0
	local function again()
		tries = tries + 1
		if look() or tries >= 3 then return end
		C_Timer.After(0.2, again)
	end
	if C_Timer and C_Timer.After then C_Timer.After(0.2, again) end
end
-- An item that landed among All Items: if it sits in a pinned custom section by a move, it goes back to its own
-- section (the move is undone) so it stays in All Items; if that section is pinned too, chat says so. Items not in
-- a pinned custom section are left alone.
function S:IntoAllItems(itemID)
	if not itemID then return false end
	local to = self:MovedTo(itemID)
	if not (to and self:IsCustom(to) and self:Pinned(to)) then return false end
	local rec
	for _, list in ipairs({ ns.items or {}, ns.bankItems or {} }) do
		for _, r in ipairs(list) do if r.itemID == itemID then rec = r; break end end
		if rec then break end
	end
	if not rec then return false end
	local own = self:OwnCategory(rec)
	if self:Pinned(own) then
		ns:Print(L["%s stays in a pinned section: its own section, %s, is pinned too. Unpin %s, or move it to another section."], rec.name or L["That item"], self:Label(own), self:Label(own))
		return false
	end
	S:Move(itemID, own)
	return true
end
S.CLEAR_RECENT, S.CLEAR_SHARDS = L["Clear Recent"], L["Clear Shards"]
function S:SectionMenu(laneId, owner)
	-- (2.0.0-beta12, Shweep: "also yes the bag section header menus - add it there too") a By Bag section is a bag: its
	-- menu is that bag's sorting choices, the game's own (Core/BagSorting.lua). It had no menu until then, and has
	-- none still for a bag the game gives no choices (the bank's, an empty slot's).
	if type(laneId) == "string" and laneId:match("^bag:") then
		local bag = tonumber(laneId:match("^bag:(%-?%d+)$"))
		if bag and ns.BagSorting then return ns.BagSorting:Menu(bag, owner) end
		return
	end
	if not laneId or laneId == "" or laneId == "~all" then return end
	local items = { { text = S:Label(laneId), title = true, gap = true } }
	local db = ns.db
	local function same() return ns.db == db end
	-- A gear set: Equip (from your own bags window), Update, Put on Action
	-- Bar, then Show at Vendor / AH. Sets belong to the character you're
	-- playing, so browsing another character's bags offers only the toggles.
	local GS = ns.GearSets
	if GS and GS.IsLane(laneId) then
		local name = GS.NameOf(laneId)
		local v = owner and owner.view
		local mine = not ns.ui.owner and GS:Find(name) ~= nil
		if mine then
			if v and v.kind == "main" and v.st and v.st.sheet ~= "Bank" then
				local blocked = GS:EquipBlocked()
				items[#items + 1] = { text = L["Equip"], disabled = blocked ~= nil, tip = blocked, onClick = function() GS:Equip(name) end }
			end
			items[#items + 1] = { text = L["Update from What I'm Wearing..."], onClick = function() GS:ConfirmUpdate(name, owner) end }
			items[#items + 1] = { text = L["Put on Action Bar"], onClick = function() GS:PickUp(name) end, gap = true }
			-- (1.11.0-beta1, Shweep: "I will let you keep doing them in the bags too") what Settings > Sections has for
			-- a set, here on the set: rename it, delete it, and make another (greyed at the game's limit, with why)
			items[#items + 1] = { text = L["Rename..."], onClick = function() GS:PromptRename(name) end }
			items[#items + 1] = { text = L["Delete..."], onClick = function() GS:ConfirmDelete(name, owner) end, gap = true }
			local most = GS:MaxSets()
			local full = #GS:Sets() >= most
			items[#items + 1] = { text = L["New Gear Set..."], disabled = full, gap = true,
				-- (2.3.0-beta1, the plain-words pass, audit #20, as batch 5 #6)
				tip = full and L["You have the most sets the game allows (%d). Delete one to make another."]:format(most) or L["Saves what you're wearing now as a gear set, except your shirt and tabard."],
				onClick = function() GS:PromptNew() end }
		end
		-- (one choice for every set, like their one place in Section Order)
		-- (2.0.0-beta14, Shweep, after the bag sorting menus got them: "I would like boxes in similar places"; of the
		-- places listed to him, "boxes on the five on/off rows, and leave the action-worded ones alone. Round marks on
		-- the four pick-one lists.") The five on/off rows are these two and, below, Show at Vendor, Show at Auction
		-- House and Show When Empty: each has a box to tick (it.box).
		items[#items + 1] = { text = L["Show Gear Sets at Vendor"], box = true, checked = S:Shown("~gs", "vendor"), onClick = function() if same() then S:SetShown("~gs", "vendor", not S:Shown("~gs", "vendor")) end end }
		items[#items + 1] = { text = L["Show Gear Sets at Auction House"], box = true, checked = S:Shown("~gs", "ah"), onClick = function() if same() then S:SetShown("~gs", "ah", not S:Shown("~gs", "ah")) end end }
		return ns.ShowMenu(items, owner)
	end
	-- (2.5.0-beta8, a tester on beta7: "Can't navigate to 'Clear Recent' button") the header's own Clear Recent and Clear
	-- Shards here too, whenever the header shows them: with the controller, More Actions on the header reaches them
	local function shows(k) local b = owner and owner[k]; return b and b.IsShown and b:IsShown() and b or nil end
	local recentBtn, shardsBtn = shows("clearRecent"), shows("clearShards")
	if recentBtn then
		items[#items + 1] = { text = S.CLEAR_RECENT, tip = recentBtn.tip, gap = true, onClick = function() if same() then ns:ClearRecent() end end }
	end
	if shardsBtn then
		items[#items + 1] = { text = S.CLEAR_SHARDS, tip = shardsBtn.tip, gap = true, onClick = function() if same() and ns.MakeRoom then ns.MakeRoom:ShowShards() end end }
	end
	-- Pin to Top (1.4.0): item sections only (not Recent, Favorites, Keys, Reagent Bag, gear sets or All Items).
	-- (1.10.0-beta10, Shweep) Pin Section / Unpin Section: a pinned section can sit below All Items now, so "to Top"
	-- no longer says it
	if S:Pinnable(laneId) then
		local pinned = S:Pinned(laneId)
		items[#items + 1] = { text = pinned and L["Unpin Section"] or L["Pin Section"], onClick = function() if same() then S:SetPinned(laneId, not S:Pinned(laneId)) end end,
			tip = pinned and L["Back to its usual place."] or L["Shown ahead of your other sections, after Recent. In All view its items get their own section, above or below All Items by its place in Section Order."], gap = true }
	end
	-- (Recent, Keys and Reagent Bag are views of other sections, so they have no toggles.)
	if laneId ~= "~recent" and laneId ~= "~ky" and laneId ~= "~rb" then
		items[#items + 1] = { text = L["Show at Vendor"], box = true, checked = S:Shown(laneId, "vendor"), onClick = function() if same() then S:SetShown(laneId, "vendor", not S:Shown(laneId, "vendor")) end end }
		items[#items + 1] = { text = L["Show at Auction House"], box = true, checked = S:Shown(laneId, "ah"), onClick = function() if same() then S:SetShown(laneId, "ah", not S:Shown(laneId, "ah")) end end, gap = S:IsCustom(laneId) }
	end
	if S:IsCustom(laneId) then
		local c = S:Custom(laneId)
		items[#items + 1] = { text = L["Show When Empty"], box = true, checked = c and c.showEmpty ~= false, disabled = not ns.db.showEmptySections,
			onClick = function() if same() then local cc = S:Custom(laneId); if cc then S:SetShowEmpty(laneId, cc.showEmpty == false) end end end, gap = true }
		-- (1.10.0-beta3) its name and its rules, in the editor
		items[#items + 1] = { text = L["Edit Section..."], onClick = function() if same() then S:EditSection(laneId) end end,
			tip = L["Change its name, and the rules that fill it by itself."] }
		-- (1.11.0-beta2) and, from the sheet's side, which of your sections show on the tab you're on
		items[#items + 1] = { text = L["Sections on This Tab..."], onClick = function() if same() then S:OpenSheetSections() end end,
			tip = L["Choose which of your sections show on this tab only, several at once."] }
		items[#items + 1] = { text = L["Rename..."], onClick = function() if same() then S:PromptRename(laneId) end end }
		items[#items + 1] = { text = L["Delete..."], onClick = function() if same() then S:ConfirmDelete(laneId) end end }
	end
	items[#items + 1] = { text = L["New Section..."], onClick = function() if same() then S:PromptNew() end end }
	return ns.ShowMenu(items, owner)
end

------------------------------------------------------------------------
-- The moved-items window (Settings > Custom Sections > Manage...)
------------------------------------------------------------------------
local NW, NROW = 340, 24
function S:MovedWindow()
	local f = self.movedFrame
	if f then return f end
	f = CreateFrame("Frame", "BagSmithMovedItems", UIParent, "BackdropTemplate")
	if ns.Controller and ns.Controller.WatchWindow then ns.Controller:WatchWindow(f) end   -- (2.5.0-beta5) with a controller
	f:SetSize(NW, 380); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	f:SetMovable(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 12, -12); f.title:SetText(L["Moved Items"])
	f.sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.sub:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -3)
	f.sub:SetWidth(NW - 24); f.sub:SetJustifyH("LEFT")
	f.search = CreateFrame("EditBox", "BagSmithMovedSearch", f, "SearchBoxTemplate")
	f.search:SetSize(NW - 32, 22); f.search:SetAutoFocus(false); f.search:SetPoint("TOPLEFT", 18, -58)
	f.search:SetScript("OnTextChanged", function(box) if SearchBoxTemplate_OnTextChanged then SearchBoxTemplate_OnTextChanged(box) end; S:RefreshMovedWindow() end)
	f.search:SetScript("OnEscapePressed", function(box) box:SetText(""); box:ClearFocus() end)
	f.scroll = CreateFrame("ScrollFrame", "BagSmithMovedScroll", f, "UIPanelScrollFrameTemplate")
	f.scroll:SetPoint("TOPLEFT", 10, -88); f.scroll:SetPoint("BOTTOMRIGHT", -30, 44)
	f.child = CreateFrame("Frame", nil, f.scroll); f.child:SetSize(NW - 44, 1); f.scroll:SetScrollChild(f.child)
	ns.WheelStep(f.scroll, NROW * ns.WHEEL_ROWS)   -- (1.7.5-beta1) the wheel: two rows a notch (Init.lua, ns.WheelStep)
	f.rows = {}
	f.empty = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.empty:SetPoint("TOPLEFT", 16, -96)
	f.empty:SetWidth(NW - 32); f.empty:SetJustifyH("LEFT")
	f.close = ns.TextButton(f, L["Close"], 70, function() f:Hide() end); f.close:SetHeight(22); f.close:SetPoint("BOTTOMRIGHT", -12, 12)
	f.classicSpec = ns.Classic.DialogSpec(f, { restore = function() Skins:ApplyBackdrop(f); local s = Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end })
	Skins:Register(f, function(fr)
		Skins:ApplyBackdrop(fr); local s = Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
		fr.title:SetTextColor(unpack(s.heading)); fr.sub:SetTextColor(unpack(s.muted)); fr.empty:SetTextColor(unpack(s.muted))
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
	end)
	f:Hide()
	ns:CloseOnEscape(f, function() f:Hide() end)   -- (1.5.4) Escape closes it like its Close button
	ns:CombatWindow(f)   -- (1.5.6) fades in combat like the bags window
	self.movedFrame = f
	return f
end
local function itemName(id)
	local name = C_Item.GetItemInfo and C_Item.GetItemInfo(id)
	return name or ("Item " .. id)
end
local function ownOf(id)
	for _, list in ipairs({ ns.items or {}, ns.bankItems or {} }) do
		for _, r in ipairs(list) do if r.itemID == id then return r.ownCat or ns:Categorize(r) end end
	end
end
-- Every moved item: { id, name, to, own }, A to Z.
function S:MovedList()
	local out = {}
	for id, to in pairs(self:Moves()) do
		if self:CanTake(to) and not self:IsKeyItem(id) then out[#out + 1] = { id = id, name = itemName(id), to = to, own = ownOf(id) } end   -- (2.4.1) not a key's
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end
local function movedRow(f, i)
	local r = f.rows[i]
	if r then return r end
	r = CreateFrame("Frame", nil, f.child); r:SetSize(NW - 44, NROW - 2)
	r:EnableMouse(true)
	r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(18, 18); r.icon:SetPoint("LEFT", 2, 0)
	r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
	r.name:SetPoint("RIGHT", -28, 0); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
	r.remove = ns.IconButton(r, "Interface\\AddOns\\BagSmith\\Media\\ui-undo.tga", L["Reset to Its Original Section"], function(b)
		-- Only for the profile this window was opened for.
		if ns.db ~= S.movedDB then f:Hide() return end
		S:Clear(b:GetParent().id)
	end)
	r.remove:SetSize(16, 16); r.remove:SetPoint("RIGHT", -4, 0)
	r:SetScript("OnEnter", function(self)
		if not (self.id and ns.TooltipsOK()) then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.id); GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	f.rows[i] = r
	return r
end
function S:RefreshMovedWindow()
	local f = self.movedFrame
	if not (f and f:IsShown()) then return end
	local all = self:MovedList()
	local text = ns.Lower(f.search:GetText() or "")
	local list = {}
	for _, e in ipairs(all) do
		local hay = ns.Lower(e.name .. " " .. S:Label(e.to))
		if text == "" or hay:find(text, 1, true) then list[#list + 1] = e end
	end
	f.sub:SetText(ns.LN("%d item moved to another section.", "%d items moved to other sections.", #all):format(#all))
	local s = Skins:Current()
	for i, e in ipairs(list) do
		local r = movedRow(f, i)
		r.id = e.id
		local icon = (C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.id)) or (C_Item.GetItemInfoInstant and select(5, C_Item.GetItemInfoInstant(e.id)))
		r.icon:SetTexture(icon)
		local where = e.own and e.own ~= e.to and L["in %s (was %s)"]:format(S:Label(e.to), S:Label(e.own)) or L["in %s"]:format(S:Label(e.to))
		r.name:SetText(("%s  |cff9a9a9a%s|r"):format(e.name, where)); r.name:SetTextColor(unpack(s.text))
		r:ClearAllPoints(); r:SetPoint("TOPLEFT", f.child, "TOPLEFT", 0, -(i - 1) * NROW); r:Show()
	end
	for i = #list + 1, #f.rows do f.rows[i]:Hide() end
	f.child:SetHeight(math.max(1, #list * NROW))
	f.empty:SetShown(#list == 0)
	f.empty:SetText(#all == 0 and L["No items moved yet. Drag an item onto a section title, or Alt+Left-click it."] or L["No items match."])
end
function S:ManageMoves()
	local f = self:MovedWindow()
	self.movedDB = ns.db
	f.search:SetText("")
	ns:OpenDialog(f, 0, 40)   -- (2.4.0-beta1) in front of Settings, never over Sections on a Tab
	self:RefreshMovedWindow()
end

------------------------------------------------------------------------
-- Sections on a Sheet (1.11.0-beta2): the sheets a section shows on, set from the sheet's side, several sections at
-- once. Pick a sheet and tick the sections of yours that should show there. A tick is that sheet on the section's
-- list (Core/Sections.lua, S:SetOnSheet), the same setting the section editor's "only some sheets" makes one
-- section at a time; each tick takes effect at once, and the bags behind follow.
------------------------------------------------------------------------
local SW, SPAD, SROW, SVIEW = 380, 14, 22, 10
function S:SheetWindow()
	local f = self.sheetFrame
	if f then return f end
	f = CreateFrame("Frame", "BagSmithSheetSections", UIParent, "BackdropTemplate")
	if ns.Controller and ns.Controller.WatchWindow then ns.Controller:WatchWindow(f) end   -- (2.5.0-beta5) with a controller
	f:SetSize(SW, 170 + SVIEW * SROW); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	f:SetMovable(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
	local function text(template, width, wrap)
		local t = f:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
		t:SetJustifyH("LEFT"); t:SetJustifyV("TOP"); t:SetWidth(width or (SW - SPAD * 2)); t:SetWordWrap(wrap and true or false)
		return t
	end
	f.title = text("GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 12, -12); f.title:SetText(L["Sections on a Tab"])
	f.sheetLabel = text(nil, 40); f.sheetLabel:SetPoint("TOPLEFT", SPAD, -46); f.sheetLabel:SetText(L["Tab"])
	f.pick = ns.TextButton(f, "", 180, function(b) S:PickSheetMenu(b) end); f.pick:SetHeight(22); f.pick:SetPoint("TOPLEFT", SPAD + 44, -42)
	f.pick.tip = L["The tab to set sections for."]
	f.intro = text(nil, nil, true); f.intro:SetPoint("TOPLEFT", SPAD, -72)
	-- (2.3.0-beta1, the plain-words pass, batch 5 #8 and audit #14)
	f.intro:SetText(L["Check the sections that should show on this tab only. A section you leave unchecked keeps showing where it does now."])
	f.scroll = CreateFrame("ScrollFrame", "BagSmithSheetSectionsScroll", f, "UIPanelScrollFrameTemplate")
	f.scroll:SetPoint("TOPLEFT", SPAD, -112); f.scroll:SetSize(SW - SPAD * 2 - 22, SVIEW * SROW)
	f.child = CreateFrame("Frame", nil, f.scroll); f.child:SetSize(SW - SPAD * 2 - 22, 1); f.scroll:SetScrollChild(f.child)
	ns.WheelStep(f.scroll, SROW * ns.WHEEL_ROWS)
	f.rows = {}
	f.empty = text(nil, SW - SPAD * 2 - 22, true); f.empty:SetPoint("TOPLEFT", f.scroll, "TOPLEFT", 2, -4)
	f.empty:SetText(L["You have no sections of your own yet. Make one in Settings > Custom Sections."])
	f.err = text(nil, SW - SPAD * 2 - 90, true); f.err:SetPoint("BOTTOMLEFT", SPAD, 14); f.err:SetTextColor(1, 0.4, 0.4)
	f.done = ns.TextButton(f, L["Done"], 70, function() f:Hide() end); f.done:SetHeight(24); f.done:SetPoint("BOTTOMRIGHT", -12, 12)
	f.classicSpec = ns.Classic.DialogSpec(f, { restore = function() Skins:ApplyBackdrop(f); local s = Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end })
	Skins:Register(f, function(fr)
		Skins:ApplyBackdrop(fr); local s = Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
		fr.title:SetTextColor(unpack(s.heading)); fr.sheetLabel:SetTextColor(unpack(s.text)); fr.intro:SetTextColor(unpack(s.muted))
		fr.empty:SetTextColor(unpack(s.muted))
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
		if ns.Classic.DressScrollBar then ns.Classic:DressScrollBar(fr.scroll, ns.Classic.IsOn()) end
		if fr:IsShown() then S:RefreshSheetSections() end
	end)
	f:Hide()
	ns:CloseOnEscape(f, function() f:Hide() end)
	ns:CombatWindow(f)
	self.sheetFrame = f
	return f
end
local function sheetRow(f, i)
	local r = f.rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, f.child); r:SetSize(SW - SPAD * 2 - 22, SROW)
	r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, 0.06)
	r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate"); r.check:SetSize(22, 22); r.check:SetPoint("LEFT", 0, 0)
	r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.name:SetPoint("LEFT", 26, 0); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
	r.note = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.note:SetPoint("RIGHT", -4, 0); r.note:SetJustifyH("RIGHT"); r.note:SetWordWrap(false)
	local function flip() S:TickSheetSection(r.id) end
	r:SetScript("OnClick", flip)
	r.check:SetScript("OnClick", flip)
	f.rows[i] = r
	return r
end
-- The sheet's choices: BagSmith's tabs and your own sheets, the one in use ticked. A long list scrolls (ns.ShowMenu).
function S:PickSheetMenu(anchor)
	local f = self.sheetFrame
	if not f then return end
	local items = {}
	for _, t in ipairs(self:TabChoices()) do
		-- (1.11.0-beta5, B4-1) the menu may have been left open while its sheet was renamed or deleted
		items[#items + 1] = { text = t.label, radio = true, checked = t.id == f.sheet, onClick = function()
			if S:IsTabChoice(t.id) then f.sheet = t.id; f.err:SetText("") else f.err:SetText(S.SHEET_GONE) end
			S:RefreshSheetSections()
		end }
	end
	return ns.ShowMenu(items, anchor)
end
S.SHEET_GONE = L["That tab isn't there any more, so nothing was changed."]
function S:TickSheetSection(id)
	local f = self.sheetFrame
	if not (f and f.sheet and id) then return end
	if ns.db ~= self.sheetDB then f:Hide() return end   -- the profile changed: this was for the old one
	-- (1.11.0-beta5, the beta4 audit's B4-1) looked at before anything is written: the sheet this window is on must
	-- still be one. If it isn't, nothing is saved, the window moves to a sheet there is, and it says so.
	if not self:IsTabChoice(f.sheet) then
		self:RefreshSheetSections()
		f.err:SetText(S.SHEET_GONE)
		return
	end
	local ok, why = self:SetOnSheet(id, f.sheet, not self:SetToSheet(id, f.sheet))
	f.err:SetText((not ok and why) or "")
	self:RefreshSheetSections()
end
function S:RefreshSheetSections()
	local f = self.sheetFrame
	if not (f and f:IsShown()) then return end
	local s = Skins:Current()
	-- the sheet may be gone (one of yours, deleted): back to the first there is
	local label
	for _, t in ipairs(self:TabChoices()) do if t.id == f.sheet then label = t.label end end
	if not label then local first = self:TabChoices()[1]; f.sheet, label = first and first.id, first and first.label end
	f.pick.label:SetText(label or "")
	local list = self:Customs()
	for i, c in ipairs(list) do
		local r = sheetRow(f, i)
		r.id = c.id
		local on = self:SetToSheet(c.id, f.sheet)
		r.check:SetChecked(on)
		local note = self:SheetNote(c.id, f.sheet)
		r.note:SetText(note); r.note:SetTextColor(unpack(s.muted))
		r.name:SetText(c.name); r.name:SetTextColor(unpack(s.text))
		r.name:SetWidth(math.max(60, r:GetWidth() - 26 - 8 - math.ceil(r.note:GetStringWidth() or 0)))
		r:ClearAllPoints(); r:SetPoint("TOPLEFT", f.child, "TOPLEFT", 0, -(i - 1) * SROW); r:Show()
	end
	for i = #list + 1, #f.rows do f.rows[i]:Hide() end
	f.child:SetHeight(math.max(1, #list * SROW))
	if f.scroll.ScrollBar then f.scroll.ScrollBar:SetShown(#list > SVIEW) end
	f.empty:SetShown(#list == 0)
end
-- (1.11.0-beta5, the beta4 audit's B4-1) One of your sheets was renamed or deleted; Core/Sections.lua says so every
-- time, whether or not a section was set to it. The window follows a rename when the old name is no longer a sheet
-- and the new one is (your bags and your bank can each have a sheet of the same name: then the old one is still
-- there, and the window stays on it), and moves off a sheet that is gone, saying so. A section being edited follows
-- the same way (Frames/SectionEditor.lua).
function S:SheetListChanged(old, new)
	local f = self.sheetFrame
	if f and f:IsShown() then
		if ns.db ~= self.sheetDB then f:Hide()
		else
			local gone = f.sheet == old and not self:IsTabChoice(old)
			if gone and new and self:IsTabChoice(new) then f.sheet, gone = new, false; f.err:SetText("") end
			self:RefreshSheetSections()
			if gone then f.err:SetText(L["The tab \"%s\" is gone. Now on \"%s\"."]:format(tostring(old), self:TabLabel(f.sheet))) end
		end
	end
	local E = ns.SectionEditor
	if E and E.SheetListChanged then E:SheetListChanged(old, new) end
end
-- Opens it for a sheet: the one asked for, else the tab the bags are on, else the first.
function S:OpenSheetSections(sheet)
	local f = self:SheetWindow()
	self.sheetDB = ns.db
	local want = sheet or (ns.Window and ns.Window.main and ns.Window.main.st and ns.Window.main.st.sheet)
	local ok
	for _, t in ipairs(self:TabChoices()) do if t.id == want then ok = true end end
	f.sheet = ok and want or (self:TabChoices()[1] and self:TabChoices()[1].id)
	f.err:SetText("")
	f.scroll:SetVerticalScroll(0)
	if ns.Classic then ns.Classic:RefreshTitle(f) end
	ns:OpenDialog(f, 0, 40)   -- (2.4.0-beta1) in front of Settings, never over Moved Items
	self:RefreshSheetSections()
	return f
end

------------------------------------------------------------------------
-- New Section From This Item (1.10.0-beta1): a section that fills itself. Tick what the items should have in common
-- with the one you picked; the list below shows what would go in it right now, from your bags and bank.
------------------------------------------------------------------------
local FW, FPAD, FROW, FMAX = 380, 14, 22, 8
function S:FromItemWindow()
	local f = self.fromFrame
	if f then return f end
	f = CreateFrame("Frame", "BagSmithSectionFromItem", UIParent, "BackdropTemplate")
	if ns.Controller and ns.Controller.WatchWindow then ns.Controller:WatchWindow(f) end   -- (2.5.0-beta14) with a controller: handed over like the other windows
	f:SetSize(FW, 320); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
	f:SetMovable(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
	local function text(template, width)
		local t = f:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
		t:SetJustifyH("LEFT"); t:SetWidth(width or (FW - FPAD * 2)); t:SetWordWrap(false)
		return t
	end
	f.title = text("GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 12, -12); f.title:SetText(L["New Section From This Item"])
	f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetSize(26, 26); f.icon:SetPoint("TOPLEFT", FPAD, -40)
	f.item = text("GameFontNormal", FW - FPAD * 2 - 34); f.item:SetPoint("LEFT", f.icon, "RIGHT", 8, 0)
	f.nameLabel = text(); f.nameLabel:SetPoint("TOPLEFT", FPAD, -76); f.nameLabel:SetText(L["Section name"])
	f.edit = CreateFrame("EditBox", "BagSmithSectionFromItemName", f, "InputBoxTemplate")
	f.edit:SetHeight(22); f.edit:SetPoint("TOPLEFT", FPAD + 6, -92); f.edit:SetPoint("TOPRIGHT", -FPAD, -92)
	f.edit:SetAutoFocus(false); f.edit:SetMaxLetters(40)
	f.ask = text(); f.ask:SetPoint("TOPLEFT", FPAD, -124); f.ask:SetText(L["Put items in it that have the same:"])
	f.checks, f.rows = {}, {}
	f.head = text(); f.sub = text(); f.more = text(); f.also = text(); f.err = text()
	f.also:SetWordWrap(true); f.err:SetWordWrap(true); f.err:SetTextColor(1, 0.4, 0.4)
	local function create()
		if ns.db ~= S.fromDB then f:Hide() return end   -- the profile changed: this was for the old one
		local id, why = S:CreateWithRules(f.edit:GetText(), S:FromItemRules())
		if not id then f.err:SetText(why or ""); S:RefreshFromItem(); return end
		f:Hide()
	end
	f.create = ns.TextButton(f, L["Create Section"], 116, create); f.create:SetHeight(24); f.create:SetPoint("BOTTOMRIGHT", -12, 12)
	f.cancel = ns.TextButton(f, L["Cancel"], 70, function() f:Hide() end); f.cancel:SetHeight(24); f.cancel:SetPoint("RIGHT", f.create, "LEFT", -6, 0)
	f.edit:SetScript("OnEnterPressed", create)
	f.edit:SetScript("OnEscapePressed", function() f:Hide() end)
	f:SetScript("OnHide", function() f.edit:ClearFocus() end)
	f.classicSpec = ns.Classic.DialogSpec(f, { restore = function() Skins:ApplyBackdrop(f); local s = Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end })
	Skins:Register(f, function(fr)
		Skins:ApplyBackdrop(fr); local s = Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
		fr.title:SetTextColor(unpack(s.heading))
		for _, t in ipairs({ fr.nameLabel, fr.sub, fr.more, fr.also }) do t:SetTextColor(unpack(s.muted)) end
		fr.ask:SetTextColor(unpack(s.text)); fr.head:SetTextColor(unpack(s.heading))
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
	end)
	f:Hide()
	ns:CloseOnEscape(f, function() f:Hide() end)
	ns:CombatWindow(f)
	self.fromFrame = f
	return f
end
-- The rules the ticked boxes make: every ticked detail must be the same ("all").
function S:FromItemRules()
	local f = self.fromFrame
	local rows = {}
	for _, fact in ipairs(f and f.facts or {}) do
		if f.on[fact.k] then rows[#rows + 1] = { k = fact.k, v = { fact.v }, n = fact.n } end   -- (1.11.0-beta1: n, "Usable by Me: No")
	end
	return { mode = "all", rows = rows }
end
local function fromCheck(f, i)
	local c = f.checks[i]
	if c then return c end
	c = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate"); c:SetSize(22, 22)
	c.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	c.label:SetJustifyH("LEFT"); c.label:SetWordWrap(false); c.label:SetWidth(FW - FPAD * 2 - 30)
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c:SetScript("OnClick", function(b)
		f.on[b.key] = b:GetChecked() and true or nil
		f.err:SetText("")
		S:RefreshFromItem()
	end)
	f.checks[i] = c
	return c
end
local function fromRow(f, i)
	local r = f.rows[i]
	if r then return r end
	r = CreateFrame("Frame", nil, f); r:SetSize(FW - FPAD * 2, FROW - 2); r:EnableMouse(true)
	r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(18, 18); r.icon:SetPoint("LEFT", 2, 0)
	r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
	r.name:SetPoint("RIGHT", -4, 0); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
	r:SetScript("OnEnter", function(self)
		if not (self.id and ns.TooltipsOK()) then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink(self.link or ("item:" .. self.id)); GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	f.rows[i] = r
	return r
end
local function qualityColor(q)
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q or 1]
	if c then return c.r, c.g, c.b end
	return 1, 1, 1
end
function S:RefreshFromItem()
	local f = self.fromFrame
	if not (f and f:IsShown()) then return end
	local s = Skins:Current()
	-- the details to tick
	local y = -142
	for i, fact in ipairs(f.facts) do
		local c = fromCheck(f, i)
		c.key = fact.k
		c:ClearAllPoints(); c:SetPoint("TOPLEFT", FPAD, y)
		c:SetChecked(f.on[fact.k] and true or false)
		-- (1.11.0-beta1) what ItemTree knows says so, in its teal, as in + Add a Rule
		c.label:SetText(("%s: %s%s"):format(fact.label, fact.text, fact.addon and (" |cff9fe6e1(" .. fact.addon .. ")|r") or "")); c.label:SetTextColor(unpack(s.text))
		c:Show(); c.label:Show()
		y = y - FROW
	end
	for i = #f.facts + 1, #f.checks do f.checks[i]:Hide(); f.checks[i].label:Hide() end
	-- what it would do
	local here, elsewhere = self:PreviewRules(self:FromItemRules(), nil)
	f.preview = { here = here, elsewhere = elsewhere }
	y = y - 10
	f.head:ClearAllPoints(); f.head:SetPoint("TOPLEFT", FPAD, y)
	f.head:SetText(ns.LN("Would go in this section: %d item", "Would go in this section: %d items", #here):format(#here))
	y = y - 15
	f.sub:ClearAllPoints(); f.sub:SetPoint("TOPLEFT", FPAD, y)
	local ticked = next(f.on) ~= nil
	-- (2.3.0-beta1, the plain-words pass, batch 5 #8 and audit #14)
	f.sub:SetText(not ticked and L["Check at least one to see what goes in."] or (#here == 0 and L["Nothing in your bags or bank would go here right now."] or L["Looking at your bags and bank."]))
	y = y - 18
	-- (1.11.0-beta1) with the newer rules an item can have more to tick: the list of what would go in gives up rows
	-- (down to three) so the window still fits the screen
	local room = math.floor((((UIParent and UIParent:GetHeight()) or 768) - 60 - (-y) - 150) / FROW)
	local shown = math.min(#here, math.max(3, math.min(FMAX, room)))
	for i = 1, shown do
		local rec, r = here[i], fromRow(f, i)
		r.id, r.link = rec.itemID, rec.link
		r.icon:SetTexture(rec.icon)
		r.name:SetText(rec.name or ("Item " .. tostring(rec.itemID))); r.name:SetTextColor(qualityColor(rec.quality))
		r:ClearAllPoints(); r:SetPoint("TOPLEFT", FPAD, y); r:Show()
		y = y - FROW
	end
	for i = shown + 1, #f.rows do f.rows[i]:Hide() end
	f.more:ClearAllPoints(); f.more:SetPoint("TOPLEFT", FPAD + 26, y)
	f.more:SetShown(#here > shown)
	if #here > shown then f.more:SetText(L["and %d more"]:format(#here - shown)); y = y - 16 end
	-- the ones that fit but are decided first, with why
	f.also:ClearAllPoints(); f.also:SetPoint("TOPLEFT", FPAD, y - 4)
	f.also:SetShown(#elsewhere > 0)
	if #elsewhere > 0 then
		local parts = {}
		for i = 1, math.min(#elsewhere, 4) do
			local e = elsewhere[i]
			parts[#parts + 1] = ("%s (%s)"):format(e.rec.name or "?", e.why)
		end
		if #elsewhere > 4 then parts[#parts + 1] = L["%d more"]:format(#elsewhere - 4) end
		f.also:SetText(L["Fits, but stays somewhere else: %s."]:format(table.concat(parts, "; ")))
		local lines = math.max(1, math.ceil((f.also:GetStringWidth() or 0) / (FW - FPAD * 2)))
		y = y - 4 - lines * 13
	end
	f.err:ClearAllPoints(); f.err:SetPoint("TOPLEFT", FPAD, y - 6)
	if (f.err:GetText() or "") ~= "" then y = y - 20 end
	f:SetHeight(-y + 50)
end
function S:PromptFromItem(rec)
	if not (rec and rec.itemID and ns.Rules) then return end
	local f = self:FromItemWindow()
	self.fromDB = ns.db
	f.rec = rec
	f.facts = ns.Rules:FactsOf(rec)
	-- its type is ticked to start with; the rest are yours to add
	f.on = {}
	if f.facts[1] then f.on[f.facts[1].k] = true end
	f.icon:SetTexture(rec.icon)
	f.item:SetText(rec.name or ("Item " .. tostring(rec.itemID))); f.item:SetTextColor(qualityColor(rec.quality))
	-- a name to start from: the kind of item ("Cloth"), yours to change
	local start = (type(rec.itemSubType) == "string" and rec.itemSubType ~= "" and rec.itemSubType) or (type(rec.itemType) == "string" and rec.itemType) or ""
	f.err:SetText("")
	f.edit:SetText(start)
	if ns.Classic then ns.Classic:RefreshTitle(f) end
	ns:OpenDialog(f, 0, 60); f.edit:SetFocus(); f.edit:HighlightText()   -- (2.4.0-beta1) in front, as the others
	self:RefreshFromItem()
	return f
end

ns:OnSignal("ADDON_READY", function()
	ns:On("GET_ITEM_INFO_RECEIVED", function() if S.movedFrame and S.movedFrame:IsShown() then S:RefreshMovedWindow() end end)
	-- (1.10.0-beta1) the preview follows your bags while the window is up
	ns:OnSignal("ITEMS_CHANGED", function() if S.fromFrame and S.fromFrame:IsShown() then S:RefreshFromItem() end end)
	-- (1.11.0-beta2) Sections on a Sheet follows a section made, renamed, deleted or set elsewhere, and a sheet too
	ns:OnSignal("SETTINGS_CHANGED", function()
		local f = S.sheetFrame
		if not (f and f:IsShown()) then return end
		if ns.db ~= S.sheetDB then f:Hide() else S:RefreshSheetSections() end
	end)
end)
