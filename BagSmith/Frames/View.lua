--[[
	BagSmith - Frames/View.lua
	A bag view: the window itself (title bar, search, toolbar, tabs, footer,
	size and position). The bags window, the bank window and the small bag
	windows are all views with different options:
	  opts.kind   "main" | "bank" | "bag"
	  opts.bags   list of bag IDs (bag windows); main and bank decide their own
	  opts.bank   true for the bank's small bag windows
	  opts.title  window title
	The bags window's state lives in ns.ui, the bank window's in ns.uiBank.

	Split across three files:
	  View.lua      the window and its controls (this file)
	  ViewList.lua  what the list shows and how rows, cells and sections lay out
	  Scroll.lua    everything about scrolling the list
--]]

local ADDON, ns = ...
local L = ns.L
local Skins, Buttons = ns.Skins, ns.Buttons

local View = {}
View.__index = View
ns.View = View
ns.views = {}

ns.ui = { sheet = "All", filters = ns.EmptyFilters(), owner = nil, search = "" }
-- The bag-windows and reagent-window settings are starting states: applied
-- when BagSmith opens. During a session the footer icons and the windows'
-- own close buttons decide, remembered until BagSmith is closed.
function ns.SessionWindows()
	if ns.ui.bagWindows == nil then ns.ui.bagWindows = ns.db.bagWindows end
	if ns.ui.reagentWindow == nil then ns.ui.reagentWindow = ns.db.reagentWindow end
	return ns.ui.bagWindows, ns.ui.reagentWindow
end
-- The bank window keeps its own sheet, filters and column sort.
ns.uiBank = { sheet = "All", filters = ns.EmptyFilters() }

-- Grouping, sort, view and stack merging are separate settings for the bank window.
local BANK_PREF = { grp = "bankGrp", sort = "bankSort", view = "bankView", mergeStacks = "bankMerge",
	cols = "bankCols", colOrder = "bankColOrder", colWidths = "bankColWidths", colAside = "bankColAside" }
-- Sheets remember their own view (optional, the sheetViews setting): each
-- sheet tab keeps its own Sections, Sort, View, Merge Stacks and collapsed
-- sections. The All tab, and every tab with the setting off, use the
-- window's own settings. Sheets only store what was changed on them; the
-- rest follows the window.
local SHEET_KEYS = { grp = true, sort = true, view = true, mergeStacks = true }
function View:SheetPrefs(create)
	if not (ns.db.sheetViews and self.big and self.st and self.st.sheet and self.st.sheet ~= "All") then return nil end
	if ns.ui.owner and not self.isBank then return nil end   -- browsing another character
	if self.isMain and ns.ui.global then return nil end   -- (1.9.0-beta4) Global Inventory has its own settings
	local all = ns.db.sheetPrefs
	local win = self.isBank and "bank" or "bags"
	all[win] = all[win] or (create and {} or nil)
	if not all[win] then return nil end
	local p = all[win][self.st.sheet]
	if not p and create then p = { collapsed = {} }; all[win][self.st.sheet] = p end
	return p
end
-- (1.9.0-beta2) Global Inventory reads as a list of every item, unmerged, by section (never by bag): the window's own
-- choices are overridden while it shows, not changed, so they're as they were when it's left.
local GLOBAL_PREF = { view = "list", mergeStacks = false }
function View:Pref(key)
	if self.isMain and ns.ui.global then
		if GLOBAL_PREF[key] ~= nil then return GLOBAL_PREF[key] end
		-- (1.9.0-beta4) its own settings, for the account: sort, sections, column widths
		local G = ns.Inventory and ns.Inventory:Settings()
		if G then
			if key == "sort" and G.sort then return G.sort end
			if key == "grp" then local g = G.grp or ns.db.grp; return (g == "bag") and "type" or g end
			if key == "colWidths" then return G.colWidths end
			if key == "cols" or key == "colOrder" then return G[key] end   -- (1.9.0-beta6) Global Columns
		end
	end
	if SHEET_KEYS[key] then
		local p = self:SheetPrefs(false)
		if p and p[key] ~= nil then return p[key] end
	end
	local v
	if self.isBank and BANK_PREF[key] then v = ns.db[BANK_PREF[key]] else v = ns.db[key] end
	-- (issue #35) All Tab Shows Combined: the bags window's All tab lays out as Combined while the window is set to By
	-- Section, so every item shows in one grid there and the other tabs keep their sections. By Bag is left as it is,
	-- and so is the bank, which keeps its own Sections (Settings > Sections says Open with Sections is for your bags).
	if key == "grp" and v == "type" and ns.db.allCombined and self.isMain and self.st and self.st.sheet == "All" then return "none" end
	return v
end
-- (2.5.0-beta18) Whether All Tab Shows Combined is what lays this window out now: the bags' All tab, the window By
-- Section, outside Global Inventory (View:Pref answers "none" for grp then).
function View:AllCombinedHere()
	if not (ns.db.allCombined and self.isMain and self.st and self.st.sheet == "All") then return false end
	if ns.ui.global then return false end
	return ns.db.grp == "type"
end
-- (1.4.1) A change of sort, view or grouping is a fresh layout: slots moved to the end of All Items this session go
-- back to their real place.
local FRESH_KEYS = { sort = true, view = true, grp = true }
function View:FreshLayout() self.freedSlots, self.lastOmitted, self.freedSeq = nil, nil, nil; self.layoutSig, self.laid = nil, nil end   -- (2.6.0-beta5: and what was laid out)
function View:SetPref(key, value)
	if FRESH_KEYS[key] then self:FreshLayout() end
	-- (1.9.0-beta4) In Global Inventory: its own sort and sections; List and Merge are fixed there (beta5: Merge greyed)
	if self.isMain and ns.ui.global and ns.Inventory then
		local G = ns.Inventory:Settings()
		if key == "sort" then G.sort = value; return true end
		if key == "grp" then G.grp = (value == "bag") and "type" or value; return true end
		if key == "view" or key == "mergeStacks" then return true end
	end
	-- (2.5.0-beta18, Shweep: "merge both and add all to beta18"; Teozard's question on Shweep8/bagsmith#39) the toolbar's
	-- Sections switch on an All tab that All Tab Shows Combined lays out as Combined: By Section there turns the setting
	-- off, so the pick shows at once; Combined is what All already shows, so nothing changes (the window's own By
	-- Section stays for the other tabs). By Bag changes the window as before.
	if key == "grp" and self:AllCombinedHere() then
		if value == "none" then return true end
		if value == "type" then return ns:Set("allCombined", false) end
	end
	if SHEET_KEYS[key] then
		local p = self:SheetPrefs(true)
		if p then
			p[key] = value   -- silent like the window setting; callers refresh
			return true
		end
	end
	return ns:Set((self.isBank and BANK_PREF[key]) or key, value, true)
end

local PAD, TITLE_H, TOOL_H, HEADER_H, TAB_H, FOOTER_H, LANE_H, GAP = 12, 26, 26, 20, 22, 26, 26, 6
local MONEY_X = 10   -- the gold's distance from the footer's left edge
-- (1.9.0-beta8, Shweep: "in modern style the footer almost rides high") Modern: the footer's contents sit this much
-- lower, centered between its line and the window's bottom edge (the line and the tabs stay where they were)
local FOOTER_DROP = 6
local function footerFont() return ns.Fonts and ns.Fonts:FooterName("GameFontHighlightSmall") or "GameFontHighlightSmall" end
local COLW = { who = 0.14, c = 0.07, il = 0.07, rq = 0.06, t = 0.16, sl = 0.11, bd = 0.07, v = 0.12, w = 0.14, age = 0.08, ah = 0.12, jk = 0.05, fv = 0.05, cc = 0.05 }
local COLPAD = 10   -- gap kept clear at the right edge of every column
local BAR_ROOM = 22 -- the scrollbar's lane at the right of a list; given back to the list when nothing scrolls
local NUMERIC = { c = true, il = true, rq = true, v = true, age = true, ah = true }
local COLKEY = { who = "colWho", c = "colQty", il = "colLevel", rq = "colReq", t = "colType", sl = "colSlot", bd = "colBind", v = "colValue", w = "colWhere", age = "colAge", ah = "colAH", jk = "colJunk", fv = "colFav", cc = "colCurr" }
-- Shared with ViewList.lua and Scroll.lua.
View.C = { TITLE_H = TITLE_H, FOOTER_H = FOOTER_H, PAD = PAD, HEADER_H = HEADER_H, LANE_H = LANE_H, GAP = GAP, COLW = COLW, COLPAD = COLPAD, NUMERIC = NUMERIC, COLKEY = COLKEY, TAB_H = TAB_H }

------------------------------------------------------------------------
-- Small widget helpers
------------------------------------------------------------------------
local function fontString(parent, template, justify)
	local s = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
	s:SetJustifyH(justify or "LEFT")
	s:SetWordWrap(false)
	return s
end
-- (1.9.0-beta19, Shweep: "can we get font working in header buttons (both styles) and the alt dropdown") the chosen
-- Font at the game's own size (Fonts:FaceName): the toolbar's buttons and labels, the sheet tabs, the character picker
local function faceFont(template)
	template = template or "GameFontHighlightSmall"
	return ns.Fonts and ns.Fonts.FaceName and ns.Fonts:FaceName(template) or template
end
View.FaceFont = faceFont

------------------------------------------------------------------------
-- Modern hover: one style for every button. Classic leaves hover to
-- Blizzard's art and keeps today's look on its Modern-looking pieces, so
-- none of this paints while Classic is on. Leaving, hiding the button or a
-- skin change always puts the resting look back.
------------------------------------------------------------------------
local HOVER_WASH = 0.10   -- total white wash on hover for icon buttons and list rows
local function modernSkin() return not (ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()) end
View.ModernSkin = modernSkin
-- paint(button) draws the button for its current state; button.hover says
-- whether the pointer is on it.
local function hover(b, paint)
	b:HookScript("OnEnter", function(x) x.hover = true; paint(x) end)
	b:HookScript("OnLeave", function(x) x.hover = false; paint(x) end)
	b:HookScript("OnHide", function(x) if x.hover then x.hover = false; paint(x) end end)
end
ns.Hover = hover
-- A wash shown while hovered in Modern, on top of any highlight the button
-- already has (existing = that highlight's alpha), so the total is HOVER_WASH.
-- target: the frame that gets the wash (defaults to b).
local function hoverWash(b, existing, target)
	target = target or b
	if not target.hoverWash then
		target.hoverWash = target:CreateTexture(nil, "ARTWORK", nil, 7)
		target.hoverWash:SetTexture("Interface\\Buttons\\WHITE8X8")
		target.hoverWash:SetAllPoints(target)
		target.hoverWash:SetVertexColor(1, 1, 1, math.max(0, HOVER_WASH - (existing or 0)))
		target.hoverWash:Hide()
	end
	-- (2.0.0-beta28) not on a greyed Settings card (off): it does nothing, so nothing lights
	hover(b, function(x) target.hoverWash:SetShown(x.hover and modernSkin() and not target.classicOn and not target.off) end)
end
ns.HoverWash = hoverWash

-- (1.7.0-beta11) a secondary button's Classic art, grayed: every texture of Blizzard's button desaturated (or put back)
local SECONDARY_ART = { "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }
local function grayArt(art, on)
	on = on and true or false
	if (art.bsGrayed or false) == on then return end
	art.bsGrayed = on
	local function d(t)
		if t and t.SetDesaturated and (not t.GetObjectType or t:GetObjectType() == "Texture") then pcall(t.SetDesaturated, t, on) end
	end
	if art.GetRegions then for _, r in ipairs({ art:GetRegions() }) do d(r) end end
	for _, get in ipairs(SECONDARY_ART) do if art[get] then local ok, t = pcall(art[get], art); if ok then d(t) end end end
end
-- (1.9.0-beta5, Shweep: "disabled buttons, tabs etc, need tooltips explaining not available in global inventory") a
-- control Global Inventory can't use: greyed and disabled, its tooltip naming it, saying so and why. Information, not
-- help, so shown with Show Help Tooltips off. The game runs no hover scripts on a disabled button unless asked to
-- (beta4's greyed buttons had their reasons, unseen), hence SetMotionScriptsWhileDisabled.
View.GLOBAL_OFF = L["Not available in Global Inventory"]
local function offTip(b)
	if not (b.offReason and ns.TooltipsOK()) then return false end
	GameTooltip:SetOwner(b, "ANCHOR_TOP")
	ns.TipText(GameTooltip, b.offName or "")
	-- (1.11.0-beta6) the line under the name is Global Inventory's unless the caller gave its own, or none (false):
	-- a control greyed for another reason said "Not available in Global Inventory" over it (New Gear Set at the
	-- game's limit, since 1.11.0-beta1)
	local head = b.offHead
	if head == nil then head = View.GLOBAL_OFF end
	if head then ns.TipLine(GameTooltip, head, 1, 0.82, 0) end
	ns.TipLine(GameTooltip, b.offReason, 0.8, 0.8, 0.8, true)
	GameTooltip:Show()
	return true
end
View.OffTip = offTip
-- each greyed control's reason, one line
View.GLOBAL_WHY = {
	merge = L["Global Inventory already shows each item once, with every character's count together."],
	icons = L["Global Inventory is a list, so it can show who has each item and where."],
	gearSets = L["Gear sets belong to the character you're playing."],
	bagWindows = L["Bag windows show the bags of the character you're playing."],
	bagBar = L["The bag bar shows the bags of the character you're playing."],
	byBag = L["Global Inventory brings all your characters' bags together, so it groups items by section."],   -- (beta17)
}
View.CLEAN_BANK_AWAY = L["Only at the bank. Away from it, this is a saved view of your bank."]   -- (1.12.4; 2.0.0-beta29)
View.CLEAN_BANK_OTHER = L["Only for your own bank. This is another character's, as saved."]   -- (2.6.0-beta7, the self-audit)
View.CLEAN_BANK_GAP = 4   -- (the bank's broom, either side of it in the search row)
function View.GlobalOff(b, off, name, reason, head)
	if not b then return end
	if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
	if off then
		b:Disable(); b:SetAlpha(0.45); b.offName, b.offReason, b.offHead = name, reason, head
	else
		if b.offReason then b:Enable(); b:SetAlpha(1) end
		b.offName, b.offReason, b.offHead = nil, nil, nil
	end
end
local function textButton(parent, text, width, onClick, template, name)
	-- 1.2.0: a template lets a secure action button wear the same look (its click is the game's, not ours)
	local b = CreateFrame("Button", name, parent, template and (template .. ", BackdropTemplate") or "BackdropTemplate")
	b:SetSize(width or 60, 20)
	b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	b.label = fontString(b, "GameFontHighlightSmall", "CENTER")
	b.label:SetPoint("CENTER")
	b.label:SetText(text)
	if onClick then b:SetScript("OnClick", onClick) end
	b:SetScript("OnEnter", function(self)
		if offTip(self) then return end   -- (1.9.0-beta5)
		local help = self.tip and ns.HelpTipsOK()
		-- (1.8.0-beta5) information, not help: shown even with Show Help Tips off (the free-slot breakdown)
		local info = self.tipInfo and ns.TooltipsOK() and self.tipInfo(self)
		if help or info then
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			if help then
				ns.TipText(GameTooltip, self.tip)
				-- (1.5.8) an optional second line, as icon buttons have (a function, so it can describe the moment)
				local sub = type(self.tipSub) == "function" and self.tipSub(self) or self.tipSub
				if sub then ns.TipLine(GameTooltip, sub, 0.8, 0.8, 0.8, true) end
			end
			if info then info(GameTooltip, help) end
			GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- (2.0.0-beta26) a tab with a name lifts on hover in either skin (tabHover): in Classic it was the game's button art,
	-- with a highlight of its own
	hover(b, function(x) if (modernSkin() or x.tabHover) and not x.classicOn then x:SetActive(x.active) end end)
	function b:SetActive(on)
		self.active = on
		local s = Skins:Current()
		if self.classicOn and self.classic then
			if self.classic.isTab then
				-- Blizzard tabs: their own selected and unselected art.
				local fn = on and PanelTemplates_SelectTab or PanelTemplates_DeselectTab
				if fn then pcall(fn, self.classic) end
				if on then self.label:SetTextColor(1, 1, 1) else self.label:SetTextColor(1, 0.82, 0) end
			else
				-- Blizzard button: pressed while active, gold text when active.
				self.classic:SetButtonState(on and "PUSHED" or "NORMAL", on and true or false)
				-- (1.7.0-beta11) a secondary button: the same art, grayed, with light gray text
				grayArt(self.classic, self.secondary)
				if self.secondary then self.label:SetTextColor(0.85, 0.85, 0.85)
				elseif on then self.label:SetTextColor(1, 0.82, 0) else self.label:SetTextColor(0.95, 0.9, 0.8) end
			end
			return
		end
		-- Hover lifts the button a step; a selected one keeps its accent border
		-- and only brightens, so hover never looks like selection.
		local hov = self.hover and (modernSkin() or self.tabHover)
		if self.secondary then
			-- (1.7.0-beta11) a secondary choice beside the main one: plain gray, a step lighter on hover, never accented
			if hov then
				self:SetBackdropColor(0.30, 0.30, 0.30, 1); self:SetBackdropBorderColor(0.50, 0.50, 0.50, 1)
				self.label:SetTextColor(0.92, 0.92, 0.92)
			else
				self:SetBackdropColor(0.24, 0.24, 0.24, 1); self:SetBackdropBorderColor(0.40, 0.40, 0.40, 1)
				self.label:SetTextColor(0.80, 0.80, 0.80)
			end
		elseif on then
			local ar, ag, ab = Skins:Accent()
			if hov then self:SetBackdropColor(0.29, 0.28, 0.24, 1) else self:SetBackdropColor(0.23, 0.22, 0.19, 1) end
			self:SetBackdropBorderColor(ar, ag, ab, hov and 1 or 0.9)
			self.label:SetTextColor(s.heading[1], s.heading[2], s.heading[3])
		elseif hov then
			self:SetBackdropColor(s.chip[1] + 0.06, s.chip[2] + 0.06, s.chip[3] + 0.06, 1)
			self:SetBackdropBorderColor(s.line[1] + 0.14, s.line[2] + 0.14, s.line[3] + 0.14, 1)
			self.label:SetTextColor(s.text[1], s.text[2], s.text[3])
		else
			self:SetBackdropColor(s.chip[1], s.chip[2], s.chip[3], 1); self:SetBackdropBorderColor(s.line[1], s.line[2], s.line[3], 1)
			self.label:SetTextColor(s.muted[1], s.muted[2], s.muted[3])
		end
	end
	-- Classic: Blizzard's own button art (or tab art) under the label. The
	-- art is created once, on the first switch, and only shown or hidden after.
	function b:SetClassic(on, template)
		if on and not self.classic then
			local ok, art = pcall(CreateFrame, "Button", nil, self, template or "UIPanelButtonTemplate")
			if not ok or not art then return end
			art.bsArt = true   -- (2.5.0-beta6) the look only: a controller passes it over (Core/Controller.lua)
			art:SetAllPoints(self)
			art:EnableMouse(false)
			if art.SetText then art:SetText("") end
			art.isTab = template ~= nil and template ~= "UIPanelButtonTemplate"
			self.classic = art
			self:HookScript("OnMouseDown", function(s) if s.classicOn and not s.active then s.classic:SetButtonState("PUSHED") end end)
			self:HookScript("OnMouseUp", function(s) if s.classicOn and not s.active then s.classic:SetButtonState("NORMAL") end end)
			self:HookScript("OnEnter", function(s) if s.classicOn then s.classic:LockHighlight(); if ns.Classic and ns.Classic.TabArtReport then ns.Classic.TabArtReport(s) end end end)
			-- (1.5.0-beta6) the tab art follows the tab's height
			self:HookScript("OnSizeChanged", function(s) if s.classicOn and ns.Classic and ns.Classic.FitTabArt then ns.Classic.FitTabArt(s) end end)
			self:HookScript("OnLeave", function(s) if s.classicOn then s.classic:UnlockHighlight() end end)
		end
		self.classicOn = on and self.classic ~= nil
		if self.classic then
			self.classic:SetShown(self.classicOn)
			-- The label (and any icon riding with it) must draw above the art,
			-- so it moves onto the art frame.
			self.label:SetParent(self.classicOn and self.classic or self)
			for _, r in ipairs(self.riders or {}) do r:SetParent(self.classicOn and self.classic or self) end
			if self.classicOn then
				self:SetBackdropColor(0, 0, 0, 0); self:SetBackdropBorderColor(0, 0, 0, 0)
				if ns.Classic and ns.Classic.FitTabArt then ns.Classic.FitTabArt(self) end
			end
		end
		self:SetActive(self.active)
	end
	-- (1.7.0-beta11) a secondary button (Protect beside the Loot Helper's Destroy): gray in both skins
	function b:SetSecondary(on)
		self.secondary = on and true or nil
		self:SetActive(self.active)
	end
	b:SetActive(false)
	-- Made inside a window that's already dressed in Classic (a pop-up's
	-- buttons, rows added later): Classic from the start, so no button ever
	-- shows the Modern look in Classic.
	local p, depth = parent, 0
	while p and depth < 8 do
		local st = p.classicState
		if st then
			if st.on then b:SetClassic(true) end
			break
		end
		p = p.GetParent and p:GetParent(); depth = depth + 1
	end
	return b
end
ns.TextButton = textButton

-- A footer button holding an icon and a count (the bag windows, the reagent
-- window, the bank's bag windows): the whole thing is one button in the
-- skin's own style, so the count is clickable too and reads as a control.
-- 20 px tall inside the 26 px footer, so the footer keeps its height.
local function countButton(parent, icon, tip, onClick)
	local b = textButton(parent, "", 40, onClick)
	b.tip = tip
	b.isCount = true
	b.icon = b:CreateTexture(nil, "OVERLAY")
	b.icon:SetSize(14, 14)
	b.icon:SetTexture(icon)
	b.icon:SetPoint("LEFT", b, "LEFT", 8, 0)
	b.label:ClearAllPoints()
	b.label:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
	b.riders = { b.icon }
	-- The icon takes the label's color, so it follows rest, hover and open.
	local setActive = b.SetActive
	function b:SetActive(on)
		setActive(self, on)
		local r, g, bl = self.label:GetTextColor()
		if r then self.icon:SetVertexColor(r, g, bl) end
	end
	function b:Fit() self:SetWidth(8 + 14 + 4 + math.ceil(self.label:GetStringWidth()) + 8) end
	b:SetActive(false)
	return b
end

local MUTED = { 0.62, 0.6, 0.55 }
local function iconButton(parent, texture, tip, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(24, 24)
	b.tex = b:CreateTexture(nil, "ARTWORK")
	b.tex:SetPoint("CENTER")
	b.tex:SetSize(16, 16)
	if texture:find("\\") then b.tex:SetTexture(texture) else b.tex:SetAtlas(texture) end
	b.tip = tip
	b:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
	b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.06)
	b:SetScript("OnClick", onClick)
	b:SetScript("OnEnter", function(self)
		self.tex:SetVertexColor(0.93, 0.91, 0.88)
		if offTip(self) then return end   -- (1.9.0-beta5)
		if ns.HelpTipsOK() then
			GameTooltip:SetOwner(self, "ANCHOR_TOP"); ns.TipText(GameTooltip, self.tip)
			-- An optional second line (a function, so it can describe the moment).
			local sub = type(self.tipSub) == "function" and self.tipSub(self) or self.tipSub
			if sub then ns.TipLine(GameTooltip, sub, nil, nil, nil, true) end
			GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function(self) self:SetActive(self.active); GameTooltip:Hide() end)
	hoverWash(b, 0.06)
	hover(b, function(x) if x.hover and modernSkin() and not x.active then x.tex:SetVertexColor(1, 1, 1) end end)
	function b:SetActive(on)
		self.active = on
		if on then self.tex:SetVertexColor(Skins:Accent()) else self.tex:SetVertexColor(unpack(self.restColor or MUTED)) end
	end
	b:SetActive(false)
	return b
end
ns.IconButton = iconButton
-- (2.0.0-beta19) A texture file this update adds is not seen by a game that was running when the update came until the
-- game is restarted (a /reload is not enough). The client's SetTexture says so (false), and then the fallback, a file
-- every 2.0 build has, shows instead, so the button is never blank.
function ns.SetIcon(tex, file, fallback)
	if tex:SetTexture(file) == false and fallback then tex:SetTexture(fallback) end
end
-- (2.0.0-beta19, Shweep: "modern's close icon is also smaller than other icons it is beside"; of the choices, "A")
-- Every window's close button wears the larger X (ui-close-window.tga), drawn at the size of the icons beside it. The
-- small x that removes a row from a list keeps ui-close.tga as it was.
ns.WINDOW_X = "Interface\\AddOns\\BagSmith\\Media\\ui-close-window.tga"
function ns.WindowCloseIcon(b)
	if b and b.tex then ns.SetIcon(b.tex, ns.WINDOW_X, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga") end
	return b
end

------------------------------------------------------------------------
-- Construction
------------------------------------------------------------------------
View.MIN_W = { main = 440, bank = 500 }   -- (1.6.0; 620 for both before)
-- (1.6.0-beta7, the beta6 audit's R3; Shweep) The columns a narrow window may not set aside (shown, unticked under Narrow
-- Windows) must still fit at their narrowest (30 px each, Item 90) beside the list's margins and scrollbar lane, so the
-- window can't be dragged narrower than that: the bags window's 440 (the bank's 500), or more when many columns are kept.
-- Returns the narrowest width and the plain minimum.
function View.MinWidthFor(bank)
	local base = bank and View.MIN_W.bank or View.MIN_W.main
	local db = ns.db
	if not db then return base, base end
	local cols, aside = db[bank and "bankCols" or "cols"], db[bank and "bankColAside" or "colAside"]
	local kept = 0
	for _, key in ipairs(type(cols) == "table" and cols or {}) do
		local canGo = key ~= "c" and type(aside) == "table" and ns.IndexOf(aside, key) ~= nil   -- (Qty never goes)
		if not canGo and ns.Columns:Usable(key) then kept = kept + 1 end   -- (1.12.0-beta1: AH Price, and a registered column, only while it can show)
	end
	local need = PAD * 2 + BAR_ROOM + (View.ITEM_MIN or 90) + kept * (View.COL_MIN or 30)
	return math.max(base, need), base
end
-- Applies that narrowest width to the bags or bank window: the resize grip stops there, and a window narrower than it
-- widens to it (the saved size isn't changed). Out of combat only (the window holds protected item buttons).
-- (1.9.0-beta8) The width the footer needs at its text size: a large amount of gold on the left, the count buttons on
-- the right (and the resize grip's room), so bigger footer text can't run the two together.
function View:FooterNeed()
	if not (self.footer and self.moneyText) then return 0 end
	local m = self.footerMeasure
	if not m then m = self.footer:CreateFontString(nil, "OVERLAY", footerFont()); m:Hide(); self.footerMeasure = m end
	m:SetFontObject(footerFont())
	m:SetText(GetMoneyString and GetMoneyString(99999999, true) or "9999g 99s 99c")
	if self.btnBags and self.btnBags.Fit then self.btnBags:Fit() end
	if self.btnReagent and self.btnReagent.Fit then self.btnReagent:Fit() end
	-- (2.2.0-beta1) a hidden count (Hide the Free Slot Counts) takes no room
	local right = 18 + ((self.btnBags and not View.CountsHidden()) and self.btnBags:GetWidth() or 0)
		+ ((self.btnReagent and self.btnReagent:IsShown()) and (self.btnReagent:GetWidth() + 6) or 0)
		+ ((self.btnBagBar and self.btnBagBar:IsShown()) and (self.btnBagBar:GetWidth() + 6) or 0)
	local mw = (m.GetUnboundedStringWidth and m:GetUnboundedStringWidth()) or m:GetStringWidth() or 0   -- (textWidth is below)
	return math.ceil(PAD * 2 + MONEY_X + mw + 20 + right + 12)
end
-- (2.3.0-beta2) the narrowest the window may be right now, worked out apart from applying it: Auto Width starts from it
-- (2.5.0-beta12) The records this window's search looks through, for the controller keyboard's suggestions: the bags',
-- or the bank's (live at the bank, else as last seen)
function View:SearchRecords()
	if self.isBank then
		local live = ns.bankItems
		if type(live) == "table" and #live > 0 then return live end
		return (ns.SavedBank and ns:SavedBank()) or {}
	end
	return ns.items or {}
end
function View:MinWidthNow()
	local minW = math.max(View.MinWidthFor(self.isBank), self:FooterNeed())   -- (beta8) and the footer's text
	-- (2.0.0-beta28) a sidebar of tabs inside the window takes its room from the list: the list keeps what it needs;
	-- (beta29) and so do the handle's step and the scrollbar's wider lane beside a sidebar on the right
	local insL, insR = self:ListSteps()
	return minW + insL + insR + (self:BarLane() - BAR_ROOM)
end
function View:ApplyMinWidth()
	if not self.big then return end
	ns:SafelyIf(self:CombatLocked(), "minwidth:" .. self.name, function()   -- (2.3.0-beta5) waits for the end of a fight only where the window is protected
		local f = self.frame
		local minW = self:MinWidthNow()
		self.minWidth = minW
		if f.SetResizeBounds then f:SetResizeBounds(minW, 300, 1400, 1200) end
		if (f:GetWidth() or 0) < minW then f:SetWidth(minW) end
	end)
end

function View.New(name, opts)
	local self = setmetatable({ name = name, opts = opts, kind = opts.kind }, View)
	self.isMain = opts.kind == "main"
	self.isBank = opts.kind == "bank"
	self.big = self.isMain or self.isBank   -- windows with search, tools, header, footer
	self.st = (self.isBank or opts.bank) and ns.uiBank or ns.ui
	ns.views[name] = self
	self:Build()
	-- (1.4.1) closing the window ends the session: the next open lays everything out in its true bag order (hooked
	-- after Build, which sets the frame's own OnHide)
	if self.frame and self.frame.HookScript then self.frame:HookScript("OnHide", function() self:FreshLayout() end) end
	-- (2.6.0-beta4) the bank window's own choice of character (unlinked) lasts while it's open
	-- (2.6.0-beta7, the self-audit, finding 4) and the one choice while linked, when your bags aren't open to let go of it
	-- themselves (ns:OnMainHidden): picked on the bank's picker with the bags closed, it stayed for their next opening
	if self.isBank and self.frame and self.frame.HookScript then
		self.frame:HookScript("OnHide", function()
			ns.ui.bankOwner = nil
			local main = ns.Window and ns.Window.main
			if ns.ui.owner and not (main and main.IsShown and main:IsShown()) then ns.ui.owner = nil end
		end)
	end
	return self
end

-- The character picker (the bags window's since 1.4; the bank window's too since 2.6.0-beta2, Shweep: "a picker for
-- both and just have both window's dropdown follow each other"). One choice for both windows (ns.ui.owner): picking in
-- either switches both, and each shows it (View:UpdateChrome). Its X goes back to your own, in both.
function View:MakePicker(title)
	local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
	self.charBtn = textButton(title, "", 170, function() ns.Popups:ToggleCharacters(self) end)
	self.charBtn:SetHeight(22)
	self.charBtn:SetPoint("LEFT", self.subText, "RIGHT", 10, 0)
	self.charIcon = self.charBtn:CreateTexture(nil, "ARTWORK")
	self.charIcon:SetSize(14, 14)
	self.charIcon:SetPoint("LEFT", 6, 0)
	-- (1.6.0-beta11, Shweep: "feel free to ellipse names") the level stands on its own at the right, before the arrow, and
	-- the name takes what's left, cut short with "..." in a narrow picker; the level is never cut
	self.charBtn.label:SetFontObject(faceFont())   -- (1.9.0-beta19)
	self.charLevel = fontString(self.charBtn, faceFont(), "RIGHT")
	self.charLevel:SetPoint("RIGHT", self.charBtn, "RIGHT", -View.PICKER_ARROW, 0)
	self.charLevel:SetTextColor(0.56, 0.55, 0.51)
	self.charBtn.label:ClearAllPoints()
	self.charBtn.label:SetPoint("LEFT", self.charIcon, "RIGHT", 5, 0)
	self.charBtn.label:SetPoint("RIGHT", self.charLevel, "LEFT", -5, 0)
	self.charBtn.label:SetJustifyH("LEFT")
	if self.charBtn.label.SetWordWrap then self.charBtn.label:SetWordWrap(false) end
	self.charArrow = self.charBtn:CreateTexture(nil, "OVERLAY")
	self.charArrow:SetSize(11, 11)
	self.charArrow:SetPoint("RIGHT", -6, 0)
	self.charArrow:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-chev-down.tga")
	self.charArrow:SetVertexColor(0.62, 0.6, 0.55)
	self.charReset = iconButton(title, MEDIA .. "ui-close.tga", self.isBank and L["Back to Your Own Bank"] or L["Back to Your Own Bags"], function() self:PickOwner(nil) end)
	self.charReset.tex:SetSize(11, 11)
	self.charReset:SetPoint("LEFT", self.charBtn, "RIGHT", 2, 0)
	self.charReset:Hide()
	-- (2.6.0-beta4) the bank window's link button, between its picker and the X (View:SetBankLinked)
	if self.isBank then
		self.charLink = iconButton(title, MEDIA .. "ui-link.tga", View.LINK_ON, function() self:SetBankLinked(not ns:BankFollowsBags()) end)
		self.charLink.tex:SetSize(14, 14)
		self.charLink.tipSub = function() return ns:BankFollowsBags() and View.LINK_ON_SUB or View.LINK_OFF_SUB end
		self.charLink:SetPoint("LEFT", self.charBtn, "RIGHT", 2, 0)
		self.charReset:ClearAllPoints()
		self.charReset:SetPoint("LEFT", self.charLink, "RIGHT", 2, 0)
	end
end

function View:Build()
	local f = CreateFrame("Frame", self.name, UIParent, "BackdropTemplate")
	self.frame = f
	f.view = self
	f:Hide()
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:SetResizable(true)
	-- (1.6.0) as narrow as 440 px (the bags window) or 500 (the bank, whose bag strip needs the room); up to 1400 wide,
	-- 1200 tall. Small bag windows size themselves.
	if f.SetResizeBounds then f:SetResizeBounds((View.MinWidthFor(self.isBank)), 300, 1400, 1200) end

	-- Title bar
	-- The whole top band drags the window, from the very top edge down to the
	-- title row. Buttons in the band sit above it and still take clicks.
	local drag = CreateFrame("Frame", nil, f)
	drag:SetPoint("TOPLEFT", 0, 0)
	drag:SetPoint("TOPRIGHT", 0, 0)
	drag:SetHeight(PAD + TITLE_H + 6)
	drag:EnableMouse(true)
	drag:RegisterForDrag("LeftButton")
	-- (1.7.0-beta2) Lock Windows: no moving (nor resizing, the grip below) while it's on
	drag:SetScript("OnDragStart", function() if ns:WindowsLocked() then return end; self.dragMoving = true; f:StartMoving(); ns.Buttons:WakeModernBorders() end)
	drag:SetScript("OnDragStop", function()
		if ns:WindowsLocked() and not self.dragMoving then return end   -- (locked: it never started, so no spot to save)
		self.dragMoving = nil
		f:StopMovingOrSizing(); self:SavePosition(); ns:RepositionPanels()
		ns.Buttons:WakeModernBorders()   -- (1.7.3) the borders settle where the window landed
	end)
	self.dragArea = drag

	local title = CreateFrame("Frame", nil, f)
	title:SetPoint("TOPLEFT", PAD, -PAD)
	title:SetPoint("TOPRIGHT", -PAD, -PAD)
	title:SetHeight(TITLE_H)
	title:SetFrameLevel(drag:GetFrameLevel() + 2)
	self.title = title
	-- What sits below the title row (search, toolbar, list) starts this far left of the title's left edge: 0 in
	-- Modern; in Classic, where the title moves beside the portrait, the difference back to the inner margin (1.3.0).
	self.belowShift = 0

	-- One band behind the whole toolbar area (title, search, tools). Its
	-- bottom edge is anchored once the tools row exists, below.
	title.band = f:CreateTexture(nil, "BACKGROUND")
	title.band:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -4)
	title.band:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
	title.band:SetTexture("Interface\\Buttons\\WHITE8X8")
	title.band:SetVertexColor(1, 1, 1, 0.045)
	title.band:SetPoint("BOTTOM", title, "BOTTOM", 0, -4)

	local mark = title:CreateTexture(nil, "ARTWORK")
	mark:SetSize(16, 16)
	mark:SetPoint("LEFT", 0, 0)
	mark:SetTexture("Interface\\AddOns\\BagSmith\\Media\\mark.tga")
	self.mark = mark
	self.titleText = fontString(title, "GameFontNormal")
	self.titleText:SetPoint("LEFT", mark, "RIGHT", 6, 0)
	self.subText = fontString(title, "GameFontHighlightSmall")
	self.subText:SetPoint("LEFT", self.titleText, "RIGHT", 8, 0)

	local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
	local close = iconButton(title, MEDIA .. "ui-close.tga", L["Close"], function()
		if self.kind == "bag" then
			-- Close just this window. The footer icon still opens or closes the
			-- whole set; once every window in a set is closed the set is off.
			ns:CloseBagWindow(self.opts.bags[1], self.opts.bank)
			ns:RefreshViews(true)
		else
			self:Hide()
		end
	end)
	ns.WindowCloseIcon(close)   -- (2.0.0-beta19)
	close:SetPoint("RIGHT", 2, 0)
	self.closeBtn = close
	if not self.big then
		-- Small windows keep their slot count in the title bar, left of the close button.
		self.titleCount = fontString(title, "GameFontHighlightSmall", "RIGHT")
		self.titleCount:SetPoint("RIGHT", close, "LEFT", -8, 0)
		self.titleText:SetPoint("RIGHT", self.titleCount, "LEFT", -10, 0)
		self.titleText:SetWordWrap(false)
		self.subText:Hide()
	end

	local anchorLeft = title
	if self.isMain then
		-- Travel Mode: beside the close button, same style.
		-- (2.0.0-beta39, Shweep: "my concern is a player finding the setting") while Travel Mode has the tabs out of sight
		-- (Hide Tabs in Travel Mode), the tooltip says so, and a right-click opens Settings at that switch; otherwise a
		-- right-click does nothing, as before
		self.btnTravel = iconButton(title, MEDIA .. "ui-signpost.tga", L["Travel Mode"], function(_, mouse)
			if mouse == "RightButton" then
				if self:TabsTravelHidden() and ns.SettingsPanel and ns.SettingsPanel.Open then ns.SettingsPanel:Open("sheets", "Hide Tabs in Travel Mode") end
				return
			end
			ns:ToggleTravel()
		end)
		self.btnTravel:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		self.btnTravel.tipSub = function()
			local tip, tabs = ns:TravelTip(), self:TabsTravelTip()   -- (beta40: the line follows the tabs)
			if tabs then tip = tip .. "\n\n" .. tabs end
			return tip
		end
		self.btnTravel:SetPoint("RIGHT", close, "LEFT", 0, 0)
		-- A thin divider: the tool icons on one side, the window's own
		-- controls (Travel Mode, close) on the other.
		self.titleDivider = title:CreateTexture(nil, "ARTWORK")
		self.titleDivider:SetSize(1, 16)
		-- (1.9.0-beta2, Shweep) Global Inventory: left of Travel Mode, the divider moving to its left
		self.btnGlobal = iconButton(title, MEDIA .. "ui-globe.tga", L["Global Inventory"], function() self:ToggleGlobal() end)   -- (2.5.0-beta25) with its Loading line
		self.btnGlobal.tipSub = function() return ns.ui.global and L["Click to go back to your bags."] or L["Every item on your characters on this realm, in one list."] end
		self.btnGlobal:SetPoint("RIGHT", self.btnTravel, "LEFT", 0, 0)
		self.titleDivider:SetPoint("RIGHT", self.btnGlobal, "LEFT", -4, 0)
		-- (2.6.1-beta1, Shweep: "a like Blizzard Wow button next to the global travel mode and close ... a W with an infinity
		-- over it") A way to Blizzard's bags, this once (Core/Hooks.lua, Hooks:VisitBlizzardBags): left of Global Inventory, with the
		-- window's own controls, the divider moving to its left. His own drawing, a W with an infinity looped across it.
		-- There for everyone unless Settings hides it (hideBlizzBagsBtn; View:SyncBlizzardButton). The picture is a file
		-- this update adds: a game that was running when the update came shows the bag bar's until it restarts (ns.SetIcon).
		self.btnBlizzard = iconButton(title, View.BLIZZARD_ICON, View.BLIZZARD_BAGS, function() if ns.Hooks and ns.Hooks.VisitBlizzardBags then ns.Hooks:VisitBlizzardBags() end end)
		ns.SetIcon(self.btnBlizzard.tex, View.BLIZZARD_ICON, View.BLIZZARD_ICON_FALLBACK)
		self.btnBlizzard.tipSub = function() return View.BlizzardTip() end
		-- (2.7.3-beta1) one press with the mouse, by the game's own code: while the pointer is on it, a secure button of
		-- the screen's lies over it and takes the click (Core/Hooks.lua, Hooks:OfferClick). Never this window's child.
		self.btnBlizzard:HookScript("OnEnter", function(btn) if ns.Hooks and ns.Hooks.OfferClick then ns.Hooks:OfferClick(btn) end end)
		self.btnBlizzard:SetPoint("RIGHT", self.btnGlobal, "LEFT", 0, 0)
		self:SyncBlizzardButton()
		self.btnSettings = iconButton(title, MEDIA .. "ui-cog.tga", L["Settings"], function() ns.SettingsPanel:Toggle() end)
		self.btnSettings:SetPoint("RIGHT", self.titleDivider, "LEFT", -4, 0)
		self.btnCurrency = iconButton(title, MEDIA .. "ui-wallet.tga", L["Currencies"], function() ns.Drawer:Toggle() end)
		self.btnCurrency:SetPoint("RIGHT", self.btnSettings, "LEFT", 0, 0)
		self.btnBank = iconButton(title, MEDIA .. "ui-bank.tga", L["Bank"], function() self:SetSheet(self.st.sheet == "Bank" and "All" or "Bank") end)
		self.btnBank:SetPoint("RIGHT", self.btnCurrency, "LEFT", 0, 0)
		-- The Gear Sets tab, the same way (shown when the client has equipment sets).
		self.btnGearSets = iconButton(title, MEDIA .. "ui-sword-shield.tga", L["Gear Sets"], function() self:SetSheet(self.st.sheet == "GearSets" and "All" or "GearSets") end)
		self.btnGearSets:SetPoint("RIGHT", self.btnBank, "LEFT", 0, 0)
		self.btnGearSets:Hide()
		-- The Disenchant Helper (1.2.0), shown while the helper is on in settings.
		self.btnDisenchant = iconButton(title, MEDIA .. "ui-disenchant.tga", L["Disenchant Helper"], function() if ns.Disenchant then ns.Disenchant:Toggle() end end)
		self.btnDisenchant:SetPoint("RIGHT", self.btnBank, "LEFT", 0, 0)
		self.btnDisenchant:Hide()
		-- (2.0.0-beta12, Shweep: "right click of broom") a right-click on the broom opens the game's Sorting choices
		-- for each bag (Core/BagSorting.lua); a left click cleans up, as ever. (The bank window's broom, since beta29,
		-- takes the left click only.)
		self.btnClean = iconButton(title, MEDIA .. "ui-broom.tga", L["Clean Up Bags"], function(btn, mouse)
			if mouse == "RightButton" then
				if ns.BagSorting then ns.BagSorting:ListMenu(btn) end
				return
			end
			self:CleanUp()
		end)
		self.btnClean:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		self.btnClean.tipSub = function()
			if InCombatLockdown() then return ns.CLEAN_IN_COMBAT_TIP end   -- (2.3.0-beta5)
			local BS = ns.BagSorting
			return (BS and BS:Available() and not ns.ui.owner and not ns.ui.global) and BS.TIP_BROOM or nil
		end
		self.btnClean:SetPoint("RIGHT", self.btnBank, "LEFT", 0, 0)
		-- (1.5.5) Travel Mode hides the toolbar and its Collapse All Sections button: a twin sits at the right end of
		-- Travel Mode's search box, just before the broom (Shweep's choice), showing only there and only with sections.
		-- (2.0.0-beta18, Shweep: "in Travel Mode ... to have an icon for swapping between list and icon view"; "this would live
		-- to the right of the open close sections arrows in travel mode") The List / Icons button, as on the toolbar: it
		-- shows the view you're in and switches to the other. It sits just before the broom, the arrows before it, and
		-- shows only in Travel Mode. In Modern the search box gives up its room (or folds into its icon a little sooner):
		-- his choice, "accept it folds sooner".
		self.btnViewTravel = iconButton(title, MEDIA .. "ui-list.tga", L["List View"], function() self:ToggleListIcons() end)
		self.btnViewTravel.tipSub = function() return self:Pref("view") == "list" and L["Click to switch to Icons"] or L["Click to switch to List"] end
		self.btnViewTravel:SetPoint("RIGHT", self.btnClean, "LEFT", -2, 0)
		self.btnViewTravel:Hide()
		self.btnLanesTravel = iconButton(title, MEDIA .. "ui-collapse.tga", L["Collapse or Expand All Sections"], function() self:ToggleAllLanes() end)
		self.btnLanesTravel:SetPoint("RIGHT", self.btnViewTravel, "LEFT", 0, 0)
		self.btnLanesTravel:Hide()

		-- Character picker
		self:MakePicker(title)
	end
	if self.big then
		-- Search + filter
		local search = CreateFrame("EditBox", self.name .. "Search", f, "SearchBoxTemplate")
		search:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 4, -2)
		search:SetPoint("TOPRIGHT", title, "BOTTOMRIGHT", -70, -2)
		search:SetHeight(TOOL_H)
		search:SetAutoFocus(false)
		search.bsSearch = true   -- (2.5.0-beta10) the controller's keyboard: a search starts without a capital
		search.bsHint = function() return self.isBank and L["Search your bank"] or L["Search your bags"] end   -- (2.5.0-beta11) its hint
		-- (2.5.0-beta12) the controller keyboard's title strip (Classic) and its suggestions: this window's own items
		search.bsTitle = function() return self.isBank and L["Search Your Bank"] or L["Search Your Bags"] end
		search.bsSuggest = function() return { recs = self:SearchRecords() } end
		-- Above the drag band: in Travel Mode the search sits in the title row.
		search:SetFrameLevel(drag:GetFrameLevel() + 3)
		search:HookScript("OnTextChanged", function(box)
			local t = box:GetText() or ""
			if t ~= self.st.filters.text then
				self.st.filters.text = t
				local P = ns.Popups
				if P.filter and P.filter:IsShown() and P.view == self and not P.syncing then P.syncing = true; P.filter.search:SetText(t); P.syncing = false end
				ns:RefreshViews()
			end
		end)
		search:SetScript("OnEscapePressed", function(box) box:SetText(""); box:ClearFocus() end)
		self.search = search
		-- (1.9.0-beta4, Shweep) Travel Mode, too narrow for the search box in the title row: a search icon in its place;
		-- clicked, search opens as its own full-width row under the title, and folds back once cleared and left
		if self.isMain then
			self.btnSearchFold = iconButton(self.title, "Interface\\AddOns\\BagSmith\\Media\\ui-search.tga", L["Search"], function() self:OpenTravelSearch(not self.searchOpen) end)
			self.btnSearchFold:Hide()
			search:HookScript("OnEditFocusLost", function(box)
				if self.searchOpen and (box:GetText() or "") == "" then self:OpenTravelSearch(false) end
			end)
		end
		-- (2.3.0-beta1) the room the box keeps for its note (View:NoteRoom): what follows the box hangs after it
		self.noteSlot = CreateFrame("Frame", nil, f); self.noteSlot:SetSize(0.1, TOOL_H)
		self.noteSlot:SetPoint("LEFT", search, "RIGHT", 0, 0)
		self.btnFilter = textButton(f, L["Filter"], 64, function() ns.Popups:ToggleFilters(self) end)
		self.btnFilter.label:SetFontObject(faceFont())   -- (1.9.0-beta19)
		self.btnFilter:SetHeight(TOOL_H - 4)
		self.btnFilter:SetPoint("LEFT", self.noteSlot, "RIGHT", 6, 0)
		-- (2.3.0-beta1, Shweep: the bank's count "get's cut off" in Classic; "why not end of search bar, it's rather long -
		-- could even shringk it to hold space for this"; "can't find a easy way to clear a filter in bank or bag that feel
		-- intuitive") The note ("4 of 49 shown", "saved view", "read only") sits after the search box, in room the box
		-- keeps for it all the time (so it never changes length while you type), with an x that clears the search and
		-- every filter, as the Filters window's Clear All does. Travel Mode keeps it on the title row (View:PlaceNote).
		self.countNote = fontString(f, "GameFontHighlightSmall")
		self.countNote:SetTextColor(unpack(MUTED)); self.countNote:Hide()
		self.countMeasure = fontString(f, "GameFontHighlightSmall"); self.countMeasure:Hide()
		self.btnShowAll = iconButton(f, MEDIA .. "ui-close.tga", L["Clear Search and Filters"], function() self:ShowAll() end)
		self.btnShowAll.tipSub = L["Shows everything in this tab again."]
		self.btnShowAll:SetSize(18, 18); self.btnShowAll.tex:SetSize(11, 11)
		self.btnShowAll:SetFrameLevel(search:GetFrameLevel()); self.btnShowAll:Hide()

		-- Tools row. Spans the window (not the search row): the search row
		-- follows the toolbar's end (see LayoutTools), so the toolbar must not
		-- take its width from the search row, or the two would chase each other.
		-- (1.5.2) Its left edge hangs from the title too, at the rows' inner margin (PlaceSearch re-places it with the
		-- Classic shift), not from the search box: in the Classic bank the search box alone moves clear of the portrait,
		-- and the toolbar and everything below it must stay put.
		local tools = CreateFrame("Frame", nil, f)
		tools:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -(2 + TOOL_H + 4))
		tools:SetPoint("TOPRIGHT", title, "BOTTOMRIGHT", 0, -(2 + TOOL_H + 4))
		tools:SetHeight(TOOL_H)
		self.tools = tools
		self.toolItems = {}
		-- An exclusive group: a small muted label, then joined segments with no
		-- gap between them, so it reads as one control. Standalone actions get
		-- their own separate buttons with clear space around them.
		local function seg(label, items, get, set)
			local btns = {}
			local lbl = fontString(tools, faceFont())   -- (1.9.0-beta19: the chosen Font, as the buttons)
			lbl:SetText(label); lbl:SetTextColor(0.56, 0.55, 0.51)
			self.toolItems[#self.toolItems + 1] = { frame = lbl, width = lbl:GetStringWidth(), gap = 6, isLabel = true }
			-- One bordered container holds the segments; thin dividers separate
			-- them; the active one gets a fill plus its own full outline on top.
			local total = 0
			for _, it in ipairs(items) do total = total + (it[3] or 54) end
			local box = CreateFrame("Frame", nil, tools, "BackdropTemplate")
			box:SetSize(total + 2, 20)
			self.segBoxes = self.segBoxes or {}
			self.segBoxes[#self.segBoxes + 1] = box
			box.btns = btns
			self.toolItems[#self.toolItems + 1] = { frame = box, width = total + 2, gap = 14 }
			box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
			local sx = 1
			for i, it in ipairs(items) do
				local w = it[3] or 54
				local b = CreateFrame("Button", nil, box, "BackdropTemplate")
				b:SetSize(w, 18)
				b.baseW = w   -- (2.5.0-beta20) its least width; wider when its words need it (View:FitSegments)
				b:SetPoint("LEFT", box, "LEFT", sx, 0)
				b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
				b.label = fontString(b, faceFont(), "CENTER"); b.label:SetPoint("CENTER"); b.label:SetText(it[2])
				b.value = it[1]
				b:SetScript("OnClick", function() set(it[1]); for _, o in ipairs(btns) do o:SetActive(get() == o.value) end; ns:RefreshViews(true) end)
				if i < #items then
					b.divider = box:CreateTexture(nil, "ARTWORK")
					b.divider:SetTexture("Interface\\Buttons\\WHITE8X8"); b.divider:SetWidth(1)
					b.divider:SetPoint("TOP", box, "TOPLEFT", sx + w, -1); b.divider:SetPoint("BOTTOM", box, "BOTTOMLEFT", sx + w, 1)
				end
				function b:SetActive(on)
					self.active = on
					local s = Skins:Current()
					local hov = self.hover and modernSkin()
					if on then
						local ar, ag, ab = Skins:Accent()
						if hov then self:SetBackdropColor(0.29, 0.28, 0.24, 1) else self:SetBackdropColor(0.23, 0.22, 0.19, 1) end
						self:SetBackdropBorderColor(ar, ag, ab, hov and 1 or 0.9)
						self:SetFrameLevel(box:GetFrameLevel() + 3)
						self.label:SetTextColor(s.heading[1], s.heading[2], s.heading[3])
					else
						-- Hovered: a light fill and a full-color label, no border, so
						-- the group still reads as one outlined control.
						if hov then self:SetBackdropColor(1, 1, 1, 0.07) else self:SetBackdropColor(0, 0, 0, 0) end
						self:SetBackdropBorderColor(0, 0, 0, 0)
						self:SetFrameLevel(box:GetFrameLevel() + 1)
						if hov then self.label:SetTextColor(s.text[1], s.text[2], s.text[3]) else self.label:SetTextColor(s.muted[1], s.muted[2], s.muted[3]) end
					end
				end
				hover(b, function(x) if modernSkin() and not x.classicOn then x:SetActive(x.active) end end)
				b:HookScript("OnEnter", offTip); b:HookScript("OnLeave", function(x) if x.offReason then GameTooltip:Hide() end end)   -- (1.9.0-beta5)
				btns[#btns + 1] = b
				self.segButtons = self.segButtons or {}
				self.segButtons[#self.segButtons + 1] = b
				sx = sx + w
			end
			local function skin()
				local s = Skins:Current()
				if self.classicApplied then
					-- Classic draws these as separate Blizzard buttons; no group outline.
					box:SetBackdropColor(0, 0, 0, 0); box:SetBackdropBorderColor(0, 0, 0, 0)
					return
				end
				box:SetBackdropColor(s.chip[1], s.chip[2], s.chip[3], 1); box:SetBackdropBorderColor(s.line[1], s.line[2], s.line[3], 1)
				for _, b in ipairs(btns) do if b.divider then b.divider:SetVertexColor(s.line[1], s.line[2], s.line[3], 1) end end
			end
			Skins:Register(box, skin)
			local function sync() for _, o in ipairs(btns) do o:SetActive(get() == o.value) end end
			sync()
			return sync
		end
		-- (2.0.0-beta18, Shweep: "wonder if All was ever the best name?"; "Combined") the first choice is Combined (it was All,
		-- beside the All tab); its button is wider to fit, and a narrow window steps down a little sooner
		self.syncGrp = seg(L["Sections"], { { "none", L["Combined"], 60 }, { "type", L["By Section"], 64 }, { "bag", L["By Bag"], 54 } }, function() return self:Pref("grp") end, function(v) self:SetPref("grp", v) end)
		self.grpSegBtns = self.segBoxes[#self.segBoxes].btns   -- (1.9.0-beta17) By Bag, greyed in Global Inventory
		self.toolItems[#self.toolItems].hideAt = 3
		-- (1.6.0) For narrow windows: Sections as one button with a menu (from the fourth step), then, at the fifth,
		-- Sort drops "Sort:", and Merge Stacks and List / Icons become icons.
		self.btnGrpMenu = textButton(tools, "", 88, function(b)
			local cur, items = self:Pref("grp"), {}
			for _, it in ipairs(View.GRP_CHOICES) do
				-- (1.9.0-beta17, Shweep: "By Bag needs to be disabled / greyed out and needs tooltip") not in Global Inventory
				local off = it[1] == "bag" and self.isMain and ns.ui.global
				-- (2.0.0-beta14, Shweep: "Round marks on the four pick-one lists") one of the three is in use
				items[#items + 1] = { text = it[2], radio = true, checked = cur == it[1], disabled = off or nil,
					tipNote = off and View.GLOBAL_OFF or nil, tip = off and View.GLOBAL_WHY.byBag or nil,
					onClick = function()
						self:SetPref("grp", it[1]); self.syncGrp(); self:SyncTools(); ns:RefreshViews(true)
					end }
			end
			ns.ShowMenu(items, b)
		end)
		self.btnGrpMenu.tip = L["Sections"]
		self.btnGrpMenu.label:SetFontObject(faceFont())   -- (1.9.0-beta19)
		self.btnGrpMenu.tipSub = L["Show all your items together, by section, or by bag"]
		self.btnGrpMenu.label:ClearAllPoints()
		self.btnGrpMenu.label:SetPoint("LEFT", 8, 0); self.btnGrpMenu.label:SetPoint("RIGHT", -18, 0)
		self.btnGrpMenu.chev = self.btnGrpMenu:CreateTexture(nil, "OVERLAY")
		self.btnGrpMenu.chev:SetSize(10, 10); self.btnGrpMenu.chev:SetPoint("RIGHT", -6, 0)
		self.btnGrpMenu.chev:SetTexture(MEDIA .. "ui-chev-down.tga")
		self.btnGrpMenu.chev:SetVertexColor(MUTED[1], MUTED[2], MUTED[3])
		self.btnGrpMenu.riders = { self.btnGrpMenu.chev }
		self.toolItems[#self.toolItems + 1] = { frame = self.btnGrpMenu, width = 88, gap = 14, onlyAt = 3 }
		self.btnSort = textButton(tools, L["Sort: Rarity"], 96, function()
			local modes, cur = { "quality", "name", "ilvl", "newest", "oldest", "off" }, self:Pref("sort")
			local i = ns.IndexOf(modes, cur) or 1
			-- A header sort is let go of, as always. (1.12.1-beta1) With one exception: a choice made on the other side
			-- of the globe that isn't in use on this one (the bags' sort by Pawn while Global Inventory shows, Global
			-- Inventory's by Who while the bags do). That one is the other side's to keep, and this button changes
			-- this side's own sort only.
			local cs = self.st.colSort
			local otherSide = cs and self.isMain and ((cs.global and true or false) ~= (ns.ui.global and true or false))
			if not (otherSide and not ns:ActiveColSort(self.st, self)) then self.st.colSort = nil end
			self:SetPref("sort", modes[i % #modes + 1])
			self:SyncTools(); ns:RefreshViews(true)
		end)
		self.btnSort.label:SetFontObject(faceFont())   -- (1.9.0-beta19)
		self.toolItems[#self.toolItems + 1] = { frame = self.btnSort, width = 96, gap = 8, w4 = 72 }
		-- (2.0.0-beta19, Shweep: "option B") The icon buttons go together at the row's right end: Collapse or Expand All
		-- Sections, Merge Stacks, List / Icons (right = true). The collapse arrows stood between Sections and Sort.
		self.btnLanes = iconButton(tools, MEDIA .. "ui-collapse.tga", L["Collapse or Expand All Sections"], function() self:ToggleAllLanes() end)
		self.toolItems[#self.toolItems + 1] = { frame = self.btnLanes, width = 24, gap = 4, live = true, right = true }
		local function toggleMerge()
			-- (1.9.0-beta5, Shweep) greyed in Global Inventory, which already shows each item once (beta4's All Rows is gone)
			if self.isMain and ns.ui.global then return end
			self:SetPref("mergeStacks", not self:Pref("mergeStacks")); self:SyncTools(); ns:RefreshViews(true)
		end
		self.btnMerge = textButton(tools, L["Merge Stacks"], 92, toggleMerge)
		self.btnMerge.label:SetFontObject(faceFont())   -- (1.9.0-beta19)
		self.btnMerge.tip = L["Combine stacks of the same item into one, with the total count: one row in List view, one icon in Icons"]
		-- (2.0.0-beta18, Shweep: "merge can also become an icon (not in travel mode, just in reg mode) and that could be an
		-- icon button"; of the icons, "origin merge": its own) Merge Stacks is its icon button at every width; the words
		-- were the toolbar's until its narrowest step. The worded button is kept, never shown (the Classic skin dresses it).
		self.btnMerge:Hide()
		self.btnMergeIcon = iconButton(tools, MEDIA .. "ui-merge.tga", L["Merge Stacks"], toggleMerge)
		self.btnMergeIcon.tipSub = function() return self:Pref("mergeStacks") and L["On: each item shows once, with its total count"] or L["Off: click to show each item once, with its total count"] end
		self.toolItems[#self.toolItems + 1] = { frame = self.btnMergeIcon, width = 24, gap = 4, live = true, right = true }
		-- (2.0.0-beta18, Shweep: "honestly could replace the words when not in travel mode (both places a square button)")
		-- List / Icons is its icon button at every width too: the list icon in List view, a grid of four filled squares in
		-- Icons view ("filled grid, the list you showed"). The worded switch and its "View" label are gone.
		self.syncView = function() end
		self.btnViewIcon = iconButton(tools, MEDIA .. "ui-list.tga", L["List View"], function() self:ToggleListIcons() end)
		self.btnViewIcon.tipSub = function() return self:Pref("view") == "list" and L["Click to switch to Icons"] or L["Click to switch to List"] end
		self.toolItems[#self.toolItems + 1] = { frame = self.btnViewIcon, width = 24, gap = 0, live = true, right = true }
		-- (1.12.4, a player's report: "there's no clean up option for the bank"; folded into 2.0 in 2.0.0-beta29) The bank
		-- window's own broom, in its search row between the search box and Filter: the search box gives it the room, so
		-- the toolbar below is as it was (the bank's title row folds away in the Classic skin). At the bank, Clean Up
		-- sorts your bags and your bank together from either window (Shweep: "for now tho the hotfix would keep them
		-- synced always"); away from it, greyed: the bank there is a saved view.
		if self.isBank then
			self.btnCleanBank = iconButton(title, MEDIA .. "ui-broom.tga", L["Clean Up Bags and Bank"], function() self:CleanUp() end)   -- (the title row's, as the bags window's broom is; placed in the search row)
			self.btnCleanBank.tipSub = L["Sorts your bags and your bank, and stacks their items"]
			self.btnCleanBank:SetPoint("LEFT", self.noteSlot, "RIGHT", View.CLEAN_BANK_GAP, 0)
			self.btnFilter:ClearAllPoints()
			self.btnFilter:SetPoint("LEFT", self.btnCleanBank, "RIGHT", View.CLEAN_BANK_GAP, 0)
		end
		title.band:ClearAllPoints()
		title.band:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -4)
		title.band:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
		title.band:SetPoint("BOTTOM", tools, "BOTTOM", 0, -6)
		self:LayoutTools()
		tools:SetScript("OnSizeChanged", function() self:LayoutTools() end)
		anchorLeft = tools
	end
	-- (2.6.0-beta2) the bank window's own character picker, in its title row as the bags window's (View:MakePicker)
	if self.isBank then self:MakePicker(title) end
	if self.kind == "main" then
		-- The bag strip (backpack, bag slots, reagent bag slot): the same band
		-- as the bank window's, shown with the footer's bag-slots button.
		local bagBar = CreateFrame("Frame", nil, f, "BackdropTemplate")
		bagBar:SetPoint("TOPLEFT", anchorLeft, "BOTTOMLEFT", 0, -10)
		bagBar:SetPoint("TOPRIGHT", anchorLeft, "BOTTOMRIGHT", 0, -10)
		bagBar:SetHeight(1)
		bagBar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
		bagBar:SetBackdropColor(1, 1, 1, 0.04)
		bagBar:SetBackdropBorderColor(1, 1, 1, 0.08)
		bagBar:Hide()
		self.bagBar = bagBar
		self.bagBarAnchor = anchorLeft
	end
	if self.isBank then
		-- Bank bag slot bar: a clearly separated band of its own.
		local bankBar = CreateFrame("Frame", nil, f, "BackdropTemplate")
		-- A little more room under the toolbar so the strip doesn't crowd it.
		bankBar:SetPoint("TOPLEFT", anchorLeft, "BOTTOMLEFT", 0, -10)
		bankBar:SetPoint("TOPRIGHT", anchorLeft, "BOTTOMRIGHT", 0, -10)
		bankBar:SetHeight(1)
		bankBar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
		bankBar:SetBackdropColor(1, 1, 1, 0.04)
		bankBar:SetBackdropBorderColor(1, 1, 1, 0.08)
		self.bankBar = bankBar
		anchorLeft = bankBar
	end

	-- Column header
	local header = CreateFrame("Frame", nil, f)
	header:SetPoint("TOPLEFT", anchorLeft, "BOTTOMLEFT", 0, -4)
	header:SetPoint("TOPRIGHT", anchorLeft, "BOTTOMRIGHT", 0, -4)
	self.headerAnchor = anchorLeft
	header:SetHeight(HEADER_H)
	header.line = header:CreateTexture(nil, "ARTWORK")
	header.line:SetPoint("BOTTOMLEFT"); header.line:SetPoint("BOTTOMRIGHT"); header.line:SetHeight(1)
	self.header = header
	self.headerLabels = {}
	local function headerLabel(key, text)
		local b = CreateFrame("Button", nil, header)
		b:SetHeight(HEADER_H)
		b.text = fontString(b, ns.Fonts and ns.Fonts:Name("GameFontHighlightSmall") or "GameFontHighlightSmall")   -- (1.9.0-beta8) Text Size
		b.text:SetAllPoints()
		b.text:SetText(text)
		b.key = key
		b:SetScript("OnClick", function()
			ns:SortByColumn(self.st, key)
			-- (1.12.1-beta1) which side of the globe chose it, the bags or Global Inventory: the Sort button leaves
			-- alone a choice of the other side's that isn't in use on this one
			if self.st.colSort then self.st.colSort.global = (self.isMain and ns.ui.global) and true or nil end
			if self.SyncTools then self:SyncTools() end
			ns:RefreshViews(true)
		end)
		b:SetScript("OnEnter", function(btn)
			if not ns.HelpTipsOK() then return end
			GameTooltip:SetOwner(btn, "ANCHOR_TOP")
			ns.TipText(GameTooltip, L["Click to sort by %s"]:format(text))
			if key == "age" then ns.TipLine(GameTooltip, L["Time since BagSmith first saw the item in your bags"], 0.6, 0.6, 0.6) end
			-- (1.12.0-beta1) a registered column says what it shows (Pawn's: how much of an upgrade)
			local reg = ns.Columns:Get(key)
			if reg and reg.tip then ns.TipLine(GameTooltip, reg.tip, 0.6, 0.6, 0.6) end
			ns.TipLine(GameTooltip, L["Drag the gold line on either side to resize"], 0.6, 0.6, 0.6)
			-- (1.6.0-beta6) what a narrow window has set aside, and where to choose
			local aside = self:AsideText()
			if aside then ns.TipLine(GameTooltip, aside, 0.98, 0.78, 0.46) end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		hover(b, function(x)
			if not modernSkin() then return end
			local sk = Skins:Current()
			x.text:SetTextColor(unpack(x.hover and sk.text or sk.muted))
		end)
		self.headerLabels[key] = b
		return b
	end
	headerLabel("n", L["Item"])
	for _, c in ipairs(ns.COLS) do headerLabel(c[1], c[2]) end
	headerLabel("who", L["Who"])   -- (1.9.0-beta2) Global Inventory's own column
	-- (1.12.0-beta1) the registered columns there are now (Pawn's); one registered later gets its heading when it is
	-- first laid out (View:LayoutHeader)
	for _, key in ipairs(ns.Columns.keys) do headerLabel(key, ns.COL_LABEL[key] or key) end
	self.MakeHeaderLabel = headerLabel

	-- Sheet tabs (main and bank)
	if self.big then
		local tabs = CreateFrame("Frame", nil, f)
		tabs:SetPoint("BOTTOMLEFT", PAD, PAD + FOOTER_H + 2)
		tabs:SetPoint("BOTTOMRIGHT", -PAD, PAD + FOOTER_H + 2)
		tabs:SetHeight(TAB_H)
		self.tabs = tabs
		self.tabButtons = {}
	end

	-- Footer
	local footer = CreateFrame("Frame", nil, f)
	footer:SetPoint("BOTTOMLEFT", PAD, PAD)
	footer:SetPoint("BOTTOMRIGHT", -PAD, PAD)
	footer:SetHeight(FOOTER_H)
	footer.line = footer:CreateTexture(nil, "ARTWORK")
	footer.line:SetPoint("TOPLEFT"); footer.line:SetPoint("TOPRIGHT"); footer.line:SetHeight(1)
	self.footer = footer
	self.footerKey = FOOTER_H .. ":0:0"   -- (beta8) as built; LayoutFooter places it for the skin and Footer Text Size (beta29: and the lift)
	self.moneyText = fontString(footer, footerFont())
	-- The gold sits 10 px in from the left, closer to the room the count
	-- buttons keep on the right.
	self.moneyText:SetPoint("LEFT", MONEY_X, 0)
	-- (1.8.0-beta12, Shweep) Click your gold to open or close the currency drawer (the main window's; it opens beside it).
	-- (1.9.1-beta1, Shweep: "In bank window mousing over the gold in corner should display same tool tip as main bag")
	-- the bank's gold has the same tooltip; only the bags' opens the drawer
	if self.kind == "main" or self.kind == "bank" then
		local main = self.kind == "main"
		local mb = CreateFrame("Button", nil, footer)
		mb:SetPoint("TOPLEFT", self.moneyText, "TOPLEFT", -4, 4)
		mb:SetPoint("BOTTOMRIGHT", self.moneyText, "BOTTOMRIGHT", 4, -4)
		if main then mb:SetScript("OnClick", function() if ns.Drawer then ns.Drawer:Toggle() end end) end
		-- (1.9.0-beta1, Shweep) the tooltip lists your gold: each character's on this realm, Shift for the account
		function mb:ShowGoldTip(again)
			-- (beta2, Shweep: holding Shift reshaped it) shown again from scratch, as a fresh hover
			if again then GameTooltip:Hide() end
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			if GameTooltip.ClearLines then GameTooltip:ClearLines() end
			if ns.Inventory then ns.Inventory:AddGoldLines(GameTooltip) end
			if main and ns.HelpTipsOK() then
				GameTooltip:AddLine(" ")
				ns.TipLine(GameTooltip, L["Click to open or close the currency drawer."], 0.8, 0.8, 0.8, true)
			end
			GameTooltip:Show()
		end
		mb:SetScript("OnEnter", function(b) if ns.Inventory then ns.Inventory.goldOwner = b end; b:ShowGoldTip() end)
		mb:SetScript("OnLeave", function() if ns.Inventory then ns.Inventory.goldOwner = nil end; GameTooltip:Hide() end)
		self.moneyButton = mb
	end
	-- Leave room for the resize grip in the corner of the main window.
	local rightEdge = self.big and -18 or -2
	if self.isBank then
		self.btnBags = countButton(footer, "Interface\\AddOns\\BagSmith\\Media\\mark.tga", L["Show each bank bag in its own small window"], function()
			ns.ui.bankBagWindows = not ns.ui.bankBagWindows; ns.ui.closedBankBags = {}; self:SyncTools(); ns:RefreshViews(true)
		end)
	elseif self.kind == "main" then
		self.btnBags = countButton(footer, "Interface\\AddOns\\BagSmith\\Media\\mark.tga", L["Show the backpack and each bag in its own small window"], function()
			local b = ns.SessionWindows(); ns.ui.bagWindows = not b; ns.ui.closedBags = {}; self:SyncTools(); ns:RefreshViews(true)
		end)
		-- Side by side: [reagent button] 6px [bags button]
		self.btnReagent = countButton(footer, "Interface\\AddOns\\BagSmith\\Media\\ui-leaf.tga", L["Show the bag in your reagent bag slot in its own small window"], function()
			local _, r = ns.SessionWindows(); ns.ui.reagentWindow = not r
			self:SyncTools(); ns:RefreshViews(true)
		end)
		self.btnReagent:SetPoint("RIGHT", self.btnBags, "LEFT", -6, 0)
		self.reagentText = self.btnReagent.label
		-- The bag strip's toggle: a wide button that looks like a row of bag slots.
		self.btnBagBar = ns.TextButton(footer, "", 62, function()
			ns:Set("bagBar", not ns.db.bagBar)
		end)
		self.btnBagBar:SetHeight(20)
		self.btnBagBar.inFooter = true   -- keeps 20 px in Classic, like the count buttons beside it
		self.btnBagBar.tip = L["Show or hide your bags: equip or swap bags, and open a bag's own window"]
		-- A narrow slot and six square slots: a mini bag bar, BagSmith's "open your bags" mark.
		local bi = self.btnBagBar:CreateTexture(nil, "OVERLAY")
		bi:SetSize(56, 14); bi:SetPoint("CENTER", 0, 0)
		bi:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-bagbar.tga")
		self.btnBagBar.icon = bi
		self.btnBagBar.riders = { bi }
		self.btnBagBar:HookScript("OnEnter", function(b) b.iconHover = true; self:ColorBagBarButton() end)
		self.btnBagBar:HookScript("OnLeave", function(b) b.iconHover = false; self:ColorBagBarButton() end)
	end
	if self.btnBags then
		self.btnBags:SetPoint("RIGHT", footer, "RIGHT", rightEdge, 0)
		self.freeText = self.btnBags.label   -- the count lives inside the button
		self.btnBags.tipInfo = function() return self:FreeTip() end   -- (1.8.0-beta5) the free slots by kind of bag
		-- (1.8.0-beta12, Shweep) the footer's other count button shows the same breakdown
		if self.btnReagent then self.btnReagent.tipInfo = function() return self:FreeTip() end end
	else
		self.freeText = fontString(footer, footerFont(), "RIGHT")
		self.freeText:SetPoint("RIGHT", rightEdge, 0)
	end
	self.statusText = fontString(footer, footerFont(), "CENTER")
	-- (beta8) the count buttons' text in the footer's font too
	for _, b in ipairs({ self.btnBags or false, self.btnReagent or false }) do if b and b.label then b.label:SetFontObject(footerFont()) end end
	self.statusText:SetPoint("CENTER")
	self.favChips = {}

	-- Scroll region
	local scroll = CreateFrame("ScrollFrame", self.name .. "Scroll", f, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -2)
	if self.big then
		scroll:SetPoint("BOTTOMRIGHT", self.tabs or footer, "TOPRIGHT", -BAR_ROOM, 4)
	else
		-- Small windows have no column header: the grid starts under the title,
		-- 8 px clear of the header band (the band ends 4 px below the title),
		-- the same room the grid has at its sides.
		footer:Hide()
		header:Hide()
		scroll:ClearAllPoints()
		scroll:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
		scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD - BAR_ROOM, PAD)
	end
	-- A size change (resizing, the window opening) re-checks whether the scrollbar is needed.
	scroll:HookScript("OnSizeChanged", function() self:ListAreaSized() end)
	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(1, 1)
	scroll:SetScrollChild(child)
	self:SetupScroll(scroll, child)
	-- Slim scrollbar: no arrow buttons, just a track and thumb. The mouse
	-- wheel keeps working through the template.
	local sb = scroll.ScrollBar
	if sb then
		sb:ClearAllPoints()
		sb:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, -2)
		sb:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 2)
		for _, key in ipairs({ L["Back"], L["Forward"], "ScrollUpButton", "ScrollDownButton" }) do
			local btn = sb[key] or _G[(sb:GetName() or "") .. key]
			if btn then btn:SetAlpha(0); btn:EnableMouse(false) end
		end
		if sb.Track and sb.Track.Thumb then
			sb.Track.Thumb:SetAlpha(0.6)
		end
	end

	-- Resize grip (bottom-right)
	local grip = CreateFrame("Button", nil, f)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", -4, 4)
	grip.tex = grip:CreateTexture(nil, "ARTWORK")
	grip.tex:SetAllPoints()
	grip.tex:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	-- (1.7.3-beta2, Shweep's choice) Resizing drags an outline, not the window: the window keeps its size and contents
	-- until the button is let go, then takes the outline's size and lays out once. Resizing the window itself
	-- re-laid the contents while the size passed through (1.7.3-beta1 did it 20 times a second: it flickered, worst in
	-- Classic), or left them stale or blank (1.7.2).
	grip:SetScript("OnMouseDown", function()
		if ns:WindowsLocked() then self.lockedPress = true; return end   -- (1.7.0-beta2) Lock Windows
		self.sizing = true
		self:StartOutlineResize()
	end)
	grip:SetScript("OnMouseUp", function()
		if self.lockedPress then self.lockedPress = nil; return end
		self:EndOutlineResize()
		self.sizing = false
		-- Dragging never changes the size mode: in Fit to Items it sets the
		-- largest size; in Scalable it sets the size. Values are rounded.
		local w, h = math.floor(f:GetWidth() + 0.5), math.floor(f:GetHeight() + 0.5)
		if self.isBank then
			ns:Set("bankW", w, true); ns:Set("bankH", h, true)
		elseif self:GlobalSize() then
			-- (1.9.0-beta13) resized in Global Inventory: its own size, never the bags'
			local G = ns.Inventory:Settings(); G.w, G.h = w, h
			local P = ns.SettingsPanel   -- (beta14) an open Settings shows it in Width and Height
			if P and P.ShowStepValue and P.frame and P.frame:IsShown() then P:ShowStepValue("__globalW", w); P:ShowStepValue("__globalH", h) end
		elseif ns.db.sizeMode == "auto" then
			ns:Set("maxW", w, true); ns:Set("maxH", h, true)
		else
			ns:Set("fixW", w, true); ns:Set("fixH", h, true)
		end
		-- Keep the window exactly where the resize left it (the saved spot
		-- was from before, so re-applying it made the window jump).
		self:SaveSizedPosition()
		if not self:GlobalSize() then self:ShowSizeInSettings() end   -- (1.7.3-beta6) an open Settings panel shows the size just saved
		self.refreshWanted = nil
		self:ApplySize(); self:Refresh(true)
		-- Once more on the next frame: the client can settle the new size a
		-- frame after the drag ends, and the layout should use the final one.
		ns:NextFrame("settle:" .. self.name, function() self:FinishResizeLayout() end)
		ns.Buttons:WakeModernBorders()
	end)
	self.grip = grip

	if self.kind == "main" then
		f:SetScript("OnSizeChanged", function() ns:NextFrame("panels", function() ns:RepositionPanels() end) end)
	end
	table.insert(UISpecialFrames, self.name)
	f:SetScript("OnShow", function()
		if ns.ready then PlaySound(SOUNDKIT.IG_BACKPACK_OPEN) end
		if InCombatLockdown() then ns:ApplyCombatFade(true) end
		-- (1.7.0-beta14, Shweep) the game's Show on Backpack picks, pinned before the window draws, so they're in the
		-- footer on the first frame
		if self.kind == "main" and ns.Currency and ns.Currency.SyncBlizzardPicks then ns:Guard("Currency picks", ns.Currency.SyncBlizzardPicks, ns.Currency) end
		-- (2.7.4-beta1) a rescue's 1 px (View:EnsureListPlaced) lasts until the window closes: each opening starts in place
		local header = self.headerNudge
		self.placeNudge, self.headerNudge = nil, nil
		if header and self.PlaceHeader then ns:SafelyIf(self:CombatLocked(), "headerback" .. self.name, function() self:PlaceHeader() end) end
		-- The main window brings its companions (bag windows)
		-- back with it; the others just refresh themselves.
		if self.kind == "main" then ns:RefreshViews(true) else self:Refresh(true) end
		-- (1.5.1-beta2) and its list canvas laid out again once the client has drawn a frame: after a reload the window
		-- is built while closed, and the client could keep a stale picture of the canvas and draw nothing (Shweep: a
		-- blank window, in both styles, until List and Icons were swapped). See View:RefreshCanvas.
		ns:NextFrame("canvas:show:" .. self.name, function() self:RefreshCanvas("show") end)
		-- (1.5.5) and its header laid out again for its real width: in a fresh session the window is built closed, and on
		-- this client its size event may not fire when it opens, so the header kept a width it read as 0 (Shweep: it
		-- didn't fill the window until resized)
		if self.LayoutTools then ns:NextFrame("tools:show:" .. self.name, function() self:LayoutTools() end) end
		-- (1.6.0) and its Background Opacity (a window built or re-dressed since it was last applied)
		if ns.ApplyBgOpacity then ns:NextFrame("bgOpacity:show", function() ns:ApplyBgOpacity(); ns:ApplyCombatFade(InCombatLockdown()) end) end
		-- (The full layout above fills every button, and with it each one's cooldown, so a cooldown that started while the
		-- window was closed shows on opening: 1.6.2-beta1's extra refresh here was redundant and was removed in beta4.)
		-- (1.6.2-beta4) and its list area placed, once the window has drawn (View:EnsureListPlaced)
		if self.ScheduleListPlaced then self:ScheduleListPlaced("opened") end
	end)
	f:SetScript("OnHide", function()
		-- A drag cut short never leaves it waiting, nor its outline on screen. (1.7.3-beta2: this was a HookScript on
		-- the grip's side, added before this SetScript, which replaced it, so it never ran.)
		self.sizing = false; self.refreshWanted = nil; self:CancelOutlineResize()
		if ns.ready then PlaySound(SOUNDKIT.IG_BACKPACK_CLOSE) end
		if self.isBank and ns.Bank then ns.Bank:OnWindowHidden() end
		-- (2.4.0-beta1) the next time the bags open, split-off stacks are merged again
		if (self.isMain or self.isBank) and ns.ClearSplitApart then ns:ClearSplitApart() end
		-- (1.9.0-beta2, Shweep) closing BagSmith leaves Global Inventory: the bags come back as they were
		if self.isMain and ns.ui.global then self:SetGlobal(false) end
		if self.isMain then ns:OnMainHidden() end
		-- (2.0.0-beta40, Shweep: "will they auto collapse on bag close if travel mode is left on and that setting to hide
		-- them in travel mode is true?") tabs shown with the handle in Travel Mode fold again when the bags close: the next
		-- open's redraw (View:Refresh, through ns:RefreshViews) puts them back to the handle
		if self.isMain then ns.ui.tabsTravelShown = nil end
	end)

	Skins:Register(f, function() self:ApplySkin() end)
	self:ApplySize()
end

------------------------------------------------------------------------
-- Skin, size, position
------------------------------------------------------------------------
-- Places the toolbar items left to right. If the full form does not fit the window, it narrows in steps (1.4.1):
-- first the group labels ("Sections", "View") are hidden; then "Merge Stacks" becomes "Merge"; (1.6.0-beta5) then
-- Sections becomes one button with a menu (the widest piece goes first); last, for the narrowest windows, Sort drops
-- "Sort:", and Merge Stacks and List / Icons become icons. (beta5, Shweep) The last control (List / Icons) sits at the
-- row's right end, so the toolbar and the search row above it both end at the window's edge, at every width.
-- (2.0.0-beta19, Shweep: "option B") The three icon buttons (collapse arrows, Merge Stacks, List / Icons) go there
-- together, the room left over between Sort and them.
View.GRP_CHOICES = { { "none", L["Combined"] }, { "type", L["By Section"] }, { "bag", L["By Bag"] } }   -- (2.0.0-beta18) Combined, was All
View.TOOL_LEVELS = 4
local function toolShown(it, level)
	if it.isLabel and level >= 1 then return false end
	if it.onlyAt and level < it.onlyAt then return false end
	if it.hideAt and level >= it.hideAt then return false end
	return true
end
local function toolWidth(it, level)
	if it.live and it.frame.GetWidth then return it.frame:GetWidth() end
	if level >= 4 and it.w4 then return it.w4 end
	return (level >= 2 and it.compactWidth) or it.width
end
function View:ToolsTotal(level)
	local w = 0
	for _, it in ipairs(self.toolItems or {}) do
		if toolShown(it, level) then w = w + toolWidth(it, level) + it.gap + (it.offset or 0) end
	end
	return w
end
-- (2.5.0-beta20, Shweep's screenshot on a handheld: "CombineBy SectionBy Bag") The Sections switch's buttons as wide as
-- their words need, never narrower than they were drawn: the words are the game's small text in the chosen Font at
-- Text Size, larger on some clients than the fixed widths (60, 64, 54) were made for. Measured on every toolbar layout
-- (a font, Text Size or look change lays it out again). Classic lays the same buttons out its own way, from these
-- widths (Classic.LayoutSegments). Returns "classic" when Classic laid the toolbar out itself.
View.SEG_PAD = 4   -- the least room each side of a segment's words
function View:FitSegments()
	local changed = false
	for _, box in ipairs(self.segBoxes or {}) do
		for _, b in ipairs(box.btns or {}) do
			local tw = (b.label and b.label.GetStringWidth and b.label:GetStringWidth()) or 0
			local need = math.max(b.baseW or 0, math.ceil(tw) + View.SEG_PAD * 2)
			if b.fitW ~= need then b.fitW = need; changed = true end
			if not self.classicApplied and math.abs((b:GetWidth() or 0) - need) > 0.5 then changed = true end
		end
	end
	if not changed then return false end
	if self.classicApplied and ns.Classic and ns.Classic.LayoutSegments then
		ns.Classic.LayoutSegments(self, true)   -- (it lays the toolbar out again)
		return "classic"
	end
	for _, box in ipairs(self.segBoxes or {}) do
		local sx = 1
		for _, b in ipairs(box.btns or {}) do
			local w = b.fitW
			b.modernW = w
			b:SetWidth(w); b:ClearAllPoints(); b:SetPoint("LEFT", box, "LEFT", sx, 0)
			if b.divider then
				b.divider:ClearAllPoints()
				b.divider:SetPoint("TOP", box, "TOPLEFT", sx + w, -1); b.divider:SetPoint("BOTTOM", box, "BOTTOMLEFT", sx + w, 1)
			end
			sx = sx + w
		end
		box:SetSize(sx + 1, 20)
		for _, item in ipairs(self.toolItems or {}) do if item.frame == box then item.width = sx + 1 end end
	end
	return true
end
function View:LayoutTools()
	if not self.toolItems then return end
	if self:FitSegments() == "classic" then return end   -- (2.5.0-beta20)
	-- (1.9.0-beta19) the group labels in the chosen Font: measured again (a font change lays the header out anew)
	for _, it in ipairs(self.toolItems) do if it.isLabel and it.frame.GetStringWidth then it.width = it.frame:GetStringWidth() end end
	local avail = self.tools:GetWidth()
	local level = 0
	-- (1.5.5) A width that reads 0 (or nearly) isn't known yet (a window built while closed): it isn't "too narrow",
	-- so the full header is laid out, and the window's next open lays it out again for its real width.
	if avail and avail > 50 then
		while level < View.TOOL_LEVELS and self:ToolsTotal(level) > avail do level = level + 1 end
	end
	self.toolsLevel = level
	self.toolsCompact = level >= 1
	local x, last, lastX, lastW = 0, nil, 0, 0
	local prev, lastLabel = nil, nil   -- (1.6.0) a shown group label right before the last control ("View")
	for _, it in ipairs(self.toolItems) do
		local f = it.frame
		if not toolShown(it, level) then
			f:Hide()
		else
			-- (1.5.5) Collapse All Sections shows only when there are sections (as SyncTools decides): laying the toolbar
			-- out again on every open mustn't bring it back with nothing to collapse
			if f == self.btnLanes and #(self.laneIds or {}) == 0 then f:Hide() else f:Show() end
			local w = toolWidth(it, level)
			if it.compactText then
				f.label:SetText((level >= 2 and it.compactWidth) and it.compactText or it.fullText); f:SetWidth(w)
			elseif it.w4 then
				f:SetWidth(w)
			end
			x = x + (it.offset or 0)
			f:ClearAllPoints(); f:SetPoint("LEFT", self.tools, "LEFT", x, 0)
			it.x = x
			lastLabel = (prev and prev.isLabel) and prev or nil
			last, lastX, lastW = it, x, w
			x = x + w + it.gap
			prev = it
		end
	end
	self.toolsWidth = x
	-- (1.6.0-beta5) the last control moves to the row's right end (never back over the one before it). (1.6.0, Shweep's
	-- screenshot) its group label moves with it, keeping its gap: "View" stayed behind after Merge Stacks.
	-- (2.0.0-beta19, Shweep: "option B") the icon buttons marked right move there together, keeping their gaps; a hidden
	-- one (the collapse arrows with no sections) keeps its place, so the others don't shift. A toolbar with none marked
	-- moves its last control, as before.
	if last and avail and avail > 50 and avail - lastW > lastX then
		local shift = avail - lastW - lastX
		local moved = false
		for _, it in ipairs(self.toolItems) do
			if it.right and toolShown(it, level) then
				it.frame:ClearAllPoints(); it.frame:SetPoint("LEFT", self.tools, "LEFT", it.x + shift, 0)
				moved = true
			end
		end
		lastX = lastX + shift
		if not moved then
			last.frame:ClearAllPoints(); last.frame:SetPoint("LEFT", self.tools, "LEFT", lastX, 0)
			if lastLabel then
				lastLabel.frame:ClearAllPoints(); lastLabel.frame:SetPoint("LEFT", self.tools, "LEFT", lastX - lastLabel.gap - toolWidth(lastLabel, level), 0)
			end
		end
	end
	if self.btnSort then self:SyncSortLabel() end
	if self.btnGrpMenu then self:SyncGrpMenu() end
	-- The search row ends where the toolbar ends: Filter's right edge lines up with the last button (List / Icons), which
	-- now sits at the row's end, so both rows reach the window's edge. Before the first layout pass (width unknown) it's
	-- where the toolbar's controls end. If the toolbar ever runs past the window's edge, Filter stays at the edge.
	local toolsEnd = last and (lastX + lastW) or 0
	local cap = (avail and avail > 50) and avail or math.huge   -- before the first layout pass, width can read 0
	if toolsEnd > cap then toolsEnd = cap end
	self.toolsEnd = toolsEnd
	self:PlaceSearch()
	if self.LayoutTitleRow then self:LayoutTitleRow() end
end

-- (1.6.0) The toolbar's narrowest step: the Sort button without "Sort:", the Sections button naming the choice.
-- (2.5.0-beta3, Shweep: "Rarity everywhere") the toolbar says Rarity, as Settings' Open Sorted By does
local SORT_NAME = { quality = L["Rarity"], name = L["Name"], ilvl = L["iLvl"], newest = L["Newest"], oldest = L["Oldest"], off = L["Off"] }
function View:SyncSortLabel()
	local cs = ns:ActiveColSort(self.st, self)   -- (1.12.0-beta7, B6-A1: not a column that has left the row; 1.12.1-beta1: nor one this window doesn't have)
	local name = cs and (ns.COL_LABEL[cs.key] or L["Item"]) or (SORT_NAME[self:Pref("sort")] or self:Pref("sort"))
	self.btnSort.label:SetText(((self.toolsLevel or 0) >= 4) and name or L["Sort: %s"]:format(name))
end
function View:SyncGrpMenu()
	local cur = self:Pref("grp")
	for _, it in ipairs(View.GRP_CHOICES) do if it[1] == cur then self.btnGrpMenu.label:SetText(it[2]) end end
	if self.btnMergeIcon then
		local merged = self:Pref("mergeStacks") and true or false
		-- (2.0.0-beta19, Shweep: "two boxes beside each other and two overlaping would make more sense"; "overlap a little
		-- more like the original icon") two icons, as List / Icons has: off, two boxes side by side; on, the two overlapping
		-- (the icon it always had, its plus taken out)
		-- (2.0.0-beta21, Shweep: "seems odd that merge is the only one that changes color of those 3"; "build") never lit: its
		-- picture says on or off, as the collapse arrows' and List / Icons' do beside it (gold in Modern, and in Classic
		-- pushed in with a white icon, until beta21)
		self.btnMergeIcon:SetActive(false)
		local M = "Interface\\AddOns\\BagSmith\\Media\\"
		ns.SetIcon(self.btnMergeIcon.tex, M .. (merged and "ui-merge.tga" or "ui-merge-off.tga"), M .. "ui-merge.tga")
	end
	local list = self:Pref("view") == "list"
	for _, b in ipairs({ self.btnViewIcon or false, self.btnViewTravel or false }) do   -- (2.0.0-beta18) and Travel Mode's
		if b then
			b.tex:SetTexture("Interface\\AddOns\\BagSmith\\Media\\" .. (list and "ui-list.tga" or "ui-grid.tga"))
			b.tip = list and L["List View"] or L["Icons View"]
		end
	end
end
-- (2.0.0-beta18) the List / Icons button's click, on the toolbar and in Travel Mode
function View:ToggleListIcons()
	self:SetPref("view", self:Pref("view") == "list" and "icons" or "list"); self:SyncTools(); ns:RefreshViews(true)
end

-- (1.6.0-beta6) The header tooltip's line about columns a narrow window has set aside, or nil when none are.
function View:AsideText()
	local plan = self.columnPlan
	local d = plan and plan.dropped
	if not (d and #d > 0) then return nil end
	local names = {}
	for _, key in ipairs(d) do names[#names + 1] = ns.COL_LABEL[key] or key end
	return L["Set aside to fit: %s. Widen the window, or choose in Settings > %s."]:format(table.concat(names, ", "), self.isBank and L["Bank Columns"] or L["Bag Columns"])
end

-- The search box: its own row under the title (ending with the toolbar), or
-- in Travel Mode, in the title row between the character picker and the icons.
-- shift: how far left of the title's left edge the rows below it start (0 in Modern; Classic moves the title
-- beside the portrait and passes the difference back). Re-places what hangs from the title.
function View:PlaceBelow(shift)
	shift = shift or 0
	if self.belowShift == shift then return end
	self.belowShift = shift
	if self.PlaceSearch then self:PlaceSearch() end
	if self.header then self:PlaceHeader() end
	if self.scroll then self:PlaceScroll() end
end
function View:PlaceSearch()
	if not (self.search and self.btnFilter and self.title) then return end
	self.search:ClearAllPoints()
	local fold = self.btnSearchFold
	if fold and not (self:TravelOn() and self.searchFolded) then fold:Hide(); self.searchOpen = nil end
	if self:TravelOn() and self.searchFolded and fold then
		-- (1.9.0-beta4) folded: the icon where the search box would start; open, the box is its own row under the title
		fold:ClearAllPoints()
		if self.subText:IsShown() then fold:SetPoint("LEFT", self.subText, "RIGHT", 8, 0)
		else fold:SetPoint("LEFT", self.subText, "LEFT", 0, 0) end
		fold:Show(); if fold.SetActive then fold:SetActive(self.searchOpen and true or false) end
		if self.searchOpen then
			self.search:SetPoint("TOPLEFT", self.title, "BOTTOMLEFT", 4 + (self.belowShift or 0), -2)
			self.search:SetPoint("TOPRIGHT", self.title, "BOTTOMRIGHT", 0, -2)
			self.search:SetHeight(22)
			self.search:Show()
		else
			self.search:Hide()
		end
	elseif self:TravelOn() then
		self.search:Show()
		-- The character picker is hidden in Travel Mode: search starts after the title. (1.5.5) It ends at Travel Mode's
		-- Collapse All Sections button when that shows, else at the broom.
		local T = self.btnLanesTravel
		-- (1.6.0-beta11) after the note while it shows, else where it would start (12 past the title either way)
		if self.subText:IsShown() then self.search:SetPoint("LEFT", self.subText, "RIGHT", 12, 0)
		else self.search:SetPoint("LEFT", self.subText, "LEFT", 4, 0) end
		-- (2.0.0-beta18) else at Travel Mode's List / Icons button
		if T and T:IsShown() then self.search:SetPoint("RIGHT", T, "LEFT", -6, 0)
		elseif self.btnViewTravel and self.btnViewTravel:IsShown() then self.search:SetPoint("RIGHT", self.btnViewTravel, "LEFT", -6, 0)
		else self.search:SetPoint("RIGHT", self:CleanEdge(), "LEFT", -8, 0) end   -- (2.1.0-beta1: or what the hidden broom sat against)
		self.search:SetHeight(22)
	else
		self.search:Show()
		local shift = self.belowShift or 0
		-- (1.5.2) The bank's title row is empty in Classic and collapsed, so its search row sits level with the portrait:
		-- there it starts at the title's left edge, clear of the portrait. Its right end stays with the Filter button.
		local left = (self.isBank and shift ~= 0) and 0 or shift
		self.search:SetPoint("TOPLEFT", self.title, "BOTTOMLEFT", 4 + left, -2)
		-- (1.12.4; 2.0.0-beta29) the bank's broom between the search box and Filter takes its room from the search box:
		-- its width and the gap each side of it, less the gap the search box and Filter had, so Filter still ends where
		-- the toolbar does (1.12.4 took its width and both gaps, leaving Filter 6 px short)
		-- (2.1.0-beta1) Hide the Clean Up Button: no broom, and Filter back beside the search box (View:SyncCleanButtons)
		local broom = (self.btnCleanBank and not View.CleanHidden()) and (self.btnCleanBank:GetWidth() + 2 * View.CLEAN_BANK_GAP - 6) or 0
		self.search:SetPoint("TOPRIGHT", self.title, "BOTTOMLEFT", (self.toolsEnd or 400) - self.btnFilter:GetWidth() - 6 - broom + shift - self:NoteRoom(), -2)
		self.search:SetHeight(TOOL_H)
	end
	self:PlaceNote()   -- (2.3.0-beta1)
	-- (1.5.2) The toolbar row starts at the inner margin whatever the search box does (it used to hang from the search
	-- box's left edge, so moving the bank's search box moved every row below it).
	if self.tools then
		self.tools:ClearAllPoints()
		self.tools:SetPoint("TOPLEFT", self.title, "BOTTOMLEFT", self.belowShift or 0, -(2 + TOOL_H + 4))
		self.tools:SetPoint("TOPRIGHT", self.title, "BOTTOMRIGHT", 0, -(2 + TOOL_H + 4))
	end
end

-- (2.3.0-beta1) The room the search box keeps for the note and its x: the longest note this window can show as it
-- stands (what it says about whose bags these are, then a count as long as its total), so the box doesn't change length
-- while a search narrows the list further. None in Travel Mode. (2.3.0-beta2) None at rest either, below.
function View:NoteRoom()
	-- (2.3.0-beta2, Shweep: "kinda wish search was full width until that space was needed to count filter results and
	-- clear them") none until a search or a filter narrows the list, or the window has a standing note ("saved view",
	-- "read only"): the box is full width at rest, shortens once when narrowing starts, and is full width again cleared
	local standing = (self.noteState or "") ~= ""
	if not self.countMeasure or self:TravelOn() or not (standing or self:Narrowing()) then
		self.noteRoom = 0
		-- (a frame is never narrower than 0.1: the slot starts that much inside the box, so what follows the box sits
		-- exactly where it did before the room was held)
		if self.noteSlot then self.noteSlot:SetWidth(0.1); self:PlaceNoteSlot(-0.1) end
		return 0
	end
	local digits = string.rep("9", math.max(2, #tostring(self.noteTotal or 0)))
	local state = self.noteState or ""
	self.countMeasure:SetText((state ~= "" and (state .. ", ") or "") .. L["%s of %s shown"]:format(digits, digits))
	local m = self.countMeasure
	local w = (m.GetUnboundedStringWidth and m:GetUnboundedStringWidth()) or m:GetStringWidth() or 0
	local room = math.ceil(8 + w + 6 + 18 + 2)
	self.noteRoom = room
	if self.noteSlot then self.noteSlot:SetWidth(math.max(room, 0.1)); self:PlaceNoteSlot(0) end
	return room
end
function View:PlaceNoteSlot(x)
	if self.noteSlotX == x then return end
	self.noteSlotX = x
	self.noteSlot:ClearAllPoints(); self.noteSlot:SetPoint("LEFT", self.search, "RIGHT", x, 0)
end
function View:Narrowing()
	return (ns.FilterCount(self.st.filters) > 0 or (self.search and (self.search:GetText() or "") ~= "")) and true or false
end

-- (2.3.0-beta3, Shweep on beta2: "Searching feels terrible w/ fit to items. I think we need to maintain size while
-- searching as if everything is there. so the window should not change size at all") In Fit to Items the bags window
-- keeps the size it had with everything showing while a search or a filter narrows the list: its width and its height,
-- from the first letter until the search and filters are cleared (the x, Escape, the last letter deleted), and across a
-- tab switch that keeps the search. Then it fits its items again. What it holds is the fit everything needed
-- (View:NoteFullFit), not a size read from the frame, so a setting changed meanwhile (Max Width or Max Height, Auto
-- Width or Auto Height, Icons Across, Scale, the window moved) still applies at once. With Auto Width, the scrollbar's
-- lane stays in the width while the bar showed for everything: the bar hiding for fewer items doesn't narrow it. The
-- bank, Scalable and Global Inventory at its own size are as they were.
-- A tab of your own is its filters: as saved with it, they are what the tab shows, not a narrowing of it, or the window
-- would keep the size of whichever tab came before. A search typed there, or a filter changed, narrows it.
-- (2.3.0-beta3, Shweep, during the build: "Fit to items is for the first tab only when bags load and all tab changes keep
-- to that same size even if that means some scrolling.. otherwise the window jumps all around and/or tabs disappear on
-- selecting a new one if nothing ore listtle is inside it"; "this applies then to height too, when tabs are on the
-- side"; "list view still widens it tho") Fit to Items measures the FIRST tab, with nothing narrowing it: on opening,
-- and on that tab as items come and go. Every other tab, and a search or a filter on any tab, keeps that width and
-- height: a crowded tab scrolls, an empty one leaves the window as it was. A tab in List view where the first is in Icons
-- view (or the other way, sheetViews) lays out in the first tab's width: its columns squeeze or step aside as at any
-- narrow width, the window doesn't widen. Opened on another tab with no first tab measured yet: that tab's fit once,
-- held until the first tab is shown. What is held is the first tab's height and view, the width worked out from the
-- settings as ever, so a size setting changed on any tab (Max Width, Icons Across, Max Height...) applies at once.
-- The first tab: the first in the tab strip's order the strip shows (Global Inventory's own order there); with no tabs
-- (No Tabs) the one view there is.
function View:FirstTab()
	local db = ns.db
	local G = self.isMain and ns.ui.global and ns.Inventory and ns.Inventory:Settings()
	local hidden = {}
	for _, t in ipairs(G and G.hiddenTabs or (self.isBank and db.bankHiddenTabs or db.hiddenTabs) or {}) do hidden[t] = true end
	if not (ns.GearSets and ns.GearSets:Available()) then hidden.GearSets = true end
	if self.isBank or (self.isMain and (ns.ui.global or ns.ui.owner)) then hidden.Recent = true end   -- (issue #35) your bags, this session
	for _, id in ipairs(G and G.tabOrder or (self.isBank and db.bankTabOrder or db.tabOrder) or {}) do
		if not hidden[id] then return id end
	end
	return nil
end
function View:OnFirstTab()
	if View.TabsHidden and View.TabsHidden() then return true end
	local first = self:FirstTab()
	return first == nil or self.st.sheet == first
end
local function plain(v)   -- a table as text, its keys in order: two filters compared by what they hold
	if type(v) ~= "table" then return tostring(v) end
	local keys, out = {}, {}
	for k in pairs(v) do keys[#keys + 1] = k end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	for i, k in ipairs(keys) do out[i] = tostring(k) .. "=" .. plain(v[k]) end
	return "{" .. table.concat(out, ",") .. "}"
end
-- what filters let through, their text aside (a clean copy folded, so the older fields and their rules read alike)
local function meaning(f)
	local c = ns.FoldFilters(ns.CleanFilters(f))
	c.text = nil
	return plain(c)
end
function View:NarrowsTab()
	if not self:Narrowing() then return false end
	local sheet = self.st.sheet
	if ns.TAB_LABEL[sheet] then return true end
	local own
	for _, s in ipairs((self.isBank and ns.db.bankSheets or ns.db.sheets) or {}) do if s.n == sheet then own = s end end
	if not own then return true end
	local saved = ns.CleanFilters(own.f)
	if ((self.search and self.search:GetText()) or "") ~= saved.text then return true end
	return meaning(self.st.filters) ~= meaning(saved)
end
-- Whether the bags window holds its size now: Fit to Items (not Global Inventory at its own size), the list narrowed.
function View:HoldsSize()
	if not (self.isMain and ns.db and ns.db.sizeMode == "auto") or self:GlobalSize() then return false end
	return (not self:OnFirstTab()) or self:NarrowsTab()   -- (2.3.0-beta3) another tab, or a narrowing on the first
end
-- The fit everything needed, noted at the end of each redraw that narrowed nothing (View:Refresh): the window's height
-- (self.autoHeight) and whether the scrollbar's lane was in its width, for this profile and this list (the bags', or
-- Global Inventory's at the bags' size). With none noted for them yet (the window first opened mid-search, another
-- profile), the first redraw's: the size the window has.
local function fitKey() return (ns.ui and ns.ui.global) and "global" or "bags" end
function View:NoteFullFit()
	if not self.isMain then return end
	self.fullFits = self.fullFits or {}
	local key = fitKey()
	local fit = self.fullFits[key]
	local measuring = self:OnFirstTab() and not self:NarrowsTab()
	if fit and fit.db == ns.db and not measuring then return end
	fit = fit or {}
	fit.h, fit.lane, fit.db = self.autoHeight, not self.barHidden, ns.db
	fit.chrome = self:FrameChrome()   -- (2.3.1) the window's own chrome it was taken under (View:FitHeight)
	-- (2.3.0-beta3) and its view, so Auto Width gives another tab in another view the first tab's width; a fit taken off
	-- the first tab (opened elsewhere) stands only until the first tab is measured
	fit.view = self:Pref("view")
	fit.provisional = not measuring
	self.fullFits[key] = fit
end
-- The fit the window holds now (View:NoteFullFit), or nil when it holds none.
function View:HeldFit()
	if not self:HoldsSize() then return nil end
	local fit = self.fullFits and self.fullFits[fitKey()]
	return (fit and fit.db == ns.db and fit.h) and fit or nil
end
-- The height Fit to Items gives the bags window (before the side tabs' least, View:ApplySize): what its items need, or
-- what everything needed while it holds its size, up to its cap.
-- (2.3.1, a player via Shweep, on Discord: "the 'compact' travel mode actually expands so no scroll is needed and the full
-- non-travel mode doesn't expand beyond the size the travel-mode had, so icons are cut off and scrolls. I have the max
-- size much larger than is needed") A held fit kept the window's height, chrome and all: taken in Travel Mode and held
-- on another tab, Travel Mode turned off put the toolbar row back inside that same height, and the list lost a row's
-- room and scrolled (and the other way, an empty strip). It holds the list's room now: the fit's height less the chrome
-- it was taken under, plus the chrome the window has now (Travel Mode, the bag bar's strip, a folded search row). The
-- window's own chrome only (View:FrameChrome): a tab in List view still fits its column headers inside the held size,
-- as 2.3.0-beta3 has it (each tab its own view, the window the same size).
function View:FitHeight()
	local fit, cap = self:HeldFit(), self:FitHeightCap()
	local h = fit and fit.h
	local now = self:FrameChrome()
	if h and fit.chrome and now then h = h - fit.chrome + now end
	return math.min(cap, h or self.autoHeight or cap)
end
-- The chrome the list's room was last measured under (View.lastChrome, from View:Refresh), less List view's row of
-- column headers: what the window around the list takes, the same for every tab.
function View:FrameChrome()
	local c = self.lastChrome
	if not c then return nil end
	if self.big and self.header and self.kind ~= "bag" and self:Pref("view") == "list" then c = c - (self.header:GetHeight() or 0) - 2 end
	return c
end
function View:PlaceNote()
	if not (self.countNote and self.search) then return end
	local here = not self:TravelOn() and self.search:IsShown()
	local text = here and (self.noteText or "") or ""
	self.countNote:SetText(text)
	self.countNote:ClearAllPoints(); self.countNote:SetPoint("LEFT", self.search, "RIGHT", 8, 0)
	self.countNote:SetShown(text ~= "")
	local x = here and self:Narrowing()
	self.btnShowAll:ClearAllPoints()
	if text ~= "" then self.btnShowAll:SetPoint("LEFT", self.countNote, "RIGHT", 4, 0)
	else self.btnShowAll:SetPoint("LEFT", self.search, "RIGHT", 6, 0) end
	self.btnShowAll:SetShown(x and true or false)
end
-- The x: the search emptied and every filter cleared (the Filters window's Clear All)
function View:ShowAll()
	self.st.filters = ns.EmptyFilters()
	if self.search then self.search:SetText("") end
	if ns.Popups and ns.Popups.SyncFilters then ns.Popups:SyncFilters() end
	ns:RefreshViews(true)
end

------------------------------------------------------------------------
-- Travel Mode (bags window only): the Filter button and the toolbar row
-- are hidden, search moves into the title row, the title says so, and the
-- items fill the space. The sheet tabs and footer stay. Turned off,
-- everything is back exactly. Auto Travel Mode can switch it off while the
-- bank, the auction house or a vendor is open, and back on after.
------------------------------------------------------------------------
function View:TravelOn()
	return self.isMain and ns.db and ns.db.travelMode and not ns:TravelHeld() and true or false
end
-- (2.0.0-beta39) Travel Mode has the tabs put away now (Hide Tabs in Travel Mode; the tabs not off): what the signpost's
-- tooltip adds, and what its right-click opens Settings at
-- (2.0.0-beta40, Shweep: "possibly should say hide/collapse if applicable") the words follow what happens: with the
-- handle (Collapsible Tabs, the tabs outside the window) they are collapsed to it, or shown with it until the bags close;
-- without it, hidden
View.TRAVEL_TABS_TIP = L["Your tabs are hidden while Travel Mode is on. Right-click for the setting."]
View.TRAVEL_TABS_FOLDED_TIP = L["Your tabs are collapsed while Travel Mode is on. Click the handle to show them, or right-click for the setting."]
View.TRAVEL_TABS_SHOWN_TIP = L["Your tabs collapse again when you close your bags. Right-click for the setting."]
function View:TabsTravelHidden()
	local db = ns.db
	return db and db.tabsTravelHide and not db.tabsHidden and self:TravelOn() and true or false
end
-- the signpost tooltip's line while the tabs are put away (View:TabsAway's handle, read as UpdateTabs reads it)
function View:TabsTravelTip()
	if not self:TabsTravelHidden() then return nil end
	local side = View.TabSide()
	local inside = View.TabsInside(side)
	local below = (not side) and View.TabsBelow(self.classicApplied) or false
	local _, handle = self:TabsAway(side, below, inside)
	if not handle then return View.TRAVEL_TABS_TIP end
	return ns.ui.tabsTravelShown and View.TRAVEL_TABS_SHOWN_TIP or View.TRAVEL_TABS_FOLDED_TIP
end
function View:ApplyTravel()
	if not (self.isMain and self.tools and self.header) then return end
	-- Moving the items area moves item buttons: in combat only where the game allows it (2.3.0-beta5: View:CombatLocked).
	ns:SafelyIf(self:CombatLocked(), "travel" .. self.name, function()
		local on = self:TravelOn()
		-- Travel Mode always shows your own bags (there's no picker to leave
		-- another character's), and closes the picker's list and the Filter
		-- panel so a stale list can't switch characters behind it.
		-- (2.6.0-beta7, the self-audit, finding 3) and the bank window's own choice while unlinked: its picker, X and link
		-- button are hidden in Travel Mode too, so it was left on another character until it closed
		if on and ns.ui.bankOwner then
			ns.ui.bankOwner = nil
			if not ns.ui.owner then ns:RefreshViews(true) end
		end
		if on and ns.ui.owner then self:SetOwner(nil) end
		if on and ns.Popups then ns.Popups:HideAll() end
		self.tools:SetShown(not on)
		self.btnFilter:SetShown(not on)
		-- (1.9.0-beta3, Shweep) no picker in Global Inventory: it already shows every character
		if self.charBtn then self.charBtn:SetShown(not on and not ns.ui.global) end
		if self.charReset then self.charReset:SetShown(not on and not ns.ui.global and ns.ui.owner ~= nil) end
		-- (1.9.0-beta2) The globe steps aside in Travel Mode, the divider closing the gap: Travel Mode's search keeps its
		-- room in the title row at 440 px. (Global Inventory turns Travel Mode off anyway; the folding search icon to come
		-- brings it back.)
		-- (1.9.0-beta4) the globe shows in Travel Mode again: the search folds into an icon when the row is too narrow
		if self.btnGlobal then
			self.btnGlobal:Show()
			self.titleDivider:ClearAllPoints()
			self.titleDivider:SetPoint("RIGHT", self.btnGlobal, "LEFT", -4, 0)
			self:SyncBlizzardButton()   -- (2.6.1-beta1) the divider left of Blizzard's Bags while that button shows
		end
		if ns.Classic and ns.Classic.SyncDropdown then ns.Classic.SyncDropdown(self) end
		-- (2.6.0-beta1) with another character picked too: their bags, to look at (Frames/BagBar.lua, BB:FillAlt)
		-- (2.6.0-beta2) and on the Bank tab: the bank's bags, as last saved
		if self.btnBagBar then self.btnBagBar:SetShown(not View.BagBarBtnHidden()) end   -- stays in Travel Mode
		if self.btnLanesTravel then self.btnLanesTravel:SetShown(on and #(self.laneIds or {}) > 0) end   -- (1.5.5)
		if self.btnViewTravel then self.btnViewTravel:SetShown(on) end   -- (2.0.0-beta18)
		self:PlaceSearch()
		local above = on and self.title or self.tools
		self:PlaceHeader(on)
		local band = self.title.band
		if band then
			band:ClearAllPoints()
			band:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 4, -4)
			band:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", -4, -4)
			band:SetPoint("BOTTOM", above, "BOTTOM", 0, -6)
		end
		if self.btnTravel then self.btnTravel:SetActive(on) end
		local changed = self.travelShown ~= on
		self.travelShown = on
		-- (2.0.0-beta28) Hide Tabs in Travel Mode: a new spell of Travel Mode (or its end) folds or hides them afresh. (Every
		-- way Travel Mode changes redraws the windows right after this, the tabs with them: ns:ApplyTravel's callers.)
		if changed then ns.ui.tabsTravelShown = nil end
		self:UpdateTitle()
		-- (1.9.0-beta16) the header the list hangs from moved: checked as on opening
		if changed and self.frame:IsShown() and self.ScheduleListPlaced then self:ScheduleListPlaced("Travel Mode") end
	end)
end

-- The drag band across the top of the bags and bank windows ends exactly
-- where the search row begins, in either skin, so it never sits over the
-- search box or Filter (Classic's bank collapses its title row, which put
-- the search row under a fixed-height band). Small windows keep a fixed band.
function View:FitDragBand()
	local drag = self.dragArea
	if not drag then return end
	local h = PAD + TITLE_H + 6
	if self.big and self.title then
		local p = { self.title:GetPoint(1) }
		local point, rel, y = p[1], p[2], p[5]
		if type(p[2]) == "number" then rel, y = self.frame, p[3] end   -- ("TOPLEFT", x, y): relative to the parent
		if point == "TOPLEFT" and (rel == self.frame or rel == nil) and type(y) == "number" then
			h = -y + (self.title:GetHeight() or TITLE_H) + 2
		end
	end
	drag:SetHeight(h)
end

function View:ApplySkin()
	local s = Skins:Current()
	Skins:ApplyBackdrop(self.frame)
	if self.bagIconShown then self.mark:SetVertexColor(1, 1, 1) else self.mark:SetVertexColor(unpack(s.heading)) end   -- (2.0.0-beta12) a bag's own icon keeps its colors
	if self.titleDivider then self.titleDivider:SetColorTexture(unpack(s.line)) end
	self.titleText:SetTextColor(unpack(s.heading))
	self.subText:SetTextColor(unpack(s.muted))
	self.header.line:SetColorTexture(unpack(s.line))
	self.footer.line:SetColorTexture(unpack(s.line))
	self.moneyText:SetTextColor(unpack(s.text))
	self.statusText:SetTextColor(Skins:Accent())
	for _, b in pairs(self.headerLabels) do b.text:SetTextColor(unpack(s.muted)) end
	if self.charBtn then self.charBtn:SetActive(ns.ui.owner ~= nil) end
	-- Classic code never touches a Modern window unless Classic has been on
	-- for it this session (then it restores what it recorded).
	if ns.Classic then
		if self.big then
			local on = ns.db.skin == "classic"
			if on or self.classicEverApplied then ns.Classic:Apply(self, on) end
	self:FitDragBand()
	if self.isMain then self:ApplyTravel() end
		else
			ns.Classic:DressSmall(self, ns.db.skin == "classic")   -- does nothing in Modern unless dressed before
		end
	end
	-- (2.5.0-beta16) the controller's focus glow follows the look (Classic's on the frame's border, as the game's)
	if ns.Controller and ns.Controller.LookChanged then ns.Controller:LookChanged(self) end
end


-- Fit to Items grows upwards: the sheet tabs/footer must not move when a
-- filter changes the height. Keep the horizontal anchor and relative point;
-- moving only our anchor down needs an offset in the frame's own coordinates
-- (the same units as GetHeight), even when UIParent has a different scale.
local function bottomAnchor(point)
	return point:find("LEFT") and "BOTTOMLEFT" or point:find("RIGHT") and "BOTTOMRIGHT" or "BOTTOM"
end
local function bottomPosition(p, height)
	if p[1]:find("BOTTOM") then return p end
	local shift = p[1]:find("TOP") and height or height / 2
	return { bottomAnchor(p[1]), "UIParent", p[3], p[4], p[5] - shift }
end

-- (1.7.3) Resizing drags the shared outline (Frames/Outline.lua); the window takes its size on release.
function View:StartOutlineResize()
	local minW = self.minWidth or View.MinWidthFor(self.isBank)
	-- (1.7.3-beta6, Shweep) the bags window's size is in Settings: an open panel shows the outline's size as it's dragged
	local onSize = self.isMain and function(w, h) self:ShowSizeInSettings(w, h) end or nil
	if not ns.Outline:Start(self.frame, minW, 300, 1400, 1200, onSize) then self.sizing = false; return end
	self.outline = ns.Outline.frame
end

-- The window takes the outline's size, its top-left corner staying where it was (as the client's own sizing from
-- the bottom-right corner did). The caller saves the size and place, then lays out once.
function View:EndOutlineResize()
	local f = self.frame
	local w, h, L, T = ns.Outline:Finish(f)
	if not w then return end
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", L, T)
	f:SetSize(w, h)
end

function View:CancelOutlineResize()
	if not ns.Outline:Active(self.frame) then return end
	ns.Outline:Cancel(self.frame)
	self:ShowSizeInSettings()   -- back to the saved size
end

-- (1.7.3-beta6) The Settings panel's Width and Height (Max Width and Max Height in Fit to Items) for the bags window:
-- with a size, show it (the drag in progress; nothing is saved); without, show the saved values again.
function View:ShowSizeInSettings(w, h)
	local P = ns.SettingsPanel
	if not (self.isMain and P and P.frame and P.frame:IsShown()) then return end
	if not w then P:Refresh(); return end
	local auto = ns.db.sizeMode == "auto"
	if P.ShowStepValue then
		P:ShowStepValue(auto and "maxW" or "fixW", math.floor(w + 0.5))
		P:ShowStepValue(auto and "maxH" or "fixH", math.floor(h + 0.5))
	end
end

function View:ApplySize()
	-- Native dragging owns size and position until the gesture is saved.
	if self.sizing or self.dragMoving then return end
	local f, db = self.frame, ns.db
	local w0, h0 = f.GetWidth and f:GetWidth(), f.GetHeight and f:GetHeight()
	f:SetScale(db.scale)
	if self.isMain then
		local mw, mh = self:SizeLimits()
		self.autoDrop = nil   -- (2.3.1) Auto Height's lowering, below; none for a fixed size
		if db.sizeMode == "fixed" then f:SetSize(mw, mh) else
			-- Convert old saved top/center anchors before changing height. On
			-- first use of a profile, use its full height like a fresh login:
			-- neither the frame nor autoHeight belongs to that profile yet.
			local oldHeight = self.sizeProfile == db and f:GetHeight() or 0
			local p = bottomPosition(db.point, oldHeight and oldHeight > 0 and oldHeight or mh)
			if p ~= db.point then ns:Set("point", p, true) end
			-- (2.3.0-beta2) Auto Height: up to the screen's top above the window's bottom edge instead of Max Height; Auto
			-- Width: the list's width from the settings (View:AutoListWidth), its chrome, and the scrollbar's lane while the
			-- bar shows (the list never gives the lane back: the bar showing widens the window, it doesn't re-pack the list)
			local aw, ah = self:AutoSize()
			mh = self:FitHeightCap()
			-- (2.3.0-beta3) while a search or a filter narrows the list, the fit everything needed (View:HeldFit): its
			-- height, and the lane while the bar showed for everything (or shows now)
			local held = self:HeldFit()
			-- (the list's width already gives up the bar's lane on a crowded held tab, View:AutoListWidth: the window keeps
			-- the first tab's width either way)
			if aw then mw = self:AutoListWidth() + self:AutoChrome() + ((not self.barHidden) and self:BarLane() or 0) end
			local height = self:FitHeight()
			-- (2.2.0-beta2) never shorter than the side tabs' least (View:UpdateTabs: one tab, "more" and a pencil)
			if self.tabMinHeight and height < self.tabMinHeight then height = math.min(mh, self.tabMinHeight) end
			-- (2.3.0-beta3, Shweep: "this applies then to height too, when tabs are on the side") and tall enough for every
			-- tab on the side, within the cap: a short first tab doesn't fold the others away
			if self.tabAllHeight and height < self.tabAllHeight then height = math.min(mh, self.tabAllHeight) end
			f:SetSize(mw, height)
			-- (2.3.1) Auto Height taller than the room above its bottom edge: the rest goes below it, the window lowered by
			-- that much for now. The saved place (its bottom edge) stays as it is, so it comes back up when it shrinks.
			if ah then
				local _, up = self:AutoRoom()
				local drop = height - math.max(0, up)
				if drop > 0 then self.autoDrop = drop end
			end
		end
		f:ClearAllPoints()
		local p = db.point
		-- (2.5.0-beta20) asideX: nudged aside for Quick Setup's showing (QS:Beside), never saved
		f:SetPoint(p[1], UIParent, p[3], p[4] + (self.asideX or 0), p[5] - (self.autoDrop or 0))
		self.sizeProfile = db
	elseif self.isBank then
		f:SetSize(db.bankW, db.bankH)
		f:ClearAllPoints()
		local p = db.bankPoint
		f:SetPoint(p[1], UIParent, p[3], p[4], p[5])
	else
		-- Small windows: width from icons-per-row, height capped (then they
		-- scroll). They follow the main Scale, with Bag Window Scale on top.
		local w = PAD * 2 + 22 + db.bagCols * (db.iconSize + GAP) - GAP
		f:SetScale(db.scale * db.bagScale)
		local h = math.min(db.bagMaxH, self.autoHeight or 120)
		-- Classic: never shorter than Blizzard's frame art needs (see Classic.BagMinHeight).
		local minH = ns.Classic and ns.Classic.BagMinHeight and ns.Classic.BagMinHeight(self)
		if minH and h < minH then h = minH end
		f:SetSize(w, h)
		if not self.positioned then
			f:ClearAllPoints()
			local saved = self.kind == "bag" and db.bagPoints[tostring(self.opts.bags[1])]
			if saved then
				f:SetPoint(saved[1], UIParent, saved[3], saved[4], saved[5])
			else
				local anchor = self.opts.anchor and self.opts.anchor()
				if anchor then f:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMLEFT", -6, 0) else f:SetPoint("CENTER") end
			end
			self.positioned = true
		end
	end
	self.grip:SetShown(self.big and not ns:WindowsLocked())   -- (1.7.0-beta2) no grip while Lock Windows is on
	self:ApplyMinWidth()   -- (1.6.0-beta7, R3) never narrower than the kept columns need
	-- (1.9.0-beta16) the main or bank window resized while open (Settings, Fit to Items, Global Inventory, a profile):
	-- the list area is checked as on opening (View:EnsureListPlaced)
	if self.big and w0 and h0 and f.IsShown and f:IsShown() and self.ScheduleListPlaced
		and (math.abs((f:GetWidth() or 0) - w0) > 0.5 or math.abs((f:GetHeight() or 0) - h0) > 0.5) then
		self:ScheduleListPlaced(("window %dx%d to %dx%d"):format(w0, h0, f:GetWidth() or 0, f:GetHeight() or 0))
	end
end

-- (1.9.0-beta13, Shweep: "when you click Global can we pre-expand the window size ... and then leaving it bring it
-- back", "approx as tall as settings is, maybe a tad more", "you can go 750 for width") Global Inventory's own size
-- while it shows, when Resize for Global Inventory is on: the size you last gave it there (saved for the account),
-- else 750 wide and 620 tall. In Fit to Items it's the largest size, as maxW/maxH. (beta14) Settings > Windows shows
-- and sets the two (Width, Height), so they always decide: no more "a wider window keeps its width".
View.GLOBAL_W, View.GLOBAL_H = 750, 620
function View:GlobalSize()
	if not (self.isMain and ns.ui and ns.ui.global and ns.db and ns.db.globalResize and ns.Inventory) then return nil end
	local G = ns.Inventory:Settings()
	return G.w or View.GLOBAL_W, G.h or View.GLOBAL_H
end
-- The main window's width and height (its largest, in Fit to Items) as they stand: Global Inventory's, or the bags'.
function View:SizeLimits()
	local gw, gh = self:GlobalSize()
	if gw then return gw, gh end
	local db = ns.db
	if db.sizeMode == "fixed" then return db.fixW, db.fixH end
	return db.maxW, db.maxH
end

function View:SavePosition()
	local point, _, rel, x, y = self.frame:GetPoint(1)
	if not point then return end
	local p = { point, "UIParent", rel, math.floor(x + 0.5), math.floor(y + 0.5) }
	if self.isMain and ns.db.sizeMode == "auto" then
		p = bottomPosition(p, self.frame:GetHeight())
		self.frame:ClearAllPoints()
		self.frame:SetPoint(p[1], UIParent, p[3], p[4], p[5])
	end
	if self.isMain then ns:Set("point", p, true)
	elseif self.isBank then ns:Set("bankPoint", p, true)
	elseif self.kind == "bag" then ns.db.bagPoints[tostring(self.opts.bags[1])] = p end
end

-- (2.3.0-beta2, the maintainer's design, settled 5 Dec after the mockups: "I want width covered from day 1", "also this
-- will need to come into quick setup") Auto Width and Auto Height, Fit to Items' two switches (Settings > Windows > Width
-- & Height, and Quick Setup's Auto Size step). The bags window only, in Fit to Items: the bank keeps its size, and
-- Global Inventory at its own size (Custom Window Size) keeps that. Both off for everyone.
--   Auto Height: as tall as the items need, up to the top of the screen above the window's bottom edge (it keeps its
--   bottom edge and grows upward), less View.AUTO_MARGIN; Max Height is not used. The bar shows only when the screen
--   stops the height.
--   Auto Width: in Icons view the list is Icons Across icons wide (the small bag windows' way, Bag Columns), in List view
--   as wide as its columns, the Item column as wide as the longest name in your bags; the window is that and its chrome.
--   Max Width is not used. At least the window's least width (View:MinWidthNow), at most the screen from the side the
--   window is anchored at.
-- The list's width comes from the settings alone, never from measuring what was laid out, and the scrollbar's lane is
-- outside it: the bar showing makes the window wider and never re-packs the list (2.2.1's lesson: a list that packs
-- differently with the bar and without it can make the bar flip on every redraw).
View.AUTO_MARGIN = 10      -- the room Auto Width and Auto Height leave at the screen's edge (Classic's portrait stands 7 above the top)
View.AUTO_LEAST_H = 300    -- Auto Height's cap never below this (the least height the corner can drag to), however high the window sits
View.AUTO_ITEM_MAX = 320   -- List view: the widest Item column Auto Width makes for a long name
-- List view: a column with no width of its own (one never dragged) is as wide as in a window at Fit to Items' first Max
-- Width (680), where it takes its share of the row: a share of a width still being worked out would be no width at all
View.AUTO_COL_ROW = 680 - 2 * PAD - BAR_ROOM
-- (2.3.1, Shweep, with a screenshot of Icons Across at 8 and nine icons in a row: "it doesn't seem to really respect
-- how many icons across you set") The window has a least width (View:MinWidthNow: 440, or what its footer and tabs
-- need), and Auto Width never goes under it: when Icons Across asked for a list narrower than that, the list filled
-- the least width anyway, and the rows held more icons than were asked for (8 at Icon Size 37 showed 9, at 30 showed
-- 11). His pick, of three: limit the setting. The fewest Icons Across is what the least width holds at this Icon Size
-- (37: 9, 30: 11, 24: 14, 48: 7, so the setting's own 8), and the number in use is never below it. The saved number
-- stays as the player set it, so a bigger Icon Size later brings it back. Split View and Compact View keep their
-- packing: Icons Across is the window's width, and side-by-side sections share it, with their gaps.
function View.FewestAcross()
	local db = ns.db
	local size = (tonumber(db and db.iconSize) or 37) + GAP
	local V = ns.Window and ns.Window.main
	local least, gutter = View.MIN_W.main - 2 * PAD, 0
	if V and V.MinWidthNow and V.AutoChrome then
		least = V:MinWidthNow() - V:AutoChrome()
		gutter = (db.skin == "classic") and 3 * Buttons.PixelSize(V.frame) or 0
	end
	return math.max(1, math.floor((least - 2 * gutter + GAP) / size))
end
-- The Icons Across in use: the player's own, or the fewest the window can show when theirs is fewer.
function View.IconsAcross()
	return math.max(tonumber(ns.db and ns.db.iconsAcross) or 14, View.FewestAcross())
end
-- Whether Auto Width and Auto Height apply to this window now.
function View:AutoSize()
	if not self.isMain then return false, false end
	local db = ns.db
	if not db or db.sizeMode ~= "auto" or self:GlobalSize() then return false, false end
	return db.autoWidth == true, db.autoHeight == true
end
-- The room the screen gives the window, in the window's own units (its Scale applied), less View.AUTO_MARGIN: across,
-- from the side it is anchored at to the screen's far edge (both ways from its middle when centered), less a strip of
-- tabs standing outside it on the side it grows toward; up, from its bottom edge to the screen's top. From the saved
-- place, not from where the window stands.
-- (2.3.1) And down, from its bottom edge to the screen's bottom, less a strip of tabs hanging below it: the third value.
function View:AutoRoom()
	local db = ns.db
	local s = math.max(0.05, tonumber(db.scale) or 1)
	local UW, UH = (UIParent:GetWidth() or 0) / s, (UIParent:GetHeight() or 0) / s
	local p = type(db.point) == "table" and db.point or {}
	local point, rel = tostring(p[1] or "BOTTOMRIGHT"), tostring(p[3] or p[1] or "BOTTOMRIGHT")
	local x, y = tonumber(p[4]) or 0, tonumber(p[5]) or 0
	local ax = rel:find("LEFT") and x or rel:find("RIGHT") and (UW + x) or (UW / 2 + x)
	local ay = rel:find("BOTTOM") and y or rel:find("TOP") and (UH + y) or (UH / 2 + y)
	-- (in Fit to Items the saved place is the window's bottom edge: bottomPosition)
	local h = self.frame and self.frame.GetHeight and self.frame:GetHeight() or 0
	local bottom = point:find("BOTTOM") and ay or point:find("TOP") and (ay - h) or (ay - h / 2)
	local classic = self.classicApplied and true or false
	local function past(side)
		if self.tabsSide ~= side or self.tabsAway then return 0 end
		return View.TabStripW(classic, self.tabNameW) - View.TAB_LAP[classic and "classic" or "modern"]
	end
	local m = View.AUTO_MARGIN
	local roomW
	if point:find("LEFT") then roomW = UW - ax - past("right") - m
	elseif point:find("RIGHT") then roomW = ax - past("left") - m
	else roomW = 2 * (math.min(ax - past("left"), UW - ax - past("right")) - m) end
	local hang = (self.tabsOut and not self.tabsSide and not self.tabsAway and self.tabs and self.tabs.IsShown and self.tabs:IsShown()) and (self.tabs:GetHeight() or 0) or 0
	return math.floor(roomW), math.floor(UH - bottom - m), math.floor(bottom - hang - m)
end
-- The height Fit to Items stops at: the screen's room with Auto Height, else Max Height (or Global Inventory's own).
-- (2.3.1, Shweep: "what if top edge is at top of their monitor screen"; of the proposal, "I like what you propose there,
-- let's put that in beta 1") With Auto Height, the room above the window's bottom edge first, then the room below it:
-- a window that reaches the top of the screen keeps growing downward (View:ApplySize lowers it for the moment, its
-- saved place untouched), and only a list taller than the whole screen scrolls.
function View:FitHeightCap()
	local _, mh = self:SizeLimits()
	local _, ah = self:AutoSize()
	if not ah then return mh end
	local _, up, down = self:AutoRoom()
	return math.max(View.AUTO_LEAST_H, up + math.max(0, down))
end
-- The window's width beside its list: the margins, a sidebar of tabs inside it and the handle's step (View:ListSteps).
-- Not the scrollbar's lane (View:BarLane), which is added while the bar shows.
function View:AutoChrome()
	local insL, insR = self:ListSteps()
	return PAD * 2 + insL + insR
end
-- The list's width under Auto Width (nil when it's off): from the settings, then kept between the window's least width
-- and the screen's room, so the bar showing or not never changes it. The screen's room keeps the bar's lane reserved, so
-- the bar showing never pushes the window off the screen. The least width doesn't (2.3.0-beta7): a window at its least
-- width is its list and chrome when nothing scrolls, and the bar's lane is added outside when it shows.
function View:AutoListWidth()
	local aw = self:AutoSize()
	if not aw then return nil end
	-- (2.3.0-beta3) holding the first tab's size: the width its view gives, whatever view this tab is in (View:HeldFit)
	local held = self:HeldFit()
	local view = (held and held.view) or self:Pref("view")
	local db = ns.db
	local want
	if view == "icons" then
		-- as Frames/ViewList.lua's View:Layout lays icons out: Icons Across of them, the gaps between, Classic's gutters
		local gutter = (db.skin == "classic") and 3 * Buttons.PixelSize(self.frame) or 0
		want = View.IconsAcross() * (db.iconSize + GAP) - GAP + 2 * gutter   -- (2.3.1: never fewer than the window can show)
	else
		want = self:AutoColumnsWidth()
	end
	local chrome, lane = self:AutoChrome(), self:BarLane()
	local roomW = self:AutoRoom()
	want = math.min(want, roomW - chrome - lane)
	-- (the least width wins over a small screen)
	-- (2.3.0-beta7, Shweep: "travel mode seems to reserve space for scroll bar with auto height and width") with the lane
	-- reserved here too, a window held at its least width (a short Icons Across) kept an empty lane at the right whenever
	-- nothing scrolled: the list was its least width less the lane, and the window widened back to the least width.
	-- Travel Mode showed it most, its taller list area often putting the bar away.
	want = math.max(want, self:MinWidthNow() - chrome)
	-- (2.3.0-beta3) holding the first tab's size, the window keeps its width: the first tab's list and its bar's lane if it
	-- had one. A tab here whose bar shows where the first tab's didn't gives the lane up from its list (a narrower list
	-- only needs the bar more, so it doesn't flip back); one whose bar is hidden where the first tab's showed keeps the
	-- lane as room.
	if held then want = want + (held.lane and lane or 0) - ((not self.barHidden) and lane or 0) end
	return math.ceil(want)
end
-- List view: the Item column as wide as the longest name in your bags (all of them, not just the tab shown, so the
-- width doesn't change from tab to tab; View.AUTO_ITEM_MAX at most), and each shown column at its own width (one never
-- dragged as in a window of View.AUTO_COL_ROW, as View:ColumnPlan lays it out under Auto Width).
function View:AutoColumnsWidth()
	local K = (ns.db.itemMenuButton and 12) or 0
	local m = self.autoNameMeasure
	if not m then m = self.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); m:Hide(); self.autoNameMeasure = m end
	local font = ns.Fonts and ns.Fonts:Name("GameFontHighlightSmall") or "GameFontHighlightSmall"
	m:SetFontObject(font)
	-- (the widths are kept by name while the font and Text Size stay the same)
	local key = tostring(font) .. ":" .. tostring(ns.db.textScale) .. ":" .. tostring(ns.db.fontName)
	if self.autoNameKey ~= key then self.autoNameKey, self.autoNameW = key, {} end
	local widths, longest = self.autoNameW, 0
	local bags = {}
	for _, b in ipairs(ns.BAGS or {}) do bags[b] = true end
	for _, r in ipairs(ns.items or {}) do
		if bags[r.bag] and type(r.name) == "string" then
			local w = widths[r.name]
			if not w then m:SetText(r.name); w = m:GetStringWidth() or 0; widths[r.name] = w end
			if w > longest then longest = w end
		end
	end
	m:SetText("")
	local total = math.max(View.ITEM_MIN or 90, math.min(View.AUTO_ITEM_MAX, math.ceil(longest) + 26 + K + COLPAD))
	for _, key2 in ipairs(self:OfferedColumns()) do
		if key2 ~= "n" then total = total + self:ColumnWidth(key2, View.AUTO_COL_ROW) end
	end
	return total
end


------------------------------------------------------------------------
-- Chrome: title, tools, tabs, footer
------------------------------------------------------------------------
-- The title in its longest form first, then shorter ones for a narrow window (1.6.0): Travel Mode's "(Travel Mode)" goes
-- first (the lit signpost still says so), then "Bank (Saved)" becomes "Bank". (The bags' own title is "Bags" since 1.9.0-beta2.)
-- (2.6.1-beta1) The title row's Blizzard's Bags button: its words as Settings says them ("Blizzard's bags", 'Open with the
-- Bag Keybind'), its picture, and whether it shows (unless 'Hide the Blizzard's Bags Button' is on). The divider between the
-- tool icons and the window's own controls sits left of it while it shows, left of the globe otherwise.
View.BLIZZARD_ICON = "Interface\\AddOns\\BagSmith\\Media\\ui-blizzard-bags.tga"   -- 32 px: drawn at 16, two texels to a pixel
View.BLIZZARD_ICON_LARGE = "Interface\\AddOns\\BagSmith\\Media\\ui-blizzard-bags-large.tga"   -- 64 px, for What's New
View.BLIZZARD_ICON_FALLBACK = "Interface\\AddOns\\BagSmith\\Media\\ui-bagbar.tga"
View.BLIZZARD_BAGS = L["Blizzard's Bags"]
-- (2.6.1-beta2) BagSmith steps aside and the player's own bag key opens them (Core/Hooks.lua has why)
-- (2.6.1-beta3, Shweep: "use the recommended tooltip") the simpler one. With the Controller UI on, A on the button opens
-- them in the one press (Core/Controller.lua, C:BindUse), so the tip says only that.
-- (2.7.0-beta1) One press again for mouse and keyboard (Core/Hooks.lua), so one tip for everyone: _SUB_PAD, despite its
-- name. The two-step line, _SUB, is left for the one case that is still two steps: the mouse on the button while the
-- Controller UI is on and the gamepad's choice is elsewhere.
View.BLIZZARD_BAGS_SUB = L["Click, then press your bag key to open Blizzard's bags. BagSmith is back when you close them."]
View.BLIZZARD_BAGS_SUB_PAD = L["Opens Blizzard's bags. BagSmith is back when you close them."]
function View.BlizzardTip()
	local C = ns.Controller
	if C and C.On and C:On() and not (ns.Hooks and ns.Hooks.armed) then return View.BLIZZARD_BAGS_SUB end
	return View.BLIZZARD_BAGS_SUB_PAD
end
function View.BlizzardButtonOn() return not (ns.db and ns.db.hideBlizzBagsBtn) end
function View:SyncBlizzardButton()
	local b = self.btnBlizzard
	if not b then return end
	local on = View.BlizzardButtonOn()
	b:SetShown(on)
	if self.titleDivider and self.btnGlobal then
		self.titleDivider:ClearAllPoints()
		self.titleDivider:SetPoint("RIGHT", on and b or self.btnGlobal, "LEFT", -4, 0)
	end
end
ns:OnSignal("SETTINGS_CHANGED", function(key)
	if key ~= nil and key ~= "hideBlizzBagsBtn" then return end
	for _, v in pairs(ns.views or {}) do
		if v.btnBlizzard then
			v:SyncBlizzardButton()
			if v.LayoutTitleRow then v:LayoutTitleRow() end
		end
	end
end)
function View:TitleForms()
	if self.isBank then return { L["Bank"] } end
	if not self.isMain then return { self.opts.title or "" } end
	if ns.ui.global then return { L["Global Inventory"], L["Global Inv"] } end   -- (1.9.0-beta2, Shweep's names)
	local saved = self.st.sheet == "Bank"
	-- (1.9.0-beta2, Shweep) "Bags", no longer "Your Bags": room in the title row for the globe
	local base, short = saved and L["Bank (Saved)"] or L["Bags"], saved and L["Bank"] or L["Bags"]
	if self:TravelOn() then return base == short and { L["%s (Travel Mode)"]:format(base), base } or { L["%s (Travel Mode)"]:format(base), base, short } end
	return base == short and { base } or { base, short }
end
function View:UpdateTitle()
	local title = self:TitleForms()[1]
	self.titleText:SetText(title)
	if self.classicApplied and self.classicTitle then self.classicTitle:SetText(title); self.titleText:SetText("") end
	if self.isMain then self:PlaceSearch(); self:LayoutTitleRow() end
end

-- (1.6.0) The title row of the bags window, fitted to a narrow window. The icons at its right end never move; what's left
-- of them gives way in this order: the character picker narrows (170 px down to 110), the title shortens (TitleForms),
-- and the note after the title ("12 of 80 shown") is cut short, or hidden when there's no room for it at all. In Travel
-- Mode the search box sits in this row and keeps at least SEARCH_MIN.
local PICKER_W, PICKER_MIN, SEARCH_MIN = 170, 110, 120
-- (2.6.1-beta1) The row has one more icon at its right end (Blizzard's Bags). At the narrowest width, with the Disenchant
-- Helper's or Gear Sets' button there too and another character picked, even the shortest title left the picker less
-- than its narrowest, and it ran under the icons (with both buttons it already did, by 15 px). Two more steps then, in
-- Modern (Classic's title is in its strip): the title's words step aside (the mark stays, and the picker names whose
-- bags these are), and if that isn't enough the picker gives up a little more, down to PICKER_FLOOR.
local PICKER_FLOOR = 90
View.TITLE_FIT = { PICKER_W = PICKER_W, PICKER_MIN = PICKER_MIN, SEARCH_MIN = SEARCH_MIN, PICKER_FLOOR = PICKER_FLOOR }
-- (1.6.0-beta11) how far the picker's level sits from its right edge: clear of Modern's small chevron, and of Classic's
-- larger dropdown arrow (Shweep's screenshot: the level ran under it); Classic sets its own (Frames/Classic.lua)
View.PICKER_ARROW, View.PICKER_ARROW_CLASSIC = 18, 28
-- How far the left edge of f sits from the title row's right edge, following its RIGHT-to-LEFT anchors back to the row.
local function fromRight(f, title, depth)
	depth = depth or 0
	if not f or depth > 16 then return nil end
	local p, rel, rp, x = f:GetPoint(1)
	if type(rel) ~= "table" then rel, rp, x = (f.GetParent and f:GetParent()) or title, p, rel end   -- ("RIGHT", x, y)
	if p ~= "RIGHT" then return nil end
	local base
	if rel == title and rp == "RIGHT" then base = 0
	elseif rp == "LEFT" then base = fromRight(rel, title, depth + 1) end
	if not base then return nil end
	return base - (tonumber(x) or 0) + (f:GetWidth() or 0)
end
View.FromRight = fromRight
local function textWidth(fs)
	if fs.GetUnboundedStringWidth then return fs:GetUnboundedStringWidth() or 0 end
	return fs:GetStringWidth() or 0
end
-- (1.6.0-beta11, Shweep's screenshots) What comes after the note (the picker; in Travel Mode the search box) follows it
-- only while it shows. A hidden note keeps its width, so at the narrowest width the picker and its X slid over the icons
-- when viewing another character, and Travel Mode's search box shrank while searching ("1 of 13 shown").
function View:FollowNote()
	local shown = self.subText and self.subText:IsShown()
	if self.charBtn then
		self.charBtn:ClearAllPoints()
		if shown then self.charBtn:SetPoint("LEFT", self.subText, "RIGHT", 10, 0)
		else self.charBtn:SetPoint("LEFT", self.subText, "LEFT", 2, 0) end   -- (the note starts 8 past the title: 10 in all)
	end
	if self:TravelOn() then self:PlaceSearch() end
end
-- (1.9.0-beta3, Shweep: "shortened last names regardless of width") The picker's name in full when it fits beside the
-- class icon and the level; otherwise the surname as its initial ("Shweepy T."), cut short with "..." if even that
-- doesn't fit.
-- (1.9.0-beta4) Travel Mode's folded search: open (its own row under the title, focused) or closed.
function View:OpenTravelSearch(on)
	if not (self.search and self.searchFolded) then return end
	if not on and (self.search:GetText() or "") ~= "" then on = true end   -- a search in use stays open
	self.searchOpen = on and true or nil
	self:PlaceSearch(); self:PlaceHeader()
	if on and self.search.SetFocus then self.search:SetFocus() end
	ns:RefreshViews(true)
end
function View:FitPickerName()
	local b = self.charBtn
	if not (b and b.label and b.fullName) then return end
	local full = b.fullName
	local inset = (self.classicApplied and self.classicDropdown) and View.PICKER_ARROW_CLASSIC or View.PICKER_ARROW
	local levelW = self.charLevel and textWidth(self.charLevel) or 0
	local room = (b:GetWidth() or 0) - 6 - 14 - 5 - levelW - inset - 5
	b.label:SetText(full)
	if room > 0 and textWidth(b.label) > room then b.label:SetText(ns.ShortName(full) or full) end
end
function View:LayoutTitleRow()
	if not (self.isMain and self.title and self.titleText) then return end
	local avail = self.title:GetWidth() or 0
	local forms = self:TitleForms()
	local classic = self.classicApplied and self.classicTitle and true or false
	local travel = self:TravelOn()
	local T = self.btnLanesTravel
	local V = self.btnViewTravel   -- (2.0.0-beta18) Travel Mode's List / Icons button, between the arrows and the broom
	local edge = (travel and T and T:IsShown()) and T or (travel and V and V:IsShown()) and V or self:CleanEdge()   -- (2.1.0-beta1)
	local right = edge and fromRight(edge, self.title)
	self.titleFit = nil
	if avail <= 50 or not right then
		-- Not laid out yet (a window built while closed): the full forms, as before.
		if not classic then self.titleText:SetText(forms[1]) end
		if self.charBtn then self.charBtn:SetWidth(PICKER_W) end
		self.subText:SetWidth(0); self.subText:SetShown(self:TravelOn())
		return
	end
	local lead = classic and 2 or (16 + 6)   -- the mark and its gap (Modern); Classic's note starts at the row's edge
	local subW = travel and textWidth(self.subText) or 0   -- (2.3.0-beta1) the note is on this row only in Travel Mode
	local picker = (not travel) and self.charBtn and self.charBtn:IsShown()
	local reset = (picker and self.charReset and self.charReset:IsShown()) and (2 + self.charReset:GetWidth()) or 0
	-- What the row must keep after the note: the picker at its narrowest, or Travel Mode's search box.
	local tail = travel and (12 + SEARCH_MIN + 8) or (picker and (10 + PICKER_MIN + reset) or 0)
	local room = avail - right - 8
	-- (1.9.0-beta4, Shweep) Travel Mode: if even the shortest title leaves no room for the search box, it folds into an icon
	local folded = false
	if travel then
		local shortest = classic and 0 or (function() self.titleText:SetText(forms[#forms]); return textWidth(self.titleText) + 8 end)()
		if lead + shortest + tail > room then folded = true; tail = 8 + 24 + 8 end
	end
	if folded ~= (self.searchFolded == true) then
		self.searchFolded = folded or nil
		if not folded then self.searchOpen = nil end
		self:PlaceSearch(); self:PlaceHeader()
	end
	local function titleW(form)
		if classic then return 0 end
		self.titleText:SetText(form)
		return textWidth(self.titleText) + 8
	end
	local chosen, tw, fits = #forms, 0, false
	for i, form in ipairs(forms) do
		tw = titleW(form)
		if lead + tw + subW + tail <= room then chosen = i; fits = true; break end
	end
	if chosen == #forms then tw = titleW(forms[#forms]) end
	-- (2.6.1-beta1) no form fits beside the picker at its narrowest: the title's words step aside
	local bare = (not fits and picker and not classic) or false
	if bare then tw = titleW("") end
	local subRoom = room - lead - tw - tail
	if not travel then
		self.subText:Hide(); subW = 0   -- (2.3.0-beta1) outside Travel Mode the note is after the search box
	elseif subW <= subRoom then
		self.subText:SetWidth(0); self.subText:Show()
	elseif subRoom >= 24 then
		self.subText:SetWidth(subRoom); self.subText:SetWordWrap(false); self.subText:Show()
		subW = subRoom
	else
		self.subText:Hide(); subW = 0
	end
	local pw
	if picker then
		pw = math.max(bare and PICKER_FLOOR or PICKER_MIN, math.min(PICKER_W, math.floor(room - lead - tw - subW - 10 - reset)))
		self.charBtn:SetWidth(pw)
	elseif self.charBtn then
		self.charBtn:SetWidth(PICKER_W)
	end
	self:FollowNote()
	self:FitPickerName()
	if not classic then self.titleText:SetText(bare and "" or forms[chosen]) end
	self.titleFit = { form = chosen, picker = pw, sub = self.subText:IsShown() and subW or nil, room = room, right = right, bare = bare or nil }
end

-- (2.0.0-beta12, Shweep: "a right or left click of the bag icon on the indiv bag window"; of the Modern skin, whose
-- small windows showed BagSmith's mark there, "yes to bag icons for modern") An individual bag window shows its bag's
-- own icon in its title (Classic already has it in the portrait), and a click on it, left or right, opens that bag's
-- sorting choices. Only for your own bags; a bank bag's window keeps the mark and has nothing to click.
View.SORT_ICON = 16
function View:UpdateSortIcon()
	if self.kind ~= "bag" then return end
	local bag = self.opts.bags and self.opts.bags[1]
	local BS = ns.BagSorting
	local own = type(bag) == "number" and not self.opts.bank and not ns.ui.owner
	local icon = own and ns:BagIcon(bag) or nil
	-- the Modern title: the bag's icon in the mark's place (its own colors, cropped like every item icon)
	if icon then
		self.mark:SetTexture(icon); self.mark:SetTexCoord(0.07, 0.93, 0.07, 0.93); self.mark:SetVertexColor(1, 1, 1)
	else
		self.mark:SetTexture("Interface\\AddOns\\BagSmith\\Media\\mark.tga"); self.mark:SetTexCoord(0, 1, 0, 1)
		self.mark:SetVertexColor(unpack(Skins:Current().heading))
	end
	self.bagIconShown = icon ~= nil
	local can = own and BS and BS:Covers(bag) or false
	if can and not self.sortBtn then
		local b = CreateFrame("Button", nil, self.frame)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetScript("OnClick", function(btn) if ns.BagSorting then ns.BagSorting:Menu(btn.bag, btn) end end)
		b:SetScript("OnEnter", function(btn)
			if not ns.TooltipsOK() then return end
			local S = ns.BagSorting
			GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
			ns.TipText(GameTooltip, S:BagLabel(btn.bag), 1, 1, 1)
			for _, line in ipairs(S:TipLines(btn.bag)) do ns.TipLine(GameTooltip, line, 1, 0.82, 0) end
			ns.TipLine(GameTooltip, S:CanAssign(btn.bag) and S.TIP_ICON or S.TIP_ICON_IGNORE, 0.6, 0.6, 0.6)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		self.sortBtn = b
	end
	local b = self.sortBtn
	if not b then return end
	b.bag = bag
	b:SetShown(can)
	if not can then return end
	-- over the icon: the title's in Modern, the portrait in Classic
	local classic = self.frame.classicState and self.frame.classicState.on
	b:ClearAllPoints()
	if classic then
		b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", -5, 7); b:SetSize(58, 58)
	else
		b:SetPoint("TOPLEFT", self.mark, "TOPLEFT", -3, 3); b:SetPoint("BOTTOMRIGHT", self.mark, "BOTTOMRIGHT", 3, -3)
	end
	b.overPortrait = classic and true or false
	b:SetFrameLevel((self.frame:GetFrameLevel() or 1) + 20)
end

function View:UpdateChrome(shown, total, bagInfo, cached)
	local s = Skins:Current()
	self:UpdateTitle()
	self:UpdateSortIcon()
	local title = self.opts.title
	if not self.big and ns.Classic then ns.Classic:Retitle(self.frame, title, ns.Classic.BagIcon(self)) end
	local sub = ""
	local owner = self:Owner()   -- (2.6.0-beta4) the bank window's own, while it's unlinked
	if owner then
		sub = self.st.sheet == "Bank" and L["read only, saved bank"] or L["read only"]   -- (1.6.0-beta11, Shweep) the picker already says whose bags these are
	elseif self.st.sheet == "Bank" and self.isMain then
		sub = L["saved view"]
	elseif self.isBank then
		sub = ns.atBank and "" or L["saved view"]
	end
	-- (1.9.0-beta8, Shweep: the value note "is getting lost ... hard to understand") Global Inventory's worth is its Total
	-- row now (UpdateTotalRow), under the Vendor and AH Price columns; the title keeps only "N of M shown"
	local shownNote = #shown ~= total and L["%d of %d shown"]:format(#shown, total) or nil
	-- (1.10.0-beta4) the Filters window says the same under its rules
	if ns.Popups and ns.Popups.UpdateCount then ns.Popups:UpdateCount(self, #shown, total) end
	-- (2.3.0-beta1) after the search box (View:PlaceNote); on the title row only in Travel Mode, where search is there too
	local state = sub
	if shownNote then sub = (sub ~= "" and sub .. ", " or "") .. shownNote end
	self.noteText, self.noteState, self.noteTotal = sub, state, total
	self.subText:SetText(sub)   -- (still its text; shown on the title row only in Travel Mode, View:LayoutTitleRow)
	if not self.isMain then self.subText:Hide() end
	local room = self.noteRoom
	if self:NoteRoom() ~= room then self:PlaceSearch() else self:PlaceNote() end
	if self.charBtn then
		local data = owner and BagSmithDB.cache[owner] or BagSmithDB.cache[ns:CharKey()]
		local name, class, level = data and data.name or ns:DisplayName("player"), data and data.class, data and data.level or UnitLevel("player")
		if not class then local _, c = UnitClass("player"); class = c end
		-- (1.9.0-beta2, Shweep) a surname as its initial ("Shweepy T.") when the full name doesn't fit (beta3: only then)
		self.charBtn.fullName = name or "?"
		self:FitPickerName()
		self.charBtn.label:SetTextColor(ns.ClassColor(class))
		if self.charLevel then self.charLevel:SetText(tostring(level or 0)) end
		if CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class] then
			self.charIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
			self.charIcon:SetTexCoord(unpack(CLASS_ICON_TCOORDS[class]))
		end
		self.charBtn:SetActive(owner ~= nil)
		self.charReset:SetShown(owner ~= nil and not self:TravelOn())
		-- (2.6.0-beta2) the bank window's picker: not while the bags are in Travel Mode, which shows only your own
		if self.isBank then
			local main = ns.Window and ns.Window.main
			local travel = main and main.TravelOn and main:TravelOn() or false
			self.charBtn:SetShown(not travel)
			if travel then self.charReset:Hide() end
			-- (2.6.0-beta4) its link button: joined or broken, and hidden with the picker
			if self.charLink then
				local linked = ns:BankFollowsBags()
				local M = "Interface\\AddOns\\BagSmith\\Media\\"
				ns.SetIcon(self.charLink.tex, M .. (linked and "ui-link.tga" or "ui-link-off.tga"), M .. "ui-link.tga")
				self.charLink.tip = linked and View.LINK_ON or View.LINK_OFF
				self.charLink:SetShown(not travel)
			end
			if ns.Classic and ns.Classic.SyncDropdown then ns.Classic.SyncDropdown(self) end
		end
	end
	if self.charBtn and self.isMain then   -- (the bags window's own buttons)
		self.btnBank:SetActive(self.st.sheet == "Bank")
		if self.btnGearSets then
			local gs = ns.GearSets and ns.GearSets:Available() and true or false
			self.btnGearSets:SetShown(gs)
			self.btnGearSets:SetActive(self.st.sheet == "GearSets")
			-- (1.9.0-beta4, Shweep) greyed out in Global Inventory: your character's sets
			local gbl = self.isMain and ns.ui.global
			self.btnGearSets.baseTip = self.btnGearSets.baseTip or self.btnGearSets.tip
			View.GlobalOff(self.btnGearSets, gbl, L["Gear Sets"], View.GLOBAL_WHY.gearSets)
			self:RefreshToolbar()
		end
		self.btnFilter:SetActive(ns.FilterCount(self.st.filters) > 0)
		self.btnFilter.label:SetText(ns.FilterCount(self.st.filters) > 0 and L["Filter (%d)"]:format(ns.FilterCount(self.st.filters)) or L["Filter"])
	end
	if self.isMain then self:LayoutTitleRow() end   -- (1.6.0) the note and picker just changed
end

-- The Disenchant Helper's toolbar button: shown while the helper is on, lit while its window is open (1.2.0).
function View:RefreshToolbar()
	if not (self.btnDisenchant and self.btnBank) then return end
	local gs = ns.GearSets and ns.GearSets:Available() and true or false
	local de = self.kind == "main" and ns.db and ns.db.deEnabled == true
	self.btnDisenchant:SetShown(de)
	self.btnDisenchant:SetActive(de and ns.Disenchant and ns.Disenchant.frame and ns.Disenchant.frame:IsShown() or false)
	local beside = gs and self.btnGearSets or self.btnBank
	if self.deBeside ~= beside then self.btnDisenchant:ClearAllPoints(); self.btnDisenchant:SetPoint("RIGHT", beside, "LEFT", 0, 0); self.deBeside = beside end
	local cleanAnchor = de and self.btnDisenchant or (gs and self.btnGearSets or self.btnBank)
	if self.cleanBeside ~= cleanAnchor then self.btnClean:ClearAllPoints(); self.btnClean:SetPoint("RIGHT", cleanAnchor, "LEFT", 0, 0); self.cleanBeside = cleanAnchor end
	self:SyncCleanButtons()   -- (2.1.0-beta1) a hidden broom's neighbours follow what it sat against
end

-- (2.1.0-beta1, a player's suggestion on Discord, "Sort via this Icon per Left Click": clean up from the bag icon, and
-- "The other Sorting button could be hidden if this is active"; Shweep: right-click "to stop accidental clicks", "a soft
-- highlight on the ring on mouse over or the icon in modern", "the top left icon doing cleanup should become built in no
-- setting and hiding the cleanup icon should be a setting - default false"; "I think if you turn off the cleanup icon you
-- just lose the benefit of it's own right click")
-- Hide the Clean Up Button (Settings > Style): the bags window's broom and the bank window's go. What stood beside the
-- bags window's broom takes its place against what the broom sat against (its edge, View:CleanEdge); the bank's search
-- box takes the broom's room and Filter sits beside it again, 6 apart, ending where the toolbar does.
function View.CleanHidden() return (ns.db and ns.db.hideCleanBtn) and true or false end
-- (2.2.0-beta1, a player on Reddit: "By chance is there a way to hide these buttons?", the three at the bottom right;
-- Shweep: "can we also add a setting to show or hide these ... so just bags overall and bag bar button as another
-- setting?") Two switches on Style, beside Hide the Clean Up Button, both off: the free slot counts (the bags' count
-- and the reagent bag slot's, and the bank's count) and the bag bar's button. Hidden, the button takes its bag bar
-- with it (nothing else opens it).
function View.CountsHidden() return (ns.db and ns.db.hideSlotCounts) and true or false end
function View.BagBarBtnHidden() return (ns.db and ns.db.hideBagBarBtn) and true or false end
function View:CleanEdge()
	if View.CleanHidden() and self.cleanBeside then return self.cleanBeside end
	return self.btnClean
end
function View:SyncCleanButtons()
	local hide = View.CleanHidden()
	if self.btnClean then
		self.btnClean:SetShown(not hide)
		local V, edge = self.btnViewTravel, self:CleanEdge()
		if V and edge and V.cleanEdge ~= edge then V:ClearAllPoints(); V:SetPoint("RIGHT", edge, "LEFT", -2, 0); V.cleanEdge = edge end
	end
	if self.btnCleanBank then
		self.btnCleanBank:SetShown(not hide)
		if self.btnFilter and self.filterBeside ~= hide then
			self.btnFilter:ClearAllPoints()
			if hide then self.btnFilter:SetPoint("LEFT", self.noteSlot or self.search, "RIGHT", 6, 0)
			else self.btnFilter:SetPoint("LEFT", self.btnCleanBank, "RIGHT", View.CLEAN_BANK_GAP, 0) end
			self.filterBeside = hide
		end
	end
	if self.cleanHiddenWas ~= hide then
		self.cleanHiddenWas = hide
		if self.PlaceSearch and self.search then self:PlaceSearch() end
		if self.isMain then self:LayoutTitleRow() end
	end
end

-- The bags and bank windows' top-left icon (Classic's portrait, Modern's mark): a right-click cleans up, as the broom's
-- left click does (View:CleanUp: at the bank, the bags and then the bank). A left click does nothing; a drag on it moves
-- the window, as the band under it does (Lock Windows included). Lit softly while pointed at: a round wash over the
-- portrait, its ring's shape, in Classic; the Modern icon buttons' own wash over the mark. Not over another character's
-- bags or Global Inventory, which can't be cleaned up (the icon is as it was there).
View.CLEAN_ICON_TIP = L["Right-click to clean up."]
-- (2.1.0-beta2, Shweep on beta1: "the ring around the top left bagsmith icon in classic has no soft glow on hover"; "the
-- modern bag icon in top left would be nice to see that soft glow with the accent color on hover for clean up") A soft
-- ring of light (Media/ui-glow-ring.tga, tools/generate_glow_ring.py).
-- (2.1.0-beta3, Shweep on beta2, with two screenshots: "in classic the ring itself around the bagsmith icon should have a
-- soft glow - the texture itself"; "in modern the icon itself should glow") Not light round the art: the art itself.
--   Classic ("ring"): the ring is drawn by the frame's top-left corner piece (NineSlice.TopLeftCorner). A copy of that
--     piece, its own art and coordinates, lies over it with ADD in warm gold while the icon is pointed at, masked by the
--     ring file (its soft ring of alpha, as a mask) centred on the portrait, so only the ring lights and not the corner's
--     straight edges, and the light's edge is soft. It is a texture of the corner piece's own frame, above the piece.
--   Modern ("icon"): copies of the icon itself over it with ADD in the accent, one its size and one a little larger and
--     fainter, so the light spreads just past its edges; the accent is read each time it is pointed at. No new file.
-- Classic without the corner piece (another client's frame) keeps beta2's halo ("halo"); a game running since before the
-- update can't see the new file until it restarts (a /reload is not enough), and there Classic keeps beta1's wash ("wash").
View.CLEAN_ICON_GLOW = { art = "Interface\\AddOns\\BagSmith\\Media\\ui-glow-ring.tga",
	ring = { mask = 104, color = { 1, 0.82, 0.38 }, alpha = 0.75 },   -- (the mask 104 across: its brightest circle, 64 across, on the ring)
	icon = { alpha = 0.65, spread = 6, spreadAlpha = 0.3 },
	halo = { size = 100, color = { 1, 0.82, 0.38 }, alpha = 0.8 } }
View.CLEAN_ICON_WASH = { classic = 0.16 }
View.MARK_ART = "Interface\\AddOns\\BagSmith\\Media\\mark.tga"
function View:CleanIconTitle() return (self.isBank or ns.atBank) and L["Clean Up Bags and Bank"] or L["Clean Up Bags"] end
-- The ring's own art, lit (Classic): made once, over the corner piece
function View:RingGlow(piece)
	if self.ringGlow then return self.ringGlow end
	local host = (piece.GetParent and piece:GetParent()) or self.classicChrome
	local t = host:CreateTexture(nil, "OVERLAY", nil, 7)
	local atlas = piece.GetAtlas and piece:GetAtlas()
	if atlas then t:SetAtlas(atlas) elseif piece.GetTexture then t:SetTexture(piece:GetTexture()) end
	if piece.GetTexCoord then t:SetTexCoord(piece:GetTexCoord()) end
	t:SetAllPoints(piece)
	t:SetBlendMode("ADD")
	local G = View.CLEAN_ICON_GLOW.ring
	t:SetVertexColor(G.color[1], G.color[2], G.color[3], G.alpha)
	if host.CreateMaskTexture and t.AddMaskTexture then
		local m = host:CreateMaskTexture()
		m:SetSize(G.mask, G.mask)
		m:SetPoint("CENTER", self.classicPortrait or self.cleanIcon, "CENTER", 0, 0)
		local ok, r = pcall(m.SetTexture, m, View.CLEAN_ICON_GLOW.art, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		if ok and r ~= false then t:AddMaskTexture(m); self.ringMask = m end
	end
	t:Hide()
	self.ringGlow = t
	return t
end
-- The icon itself, lit (Modern): made once, over the mark
function View:IconGlow()
	if self.iconGlow then return self.iconGlow end
	local m = self.mark
	local host = m:GetParent() or self.title
	local G = View.CLEAN_ICON_GLOW.icon
	local own = host:CreateTexture(nil, "ARTWORK", nil, 7)
	own:SetAllPoints(m)
	local spread = host:CreateTexture(nil, "ARTWORK", nil, 6)
	spread:SetPoint("TOPLEFT", m, "TOPLEFT", -G.spread / 2, G.spread / 2)
	spread:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", G.spread / 2, -G.spread / 2)
	for _, t in ipairs({ own, spread }) do t:SetBlendMode("ADD"); t:Hide() end
	self.iconGlow = { own, spread }
	return self.iconGlow
end
-- Lit while the icon is pointed at
function View:CleanGlow(on)
	local b = self.cleanIcon
	local mode = b and b.mode
	if self.ringGlow then self.ringGlow:SetShown((on and mode == "ring") and true or false) end
	if self.iconGlow then
		local show = (on and mode == "icon") and true or false
		if show then
			local r, g, bl = Skins:Accent()
			local G = View.CLEAN_ICON_GLOW.icon
			local art = (self.mark.GetTexture and self.mark:GetTexture()) or View.MARK_ART
			for k, t in ipairs(self.iconGlow) do
				t:SetTexture(art)
				if self.mark.GetTexCoord then t:SetTexCoord(self.mark:GetTexCoord()) end
				t:SetVertexColor(r, g, bl, k == 1 and G.alpha or G.spreadAlpha)
			end
		end
		for _, t in ipairs(self.iconGlow) do t:SetShown(show) end
	end
end
function View:UpdateCleanIcon()
	if not self.big then return end
	local can = self.isBank or not (ns.ui.owner or ns.ui.global)
	if can and not self.cleanIcon then
		local b = CreateFrame("Button", nil, self.frame)
		b:RegisterForClicks("RightButtonUp")
		b:RegisterForDrag("LeftButton")
		b:SetScript("OnClick", function(_, mouse) if mouse == "RightButton" then self:CleanUp() end end)
		local function band(which)
			local d = self.dragArea
			local fn = d and d:GetScript(which)
			if fn then fn(d) end
		end
		b:SetScript("OnDragStart", function() band("OnDragStart") end)
		b:SetScript("OnDragStop", function() band("OnDragStop") end)
		-- Classic's halo or wash (where the ring's own art can't be lit); unused, and clear, otherwise
		local wash = b:CreateTexture(nil, "HIGHLIGHT")
		wash:SetBlendMode("ADD")
		b.wash = wash
		-- whether the game sees the new file (its SetTexture says false for one an update added while it ran)
		b.fileOK = wash:SetTexture(View.CLEAN_ICON_GLOW.art) ~= false
		if b.CreateMaskTexture and wash.AddMaskTexture then
			local mask = b:CreateMaskTexture()
			mask:SetAllPoints(b)
			local ok = pcall(mask.SetTexture, mask, "Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			if ok then b.washMask = mask end
		end
		b:SetScript("OnEnter", function(btn)
			self:CleanGlow(true)
			if not ns.HelpTipsOK() then return end
			GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
			ns.TipText(GameTooltip, self:CleanIconTitle())
			local away = self.isBank and not ns.atBank
			ns.TipLine(GameTooltip, away and View.CLEAN_BANK_AWAY or View.CLEAN_ICON_TIP, nil, nil, nil, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() self:CleanGlow(false); GameTooltip:Hide() end)
		self.cleanIcon = b
	end
	local b = self.cleanIcon
	if not b then return end
	b:SetShown(can)
	if not can then self:CleanGlow(false); return end
	local classic = self.classicApplied and self.classicChrome and true or false   -- (the bags and bank windows' Classic: Classic:Apply)
	local nine = classic and self.classicChrome.NineSlice
	local piece = nine and nine.TopLeftCorner
	local mode = classic and (b.fileOK and (piece and "ring" or "halo") or "wash") or "icon"
	if b.overPortrait ~= classic or b.mode ~= mode then
		self:CleanGlow(false)
		b:ClearAllPoints()
		if classic and self.classicPortrait then   -- the portrait where the frame put it
			b:SetPoint("TOPLEFT", self.classicPortrait, "TOPLEFT", 0, 0); b:SetPoint("BOTTOMRIGHT", self.classicPortrait, "BOTTOMRIGHT", 0, 0)
		elseif classic then b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", -5, 7); b:SetSize(58, 58)   -- (its place in Classic.lua)
		else
			b:SetPoint("TOPLEFT", self.mark, "TOPLEFT", -3, 3); b:SetPoint("BOTTOMRIGHT", self.mark, "BOTTOMRIGHT", 3, -3)
		end
		if mode == "ring" then
			self:RingGlow(piece)
			if not self.ringMask then mode = "halo" end   -- (no mask: the whole corner would light, so the halo instead)
		end
		local w = b.wash
		w:ClearAllPoints()
		if b.washMasked and w.RemoveMaskTexture then w:RemoveMaskTexture(b.washMask); b.washMasked = nil end
		if mode == "halo" then
			local G = View.CLEAN_ICON_GLOW.halo
			w:SetTexture(View.CLEAN_ICON_GLOW.art)
			w:SetSize(G.size, G.size); w:SetPoint("CENTER", b, "CENTER", 0, 0)
			w:SetVertexColor(G.color[1], G.color[2], G.color[3], G.alpha)
		elseif mode == "wash" then
			w:SetTexture("Interface\\Buttons\\WHITE8X8")
			w:SetAllPoints(b)
			if b.washMask then w:AddMaskTexture(b.washMask); b.washMasked = true end
			w:SetVertexColor(1, 0.92, 0.75, View.CLEAN_ICON_WASH.classic)
		else
			w:SetAllPoints(b)
			w:SetVertexColor(1, 1, 1, 0)   -- (the art itself lights, ring or icon)
		end
		if mode == "icon" then self:IconGlow() end
		b.mode, b.overPortrait = mode, classic
	end
	b:SetFrameLevel((self.frame:GetFrameLevel() or 1) + 20)
end

function View:SyncTools()
	if not self.tools then return end
	self.syncGrp(); self.syncView()
	self:UpdateCleanIcon()   -- (2.1.0-beta1) the bag icon's right-click Clean Up
	self:SyncCleanButtons()
	local sb, sr = ns.SessionWindows()
	if self.btnBags then self.btnBags:SetActive(self.isBank and (ns.ui.bankBagWindows or false) or sb) end
	-- Browsing another character: bag windows show your own bags, so the
	-- bags and reagent buttons are greyed out and explain why.
	-- (1.9.0-beta3, Shweep) and in Global Inventory
	local browsing = (ns.ui.owner or (self.isMain and ns.ui.global)) and not self.isBank
	local gbl = self.isMain and ns.ui.global and true or false
	for _, b in ipairs({ self.btnBags, self.btnReagent }) do
		if b and b.isCount then
			b.baseTip = b.baseTip or b.tip
			View.GlobalOff(b, gbl, b == self.btnReagent and L["Reagent Bag Slot Window"] or L["Bag Windows"], View.GLOBAL_WHY.bagWindows)
			if gbl then
				b.tip = b.baseTip   -- (beta5) its reason is GlobalOff's
			elseif browsing then
				b:Disable(); b:SetAlpha(0.45)
				b.tip = L["Bag windows show your own bags. Switch back to your character to open them."]
			else
				b:Enable(); b:SetAlpha(1)
				b.tip = b.baseTip
			end
		end
	end
	-- (1.9.0-beta4, Shweep) the bag bar's button in Global Inventory: there, greyed out, saying why (its strip stays hidden)
	local bb = self.btnBagBar
	if bb then
		View.GlobalOff(bb, gbl, L["Bag Bar"], View.GLOBAL_WHY.bagBar)
	end
	-- (1.9.0-beta5, Shweep) Merge Stacks and Icons greyed in Global Inventory, saying why
	View.GlobalOff(self.btnMergeIcon, gbl, L["Merge Stacks"], View.GLOBAL_WHY.merge)
	for _, b in ipairs(self.viewSegBtns or {}) do
		View.GlobalOff(b, gbl and b.value == "icons", L["Icons View"], View.GLOBAL_WHY.icons)
	end
	-- (1.9.0-beta17) and By Bag (Global Inventory shows By Bag as By Section)
	for _, b in ipairs(self.grpSegBtns or {}) do
		View.GlobalOff(b, gbl and b.value == "bag", L["By Bag"], View.GLOBAL_WHY.byBag)
	end
	View.GlobalOff(self.btnViewIcon, gbl, L["Icons View"], View.GLOBAL_WHY.icons)
	-- (1.12.4; 2.0.0-beta29) Clean Up: at the bank, the bags and the bank together from either window; the bank's broom
	-- greyed away from it
	if self.btnClean then self.btnClean.tip = ns.atBank and L["Clean Up Bags and Bank"] or L["Clean Up Bags"] end
	local otherBank = self.isBank and self:Owner() ~= nil   -- (2.6.0-beta7, the self-audit: greyed there too)
	View.GlobalOff(self.btnCleanBank, not ns.atBank or otherBank, L["Clean Up Bags and Bank"], (ns.atBank and otherBank) and View.CLEAN_BANK_OTHER or View.CLEAN_BANK_AWAY, false)
	if self.btnReagent then self.btnReagent:SetActive(sr and true or false) end
	self:SyncSortLabel()
	if self.btnGrpMenu then self:SyncGrpMenu() end
	self.btnSort:SetActive(ns:ActiveColSort(self.st, self) ~= nil)   -- (1.12.0-beta7, B6-A1)
	local ids, collapsedSet = self.laneIds or {}, {}
	for _, id in ipairs(self:CollapsedList()) do collapsedSet[id] = true end
	local all = #ids > 0
	for _, id in ipairs(ids) do if not collapsedSet[id] then all = false end end
	self.btnLanes.tex:SetTexture("Interface\\AddOns\\BagSmith\\Media\\" .. (all and "ui-expand.tga" or "ui-collapse.tga"))
	self.btnLanes.tip = all and L["Expand All Sections"] or L["Collapse All Sections"]
	self.btnLanes:SetShown(#ids > 0)
	local T = self.btnLanesTravel
	if T then
		T.tex:SetTexture("Interface\\AddOns\\BagSmith\\Media\\" .. (all and "ui-expand.tga" or "ui-collapse.tga"))
		T.tip = self.btnLanes.tip
		local show = self:TravelOn() and #ids > 0
		if T:IsShown() ~= show then T:SetShown(show); self:PlaceSearch() end
	end
end

-- (1.6.0-beta5, Shweep) The sheet tabs keep to one row in both skins (Classic's hang below the window, where a second
-- row looked broken). They fit first: Classic's tabs trim their padding and overlap a little, like Blizzard's. Tabs that
-- still don't fit fold into a "»" tab whose menu lists them, with New Sheet... at the bottom (the "+" steps aside while
-- anything is folded). The tab you're on always stays in view: if it would fold, it takes the last place that fits.
View.TAB_MORE_W = 30
-- (1.8.0-beta13, Shweep; learned from Guildy) Classic tabs overlap like the game's (14 px, was 2): each tab's frame is
-- this much wider, half on each side, so labels, the row's length and folding stay exactly as they were; the shaded
-- ends of the game's tab art tuck under their neighbors. The row's outer ends are trimmed (Classic.TrimTabEnds).
-- (1.8.0-beta14, Shweep: "the tabs look terrible, regardless of width") Off again: the copied art overlapping its
-- neighbor crowded the labels. Kept at 0 (beta12's layout) while the shading is examined (Classic.TabArtReport).
View.CLASSIC_TAB_EXTRA = 0
function View:TabPlan(widths, avail, current, endRoom, pencilRoom, step, moreLen)
	-- widths: { id, w } in order; endRoom: what the + and the pencil need after the tabs; pencilRoom: the pencil alone
	-- (it stays while folding, for the current custom sheet). Returns the ids shown and the ids folded, each in order.
	-- step: the distance between one tab's right edge and the next one's left (Classic's overlap a little).
	-- (2.0.0-beta3) step and moreLen can be given: icon tabs have their own gap and a smaller "more" button, and on a
	-- side "w" is a tab's height and avail the strip's length.
	step = step or (self.classicApplied and -2 or 2)
	moreLen = moreLen or View.TAB_MORE_W
	local total = 0
	for _, t in ipairs(widths) do total = total + t.w + step end
	if total + endRoom <= avail then
		local all = {}; for _, t in ipairs(widths) do all[#all + 1] = t.id end
		return all, {}
	end
	-- Folding: the "»" tab and the pencil (for the current custom sheet) stay; the + goes into the menu.
	local room = avail - (moreLen + step) - (pencilRoom or 0)
	local shown, folded, x = {}, {}, 0
	for _, t in ipairs(widths) do
		if #folded == 0 and x + t.w + step <= room then shown[#shown + 1] = t; x = x + t.w + step
		else folded[#folded + 1] = t end
	end
	-- the current tab must be in view: it replaces shown tabs from the end until it fits
	local curFolded
	for i, t in ipairs(folded) do if t.id == current then curFolded = i end end
	if curFolded then
		local cur = table.remove(folded, curFolded)
		while #shown > 0 and x + cur.w + step > room do
			local t = table.remove(shown)
			x = x - t.w - step
			table.insert(folded, 1, t)
		end
		shown[#shown + 1] = cur
		-- folded tabs keep their own order
		local order = {}; for i, t in ipairs(widths) do order[t.id] = i end
		table.sort(folded, function(p, q) return order[p.id] < order[q.id] end)
	end
	local s, f = {}, {}
	for _, t in ipairs(shown) do s[#s + 1] = t.id end
	for _, t in ipairs(folded) do f[#f + 1] = t.id end
	return s, f
end
function View:UpdateTabs()
	local db = ns.db
	self.tabMinHeight = nil   -- (2.2.0-beta2) set below while the tabs stand on a side (View:ApplySize keeps to it)
	self.tabAllHeight = nil   -- (2.3.0-beta3) the same, for every tab shown
	-- (2.0.0-beta16) No Tabs: the bar is not drawn at all; shown again, it is laid out afresh below
	if View.TabsHidden() then return self:TabsGone() end
	if self.tabsGone then self.tabsGone = nil; self.tabs:Show() end
	-- (2.0.0-beta4) along the bottom the tabs hang below the window or sit inside it (View.TabsBelow: each look has its
	-- own way until the player picks). (2.0.0-beta26) On a side they stand outside the window, whatever they show.
	-- (2.0.0-beta28) or inside it, in a sidebar beside the items (View.TabsInside: Tab Placement, one for every edge)
	local side = View.TabSide()
	local inside = View.TabsInside(side)
	local below = (not side) and View.TabsBelow(self.classicApplied) or false
	-- (2.0.0-beta28) folded to the handle or put out of sight: Collapsible Tabs, Hide Tabs in Travel Mode (View:TabsAway)
	local away, collapsible = self:TabsAway(side, below, inside)
	local hidden = {}
	-- (1.9.0-beta6, Shweep: Global Sheets) Global Inventory's own tabs: the built-in ones, its own choice and order
	local G = self.isMain and ns.ui.global and ns.Inventory and ns.Inventory:Settings()
	for _, t in ipairs(G and G.hiddenTabs or (self.isBank and db.bankHiddenTabs or db.hiddenTabs)) do hidden[t] = true end
	-- No equipment sets on this client: no Gear Sets tab.
	if not (ns.GearSets and ns.GearSets:Available()) then hidden.GearSets = true end
	if self.isBank or (self.isMain and (ns.ui.global or ns.ui.owner)) then hidden.Recent = true end   -- (issue #35) your bags, this session
	-- (1.9.0-beta5, Shweep: "Can we show Gear Sets tab just disabled?") in Global Inventory: shown, greyed (beta4 hid it)
	local gbl = self.isMain and ns.ui.global and true or false
	local order = G and G.tabOrder or (self.isBank and db.bankTabOrder or db.tabOrder)
	self.tabMeasure = self.tabMeasure or self.tabs:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	local widths, labels = {}, {}
	for _, id in ipairs(order) do
		if not hidden[id] then
			labels[id] = ns.TAB_LABEL[id] or id
			widths[#widths + 1] = { id = id, w = 0 }
		end
	end
	-- (2.0.0-beta27) on a side, names make the strip as wide as they need (View:TabNameW), worked out before the bar is
	-- placed: its width, the window's hold on the screen and the windows that open beside all follow it
	-- (2.0.0-beta41) the framed buttons inside have the art's rim too
	self.tabNameW = (side and View.TabKind() ~= "icons") and self:TabNameW(widths, labels, (self.classicApplied and (not inside or View.FramedOK())) and true or false) or nil
	self:PlaceTabs(side, below, inside, away, collapsible)
	self:TabHandle(collapsible and (side or "bottom") or nil, away == "fold")
	if away then self.tabs:Hide(); return end
	self.tabs:Show()
	-- Plus: new sheet from the Filter panel. Pencil: edit the selected custom sheet.
	if not self.tabAdd then
		self.tabAdd = iconButton(self.tabs, "Interface\\AddOns\\BagSmith\\Media\\ui-plus.tga", L["New tab: save a search and its filters as a tab of your own"], function() ns.Popups:OpenFilters(self, "new") end)
		self.tabAdd.tex:SetSize(12, 12)
		self.tabEdit = iconButton(self.tabs, "Interface\\AddOns\\BagSmith\\Media\\ui-pencil.tga", L["Edit this tab: rename, change its filters, or delete it"], function() ns.Popups:OpenFilters(self, "edit", self.st.sheet) end)
		self.tabEdit.tex:SetSize(13, 13)
	end
	-- (1.6.0-beta5) the "»" button: the tabs that don't fit, and New Sheet... (2.0.0-beta26) One for every kind of tab:
	-- the small one icon tabs had since beta3 (View:LayoutTabs), its menu View:TabMoreMenu; tabMoreI is its other name.
	if not self.tabMore then
		self.tabMore = iconButton(self.tabs, "Interface\\AddOns\\BagSmith\\Media\\ui-chev-right.tga", L["More Tabs"], function(b) self:TabMoreMenu(b) end)
		self.tabMore.tipSub = L["The tabs that don't fit, and New Tab..."]
		self.tabMoreI = self.tabMore
	end
	-- (2.0.0-beta3) icon tabs were laid out by themselves, along the bottom or down a side. (2.0.0-beta26, Shweep: "the new
	-- tabs we have for icons, I want to use that with names if on left, right, or bottom for classic"; and of Modern, "be
	-- nice to bring them also to bottom, so it's consistent for icons or words") Every tab is now: names, icons, or both.
	-- Until beta26 a tab with a name wore the game's tab art below the window in Classic (its button art inside), and
	-- stood along the bottom only.
	return self:LayoutTabs(View.TabKind(), widths, labels, side, G, gbl, below, inside)
end

-- (1.8.0-beta5) The Bags button's tooltip: free slots in ordinary bags, then each kind of special bag (its name in its
-- indicator color).
-- (beta10 feedback, Shweep: "not seeing that") Always shown, not only with special bags: the general slots, the
-- reagent bag's when there is one, then each special bag's.
function View:FreeTip()
	-- (1.9.0-beta4) Global Inventory: each character's free slots, then the total
	if self.isMain and ns.ui.global and ns.Inventory then
		local free, total, list = ns.Inventory:FreeSlots(ns.Inventory:Settings().allRealms)
		return function(tt, help)
			if help then tt:AddLine(" ") end
			if help then tt:AddLine(L["Free slots"], 1, 0.82, 0) else ns.TipText(tt, L["Free slots"], 1, 0.82, 0) end
			for _, c in ipairs(list) do
				local r, g, b = ns.ClassColor(c.class)
				tt:AddDoubleLine(ns.Inventory.ClassIcon(c.class) .. (c.name or "?"), ("%d / %d"):format(c.free, c.total), r, g, b, 1, 1, 1)
			end
			tt:AddDoubleLine(L["Total"], ("%d / %d"):format(free, total), 1, 0.82, 0, 1, 1, 1)
		end
	end
	local special = self.freeSpecial or {}
	local g = self.freeGeneral
	if not g then return nil end
	local reagent = self.freeReagent
	return function(tt, help)
		if help then tt:AddLine(" ") end
		if help then tt:AddLine(L["Free slots"], 1, 0.82, 0) else ns.TipText(tt, L["Free slots"], 1, 0.82, 0) end
		tt:AddDoubleLine(L["Bags (anything fits)"], ("%d / %d"):format(g[1], g[2]), 1, 1, 1, 1, 1, 1)
		if reagent then
			local r, gg, b = ns:BagKindColor("reagent")
			tt:AddDoubleLine(ns:BagKindName("reagent"), ("%d / %d"):format(reagent[1], reagent[2]), r, gg, b, 1, 1, 1)
		end
		for _, k in ipairs(ns:BagKindsSorted()) do   -- (beta7 feedback) alphabetical, as in Settings
			local v = special[k.key]
			if v then
				local r, gg, b = ns:BagKindColor(k.key)
				tt:AddDoubleLine(ns:BagKindName(k.key), ("%d / %d"):format(v.free, v.total), r, gg, b, 1, 1, 1)
			end
		end
	end
end

-- (1.9.0-beta8) The footer's frame for the skin and Footer Text Size: taller as its text grows (the tabs above move up
-- with it), and in Modern its contents 6 px lower, the line and tabs where they were. Classic keeps it as built (its
-- gold bar hangs from the footer; its tabs from the window).
function View:LayoutFooter()
	local footer = self.footer
	if not footer then return end
	local h = ns.Fonts and ns.Fonts:FooterGrow(FOOTER_H) or FOOTER_H
	local drop = self.classicApplied and 0 or FOOTER_DROP
	-- (2.0.0-beta29) higher while the handle is along the bottom, so the open handle has its full depth under it
	-- (beta30: by skin, Modern's more, as Shweep asked: "on bottom in modern especially it could use a bit more breathing space")
	local lift = (self.tabsHandleAt == "bottom") and View.TAB_HANDLE.lift[self.classicApplied and "classic" or "modern"] or 0
	local key = h .. ":" .. drop .. ":" .. lift
	if self.footerKey ~= key then
		self.footerKey = key
		footer:ClearAllPoints()
		footer:SetPoint("BOTTOMLEFT", PAD, PAD - drop + lift); footer:SetPoint("BOTTOMRIGHT", -PAD, PAD - drop + lift)   -- (as built: to its parent)
		footer:SetHeight(h)
		footer.line:ClearAllPoints()
		footer.line:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, drop); footer.line:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, drop)
		if self.tabs and not self.classicApplied then
			self.tabs:ClearAllPoints()
			self.tabs:SetPoint("BOTTOMLEFT", PAD, PAD + h + 2); self.tabs:SetPoint("BOTTOMRIGHT", -PAD, PAD + h + 2)
		end
	end
	local bh = ns.Fonts and ns.Fonts:FooterGrow(20) or 20
	for _, b in ipairs({ self.btnBags or false, self.btnReagent or false, self.btnBagBar or false }) do
		if b and b:GetHeight() ~= bh then b:SetHeight(bh) end
	end
end

function View:UpdateFooter(bagInfo)
	self:LayoutFooter()
	-- Footer-only updates (money, currency) pass no bag details: reuse the last
	-- full refresh's, so saved free-slot counts don't drop to 0/0.
	if bagInfo then self.footerBagInfo = bagInfo else bagInfo = self.footerBagInfo end
	local s = Skins:Current()
	local owner = self:Owner()   -- (2.6.0-beta4)
	local gold = owner and (BagSmithDB.cache[owner] and BagSmithDB.cache[owner].gold or 0) or GetMoney()
	-- (1.9.0-beta4) Global Inventory: this ruleset's gold (every ruleset's with Other Rulesets)
	local global = self.isMain and ns.ui.global and ns.Inventory
	if global then gold = select(2, ns.Inventory:Gold(ns.Inventory:Settings().allRealms)) end
	self.moneyText:SetText(GetMoneyString(gold or 0, true))

	-- Free slots. (1.8.0-beta5) Special bags (a quiver, a herb bag, ...) count apart: the number is the slots anything
	-- fits in, and the Bags button's tooltip lists the rest by kind. Saved data (another character, the bank away from
	-- it) carries each bag's kind from 1.8.0 on; older saves count every bag as general until that character logs in.
	local free, total, rfree, rtotal, special = 0, 0, 0, 0, nil
	local function addSpecial(kind, f, t)
		special = special or {}
		local k = special[kind] or { free = 0, total = 0 }
		k.free, k.total = k.free + (f or 0), k.total + (t or 0)
		special[kind] = k
	end
	-- (2.6.0-beta1) a saved bag that isn't what it should be counts as none, never stops the window
	local function num(v) return tonumber(v) or 0 end
	if owner then
		for bag, info in pairs(bagInfo or {}) do
			if type(info) ~= "table" then -- (nothing to count)
			elseif info.reagent then rfree, rtotal = rfree + num(info.free), rtotal + num(info.size)
			elseif bag ~= ns.KEYRING and info.kind and ns.BAG_KIND[info.kind] then addSpecial(info.kind, num(info.free), num(info.size))
			elseif bag ~= ns.KEYRING then free, total = free + num(info.free), total + num(info.size) end
		end
	elseif (self.isMain and self.st.sheet == "Bank") or (self.isBank and not ns.atBank) then
		for _, info in pairs(bagInfo or {}) do
			if type(info) ~= "table" then -- (nothing to count)
			elseif info.kind and ns.BAG_KIND[info.kind] then addSpecial(info.kind, num(info.free), num(info.size))
			else free, total = free + num(info.free), total + num(info.size) end
		end
	else
		free, total, rfree, rtotal, special = ns:FreeSlots(self.kind == "main" and self.st.sheet ~= "Bank" and ns.BAGS or self:Bags())
	end
	if (self.isMain and self.st.sheet == "Bank") or self.isBank then rtotal = 0 end
	-- (1.9.0-beta4) Global Inventory: your characters' free slots together (as Bag Slot Count counts them)
	if global then
		free, total = ns.Inventory:FreeSlots(ns.Inventory:Settings().allRealms)
		rfree, rtotal, special = 0, 0, nil
	end
	self.freeSpecial = special
	self.freeReagent = rtotal > 0 and { rfree, rtotal } or nil   -- (beta11) for the tooltip
	-- A window showing only the reagent bag reports the reagent slots; one showing only special bags, theirs.
	if total == 0 and rtotal > 0 then free, total = rfree, rtotal
	elseif total == 0 and special then
		for _, k in pairs(special) do free, total = free + k.free, total + k.total end
		special, self.freeSpecial = nil, nil
	end
	-- (1.9.0-beta1, Shweep) Bag Slot Count: All Free Slots counts the special bags' room in the number too (the tooltip
	-- still lists it by kind, and there's no "+")
	local plus = special ~= nil
	if special and ns.db and ns.db.bagSlotCount == "all" then
		for _, k in pairs(special) do free, total = free + k.free, total + k.total end
		plus = false
	end
	self.freeGeneral = { free, total }
	local txt = ("%d / %d"):format(free, total)
	if free <= 0 then txt = "|cfff09595" .. txt .. "|r" elseif free <= 4 then txt = "|cfffac775" .. txt .. "|r" end
	-- a quiet "+": there's more room in special bags (the tooltip says where)
	if plus and not self.titleCount then txt = txt .. " |cff9d9d9d+|r" end
	if self.titleCount then
		self.titleCount:SetText(txt)
		self.titleCount:SetTextColor(Skins:Color("muted"))
		return
	end
	self.freeText:SetText(txt)
	-- (2.2.0-beta1) Hide the Free Slot Counts: both count buttons go (the text in them is still kept up to date)
	local countsHidden = View.CountsHidden()
	if self.reagentText then
		local showR = rtotal > 0 and self.st.sheet ~= "Bank" and not owner and not countsHidden
		local r = ("%d / %d"):format(rfree, rtotal)
		if rfree <= 0 then r = "|cfff09595" .. r .. "|r" elseif rfree <= 1 then r = "|cfffac775" .. r .. "|r" end
		self.reagentText:SetText(r)
		self.btnReagent:SetShown(showR)
		self.btnReagent:Fit()
	end
	if self.btnBags then self.btnBags:Fit(); self.btnBags:SetShown(not countsHidden) end
	-- The bag strip's button sits just left of the counts (not on the Bank sheet; since 2.6.0-beta1 while browsing
	-- another character too, for their bags, to look at).
	-- (2.2.0-beta1) with the counts hidden, where they were; and not at all with Hide the Bag Bar Button
	if self.btnBagBar then
		local b = self.btnBagBar
		b:ClearAllPoints()
		if countsHidden then
			b:SetPoint("RIGHT", self.footer, "RIGHT", self.big and -18 or -2, 0)
		else
			local left = (self.btnReagent and self.btnReagent:IsShown()) and self.btnReagent or self.btnBags
			b:SetPoint("RIGHT", left, "LEFT", -6, 0)
		end
		b:SetShown(not View.BagBarBtnHidden())   -- (2.6.0-beta1: and another character's; 2.6.0-beta2: on the Bank tab too)
		b:SetActive(ns.db.bagBar and true or false)
		self:ColorBagBarButton()
	end
	-- Favorite currencies, as many as fit between money and free text.
	if not self.isMain then return end
	local favs = ns.Currency:Favorites(owner)
	-- Favorites may run up to 12 px short of the count buttons on the right
	-- (the resize grip's room, the bags button, the reagent button).
	local right = (self.big and 18 or 2) + (self.btnBags and (self.btnBags:IsShown() and self.btnBags:GetWidth() or 0) or self.freeText:GetStringWidth())
		+ ((self.btnReagent and self.btnReagent:IsShown()) and (self.btnReagent:GetWidth() + 6) or 0)
		+ ((self.btnBagBar and self.btnBagBar:IsShown()) and (self.btnBagBar:GetWidth() + 6) or 0)
	local avail = self.footer:GetWidth() - right - 12
	-- Favorites start a clear step after the gold, then each icon+count pair keeps 12px from the next.
	local x = MONEY_X + self.moneyText:GetStringWidth() + 20
	local full = false   -- once one doesn't fit, the rest go into "+N" too, so favorites stay in order
	local shownCount = 0
	for i, e in ipairs(favs) do
		local chip = self.favChips[i]
		if not chip then
			chip = CreateFrame("Button", nil, self.footer)
			chip:SetHeight(18)
			chip.icon = chip:CreateTexture(nil, "ARTWORK"); chip.icon:SetSize(14, 14); chip.icon:SetPoint("LEFT")
			chip.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			chip.text = fontString(chip, footerFont()); chip.text:SetPoint("LEFT", chip.icon, "RIGHT", 4, 0)
			chip:SetScript("OnClick", function() ns.Drawer:Toggle() end)
			-- (1.9.0-beta18, Shweep: "when pinned the tool tip doesn't give any info on per player counts") in Global
			-- Inventory each character's count and the total, as the drawer's tooltip; in your bags, your count
			chip:SetScript("OnEnter", function(c)
				if not ns.TooltipsOK() then return end
				GameTooltip:SetOwner(c, "ANCHOR_TOP")
				-- (1.9.1-beta1, Shweep) in your own bags too: who has how many on this ruleset, when anyone else has it
				local per, total = c.per, c.total
				if not (per and #per > 0) and ns.Currency and ns.Currency.Breakdown then per, total = ns.Currency:Breakdown(c.key) end
				if per and #per > 0 then
					GameTooltip:AddDoubleLine(c.name or "", L["Total: %d"]:format(total or 0), 1, 0.82, 0, 0.55, 0.78, 1)
					for _, p in ipairs(per) do
						local cr, cg, cb = ns.ClassColor(p.class)
						GameTooltip:AddDoubleLine((ns.Inventory and ns.Inventory.ClassIcon(p.class) or "") .. (p.name or "?"), tostring(p.count), cr, cg, cb, 1, 1, 1)
					end
				else
					GameTooltip:AddDoubleLine(c.name or "", tostring(c.total or 0), 1, 0.82, 0, 1, 1, 1)
				end
				GameTooltip:Show()
			end)
			chip:SetScript("OnLeave", function() GameTooltip:Hide() end)
			hoverWash(chip, 0)
			self.favChips[i] = chip
		end
		chip.icon:SetTexture(e.icon)
		chip:SetHeight(ns.Fonts and ns.Fonts:FooterGrow(18) or 18)   -- (beta8) Footer Text Size
		chip.text:SetText(BreakUpLargeNumbers and BreakUpLargeNumbers(e.count) or e.count)
		chip.name, chip.key = e.name, e.key
		chip.per, chip.total = e.per, e.count   -- (beta18) for its tooltip
		local w = 18 + chip.text:GetStringWidth()
		if full or x + w > avail then chip:Hide(); full = true else
			chip:SetWidth(w); chip:ClearAllPoints(); chip:SetPoint("LEFT", self.footer, "LEFT", x, 0); chip:Show()
			x = x + w + 12; shownCount = shownCount + 1
		end
	end
	for j = #favs + 1, #self.favChips do self.favChips[j]:Hide() end
	if #favs > shownCount then
		-- The "+N" chip needs room too; drop the last visible currency if it does not fit.
		if not self.favMore then
			self.favMore = textButton(self.footer, "", 34, function() ns.Drawer:Toggle() end)
			self.favMore.label:SetFontObject(footerFont())   -- (beta8)
			self.favMore.tip = L["More pinned currencies: open the currency drawer"]
		end
		while shownCount > 0 and x + 34 > avail do
			local last = self.favChips[shownCount]
			x = x - (last:GetWidth() + 12)
			last:Hide()
			shownCount = shownCount - 1
		end
		self.favMore:SetHeight(ns.Fonts and ns.Fonts:FooterGrow(18) or 18)
		self.favMore.label:SetText("+" .. (#favs - shownCount))
		-- (1.6.0) only where it fits: in a narrow window it never covers the buttons on the right (the wallet in the
		-- title row still opens every currency)
		if x + 34 <= avail then
			self.favMore:ClearAllPoints(); self.favMore:SetPoint("LEFT", self.footer, "LEFT", x, 0); self.favMore:Show()
		else self.favMore:Hide() end
	elseif self.favMore then self.favMore:Hide() end
	self.favShown = shownCount
end

------------------------------------------------------------------------
-- Actions
------------------------------------------------------------------------
-- (1.9.0-beta2) Global Inventory on or off. On: another character's view and Travel Mode step aside, a saved-bank or
-- Gear Sets tab goes to All, and the search starts empty and focused. Off (the globe again, or closing the window):
-- the tab, the search and the scroll come back as they were.
-- (2.5.0-beta25, Shweep on beta24: "anything we can do to make sure you know it is loading") The globe: Global Inventory
-- reads every character's items and draws a row for each, all in one go, so a line over the list says it's loading,
-- and the list comes the next frame (the game draws the line first). Leaving it is quick: at once.
View.GLOBAL_LOADING = L["Loading Global Inventory..."]
function View:ShowLoading(on)
	local host = self.scroll or self.frame
	if not host then return end
	local cover = self.loadingCover
	if on and not cover then
		cover = CreateFrame("Frame", nil, self.frame)
		cover:SetAllPoints(host)
		cover.bg = cover:CreateTexture(nil, "BACKGROUND")
		cover.bg:SetAllPoints(cover)
		cover.bg:SetColorTexture(0, 0, 0, 0.55)
		cover.text = cover:CreateFontString(nil, "OVERLAY", ns.Fonts and ns.Fonts:Name("GameFontHighlight") or "GameFontHighlight")
		cover.text:SetPoint("CENTER", cover, "CENTER", 0, 0)
		cover.text:SetText(View.GLOBAL_LOADING)
		cover:EnableMouse(true)   -- (the list under it waits)
		self.loadingCover = cover
	end
	if not cover then return end
	if on then
		cover:SetFrameLevel((host.GetFrameLevel and host:GetFrameLevel() or 1) + 40)
		cover:Show()
	else
		cover:Hide()
	end
end
function View:ToggleGlobal()
	if ns.ui.global or not (self.isMain and C_Timer and C_Timer.After) then return self:SetGlobal(not ns.ui.global) end
	if self.globalPending then return end
	self.globalPending = true
	self:ShowLoading(true)
	C_Timer.After(0, function()
		self.globalPending = nil
		if self.frame:IsShown() then self:SetGlobal(true) end
		self:ShowLoading(false)
	end)
end
function View:SetGlobal(on)
	if not self.isMain then return end
	on = on and true or false
	if on == (ns.ui.global == true) then return end
	if on then
		self.globalSaved = { sheet = self.st.sheet, text = self.st.filters and self.st.filters.text or "",
			scroll = self.scroll and self.scroll:GetVerticalScroll() or 0 }
		if ns.ui.owner then self:SetOwner(nil) end
		ns.ui.global = true
		ns.ui.travelHold.global = true
		-- (1.9.0-beta6) a custom sheet, or a tab hidden in Global Inventory, goes to All too; a custom sheet's filters are
		-- set aside with it and come back on leaving
		local G = ns.Inventory and ns.Inventory:Settings()
		if not ns.TAB_LABEL[self.st.sheet] then self.globalSaved.filters = self.st.filters; self.st.filters = ns.EmptyFilters() end
		if self.st.sheet == "Bank" or self.st.sheet == "GearSets" or self.st.sheet == "Recent" or not ns.TAB_LABEL[self.st.sheet]
			or (G and ns.IndexOf(G.hiddenTabs, self.st.sheet)) then self.st.sheet = "All" end
		if self.st.filters then self.st.filters.text = "" end
		if self.search then self.search:SetText("") end
		self:FreshLayout()
		ns:SafelyIf(self:CombatLocked(), "globalsize:" .. self.name, function() self:ApplySize() end)   -- (beta13) its own size (after combat, in it, where the window is protected; 2.3.0-beta5)
		if self.ScheduleListPlaced then self:ScheduleListPlaced("Global Inventory") end   -- (beta16) see View:EnsureListPlaced
		ns:ApplyTravel(); ns:RefreshViews(true)
		if self.search and self.search.SetFocus and self.frame:IsShown() then self.search:SetFocus() end
	else
		ns.ui.global = nil
		ns.ui.globalOpen = nil   -- (beta3) the accordion starts closed next time
		ns.ui.travelHold.global = nil
		local s = self.globalSaved or {}
		self.globalSaved = nil
		if s.sheet then self.st.sheet = s.sheet end
		if s.filters then self.st.filters = s.filters end
		if self.st.filters then self.st.filters.text = s.text or "" end
		if self.search then self.search:SetText(s.text or ""); if self.search.ClearFocus then self.search:ClearFocus() end end
		self:FreshLayout()
		ns:SafelyIf(self:CombatLocked(), "globalsize:" .. self.name, function() self:ApplySize() end)   -- (beta13) back to your size
		-- (1.9.0-beta16, Shweep: "Closing Global Inventory has the same problem now ... only impact classic") the size
		-- and the view change with the window open, where the opening's checks don't run: run them now
		if self.ScheduleListPlaced then self:ScheduleListPlaced("Global Inventory closed") end
		ns:ApplyTravel(); ns:RefreshViews(true)
		if self.scroll and s.scroll then self.scroll:SetVerticalScroll(s.scroll) end
	end
	if self.btnGlobal and self.btnGlobal.SetActive then self.btnGlobal:SetActive(ns.ui.global == true) end
	self:UpdateTitle()
end

-- (2.0.0-beta3) Where the tabs stand: nil along the bottom (as always), or "left" / "right" (Settings > Style >
-- Sheet Tabs; one choice for the bags, the bank and Global Inventory). On a side the tabs are always icons.
-- (2.0.0-beta4, Shweep: "will we disable left and right if that is selected and force it back to Bottom?") Only icon
-- tabs stand on a side: with names on the tabs they are along the bottom, whatever tabPosition holds.
-- (2.0.0-beta26, Shweep: "maybe we do allow for side tabs with names") Names stand on a side too: any tabs may.
function View.TabSide()
	local db = ns.db
	if db and db.tabsHidden then return nil end   -- (2.0.0-beta16) no tabs: nothing stands on a side
	local p = db and db.tabPosition
	return (p == "left" or p == "right") and p or nil
end
-- (2.0.0-beta26) What a tab shows: "text" (Names), "both" (Icons and Names: the icon before the name) or "icons".
function View.TabKind()
	local k = ns.db and ns.db.tabStyle
	return (k == "icons" or k == "both") and k or "text"
end
-- (2.0.0-beta16, Shweep, of a player's ask: "an option to have no tabs (hide tabs) - meaning it is just the all tab and
-- no \"+\" tab either") Tab Type's third choice, No Tabs (db.tabsHidden): the bags, the bank and Global Inventory draw
-- no tab bar at all, no plus and no pencil. What the tabs showed and where they stood (tabStyle, tabPosition) are kept
-- as they were, so showing them again brings back what was there. A window shows All; the header's Gear Sets and
-- Bank buttons still open those two views (his: "Gear Sets and Bank would still \"open\" if their icons are clicked
-- in header"), and a second click on either is the way back to All. Global Inventory follows the same choice (his:
-- "it could not hurt to just listen to the setting and hide the tabs if the profile is set to hide them").
function View.TabsHidden() return ns.db ~= nil and ns.db.tabsHidden == true end
-- the views a window can still be on with no tabs to pick from: All, and the two the bags' header opens (the bank's
-- window has no tab of either name)
function View.SheetWithoutTabs(sheet)
	return sheet == nil or sheet == "All" or sheet == "GearSets" or sheet == "Bank"
end
function View:TabsGone()
	self:PlaceTabs(nil, true)   -- nothing on a side, nothing kept clear of the screen's edge, and the list ends at the footer
	self.tabs:Hide()
	self:TabHandle(nil)
	self.tabsGone = true
end
-- (2.0.0-beta10, Shweep: "when DE helper opens on side it doesn't respect tabs being on that side and move more to
-- accommodate them") How far this window's tabs reach past its left or right edge, in the window's own units: their
-- strip's width while they stand on that side, 0 otherwise. Whatever opens beside the window starts past them: the
-- Currency Drawer (since 2.0.0-beta4), and since this beta the Disenchant Helper, the What's New card and the
-- individual bag windows' first places.
function View:TabsPast(side)
	if not (side and self.tabsSide == side) or self.tabsAway then return 0 end   -- (beta28: not while folded away)
	return (self.tabs and self.tabs.GetWidth and self.tabs:GetWidth()) or 0
end
-- whether the windows' tabs show icons right now: Icons, or (beta26) Icons and Names (beta3 also said yes for tabs on a
-- side, which needed icons from beta4 to beta25)
if ns.TabIcons then
	function ns.TabIcons:On() return ns.db ~= nil and (ns.db.tabStyle == "icons" or ns.db.tabStyle == "both") end   -- (beta26: both)
end
-- (2.0.0-beta4, Shweep: "for classic and modern we could allow for tabs below or inside as another setting that is
-- only for bottom") Along the bottom, whether the tabs hang below the window (true) or sit inside it above the footer.
-- "auto", the default, is the look's own way: Classic below, Modern inside.
function View.TabsBelow(classic)
	local v = ns.db and ns.db.tabBottom
	if v == "below" then return true elseif v == "inside" then return false end
	return classic and true or false
end
-- (2.0.0-beta28, Shweep: "I like the one setting idea") On a side, Tab Placement's Inside puts the tabs in a sidebar
-- inside the window, under the toolbar and beside the items, set off by a line (his "clear structural divider from the
-- bag window"); anything else, outside. Until beta28 a side was always outside.
function View.TabsInside(side)
	return (side ~= nil and ns.db ~= nil and ns.db.tabBottom == "inside") and true or false
end
View.TAB_SIDEBAR = { gap = 6, lane = PAD - 6 }   -- the room each side of the sidebar's divider (the divider itself 1 px); lane: beta29, View:BarLane
-- (2.0.0-beta28) Where the tabs are while folded away. Collapsible Tabs (tabs outside the window only, his "only need
-- collapse if they are outside the window"): a handle where they meet the window folds them away and brings them back
-- (tabsFolded). Hide Tabs in Travel Mode, while Travel Mode is on: with the handle, folded to it until it is clicked
-- (ns.ui.tabsTravelShown, for this spell of Travel Mode only); without it, out of sight; inside the window, hidden, the
-- items taking the room. Returns "fold" (the handle shows), "hide" (nothing shows) or nil, and whether there is a handle.
function View:TabsAway(side, below, inside)
	local db = ns.db
	local outside = ((side ~= nil and not inside) or below) and true or false
	local collapsible = (db.tabsCollapsible and outside) and true or false
	if db.tabsTravelHide and self:TravelOn() then
		if collapsible then return (not ns.ui.tabsTravelShown) and "fold" or nil, true end
		return "hide", false
	end
	return (collapsible and db.tabsFolded) and "fold" or nil, collapsible
end
-- (2.0.0-beta31, Shweep: "I do think we should not set hide tabs in travel mode as a default") Turning on Collapsible
-- Tabs leaves Hide Tabs in Travel Mode as it is (beta28 turned it on with it, his "yes" then); it is off until a player
-- turns it on.
-- The handle's click: in Travel Mode with Hide Tabs in Travel Mode, for this spell of it; otherwise saved.
function View:ToggleTabsFold()
	if ns.db.tabsTravelHide and self:TravelOn() then
		ns.ui.tabsTravelShown = not ns.ui.tabsTravelShown
		self:UpdateTabs()
	else
		ns:Set("tabsFolded", not ns.db.tabsFolded)
	end
end
-- (2.0.0-beta28, Shweep: "did you see how my collapsible was built into the frame of the window?") The handle: on the
-- window's edge where the tabs meet it, always there while Collapsible Tabs is on. Open, it points the way the tabs go;
-- folded, it points back. where: "left", "right", "bottom", or nil for none.
-- (2.0.0-beta29, Shweep on beta28 in the game: "collapsing graphic looks terrible, is not always centered on it's edge,
-- looks modern in classic and doesn't meld into the frame well at all in either - this is not how I showed it ideally
-- looking") Drawn to his mockup now: the window's own edge bends out of its line into a six-sided tab with a solid
-- arrow inside, in each skin's own edge (Modern's light line and dark line; Classic's gold metal, drawn above the
-- frame's art, which covered the old one). Folded, the edge bends out of the window; open, into it, pointing at the
-- tabs. Centered on the edge's line, half way along the window's edge (a side's middle is the window's, not the
-- strip's; his "no way to be middle for bottom?": the bottom's is the middle of the bottom edge, and the tab bar no
-- longer stops short of it). The art is new files (tools/generate_tab_handle.py): a game running when the update came
-- sees them only after a restart, and until then the handle keeps beta28's look rather than vanish.
-- (2.0.0-beta30, Shweep on beta29: "can we improve how the collapsible handle looks so that it feels more like an
-- extension of the frame rather than layered on top of it? including it being a bit thicker framed so it matches in
-- each theme") Drawn anew, as his own mockup had it: the frame's own edge, in each skin's colors and thickness (measured
-- on his beta29 shots), bends out of its line and back round a six-sided button set into the bend; nothing laid over
-- the frame past the window's bounds. Open, the edge bends into the window and the button sits in the notch; folded, it
-- bends out and the button sits in the bump. ("also looks like on bottom in modern especially it could use a bit more
-- breathing space": the footer higher and the list further from the handle's side, for the deeper, thicker edge.)
--   long: the tab along the edge; deep: how far the edge bends; button: the button's depth (the arrow at its middle);
--   line: how far inside the window's bounds each skin's edge begins (its outer side); edge: how thick each skin's edge
--   is; art: the files' size (UI units), the edge's outer side art.line in from their outside end; step: how much
--   further the list and its column headers sit from the edge the handle is on; lift: how much higher the footer sits
--   while the handle is along the bottom. The art's numbers are tools/generate_tab_handle.py's.
View.TAB_HANDLE = { long = 46, deep = 9.5, button = 8, arrow = 8, line = { modern = 2.4, classic = 0 },
	edge = { modern = 2.76, classic = 7.59 }, art = { long = 64, across = 32, line = 12 },
	step = { modern = 4, classic = 6 }, lift = { modern = 10, classic = 9 } }
View.TAB_HANDLE_MEDIA = "Interface\\AddOns\\BagSmith\\Media\\ui-tabhandle-"
-- The handle's place on the frame, for a distance outward from the window's bounds (out) at the edge's middle.
local function handlePoint(where, out)
	if where == "left" then return "LEFT", -out, 0
	elseif where == "right" then return "RIGHT", out, 0 end
	return "BOTTOM", 0, -out
end
function View:TabHandle(where, folded)
	local h = self.tabHandle
	if not where then if h then h:Hide() end self.tabsHandleAt = nil return end
	local f = self.frame
	if not h then
		h = CreateFrame("Button", nil, f)
		h.art = h:CreateTexture(nil, "ARTWORK")
		h.arrow = h:CreateTexture(nil, "OVERLAY")
		-- (beta28's look, kept for a game that has not seen the new files yet)
		h.fill = h:CreateTexture(nil, "BACKGROUND")
		h.fill:SetAllPoints(h); h.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
		h.edge = {}
		for k = 1, 4 do local e = h:CreateTexture(nil, "BORDER"); e:SetTexture("Interface\\Buttons\\WHITE8X8"); h.edge[k] = e end
		h.edge[1]:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0); h.edge[1]:SetPoint("TOPRIGHT", h, "TOPRIGHT", 0, 0); h.edge[1]:SetHeight(1)
		h.edge[2]:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 0); h.edge[2]:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 0); h.edge[2]:SetHeight(1)
		h.edge[3]:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0); h.edge[3]:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 0); h.edge[3]:SetWidth(1)
		h.edge[4]:SetPoint("TOPRIGHT", h, "TOPRIGHT", 0, 0); h.edge[4]:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 0); h.edge[4]:SetWidth(1)
		h:SetScript("OnClick", function() self:ToggleTabsFold() end)
		h:SetScript("OnEnter", function(btn)
			btn.hover = true; View.PaintTabHandle(btn)
			if ns.HelpTipsOK() then
				GameTooltip:SetOwner(btn, "ANCHOR_TOP")
				ns.TipText(GameTooltip, btn.folded and L["Show Tabs"] or L["Collapse Tabs"])   -- (beta31: "collapse", his word; was "Fold Tabs Away")
				GameTooltip:Show()
			end
		end)
		h:SetScript("OnLeave", function(btn) btn.hover = false; View.PaintTabHandle(btn); GameTooltip:Hide() end)
		self.tabHandle = h
	end
	local classic = self.classicApplied and true or false
	-- over the window's own edge; in Classic over the frame's art too, which is a frame of its own above the window's
	local level = (f.GetFrameLevel and f:GetFrameLevel() or 0) + 20
	if classic and self.classicChrome and ns.Classic and ns.Classic.TopLevel then level = math.max(level, ns.Classic.TopLevel(self.classicChrome) + 2) end
	if h.SetFrameLevel then h:SetFrameLevel(level) end
	local H = View.TAB_HANDLE
	local skin = classic and "classic" or "modern"
	local line = H.line[skin]
	local way = folded and "out" or "in"
	local side = where ~= "bottom"
	-- the button's middle, inward from the edge's outer side: open, half the button's depth in; folded, the button ends
	-- where the edge's inner side was
	local mid = folded and (H.edge[skin] - H.button / 2) or (H.button / 2)
	-- the clicks: the button and a little round it
	local across = H.deep + 5
	if side then h:SetSize(across, H.long) else h:SetSize(H.long, across) end
	h:ClearAllPoints()
	local p, x, y = handlePoint(where, -(line + mid))
	h:SetPoint("CENTER", f, p, x, y)
	-- the art: its edge's outer side on the window's, its middle art.line from its outside end
	h.art:ClearAllPoints()
	p, x, y = handlePoint(where, -(line + H.art.across / 2 - H.art.line))
	h.art:SetPoint("CENTER", f, p, x, y)
	if side then h.art:SetSize(H.art.across, H.art.long) else h.art:SetSize(H.art.long, H.art.across) end
	local file = View.TabHandleFile(skin, way, side and "v" or "h")
	local seen = h.art:SetTexture(file) ~= false
	h.art:SetTexCoord(where == "right" and 1 or 0, where == "right" and 0 or 1, 0, 1)   -- (the right edge: the left's, turned over)
	-- the arrow: the way the tabs go while open (left, right or down), back toward the window while folded
	local dir = side and where or "down"
	if folded then dir = (dir == "left" and "right") or (dir == "right" and "left") or "up" end
	h.dir, h.folded, h.where, h.skin = dir, folded and true or false, where, skin
	h.arrow:ClearAllPoints()
	if seen then
		p, x, y = handlePoint(where, -(line + mid))   -- in the button's middle
		h.arrow:SetPoint("CENTER", f, p, x, y)
		h.arrow:SetSize(H.arrow, H.arrow)
		if dir == "left" or dir == "right" then
			h.arrow:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-tabhandle-arrow-right.tga")
			if dir == "left" then h.arrow:SetTexCoord(1, 0, 0, 1) else h.arrow:SetTexCoord(0, 1, 0, 1) end
		else
			h.arrow:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-tabhandle-arrow-down.tga")
			if dir == "up" then h.arrow:SetTexCoord(0, 1, 1, 0) else h.arrow:SetTexCoord(0, 1, 0, 1) end
		end
	else
		-- (a game not restarted since the update: beta28's flat handle and its chevron, until it is)
		h.arrow:SetPoint("CENTER", h, "CENTER", 0, 0); h.arrow:SetSize(10, 10)
		local media = "Interface\\AddOns\\BagSmith\\Media\\"
		if dir == "left" or dir == "right" then
			h.arrow:SetTexture(media .. "ui-chev-right.tga")
			if dir == "left" then h.arrow:SetTexCoord(1, 0, 0, 1) else h.arrow:SetTexCoord(0, 1, 0, 1) end
		else
			h.arrow:SetTexture(media .. "ui-chev-down.tga")
			if dir == "up" then h.arrow:SetTexCoord(0, 1, 1, 0) else h.arrow:SetTexCoord(0, 1, 0, 1) end
		end
	end
	h.seen = seen
	h.art:SetShown(seen)
	h.fill:SetShown(not seen)
	for k = 1, 4 do h.edge[k]:SetShown(not seen) end
	View.PaintTabHandle(h)
	h:Show()
	self.tabsHandleAt = where
end
-- The art's file: the skin, the way it bends (out: folded; in: open), along a side (v) or the bottom (h).
function View.TabHandleFile(skin, way, along)
	return View.TAB_HANDLE_MEDIA .. skin .. "-" .. way .. "-" .. along .. ".tga"
end
-- Its arrow's colors: Modern's icon grey, the accent on hover, as the toolbar's icons; Classic's gold, a step brighter
-- on hover. (Until a restart, beta28's flat handle: the window's background, an accent edge and arrow.)
View.TAB_HANDLE_ARROW = { modern = { 0.66, 0.63, 0.57 }, classic = { 0.91, 0.73, 0.43 }, classicHover = { 1, 0.88, 0.6 } }
function View.PaintTabHandle(h)
	local A = View.TAB_HANDLE_ARROW
	if h.seen then
		local c
		if h.skin == "classic" then c = h.hover and A.classicHover or A.classic
		elseif h.hover then local r, g, b = Skins:Accent(); c = { r, g, b }
		else c = A.modern end
		h.arrow:SetVertexColor(c[1], c[2], c[3], 1)
		return
	end
	local sk = Skins:Current()
	local up = h.hover and 0.08 or 0
	h.fill:SetVertexColor(sk.bg[1] + up, sk.bg[2] + up, sk.bg[3] + up, 1)
	local r, g, b = Skins:Accent()
	for k = 1, 4 do h.edge[k]:SetVertexColor(r, g, b, 1) end
	h.arrow:SetVertexColor(r, g, b, 1)
end
-- (2.0.0-beta16) the tabs hidden while a window is on one that can no longer be reached (Gear, a tab of the player's
-- own): it goes to All, as it does when its tab is unticked. Looked at whenever a setting changes or a profile is put
-- in place: with the tabs hidden a window is only ever on a view it can keep, so there is nothing to do but then.
ns:OnSignal("SETTINGS_CHANGED", function()
	if not View.TabsHidden() then return end
	local W = ns.Window
	for _, v in ipairs({ W and W.main or false, W and W.bank or false }) do
		if v and v.st and not View.SheetWithoutTabs(v.st.sheet) then v:SetSheet("All") end   -- (a tab of the player's own takes its filters with it)
	end
end)
-- (until 2.0.0-beta26 names chosen while the tabs stood on a side sent them back along the bottom: names stand there now)
-- Icon tabs' shapes. Modern: BagSmith's own chip, slightly wide (Shweep, 29 Nov: "slightly wide"), the icon filling
-- it; pad is the margin of the shelf they stand in on a side. Classic: the game's Professions side tab (the atlases
-- below) at four fifths: out is how far a tab stands out from the window, along its length along the window's edge.
-- At the bottom that art is turned a quarter turn so its flat edge meets the window; on the left it is mirrored.
-- The art's measures are the game's own, read on Shweep's client (29 Nov, ProfessionsFrame.Professions3Tab): every
-- piece 55 by 60 and centered on the tab (the art, its mask, its selected and hover pieces), the icon 50 by 50 and
-- 4 px toward the window, cut to the mask's shape; the tab's button 55 by 55, one every 57 (so the art, 5 px longer
-- than its button, laps its neighbors a little, as the game's does). iconBare: the icon's size on a client without
-- masks, small enough to stay inside the art's rim.
View.TAB_ICON = { w = 44, h = 36, gap = 4, pad = 4 }
-- (2.0.0-beta26) Tabs with a name wear the icon tabs' look, and are as thick as they are, so a change between names and
-- icons keeps the window's edge where it was. On a side, as wide as `side` (Modern) or `artSide` (Classic's art), a name
-- too long for it cut short (the client ends it with "..."), its whole name in the tooltip; along the bottom, as long as
-- the name, from `min` to `max`. pad: the margin before and after; icon and gap: Icons and Names' small icon, before
-- the name. Classic's art: its two ends keep their shape and its middle (`slice`, of the art's own width or length)
-- stretches to fit.
-- (2.0.0-beta27, Shweep on beta26 in the game: "names on sides extend the width of tabs a bit more than needed"; of the
-- two ways put to him, "go w/ A") On a side the strip is as wide as the longest of the window's tabs needs, but never
-- wider than the longest of BagSmith's own tab names needs ("Consumables", in the player's font), so one long tab of
-- the player's own is cut short rather than widening the strip; sideMin at the least. It was 112 (Modern) and 110
-- (Classic's art) whatever the names.
View.TAB_NAME = { sideMin = 64, min = 44, max = 160, pad = 10, artPad = 2, icon = 22, gap = 5 }   -- (artPad: more margin inside the art's rim)
View.TAB_ART = { out = 44, along = 44, gap = 2, scale = 0.8, icon = 50, iconShift = 4, iconBare = 40,
	bg = "common-sidetab", mask = "common-sidetab-mask", sel = "common-sidetab-selected", hov = "common-sidetab-hover",
	slice = { 0.42, 0.58 } }
View.TAB_TOOL = 20                                   -- the small plus, pencil and "more" after icon tabs
View.TAB_TOOL_SLIM = 22                              -- (2.0.0-beta27) Classic inside: each on a slim tab this wide
View.TAB_TOOL_ART = { size = 28, scale = 0.5 }       -- (2.0.0-beta4) in Classic's art each stands on a small tab of it
View.TAB_SIDE_TOP = { modern = 42, classic = 72 }    -- a side strip starts under the title (in Classic, under the portrait)
View.TAB_SIDE_BOTTOM = 12
View.TAB_LAP = { modern = 1, classic = 2 }           -- how far a side strip tucks over the window's edge
-- (2.0.0-beta41, Shweep on the mockups: "could we work w/ B but make them full buttons and not tabs inside?", for icons
-- "making them more like framed buttons all the way around", "make sure we have no clipping of icons outside the
-- frames") Classic's tabs inside the window (a sidebar, or along the bottom with Tab Placement Inside): each a full
-- button of the art its tabs wear outside (View.TAB_ART), framed at both ends: the art's framed end (its rim and cut
-- corners), once mirrored, with its middle stretched between (View.FrameSlices). h: a button's height with a name; icon:
-- an icon button's size, square, its icon inset inside the rim on every side and cut to the shape items have, so its
-- corners stay clear of the rim's (inset; insetBare on a client without masks, where the icon keeps its square corners);
-- tool: the plus, pencil and more's length; gap: between buttons. A client without the art's pieces keeps BagSmith's
-- own tabs there, as before.
-- (2.0.0-beta42, Shweep on beta41 in the game: "a tad too much space between each - maybe reduce 25%") gap 3 (it was 5):
-- the art shows about 36 of a button's 40 px, so the space seen goes from about 9 to 7.
View.TAB_FRAMED = { h = 40, icon = 44, inset = 6, insetBare = 9, tool = 28, gap = 3 }
-- (2.0.0-beta41) The line between Classic's inside tabs and the items (the rail). beta41 and beta42 drew the window's own
-- edge atlas at three quarters of its thickness (his "maybe 25% less thick for when they are inside"); in the game only
-- its darker inner part showed, and down a sidebar it lay under the Classic frame's own background.
-- (2.0.0-beta43, Shweep on beta42 in the game: "why the classic dividers so dark?") Drawn as lines in the window edge's own
-- colors, read from his screenshot of its edge, outer to inner (bronze, its bright highlight, dark brown, a dark shadow),
-- one pixel each: 4 in all, about three quarters of the edge; on the tab bar, so over the frame's background, and all of it
-- shows, so the room round it is counted whole. gap: from it to the row along the bottom. above: the list's end above the
-- bar along the bottom (his pick, "option B", of three spacings on his screenshot: 2, not the 4 used elsewhere). lane: the
-- scrollbar's extra lane beside a right sidebar (his "lose some of the extra padding here between inside tabs and scroll
-- bar and the scroll bar and the vert divider": 1, not TAB_SIDEBAR.lane's 6, which Modern keeps, his "seems fine w/
-- modern").
View.TAB_RAIL = { gap = 5, above = 2, lane = 1,
	colors = { { 0.467, 0.329, 0.129 }, { 0.596, 0.467, 0.322 }, { 0.259, 0.165, 0.043 }, { 0.035, 0.024, 0.008 } } }
View.TAB_RAIL.thick = #View.TAB_RAIL.colors
local function atlasInfo(name)
	if not (C_Texture and C_Texture.GetAtlasInfo) then return nil end
	local ok, v = pcall(C_Texture.GetAtlasInfo, name)
	return ok and type(v) == "table" and v or nil
end
-- whether this client gives the tab art's pieces, which the framed buttons are cut from
function View.FramedOK()
	local info = atlasInfo(View.TAB_ART.bg)
	return (info and info.file and info.leftTexCoord) and true or false
end
-- (2.0.0-beta41) whether this window's tabs, inside the window, are framed buttons: Classic, the art to hand (its two
-- callers ask only of tabs inside: View:PlaceTabs for a sidebar, View:LayoutTabs where the outside art is not worn)
function View:TabsFramed()
	return (self.classicApplied and View.FramedOK()) and true or false
end
-- (2.0.0-beta26) A side strip's width: as wide as its tabs (names are wider than icons), with Modern's shelf margin.
-- nameW: the width names need on this window (View:TabNameW; beta27), sideMin when it is not known.
function View.TabStripW(classic, nameW)
	local named = View.TabKind() ~= "icons"
	local w = named and (nameW or View.TAB_NAME.sideMin) or (classic and View.TAB_ART.out or View.TAB_ICON.w)
	if classic then return w end
	return w + 2 * View.TAB_ICON.pad
end
-- (2.0.0-beta27) The width a tab with a name needs on a side: its margins (inside the art's rim, in Classic), its small
-- icon with Icons and Names, and the longest name among this window's tabs (folded ones too, so the strip does not
-- change as the window is resized), no longer than the longest of BagSmith's own names; sideMin to max.
function View:TabNameW(widths, labels, classic)
	local N = View.TAB_NAME
	local m = self.tabMeasure
	m:SetFontObject(faceFont())
	local function measure(text) m:SetText(text or ""); return m:GetStringWidth() or 0 end
	local longest, own = 0, 0
	for _, t in ipairs(widths) do longest = math.max(longest, measure(labels[t.id] or t.id)) end
	for _, label in pairs(ns.TAB_LABEL) do own = math.max(own, measure(label)) end
	m:SetText("")
	local extra = 2 * (N.pad + (classic and N.artPad or 0)) + ((View.TabKind() == "both") and (N.icon + N.gap) or 0)
	return math.max(N.sideMin, math.min(N.max, math.ceil(math.min(longest, own) + extra)))
end
-- The tab bar's place. Along the bottom each look has its own way, as always: inside the window above the footer in
-- Modern, hanging below the window in Classic; (2.0.0-beta4) and either look can have the other's (below: true to
-- hang below). On a side it stands outside the window's edge, from under the title down.
function View:PlaceTabs(side, below, inside, away, collapsible)
	local tabs, f = self.tabs, self.frame
	local classic = self.classicApplied and true or false
	-- (2.0.0-beta29) the edge the handle is on, known before anything is placed: the list steps aside by it, and along
	-- the bottom the footer sits higher (View:LayoutFooter, which in Modern places the bar inside the window again, so
	-- before the bar is placed here)
	local handleAt = collapsible and (side or "bottom") or nil
	local wasHandle = self.tabsHandleAt
	self.tabsHandleAt = handleAt
	if (wasHandle == "bottom") ~= (handleAt == "bottom") and self.LayoutFooter then self:LayoutFooter() end
	tabs:ClearAllPoints()
	-- (on a side the bar is given a width; along the bottom its two anchors give it one, and the width it had is put
	-- back so nothing reads the side's)
	local onSide = self.tabsSide or self.tabsInSideAt
	if side and not onSide then self.tabsBottomW = tabs:GetWidth()
	elseif not side and onSide and self.tabsBottomW then tabs:SetWidth(self.tabsBottomW) end
	-- (2.0.0-beta28) inside the window on a side: a sidebar from the top of the list to the footer, beside the list; the
	-- list and its column headers step aside by the sidebar, a gap, the divider and a gap (tabsInset)
	local inset = 0
	if side and inside then
		local framed = self:TabsFramed()
		local w = (View.TabKind() ~= "icons") and (self.tabNameW or View.TAB_NAME.sideMin) or (framed and View.TAB_FRAMED.icon or View.TAB_ICON.w)
		local g = View.TAB_SIDEBAR.gap
		-- (2.0.0-beta41) in Classic with framed buttons, the divider is the rail (View.TAB_RAIL; beta43: drawn whole, so its
		-- whole thickness is the room it takes)
		self.tabsRail = framed or nil
		inset = w + 2 * g + (framed and View.TAB_RAIL.thick or 1)
		tabs:SetWidth(w)
		if side == "left" then
			tabs:SetPoint("TOPLEFT", self.header, "TOPLEFT", -inset, 0); tabs:SetPoint("BOTTOMLEFT", self.footer, "TOPLEFT", 0, 4)
		else
			tabs:SetPoint("TOPRIGHT", self.header, "TOPRIGHT", inset, 0); tabs:SetPoint("BOTTOMRIGHT", self.footer, "TOPRIGHT", 0, 4)
		end
	elseif side then
		local top, lap = View.TAB_SIDE_TOP[classic and "classic" or "modern"], View.TAB_LAP[classic and "classic" or "modern"]
		if side == "left" then
			tabs:SetPoint("TOPRIGHT", f, "TOPLEFT", lap, -top); tabs:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", lap, View.TAB_SIDE_BOTTOM)
		else
			tabs:SetPoint("TOPLEFT", f, "TOPRIGHT", -lap, -top); tabs:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", -lap, View.TAB_SIDE_BOTTOM)
		end
		tabs:SetWidth(View.TabStripW(classic, self.tabNameW))
	elseif below and classic then
		-- (in 2.0.0-beta28 the bar stopped short of the handle near the right end; since beta29 the handle is in the
		-- middle of the edge and the bar runs the whole width)
		tabs:SetPoint("TOPLEFT", f, "BOTTOMLEFT", PAD, 3); tabs:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -PAD, 3)
	elseif below then
		-- Modern, below: on a shelf whose top edge laps the window's bottom edge; the bar sits a margin inside the shelf
		local down = View.TAB_ICON.pad - View.TAB_LAP.modern
		tabs:SetPoint("TOPLEFT", f, "BOTTOMLEFT", PAD, -down); tabs:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -PAD, -down)
	else
		local h = ns.Fonts and ns.Fonts:FooterGrow(FOOTER_H) or FOOTER_H
		tabs:SetPoint("BOTTOMLEFT", PAD, PAD + h + 2); tabs:SetPoint("BOTTOMRIGHT", -PAD, PAD + h + 2)
	end
	-- the list ends at the tabs only when they are inside the window under it
	local out = ((side ~= nil and not inside) or below) and true or false
	local was, wasOut, wasIn, wasInset, wasAway = self.tabsSide, self.tabsOut, self.tabsInSide, self.tabsInset, self.tabsAway
	self.tabsSide, self.tabsOut = (side and not inside) and side or nil, out
	-- (2.0.0-beta28) the sidebar's side while it shows (tabsInSide; tabsInSideAt even while folded away), and what the
	-- list steps aside by; away: folded or hidden, the list then has the room the tabs had
	self.tabsInSideAt = (side and inside) and side or nil
	self.tabsInSide = (side and inside and not away) and side or nil
	self.tabsInset = self.tabsInSide and inset or 0
	self.tabsAway = away
	self:TabDivider()
	-- (2.0.0-beta5, Shweep on beta4: "swapping from classic to modern and lost everything in the window") Leaving
	-- Classic puts Modern's pieces back where they were when Classic took over, and that hangs the list from the tab
	-- bar again. With the bar outside the window on a side, its top is near the window's top, so the list is left with
	-- no height; and the redraw that would place it again (View:UpdateBarSpace) waits for a list that has a height. So
	-- a list found hanging from a bar that is outside the window is placed again here, whatever else has changed.
	-- (2.0.0-beta29, Shweep on beta28: "scroll bar issues w/ right side in both themes": in Modern with the sidebar on
	-- the right, the list empty and its scrollbar on the sidebar's top corner) And from a bar the list no longer ends
	-- at: a sidebar beside it (the list hung from the sidebar's top: no height), or tabs folded or hidden away.
	local stale = false
	if (out or self.tabsInSide or away) and self.scroll and self.scroll.GetNumPoints and self.scroll.GetPoint then
		for i = 1, self.scroll:GetNumPoints() do
			local _, rel = self.scroll:GetPoint(i)
			if rel == tabs then stale = true end
		end
	end
	if was ~= self.tabsSide or wasOut ~= out or stale or wasIn ~= self.tabsInSide or wasInset ~= self.tabsInset or wasAway ~= away or wasHandle ~= handleAt then
		-- (the list holds the item buttons: where the game protects them in combat, it is placed when combat ends; 2.3.0-beta5)
		local function place() self:PlaceHeader(); self:PlaceScroll(); if self.ApplyMinWidth then self:ApplyMinWidth() end end
		if self:CombatLocked() and ns.Safely then ns:Safely("tabsList" .. tostring(self.name), place)
		else place() end
	end
	-- a strip outside the window's side has to stay on the screen with it (not while it is folded away)
	local outSide = (side and not inside and not away) and side or nil
	local reach = outSide and (View.TabStripW(classic, self.tabNameW) - View.TAB_LAP[classic and "classic" or "modern"]) or 0
	local key = (outSide or "") .. reach
	if f.SetClampRectInsets and self.tabsClamp ~= key and (outSide or self.tabsClamp) then
		self.tabsClamp = outSide and key or nil
		f:SetClampRectInsets(outSide == "left" and -reach or 0, outSide == "right" and reach or 0, 0, 0)
	end
end
-- (2.0.0-beta28) The sidebar's divider: a line in the window's own line color, from the top of the list to the footer,
-- between the tabs and the items.
-- (2.0.0-beta41) In Classic with framed buttons, the rail (tabsRail, worked out with the sidebar's room in View:PlaceTabs);
-- (beta43) its lines on the tab bar (View:TabRail), the gap from the tabs.
function View:TabDivider()
	local d = self.tabDivider
	local at = self.tabsInSide
	local rail = at and self.tabsRail
	self:TabRail("tabRailV", rail and true or false, false, at)
	if not at or rail then if d then d:Hide() end return end
	if not d then
		d = self.frame:CreateTexture(nil, "ARTWORK")
		d:SetTexture("Interface\\Buttons\\WHITE8X8")
		self.tabDivider = d
	end
	local g = View.TAB_SIDEBAR.gap
	d:ClearAllPoints()
	if at == "left" then
		d:SetPoint("TOPLEFT", self.tabs, "TOPRIGHT", g, 0); d:SetPoint("BOTTOMLEFT", self.tabs, "BOTTOMRIGHT", g, 0)
	else
		d:SetPoint("TOPRIGHT", self.tabs, "TOPLEFT", -g, 0); d:SetPoint("BOTTOMRIGHT", self.tabs, "BOTTOMLEFT", -g, 0)
	end
	d:SetWidth(1)
	local line = Skins:Current().line
	d:SetVertexColor(line[1], line[2], line[3], 1)
	d:Show()
end
-- (2.0.0-beta43) The rail's lines, on the tab bar (over the Classic frame's background): one per color of View.TAB_RAIL,
-- outer to inner, one pixel each. horiz: across the bar's top (along the bottom; the row under it); else down beside the
-- bar, the gap from it, on its items' side (at: the sidebar's side). key: where the set is kept. on false: put away.
function View:TabRail(key, on, horiz, at)
	local R = View.TAB_RAIL
	local set = self[key]
	if not on then if set then for _, t in ipairs(set) do t:Hide() end end return end
	if not set then
		set = {}
		for k = 1, R.thick do
			local t = self.tabs:CreateTexture(nil, "ARTWORK")
			t:SetTexture("Interface\\Buttons\\WHITE8X8")
			set[k] = t
		end
		self[key] = set
	end
	local g = View.TAB_SIDEBAR.gap
	for k, t in ipairs(set) do
		local c = R.colors[k]
		t:SetVertexColor(c[1], c[2], c[3], 1)
		t:ClearAllPoints()
		if horiz then
			t:SetPoint("TOPLEFT", self.tabs, "TOPLEFT", 0, 1 - k); t:SetPoint("TOPRIGHT", self.tabs, "TOPRIGHT", 0, 1 - k)
			t:SetHeight(1)
		else
			local x = (at == "left") and (g + k - 1) or (-g - R.thick + k - 1)
			local top, bottom = (at == "left") and "TOPRIGHT" or "TOPLEFT", (at == "left") and "BOTTOMRIGHT" or "BOTTOMLEFT"
			t:SetPoint("TOPLEFT", self.tabs, top, x, 0); t:SetPoint("BOTTOMLEFT", self.tabs, bottom, x, 0)
			t:SetWidth(1)
		end
		t:Show()
	end
end
-- One tab's button, made the first time it is needed (both layouts).
function View:TabButton(i)
	local b = self.tabButtons[i]
	if b then return b end
	b = textButton(self.tabs, "", 60, function(btn) self:SetSheet(btn.sheet) end)
	b.label:SetFontObject(faceFont())   -- (1.9.0-beta19)
	b:SetHeight(TAB_H - 2)
	b:RegisterForDrag("LeftButton")
	-- (1.9.0-beta6) not in Global Inventory: its tab order is set in Settings > Sheets > Global Sheets
	b:SetScript("OnDragStart", function(btn) if self.isMain and ns.ui.global then return end ns.dragTab = btn.sheet; btn:SetAlpha(0.5) end)
	b:SetScript("OnDragStop", function(btn)
		btn:SetAlpha(1)
		local target = ns.FrameUnderCursor("sheet")
		if ns.dragTab and target and target ~= ns.dragTab then ns:ReorderTab(ns.dragTab, target, self) end
		ns.dragTab = nil
	end)
	-- (2.0.0-beta2) a right-click on a tab: its icon (any tab), and for a sheet of your own, its editor
	b:HookScript("OnMouseUp", function(btn, mouse) if mouse == "RightButton" then self:TabMenu(btn) end end)
	self.tabButtons[i] = b
	return b
end

-- The "»" button's menu: the tabs that don't fit, and New Tab...
function View:TabMoreMenu(b)
	local items = {}
	for _, id in ipairs(self.tabFolded or {}) do
		-- (2.0.0-beta14) one tab is shown: a round mark, filled on the one in use if it is among these
		items[#items + 1] = { text = ns.TAB_LABEL[id] or id, radio = true, checked = self.st.sheet == id, onClick = function() self:SetSheet(id) end }
	end
	if not (self.isMain and ns.ui.global) then items[#items + 1] = { text = L["New Tab..."], gap = true, onClick = function() ns.Popups:OpenFilters(self, "new") end } end
	ns.ShowMenu(items, b)
end
-- (2.0.0-beta3) Icon tabs, along the bottom or down a side. widths: the tabs to lay out, in order.
-- (2.0.0-beta26) Every tab, whatever it shows (kind: "text", "both" or "icons"); see View:UpdateTabs.
-- (2.0.0-beta4) below: along the bottom, hanging below the window. Classic's tabs wear the Professions art wherever
-- they hang from the window's edge (below it, or on a side); inside the window they are BagSmith's own tab, as
-- Modern's are, since that art is drawn to stand out from an edge.
function View:LayoutTabs(kind, widths, labels, side, G, gbl, below, inside)
	local classic = self.classicApplied and true or false
	-- (2.0.0-beta28) inside: the sidebar inside the window on a side; there, as inside along the bottom, BagSmith's own
	-- tabs (Classic's art and Modern's shelf are for tabs outside the window)
	local art = classic and ((side ~= nil and not inside) or below)
	-- (2.0.0-beta41) inside the window, Classic's tabs are full buttons of that art, framed at both ends (View.TAB_FRAMED)
	local framed = (not art) and self:TabsFramed()
	self.tabsFramed = framed
	local A, I, N, F = View.TAB_ART, View.TAB_ICON, View.TAB_NAME, View.TAB_FRAMED
	local named = kind ~= "icons"
	local TOOL = art and View.TAB_TOOL_ART.size or View.TAB_TOOL
	-- len: a tab's size along the strip; thick: across it
	local len, thick, gap
	if art then len, thick, gap = A.along, (named and side) and (self.tabNameW or N.sideMin) or A.out, A.gap
	elseif framed then
		len = named and F.h or F.icon
		thick = side and (named and (self.tabNameW or N.sideMin) or F.icon) or (named and F.h or F.icon)
		gap = F.gap
	elseif side then len, thick, gap = I.h, named and (self.tabNameW or N.sideMin) or I.w, I.gap
	else len, thick, gap = I.w, I.h, I.gap end
	local shelf = (not classic) and ((side ~= nil and not inside) or below)   -- Modern outside the window: on a shelf
	local pad = (side and shelf) and I.pad or 0              -- (on a side the shelf's margin is inside the bar)
	-- the tools: the small plus and pencil, and a small "more" for the tabs that do not fit; the tabs for words keep
	-- their own, put away here
	local add, edit, more = self.tabAdd, self.tabEdit, self.tabMoreI
	-- (2.0.0-beta27, Shweep on beta26: "classic when tabs inside the \">\" needs a slim tab of some kind") In Classic
	-- inside the window the three stand on a slim tab as tall as the tabs beside them (View.ToolSlim); TL is a tool's
	-- length along the strip, TT its size across it
	-- (2.0.0-beta28) in the sidebar, across its whole width, one under the other
	local slim = classic and not art
	-- (2.0.0-beta41) with framed buttons, each stands on a framed button of the art too, F.tool long
	local TL, TT = slim and (framed and F.tool or View.TAB_TOOL_SLIM) or TOOL, slim and thick or TOOL
	local TW, TH = side and TT or TL, side and TL or TT   -- (its width and height: across and along on a side)
	add:SetSize(TW, TH); edit:SetSize(TW, TH); more:SetSize(TW, TH)
	more.tex:SetTexture("Interface\\AddOns\\BagSmith\\Media\\" .. (side and "ui-chev-down.tga" or "ui-chev-right.tga"))
	-- (2.0.0-beta4, Shweep: "YES", "and the carrot too") in Classic's art the three stand on small tabs of the same art
	for _, t in ipairs({ add, edit, more }) do View.ToolArt(t, art, side); View.ToolSlim(t, slim and not framed); View.ToolFramed(t, framed, TW, TH) end
	-- (2.0.0-beta41) along the bottom with framed buttons: the rail over the row, the row that far down the bar
	-- (2.0.0-beta42) the row under the rail's line; (beta43) the rail drawn whole, its lines (View:TabRail)
	local drop = 0
	if framed and not side then
		drop = View.TAB_RAIL.thick + View.TAB_RAIL.gap
		self:TabRail("tabRailB", true, true)
	else
		self:TabRail("tabRailB", false)
	end
	local dy = (drop > 0) and -drop or 0   -- (the row's place down the bar; 0, not -0, without a rail)
	local isCustom = not ns.TAB_LABEL[self.st.sheet]
	-- the room along the strip: the bar's own width along the bottom; on a side, the window's height under the title
	-- (2.0.0-beta28) in the sidebar, its own height: from the top of the list to the footer
	-- (2.0.0-beta30, Shweep on beta29: "the window being too small when it is set to inside - seems to only happen tho
	-- when you swap to inside after shrinking the window") measured only from frames the game has placed. Right after a
	-- change moves the bar, the header or the footer (or widens the window), the game has no answer for them yet: the
	-- sidebar read nothing and showed every tab, past the window's foot; along the bottom the bar's width was the one
	-- from before. Until they are placed, an estimate from the window's own size; the list moved with them, so the next
	-- frame lays the window out again once it is placed (View:RowWidth, and Fit to Items' room round the list in
	-- View:Refresh), and the tabs with it. Tabs that don't fit fold into the small more (his "fold as you suggest": the
	-- window keeps the size he gave it).
	local avail
	local function placed(r) return not (r.IsRectValid and not r:IsRectValid()) end
	if side and inside then
		local t, b = self.header.GetTop and self.header:GetTop(), self.footer.GetTop and self.footer:GetTop()
		local fh = self.frame:GetHeight() or 0
		if t and b and placed(self.header) and placed(self.footer) then
			avail = t - b - 4
			if avail > 0 and fh > avail then self.sidebarChrome = fh - avail end
		else
			avail = self.sidebarChrome and (fh - self.sidebarChrome) or nil
		end
	elseif side then avail = (self.frame:GetHeight() or 0) - View.TAB_SIDE_TOP[classic and "classic" or "modern"] - View.TAB_SIDE_BOTTOM - 2 * pad
	elseif placed(self.tabs) then avail = self.tabs:GetWidth()
	else avail = (self.frame:GetWidth() or 0) - 2 * PAD end   -- (the bar is PAD in from each side: PlaceTabs, LayoutFooter)
	-- (beta26) along the bottom, a tab with a name is as long as its name (and its small icon, with Icons and Names)
	local wOf = {}
	if named and not side then
		self.tabMeasure:SetFontObject(faceFont())
		local extra = 2 * (N.pad + ((art or framed) and N.artPad or 0)) + ((kind == "both") and (N.icon + N.gap) or 0)
		for _, t in ipairs(widths) do
			self.tabMeasure:SetText(labels[t.id] or t.id)
			t.w = math.max(N.min, math.min(N.max, math.ceil((self.tabMeasure:GetStringWidth() or 0) + extra)))
			wOf[t.id] = t.w
		end
		self.tabMeasure:SetText("")
	else
		for _, t in ipairs(widths) do t.w = len; wOf[t.id] = len end
	end
	-- the tools: along the bottom they follow the last tab; on a side they stand under it, side by side where two fit
	-- across the strip (Modern), one under the other where they do not (Classic's small tabs)
	-- (2.0.0-beta27, Shweep on beta26: "floating +, > tab when names are shown") in Classic's art always one under the
	-- other against the window's edge, as with icons: beta26 set them side by side in the middle of a name strip
	local stacked = side ~= nil and (art or slim or 2 * TOOL + 4 > thick)
	local pencil
	if side and not stacked then pencil = 0 else pencil = isCustom and (TL + (side and gap or 2)) or 0 end
	-- (a slim tab follows the last tab at a tab's gap, which the tabs' own total already ends with: its room is its length)
	if slim and pencil > 0 then pencil = TL + gap end
	local toolsLen = side and ((TL + gap) + pencil) or (slim and (TL + pencil)) or ((TOOL + 4) + pencil)
	-- (2.2.0-beta2, a player: "if you use a mode where the bag window is quite compact and short, then the category tabs
	-- to the left ... continues below and clips outside the bag window"; Shweep: "Choice A") The least height the main
	-- window may have in Fit to Items while the tabs stand on a side: one tab, the "more" tab and a pencil's room, with the
	-- strip's margins (outside) or the sidebar's own chrome (inside, once measured). Fit to Items has no other floor, so
	-- an empty tab, a search with no results or Travel Mode could make the window shorter than a single tab.
	if side and self.isMain then
		local need = len + gap + 2 * (TL + gap)
		self.tabNeed = need   -- (the strip's least length, for the tests and /bs debug)
		-- (2.3.0-beta3) every tab, the "more" tab and a pencil's room (View:ApplySize keeps to it in Fit to Items)
		local needAll = #widths * (len + gap) + 2 * (TL + gap)
		self.tabNeedAll = needAll
		if inside then
			self.tabMinHeight = self.sidebarChrome and math.ceil(need + self.sidebarChrome) or nil
			self.tabAllHeight = self.sidebarChrome and math.ceil(needAll + self.sidebarChrome) or nil
		else
			local margins = View.TAB_SIDE_TOP[classic and "classic" or "modern"] + View.TAB_SIDE_BOTTOM + 2 * pad
			self.tabMinHeight = math.ceil(need + margins)
			self.tabAllHeight = math.ceil(needAll + margins)
		end
	end
	local shown, folded
	-- (2.2.0-beta2) on a side a short strip folds like any other: the 50 px guard, for a bar along the bottom not yet laid
	-- out, showed every tab there however little room the window had. A reading of no room at all is still "not laid out
	-- yet" (all shown), and the strip is laid out again once the window has its size (View:Refresh).
	if avail and (avail > 50 or (side and avail > 0)) then
		shown, folded = self:TabPlan(widths, avail, self.st.sheet, toolsLen, pencil, gap, TL)
	else
		shown, folded = {}, {}
		for _, t in ipairs(widths) do shown[#shown + 1] = t.id end
	end
	self.tabFolded = folded
	local pos, i = 0, 0
	for _, id in ipairs(shown) do
		i = i + 1
		local b = self:TabButton(i)
		if b.classicOn then b:SetClassic(false) end   -- (a tab wears its own art: View.TabArt, View.TabArtName)
		b.sheet = id
		local along = wOf[id] or len
		local bw, bh = side and thick or along, side and along or thick
		b:SetSize(bw, bh)
		b:ClearAllPoints()
		if side then b:SetPoint("TOPLEFT", self.tabs, "TOPLEFT", pad, -(pad + pos)) else b:SetPoint("TOPLEFT", self.tabs, "TOPLEFT", pos, dy) end
		if named then self:TabName(b, id, labels[id], kind, side, art, bw, bh, framed)
		else
			View.TabNameOff(b)
			self:TabIcon(b, id, labels[id], side, (framed and "framed") or (art and "art") or "chip", bw, bh)
		end
		b:SetActive(self.st.sheet == id)   -- (paints the tab in its look: View.TabLook)
		View.GlobalOff(b, gbl and id == "GearSets", L["Gear Sets"], View.GLOBAL_WHY.gearSets)
		b:Show()
		pos = pos + along + gap
	end
	for j = i + 1, #self.tabButtons do self.tabButtons[j]:Hide() end
	-- the tools
	local first = (#folded > 0) and more or ((not G) and add or nil)
	more:SetShown(#folded > 0); add:SetShown(#folded == 0 and not G); edit:SetShown(isCustom)
	local function put(btn, along, across)
		btn:ClearAllPoints()
		if side then btn:SetPoint("TOPLEFT", self.tabs, "TOPLEFT", pad + across, -(pad + along)) else btn:SetPoint("TOPLEFT", self.tabs, "TOPLEFT", along, (drop > 0) and -(across + drop) or -across) end
	end
	if side and stacked then
		-- (2.0.0-beta5, Shweep on beta4: "the + / > tab is floating in classic") in the art the small tabs stand
		-- against the window's edge, as the tabs do: the strip's inner edge (they were in the middle of its width)
		local x = (slim and 0) or (art and ((side == "left") and (thick - TOOL) or 0)) or math.floor((thick - TOOL) / 2)
		if first then put(first, pos, x); pos = pos + TL + gap end
		if isCustom then put(edit, pos, x); pos = pos + TL + gap end
	elseif side then
		-- under the last tab, side by side, in the middle of the strip
		local n = (first and 1 or 0) + (isCustom and 1 or 0)
		local x = math.floor((thick - (n * TOOL + math.max(0, n - 1) * 4)) / 2)
		if first then put(first, pos, x); x = x + TOOL + 4 end
		if isCustom then put(edit, pos, x) end
		if n > 0 then pos = pos + TOOL + gap end
	else
		-- (2.0.0-beta5) in the art the small tabs hang from the bar's top, against the window, as the tabs do; the bare
		-- glyphs beside BagSmith's own tabs stay level with the tabs' middle
		-- (2.0.0-beta27) a slim tab stands in the row as a tab does, the same gap from the last tab and the next
		local at, down = slim and pos or (pos + 2), (art or slim) and 0 or math.floor((thick - TOOL) / 2)
		local step = slim and (TL + gap) or (TOOL + 4)
		local last = pos - gap   -- (the right edge of the last thing placed)
		if first then put(first, at, down); last = at + TL; at = at + step end
		if isCustom then put(edit, at, down); last = at + TL end
		pos = last + gap
		if self.tabs:GetHeight() ~= thick + 2 + drop then self.tabs:SetHeight(thick + 2 + drop) end
	end
	-- Modern outside the window: the shelf the tabs stand on, as long as what it holds. On a side the bar is the
	-- shelf's width; below the window the shelf reaches a margin round the bar.
	local length = math.max(0, pos - gap)
	if shelf and side then self:TabShelf(true, thick + 2 * I.pad, length + 2 * pad, 0, 0)
	elseif shelf then self:TabShelf(true, length + 2 * I.pad, thick + 2 * I.pad, -I.pad, I.pad)
	else self:TabShelf(false) end
end
-- Modern's shelf for tabs outside the window (on a side, or below it): a slim panel on the window's edge, in the
-- window's own colors. w, h: its size; dx, dy: where its top left corner is from the bar's.
function View:TabShelf(on, w, h, dx, dy)
	local sh = self.tabShelf
	if not on then if sh then sh:Hide() end return end
	if not sh then
		sh = CreateFrame("Frame", nil, self.tabs, "BackdropTemplate")
		if sh.SetFrameLevel and self.tabs.GetFrameLevel then sh:SetFrameLevel(self.tabs:GetFrameLevel()) end   -- under its tabs
		self.tabShelf = sh
	end
	sh:ClearAllPoints()
	sh:SetPoint("TOPLEFT", self.tabs, "TOPLEFT", dx or 0, dy or 0)
	sh:SetSize(w, h)
	Skins:ApplyBackdrop(sh)
	local s = Skins:Current()
	local alpha = 1
	if self.frame.GetBackdropColor then local _, _, _, a = self.frame:GetBackdropColor(); if type(a) == "number" then alpha = a end end
	sh:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], alpha)
	sh:Show()
end
-- (2.0.0-beta4) A small tab of the Professions art under one of the icon tabs' tools (the plus, the pencil, the small
-- "more"), in Classic where the tabs wear that art. on false: the bare glyph again.
function View.ToolArt(btn, on, side)
	if not on then
		if btn.toolBg then btn.toolBg:Hide() end
		if btn.toolBgSide and btn.tex then btn.tex:ClearAllPoints(); btn.tex:SetPoint("CENTER", btn, "CENTER", 0, 0) end
		btn.toolBgSide = nil
		return
	end
	local A, TA = View.TAB_ART, View.TAB_TOOL_ART
	if not btn.toolBg then btn.toolBg = btn:CreateTexture(nil, "BACKGROUND") end
	local key = side or "bottom"
	if btn.toolBgSide ~= key then
		btn.toolBgSide = key
		View.SidePiece(btn.toolBg, A.bg, side == "left", (side == nil) and -math.pi / 2 or 0, TA.scale)
		btn.toolBg:ClearAllPoints(); btn.toolBg:SetPoint("CENTER", btn, "CENTER", 0, 0)
		-- (2.0.0-beta5) its glyph sits a little toward the window, where the art's opening is, as a tab's icon does
		local shift = math.floor(A.iconShift * TA.scale + 0.5)
		if btn.tex then
			btn.tex:ClearAllPoints()
			btn.tex:SetPoint("CENTER", btn, "CENTER", (side == "right" and -shift) or (side == "left" and shift) or 0, (side == nil) and shift or 0)
		end
	end
	btn.toolBg:Show()
end
-- (2.0.0-beta27, Shweep on beta26: "classic when tabs inside the \">\" needs a slim tab of some kind") In Classic inside
-- the window the small more, the plus and the pencil each stand on a slim tab of BagSmith's own, in Classic's tones as
-- the tabs beside them are, lifting a step on hover as they do. on false: the bare glyph again (Modern keeps it: his
-- "bare is fine in modern I think").
function View.ToolSlim(btn, on)
	local s = btn.slim
	btn.slimOn = on and true or nil
	if not on then if s then for k = 1, 5 do s[k]:Hide() end end return end
	if not s then
		s = {}
		s[1] = btn:CreateTexture(nil, "BACKGROUND")
		s[1]:SetAllPoints(btn)
		for k = 2, 5 do s[k] = btn:CreateTexture(nil, "BORDER") end
		s[2]:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0); s[2]:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0); s[2]:SetHeight(1)
		s[3]:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0); s[3]:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0); s[3]:SetHeight(1)
		s[4]:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0); s[4]:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0); s[4]:SetWidth(1)
		s[5]:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0); s[5]:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0); s[5]:SetWidth(1)
		for k = 1, 5 do s[k]:SetTexture("Interface\\Buttons\\WHITE8X8") end
		btn.slim = s
		btn:HookScript("OnEnter", function(x) if x.slimOn then View.ToolSlim(x, true) end end)
		btn:HookScript("OnLeave", function(x) if x.slimOn then View.ToolSlim(x, true) end end)
	end
	local sk = Skins:Current()
	local up = btn.hover and 0.06 or 0
	local edge = btn.hover and 0.14 or 0
	s[1]:SetVertexColor(sk.chip[1] + up, sk.chip[2] + up, sk.chip[3] + up, 1)
	for k = 2, 5 do s[k]:SetVertexColor(sk.line[1] + edge, sk.line[2] + edge, sk.line[3] + edge, 1) end
	for k = 1, 5 do s[k]:Show() end
end

-- (2.0.0-beta2) A tab's icon, in place of its name; its name is then its tooltip (Shweep: "tooltips should still show
-- contextual names for a sheet's tab"). id nil: a tab with a name again.
-- (2.0.0-beta3) The icon fills the tab. Modern: on BagSmith's own chip. Classic: inside the game's Professions tab art
-- (View.TabArt). side: where the strip stands (nil along the bottom).
View.TAB_ICON_W, View.TAB_ICON_SIZE = View.TAB_ICON.w, View.TAB_ICON.h   -- (the names beta2 gave them)
function View:TabIcon(b, id, name, side, look, w, h)
	-- once: after the button paints itself, an icon tab paints its own look over that
	if not b.tabWrapped then
		b.tabWrapped = true
		local raw = b.SetActive
		b.SetActive = function(btn, on) raw(btn, on); if btn.tabLook then View.TabLook(btn) end end
		-- (the button repaints itself on pointing only in the Modern look; an icon tab answers in both)
		b:HookScript("OnEnter", function(btn) if btn.tabLook then View.TabLook(btn) end end)
		b:HookScript("OnLeave", function(btn) if btn.tabLook then View.TabLook(btn) end end)
	end
	-- b.tabIcon: the texture showing the icon now (Modern's own, b.tabChip, or the one inside Classic's art), nil on a
	-- tab with a name
	if not id then
		if b.tabChip then b.tabChip:Hide() end
		if b.tabArt then b.tabArt:Hide() end
		if b.tabFramed then b.tabFramed:Hide() end
		if b.tabIconTip then b.tip, b.tabIconTip = nil, nil end
		b.tabIcon, b.tabIconID, b.tabLook, b.tabSide = nil, nil, nil, nil
		return
	end
	-- (2.0.0-beta4) look: "art" (Classic's Professions tab art) or "chip" (BagSmith's own tab: Modern, and Classic's
	-- tabs inside the window)
	look = look or (self.classicApplied and "art" or "chip")
	local art = look == "art"
	b.tabIconID = ns.TabIcons:For(id, self)
	b.tabLook, b.tabSide = art and "art" or "chip", side
	b.tip, b.tabIconTip = name, true
	-- (2.0.0-beta41) "framed": Classic inside the window, a square button of the art framed all the way round, the icon
	-- inside its rim (View.FramedArt)
	if look == "framed" then
		if b.tabChip then b.tabChip:Hide() end
		if b.tabArt then b.tabArt:Hide() end
		local F = View.TAB_FRAMED
		local fr = View.FramedArt(b, w or (b.GetWidth and b:GetWidth()) or F.icon, h or (b.GetHeight and b:GetHeight()) or F.icon, true)
		b.tabLook = "framed"
		b.tabIcon = fr.icon
		b.tabIcon:SetTexture(b.tabIconID)
		return
	end
	if b.tabFramed then b.tabFramed:Hide() end
	if art then
		if b.tabChip then b.tabChip:Hide() end
		View.TabArt(b, side)
		b.tabIcon = b.tabArt.icon
		b.tabIcon:SetTexture(b.tabIconID)
		return
	end
	if b.tabArt then b.tabArt:Hide() end
	local t = b.tabChip
	if not t then
		t = b:CreateTexture(nil, "ARTWORK")
		b.tabChip = t
	end
	b.tabIcon = t
	t:ClearAllPoints(); t:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2); t:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
	t:SetTexture(b.tabIconID)
	-- the icon is square and the tab is not: a sliver is trimmed off the longer way (and the game's own thin border all round)
	local w, h = View.TAB_ICON.w - 4, View.TAB_ICON.h - 4
	local u, v = 0.43 * math.min(1, w / h), 0.43 * math.min(1, h / w)
	if t.SetTexCoord then t:SetTexCoord(0.5 - u, 0.5 + u, 0.5 - v, 0.5 + v) end
	t:Show()
end
-- (2.0.0-beta26) A tab with a name (kind "text") or its icon and its name ("both", the icon always before the name, on
-- either side: Shweep, "okay about icon always before name"). Modern, and Classic inside the window: BagSmith's own tab,
-- as an icon tab's chip. Classic outside the window: the game's Professions tab art, stretched to fit (View.TabArtName).
-- Along the bottom the name is in the middle; on a side it starts after the margin, so names line up. A name cut short
-- for its room has its whole name as the tooltip.
function View:TabName(b, id, name, kind, side, art, w, h, framed)
	self:TabIcon(b, nil, name)   -- (no icon look of its own: its chip and its art put away)
	local N, A = View.TAB_NAME, View.TAB_ART
	local both = kind == "both"
	-- (2.0.0-beta41) framed: Classic inside the window, a full button of the art; a name alone in its middle (a button,
	-- not a tab against an edge), the small icon and the name from its start; the small icon with no frame of its own
	-- where the art's opening is: a little toward the window, as an icon in it is
	local shift = art and math.floor(A.iconShift * A.scale + 0.5) or 0
	local dx = (art and side == "right" and -shift) or (art and side == "left" and shift) or 0
	local dy = (art and side == nil) and shift or 0
	local pad = N.pad + ((art or framed) and N.artPad or 0)
	local x = pad
	local mini = b.tabMini
	if both then
		if not mini then mini = b:CreateTexture(nil, "OVERLAY"); b.tabMini = mini end
		local size = math.min(N.icon, h - ((art or framed) and 16 or 10))
		mini:SetTexture(ns.TabIcons and ns.TabIcons:For(id, self) or nil)
		mini:SetSize(size, size)
		mini:Show()
		View.MiniFrame(b, true)   -- (2.0.0-beta42, Shweep: "losing the frame breaks their consistency inside and out": framed, as outside)
		x = pad + size + N.gap
	elseif mini then mini:Hide(); View.MiniFrame(b, false) end
	local room = math.max(10, w - x - pad)
	local lab = b.label
	lab:SetText(name or "")
	lab:SetWordWrap(false)
	lab:ClearAllPoints()
	local fits = (lab:GetStringWidth() or 0) <= room + 0.5
	if side and not (framed and not both) then
		lab:SetJustifyH("LEFT"); lab:SetWidth(room)
		lab:SetPoint("LEFT", b, "LEFT", x + dx, dy)
		if both then mini:ClearAllPoints(); mini:SetPoint("LEFT", b, "LEFT", pad + dx, dy) end
	else
		-- the icon and the name together, in the middle
		local used = math.min(room, lab:GetStringWidth() or 0) + (x - pad)
		local left = math.floor((w - used) / 2)
		lab:SetJustifyH("LEFT"); lab:SetWidth(room)
		lab:SetPoint("LEFT", b, "LEFT", left + (x - pad) + dx, dy)
		if both then mini:ClearAllPoints(); mini:SetPoint("LEFT", b, "LEFT", left + dx, dy) end
	end
	if fits then b.tip, b.tabIconTip = nil, nil else b.tip, b.tabIconTip = name, true end
	if art then
		View.TabArtName(b, side, w, h)
		b.tabLook, b.tabHover = "artname", nil
	elseif framed then
		if b.tabSlices then b.tabSlices:Hide() end
		View.FramedArt(b, w, h, false)
		b.tabLook, b.tabHover = "framedname", nil
	else
		if b.tabSlices then b.tabSlices:Hide() end
		b.tabLook, b.tabHover = nil, true
	end
end
-- (2.0.0-beta27, Shweep on beta26: "there are no slim frames around icons when shown w/ names") Icons and Names' small
-- icon in a slim frame like an item slot's, in each look's own way: Classic, the cut-corner contour and outline its
-- bags' ordinary items wear (the icon masked to it); Modern, a 1 px edge round the icon. One tone for both, the
-- outline Classic gives an ordinary item. on false: put away.
View.TAB_MINI_FRAME = { 0.72, 0.72, 0.72 }
function View.MiniFrame(b, on)
	local mini = b.tabMini
	local f = b.tabMiniFrame
	if not on then
		if f then f.outline:Hide(); for k = 1, 4 do f.edge[k]:Hide() end end
		return
	end
	if not mini then return end
	if not f then
		f = { edge = {} }
		f.outline = b:CreateTexture(nil, "OVERLAY", nil, 2)
		f.outline:SetAllPoints(mini)
		for k = 1, 4 do
			local e = b:CreateTexture(nil, "OVERLAY", nil, 1)
			e:SetTexture("Interface\\Buttons\\WHITE8X8")
			f.edge[k] = e
		end
		f.edge[1]:SetPoint("BOTTOMLEFT", mini, "TOPLEFT", -1, 0); f.edge[1]:SetPoint("BOTTOMRIGHT", mini, "TOPRIGHT", 1, 0); f.edge[1]:SetHeight(1)
		f.edge[2]:SetPoint("TOPLEFT", mini, "BOTTOMLEFT", -1, 0); f.edge[2]:SetPoint("TOPRIGHT", mini, "BOTTOMRIGHT", 1, 0); f.edge[2]:SetHeight(1)
		f.edge[3]:SetPoint("TOPRIGHT", mini, "TOPLEFT", 0, 0); f.edge[3]:SetPoint("BOTTOMRIGHT", mini, "BOTTOMLEFT", 0, 0); f.edge[3]:SetWidth(1)
		f.edge[4]:SetPoint("TOPLEFT", mini, "TOPRIGHT", 0, 0); f.edge[4]:SetPoint("BOTTOMLEFT", mini, "BOTTOMRIGHT", 0, 0); f.edge[4]:SetWidth(1)
		if b.CreateMaskTexture and mini.AddMaskTexture then
			f.mask = b:CreateMaskTexture()
			f.mask:SetAllPoints(mini)
			mini:AddMaskTexture(f.mask)
		end
		b.tabMiniFrame = f
	end
	local c = View.TAB_MINI_FRAME
	if modernSkin() then
		if f.mask then f.mask:SetTexture("Interface\\Buttons\\WHITE8X8") end
		if mini.SetTexCoord then mini:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
		f.outline:Hide()
		for k = 1, 4 do f.edge[k]:SetVertexColor(c[1], c[2], c[3], 1); f.edge[k]:Show() end
	else
		if f.mask and Buttons and Buttons.CLASSIC_MASK then f.mask:SetTexture(Buttons.CLASSIC_MASK) end
		if mini.SetTexCoord then mini:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
		for k = 1, 4 do f.edge[k]:Hide() end
		if Buttons and Buttons.DrawClassicFrame then Buttons:DrawClassicFrame(f.outline, c[1], c[2], c[3], 1) else f.outline:Hide() end
	end
end
-- A tab that shows its icon alone again: its name's pieces put away.
function View.TabNameOff(b)
	b.tabHover = nil
	if b.tabMini then b.tabMini:Hide(); View.MiniFrame(b, false) end
	if b.tabSlices then b.tabSlices:Hide() end
	b.label:SetText("")
end
-- An icon tab's look for the state it is in (open, pointed at, or neither).
function View.TabLook(b)
	local lit = (b.active or b.hover) and true or false
	if b.tabLook == "artname" then
		-- (beta26) Classic's art around a name: its own selected and pointed-at pieces; the name white when open
		b:SetBackdropColor(0, 0, 0, 0); b:SetBackdropBorderColor(0, 0, 0, 0)
		local s = b.tabSlices
		if s then
			for k = 1, 3 do s.sel[k]:SetShown(b.active and s.sel[k].on and true or false); s.hov[k]:SetShown((b.hover and not b.active) and s.hov[k].on and true or false) end
		end
		if b.active then b.label:SetTextColor(1, 1, 1) elseif b.hover then b.label:SetTextColor(1, 0.95, 0.8) else b.label:SetTextColor(1, 0.82, 0) end
		if b.tabMini then local c = lit and 1 or 0.9; b.tabMini:SetVertexColor(c, c, c) end
	elseif b.tabLook == "framed" or b.tabLook == "framedname" then
		-- (2.0.0-beta41) a framed button: the art's own selected and pointed-at pieces, as a tab's; a name as a tab's
		b:SetBackdropColor(0, 0, 0, 0); b:SetBackdropBorderColor(0, 0, 0, 0)
		local fr = b.tabFramed
		if fr then
			for k = 1, 3 do fr.sel[k]:SetShown(b.active and fr.sel[k].on and true or false); fr.hov[k]:SetShown((b.hover and not b.active) and fr.hov[k].on and true or false) end
			local c = lit and 1 or 0.9
			fr.icon:SetVertexColor(c, c, c)
		end
		if b.tabLook == "framedname" then
			if b.active then b.label:SetTextColor(1, 1, 1) elseif b.hover then b.label:SetTextColor(1, 0.95, 0.8) else b.label:SetTextColor(1, 0.82, 0) end
			if b.tabMini then local c = lit and 1 or 0.9; b.tabMini:SetVertexColor(c, c, c) end
		end
	elseif b.tabLook == "art" then
		b:SetBackdropColor(0, 0, 0, 0); b:SetBackdropBorderColor(0, 0, 0, 0)
		local a = b.tabArt
		if not a then return end
		a.sel:SetShown(b.active and true or false)
		a.hov:SetShown((b.hover and not b.active) and true or false)
		local c = lit and 1 or 0.9
		a.icon:SetVertexColor(c, c, c)
	elseif b.tabChip then
		local c = lit and 1 or 0.82   -- (the ones not open a touch quieter, not dimmed as in beta2)
		b.tabChip:SetVertexColor(c, c, c)
	end
end
-- One piece of the game's side tab art on a texture: the atlas's own size at our scale, mirrored for the left, turned
-- for the bottom. Every call is guarded: a client without a piece leaves it out.
local function sidePiece(tex, atlas, flip, turn, scale, isMask)
	-- (2.0.0-beta4, Shweep on beta3: on the left "the icon being over the tab's frame") The art is mirrored by its
	-- texture coordinates; the mask is set by its atlas name and was left as drawn, so on the left the icon was cut to
	-- the right-hand shape. A mask is known to turn in this client (along the bottom it does), so the left's mask is
	-- given a half turn, which for this shape, the same top and bottom, is its mirror.
	if isMask and flip then turn = turn + math.pi end
	local info
	if C_Texture and C_Texture.GetAtlasInfo then local ok, v = pcall(C_Texture.GetAtlasInfo, atlas); info = ok and type(v) == "table" and v or nil end
	local w, h = (info and info.width or 55) * scale, (info and info.height or 60) * scale
	local placed = false
	if info and info.file and info.leftTexCoord and not isMask and tex.SetTexCoord then
		local l, r = info.leftTexCoord, info.rightTexCoord
		if flip then l, r = r, l end
		placed = pcall(function() tex:SetTexture(info.file); tex:SetTexCoord(l, r, info.topTexCoord, info.bottomTexCoord) end)
	end
	if not placed and tex.SetAtlas then pcall(tex.SetAtlas, tex, atlas) end
	tex:SetSize(w, h)
	if tex.SetRotation then pcall(tex.SetRotation, tex, turn) end
	return w, h
end
View.SidePiece = sidePiece
-- Classic's icon tab: the game's Professions tab art around the icon. side: "right" as the art is drawn, "left"
-- mirrored, nil (the bottom) turned a quarter turn clockwise so its flat edge meets the window; the icon stays upright.
function View.TabArt(b, side)
	local A = View.TAB_ART
	local a = b.tabArt
	if not a then
		a = CreateFrame("Frame", nil, b)
		a:SetAllPoints(b)
		a.bg = a:CreateTexture(nil, "BACKGROUND")
		a.icon = a:CreateTexture(nil, "ARTWORK")
		a.sel = a:CreateTexture(nil, "OVERLAY")
		a.hov = a:CreateTexture(nil, "OVERLAY")
		if a.hov.SetBlendMode then a.hov:SetBlendMode("ADD") end
		if a.CreateMaskTexture and a.icon.AddMaskTexture then
			local ok, mk = pcall(a.CreateMaskTexture, a)
			if ok and mk then a.mask = mk; pcall(a.icon.AddMaskTexture, a.icon, mk) end
		end
		b.tabArt = a
	end
	local turn, flip = (side == nil) and -math.pi / 2 or 0, side == "left"
	if a.side ~= (side or "bottom") then
		a.side = side or "bottom"
		for _, key in ipairs({ "bg", "sel", "hov" }) do
			sidePiece(a[key], A[key], flip, turn, A.scale)
			a[key]:ClearAllPoints(); a[key]:SetPoint("CENTER", a, "CENTER", 0, 0)
		end
		local size = A.iconBare * A.scale
		if a.mask then
			-- the icon is cut to the mask's shape, as the game's is
			sidePiece(a.mask, A.mask, flip, turn, A.scale, true)
			a.mask:ClearAllPoints(); a.mask:SetPoint("CENTER", a, "CENTER", 0, 0)
			size = A.icon * A.scale
		end
		-- the icon sits a little toward the window: left of center on a right-hand tab, right on a left-hand one, up
		-- on one along the bottom
		local shift = math.floor(A.iconShift * A.scale + 0.5)
		local ix, iy = (side == "right" and -shift) or (side == "left" and shift) or 0, (side == nil) and shift or 0
		a.icon:ClearAllPoints(); a.icon:SetPoint("CENTER", a, "CENTER", ix, iy)
		a.icon:SetSize(size, size)
		if a.icon.SetTexCoord then a.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
	end
	a:Show()
end
-- (2.0.0-beta26) Classic's tab with a name: the same Professions tab art as an icon tab's (its plain, selected and
-- pointed-at pieces), cut in three so its two ends keep their shape and its middle stretches to the tab's size. On a side
-- the art's width stretches (mirrored on the left, as an icon tab's is); along the bottom it is turned a quarter turn
-- clockwise, its flat edge toward the window, by its texture's corners rather than by turning the texture (a turned
-- texture keeps its own shape: a long tab would be squeezed), and its length stretches.
function View.TabArtName(b, side, w, h)
	local s = b.tabSlices
	if not s then
		s = CreateFrame("Frame", nil, b)
		s:SetAllPoints(b)
		if s.SetFrameLevel and b.GetFrameLevel then s:SetFrameLevel(b:GetFrameLevel()) end
		for _, key in ipairs({ "bg", "sel", "hov" }) do
			s[key] = {}
			for k = 1, 3 do
				local t = s:CreateTexture(nil, key == "bg" and "BACKGROUND" or "BORDER")
				if key == "hov" and t.SetBlendMode then t:SetBlendMode("ADD") end
				s[key][k] = t
			end
		end
		b.tabSlices = s
	end
	local stamp = (side or "bottom") .. ":" .. math.floor(w + 0.5) .. "x" .. math.floor(h + 0.5)
	if s.stamp ~= stamp then
		s.stamp = stamp
		for _, key in ipairs({ "bg", "sel", "hov" }) do View.SliceArt(s, s[key], View.TAB_ART[key], side, w, h) end
		for k = 1, 3 do s.bg[k]:SetShown(s.bg[k].on and true or false) end   -- (the selected and pointed-at pieces: View.TabLook)
	end
	s:Show()
end
function View.SliceArt(frame, texs, atlas, side, w, h)
	local A = View.TAB_ART
	local info
	if C_Texture and C_Texture.GetAtlasInfo then local ok, v = pcall(C_Texture.GetAtlasInfo, atlas); info = ok and type(v) == "table" and v or nil end
	for k = 1, 3 do texs[k].on = false; texs[k]:Hide() end
	if not (info and info.file and info.leftTexCoord and texs[1].SetTexCoord) then
		-- a client that can't give the art's pieces: the whole art, stretched (or nothing, if it hasn't the art at all)
		local t = texs[1]
		if t.SetAtlas and pcall(t.SetAtlas, t, atlas) then t:ClearAllPoints(); t:SetAllPoints(frame); t.on = true end
		return
	end
	local l, r, top, bot = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	local aw, ah = (info.width or 55) * A.scale, (info.height or 60) * A.scale
	local f1, f2 = A.slice[1], A.slice[2]
	if side then
		-- the art as drawn (a right-hand tab), mirrored on the left: its width in three, its height its own
		local u = { l, l + (r - l) * f1, l + (r - l) * f2, r }
		local ws = { aw * f1, 0, aw * (1 - f2) }
		ws[2] = math.max(0, w - ws[1] - ws[3])
		local x = 0
		for k = 1, 3 do
			local t = texs[k]
			pcall(t.SetTexture, t, info.file)
			local px = x
			if side == "left" then px = w - x - ws[k]; t:SetTexCoord(u[k + 1], u[k], top, bot) else t:SetTexCoord(u[k], u[k + 1], top, bot) end
			t:ClearAllPoints(); t:SetPoint("TOPLEFT", frame, "TOPLEFT", px, -(h - ah) / 2)
			t:SetSize(math.max(0.01, ws[k]), ah)
			t.on = ws[k] > 0
			x = x + ws[k]
		end
		return
	end
	-- along the bottom: turned a quarter turn clockwise (its left edge, the flat one, on top); its length (the art's
	-- height) in three, left to right from the art's bottom edge to its top
	-- (2.0.0-beta27, Shweep on beta26: the space between tabs along the bottom, "ref classic theme") drawn `lap` past
	-- each end of its tab, as the icon tabs' art is (its 60 px length on a 55 px button, at four fifths), so neighbours
	-- lap a little and the art's own clear ends don't widen the gap; what is clicked stays the tab itself
	local lap = math.max(0, (ah - A.along) / 2)
	local v = { bot, bot - (bot - top) * f1, bot - (bot - top) * f2, top }
	local ws = { ah * f1, 0, ah * (1 - f2) }
	ws[2] = math.max(0, w + 2 * lap - ws[1] - ws[3])
	local x = -lap
	for k = 1, 3 do
		local t = texs[k]
		pcall(t.SetTexture, t, info.file)
		local hi, lo = v[k], v[k + 1]
		t:SetTexCoord(l, hi, r, hi, l, lo, r, lo)   -- (upper left, lower left, upper right, lower right)
		t:ClearAllPoints(); t:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -(h - aw) / 2)
		t:SetSize(math.max(0.01, ws[k]), aw)
		t.on = ws[k] > 0
		x = x + ws[k]
	end
end
-- (2.0.0-beta41) Classic's framed button (View.TAB_FRAMED) on a tab: the art's plain, selected and pointed-at pieces, each
-- cut in three by View.FrameSlices, and, for an icon tab (icon true), the icon inside the rim. Made once, laid out again
-- when its size changes. Returns the frame that holds them.
function View.FramedArt(b, w, h, icon)
	local F, A = View.TAB_FRAMED, View.TAB_ART
	local fr = b.tabFramed
	if not fr then
		fr = CreateFrame("Frame", nil, b)
		fr:SetAllPoints(b)
		if fr.SetFrameLevel and b.GetFrameLevel then fr:SetFrameLevel(b:GetFrameLevel()) end
		for _, key in ipairs({ "bg", "sel", "hov" }) do
			fr[key] = {}
			for k = 1, 3 do
				local t = fr:CreateTexture(nil, key == "bg" and "BACKGROUND" or "BORDER")
				if key == "hov" and t.SetBlendMode then t:SetBlendMode("ADD") end
				fr[key][k] = t
			end
		end
		fr.icon = fr:CreateTexture(nil, "ARTWORK")
		-- the icon cut to the shape the bags' items have (cut corners), so its corners stay inside the rim's
		if fr.CreateMaskTexture and fr.icon.AddMaskTexture and Buttons and Buttons.CLASSIC_MASK then
			local ok, mk = pcall(fr.CreateMaskTexture, fr)
			if ok and mk then
				fr.mask = mk
				pcall(mk.SetTexture, mk, Buttons.CLASSIC_MASK)
				pcall(fr.icon.AddMaskTexture, fr.icon, mk)
			end
		end
		b.tabFramed = fr
	end
	local stamp = math.floor(w + 0.5) .. "x" .. math.floor(h + 0.5)
	if fr.stamp ~= stamp then
		fr.stamp = stamp
		for _, key in ipairs({ "bg", "sel", "hov" }) do View.FrameSlices(fr, fr[key], A[key], w, h) end
		for k = 1, 3 do fr.bg[k]:SetShown(fr.bg[k].on and true or false) end   -- (the selected and pointed-at pieces: View.TabLook)
		-- (his "make sure we have no clipping of icons outside the frames") the icon inside the rim on every side: the
		-- rim's inset from each edge, its size what is left; with no mask, a wider inset, so its square corners clear
		-- the rim's cut ones
		local inset = fr.mask and F.inset or F.insetBare
		local size = math.max(2, math.min(w, h) - 2 * inset)
		fr.icon:ClearAllPoints(); fr.icon:SetPoint("CENTER", fr, "CENTER", 0, 0)
		fr.icon:SetSize(size, size)
		if fr.icon.SetTexCoord then fr.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
		if fr.mask then fr.mask:ClearAllPoints(); fr.mask:SetAllPoints(fr.icon) end
		fr.iconInset = inset
	end
	fr.icon:SetShown(icon and true or false)
	-- (2.0.0-beta42, Shweep on beta41 in the game: "icons-only: think there is some room to improve the inside glow") on an
	-- icon button the selected and pointed-at pieces are drawn over the icon, as the outside tabs' are (View.TabArt), so
	-- their gold rim and glow lap the icon's edge; under it, only a thin square of gold showed round the icon. A name's
	-- button keeps them under its name.
	local layer = icon and "OVERLAY" or "BORDER"
	for k = 1, 3 do
		if fr.sel[k].SetDrawLayer then fr.sel[k]:SetDrawLayer(layer); fr.hov[k]:SetDrawLayer(layer) end
	end
	fr:Show()
	return fr
end
-- (2.0.0-beta41) One piece of the tab art as a full button, w by h: the art's framed end (from slice[2] to its outer edge,
-- its cut corners and rim) mirrored at the start, the art's middle (slice[1] to slice[2]) stretched between, and the
-- framed end as drawn at the finish. Each end keeps its own proportions at the button's height, and each is at most
-- half the button. Returns false where the client cannot give the art's pieces (nothing is shown).
function View.FrameSlices(frame, texs, atlas, w, h)
	local A = View.TAB_ART
	local info = atlasInfo(atlas)
	for k = 1, 3 do texs[k].on = false; texs[k]:Hide() end
	if not (info and info.file and info.leftTexCoord and texs[1].SetTexCoord) then return false end
	local l, r, top, bot = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	local u1, u2 = l + (r - l) * A.slice[1], l + (r - l) * A.slice[2]
	local ew = math.min(w / 2, (info.width or 55) * (1 - A.slice[2]) * h / (info.height or 60))
	local mid = math.max(0, w - 2 * ew)
	local spec = { { r, u2, 0, ew }, { u1, u2, ew, mid }, { u2, r, ew + mid, ew } }
	for k = 1, 3 do
		local t, c = texs[k], spec[k]
		pcall(t.SetTexture, t, info.file)
		t:SetTexCoord(c[1], c[2], top, bot)
		t:ClearAllPoints(); t:SetPoint("TOPLEFT", frame, "TOPLEFT", c[3], 0)
		t:SetSize(math.max(0.01, c[4]), h)
		t.on = c[4] > 0
	end
	return true
end
-- (2.0.0-beta41) The plus, the pencil and the small more on a framed button of the same art, w by h, lit when pointed at
-- (the art's own pointed-at piece). on false: put away.
function View.ToolFramed(btn, on, w, h)
	btn.framedOn = on and true or nil
	local fr = btn.toolFramed
	if not on then if fr then fr:Hide() end return end
	if not fr then
		fr = CreateFrame("Frame", nil, btn)
		fr:SetAllPoints(btn)
		if fr.SetFrameLevel and btn.GetFrameLevel then fr:SetFrameLevel(btn:GetFrameLevel()) end
		fr.bg, fr.hov = {}, {}
		for k = 1, 3 do
			fr.bg[k] = fr:CreateTexture(nil, "BACKGROUND")
			local t = fr:CreateTexture(nil, "BORDER"); if t.SetBlendMode then t:SetBlendMode("ADD") end
			fr.hov[k] = t
		end
		btn.toolFramed = fr
		local function look(x)
			local f = x.toolFramed
			if not (f and x.framedOn) then return end
			for k = 1, 3 do f.hov[k]:SetShown(x.hover and f.hov[k].on and true or false) end
		end
		btn:HookScript("OnEnter", look); btn:HookScript("OnLeave", look)
		fr.look = look
	end
	local stamp = math.floor(w + 0.5) .. "x" .. math.floor(h + 0.5)
	if fr.stamp ~= stamp then
		fr.stamp = stamp
		View.FrameSlices(fr, fr.bg, View.TAB_ART.bg, w, h)
		View.FrameSlices(fr, fr.hov, View.TAB_ART.hov, w, h)
		for k = 1, 3 do fr.bg[k]:SetShown(fr.bg[k].on and true or false) end
	end
	fr:Show()
	fr.look(btn)
end
-- A right-clicked tab's menu.
function View:TabMenu(btn)
	local id = btn and btn.sheet
	if not id or not ns.TabIcons then return end
	if self.isMain and ns.ui.global and not ns.TAB_LABEL[id] then return end
	local items = { { text = ns.TAB_LABEL[id] or id, title = true } }
	items[#items + 1] = { text = L["Choose Icon..."], onClick = function() if ns.IconPicker then ns.IconPicker:Open(id, self) end end }
	if ns.TabIcons:Chosen(id, self) then
		items[#items + 1] = { text = L["Use Default Icon"], onClick = function() ns.TabIcons:Set(id, nil, self) end }
	end
	if not ns.TAB_LABEL[id] then
		items[#items + 1] = { text = L["Edit Tab..."], gap = true, onClick = function() self:SetSheet(id); ns.Popups:OpenFilters(self, "edit", id) end }
	end
	if id == "Recent" then items[#items + 1] = { text = L["Clear Recent"], gap = true, onClick = function() ns:ClearRecent() end } end   -- (issue #35)
	ns.ShowMenu(items, btn)
end

function View:SetSheet(id)
	if self.isMain and ns.ui.global and id == "GearSets" then return end   -- (1.9.0-beta4) your character's sets
	if self.isMain and ns.ui.global and not ns.TAB_LABEL[id] then return end   -- (1.9.0-beta6) built-in tabs only there
	local wasCustom = not ns.TAB_LABEL[self.st.sheet]
	self.st.sheet = id
	local custom
	for _, s in ipairs(self.isBank and ns.db.bankSheets or ns.db.sheets) do if s.n == id then custom = s end end
	if custom then
		self.st.filters = ns.CleanFilters(custom.f)
		if self.search then self.search:SetText(self.st.filters.text) end
	elseif wasCustom then
		self.st.filters = ns.EmptyFilters()
		if self.search then self.search:SetText("") end
	end
	ns:RefreshViews(true)
	-- (2.5.0-beta21, Shweep's log on beta20: the list left unplaced coming back to All, where the scrollbar showed again)
	-- a new tab can bring the scrollbar or take it away, which places the list anew: checked as on opening
	if self.frame:IsShown() and self.ScheduleListPlaced then self:ScheduleListPlaced("another tab") end
end

function View:SetOwner(key)
	-- Picking yourself always means your live, usable bags.
	if key and ns:IsOwnKey(key) then key = nil end
	-- Travel Mode shows only your own bags: another character can't be picked.
	if key and self.TravelOn and self:TravelOn() then return end
	ns.ui.owner = key
	if key and not BagSmithDB.cache[key] then ns.ui.owner = nil end
	if ns.ui.owner and self.st and self.st.sheet == "Recent" then self.st.sheet = "All" end   -- (issue #35) Recent is your own bags'
	ns:RefreshViews(true)
	if ns.ui.owner then ns:Print(L["Viewing %s, read only."], BagSmithDB.cache[ns.ui.owner].name) end
	if ns.ui.owner then ns:DebugOwner(ns.ui.owner) end
end
-- (2.6.0-beta4, Shweep: "a toggle beside the alt dropdown in bank to have it follow main bag or toggle independently,
-- by default it should always follow ... an icon button could work like a link icon that is together or broken")
-- Linked (the default, ns.db.bankFollowsBags), the bank window shows your bags' choice (ns.ui.owner) and both pickers make
-- that one choice, as since 2.6.0-beta2. Unlinked, the bank window has its own (ns.ui.bankOwner, for as long as it's open)
-- and each picker chooses for its own window.
View.LINK_ON, View.LINK_OFF = L["Linked - Follows Bags"], L["Unlinked - Doesn't Follow Bags"]   -- (Shweep's words)
View.LINK_ON_SUB = L["The bank shows the same character as your bags. Click to let it pick its own."]
View.LINK_OFF_SUB = L["The bank picks its own character. Click to follow your bags again."]
function ns:BankFollowsBags() return not (ns.db and ns.db.bankFollowsBags == false) end
-- whose items this window shows: your bags' choice, or the bank window's own while it's unlinked (nil: your own)
-- (2.6.0-beta7, the self-audit, finding 1) and each bank bag's own window is the bank window's: it shows only beside a bank
-- on your own character (Frames/Window.lua). Asked as a bags' window, unlinked with your bags on another character it
-- listed that character's saved items over your live bank, and a click or its item menu reached your own slots.
function View:Owner()
	if (self.isBank or (self.opts and self.opts.bank)) and not ns:BankFollowsBags() then return ns.ui.bankOwner end
	return ns.ui.owner
end
function View:SetBankOwner(key)
	if key and ns:IsOwnKey(key) then key = nil end
	if key and not BagSmithDB.cache[key] then key = nil end
	ns.ui.bankOwner = key
	ns:RefreshViews(true)
	if key then ns:Print(L["Viewing %s's bank, read only."], BagSmithDB.cache[key].name) end
end
-- linked again: the bank shows your bags' choice; unlinked: it keeps showing whoever it shows now, its own from here
function View:SetBankLinked(on)
	ns.ui.bankOwner = (not on) and ns.ui.owner or nil
	if ns.db then ns.db.bankFollowsBags = on and true or false end
	ns:RefreshViews(true)
end
-- a pick in this window's picker (or its X): the bank window's own while it's unlinked, else the one choice for both
function View:PickOwner(key)
	if self.isBank and not ns:BankFollowsBags() then return self:SetBankOwner(key) end
	return ns.Window.main:SetOwner(key)
end
-- (1.5.0-beta3) /bs debug: which saved character is shown, its saved gold and when it was saved, and whether the
-- same character is saved more than once (an older copy could be the one picked).
function ns:DebugOwner(key)
	if not (ns.db and ns.db.debug and ns.Debug) then return end
	local e = BagSmithDB.cache[key] or {}
	local others = {}
	for k, v in pairs(BagSmithDB.cache) do
		if k ~= key and type(v) == "table" and v.name == e.name and (v.realm == e.realm or v.realm == nil or e.realm == nil) then
			others[#others + 1] = ("%q (gold %s)"):format(k, tostring(v.gold))
		end
	end
	local age = e.updated and (time() - e.updated)
	local when = not age and "never" or age < 120 and ("%d seconds ago"):format(age) or age < 7200 and ("%d minutes ago"):format(math.floor(age / 60)) or ("%d hours ago"):format(math.floor(age / 3600))
	ns:Debug("Viewing %q: saved gold %s, saved %s, %d currencies saved.%s", key, tostring(e.gold), when,
		(function() local n = 0; for _ in pairs(e.currencies or {}) do n = n + 1 end return n end)(),
		#others > 0 and (" Also saved as " .. table.concat(others, ", ") .. ".") or "")
end

-- Collapsed lanes live in the profile when "remember" is on, otherwise only for this session.
ns.ui.collapsed = {}
ns.uiBank.collapsed = {}
-- Each window keeps its own collapsed sections (the bank used to share the
-- bags window's list, so collapsing in one collapsed matching sections in both).
function ns.CollapsedList(view)
	if view and view.isBank then return ns.db.remember and ns.db.bankCollapsed or ns.uiBank.collapsed end
	return ns.db.remember and ns.db.collapsed or ns.ui.collapsed
end
function View:CollapsedList()
	if self.isMain and ns.ui.global and ns.Inventory then return ns.Inventory:Settings().collapsed end   -- (1.9.0-beta4)
	local p = self:SheetPrefs(true)
	if p then p.collapsed = p.collapsed or {}; return p.collapsed end
	return ns.CollapsedList(self)
end

function View:ToggleLane(id)
	local list = self:CollapsedList()
	local i = ns.IndexOf(list, id)
	if i then table.remove(list, i) else table.insert(list, id) end
	ns:RefreshViews(true)
end

function View:ToggleAllLanes()
	local list = self:CollapsedList()
	local ids, set = self.laneIds or {}, {}
	for _, id in ipairs(list) do set[id] = true end
	local all = #ids > 0
	for _, id in ipairs(ids) do if not set[id] then all = false end end
	if all then
		for _, id in ipairs(ids) do local i = ns.IndexOf(list, id); if i then table.remove(list, i) end end
	else
		for _, id in ipairs(ids) do if not set[id] then table.insert(list, id) end end
	end
	ns:RefreshViews(true)
end

-- (1.7.0-beta2) Lock Windows (Settings > Window): the bags, bank and bag windows and both helpers can't be moved or
-- resized. Their drag and resize handlers check it; the resize grips hide while it's on.
function ns:WindowsLocked() return (ns.db and ns.db.lockWindows) and true or false end
function ns:ApplyWindowLock()
	local locked = ns:WindowsLocked()
	for _, v in pairs(ns.views or {}) do if v.grip then v.grip:SetShown((v.big and not locked) and true or false) end end
	-- the Disenchant Helper is a protected window (its secure button): its grip changes outside combat
	local de = ns.Disenchant and ns.Disenchant.frame
	if de and de.grip then ns:Safely("lockWindows:de", function() de.grip:SetShown(not ns:WindowsLocked()) end) end
end
ns:OnSignal("SETTINGS_CHANGED", function(key) if key == nil or key == "lockWindows" then ns:ApplyWindowLock() end end)
ns:OnSignal("SETTINGS_CHANGED", function(key) if key == "bagSlotCount" then ns:RefreshViews(true) end end)   -- (1.9.0-beta1) the footer's count
-- (2.2.0-beta1) Hide the Free Slot Counts and Hide the Bag Bar Button: the footer, the windows' narrowest width, and the
-- bag bar, which goes with its button
ns:OnSignal("SETTINGS_CHANGED", function(key)
	if key ~= "hideSlotCounts" and key ~= "hideBagBarBtn" then return end
	for _, v in pairs(ns.views or {}) do if v.big and v.ApplyMinWidth then v:ApplyMinWidth() end end
	ns:RefreshViews(true)
	if key == "hideBagBarBtn" and ns.BagBar and ns.BagBar.Refresh then ns.BagBar:Refresh() end
end)
-- (1.9.0-beta19) a font change: each window's header laid out again, its group labels measured in the new face
ns:OnSignal("FONTS_CHANGED", function()
	for _, v in pairs(ns.views or {}) do if v.toolItems and v.tools then v:LayoutTools() end end
end)

-- A Clean Up rearranges the bags on purpose, for some seconds: the windows don't hold their layout under the pointer
-- meanwhile, and lay out once more when it's done (1.4.1).
ns.CLEANUP_SECONDS = 6
function ns:NoteCleanup()
	ns.cleanupUntil = GetTime() + ns.CLEANUP_SECONDS
	if ns.ClearSplitApart then ns:ClearSplitApart() end   -- (2.4.0-beta1) split-off stacks merge again
	for _, v in pairs(ns.views or {}) do v.held = false; if v.FreshLayout then v:FreshLayout() end end
	ns.cleanupToken = (ns.cleanupToken or 0) + 1
	local token = ns.cleanupToken
	C_Timer.After(ns.CLEANUP_SECONDS, function()
		if token ~= ns.cleanupToken then return end   -- a newer Clean Up owns the window
		ns.cleanupUntil = nil
		ns:RefreshViews(true)
	end)
end
-- (1.12.4; folded into 2.0 in 2.0.0-beta29) At the bank, Clean Up sorts your bags and your bank together, from the
-- bags window (any tab) and the bank window alike; the game's own sorts, which also stack partial stacks. The bank's
-- starts a moment after the bags'. Away from the bank the bags window's sorts your bags, as before, and the bank
-- window's does nothing (it is greyed: the bank is a saved view there). Until then only the bags window had a broom,
-- sorting the bank on its Bank tab.
View.CLEANUP_BANK_DELAY = 0.3
-- the brooms' words and the bank's greyed one follow the bank closing at once (its opening redraws both windows anyway)
local function syncBrooms() for _, v in pairs(ns.views or {}) do if v.big and v.SyncTools then v:SyncTools() end end end
ns:OnSignal("BANK_CLOSED", syncBrooms)
function View:CleanUp()
	if not self.isBank and (ns.ui.owner or ns.ui.global) then ns:Print(L["You can only clean up your own bags."]); return end
	-- (2.6.0-beta7, the self-audit, finding 2) nor from a bank window showing another character's saved bank: its broom,
	-- its bag icon's right-click and the gamepad's menu sorted your own bags and bank from a window marked read only
	if self.isBank and self:Owner() then ns:Print(L["You can only clean up your own bank."]); return end
	if InCombatLockdown() then ns:Print(ns.CLEAN_IN_COMBAT); return end   -- (2.3.0-beta5) says why
	if UnitIsDead("player") then ns:Print(L["Can't clean up right now."]); return end
	if self.isBank and not ns.atBank then return end
	ns:NoteCleanup()
	if C_Container.SortBags then
		PlaySound(SOUNDKIT.UI_BAG_SORTING_01)
		C_Container.SortBags()
	end
	if ns.atBank and C_Container.SortBankBags then
		C_Timer.After(View.CLEANUP_BANK_DELAY, function()
			if ns.atBank and not InCombatLockdown() and C_Container.SortBankBags then C_Container.SortBankBags() end
		end)
	end
end

function View:Show() if not self.frame:IsShown() then self.frame:Show() end end
function View:Hide() if self.frame:IsShown() then self.frame:Hide() end end
function View:Toggle() if self.frame:IsShown() then self:Hide() else self:Show() end end
function View:IsShown() return self.frame:IsShown() end
-- (2.3.0-beta5) Whether this window's layout has to wait for the end of a fight: only while the game protects the
-- window, because its item buttons are protected (Buttons:Locked) or because it holds a secure button of its own (the
-- bank window's slot purchase). Forever's bags window is free, so tabs, search, sections and new loot work in combat.
function View:CombatLocked()
	if not InCombatLockdown() then return false end
	if ns.Buttons and ns.Buttons:Locked() then return true end
	local f = self.frame
	if not (f and f.IsProtected) then return true end
	return f:IsProtected() and true or false
end

-- (1.9.0-beta8, Shweep: Global Inventory's value "is getting lost ... hard to understand"; "I like" a total row pinned at
-- the bottom) A spreadsheet's Total row: "Total (N items shown)" under Item, the sums under Vendor and AH Price, as the
-- columns stand; it follows the search, tab and filters. Hover: what the numbers mean.
function View:UpdateTotalRow(shown, plan)
	local on = self.isMain and ns.ui.global and plan ~= nil and true or false
	local r = self.totalRow
	if not on and not r then return end
	if not r then
		r = CreateFrame("Frame", nil, self.frame)
		r.line = r:CreateTexture(nil, "ARTWORK"); r.line:SetPoint("TOPLEFT"); r.line:SetPoint("TOPRIGHT"); r.line:SetHeight(1)
		r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
		-- (beta9, Shweep: "too transparent in classic theme") a solid backing in the window's own color, the light tint
		-- over it
		r.tint = r:CreateTexture(nil, "BACKGROUND", nil, 1); r.tint:SetAllPoints(); r.tint:SetTexture("Interface\\Buttons\\WHITE8X8")
		local font = ns.Fonts and ns.Fonts:Name("GameFontHighlightSmall") or "GameFontHighlightSmall"
		r.label = fontString(r, ns.Fonts and ns.Fonts:Name("GameFontNormal") or "GameFontNormal")
		r.count = fontString(r, font)
		r.cells = {}
		for _, key in ipairs({ "v", "ah" }) do r.cells[key] = fontString(r, font, "RIGHT") end
		r:EnableMouse(true)
		r:SetScript("OnEnter", function(row)
			if not ns.TooltipsOK() then return end
			GameTooltip:SetOwner(row, "ANCHOR_TOP")
			ns.TipText(GameTooltip, L["Total"])
			ns.TipLine(GameTooltip, L["Everything shown above, on all your characters: it follows your search, tab and filters."], 0.8, 0.8, 0.8, true)
			-- (beta9) the exact sums, whatever the row had room for
			ns.TipLine(GameTooltip, L["Vendor: what a vendor would pay for all of it."], 1, 1, 1, true)
			if row.sums and row.sums.v and row.sums.v > 0 then ns.TipLine(GameTooltip, "   " .. ns.Money(row.sums.v), 1, 1, 1) end
			if row.cells.ah:IsShown() then
				ns.TipLine(GameTooltip, L["AH Price: at your price source's prices. Items it hasn't priced count as nothing."], 1, 1, 1, true)
				if row.sums and row.sums.ah and row.sums.ah > 0 then ns.TipLine(GameTooltip, "   " .. ns.Money(row.sums.ah), 1, 1, 1) end
			end
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		self.totalRow = r
	end
	local was = r.on
	r.on = on
	r:SetShown(on)
	if on then
		local sk = Skins:Current()
		r.line:SetColorTexture(unpack(sk.line))
		r.bg:SetVertexColor(sk.bg[1], sk.bg[2], sk.bg[3], 1)
		r.tint:SetVertexColor(1, 1, 1, 0.05)
		r.label:SetTextColor(unpack(sk.heading))
		r.count:SetTextColor(unpack(sk.muted))
		r:SetHeight(ns.Fonts and ns.Fonts:RowNeed() or 20)
		local v, a, priced = 0, 0, ns.AH and ns.AH:Available()
		for _, rec in ipairs(shown or {}) do
			if not rec.hasNoValue and rec.sellPrice then v = v + rec.sellPrice * (rec.count or 1) end
			if priced then a = a + (ns.AH:StackValue(rec) or 0) end
		end
		local n = #(shown or {})
		r.sums = { v = v, ah = a }
		r.label:SetText(L["Total"])
		local at = {}
		for _, col in ipairs(plan) do at[col.key] = col end
		local item = at.n
		r.label:ClearAllPoints(); r.label:SetPoint("LEFT", r, "LEFT", (item and item.colX or 0) + 4, 0)
		r.count:ClearAllPoints(); r.count:SetPoint("LEFT", r.label, "RIGHT", 6, 0)
		-- (beta9, Shweep: "can the new pinned total fit somehow at smaller widths?") each sum ends at its column's right
		-- edge but may take the empty cells to its left (Who, Where, Type), as a spreadsheet lets text run on; still too
		-- tight, the count shortens to "(N)", then the sums drop their copper, then their silver. Never cut short.
		-- (beta10, Shweep) "V:" and "AH:" before them, as the section headers write theirs
		local LABEL = { v = L["V: %s"], ah = L["AH: %s"] }
		local function money(c, drop, key)
			if c <= 0 then return LABEL[key]:format("-") end
			if drop == 1 and c >= 100 then c = c - c % 100 elseif drop == 2 and c >= 10000 then c = c - c % 10000 end
			return LABEL[key]:format(ns.Money(c))
		end
		local function width(fs, text) fs:SetText(text); return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0 end
		local labelEnd = (item and item.colX or 0) + 4 + width(r.label, L["Total"]) + 6
		local sums = {}
		for _, col in ipairs(plan) do if (col.key == "v" or col.key == "ah") and r.cells[col.key] then sums[#sums + 1] = col end end
		local tries = { { 0, "full" }, { 0, "short" }, { 1, "short" }, { 2, "short" }, { 2, "none" } }
		local pick
		for _, t in ipairs(tries) do
			local countText = t[2] == "full" and ns.LN("(%d item shown)", "(%d items shown)", n):format(n) or (t[2] == "short" and ("(%d)"):format(n) or "")
			local left = labelEnd + (countText ~= "" and (width(r.count, countText) + 8) or 0)
			local fits, place = true, {}
			for _, col in ipairs(sums) do
				local right = col.x + col.width
				local text = money(col.key == "v" and v or a, t[1], col.key)
				local w = width(r.cells[col.key], text)
				if right - w < left then fits = false; break end
				place[col.key] = { left = left, right = right, text = text }
				left = right + 8
			end
			pick = { count = countText, place = place }
			if fits then break end
		end
		r.count:SetText(pick.count)
		for key, cell in pairs(r.cells) do
			local p = pick.place[key]
			if p then
				cell:ClearAllPoints(); cell:SetPoint("LEFT", r, "LEFT", p.left, 0); cell:SetWidth(p.right - p.left)
				cell:SetText(p.text)
				cell:SetTextColor(unpack(sk.text))
				cell:Show()
			elseif at[key] then
				-- (no room even rounded: the last try's text, cut at its own column, rather than nothing)
				local col = at[key]
				cell:ClearAllPoints(); cell:SetPoint("LEFT", r, "LEFT", col.x, 0); cell:SetWidth(col.width)
				cell:SetText(money(key == "v" and v or a, 2, key)); cell:SetTextColor(unpack(sk.text)); cell:Show()
			else
				cell:Hide()
			end
		end
	end
	if was ~= on then self:PlaceScroll() end
end

-- (2.0.0-beta29) How far the list and its column headers step in from the window's left and right: by the sidebar
-- of tabs inside the window on its side (2.0.0-beta28, tabsInset), and on the side the handle is on, a little more
-- (View.TAB_HANDLE.step), so the open handle clears the items and the section headers' bars.
function View:ListSteps()
	local ins, at, handle = self.tabsInset or 0, self.tabsInSide, self.tabsHandleAt
	local step = View.TAB_HANDLE.step[self.classicApplied and "classic" or "modern"]   -- (beta30: by skin, for its edge)
	return ((at == "left") and ins or 0) + ((handle == "left") and step or 0), ((at == "right") and ins or 0) + ((handle == "right") and step or 0)
end
-- (2.0.0-beta29, Shweep on beta28: "scroll bar issues w/ right side in both themes") With the sidebar on the right,
-- the scrollbar stood against its divider (in Classic its arrows reached it). Its lane is wider there, so the bar is
-- as far from the divider as it is from the window's edge with the sidebar on the left (PAD); given back with the
-- lane when nothing scrolls.
-- (2.0.0-beta43) Beside Classic's rail, View.TAB_RAIL.lane (his "lose some of the extra padding").
function View:BarLane()
	if self.tabsInSide ~= "right" then return BAR_ROOM end
	return BAR_ROOM + (self.tabsRail and View.TAB_RAIL.lane or View.TAB_SIDEBAR.lane)
end

-- The list's place in its window. The scrollbar's lane on the right is
-- given back to the list when nothing scrolls, so the margins match.
function View:PlaceScroll(classic)
	local sc = self.scroll
	if not sc then return end
	if classic == nil then
		if self.big then classic = self.classicApplied
		else classic = self.frame.classicState and self.frame.classicState.on end
	end
	local room = self.barHidden and 0 or -(self.big and self:BarLane() or BAR_ROOM)   -- the right inset
	-- (2.7.4-beta1) its place is worked out first, and the list moved only if it is another: every redraw ends here, and
	-- placing it again in the very same spot is what the client can leave without a place
	local want = {}
	local function at(...) want[#want + 1] = { ... } end
	if self.big then
		-- (1.5.5) Icons view has no column headers: the list starts where they would, not below their hidden row
		-- (2.5.0-beta21, Shweep: "a blank bag (no item icons in All tab)", "Seems to only impact Icons View"; his /bs debug
		-- read "list area 0x0 stale" with "header stale") The column header is hidden in Icons view, and the client can
		-- leave a hidden frame unplaced: a list hung from it had no place then, and drew nothing. So in Icons view the list
		-- hangs where the header's top does, from what the header hangs from (View:HeaderTopLeft); View:PlaceHeader
		-- moves it with the header.
		if self:Pref("view") == "list" and self.kind ~= "bag" then at("TOPLEFT", self.header, "BOTTOMLEFT", 0, -2)
		else
			local rel, relP, x, y = self:HeaderTopLeft()
			if rel then at("TOPLEFT", rel, relP, x, y) else at("TOPLEFT", self.header, "TOPLEFT", 0, 0) end
		end
		-- (1.9.0-beta8) Global Inventory's Total row takes the list's last line, pinned above the tabs
		local below = (self.totalRow and self.totalRow.on) and (self.totalRow:GetHeight() + 2) or 0
		local base, y = self.tabs or self.footer, 4
		-- (2.0.0-beta3) tabs outside the window (on a side; beta4: or hanging below it, in either look): the list ends at
		-- the footer. Until the tabs are first placed, each look's own way.
		local out = self.tabsOut
		if out == nil then out = classic and true or false end
		-- (2.0.0-beta28) and when they stand in a sidebar beside it, or are folded or hidden away
		if self.tabs and (out or self.tabsInSide or self.tabsAway) then base, y = self.footer, classic and 6 or 4
		-- (2.0.0-beta43, his "option B") over Classic's rail along the bottom, the list ends nearer it
		elseif self.tabs and classic and View.FramedOK() then y = View.TAB_RAIL.above end
		local insL, insR = self:ListSteps()
		at("BOTTOMRIGHT", base, "TOPRIGHT", room - insR, y + below + (self.placeNudge or 0))   -- (beta15) see EnsureListPlaced
		if self.totalRow then
			self.totalRow:ClearAllPoints()
			self.totalRow:SetPoint("BOTTOMLEFT", base, "TOPLEFT", insL, y)
			self.totalRow:SetPoint("BOTTOMRIGHT", base, "TOPRIGHT", room - insR, y)
		end
	else
		at("TOPLEFT", self.title, "BOTTOMLEFT", self.belowShift or 0, classic and -4 or -12)
		at("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -PAD + room, PAD + (self.placeNudge or 0))
	end
	local same = sc.GetNumPoints ~= nil and sc.GetPoint ~= nil and sc:GetNumPoints() == #want
	for n = 1, same and #want or 0 do
		local w, p, r, rp, x, y = want[n], sc:GetPoint(n)
		if p ~= w[1] or r ~= w[2] or rp ~= w[3] or math.abs((x or 0) - w[4]) > 0.01 or math.abs((y or 0) - w[5]) > 0.01 then same = false; break end
	end
	if same then return end
	sc:ClearAllPoints()
	for _, w in ipairs(want) do sc:SetPoint(w[1], w[2], w[3], w[4], w[5]) end
end

-- Show the scrollbar only when the list overflows; without it the list
-- takes the lane back. A change is laid out again once (the width changes
-- how many icons fit a row). It can't flip back and forth: hiding happens
-- only when the list fits at the narrower width (so it fits wider too), and
-- showing only when it overflows at the wider width (so it overflows
-- narrower too). In combat it waits, since moving item buttons is restricted.
function View:UpdateBarSpace(height, visible)
	local bar = self.scroll and self.scroll.ScrollBar
	-- Not during a corner drag: the size changes constantly then, and the
	-- full refresh when the drag ends decides once, at the final size.
	if not bar or self.inBarUpdate or self.sizing then return end
	height = height or self.contentHeight
	if not height then return end
	if not visible then
		local chrome = self.lastChrome or 0
		visible = self.scroll:GetHeight()
		if self.isMain and ns.db.sizeMode == "auto" and self.autoHeight then visible = self:FitHeight() - chrome - 4   -- (2.3.0-beta2: Auto Height's cap; beta3: a search's hold)
		elseif self.kind == "bag" and self.autoHeight then visible = math.min(ns.db.bagMaxH, self.autoHeight) - chrome - 4 end
	end
	if height <= 0 then visible = math.max(visible or 0, 1)   -- an empty list fits (not "not laid out yet")
	elseif not visible or visible <= 0 then return end   -- not laid out yet: decide once it is
	local need = height > visible + 1
	-- (2.2.1-beta1) Shown in this generation, it stays until a real change (View:Refresh): its own redraws can't hide it
	-- again. The argument above needs a list that is never shorter when narrower; Split View's packing at a 0.95 scale
	-- in Fit to Items at its cap wasn't, and the bar flipped on every redraw.
	if not need and not self.barHidden and self.barShownGen ~= nil and self.barShownGen == self.layoutGen then need = true end
	if (not need) ~= (self.barHidden and true or false) then
		-- The bar itself shows or hides at once. Rows hold still under the
		-- pointer, so the width change waits: holding asks for a tidy-up when
		-- the pointer leaves, and that full layout comes back here.
		-- Hiding waits for the pointer (a hidden bar can't float anywhere);
		-- showing never does, or the bar would sit outside the narrower list.
		-- (2.3.0-beta7) Not after a click that has just laid the window out afresh (ns:ToggleTravel): the pointer is on the
		-- window because it clicked there, and an empty lane until it left looked like the bar's room kept for nothing.
		local asked = self.relayoutAsked or (self.noHoldGen ~= nil and self.noHoldGen == self.layoutGen)
		if not need and not asked and (self.held or (self.frame.IsMouseOver and self.frame:IsMouseOver())) then
			self:ShowBar(false)
			if not self.held and ns.WatchHeld then self.held = true; ns.WatchHeld() end
			return
		end
		if self:CombatLocked() then ns:Safely("barSpace" .. self.name, function() self:UpdateBarSpace() end); return end   -- (2.3.0-beta5)
		self.inBarUpdate = true
		self.barHidden = not need
		if need then self.barShownGen = self.layoutGen end
		self.barTurns = (self.barTurns or 0) + 1   -- (2.7.4-beta1) for /bs flicker
		self:Trace("SCROLLBAR %s: items %d tall, room %d", need and "on" or "off", height, visible or 0)
		self:ShowBar(need)
		-- (2.3.0-beta2) Auto Width: the window takes the lane on or gives it back at once; the list keeps its width
		if self.autoWide then self:ApplySize() end
		self:PlaceScroll()
		self.inBarUpdate = false
		-- (2.2.1-beta1) a redraw the window asks for itself (View:Refresh, "layout")
		ns:NextFrame("barSpace" .. self.name, function() if self.frame:IsShown() then self:Refresh(true, "layout") end end)
		return
	end
	self:ShowBar(not self.barHidden)
	-- Keep the list's place in step (a skin switch can restore an older one).
	if not self:CombatLocked() and not self.held then   -- (2.3.0-beta5)
		self.inBarUpdate = true; self:PlaceScroll(); self.inBarUpdate = false
	end
end

-- (2.3.1-beta2, Shweep's numbers on beta1, Travel Mode turned off with Auto Height: the window 890, the list's items 782,
-- its area 732, the chrome measured 104; and his /bs debug lines, "list area 416x732 ok, canvas 416x782 ok, scroll 0 of
-- 50", with no redraw after) The redraw right after the click read the list area as it was in Travel Mode: his client
-- answers the last layout's sizes and calls them ready, so the toolbar row's 54 went unseen, the window kept Travel
-- Mode's height and the bar stayed away. The list area's own size event comes once the game has laid the window out:
-- there the window's chrome is measured again, and when it isn't the one the window was sized from, one redraw (the
-- window's own, "layout") sizes the window and decides the bar from the real numbers. The bar is left alone until then:
-- shown now, it would stay for this generation (2.2.1's rule) after the window had grown to fit.
function View:ListAreaSized()
	local sc = self.scroll
	if not self.sizing and self.isMain and ns.db and ns.db.sizeMode == "auto" and self.lastChrome and self.frame:IsShown()
		and not (sc.IsRectValid and not sc:IsRectValid()) then
		local real = (self.frame:GetHeight() or 0) - (sc:GetHeight() or 0) - (self.placeNudge or 0)   -- (2.7.4-beta1) the rescue's 1 px isn't the window's
		if math.abs(real - self.lastChrome) > 0.5 then
			ns:NextFrame("chrome:" .. self.name, function() if self.frame:IsShown() then self:Refresh(true, "layout") end end)
			return
		end
	end
	self:UpdateBarSpace()
end

-- (2.3.0-beta7) The list's scrollbar shown or put away, and remembered: the game's scroll template shows the bar by
-- itself whenever its range changes to anything above nothing (ScrollFrame_OnScrollRangeChanged), and with the bar put
-- away the list has taken its lane, so the bar stood outside the window's edge until the next redraw. Shweep: "swapping
-- into and out of travel mode sometimes the [scroll] bar briefly shows behind the window": Travel Mode turned off made
-- the list area shorter at once. View:KeepBarAway (Frames/Scroll.lua) puts it back away in the same call.
function View:ShowBar(on)
	local bar = self.scroll and self.scroll.ScrollBar
	self.barOn = on and true or false
	if bar then bar:SetShown(self.barOn) end
end

-- After resizing: save where the window now is, measured from the same
-- corner its saved spot uses (bottom-right by default), so it stays put.
function View:SaveSizedPosition()
	local f = self.frame
	if not (self.isMain or self.isBank) then return end
	local key = self.isMain and "point" or "bankPoint"
	local saved = ns.db[key]
	local point = type(saved) == "table" and saved[1] or "BOTTOMRIGHT"
	if self.isMain and ns.db.sizeMode == "auto" then point = bottomAnchor(point) end
	local left, R, T, B = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
	if not (left and R and T and B) then return end
	local s, us = f:GetEffectiveScale(), UIParent:GetEffectiveScale()
	local UW, UH = UIParent:GetWidth() * us / s, UIParent:GetHeight() * us / s
	local x, y
	if point:find("LEFT") then x = left elseif point:find("RIGHT") then x = R - UW else x = (left + R) / 2 - UW / 2 end
	if point:find("TOP") then y = T - UH elseif point:find("BOTTOM") then y = B else y = (T + B) / 2 - UH / 2 end
	ns:Set(key, { point, "UIParent", point, math.floor(x + 0.5), math.floor(y + 0.5) }, true)
end

-- Where the bag strip and the column header sit, for every state: Travel
-- Mode on (under the title row) or off (under the toolbar), the strip open
-- (the header under it) or closed. Travel Mode and the strip both come here,
-- so they can't disagree.
function View:PlaceHeader(travel)
	if not self.header then return end
	if travel == nil then travel = self.travelShown and true or false end
	local base = (travel and self.title) or self.headerAnchor or self.tools
	if travel and self.searchFolded and self.searchOpen and self.search then base = self.search end   -- (1.9.0-beta4) under the open search row
	local shift = self.belowShift or 0
	local above, gap = base, travel and -8 or -4
	if self.bagBar and self.bagBarOpen then
		self.bagBar:ClearAllPoints()
		self.bagBar:SetPoint("TOPLEFT", base, "BOTTOMLEFT", (base == self.title) and shift or 0, travel and -8 or -10)
		self.bagBar:SetPoint("TOPRIGHT", base, "BOTTOMRIGHT", 0, travel and -8 or -10)
		above, gap = self.bagBar, -4
	end
	-- (2.0.0-beta28) with the tabs in a sidebar inside the window, the list's column headers step aside by it;
	-- (beta29) and a little from the edge the handle is on (View:ListSteps)
	local insL, insR = self:ListSteps()
	self.header:ClearAllPoints()
	-- (2.5.0-beta21) headerNudge: View:EnsureListPlaced moves it 1 px for a frame, so a stale header is placed again
	self.header:SetPoint("TOPLEFT", above, "BOTTOMLEFT", ((above == self.title) and shift or 0) + insL + (self.headerNudge or 0), gap)
	self.header:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", (insR > 0) and -insR or 0, gap)
	-- (2.5.0-beta21) in Icons view the list hangs from the header's spot, not the header (View:PlaceScroll): it follows,
	-- where the game allows moving it (the item buttons it holds are protected in combat: after the fight then)
	if self.scroll and self.big and not (self:Pref("view") == "list" and self.kind ~= "bag") then
		ns:SafelyIf(self:CombatLocked(), "headerList" .. tostring(self.name), function() self:PlaceScroll() end)
	end
end
-- (2.5.0-beta21) Where the column header's top-left hangs: the frame, its point and the offsets, as View:PlaceHeader
-- (or the window's build) set them. The list hangs there in Icons view, where the header itself is hidden.
function View:HeaderTopLeft()
	local h = self.header
	if not (h and h.GetNumPoints and h.GetPoint) then return nil end
	for i = 1, h:GetNumPoints() do
		local point, rel, relP, x, y = h:GetPoint(i)
		if point == "TOPLEFT" and type(rel) == "table" and rel ~= h then return rel, relP or "TOPLEFT", x or 0, y or 0 end
	end
	return nil
end

-- The bag-strip button's icon. Modern: the toolbar icons' colors (resting
-- grey, brighter on hover, the accent while the strip is open). Classic: the
-- same as the count buttons beside it, whose icons take their label's color
-- (warm off-white at rest, gold while on).
function View:ColorBagBarButton()
	local b = self.btnBagBar
	if not (b and b.icon) then return end
	local on = ns.db.bagBar and true or false
	if b.classicOn then
		local r, g, bl = b.label:GetTextColor()
		if r then b.icon:SetVertexColor(r, g, bl) end
	elseif on then b.icon:SetVertexColor(ns.Skins:Accent())
	elseif b.iconHover then b.icon:SetVertexColor(0.93, 0.91, 0.88)
	else b.icon:SetVertexColor(MUTED[1], MUTED[2], MUTED[3]) end
end
