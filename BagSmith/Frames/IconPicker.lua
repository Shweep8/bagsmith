--[[
	BagSmith - Frames/IconPicker.lua (2.0.0-beta2)
	The window a tab's icon is chosen in. Four pages over one grid: Suggested, By Kind, Search, All Icons (what each
	holds: Core/TabIcons.lua). An icon is picked, shown at the bottom with its number, and taken with Use Icon.
	BagSmith's own window in both looks; nothing of the game's icon picker is used.
--]]
local ADDON, ns = ...
local Skins = ns.Skins
local T = ns.TabIcons
local Picker = {}
ns.IconPicker = Picker

local COLS, ROWS, CELL, GAP = 9, 7, 40, 4
local WIN_W, WIN_H = 18 * 2 + COLS * CELL + (COLS - 1) * GAP, 478
Picker.COLS, Picker.ROWS = COLS, ROWS
Picker.MODES = { { "suggested", "Suggested" }, { "kind", "By Kind" }, { "search", "Search" }, { "all", "All Icons" } }
Picker.HINT = {
	suggested = "From the items on this sheet, your recent picks and BagSmith's own tabs.",
	kind = "Every item icon in the game, by kind of item.",
	search = "Type a spell's name, an item you've had, an icon's number, or paste an icon name or a Wowhead link.",
	all = "Every icon the macro window offers.",
}

local function fs(parent, template, justify)
	local s = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
	s:SetJustifyH(justify or "LEFT"); s:SetWordWrap(false)
	return s
end

