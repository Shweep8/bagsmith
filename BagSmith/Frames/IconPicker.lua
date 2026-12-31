--[[
	BagSmith - Frames/IconPicker.lua (2.0.0-beta2)
	The window a tab's icon is chosen in. Four pages over one grid: Suggested, By Kind, Search, All Icons (what each
	holds: Core/TabIcons.lua). An icon is picked, shown at the bottom with its number, and taken with Use Icon.
	BagSmith's own window in both looks; nothing of the game's icon picker is used.

	(2.0.0-beta3) From what Shweep found in the game on 2.0.0-beta2: the window sits on the layer BagSmith's other
	windows use, so the kinds menu opens over it; the line under the pages is the window's full width, so the Classic
	look's wider font is not cut off; in Classic the game's title bar names the tab, and the window's own close button
	and tab name step aside; the bar beside the grid can be dragged, and Shift with the wheel moves a page; Search
	says where a link comes from, with a button for the address of Wowhead's icons.
--]]
local ADDON, ns = ...
ns.filesRead = ns.filesRead or {}; ns.filesRead["Frames/IconPicker.lua"] = true   -- (2.0.0-beta17) this file was read: Core/Init.lua's load check
local L = ns.L
local Skins = ns.Skins
local T = ns.TabIcons
local Picker = {}
ns.IconPicker = Picker

local COLS, ROWS, CELL, GAP = 9, 7, 40, 4
local WIN_W, WIN_H = 18 * 2 + COLS * CELL + (COLS - 1) * GAP, 478
Picker.COLS, Picker.ROWS = COLS, ROWS
Picker.MODES = { { "suggested", L["Suggested"] }, { "kind", L["By Kind"] }, { "search", L["Search"] }, { "all", L["All Icons"] } }
-- (2.0.0-beta3, Shweep on 2.0.0-beta2: the Classic look cut the line off, "A spell, an item you've had, a number, or a
-- pas...") A page's line is one line, the full width of the window's inside, and 60 characters at most: the Classic
-- look's font is the wider of the two. kind is kept, not shown (its row holds the kinds button); search is the line
-- under the box, shown only while the box is empty.
Picker.HINT = {
	suggested = L["This tab's items, your recent picks and BagSmith's own tabs."],
	kind = L["Every item icon in the game, by kind of item."],
	search = L["A spell or item name, an icon's number, or a Wowhead link."],
	all = L["Every icon the macro window offers."],
}
-- (2.0.0-beta3, Shweep on 2.0.0-beta2: say where a link comes from, and how) What an empty Search page says in its
-- grid, and the address its button hands over (an addon cannot open a web page: ns.ShowLink shows it, ready to copy).
-- (2.0.0-beta4, Shweep on beta3: "wowhead button at top is slightly confusing with instructions further down") The
-- button stands with the words about Wowhead, in the empty page, a line under it saying what it gives; the words are
-- shorter, so the last one is not left on a line of its own.
Picker.SEARCH_HOW = L["Know its name? Type a spell, or an item you've had.\n\nFound it on Wowhead? Paste the page's address in the box above with Ctrl+V. An icon's number works too."]
Picker.WOWHEAD = { label = L["Wowhead Icons"], tip = L["A link to copy into your browser"], note = L["Gives you a link to copy into your browser."], url = "https://www.wowhead.com/forever/icons" }
-- (2.0.0-beta24, the beta23 re-audit's BS20-05 residual) What the page says when the game errored partway through
-- reading its items or its spells (Core/TabIcons.lua): what was read so far shows, and asking again tries once more.
-- One line each, 60 characters at most, as above.
Picker.ITEMS_PARTIAL = L["Couldn't read every item. Click By Kind to try once more."]
Picker.SPELLS_PARTIAL = L["Couldn't read every spell. Search again to try once more."]
-- (2.0.0-beta3) the bar beside the grid: BAR_W wide to take hold of, its drawn part as thin as it always was
local BAR_W, BAR_THIN, BAR_MIN_H = 13, 3, 18

local function fs(parent, template, justify)
	local s = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
	s:SetJustifyH(justify or "LEFT"); s:SetWordWrap(false)
	return s
end
-- (2.0.0-beta3) How high the pointer is, in a frame's own units (the game counts up from the bottom of the screen), or
-- nil on a client that cannot say.
local function pointerY(frame)
	if not GetCursorPosition then return nil end
	local _, y = GetCursorPosition()
	if type(y) ~= "number" then return nil end
	local scale = frame and frame.GetEffectiveScale and frame:GetEffectiveScale() or 1
	if type(scale) ~= "number" or scale <= 0 then scale = 1 end
	return y / scale
end
-- (2.0.0-beta3, Shweep on 2.0.0-beta2: 27,714 icons and a bar that could not be dragged) The wheel moves a row, as it
-- did; with Shift held it moves a page, the grid's ROWS rows.
local function wheel(_, delta)
	local page = IsShiftKeyDown and IsShiftKeyDown()
	Picker:Scroll(-delta * (page and ROWS or 1))
end

function Picker:Create()
	if self.frame then return end
	local f = CreateFrame("Frame", "BagSmithIconPicker", UIParent, "BackdropTemplate")
	-- (2.5.0-beta14) with a controller: the grid scrolls as you move (Picker:ControllerLinks), LB and RB a page, X uses
	-- the icon picked (Use Icon is below the list's end once it scrolls), and its own button strip says so
	f.ctlStripKind = "picker"
	f.ctlLinks = function(_, want) Picker:ControllerLinks(want) end
	f.ctlShoulder = function(_, dir) Picker:Scroll(dir * ROWS) end
	f.ctlUse = function() if Picker.selected then Picker:Accept() end end   -- X: Use Icon, wherever the grid is scrolled to
	if ns.Controller and ns.Controller.WatchWindow then ns.Controller:WatchWindow(f) end   -- (2.5.0-beta5) with a controller
	f:SetSize(WIN_W, WIN_H)
	-- (2.0.0-beta3, Shweep on 2.0.0-beta2: the kinds menu opened underneath) DIALOG, like Settings and every other
	-- BagSmith window that opens a menu: the menu is on FULLSCREEN_DIALOG and its click-catcher on FULLSCREEN, both
	-- above this. On FULLSCREEN_DIALOG the window shared the menu's layer and covered it.
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 18, -14)
	f.sub = fs(f); f.sub:SetPoint("LEFT", f.title, "RIGHT", 10, -1)
	f.close = ns.IconButton(f, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Close"], function() f:Hide() end)
	ns.WindowCloseIcon(f.close)   -- (2.0.0-beta19) the larger X every window's close button wears
	f.close:SetPoint("TOPRIGHT", -10, -10)
	-- (2.0.0-beta3, Shweep on 2.0.0-beta2: a second close button and the tab's name showed from under the game's title
	-- bar) In Classic the game's frame brings its own title bar and close button, and the window's own title is put
	-- away: its own close button and the tab's name, which hangs from that title, are put away with it, and the bar
	-- says both: "Choose an Icon: Trade Goods". Modern is as it was. (Made here, after the pieces it names.)
	f.classicSpec = ns.Classic.DialogSpec(f, {
		hide = { f.sub, f.close },
		title = function() return Picker:BarTitle() end,
		restore = function() Skins:ApplyBackdrop(f); local s = Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end })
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
	f.kindBtn.tip = L["Pick a kind of item"]
	f.edit = CreateFrame("EditBox", "BagSmithIconPickerSearch", f, "InputBoxTemplate")
	f.edit:SetHeight(22); f.edit:SetPoint("TOPLEFT", 24, -70); f.edit:SetWidth(WIN_W - 48); f.edit:SetAutoFocus(false)
	f.edit.bsSearch = true   -- (2.5.0-beta10) the controller's keyboard: no capital to start
	f.edit:SetScript("OnTextChanged", function(e, user) if user ~= false or ns.typedByKeyboard then Picker:Typing(e:GetText()) end end)
	f.edit:SetScript("OnEscapePressed", function(e) e:ClearFocus() end)
	f.edit:SetScript("OnEnterPressed", function(e) e:ClearFocus(); Picker:Refresh() end)
	-- (2.0.0-beta3) at the right end of the box's row: where icons can be looked up (the box is narrowed for it in Draw)
	f.wowhead = ns.TextButton(f, Picker.WOWHEAD.label, 100, function() ns.ShowLink(Picker.WOWHEAD.label, Picker.WOWHEAD.url) end)
	f.wowhead:SetHeight(22)
	f.wowhead.tip = Picker.WOWHEAD.tip
	f.status = fs(f, nil, "RIGHT"); f.status:SetPoint("TOPRIGHT", -18, -98); f.status:SetWidth(WIN_W - 36)
	-- the grid
	local grid = CreateFrame("Frame", nil, f)
	grid:SetPoint("TOPLEFT", 18, -116); grid:SetSize(COLS * CELL + (COLS - 1) * GAP, ROWS * CELL + (ROWS - 1) * GAP)
	grid:EnableMouseWheel(true)
	grid:SetScript("OnMouseWheel", wheel)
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
			if first then ns.TipText(GameTooltip, L["Icon %s"]:format(tostring(btn.entry.icon)), 1, 1, 1) else ns.TipLine(GameTooltip, L["Icon %s"]:format(tostring(btn.entry.icon)), 0.6, 0.6, 0.6) end
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
		f.cells[i] = c
	end
	-- how far down the list the grid is: a thin bar at its right
	-- (2.0.0-beta3, Shweep on 2.0.0-beta2: 27,714 icons and a bar that could not be dragged) The thin bar is now the
	-- middle of a thumb wide enough to take hold of, in a track the height of the grid. The thumb is dragged (the grid
	-- follows the pointer); a click in the track above or below it moves a page. The arithmetic: Picker:OffsetAt.
	f.track = CreateFrame("Frame", nil, f)
	f.track:SetPoint("TOPLEFT", grid, "TOPRIGHT", 0, 0); f.track:SetSize(BAR_W, grid:GetHeight())
	f.track:EnableMouse(true); f.track:EnableMouseWheel(true)
	f.track:SetScript("OnMouseWheel", wheel)
	f.track:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then Picker:TrackClick() end end)
	f.track.bsNoNav = true   -- (2.5.0-beta14) the track and thumb answer the pointer only: the controller passes them over
	f.thumb = CreateFrame("Frame", nil, f.track)
	f.thumb:SetSize(BAR_W, BAR_MIN_H); f.thumb:SetPoint("TOPLEFT", f.track, "TOPLEFT", 0, 0)
	f.thumb:EnableMouse(true)
	f.thumb:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then Picker:DragStart() end end)
	f.thumb:SetScript("OnMouseUp", function() Picker:DragEnd() end)
	-- pointed at, the bar is drawn at full strength: it can be taken hold of
	f.thumb:SetScript("OnEnter", function() f.barLit = true; if f.bar.SetAlpha then f.bar:SetAlpha(1) end end)
	f.thumb:SetScript("OnLeave", function() f.barLit = false; if f.bar.SetAlpha then f.bar:SetAlpha(0.6) end end)
	f.bar = f.thumb:CreateTexture(nil, "ARTWORK"); f.bar:SetTexture("Interface\\Buttons\\WHITE8X8"); f.bar:SetWidth(BAR_THIN)
	f.bar:SetPoint("TOP", f.thumb, "TOP", 0, 0); f.bar:SetPoint("BOTTOM", f.thumb, "BOTTOM", 0, 0)
	f.track:Hide()
	f.empty = fs(f, nil, "CENTER"); f.empty:SetPoint("CENTER", grid, "CENTER", 0, 0); f.empty:SetWidth(WIN_W - 80); f.empty:SetWordWrap(true)
	-- (2.0.0-beta4) under the Wowhead Icons button on the empty Search page: what the button gives
	f.wowheadNote = fs(f, nil, "CENTER"); f.wowheadNote:SetWidth(WIN_W - 80); f.wowheadNote:SetText(Picker.WOWHEAD.note); f.wowheadNote:Hide()
	-- the one picked, and what to do with it
	f.pickTex = f:CreateTexture(nil, "ARTWORK"); f.pickTex:SetSize(30, 30); f.pickTex:SetPoint("BOTTOMLEFT", 18, 14)
	if f.pickTex.SetTexCoord then f.pickTex:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
	f.pickText = fs(f); f.pickText:SetPoint("LEFT", f.pickTex, "RIGHT", 8, 0); f.pickText:SetWidth(150)
	f.cancel = ns.TextButton(f, L["Cancel"], 64, function() f:Hide() end); f.cancel:SetHeight(24); f.cancel:SetPoint("BOTTOMRIGHT", -18, 16)
	f.default = ns.TextButton(f, L["Default"], 64, function() Picker:Pick({ icon = T:Default(Picker.id), names = {} }, true) end)
	f.default:SetHeight(24); f.default:SetPoint("RIGHT", f.cancel, "LEFT", -6, 0)
	f.default.tip = L["Back to this tab's own icon"]
	f.use = ns.TextButton(f, L["Use Icon"], 80, function() Picker:Accept() end); f.use:SetHeight(24); f.use:SetPoint("RIGHT", f.default, "LEFT", -6, 0)
	f:SetScript("OnHide", function() f.edit:ClearFocus(); T.onProgress = nil; Picker:DragEnd(); T:PauseScans() end)   -- (beta23) and the passes pause
	ns:CloseOnEscape(f, function() f:Hide() end)
	Skins:Register(f, function(fr)
		Skins:ApplyBackdrop(fr); local s = Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
		fr.title:SetTextColor(unpack(s.heading)); fr.sub:SetTextColor(unpack(s.muted)); fr.hint:SetTextColor(unpack(s.muted))
		fr.status:SetTextColor(unpack(s.muted)); fr.empty:SetTextColor(unpack(s.muted)); fr.pickText:SetTextColor(unpack(s.text))
		fr.wowheadNote:SetTextColor(unpack(s.muted))
		fr.bar:SetVertexColor(s.muted[1], s.muted[2], s.muted[3], 0.6)
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
		if Picker.frame and fr:IsShown() then Picker:Draw() end
	end)
	f:Hide()
	self.frame = f
end

-- (2.0.0-beta3) What the game's title bar says in Classic: the window's title and the tab's name, which Modern shows
-- side by side under no bar ("Choose an Icon: Trade Goods").
function Picker:BarTitle()
	local id = self.id
	if id == nil then return L["Choose an Icon"] end
	return L["Choose an Icon: %s"]:format(tostring(ns.TAB_LABEL[id] or id))
end

-- Open for a tab of a window (the bags or the bank).
function Picker:Open(id, view)
	if not id then return false end
	self:Create()
	local f = self.frame
	self.id, self.view = id, view
	self.target = T:Target(id, view)   -- (2.0.0-beta23, BS20-03) where Use Icon may save: this tab, in this profile
	self.selected = { icon = T:For(id, view), names = {} }
	self.byDefault = T:Chosen(id, view) == nil
	self.mode, self.offset, self.query = "suggested", 0, ""
	f.edit:SetText("")
	f.title:SetText(L["Choose an Icon"])
	f.sub:SetText(ns.TAB_LABEL[id] or id)
	-- (2.0.0-beta3) Classic's bar is titled when the window shows; opened for another tab while it is already
	-- showing, nothing shows anew, so the bar is told here
	ns.Classic:RefreshTitle(f)
	T.onProgress = function() if f:IsShown() then Picker:Status() end end
	f:Show()
	if f.Raise then f:Raise() end
	self:Refresh()
	return true
end

-- (beta24) the player asking again: a pass the game stopped with an error is tried once more
local function retry()
	if not T:RetryScans() then return false end
	Picker.kindsAsked, Picker.spellsAsked = nil, nil
	return true
end
function Picker:SetMode(mode)
	if retry() and mode == self.mode then self:Refresh() end
	if mode == self.mode then return end
	self.mode, self.offset = mode, 0
	self:Refresh()
	if mode == "search" and self.frame.edit.SetFocus then self.frame.edit:SetFocus() end
end

-- typed in Search: looked up a moment after the last key
function Picker:Typing(text)
	retry()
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
		local kinds, done, at, failed = T:Kinds()
		-- drawn again when the reading ends: asked for once, and only while there is still something to wait for
		if not done and not self.kindsAsked then self.kindsAsked = true; T:Kinds(again) end
		local cur
		for _, k in ipairs(kinds) do if k.class * 1000 + k.sub == self.kindKey then cur = k end end
		if not cur then for _, k in ipairs(kinds) do if #k.icons > 0 then cur = k; break end end end
		self.kind = cur
		if cur then self.kindKey = cur.class * 1000 + cur.sub; for _, icon in ipairs(cur.icons) do list[#list + 1] = { icon = icon, names = {} } end end
		if failed then note = Picker.ITEMS_PARTIAL
		elseif not done then note = L["Reading the game's items... %d%%"]:format(math.floor(at * 100)) end
	elseif self.mode == "search" then
		local done, at, failed
		list, done, at, failed = T:Search(self.query)
		if not done and not self.spellsAsked then self.spellsAsked = true; T:Spells(again) end
		if failed and self.query:find("%S") then note = Picker.SPELLS_PARTIAL
		elseif not done and self.query:find("%S") then note = L["Reading the game's spells... %d%%"]:format(math.floor(at * 100)) end
	else
		for _, icon in ipairs(T:All()) do list[#list + 1] = { icon = icon, names = {} } end
	end
	self.list, self.note = list, note
	self:Draw()
end

function Picker:MaxOffset() return math.max(0, math.ceil(#(self.list or {}) / COLS) - ROWS) end
-- (2.5.0-beta14, the navigation audit on 2.5.0-beta13: only the first 63 icons of a page could be reached with a
-- controller, the grid never scrolling) The grid's top row up and its bottom row down move the grid a row while there
-- is more that way, the choice staying on the same cell (now the next row's icon); at the list's end they go on where
-- the line rule sends them (the page buttons above, Use Icon and the rest below). A link the game asks for when the
-- press is made (as the menus' lists do); each cell's is made once.
function Picker:ControllerLinks(want)
	local f = self.frame
	if not f then return end
	local function shownInRow(c, row)
		if c:IsShown() then return c end
		for col = COLS, 1, -1 do local o = f.cells[row * COLS + col]; if o and o:IsShown() then return o end end
		return nil
	end
	for i, c in ipairs(f.cells) do
		local n = want[c]
		if n then
			local row = math.floor((i - 1) / COLS)
			if row == 0 then
				c.ctlUpOut = n.UP
				c.ctlUp = c.ctlUp or function()
					if (Picker.offset or 0) > 0 then Picker:Scroll(-1); return true end
					return c.ctlUpOut
				end
				n.UP = c.ctlUp
			end
			if row == ROWS - 1 then
				c.ctlDownOut = n.DOWN
				c.ctlDown = c.ctlDown or function()
					if (Picker.offset or 0) < Picker:MaxOffset() then
						Picker:Scroll(1)
						-- the last row may be short: the nearest icon left of an empty cell
						local to = shownInRow(c, ROWS - 1)
						if to == c then return true end
						return to or true
					end
					return c.ctlDownOut
				end
				n.DOWN = c.ctlDown
			end
		end
	end
end
function Picker:Scroll(rows)
	local off = math.max(0, math.min(self:MaxOffset(), (self.offset or 0) + rows))
	if off ~= self.offset then self.offset = off; self:Draw() end
end

-- (2.0.0-beta3) The bar's arithmetic, kept apart from the pointer so it can be checked without one. Everything is in
-- px down from the top of the track, which is as tall as the grid.
-- Thumb(): how tall the thumb is (the share of the list in view, BAR_MIN_H at least), and how far its top can travel.
function Picker:Thumb()
	local gh = self.frame.grid:GetHeight()
	local rows = math.max(1, math.ceil(#(self.list or {}) / COLS))
	local h = math.min(gh, math.max(BAR_MIN_H, gh * ROWS / rows))
	return h, gh - h
end
-- ThumbY(offset): where the thumb's top sits for a row offset (the one on screen when none is given).
function Picker:ThumbY(offset)
	local _, travel = self:Thumb()
	local max = self:MaxOffset()
	if max <= 0 then return 0 end
	return travel * math.max(0, math.min(max, offset or self.offset or 0)) / max
end
-- OffsetAt(y): the row offset for a thumb whose top is at y: the nearest row, and never past either end.
function Picker:OffsetAt(y)
	local _, travel = self:Thumb()
	local max = self:MaxOffset()
	y = tonumber(y) or 0
	if max <= 0 or travel <= 0 or y ~= y then return 0 end
	return math.max(0, math.min(max, math.floor(y / travel * max + 0.5)))
end
-- PageAt(y): for a click in the track at y, -1 above the thumb, 1 below it, 0 on it.
function Picker:PageAt(y)
	local h = self:Thumb()
	local top = self:ThumbY()
	y = tonumber(y) or 0
	if y < top then return -1 end
	if y > top + h then return 1 end
	return 0
end
-- A click in the track: a page up or down, by which side of the thumb it landed on.
function Picker:TrackClick()
	local track = self.frame.track
	local at, top = pointerY(track), track.GetTop and track:GetTop()
	if not (at and top) then return end
	self:Scroll(self:PageAt(top - at) * ROWS)
end
-- Dragging the thumb. Where the pointer and the thumb were when it was taken hold of is kept, and each frame until it
-- is let go the thumb is put as far from there as the pointer has moved (up the screen is a smaller y for the thumb).
function Picker:DragStart()
	local f = self.frame
	local at = pointerY(f.track)
	if not at then return end
	self.drag = { from = at, y = self:ThumbY() }
	f.thumb:SetScript("OnUpdate", function() Picker:DragMove() end)
end
function Picker:DragMove()
	local d = self.drag
	-- let go where the window did not see it (over another window, or the game lost focus): the drag ends here
	if d and IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then return self:DragEnd() end
	local at = d and pointerY(self.frame.track)
	if not at then return end
	self:Scroll(self:OffsetAt(d.y + (d.from - at)) - (self.offset or 0))
end
function Picker:DragEnd()
	if not self.drag then return end
	self.drag = nil
	self.frame.thumb:SetScript("OnUpdate", nil)
end

function Picker:Status()
	local f = self.frame
	-- (2.0.0-beta3) Search with nothing typed counts nothing: the row is its line's alone
	if self.mode == "search" and not self.query:find("%S") then f.status:SetText("") return end
	if self.mode == "kind" then
		local _, done, at, failed = T:Kinds()
		if failed then f.status:SetText(Picker.ITEMS_PARTIAL) return end   -- (beta24)
		if not done then f.status:SetText(L["Reading the game's items... %d%%"]:format(math.floor(at * 100))) return end
	elseif self.mode == "search" and self.query:find("%S") then
		local done, at, failed = T:Spells()
		if failed then f.status:SetText(Picker.SPELLS_PARTIAL) return end
		if not done then f.status:SetText(L["Reading the game's spells... %d%%"]:format(math.floor(at * 100))) return end
	end
	local n = #(self.list or {})
	f.status:SetText(ns.LN("%d icon", "%d icons", n):format(n))
end

function Picker:Draw()
	local f = self.frame
	local s = Skins:Current()
	local ar, ag, ab = Skins:Accent()
	for i, b in ipairs(f.modes) do b:SetActive(b.mode == self.mode) end
	local mode = self.mode
	f.kindBtn:SetShown(mode == "kind"); f.edit:SetShown(mode == "search")
	-- (2.0.0-beta4) the box has its row to itself again (beta3 stood the Wowhead Icons button at its right end)
	-- (2.0.0-beta3) the line is the full width of the window's inside on every page, and one line: it had a narrower
	-- width beside the count, which cut it off in the Classic look. On the row it shares with the count (Search), only
	-- one of the two has anything to say at a time: Picker:Status.
	f.hint:ClearAllPoints()
	if mode == "kind" or mode == "search" then
		f.hint:SetPoint("TOPLEFT", 18, -98); f.hint:SetWidth(WIN_W - 36); f.hint:SetWordWrap(false)
	else
		f.hint:SetPoint("TOPLEFT", 18, -74); f.hint:SetWidth(WIN_W - 36); f.hint:SetWordWrap(false)
	end
	f.hint:SetText(Picker.HINT[mode] or "")
	if mode == "search" then f.hint:SetText(self.query:find("%S") and "" or Picker.HINT.search) end
	if mode == "kind" then
		f.hint:SetText("")
		f.kindBtn.label:SetText(self.kind and self.kind.label or L["Kinds of item"])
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
		-- (2.0.0-beta3) the thumb carries the bar: sized and placed by the same arithmetic a drag reads back
		f.thumb:SetHeight((self:Thumb()))
		f.thumb:ClearAllPoints(); f.thumb:SetPoint("TOPLEFT", f.track, "TOPLEFT", 0, -self:ThumbY())
		f.track:Show(); f.bar:Show()
	else
		self:DragEnd()
		f.track:Hide(); f.bar:Hide()
	end
	if #list == 0 then
		-- (2.0.0-beta3) Search with nothing typed: how to find an icon, a link's among them (it said nothing)
		local why = (mode == "search" and (self.query:find("%S") and (self.note or L["Nothing found. Try another word, or paste an icon's number."]) or Picker.SEARCH_HOW)) or (mode == "kind" and (self.note or "")) or ""
		f.empty:SetText(why); f.empty:Show()
	else
		f.empty:Hide()
	end
	-- (2.0.0-beta4) the empty Search page: its words a little above the middle, the Wowhead Icons button under them,
	-- and under the button what it gives. Any other page, or anything typed: the words in the middle, no button.
	local how = mode == "search" and #list == 0 and not self.query:find("%S")
	f.empty:ClearAllPoints(); f.empty:SetPoint("CENTER", f.grid, "CENTER", 0, how and 34 or 0)
	f.wowhead:SetShown(how and true or false); f.wowheadNote:SetShown(how and true or false)
	if how then
		f.wowhead:SetWidth(math.max(64, math.ceil(f.wowhead.label:GetStringWidth() or 0) + 22))
		f.wowhead:ClearAllPoints(); f.wowhead:SetPoint("TOP", f.empty, "BOTTOM", 0, -14)
		f.wowheadNote:ClearAllPoints(); f.wowheadNote:SetPoint("TOP", f.wowhead, "BOTTOM", 0, -6)
	end
	self:Status()
	if picked then
		f.pickTex:SetTexture(picked); f.pickTex:Show()
		f.pickText:SetText((self.byDefault and L["Icon %s (default)"] or L["Icon %s"]):format(tostring(picked)))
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
-- (2.0.0-beta23, the beta22 audit's BS20-03) said when the tab it was opened for is no longer there to save to
Picker.TAB_CHANGED = L["That tab changed while the icon picker was open, so its icon wasn't saved. Right-click the tab to choose again."]
function Picker:Accept()
	local sel = self.selected
	if not sel then return false end
	-- (beta23) only the tab it was opened for, in the profile it was opened in: it saved to whatever tab had that name
	-- in the profile in use when Use Icon was clicked
	if not T:SameTarget(self.target, self.id, self.view) then
		ns:Print(Picker.TAB_CHANGED)
		self.frame:Hide()
		return false
	end
	local ok, err = T:Set(self.id, (not self.byDefault) and sel.icon or nil, self.view)
	if not ok then ns:Print(err) return false end
	self.frame:Hide()
	return true
end

-- (2.0.0-beta23, the beta22 audit's BS20-03) A profile switch closes the picker, as it closes the section editor: what
-- it was choosing for belongs to the profile it was opened in.
ns:OnSignal("PROFILE_ACTIVATED", function() if Picker.frame and Picker.frame:IsShown() then Picker.frame:Hide() end end)