function Picker:Create()
	if self.frame then return end
	local f = CreateFrame("Frame", "BagSmithIconPicker", UIParent, "BackdropTemplate")
	f:SetSize(WIN_W, WIN_H)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	f.classicSpec = ns.Classic.DialogSpec(f, { restore = function() Skins:ApplyBackdrop(f); local s = Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end })
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 18, -14)
	f.sub = fs(f); f.sub:SetPoint("LEFT", f.title, "RIGHT", 10, -1)
	f.close = ns.IconButton(f, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", "Close", function() f:Hide() end)
	f.close:SetPoint("TOPRIGHT", -10, -10)
	-- the four pages
	f.modes = {}
	local x = 18
	for i, m in ipairs(Picker.MODES) do
		local b = ns.TextButton(f, m[2], 80, function(btn) Picker:SetMode(btn.mode) end)
		b:SetHeight(22); b.mode = m[1]
		b:SetWidth(math.max(64, math.ceil(b.label:GetStringWidth() or 0) + 22))
		b:SetPoint("TOPLEFT", x, -42)
		x = x + b:GetWidth() + 4
		f.modes[i] = b
	end
	-- under them: one line of what the page holds, or the page's own control
	f.hint = fs(f); f.hint:SetPoint("TOPLEFT", 18, -74); f.hint:SetWidth(WIN_W - 36); f.hint:SetWordWrap(true)
	f.kindBtn = ns.TextButton(f, "", 260, function(btn) Picker:KindMenu(btn) end)
	f.kindBtn:SetHeight(22); f.kindBtn:SetPoint("TOPLEFT", 18, -70)
	f.kindBtn.tip = "Pick a kind of item"
	f.edit = CreateFrame("EditBox", "BagSmithIconPickerSearch", f, "InputBoxTemplate")
	f.edit:SetHeight(22); f.edit:SetPoint("TOPLEFT", 24, -70); f.edit:SetWidth(WIN_W - 48); f.edit:SetAutoFocus(false)
	f.edit:SetScript("OnTextChanged", function(e, user) if user ~= false then Picker:Typing(e:GetText()) end end)
	f.edit:SetScript("OnEscapePressed", function(e) e:ClearFocus() end)
	f.edit:SetScript("OnEnterPressed", function(e) e:ClearFocus(); Picker:Refresh() end)
	f.status = fs(f, nil, "RIGHT"); f.status:SetPoint("TOPRIGHT", -18, -98); f.status:SetWidth(WIN_W - 36)
	-- the grid
	local grid = CreateFrame("Frame", nil, f)
	grid:SetPoint("TOPLEFT", 18, -116); grid:SetSize(COLS * CELL + (COLS - 1) * GAP, ROWS * CELL + (ROWS - 1) * GAP)
	grid:EnableMouseWheel(true)
	grid:SetScript("OnMouseWheel", function(_, delta) Picker:Scroll(-delta) end)
	f.grid, f.cells = grid, {}
	for i = 1, COLS * ROWS do
		local c = CreateFrame("Button", nil, grid)
		c:SetSize(CELL, CELL)
		local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
		c:SetPoint("TOPLEFT", col * (CELL + GAP), -row * (CELL + GAP))
		c.edge = c:CreateTexture(nil, "BACKGROUND"); c.edge:SetAllPoints(); c.edge:SetTexture("Interface\\Buttons\\WHITE8X8")
		c.tex = c:CreateTexture(nil, "ARTWORK"); c.tex:SetPoint("TOPLEFT", 2, -2); c.tex:SetPoint("BOTTOMRIGHT", -2, 2)
		if c.tex.SetTexCoord then c.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
		ns.HoverWash(c, 0.12)
		c:SetScript("OnClick", function(btn) Picker:Pick(btn.entry) end)
		c:SetScript("OnDoubleClick", function(btn) Picker:Pick(btn.entry); Picker:Accept() end)
		c:SetScript("OnEnter", function(btn)
			if not btn.entry or not (ns.TooltipsOK and ns.TooltipsOK()) then return end
			GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
			local first = true
			for name in pairs(btn.entry.names or {}) do
				if first then ns.TipText(GameTooltip, name, 1, 1, 1); first = false else ns.TipLine(GameTooltip, name, 0.9, 0.9, 0.9) end
			end
			if first then ns.TipText(GameTooltip, "Icon " .. tostring(btn.entry.icon), 1, 1, 1) else ns.TipLine(GameTooltip, "Icon " .. tostring(btn.entry.icon), 0.6, 0.6, 0.6) end
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
		f.cells[i] = c
	end
	-- how far down the list the grid is: a thin bar at its right
	f.bar = f:CreateTexture(nil, "ARTWORK"); f.bar:SetTexture("Interface\\Buttons\\WHITE8X8"); f.bar:SetWidth(3)
	f.empty = fs(f, nil, "CENTER"); f.empty:SetPoint("CENTER", grid, "CENTER", 0, 0); f.empty:SetWidth(WIN_W - 80); f.empty:SetWordWrap(true)
	-- the one picked, and what to do with it
	f.pickTex = f:CreateTexture(nil, "ARTWORK"); f.pickTex:SetSize(30, 30); f.pickTex:SetPoint("BOTTOMLEFT", 18, 14)
	if f.pickTex.SetTexCoord then f.pickTex:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
	f.pickText = fs(f); f.pickText:SetPoint("LEFT", f.pickTex, "RIGHT", 8, 0); f.pickText:SetWidth(150)
	f.cancel = ns.TextButton(f, "Cancel", 64, function() f:Hide() end); f.cancel:SetHeight(24); f.cancel:SetPoint("BOTTOMRIGHT", -18, 16)
	f.default = ns.TextButton(f, "Default", 64, function() Picker:Pick({ icon = T:Default(Picker.id), names = {} }, true) end)
	f.default:SetHeight(24); f.default:SetPoint("RIGHT", f.cancel, "LEFT", -6, 0)
	f.default.tip = "Back to this tab's own icon"
	f.use = ns.TextButton(f, "Use Icon", 80, function() Picker:Accept() end); f.use:SetHeight(24); f.use:SetPoint("RIGHT", f.default, "LEFT", -6, 0)
	f:SetScript("OnHide", function() f.edit:ClearFocus(); T.onProgress = nil end)
	ns:CloseOnEscape(f, function() f:Hide() end)
	Skins:Register(f, function(fr)
		Skins:ApplyBackdrop(fr); local s = Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
		fr.title:SetTextColor(unpack(s.heading)); fr.sub:SetTextColor(unpack(s.muted)); fr.hint:SetTextColor(unpack(s.muted))
		fr.status:SetTextColor(unpack(s.muted)); fr.empty:SetTextColor(unpack(s.muted)); fr.pickText:SetTextColor(unpack(s.text))
		fr.bar:SetVertexColor(s.muted[1], s.muted[2], s.muted[3], 0.6)
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
		if Picker.frame and fr:IsShown() then Picker:Draw() end
	end)
	f:Hide()
	self.frame = f
end

-- Open for a tab of a window (the bags or the bank).
function Picker:Open(id, view)
	if not id then return false end
	self:Create()
	local f = self.frame
	self.id, self.view = id, view
	self.selected = { icon = T:For(id, view), names = {} }
	self.byDefault = T:Chosen(id, view) == nil
	self.mode, self.offset, self.query = "suggested", 0, ""
	f.edit:SetText("")
	f.title:SetText("Choose an Icon")
	f.sub:SetText(ns.TAB_LABEL[id] or id)
	T.onProgress = function() if f:IsShown() then Picker:Status() end end
	f:Show()
	if f.Raise then f:Raise() end
	self:Refresh()
	return true
end

function Picker:SetMode(mode)
	if mode == self.mode then return end
	self.mode, self.offset = mode, 0
	self:Refresh()
	if mode == "search" and self.frame.edit.SetFocus then self.frame.edit:SetFocus() end
end

-- typed in Search: looked up a moment after the last key
function Picker:Typing(text)
	self.query = tostring(text or "")
	self.typed = (self.typed or 0) + 1
	local mine = self.typed
	local function go() if Picker.typed == mine and Picker.frame:IsShown() and Picker.mode == "search" then Picker.offset = 0; Picker:Refresh() end end
	if C_Timer and C_Timer.After then C_Timer.After(0.2, go) else go() end
end

function Picker:KindMenu(anchor)
	local kinds = T:Kinds()
	local items = {}
	for i, k in ipairs(kinds) do
		if #k.icons > 0 then
			-- group: the game has a hundred kinds and more, so the list scrolls inside the menu, twenty at a time
			items[#items + 1] = { text = ("%s (%d)"):format(k.label, #k.icons), group = true, radio = true, checked = self.kindKey == (k.class * 1000 + k.sub), onClick = function() Picker.kindKey = k.class * 1000 + k.sub; Picker.offset = 0; Picker:Refresh() end }
		end
	end
	items.listRows = 20
	if #items > 0 then ns.ShowMenu(items, anchor) end
end

-- The list the open page shows: { { icon, names }, ... }
function Picker:Refresh()
	local f = self.frame
	if not (f and f:IsShown()) then return end
	local again = function() if f:IsShown() then Picker:Refresh() end end
	local list, note = {}, nil
	if self.mode == "suggested" then
		list = T:Suggested(self.id, self.view)
	elseif self.mode == "kind" then
		local kinds, done, at = T:Kinds()
		-- drawn again when the reading ends: asked for once, and only while there is still something to wait for
		if not done and not self.kindsAsked then self.kindsAsked = true; T:Kinds(again) end
		local cur
		for _, k in ipairs(kinds) do if k.class * 1000 + k.sub == self.kindKey then cur = k end end
		if not cur then for _, k in ipairs(kinds) do if #k.icons > 0 then cur = k; break end end end
		self.kind = cur
		if cur then self.kindKey = cur.class * 1000 + cur.sub; for _, icon in ipairs(cur.icons) do list[#list + 1] = { icon = icon, names = {} } end end
		if not done then note = ("Reading the game's items... %d%%"):format(math.floor(at * 100)) end
	elseif self.mode == "search" then
		local done, at
		list, done, at = T:Search(self.query)
		if not done and not self.spellsAsked then self.spellsAsked = true; T:Spells(again) end
		if not done and self.query:find("%S") then note = ("Reading the game's spells... %d%%"):format(math.floor(at * 100)) end
	else
		for _, icon in ipairs(T:All()) do list[#list + 1] = { icon = icon, names = {} } end
	end
	self.list, self.note = list, note
	self:Draw()
end

function Picker:MaxOffset() return math.max(0, math.ceil(#(self.list or {}) / COLS) - ROWS) end
function Picker:Scroll(rows)
	local off = math.max(0, math.min(self:MaxOffset(), (self.offset or 0) + rows))
	if off ~= self.offset then self.offset = off; self:Draw() end
end

function Picker:Status()
	local f = self.frame
	if self.mode == "kind" then
		local _, done, at = T:Kinds()
		if not done then f.status:SetText(("Reading the game's items... %d%%"):format(math.floor(at * 100))) return end
	elseif self.mode == "search" and self.query:find("%S") then
		local done, at = T:Spells()
		if not done then f.status:SetText(("Reading the game's spells... %d%%"):format(math.floor(at * 100))) return end
	end
	local n = #(self.list or {})
	f.status:SetText(n == 1 and "1 icon" or (n .. " icons"))
end

function Picker:Draw()
	local f = self.frame
	local s = Skins:Current()
	local ar, ag, ab = Skins:Accent()
	for i, b in ipairs(f.modes) do b:SetActive(b.mode == self.mode) end
	local mode = self.mode
	f.kindBtn:SetShown(mode == "kind"); f.edit:SetShown(mode == "search")
	f.hint:ClearAllPoints()
	if mode == "kind" or mode == "search" then
		f.hint:SetPoint("TOPLEFT", 18, -98); f.hint:SetWidth(WIN_W - 36 - 150); f.hint:SetWordWrap(false)
	else
		f.hint:SetPoint("TOPLEFT", 18, -74); f.hint:SetWidth(WIN_W - 36 - 90); f.hint:SetWordWrap(false)
	end
	f.hint:SetText(Picker.HINT[mode] or "")
	if mode == "search" then f.hint:SetText(self.query:find("%S") and "" or "A spell, an item you've had, a number, or a pasted name or link.") end
	if mode == "kind" then
		f.hint:SetText("")
		f.kindBtn.label:SetText(self.kind and self.kind.label or "Kinds of item")
		f.kindBtn:SetWidth(math.max(160, math.min(WIN_W - 36, math.ceil(f.kindBtn.label:GetStringWidth() or 0) + 28)))
	end
	local list = self.list or {}
	self.offset = math.max(0, math.min(self:MaxOffset(), self.offset or 0))
	local first = self.offset * COLS
	local picked = self.selected and self.selected.icon
	for i, c in ipairs(f.cells) do
		local e = list[first + i]
		c.entry = e
		if e then
			c.tex:SetTexture(e.icon)
			local on = e.icon == picked
			if on then c.edge:SetVertexColor(ar, ag, ab, 1) else c.edge:SetVertexColor(s.line[1], s.line[2], s.line[3], 0.8) end
			c.picked = on
			c:Show()
		else
			c:Hide()
		end
	end
	local rows = math.ceil(#list / COLS)
	if rows > ROWS then
		local gh = f.grid:GetHeight()
		local h = math.max(18, gh * ROWS / rows)
		f.bar:SetHeight(h)
		f.bar:ClearAllPoints(); f.bar:SetPoint("TOPLEFT", f.grid, "TOPRIGHT", 5, -((gh - h) * (self.offset / math.max(1, rows - ROWS))))
		f.bar:Show()
	else
		f.bar:Hide()
	end
	if #list == 0 then
		local why = (mode == "search" and (self.query:find("%S") and (self.note or "Nothing found. Try another word, or paste an icon's number.") or "")) or (mode == "kind" and (self.note or "")) or ""
		f.empty:SetText(why); f.empty:Show()
	else
		f.empty:Hide()
	end
	self:Status()
	if picked then
		f.pickTex:SetTexture(picked); f.pickTex:Show()
		f.pickText:SetText(self.byDefault and ("Icon " .. picked .. " (default)") or ("Icon " .. picked))
	else
		f.pickTex:Hide(); f.pickText:SetText("")
	end
end

-- Pick one (not yet saved). asDefault: the tab's own icon, which Use Icon saves as "no choice".
function Picker:Pick(entry, asDefault)
	if not entry or not ns.IconOK(entry.icon) then return end
	self.selected, self.byDefault = entry, asDefault and true or false
	self:Draw()
end
function Picker:Accept()
	local sel = self.selected
	if not sel then return false end
	local ok, err = T:Set(self.id, (not self.byDefault) and sel.icon or nil, self.view)
	if not ok then ns:Print(err) return false end
	self.frame:Hide()
	return true
end
