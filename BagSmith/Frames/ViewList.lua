--[[
	BagSmith - Frames/ViewList.lua
	What a view shows and how it is laid out: which records, filtering and
	merged stacks, the column plan and header, rows, icon cells and sections,
	in-place refreshes, and rows holding still under the pointer.
--]]

local ADDON, ns = ...
local Skins, Buttons = ns.Skins, ns.Buttons
local View = ns.View
local C = View.C
local PAD, HEADER_H, LANE_H, GAP, COLW, COLPAD, NUMERIC, COLKEY = C.PAD, C.HEADER_H, C.LANE_H, C.GAP, C.COLW, C.COLPAD, C.NUMERIC, C.COLKEY

------------------------------------------------------------------------
-- What this view shows
------------------------------------------------------------------------
function View:IsCached()
	if self:Owner() then return true end   -- (2.6.0-beta4) this window's: the bank window's own while unlinked
	if self.isMain and ns.ui.global then return true end   -- (1.9.0-beta2) Global Inventory: read only
	if self.isMain and self.st.sheet == "Bank" then return true end   -- main's Bank sheet is always the saved view
	if self.isBank and not ns.atBank then return true end
	return false
end

function View:Bags()
	if self.isBank then return ns.BANK_BAGS, true end
	if self.kind == "main" then
		if self.st.sheet == "Bank" then return ns.BANK_BAGS, true end
		return ns.BAGS, false
	end
	return self.opts.bags, self.opts.bank and true or false
end

function View:Records()
	-- (1.9.0-beta2) Global Inventory: every item on your characters (display rows)
	-- (1.9.0-beta4) its own settings: Other Rulesets; the Bank tab (or icon) shows only what's in banks
	if self.isMain and ns.ui.global and ns.Inventory then
		local G = ns.Inventory:Settings()
		return ns.Inventory:GlobalRecords(G.allRealms, self.st.sheet == "Bank" and { bank = true } or nil), nil, false
	end
	-- Your own Gear Sets sheet: every set's slots, worn and banked included.
	if self.kind == "main" and self.st.sheet == "GearSets" and not ns.ui.owner and ns.GearSets and ns.GearSets:Available() then
		return ns.GearSets:SheetRecords(), nil, false
	end
	local bags, bank = self:Bags()
	local want = {}
	for _, b in ipairs(bags) do want[b] = true end
	local src, bagInfo
	local owner = self:Owner()   -- (2.6.0-beta4)
	if owner then
		src, bagInfo = ns:CachedRecords(owner, bank)
	elseif bank and (not ns.atBank or self.isMain) then
		-- The dedicated bank window owns the live bank buttons; the main
		-- window's Bank sheet always reads the saved copy.
		src, bagInfo = ns:CachedRecords(ns:CharKey(), true)
	else
		src = bank and ns.bankItems or ns.items
	end
	local out = {}
	for _, rec in ipairs(src) do if want[rec.bag] then out[#out + 1] = rec end end
	return out, bagInfo, bank
end

local OTHER_KIND_TABS = { Gear = true, Consumables = true, TradeGoods = true, Quest = true, Junk = true }
local function sheetPred(sheet)
	if sheet == "All" or sheet == "Recent" then return function(r) return not (ns.db.hideJunk and r.cat == "Junk") end end
	if sheet == "Bank" then return function() return true end end
	-- Gear Sets: items in a set (another character's saved bags say which).
	if sheet == "GearSets" then return function(r) return ns.GearSets and ns.GearSets:SetsOf(r) ~= nil end end
	-- Other: everything no other visible tab shows (visible kind tabs and your own saved bag tabs; All, Recent,
	-- Gear Sets and Bank don't count).
	if sheet == "Other" then
		local db = ns.db or {}
		local hidden, visible = {}, {}
		for _, t in ipairs(db.hiddenTabs or {}) do hidden[t] = true end
		for _, t in ipairs(db.tabOrder or {}) do if not hidden[t] then visible[t] = true end end
		local kinds, sheets = {}, {}
		for t in pairs(OTHER_KIND_TABS) do if visible[t] then kinds[t] = true end end
		for _, sh in ipairs(db.sheets or {}) do
			if type(sh) == "table" and visible[sh.n] and sh.n ~= "Other" and not (ns.OPTIONAL_TABS and ns.OPTIONAL_TABS[sh.n]) then
				local clean = ns.CleanFilters(sh.f)
				if ns.FilterCount(clean) > 0 or clean.text:find("%S") ~= nil then
					sheets[#sheets + 1] = ns:FilterPredicate(clean, sh.n)
				end
			end
		end
		local S = ns.Sections
		return function(r)
			if r.cat and kinds[r.cat] then return false end
			local kind = (S and S.KindOf) and S:KindOf(r) or r.cat
			if kind and (kinds[kind] or kinds[ns.PARENT_CAT[kind] or ""]) then return false end
			for _, pred in ipairs(sheets) do
				if pred(r) then return false end
			end
			return true
		end
	end
	for _, s in ipairs(ns.db.sheets) do if s.n == sheet then return function() return true end end end
	for _, s in ipairs(ns.db.bankSheets) do if s.n == sheet then return function() return true end end end
	-- (1.5.0-beta9) the Consumables tab includes Split Consumables' sections
	-- (1.10.0-beta5) tabs by kind: an item in one of your own sections stays on its kind's tab, under your section there
	local S = ns.Sections
	return function(r)
		if r.cat == sheet then return true end   -- (as before, whatever the sheet's id is)
		local kind = S and S:KindOf(r) or r.cat
		return kind == sheet or ns.PARENT_CAT[kind] == sheet
	end
end

-- Collapse stacks of the same item into one record. The representative
-- keeps its real bag and slot (so its secure button still works); the
-- count is the total and "where" lists how many stacks there are.
-- (1.7.0-beta12) The representative is the first stack, except while the mailbox's send form or a trade window is open
-- (fullest): then it's the fullest stack that isn't locked, so a right-click sends a full stack and the rest follow
-- (Drop:MoveRest tops up the partial ones). Elsewhere the first, as before: using an item from a full stack would only
-- leave more partial ones.
local function mergeStacks(list, fullest)
	local byId, out, groups = {}, {}, {}
	for _, r in ipairs(list) do
		-- (2.4.0-beta1) a stack you just split off keeps a row of its own (ns:SplitApart, Core/Scanner.lua)
		local key = not r.display and not (ns.SplitApart and ns:SplitApart(r)) and ns.MergeKey(r)
		local g = key and byId[key]
		if not key then
			out[#out + 1] = r   -- display-only rows (the Gear Sets sheet) are never merged
		elseif not g then
			g = { r }
			byId[key] = g
			groups[g] = true
			out[#out + 1] = g
		else
			g[#g + 1] = r
		end
	end
	for i, g in ipairs(out) do
		if groups[g] then
			local rep = g[1]
			if fullest then
				for _, r in ipairs(g) do
					if not r.isLocked and (rep.isLocked or (r.count or 1) > (rep.count or 1)) then rep = r end
				end
			end
			local m = {}
			for k, v in pairs(rep) do m[k] = v end
			m.stacks, m.merged, m.count, m.members = #g, true, 0, {}
			for _, r in ipairs(g) do
				m.count = m.count + (r.count or 1)
				m.members[#m.members + 1] = { bag = r.bag, slot = r.slot, itemID = r.itemID, count = r.count or 1 }
				if (r.firstSeen or 0) > (m.firstSeen or 0) then m.firstSeen = r.firstSeen end
				m.isNew = m.isNew or r.isNew
			end
			out[i] = m
		end
	end
	for _, m in ipairs(out) do
		if (m.stacks or 1) > 1 then m.where = ("%s +%d"):format(m.where or "", m.stacks - 1) end
	end
	return out
end

function View:Filtered()
	local records, bagInfo, bank = self:Records()
	local sheet = self.st.sheet   -- (1.10.0-beta5) a section can be set to show on some tabs only: sections are asked by tab
	local pred, fp = sheetPred(sheet), ns:FilterPredicate(self.st.filters, sheet)
	local shown, total = {}, 0
	-- Sections hidden at vendors or the auction house, while one is open.
	-- hiddenNow counts their items (shown or not, for the note at the end of
	-- the list); hiddenSecs names those sections.
	local anyHide = not self:IsCached() and ns.Sections and ns.Sections:HidingAny()
	local hiding = anyHide and not ns.ui.showHidden
	local hidden, secs, secSeen = 0, {}, {}
	for _, r in ipairs(records) do
		if pred(r) then
			local would = anyHide and ns.Sections:WouldHide(r, sheet)
			if would then
				hidden = hidden + 1
				local label = ns.Sections:Label(ns.Sections:EffectiveSection(r, sheet))
				if not secSeen[label] then secSeen[label] = true; secs[#secs + 1] = label end
			end
			if not (would and hiding) then
				total = total + 1
				if fp(r) then shown[#shown + 1] = r end
			end
		end
	end
	self.hiddenNow, self.hiddenSecs = hidden, secs
	-- (the Gear Sets tab never merges: each row is one set's slot, and one
	-- item in two sets is two rows, not a stack of two)
	if self:Pref("mergeStacks") and self.kind ~= "bag" and self.st.sheet ~= "GearSets" and not (self.isMain and ns.ui.global) then
		-- Merge once; the total counts distinct items, not stacks.
		local all = {}
		for _, r in ipairs(records) do if pred(r) then all[#all + 1] = r end end
		shown = mergeStacks(shown, ns.Drop and ns.Drop.StandsOnFullest and ns.Drop:StandsOnFullest())
		local seen, n = {}, 0
		for _, r in ipairs(all) do
			-- (items hidden at this vendor or auction house aren't counted, as unmerged)
			if not (hiding and ns.Sections:HiddenNow(r, sheet)) then
				local k = r.display and r or ns.MergeKey(r); if not seen[k] then seen[k] = true; n = n + 1 end
			end
		end
		total = n
	end
	-- (issue #35) The Recent tab: what the Recent section lists (the same items and time window, Core/Scanner.lua),
	-- laid out with the window's Sections, so it reads like the other tabs. Merged rows first, as the section does.
	if self.kind == "main" and sheet == "Recent" and not self:IsCached() then shown = ns:RecentRecords(shown) end
	return shown, total, records, bagInfo, bank
end

------------------------------------------------------------------------
-- Column plan
------------------------------------------------------------------------
-- The list's width, for laying out columns. Right after a window opens or
-- changes size the game may not have laid it out yet, and then reports 0 (or
-- says its rect isn't valid). Columns must never be planned from that: it
-- squeezed every column into 200 px and their header names vanished. So a
-- bad read uses the last width trusted for this window (adjusted for the
-- window's current size), and the list is planned again on the next frame,
-- once the real width is there.
local ROW_RETRIES = 10
function View:RowWidth()
	local s = self.scroll
	local w = s:GetWidth() or 0
	local valid = w >= 100 and not (s.IsRectValid and not s:IsRectValid())
	local fw = self.frame:GetWidth() or 0
	if valid then
		w = math.floor(w)
		self.trustedRowWidth = w
		if fw > w then self.rowChrome = fw - w end
		self.rowRetries = 0
		return math.max(200, w)
	end
	local est
	if self.rowChrome and fw - self.rowChrome >= 100 then est = fw - self.rowChrome
	elseif self.trustedRowWidth then est = self.trustedRowWidth
	elseif fw >= 100 + PAD * 2 + 22 then est = fw - PAD * 2 - 22
	else est = 200 end
	self.rowRetries = (self.rowRetries or 0) + 1
	if self.rowRetries <= ROW_RETRIES then
		-- (2.2.1-beta1) a redraw the window asks for itself (View:Refresh, "layout"): the scrollbar re-anchors the list,
		-- its size can't be read until the next frame, and this retry counting as a change let the bar flip forever
		ns:NextFrame("rowwidth:" .. self.name, function() if self.frame:IsShown() then self:Refresh(true, "layout") end end)
	end
	return math.max(200, math.floor(est))
end

-- Called once per view: whenever the list's width really changes (the grip,
-- the Size settings, a skin switch), plan the columns again on the next
-- frame. While the grip is being dragged it waits for the release.
function View:WatchRowWidth()
	if self.rowWatch or not self.scroll then return end
	self.rowWatch = true
	self.scroll:HookScript("OnSizeChanged", function(_, w)
		-- Compared with the raw width the plan was made from (not the plan's
		-- 200 px floor), so a narrow list can't keep asking for rebuilds.
		local made = self.trustedRowWidth
		if self.sizing or not made or not w or w < 100 then return end
		if self.autoWide then return end   -- (2.3.0-beta2) Auto Width: the list's width is not the list area's
		if math.abs(math.floor(w) - made) > 1 then
			-- (2.2.1-beta1) a redraw the window asks for itself (View:Refresh, "layout")
			ns:NextFrame("rowwidth:" .. self.name, function() if self.frame:IsShown() then self:Refresh(true, "layout") end end)
		end
	end)
end

local COL_MIN, COL_MAX, ITEM_MIN = 30, 400, 90
View.COL_MIN, View.ITEM_MIN = COL_MIN, ITEM_MIN   -- (1.6.0-beta7) for View.MinWidthFor
View.DROP_ORDER = { "t", "age", "v", "ah" }   -- (1.6.0) the List view columns a narrow window leaves out first, by default
-- (1.6.0-beta6, Shweep) the player's choice (Settings > Bag Columns or Bank Columns > Narrow Windows), first to go first
function View:AsideOrder()
	local list = self:Pref("colAside")
	if type(list) ~= "table" then return View.DROP_ORDER end
	-- (1.6.0-beta8, Shweep) Qty, like Item, is always shown
	if ns.IndexOf(list, "c") then local out = {}; for _, k in ipairs(list) do if k ~= "c" then out[#out + 1] = k end end; return out end
	return list
end

-- When the fixed columns don't fit beside Item's minimum, they shrink in
-- proportion (none below COL_MIN) just for display: the saved widths are
-- untouched, so a wider window brings them back exactly.
local function squeeze(order, widths, room)
	local free, total = {}, 0
	for _, key in ipairs(order) do if key ~= "n" then free[key] = true; total = total + widths[key] end end
	if total <= room then return false end
	for _ = 1, #order do
		local freeSum, pinned = 0, 0
		for _, key in ipairs(order) do
			if key ~= "n" then if free[key] then freeSum = freeSum + widths[key] else pinned = pinned + widths[key] end end
		end
		local left = room - pinned
		if freeSum <= 0 or left <= 0 then
			for key in pairs(free) do widths[key] = COL_MIN end
			break
		end
		local f = left / freeSum
		local floored = false
		for key in pairs(free) do
			if widths[key] * f < COL_MIN then widths[key] = COL_MIN; free[key] = nil; floored = true end
		end
		if not floored then
			for key in pairs(free) do widths[key] = math.floor(widths[key] * f) end
			break
		end
	end
	return true
end

-- (1.12.1-beta1) The columns this window has as it is set up now, left to right: the ticked ones that can show, and
-- in Global Inventory its own set. This is the first half of View:ColumnPlan, moved out as it was, so that the
-- question "is the list sorted by one of this window's columns?" (ns:ActiveColSort) gets the plan's own answer. It
-- is the list before a narrow window sets columns aside for room: one set aside that way is still the window's.
-- `order`: a list to start from instead of the ticked ones (a small window's two columns).
function View:OfferedColumns(order)
	if not order then
		order = {}
		local cols = self:Pref("cols")
		for _, key in ipairs(self:Pref("colOrder")) do
			-- AH Price only while Auctionator is installed (the tick is kept). (1.12.0-beta1) And a registered column
			-- (Core/Columns.lua: Pawn's) only while it can show something; a key nothing answers for is passed over.
			if key == "n" or (ns.IndexOf(cols, key) and ns.COL_LABEL[key] and ns.Columns:Usable(key)) then order[#order + 1] = key end
		end
		if not ns.IndexOf(order, "n") then table.insert(order, 1, "n") end
	end
	-- (1.9.0-beta2, Shweep) Global Inventory: Who and Where always, right after the item
	if self.isMain and ns.ui.global then
		for _, k in ipairs({ "who", "w" }) do local at = ns.IndexOf(order, k); if at then table.remove(order, at) end end
		-- (1.9.0-beta6) only the columns that mean something there (ns.GLOBAL_COLS), from Global Columns
		for i = #order, 1, -1 do if order[i] ~= "n" and not ns.IndexOf(ns.GLOBAL_COLS, order[i]) then table.remove(order, i) end end
		local at = ns.IndexOf(order, "n") or 0
		table.insert(order, at + 1, "who"); table.insert(order, at + 2, "w")
		-- (1.9.0-beta4, Shweep) and a value. (beta7, Shweep: "Vendor always") Vendor, fixed; AH Price is Global Columns'
		local vat = ns.IndexOf(order, "v")
		if vat then table.remove(order, vat) end
		table.insert(order, at + 3, "v")
	end
	return order
end
function View:OffersColumn(key) return ns.IndexOf(self:OfferedColumns(), key) ~= nil end

-- (2.3.0-beta2) A column's width but Item's, as View:ColumnPlan gives it: its own (dragged), the icon columns' 30, a
-- registered column's asked-for width, or its share of a row this wide (row). Apart so that Auto Width counts it the same.
function View:ColumnWidth(key, row, narrow)
	-- (1.12.0-beta1) a registered column starts at the width it asked for, in pixels
	return self:Pref("colWidths")[key] or ((key == "jk" or key == "fv" or key == "cc") and 30) or ns.Columns:Width(key)
		or math.floor(row * (narrow and 0.18 or COLW[key]))
end
-- Column plan, left to right. Item ("n") can sit anywhere in the order and
-- takes whatever width the fixed columns leave; every other column uses its
-- saved pixel width or a default fraction of the row, squeezed to fit when
-- the window is too narrow for them.
function View:ColumnPlan()
	-- (2.3.0-beta2) Auto Width: the list's width comes from the settings (View:AutoListWidth), not from the list area, and
	-- a column with no width of its own takes its share of View.AUTO_COL_ROW, as View:AutoColumnsWidth counted it
	local auto = self:AutoListWidth()
	self.autoWide = auto and true or nil
	local width = auto or self:RowWidth()
	local narrow = not self.big and width < 360
	local order = self:OfferedColumns(narrow and { "n", "c" } or nil)
	local global = self.isMain and ns.ui.global
	local widths, fixed = {}, 0
	for _, key in ipairs(order) do
		if key ~= "n" then
			local w = self:ColumnWidth(key, auto and View.AUTO_COL_ROW or width, narrow)
			widths[key] = w
			fixed = fixed + w
		end
	end
	local squeezed, dropped = false, {}
	if not narrow then
		-- (1.6.0) A window too narrow for every column at its width first sets aside the columns the player ticked under
		-- Narrow Windows (by default every one but Item and Qty, Type first), one at a time until the rest fit; a wider window
		-- brings them back (nothing saved changes). Only then does what's left shrink to fit.
		for _, key in ipairs(self:AsideOrder()) do
			if fixed <= width - ITEM_MIN then break end
			local at = not (global and (key == "w" or key == "who" or key == "v")) and ns.IndexOf(order, key)
			if at then
				fixed = fixed - widths[key]; widths[key] = nil
				table.remove(order, at); dropped[#dropped + 1] = key
			end
		end
		squeezed = squeeze(order, widths, width - ITEM_MIN)
		if squeezed then fixed = 0; for _, key in ipairs(order) do if key ~= "n" then fixed = fixed + widths[key] end end end
	end
	widths.n = math.max(ITEM_MIN, width - fixed)
	local plan, x = {}, 0
	-- The item menu button (three dots) sits at the left of the Item column.
	local K = (ns.db.itemMenuButton and 12) or 0
	plan.kebab = K > 0
	for _, key in ipairs(order) do
		local w = widths[key]
		if key == "n" then
			plan[#plan + 1] = { key = "n", fs = "colName", x = x + 26 + K, width = w - 26 - K - COLPAD, iconX = x + 2 + K, kebabX = x, colX = x, colW = w }
		else
			-- (1.12.0-beta1) reg: a registered column, whose cell a row makes the first time it is placed; numeric: right
			-- aligned, for BagSmith's own number columns and a registered one that asked for it
			local reg = ns.Columns:Get(key) ~= nil
			plan[#plan + 1] = { key = key, fs = COLKEY[key] or (reg and ns.Columns:Field(key)) or nil, x = x + 4, width = w - 4 - COLPAD, colX = x, colW = w,
				reg = reg or nil, numeric = (NUMERIC[key] or (reg and ns.Columns:Numeric(key))) and true or nil }
		end
		x = x + w
	end
	plan.squeezed = squeezed
	plan.dropped = dropped
	return plan, width
end

function View:LayoutHeader(plan)
	-- (1.9.0-beta8, Shweep) the column headings follow Text Size: their strip grows with the text, never below 20 px
	local headerH = ns.Fonts and ns.Fonts:Grow(HEADER_H) or HEADER_H
	if self.header:GetHeight() ~= headerH then self.header:SetHeight(headerH) end
	for _, b in pairs(self.headerLabels or {}) do if b:GetHeight() ~= headerH then b:SetHeight(headerH) end end
	local visible = {}
	self.headerSeps = self.headerSeps or {}
	self.headerGrips = self.headerGrips or {}
	local si = 0
	local narrowHeader = not self.big
	for i, col in ipairs(plan) do
		local b = self.headerLabels[col.key]
		-- (1.12.0-beta1) a column registered after this window was made gets its heading the first time it is laid
		-- out, in the color the others have now
		if not b and col.reg and self.MakeHeaderLabel then
			b = self.MakeHeaderLabel(col.key, ns.COL_LABEL[col.key] or col.key)
			local like = self.headerLabels.n
			if like and like.text.GetTextColor then local r, g, bl = like.text:GetTextColor(); if r then b.text:SetTextColor(r, g, bl) end end
			b:SetHeight(headerH)
		end
		if b then
			b:ClearAllPoints()
			b:SetPoint("LEFT", self.header, "LEFT", col.key == "n" and col.colX + 4 or col.x, 0)
			b:SetWidth(col.width)
			b.text:SetJustifyH((col.numeric or NUMERIC[col.key]) and "RIGHT" or "LEFT")
			local cs = self.st.colSort
			local iconCol = col.key == "jk" or col.key == "fv" or col.key == "cc"
			b.text:SetText(iconCol and "" or ns.COL_LABEL[col.key] or "Item")
			if iconCol then
				-- Icon headers: the Sell All Junk pouch, the star, the wallet.
				if not b.junkIcon then
					b.junkIcon = b:CreateTexture(nil, "OVERLAY"); b.junkIcon:SetSize(16, 16)
					if col.key == "jk" then ns.Junk:SetColumnIcon(b.junkIcon) else ns.Marks.KINDS[col.key].art(b.junkIcon) end
				end
				-- One family: all three in the header text's color.
				local hr, hg, hb = b.text:GetTextColor()
				b.junkIcon:SetVertexColor(hr or 0.56, hg or 0.55, hb or 0.51)
				-- Centered on the column itself (where its row cells are), not on
				-- the label, which is laid out for text and sits left of center.
				b.junkIcon:ClearAllPoints(); b.junkIcon:SetPoint("CENTER", self.header, "LEFT", col.colX + col.colW / 2, 0); b.junkIcon:Show()
			elseif b.junkIcon then b.junkIcon:Hide() end
			if not b.sortIcon then
				b.sortIcon = b:CreateTexture(nil, "OVERLAY"); b.sortIcon:SetSize(9, 9)
			end
			if cs and cs.key == col.key then
				b.sortIcon:SetTexture("Interface\\AddOns\\BagSmith\\Media\\" .. (cs.dir == "asc" and "ui-sort-up.tga" or "ui-sort-down.tga"))
				b.sortIcon:SetVertexColor(Skins:Accent())
				b.sortIcon:ClearAllPoints()
				if iconCol then b.sortIcon:SetPoint("LEFT", b.junkIcon, "RIGHT", 1, 0)   -- beside the icon, not over it
				elseif col.numeric or NUMERIC[col.key] then b.sortIcon:SetPoint("LEFT", b, "LEFT", 0, 0)
				else b.sortIcon:SetPoint("LEFT", b, "LEFT", b.text:GetStringWidth() + 4, 0) end
				b.sortIcon:Show()
			else
				b.sortIcon:Hide()
			end
			b:Show()
			visible[col.key] = true
			if i > 1 then
				si = si + 1
				local sep = self.headerSeps[si]
				if not sep then
					sep = self.header:CreateTexture(nil, "ARTWORK")
					sep:SetTexture("Interface\\Buttons\\WHITE8X8"); sep:SetVertexColor(1, 1, 1, 0.08); sep:SetWidth(1)
					self.headerSeps[si] = sep
				end
				sep:ClearAllPoints(); sep:SetPoint("TOP", self.header, "TOPLEFT", col.colX, 0); sep:SetPoint("BOTTOM", self.header, "BOTTOMLEFT", col.colX, 0); sep:Show()
			end
		end
	end
	for j = si + 1, #self.headerSeps do self.headerSeps[j]:Hide() end
	self:LayoutColumnGrips(plan, narrowHeader)
	for key, b in pairs(self.headerLabels) do if not visible[key] then b:Hide() end end
	local head = self:Pref("view") == "list" and self.kind ~= "bag"
	if self.header:IsShown() ~= head then
		self.header:SetShown(head)
		if self.PlaceScroll then self:PlaceScroll() end   -- (1.5.5) Icons view reclaims the headers' room; List view gives it back
		-- (1.9.0-beta16, Shweep's first report: "First time swapping to list it also loaded blank") checked as on opening
		if self.frame:IsShown() and self.ScheduleListPlaced then self:ScheduleListPlaced("List or Icons") end
	end
end

-- Column width grips: one on every line between two columns (none at the
-- row's outer edges). Dragging a line moves it with the pointer and changes
-- only the two columns touching it, one wider and the other narrower by the
-- same amount; every other column stays put. Item is still the only column
-- that grows and shrinks with the window, so the row always fills. Limits:
-- 30 to 400 px for a fixed column, 90 px at least for Item. Double-click a
-- line to reset both columns.
local function limits(key) if key == "n" then return ITEM_MIN, math.huge end return COL_MIN, COL_MAX end
local function colName(key) return ns.COL_LABEL[key] or "Item" end

local function onGripDown(g)
	g.dragging = true
	local startX = GetCursorPosition() / UIParent:GetEffectiveScale()
	local widths = g.view:Pref("colWidths")
	-- Squeezed (window too narrow for the saved widths): keep what is on
	-- screen for every column first, so the line can follow the pointer.
	local plan = g.view.columnPlan
	if plan and plan.squeezed then
		for _, c in ipairs(plan) do if c.key ~= "n" then widths[c.key] = c.colW end end
	end
	local a, b = g.left, g.right   -- { key, w } from the plan at the moment of the click
	local minA, maxA = limits(a.key)
	local minB, maxB = limits(b.key)
	local dMin = math.max(minA - a.w, b.w - maxB)
	local dMax = math.min(maxA - a.w, b.w - minB)
	g:SetScript("OnUpdate", function(u)
		local x = GetCursorPosition() / UIParent:GetEffectiveScale()
		local d = math.floor((x - startX) / (u:GetEffectiveScale() / UIParent:GetEffectiveScale()) + 0.5)
		if d < dMin then d = dMin elseif d > dMax then d = dMax end
		local changed = false
		-- Item's width is never saved: it is whatever the fixed columns leave.
		if a.key ~= "n" and widths[a.key] ~= a.w + d then widths[a.key] = a.w + d; changed = true end
		if b.key ~= "n" and widths[b.key] ~= b.w - d then widths[b.key] = b.w - d; changed = true end
		if changed then ns:NextFrame("colresize", function() ns:RefreshViews(true) end) end
	end)
end

function View:LayoutColumnGrips(plan, narrowHeader)
	local headerH = self.header:GetHeight() or HEADER_H   -- (1.9.0-beta8) as tall as the headings' strip
	self.columnPlan = plan
	-- Nothing in the header ever draws past the row's edge.
	if self.header.SetClipsChildren and not self.headerClips then self.header:SetClipsChildren(true); self.headerClips = true end
	local grips = self.headerGrips
	local n = 0
	if not narrowHeader then
		for i = 1, #plan - 1 do
			local left, right = plan[i], plan[i + 1]
			n = i
			local g = grips[i]
			if not g then
				g = CreateFrame("Button", nil, self.header)
				g:SetSize(10, headerH)
				g:SetFrameLevel(self.header:GetFrameLevel() + 5)
				g.tex = g:CreateTexture(nil, "OVERLAY"); g.tex:SetTexture("Interface\\Buttons\\WHITE8X8"); g.tex:SetWidth(2)
				g.tex:SetPoint("TOP", 0, -3); g.tex:SetPoint("BOTTOM", 0, 3)
				local ar, ag, ab = Skins:Accent(); g.tex:SetVertexColor(ar, ag, ab, 0.25)
				g:SetScript("OnEnter", function(s)
					local r1, g1, b1 = Skins:Accent(); s.tex:SetVertexColor(r1, g1, b1, 0.9)
					if ns.HelpTipsOK() then
						GameTooltip:SetOwner(s, "ANCHOR_TOP")
						ns.TipText(GameTooltip, ("Drag to resize %s and %s"):format(colName(s.left.key), colName(s.right.key)))
						ns.TipLine(GameTooltip, "Double-click to reset both", 0.6, 0.6, 0.6)
						GameTooltip:Show()
					end
				end)
				g:SetScript("OnLeave", function(s) if not s.dragging then local r1, g1, b1 = Skins:Accent(); s.tex:SetVertexColor(r1, g1, b1, 0.25) end GameTooltip:Hide() end)
				g:SetScript("OnMouseDown", onGripDown)
				g:SetScript("OnMouseUp", function(s) s.dragging = false; s:SetScript("OnUpdate", nil); local r1, g1, b1 = Skins:Accent(); s.tex:SetVertexColor(r1, g1, b1, 0.25) end)
				g:SetScript("OnDoubleClick", function(s)
					local widths = s.view:Pref("colWidths")
					widths[s.left.key] = nil; widths[s.right.key] = nil
					ns:RefreshViews(true)
				end)
				grips[i] = g
			end
			g.view = self
			g.left = { key = left.key, w = left.colW }
			g.right = { key = right.key, w = right.colW }
			g.colKey = right.key   -- the column to the right of the line
			g:ClearAllPoints(); g:SetPoint("LEFT", self.header, "LEFT", right.colX - 5, 0)
			g:SetHeight(headerH)
			g:Show()
		end
	end
	for j = n + 1, #grips do grips[j]:Hide() end
end

-- Section header values, in one format for the whole window. The item count
-- sits beside the section's name ("Trade Goods (11)"); the right side holds
-- only values: "V:" for the vendor value and "AH:" for the Auctionator total
-- (while a price addon is installed; 2.3.0-beta1, the maintainer's pick A: it
-- used to need that window's AH Price column too), exact amounts, "-" for a
-- missing value. One line when every header has room; otherwise every header
-- stacks them as a small table:
--     V:  6s 27c
--     AH: 19s 70c
-- amounts right-aligned at the edge, labels right-aligned beside them (the
-- colons line up), the amount column as wide as the widest amount in the
-- window so the columns line up from header to header. Only if even that won't
-- fit does the AH total go, then the vendor value. Recent keeps its own words.
-- (1.7.0-beta10, Shweep: "an icon there to hover/click to know data is there", "consistent across all headers by scaling
-- needs") The last step is no longer nothing: every header shows a small coin instead, and hovering or clicking it
-- shows that section's V and AH. One line, then stacked (with AH), then the coin, the same for every header.
local LABEL_GAP, EDGE, COIN = 4, 4, 14
local COIN_TEX = "Interface\\MoneyFrame\\UI-GoldIcon"
local function coinTip(btn)
	local h = btn:GetParent()
	if not (h and ns.TooltipsOK()) then return end
	GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
	ns.TipText(GameTooltip, h.text:GetText() or "", 1, 1, 1)
	ns.TipLine(GameTooltip, "V: " .. tostring(btn.v or "-"), 0.9, 0.9, 0.9)
	if btn.ah then ns.TipLine(GameTooltip, "AH: " .. btn.ah, 0.9, 0.9, 0.9) end
	GameTooltip:Show()
end
local function headerCoin(h)
	if h.valCoin then return h.valCoin end
	local b = CreateFrame("Button", nil, h)
	b:SetSize(COIN, COIN)
	b.tex = b:CreateTexture(nil, "OVERLAY"); b.tex:SetAllPoints(); b.tex:SetTexture(COIN_TEX)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnEnter", coinTip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetScript("OnClick", coinTip)   -- (a click shows the same; it never collapses the section)
	b:Hide()
	h.valCoin = b
	return b
end
-- (1.9.4-beta1, Shweep: "Icon View Compact Mode is not showing AH and V in the section headers - prob would use the coin
-- version tho due to space issues") a Compact View section shows the coin; Recent has no values, so nothing
local function compactCoin(h, i)
	h.sub:Hide(); h.vLabel:Hide(); h.vAmt:Hide(); h.aLabel:Hide(); h.aAmt:Hide()
	if i.recent then
		if h.valCoin then h.valCoin:Hide() end
		return
	end
	local b = headerCoin(h)
	b.v, b.ah = i.v, i.ah
	b:ClearAllPoints(); b:SetPoint("RIGHT", -EDGE, h.rowUp or 0); b:Show()
end
View.COMPACT_COIN_ROOM = COIN + 8   -- the coin and a gap before it: part of a compact section's minimum width
-- (1.9.4-beta2) Show Section Values: off, no header shows its values (no words, no coin); the name's hover does
function View.SectionValuesShown() return not (ns.db and ns.db.sectionValues == false) end
-- (2.7.2-beta1, Shweep: "when vendor and ah prices are not shown in section headers, (turned off, or the coin is shown
-- due to space) can we reduce overall section height?", then "whenever values aren't stacked, no setting") A section's
-- header was 26 tall in every window, and the only thing on it that needs 26 is V over AH, the stacked values below.
-- Everything else (the name, the count and pin, the arrow, a bag's or a gear set's icon, the coin, the Equip and Clear
-- buttons at 18) has room in 20. So a window's headers are LANE_H only while its values are stacked, and
-- View.LANE_SHORT otherwise: values off, the coin, one line, no price addon. One height for the whole window, as the
-- values are one format for the whole window. Above 100% Text Size the short header grows with its title, never past
-- LANE_H, which is what every header was before.
View.LANE_SHORT = 20
-- (2.7.2-beta2, Shweep on beta1: "showing section values does nothing now other than show the coin, can it increase the
-- section header height when turned on if not set to compact for icon view?", then "build the values line under the
-- name") Where V and AH have no room beside a section's name, one line or stacked, they no longer shrink to the coin:
-- they get a line of their own under the name, and the window's headers are View.LANE_LINE taller for it. So a
-- window's headers have one of three heights, by what its values need (mode): nil, one line's room (20); "stacked", V
-- over AH (26); "under", the name's row and a line of values under it (34). The coin is left for Compact View, where a
-- section is as wide as its icons, and for a column too narrow for even that line.
View.LANE_LINE = 14
function View.LaneHeight(mode)
	if mode == true or mode == "stacked" then return LANE_H end
	local need = ns.Fonts and ns.Fonts.LaneNeed and ns.Fonts:LaneNeed() or View.LANE_SHORT
	local short = math.min(LANE_H, math.max(View.LANE_SHORT, need))
	if mode == "under" then
		local line = ns.Fonts and ns.Fonts.LaneLineNeed and ns.Fonts:LaneLineNeed() or View.LANE_LINE
		return short + math.max(View.LANE_LINE, line)
	end
	return short
end
-- How far a header's first row (its arrow, icon, name, count, buttons, coin) stands above the header's middle: nothing,
-- but with a line of values under the name, half that line.
function View.LaneRowUp(mode)
	if mode ~= "under" then return 0 end
	return (View.LaneHeight("under") - View.LaneHeight(nil)) / 2
end
-- The room around a section in Icons view (2.7.2-beta1, Shweep on his Compact View at Icon Size 24, where a row of
-- sections was 70 tall for 24 of icons: "can we slightly reduce padding between sections?", then "1. your suggestions
-- 2. all views", and of the side gap "go from 16 to 14"). air: under a header, over its icons (as it was). under:
-- under a section's last row of icons, after that row's own gap (it was 2, so 8 in all; 6 now, in every view). rows:
-- between rows of sections in Compact View (it was 8). side: between sections side by side, Split View's two columns
-- and a Compact View row (it was 16).
View.SECTION_PAD = { air = 4, under = 0, rows = 4, side = 14 }
-- Writes every header's values in one format for the window and answers which: "single" (one line beside the name),
-- "stacked" (V over AH), "under" (a line of their own under the name), "coin", or nil when no header shows values that
-- way. sized: what the headers are as tall as now ("short", "stacked" or "under"; nil: not yet decided, the layout's
-- own pass). A format that needs a taller header than they have, or another shape of it, is passed over for the coin,
-- and the second answer is then true: lay out again. The third answer is the height the chosen format needs
-- (nil, "stacked" or "under": View.LaneHeight's mode).
local LANE_NEEDS = { stacked = "stacked", under = "under" }
local function writeHeaderValues(infos, sized)
	-- Compact categories: the coin (hover or click for the values; the heading's own tooltip shows them too).
	-- Specials still use their existing notes and controls, with a full row to fit them.
	local shown = View.SectionValuesShown()
	local regular = {}
	for _, i in ipairs(infos) do
		local h = i.h
		local hidden = not shown and not i.recent and not i.emptyCustom and not i.emptySet
		h.compactValues = (i.compact or hidden) and { v = i.v, ah = i.ah } or nil
		if hidden then
			h.sub:Hide(); h.vLabel:Hide(); h.vAmt:Hide(); h.aLabel:Hide(); h.aAmt:Hide()
			if h.valCoin then h.valCoin:Hide() end
		elseif i.compact and not i.emptyCustom and not i.emptySet then
			compactCoin(h, i)
		else
			regular[#regular + 1] = i
		end
	end
	infos = regular
	local anyAH = false
	for _, i in ipairs(infos) do if i.ah then anyAH = true end end
	-- Room the name and its count take on the left.
	-- (a gear set's Equip button sits right after the count, so it counts too)
	local function titleW(h) return (h.textX or 20) - 20 + h.text:GetStringWidth() + 6 + h.count:GetStringWidth() + ((h.equipSet and h.equipSet:IsShown()) and (8 + h.equipSet:GetWidth()) or 0)
		+ ((h.wornTag and h.wornTag:IsShown()) and (10 + h.wornTag:GetStringWidth()) or 0) end
	-- (1.7.0-beta13, the beta12 audit's F1) every format starts from a clean header: the one-line text, the stacked
	-- table and the coin all hidden, so a header never keeps another format's pieces (a pooled header that showed the
	-- coin kept it under stacked values, and the fit test below stops at the first header that doesn't fit)
	local function reset(h)
		h.sub:Hide(); h.vLabel:Hide(); h.vAmt:Hide(); h.aLabel:Hide(); h.aAmt:Hide()
		if h.valCoin then h.valCoin:Hide() end
	end
	local function single(i, text)
		local h = i.h
		reset(h)
		h.sub:ClearAllPoints(); h.sub:SetPoint("RIGHT", -EDGE, h.rowUp or 0)   -- (2.7.2-beta2) on the header's first row
		h.sub:SetText(text)
		h.sub:SetShown(text ~= "")
		return titleW(h) + h.sub:GetStringWidth() + 60 <= i.colW
	end
	-- (2.7.2-beta2) a line of their own under the name, from where the name begins: all the header's width to fit in
	local function under(i)
		local h = i.h
		reset(h)
		h.sub:ClearAllPoints(); h.sub:SetPoint("BOTTOMLEFT", h.textX or 20, 3)
		h.sub:SetText("V: " .. i.v .. (i.ah and (", AH: " .. i.ah) or ""))
		h.sub:Show()
		return (h.textX or 20) + h.sub:GetStringWidth() + EDGE <= i.colW
	end
	local amtW, labelW = 0, 0
	if anyAH then
		for _, i in ipairs(infos) do
			if not i.recent then
				local h = i.h
				h.vAmt:SetText(i.v); amtW = math.max(amtW, h.vAmt:GetStringWidth())
				if i.ah then h.aAmt:SetText(i.ah); amtW = math.max(amtW, h.aAmt:GetStringWidth()) end
				h.vLabel:SetText("V:"); h.aLabel:SetText("AH:")
				labelW = math.max(labelW, h.vLabel:GetStringWidth(), h.aLabel:GetStringWidth())
			end
		end
	end
	local function stacked(i)
		local h = i.h
		reset(h)
		h.vAmt:ClearAllPoints(); h.vAmt:SetPoint("TOPRIGHT", -EDGE, -3); h.vAmt:SetText(i.v); h.vAmt:Show()
		h.vLabel:ClearAllPoints(); h.vLabel:SetPoint("TOPRIGHT", -(EDGE + amtW + LABEL_GAP), -3); h.vLabel:SetText("V:"); h.vLabel:Show()
		if i.ah then
			h.aAmt:ClearAllPoints(); h.aAmt:SetPoint("BOTTOMRIGHT", -EDGE, 3); h.aAmt:SetText(i.ah); h.aAmt:Show()
			h.aLabel:ClearAllPoints(); h.aLabel:SetPoint("BOTTOMRIGHT", -(EDGE + amtW + LABEL_GAP), 3); h.aLabel:SetText("AH:"); h.aLabel:Show()
		else
			h.aAmt:Hide(); h.aLabel:Hide()
		end
		return titleW(h) + labelW + LABEL_GAP + amtW + 60 <= i.colW
	end
	-- (1.7.0-beta10) the coin: the values stay one hover or click away
	local function coin(i)
		local h = i.h
		single(i, "")
		local b = headerCoin(h)
		b.v, b.ah = i.v, i.ah
		b:ClearAllPoints(); b:SetPoint("RIGHT", -EDGE, h.rowUp or 0); b:Show()
		return true
	end
	local formats = { function(i) return single(i, "V: " .. i.v .. (i.ah and (", AH: " .. i.ah) or "")) end }
	local names = { "single" }
	if anyAH then formats[#formats + 1] = stacked; names[#names + 1] = "stacked" end
	formats[#formats + 1] = under; names[#names + 1] = "under"   -- (2.7.2-beta2) before the coin
	formats[#formats + 1] = coin; names[#names + 1] = "coin"
	-- Recent: "Recent (23) [Clear Recent]   also in their sections". Everything
	-- counts toward the fit; when it's short of room the words on the right go
	-- first (the header's tooltip still explains the copies), then the button
	-- shortens to "Clear". The name, count and a working button always stay.
	local function recentFits(i, words, short)
		local h, btn = i.h, i.h.clearRecent
		if btn then
			btn.label:SetText(short and "Clear" or "Clear Recent")
			btn:SetWidth(short and math.max(44, math.ceil(btn.label:GetStringWidth()) + 16) or 86)
		end
		single(i, words and "also in their sections" or "")
		local need = titleW(h) + (btn and (8 + btn:GetWidth()) or 0) + 60
		if words then need = need + 12 + h.sub:GetStringWidth() end
		return need <= i.colW
	end
	for _, i in ipairs(infos) do
		if i.recent and not recentFits(i, true, false) and not recentFits(i, false, false) then recentFits(i, false, true) end
		-- An empty custom section: no values; in icon view, a muted hint.
		if i.emptyCustom then single(i, i.emptyHint and "Empty. Drag an item onto this title." or "") end
		-- A gear set with nothing in your bags: where its items are instead.
		if i.emptySet then single(i, i.setNote or "") end
	end
	local chosen, name, any = formats[#formats], names[#names], false
	for k, f in ipairs(formats) do
		local all = true
		for _, i in ipairs(infos) do
			if not i.recent and not i.emptyCustom and not i.emptySet then
				any = true
				if not f(i) then all = false; break end
			end
		end
		if all then chosen, name = f, names[k]; break end
	end
	-- (2.7.2-beta1) V over AH needs the taller header, (beta2) a line under the name a taller one still: into headers
	-- that are not as tall as the format needs, or are shaped for the other, the coin for now (the values a hover away)
	-- A header 26 tall holds one line as every header did before 2.7.2, so that waits for the next layout; one with a
	-- line to spare under its name does not: lay out again, with what was chosen on the name's row meanwhile.
	local needs = any and LANE_NEEDS[name] or nil
	local cannot = sized ~= nil and needs ~= nil and needs ~= sized
	local wait = cannot or (sized == "under" and needs ~= "under")
	if cannot then chosen, name = formats[#formats], names[#names] end
	for _, i in ipairs(infos) do if not i.recent and not i.emptyCustom and not i.emptySet then chosen(i) end end
	return any and name or nil, wait, needs
end

-- (2.0.0-beta2) The items a sheet would show from this window's own live items, whichever sheet is open now: for the
-- icon picker's Suggested page. A sheet of the player's own is asked through its saved filters, as when it is opened.
function View:SheetItems(id)
	local live = (self.isBank and ns.bankItems or ns.items) or {}
	local pred, fp = sheetPred(id), nil
	for _, s in ipairs(self.isBank and ns.db.bankSheets or ns.db.sheets) do
		if s.n == id then fp = ns:FilterPredicate(ns.CleanFilters(s.f), id) end
	end
	local out = {}
	for _, r in ipairs(live) do
		if not r.empty and r.itemID and pred(r) and (not fp or fp(r)) then out[#out + 1] = r end
	end
	return out
end

-- Refill the rows already on screen without moving anything. With
-- blankGone, a row whose item has left becomes an empty gap.
function View:RefreshInPlace(bank, blankGone)
	local frozen = self:CombatLocked()   -- (2.3.0-beta5) buttons can be shown and hidden unless the game protects the window
	local fp = ns:FilterPredicate(self.st.filters, self.st.sheet)
	local live = bank and ns.bankItems or ns.items
	-- Hidden at this vendor or auction house (the same rule as a full layout).
	local hiding = ns.Sections and ns.Sections:HidingAny() and not ns.ui.showHidden
	local function hidden(r) return hiding and ns.Sections:HiddenNow(r, self.st.sheet) end
	-- Merged totals count exactly what a full refresh would show: this
	-- window's bags, its sheet, and the active filters.
	local pool
	local function mergePool()
		if pool then return pool end
		pool = {}
		local recs = self:Records()
		local pred = sheetPred(self.st.sheet)
		for _, o in ipairs(recs) do if pred(o) and fp(o) and not hidden(o) then pool[#pool + 1] = o end end
		return pool
	end
	local bySlot = {}
	for _, r in ipairs(live) do bySlot[r.bag * 1000 + r.slot] = r end
	for _, b in ipairs(self.used or {}) do
		local old = b.rec
		if old and not old.cached and old.bag and old.slot then
			local r = bySlot[old.bag * 1000 + old.slot]
			-- A blank row (or empty slot cell) whose slot gains an item shows it
			-- at once: its button already uses that slot.
			if old.empty and not r then r = false end
			-- A row's button is bound to its own bag slot, so the row only ever
			-- shows what is in that slot: a merged row whose stack is gone shows
			-- whatever took its place, or blanks, never another stack of the item
			-- (a click would use the slot, not the stack on show). The merged
			-- total returns with the next full layout.
			if old.merged and not r then
				Buttons:Blank(b, { bag = old.bag, slot = old.slot, empty = true })
				if not b:IsShown() and not frozen then b:Show() end
			elseif r then
				local rec = r
				if old.merged and r.itemID == old.itemID and r.quality == old.quality then
					-- Keep the merged total while the layout is frozen.
					rec = {}
					for k, v in pairs(r) do rec[k] = v end
					rec.count, rec.merged, rec.where, rec.stacks, rec.members = 0, true, old.where, 0, {}
					local mk = ns.MergeKey(r)
					for _, o in ipairs(mergePool()) do
						-- (2.4.0-beta4, Shweep on beta3: "they are remerging again") not a stack you split off: it has its own
						-- place, and with the pointer over the window this total read as if it had merged back
						if ns.MergeKey(o) == mk and not (ns.SplitApart and ns:SplitApart(o)) then
							rec.count = rec.count + (o.count or 1); rec.stacks = rec.stacks + 1
							rec.members[#rec.members + 1] = { bag = o.bag, slot = o.slot, itemID = o.itemID, count = o.count or 1 }
						end
					end
				end
				if hidden(r) then
					-- A hidden item never shows as an active row: its button is
					-- hidden (in combat that's blocked, so it's dimmed instead).
					if frozen then Buttons:Fill(b, rec, { dim = true }) else b:Hide() end
				else
					Buttons:Fill(b, rec, { dim = not fp(r) })
					-- Hidden earlier for a hidden item: show it again now its slot
					-- holds something visible.
					if not b:IsShown() and not frozen then b:Show() end
				end
			elseif r == nil and (blankGone or frozen) then
				-- (In combat the row can't be removed, but it mustn't keep showing the old item.)
				Buttons:Blank(b, { bag = old.bag, slot = old.slot, empty = true })
				if not b:IsShown() and not frozen then b:Show() end
			elseif r == false and not b:IsShown() and not frozen then
				-- An empty cell hidden while a hidden item sat in it: the slot is
				-- empty again, so the empty cell shows again.
				Buttons:Blank(b, { bag = old.bag, slot = old.slot, empty = true })
				b:Show()
			end
		end
	end
end

-- Does the filtered list hold an item that has no row on screen yet?
-- Extra stacks of an item already shown as a merged row don't count.
function View:HasArrivals(shown)
	local onScreen, mergedShown = {}, {}
	for _, b in ipairs(self.used or {}) do
		local r = b.rec
		-- (a row hidden for a hidden item isn't on screen)
		if r and not r.empty and r.bag and r.slot and b:IsShown() then
			onScreen[r.bag * 1000 + r.slot] = true
			if r.merged then mergedShown[ns.MergeKey(r)] = true end
		end
	end
	for _, r in ipairs(shown or {}) do
		if r.merged then
			if not mergedShown[ns.MergeKey(r)] then return true end
		elseif r.bag and r.slot and not onScreen[r.bag * 1000 + r.slot] then
			return true
		end
	end
	return false
end

-- Rows hold still while the pointer is over the list: items that leave
-- leave a gap, new items wait, and the list tidies up once the pointer
-- leaves the window. Only item changes are held; searching, settings and
-- clicks on the toolbar still update straight away.
local holdWatcher, holdActive   -- one frame for the life of the session; WoW never frees frames
local function holdTick(f)
	local any = false
	for _, v in pairs(ns.views) do
		if v.held and v.sizing then
			any = true   -- mid-drag: the tidy-up waits for the drag to end
		elseif v.held then
			if not v.frame:IsShown() or not v.frame:IsMouseOver() then v.held = false; v.refreshTag = "tidy-up"; v:Refresh(); v.refreshTag = nil
			else any = true end
		end
	end
	if not any then f:SetScript("OnUpdate", nil); holdActive = false end
end
local function watchHeld()
	if holdActive then return end
	holdWatcher = holdWatcher or CreateFrame("Frame")
	holdActive = true
	holdWatcher:SetScript("OnUpdate", holdTick)
end
ns.WatchHeld = watchHeld

-- (2.2.1-beta1, a player's stutter on 2.2.0: 534 full redraws in 22 seconds, about 24 a second, with nothing in the bags
-- changing; found with a timing probe in their game, and gone with Window Size on Scalable) A redraw the window asks for
-- itself (reason "layout": the scrollbar shown or hidden, the list's width following it) is not a change. Anything else
-- is one, and starts a new generation (View:NoteRealChange). Two guards hang on that:
--   - View:UpdateBarSpace: a bar shown in this generation stays until the next real change, so it can never be shown,
--     hidden and shown again by its own redraws (at their window's size and scale, the list overflowed by 3 px without
--     the bar and fitted with it, and each flip asked for the other);
--   - here: more than View.SELF_LAYOUTS self-asked redraws since the last real change, and the window waits for one
--     (said once under /bs debug). Whatever else could feed such a loop, it can't run on.
View.SELF_LAYOUTS = 12   -- above ROW_RETRIES (10): the size retries on an opening fit under it
function View:NoteRealChange()
	self.layoutGen = (self.layoutGen or 0) + 1
	self.selfLayouts, self.layoutHalted = 0, nil
end
function View:SelfLayoutAllowed()
	if self.layoutHalted then return false end
	self.selfLayouts = (self.selfLayouts or 0) + 1
	if self.selfLayouts > View.SELF_LAYOUTS then
		self.layoutHalted = true
		ns:Debug("%s: its layout kept asking for itself (%d redraws with nothing changed); it waits for a real change", self.name, self.selfLayouts - 1)
		return false
	end
	return true
end
local refresh   -- the redraw itself, below
-- (2.3.0-beta1, the maintainer's pick A: AH on section headers) Each redraw asks the price addon at most once per item:
-- the headers, the AH Price column, the Total row and a sort by AH Price share one memo, started fresh here and
-- dropped when the redraw ends (Core/AH.lua, AH:BeginPass), so no redraw reads another's prices.
-- (2.6.0-beta5, Shweep: "want to get something in 2.6 - any ideas that don't degrade functionality?", and "first check that
-- nothing it changes was a fix for something that broke before") Keep the layout when nothing moves. After a loot or any
-- other change to the items, the window was laid out in full unless the pointer was over it (1.5.0: rows hold still
-- under the pointer; the light refill, View:RefreshInPlace, was used only then), and a full layout is most of what a
-- loot costs (Shweep's /bs perf: about 9 ms of a loot's 11). Now, when everything a full layout lays out would come out
-- the same (the same stacks in the same slots, the same rows in the same sections and order, the same Recent items;
-- never in a window sorted by a column), every row is filled again with the very record a full layout would give it
-- (View:RefillSame), the sections' values are summed again, and the footer and the bag strips brought up to date: what
-- a full layout would draw. Anything else, as before: with the pointer over the window its rows hold still exactly as
-- they have since 1.5.0 (this takes the place only of the full layout made with the pointer away), and a row that isn't
-- as the last layout left it means a full layout. (The audit, Shweep: "Do one more audit of these ideas": the first
-- build refilled through View:RefreshInPlace, the pointer's hold-still refill, which rebuilds a merged row roughly; with
-- Merge Stacks on it left a row's "+1" and stacks stale and rows behind a stack that had gone. tests/refill.lua.)
-- It's the direction planned for 2.2.0's stutter ("item changes that don't move anything ... use the light update whether
-- or not the pointer is over the window"), kept as a plan when that turned out to have another cause (2.2.1).
function View.RowKey(r)
	if r.merged then return "m" .. tostring(ns.MergeKey and ns.MergeKey(r) or r.itemID) end
	return tostring(r.bag) .. ":" .. tostring(r.slot)
end
-- What a full layout of these items would be decided by: which stacks are in this window's bags (all, shown or not: one
-- that comes or goes can open or close an empty slot's place and changes a merged row), and for every row its slot, item,
-- name, rarity, level, section here (gear sets and Favorites among them), and its time where the order goes by time;
-- then 'Recent Items' in order. nil where the order can go by anything (a column's sort: a count, a price, another
-- addon's number): no refill in place there.
function View:LayoutSig(shown, total, cached, all)
	if ns.ActiveColSort and ns:ActiveColSort(self.st, self) then return nil end
	local sortMode = self:Pref("sort")
	local byTime = sortMode == "newest" or sortMode == "oldest"
	local sheet, S = self.st.sheet, ns.Sections
	local parts = { tostring(cached), tostring(self:Owner()), tostring(sheet), tostring(ns.ui.global), tostring(ns.atBank), tostring(S and S.Where and S:Where()),
		tostring(ns.ui.showHidden), tostring(total), tostring(#shown), tostring(self.hiddenNow), table.concat(self.hiddenSecs or {}, ",") }
	for _, r in ipairs(all or {}) do parts[#parts + 1] = tostring(r.bag) .. ":" .. tostring(r.slot) .. ":" .. tostring(r.itemID) end
	-- (2.6.0-beta7, the self-audit, finding 6) and which bag each one is, not only how big (View:BagSetKey): a bag swapped for
	-- another of its size, its items staying in their slots, changes a By Bag section's name, the special bags' section
	-- and what an empty cell's glow says
	for _, bag in ipairs(self:Bags() or {}) do
		local info = ns.bagInfo and ns.bagInfo[bag]
		parts[#parts + 1] = table.concat({ "bag", tostring(bag), tostring(info and info.name), tostring(info and info.kind), tostring(info and info.family), tostring(info and info.size) }, ":")
	end
	parts[#parts + 1] = "rows"
	for _, r in ipairs(shown) do
		local sets = r.gearSets
		if type(sets) == "table" then
			local names = {}
			for k, v in pairs(sets) do names[#names + 1] = tostring(type(k) == "number" and v or k) end
			table.sort(names); sets = table.concat(names, ",")
		end
		parts[#parts + 1] = table.concat({ tostring(r.bag), tostring(r.slot), tostring(r.bagIndex), tostring(r.itemID), tostring(r.link), tostring(r.quality),
			tostring(S and S.EffectiveSection and S:EffectiveSection(r, sheet)), tostring(r.cat), tostring(r.ownCat), byTime and tostring(r.firstSeen) or "",
			tostring(r.ilvl), tostring(r.name), r.merged and ("m" .. tostring(r.stacks)) or "", r.empty and "e" or "", tostring(sets or ""),
			(ns.SplitApart and ns:SplitApart(r)) and "s" or "" }, "\1")
	end
	-- the Recent section's items, which time alone can change
	if self.kind == "main" and ns.db and ns.db.recentSection and sheet ~= "Bank" and sheet ~= "GearSets" and sheet ~= "Recent" then
		for _, r in ipairs(ns:RecentRecords(shown)) do parts[#parts + 1] = "R" .. View.RowKey(r) end
	end
	return table.concat(parts, "\2")
end
-- (2.6.0-beta6) Why a redraw can't be a refill in place, as a short word (nil: it can, if its rows are still as the last
-- layout left them, View:RefillSame). The same tests as before, in the same order of meaning, each with a name now.
View.REFILL_WHY = {
	asked = "a full redraw was asked for", small = "a single bag's window", cached = "another character's bags",
	gearsets = "the Gear Sets tab", colsort = "sorted by a column", bags = "a bag was added or removed",
	combat = "locked in combat", cleaning = "Clean Up is running", held = "holding still under your mouse",
	pointer = "your mouse is over the window", empty = "nothing laid out yet", moved = "something moved",
	rows = "a row changed since the last layout",
	headers = "the section values need a second line now",   -- (2.7.2-beta1; beta2: V over AH, a line under the name, or that line no longer)
}
function View:RefillWhyNot(reason, force, bagsChanged, cached, cleaning, sigNow)
	if reason ~= "items" or force then return "asked" end
	if not self.big then return "small" end
	if cached then return "cached" end
	if self.st.sheet == "GearSets" then return "gearsets" end
	if bagsChanged then return "bags" end
	if self:CombatLocked() then return "combat" end
	if cleaning then return "cleaning" end
	if self.held then return "held" end
	if self.frame:IsMouseOver() then return "pointer" end
	if not (self.used and #self.used > 0) then return "empty" end
	if not sigNow then return "colsort" end   -- (View:LayoutSig gives none for a window sorted by a column)
	if sigNow ~= self.layoutSig then return "moved" end
	return nil
end
-- The item rows a full layout just placed, each with its row's key: what a refill in place may fill again.
function View:NoteLaid()
	local laid = {}
	for _, b in ipairs(self.used or {}) do
		local r = b.rec
		if r and not r.empty and r.bag and r.slot then laid[#laid + 1] = { b = b, key = View.RowKey(r) } end   -- (not a section's name, nor an empty slot)
	end
	self.laid = laid
end
-- Every row the last full layout placed, filled again with the item a full layout would give it now: the same records, to
-- the same Fill. False (nothing changed) if any of those rows isn't as that layout left it (blanked or hidden since, or
-- showing another item) or its item isn't where it was: the caller lays the window out in full instead, as before.
function View:RefillSame(shown)
	local laid = self.laid
	if not laid then return false end
	local byKey = {}
	for _, r in ipairs(shown) do if not r.empty then byKey[View.RowKey(r)] = r end end
	local plan = {}
	for _, e in ipairs(laid) do
		local b, old = e.b, e.b.rec
		if not (old and not old.empty and b.filled and b:IsShown() and View.RowKey(old) == e.key) then return false end
		local r = byKey[e.key]
		if not r or r.bag ~= old.bag or r.slot ~= old.slot or r.itemID ~= old.itemID then return false end
		plan[#plan + 1] = { b, r }
	end
	for _, p in ipairs(plan) do Buttons:Fill(p[1], p[2]) end
	return true
end
-- The sections' values summed again from the items now in their rows, and written as a full layout writes them.
function View:RefreshHeaderValues(shown)
	local infos = self.headerInfos
	if not infos then return end
	local byKey = {}
	for _, r in ipairs(shown) do if not r.empty then byKey[View.RowKey(r)] = r end end
	local ah = ns.AH and ns.AH:Available()
	for _, i in ipairs(infos) do
		if not i.recent and i.keys then
			local value, total = 0, 0
			for _, k in ipairs(i.keys) do
				local r = byKey[k]
				if r then
					if r.sellPrice and not r.hasNoValue then value = value + r.sellPrice * r.count end
					if ah then total = total + (ns.AH:StackValue(r) or 0) end
				end
			end
			i.v = value > 0 and ns.Money(value) or "-"
			i.ah = ah and (total > 0 and ns.Money(total) or "-") or nil
		end
	end
	-- (2.7.2-beta1) into headers as tall as they are; true when the values now need a header these are not (V over AH,
	-- or since beta2 a line under the name, or that line no longer)
	local _, wait = writeHeaderValues(infos, self.laneMode or "short")
	return wait
end
function View:Refresh(force, reason)
	local memo = ns.AH:BeginPass()
	refresh(self, force, reason)
	ns.AH:EndPass(memo)
end
refresh = function(self, force, reason)
	if not self.frame:IsShown() or not Buttons.created then return end
	-- No layout while the grip is held (1.7.3-beta2: the outline is being sized, not the window); letting go lays
	-- out once, then again when sizes settle.
	if self.sizing then self.refreshWanted = true; return end
	-- (2.7.4-beta1) "placed", the rescue's redraw (View:EnsureListPlaced), is no real change either: counted as one, it let
	-- the scrollbar it had just shown go again, and the window flickered for ever
	if reason == "layout" then
		if not self:SelfLayoutAllowed() then return end
	elseif reason ~= "placed" or not self.layoutGen then
		self:NoteRealChange()
	end
	local shown, total, all, bagInfo, bank = self:Filtered()
	local cached = self:IsCached()

	-- A change in the bag set itself (a bag equipped, removed or swapped)
	-- never holds: new slots appear or go, so everything refreshes at once.
	local bagSet = self:BagSetKey(bagInfo)
	local bagsChanged = self.lastBagSet ~= nil and bagSet ~= self.lastBagSet
	self.lastBagSet = bagSet
	-- (1.4.1) ...except while a Clean Up you asked for is rearranging the bags: then everything lays out at once,
	-- so no item shows in its new slot and its old place together until the pointer leaves.
	local cleaning = ns.cleanupUntil and GetTime() < ns.cleanupUntil
	-- (2.6.0-beta5) nothing would move: the rows refilled in place (above View.RowKey)
	local sigNow = (self.big and not cached and self.st.sheet ~= "GearSets") and self:LayoutSig(shown, total, cached, all) or nil
	-- (2.6.0-beta6) and why not, when not: kept for /bs perf and said in the debug log (Shweep's /bs perf on a plain Icons
	-- view of the character's own bags: "not used for this view (a list sorted by a column, or another character's bags)")
	local whyNot = self:RefillWhyNot(reason, force, bagsChanged, cached, cleaning, sigNow)
	if not whyNot and not self:RefillSame(shown) then whyNot = "rows" end
	self.refillWhy = whyNot
	if reason == "items" and not force and whyNot then ns:Debug("%s not refilled in place: %s", self.name, View.REFILL_WHY[whyNot] or whyNot) end
	-- (2.7.2-beta1) the values are refilled with the rows; if they have outgrown one line (V over AH, where a short
	-- header has no room), this is a full layout after all, with the taller headers
	if not whyNot and self:RefreshHeaderValues(shown) then
		whyNot = "headers"; self.refillWhy = whyNot
		ns:Debug("%s not refilled in place: %s", self.name, View.REFILL_WHY[whyNot])
	end
	if not whyNot then
		self:UpdateFooter(bagInfo)
		if self.bagBar and ns.BagBar then ns.BagBar:UpdateStatus(self.bagBar) end
		if self.bankBar and ns.BagBar then for _, b in ipairs(self.bankBar.slots or {}) do if b:IsShown() then ns.BagBar:SlotCount(b) end end end
		self.inPlaceRefills = (self.inPlaceRefills or 0) + 1
		ns:Debug("%s refilled in place: nothing moved", self.name)
		return
	end
	if reason == "items" and not force and not bagsChanged and self.big and not cached and not self:CombatLocked()
		and not cleaning and self.frame:IsMouseOver() and self.used and #self.used > 0 then
		self:RefreshInPlace(bank, true)
		self:UpdateFooter(bagInfo)
		if self.bagBar and ns.BagBar then ns.BagBar:UpdateStatus(self.bagBar) end
		-- (2.4.0-beta1) and the bank strip's counts on its bag pictures
		if self.bankBar and ns.BagBar then for _, b in ipairs(self.bankBar.slots or {}) do if b:IsShown() then ns.BagBar:SlotCount(b) end end end
		self.held = true
		watchHeld()
		-- Something new arrived (dropped in, looted): show it shortly, even if
		-- the pointer stays put, so it never looks lost. Items leaving still
		-- just leave gaps until the pointer moves away.
		if self:HasArrivals(shown) then
			self.arrivalToken = (self.arrivalToken or 0) + 1
			local token = self.arrivalToken
			C_Timer.After(0.25, function()
				if token ~= self.arrivalToken or not self.held then return end
				self.held = false
				self.refreshTag = "arrival"
				ns:RefreshViews()   -- waits on its own if a mouse button is down
				self.refreshTag = nil
			end)
		end
		return
	end

	-- (2.3.0-beta5) Only where the game protects the window (View:CombatLocked): Forever's bags window is laid out in
	-- combat as out of it, so tabs, search, sections and new loot work during a fight.
	if self:CombatLocked() then
		-- Visual-only refresh: refill frames already on screen, dim non-matches.
		self:RefreshInPlace(bank, false)
		local waiting = false
		for _, bg in ipairs(self:Bags()) do if ns.bagInfo[bg] and ns.bagInfo[bg].pendingGrow then waiting = true end end
		self.statusText:SetText(waiting and "Locked in combat; new bag slots appear after" or "Layout locked in combat")
		ns:Safely("layout:" .. self.name, function() self:Refresh(true) end)
		self:UpdateFooter(bagInfo)
		return
	end
	self.held = false   -- a full rebuild lays everything out fresh
	self.layoutSig, self.laid = nil, nil   -- (2.6.0-beta5) remembered again once this layout is done
	local waiting = false
	for _, b in ipairs(self:Bags()) do if ns.bagInfo[b] and ns.bagInfo[b].pendingGrow then waiting = true end end
	self.statusText:SetText(waiting and "New bag slots appear after combat" or "")

	if self.bankBar then
		local h = ns.Bank and ns.Bank:FillBar(self.bankBar) or 0
		self.bankBar:SetHeight(math.max(1, h))
		self.bankBar:SetShown(h > 0)
	end
	if self.bagBar then
		-- The bag strip: the column header sits under it while it's shown.
		local h = ns.BagBar and ns.BagBar:FillBar(self.bagBar) or 0
		self.bagBar:SetHeight(math.max(1, h))
		self.bagBar:SetShown(h > 0)
		if (h > 0) ~= (self.bagBarOpen and true or false) then
			self.bagBarOpen = h > 0
			self:PlaceHeader()
		end
	end
	local plan, width = self:ColumnPlan()
	self.planWidth = width
	self:WatchRowWidth()
	self:LayoutHeader(plan)
	if self.isMain then self:UpdateTotalRow(shown, plan) end   -- (1.9.0-beta8) Global Inventory's Total row
	local height
	local function layout()
		if self.isMain and ns.ui.global then   -- (1.9.0-beta6) Global Inventory's sections: BagSmith's defaults
			return ns:WithDefaultSections(self.Layout, self, shown, all, plan, width, bagInfo, bank, cached)
		end
		return self:Layout(shown, all, plan, width, bagInfo, bank, cached)
	end
	height = layout()
	-- (2.7.2-beta1) The headers were laid out as tall as the window's values needed last time (self.laneMode), and the
	-- values' format is only known once every header is placed (self.laneWant). When the two differ (the first layout
	-- with a price addon in a narrow window, a window resized across the width where V and AH stop fitting on one line),
	-- once more at the right height. The format follows the width and the words, not the headers' height, so the second
	-- pass settles it.
	if self.laneWant ~= self.laneMode then
		self.laneMode = self.laneWant   -- (nil: one line's room; "stacked": V over AH; "under": a line under the name)
		for _, f in ipairs(self.used or {}) do if f.laneId and f.anim then f.anim:Stop() end end   -- (a header sliding to where the first pass put it)
		height = layout()
	end
	-- The list ends at the bottom of its last row: no padding below it, so
	-- there is nothing to scroll past.
	self.contentHeight = height
	self.layoutSig = sigNow   -- (2.6.0-beta5) what this layout laid out
	self:NoteLaid()
	local oldHeight = self.child and self.child.GetHeight and self.child:GetHeight() or 0
	local savedScroll = self.trustedScroll or (self.scroll.GetVerticalScroll and self.scroll:GetVerticalScroll()) or 0
	ns:Debug("%s rebuilt (%s): list height %d -> %d, width %d, scroll %d", self.name, self.refreshTag or reason or (force and "forced") or "update", oldHeight, height, width or 0, math.floor(savedScroll or 0))
	self:Trace("redraw (%s): items %d tall at %d wide, frame %s", self.refreshTag or reason or (force and "forced") or "update", height, width or 0, self.lastChrome and math.floor(self.lastChrome + 0.5) or "?")
	self.child:SetSize(width, math.max(height, 1))
	self:UpdateChrome(shown, total, bagInfo, cached)
	self:UpdateFooter(bagInfo)
	local tabsFor = self.frame:GetHeight() or 0   -- (2.2.0-beta2) the height the tabs are laid out for, just below
	local tabsForW = self.frame:GetWidth() or 0   -- (2.3.0-beta2) and the width: Auto Width can set it just below
	if self.big then self:UpdateTabs(); self:SyncTools() end
	-- Auto size: content height plus chrome, capped by maxH.
	-- (2.0.0-beta30) a list the game hasn't placed yet (just moved by the tabs above) reads no height: the chrome it
	-- had last time for now, and measured again the next frame, once it is placed (the tabs may have taken room from
	-- the list or given it back)
	local sc = self.scroll
	local chrome
	if sc.IsRectValid and not sc:IsRectValid() then
		chrome = self.lastChrome or (self.frame:GetHeight() - sc:GetHeight())
		-- (2.7.4-beta1) not after a rescue's redraw with a chrome to go by: the list's size event measures it once it has its
		-- place (View:ListAreaSized), and a redraw in the very next frame moved everything again
		local known = reason == "placed" and self.lastChrome ~= nil
		if not known then self.chromeRetries = (self.chromeRetries or 0) + 1 end
		if not known and self.chromeRetries <= ROW_RETRIES then
			ns:NextFrame("chrome:" .. self.name, function() if self.frame:IsShown() then self:Refresh(true, "layout") end end)   -- (2.2.1-beta1, as above)
		end
	else
		chrome = self.frame:GetHeight() - sc:GetHeight() - (self.placeNudge or 0)   -- (2.7.4-beta1) the rescue's 1 px isn't the window's
		self.lastChrome, self.chromeRetries = chrome, 0
	end
	self.autoHeight = height + chrome + 4
	self:ApplySize()
	-- (2.2.0-beta2, Shweep: "Choice A") Fit to Items sized the window after the tabs were laid out: on a side they were
	-- planned for the old height and ran past the window's foot when it shrank (a tab with few items, a search with no
	-- results, Travel Mode). A height that changed lays them out again, so the ones that don't fit fold into "more".
	if self.big and (math.abs((self.frame:GetHeight() or 0) - tabsFor) > 0.5 or math.abs((self.frame:GetWidth() or 0) - tabsForW) > 0.5) then self:UpdateTabs() end
	-- (2.3.0-beta2) Auto Width: the tabs just laid out can change what the list's width is kept within (a sidebar of
	-- tabs, a strip outside at the screen's edge); the list is laid out again at the new width, once
	if self.autoWide and math.abs((self:AutoListWidth() or width) - width) > 0.5 then
		ns:NextFrame("autoWidth:" .. self.name, function() if self.frame:IsShown() then self:Refresh(true, "layout") end end)
	end
	-- Only now is the final scroll height known; show the bar only if the
	-- content still overflows it.
	if self.scroll.ScrollBar then
		local visible = self.scroll:GetHeight()
		-- (2.3.0-beta2) with Auto Height, the screen's room is the cap (View:FitHeightCap)
		-- (2.3.0-beta3) and while a search holds the window's size, its held height (View:FitHeight)
		if self.isMain and ns.db.sizeMode == "auto" then visible = self:FitHeight() - chrome - 4
		elseif self.kind == "bag" then visible = math.min(ns.db.bagMaxH, self.autoHeight) - chrome - 4 end
		self:UpdateBarSpace(height, visible)
		self:SyncScrollBar()
		self:RestoreScroll(savedScroll, height, visible)
	end
	-- (2.3.0-beta3) a redraw with nothing narrowed notes the fit a search will hold (View:NoteFullFit)
	if self.isMain then self:NoteFullFit() end
	ns:Fire("VIEW_LAYOUT", self)   -- geometry is valid from here (the plugin API coalesces this into VIEW_UPDATED)
end

-- Which bags exist and their sizes: a change here is a change in the bag set.
function View:BagSetKey(bagInfo)
	local parts = {}
	-- Live views read the live bag sizes (their refresh has no saved bag
	-- info); a saved character's view keeps its saved info.
	local live = not self:IsCached()
	for _, bag in ipairs(self:Bags() or {}) do
		local info = (live and ns.bagInfo[bag]) or (bagInfo and bagInfo[bag])
		parts[#parts + 1] = tostring(bag) .. ":" .. tostring(info and info.size or 0)
	end
	-- (1.6.1, Shweep) a bought bank bag slot has no bag yet, so it changes no size above; it's still a change to the bag
	-- set, so it never holds either: the new empty slot (and the next one for sale) shows the moment the purchase goes
	-- through, not when the pointer leaves the bank window.
	if live and self.bankBar and ns.atBank and ns.Bank and ns.Bank.supported then
		local ok, bought = pcall(ns.Bank.Info, ns.Bank)
		parts[#parts + 1] = "bought:" .. tostring(ok and bought or "?")
	end
	return table.concat(parts, ",")
end

-- Locked cells (bag windows, items hidden at a vendor or the auction house):
-- plain frames, made once and reused, that show the item greyed with a padlock.
function View:LockCell(host, i, rec, x, y, cell)
	self.lockCells = self.lockCells or {}
	local c = self.lockCells[i]
	if not c then
		c = CreateFrame("Frame", nil, host)
		c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetAllPoints(); c.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		c.shade = c:CreateTexture(nil, "ARTWORK", nil, 1); c.shade:SetAllPoints(); c.shade:SetColorTexture(0, 0, 0, 0.45)
		c.lock = c:CreateTexture(nil, "OVERLAY"); c.lock:SetPoint("CENTER")
		c.lock:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-lock.tga")
		c:EnableMouse(true)
		c:SetScript("OnEnter", function(cf)
			if not (cf.rec and ns.TooltipsOK()) then return end
			local where = ns.Sections:Where() == "ah" and "the auction house" or "vendors"
			GameTooltip:SetOwner(cf, "ANCHOR_RIGHT")
			ns.TipText(GameTooltip, cf.rec.name or "Hidden item", 1, 1, 1)
			ns.TipLine(GameTooltip, ("Hidden at %s (%s). Use Show Them at the end of the bags list to show it."):format(where, ns.Sections:Label(ns.Sections:EffectiveSection(cf.rec, self.st and self.st.sheet))), 0.8, 0.8, 0.8, true)
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
		self.lockCells[i] = c
	end
	c:SetParent(host)
	c.rec = rec
	c:ClearAllPoints(); c:SetSize(cell, cell); c:SetPoint("TOPLEFT", host, "TOPLEFT", x, y)
	c.icon:SetTexture(rec.icon); c.icon:SetDesaturated(true)
	c.lock:SetSize(math.floor(cell * 0.6), math.floor(cell * 0.6))
	if ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn() then c.lock:SetVertexColor(1, 0.82, 0) else c.lock:SetVertexColor(0.92, 0.9, 0.86) end
	c:Show()
end
function View:HideLockCells(from)
	for i = (from or 0) + 1, #(self.lockCells or {}) do self.lockCells[i]:Hide() end
end

-- The note at the end of the list while a vendor or the auction house hides
-- some sections: "4 items hidden at this vendor (Gear, Favorites)" with Show
-- Them, then "Showing 4 items..." with Hide Again. Made once per view.
function View:PlaceHiddenNotice(host, y, width)
	local n = self.hiddenNow or 0
	local where = ns.Sections and ns.Sections:Where()
	local note = self.hiddenNote
	if n == 0 or not where then
		if note then note:Hide() end
		return y
	end
	if not note then
		note = CreateFrame("Frame", nil, host)
		note:SetHeight(50)
		note.text = note:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall"))
		note.text:SetPoint("TOP", note, "TOP", 0, -6); note.text:SetJustifyH("CENTER")
		note.btn = ns.TextButton(note, "", 100, function()
			ns.ui.showHidden = not ns.ui.showHidden
			ns:RefreshViews(true)
		end)
		note.btn:SetHeight(22); note.btn:SetPoint("TOP", note.text, "BOTTOM", 0, -6)
		self.hiddenNote = note
	end
	note:SetParent(host)
	note:ClearAllPoints(); note:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -(y + 8)); note:SetWidth(width)
	local place = where == "ah" and "at the auction house" or "at this vendor"
	local items = n == 1 and "1 item" or ("%d items"):format(n)
	if ns.ui.showHidden then
		note.text:SetText(("Showing %s from sections hidden %s"):format(items, place))
		note.btn.label:SetText("Hide Again")
	else
		note.text:SetText(("%s hidden %s (%s)"):format(items, place, table.concat(self.hiddenSecs or {}, ", ")))
		note.btn.label:SetText("Show Them")
	end
	note.text:SetWidth(math.max(80, width - 24)); note.text:SetTextColor(Skins:Color("muted"))
	note.btn:SetWidth(math.ceil(note.btn.label:GetStringWidth()) + 28)
	if note.btn.SetClassic then note.btn:SetClassic(ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn() or false) end
	note.btn:SetActive(false)
	-- Sized from the text as it wraps at this width, plus the button.
	local textH = math.max(12, math.ceil(note.text:GetStringHeight() or 12))
	local h = 6 + textH + 6 + 22 + 6
	note:SetHeight(h)
	note:Show()
	return y + 8 + h + 8
end

-- Lays out lanes/items. Returns content height.
function View:Layout(shown, all, plan, width, bagInfo, bank, cached)
	local db = ns.db
	local host = self.child
	local used, usedSet = {}, {}
	local iconMode = self:Pref("view") == "icons" or self.kind == "bag"
	-- Border textures extend outside Classic cells. Keep both outer columns
	-- inside the scroll viewport, including one pixel of rounding allowance.
	-- Move the whole cell, so numeric anchors and secure hit targets stay aligned.
	local gutter = iconMode and db.skin == "classic" and 3 * Buttons.PixelSize(self.frame) or 0
	local rowH, cell = db.dense and 22 or db.rowHeight, db.iconSize
	-- (1.8.0) a row holds its text: above 100% Text Size, rows grow to fit it (a larger Row Height still applies)
	if ns.Fonts then rowH = math.max(rowH, ns.Fonts:RowNeed()) end
	-- (1.7.5-beta1) a mouse wheel notch: two rows of the list (as tall as the text makes them), or one row of icons (Scroll.lua)
	self.wheelStep = iconMode and (cell + GAP) or (rowH * ns.WHEEL_ROWS)
	local y = 0

	-- Live bags: attach proxies to this host so the buttons draw and clip here.
	-- Bag windows mirror the slots with plain cells instead, so the secure
	-- buttons stay in the main window.
	local bags = self:Bags()
	local mirror = self.kind == "bag" and not cached
	if not cached and not mirror then for _, b in ipairs(bags) do Buttons:AttachBag(b, host) end end

	local grp = self:Pref("grp")
	local compact = iconMode and self.big and grp == "type" and db.compactCategories == true
	self.compactCategories = compact and true or false
	-- The reagent bag is a place, not a type: its own section applies only when
	-- Sections is All. By Type sorts its items by type (and your moves); By
	-- Bag shows every bag as a section anyway.
	local reagentLane = db.reagent == "lane" and grp == "none" and self.kind == "main" and self.st.sheet ~= "Bank"
	local reagentName = ns.bagInfo[ns.REAGENT_BAG] and ns.bagInfo[ns.REAGENT_BAG].name

	-- Slot grid: single-bag icon view with no lanes shows every slot, empties included.
	-- Bag windows are always a plain slot grid (keys included).
	local slotGrid = self.kind == "bag" or (iconMode and not self.big and grp == "none" and db.emptySlots and #bags == 1
		and not (db.keys and (function() for _, r in ipairs(all) do if r.cat == "Keys" then return true end end end)()))
	if slotGrid then
		local bag = bags[1]
		local size = cached and (bagInfo and bagInfo[bag] and bagInfo[bag].size or 0) or (ns.bagInfo[bag] and ns.bagInfo[bag].size or 0)
		local perRow = math.max(1, math.floor((width - 2 * gutter + GAP) / (cell + GAP)))
		if self.kind == "bag" then perRow = math.max(1, math.min(perRow, db.bagCols)) end
		local shownSet = {}
		for _, r in ipairs(shown) do shownSet[r.slot] = r end
		local allSet = {}
		for _, r in ipairs(all) do allSet[r.slot] = r end
		local ci, locks = 0, 0
		for slot = 1, size do
			local b
			if mirror then b = Buttons:GetMirror(host, slot); b:SetID(slot); b.bag = bag
			elseif cached then b = Buttons:GetCached(host, slot) else b = Buttons:Get(bag, slot) end
			if b then
				ci = ci + 1
				local col, row = (ci - 1) % perRow, math.floor((ci - 1) / perRow)
				local x, yy = gutter + col * (cell + GAP), -(row * (cell + GAP))
				local r = allSet[slot]
				-- Hidden at this vendor or auction house: a locked cell instead of the
				-- item's button (greyed icon, padlock, no clicks, no drops), so it
				-- can't be sold or used and doesn't look like room. In combat the
				-- button can't be hidden, so it's only dimmed there.
				local locked = r and not cached and ns.Sections and ns.Sections:HiddenNow(r, self.st.sheet)
				if locked and not self:CombatLocked() then
					b:Hide()
					locks = locks + 1
					self:LockCell(host, locks, r, x, yy, cell)
				else
					Buttons:SetMode(b, "cell")
					b:ClearAllPoints()
					b:SetSize(cell, cell)
					b:SetPoint("TOPLEFT", host, "TOPLEFT", x, yy)
					if r then Buttons:Fill(b, r, { dim = locked or not shownSet[slot] }) else Buttons:Blank(b) end
					b:Show()
					used[#used + 1] = b; usedSet[b] = true
				end
			end
		end
		self:HideLockCells(locks)
		y = math.ceil(ci / perRow) * (cell + GAP)
		self:HideUnused(usedSet, host)
		if self.hiddenNote then self.hiddenNote:Hide() end   -- bag windows lock their hidden items instead
		self.used = used
		return y
	end

	-- Favorites: favorited items move into their own section (like pinned
	-- mail), so they're taken out before the default sections are built.
	-- Recent still lists a newly looted favorite (Recent shows copies).
	local shownAll = shown
	-- Gear sets: items in one of the game's equipment sets go to that set's
	-- section (the first by name when it's in more than one), ahead of
	-- Favorites. Saved bags carry the set names they were saved with.
	-- On the Gear Sets sheet every record already says its set (sheetSet)
	-- and slot, and each set lists every slot, whatever the setting.
	local setLanes
	local GS = ns.GearSets
	local onSheet = self.kind == "main" and self.st.sheet == "GearSets"
	local ownSheet = onSheet and not cached and GS and GS:Available()
	if GS and (GS:Showing() or onSheet) and (self.kind == "main" or self.isBank) then
		local bySet, setOrder, rest = {}, {}, {}
		local function add(name, r)
			if not bySet[name] then bySet[name] = {}; setOrder[#setOrder + 1] = name end
			table.insert(bySet[name], r)
		end
		for _, r in ipairs(shown) do
			-- An item in several sets shows in each. The first is the item's own
			-- button; the others are copies that work the same (like Recent's),
			-- marked so they don't look like more items (Buttons:LinkMark).
			-- Your own sheet's records already say their one set.
			local names = (onSheet and r.sheetSet and { r.sheetSet }) or GS:SetsOf(r)
			if names then
				for i, name in ipairs(names) do
					local rr = r
					if i > 1 then rr = {}; for k, v in pairs(r) do rr[k] = v end; rr.setCopy = true end
					add(name, rr)
				end
			else
				rest[#rest + 1] = r
			end
		end
		local sorter = ns:CurrentSorter(self.st, self:Pref("sort"), self)
		local function bySlot(a, b)
			if (a.setSlot or 99) ~= (b.setSlot or 99) then return (a.setSlot or 99) < (b.setSlot or 99) end
			return (a.name or "") < (b.name or "")
		end
		local function nameOrder(a, b) local la, lb = a.label:lower(), b.label:lower(); if la ~= lb then return la < lb end return a.label < b.label end
		local f = self.st.filters or {}
		local narrowing = ns.FilterCount(f) > 0 or (f.text or "") ~= ""
		local where = ns.Sections and ns.Sections:Where()
		-- (every set shares one Show at Vendor / AH choice: "~gs")
		local function hiddenHere() return where and not ns.ui.showHidden and not ns.Sections:Shown("~gs", where) end
		if ownSheet then
			-- Your own sheet: every set, slot by slot; the title says where
			-- its items are, with Equip when some are in your bags.
			setLanes = {}
			for _, set in ipairs(GS:Sets()) do
				local items = bySet[set.name] or {}
				if (#items > 0 or not narrowing) and (#items > 0 or not hiddenHere()) then
					table.sort(items, bySlot)
					local t = GS:Tally(set)
					local note, worn = GS:EmptyNote(set)
					if t.total > 0 and not worn then note = GS:Places(set) end
					setLanes[#setLanes + 1] = { id = GS.LaneId(set.name), orderId = "~gs", label = set.name, items = items, gearSet = set.name,
						noteOnly = true, setNote = note, allWorn = worn, canEquip = t.bags > 0 }
				end
			end
			if #setLanes == 0 then setLanes = nil end
			shown = rest
		elseif #setOrder > 0 then
			setLanes = {}
			for _, name in ipairs(setOrder) do
				table.sort(bySet[name], onSheet and bySlot or sorter)
				if not onSheet then ns:SplitsBeside(bySet[name]) end   -- (2.4.0-beta5)
				setLanes[#setLanes + 1] = { id = GS.LaneId(name), orderId = "~gs", label = name, items = bySet[name], gearSet = name, canEquip = not cached }
			end
			table.sort(setLanes, nameOrder)
			shown = rest
		end
		-- A set with nothing in your bags (worn, in the bank or missing) still
		-- shows its title in your own bags window, as empty custom sections
		-- do: not while a search or filters narrow the window, not on a
		-- built-in category tab, not By Bag, and not while it's hidden at
		-- this vendor or auction house.
		if not onSheet and not cached and self.kind == "main" and self.st.sheet ~= "Bank" and grp ~= "bag" and GS:Available() then
			local sheet = self.st.sheet
			local savedSheet = false
			for _, s in ipairs(ns.db.sheets or {}) do if s.n == sheet then savedSheet = true end end
			local categorySheet = sheet and sheet ~= "All" and not savedSheet
			if not narrowing and not categorySheet then
				local have = {}
				for _, name in ipairs(setOrder) do have[name] = true end
				for _, set in ipairs(GS:Sets()) do
					local id = GS.LaneId(set.name)
					if not have[set.name] and not hiddenHere() then
						local note, worn = GS:EmptyNote(set)
						setLanes = setLanes or {}
						setLanes[#setLanes + 1] = { id = id, orderId = "~gs", label = set.name, items = {}, gearSet = set.name, noteOnly = true, setNote = note, allWorn = worn }
					end
				end
				if setLanes then table.sort(setLanes, nameOrder) end
			end
		end
	end
	local favLane
	if not cached and db.favSection and ns.Marks and (self.kind == "main" or self.isBank) then
		local favs, rest = {}, {}
		for _, r in ipairs(shown) do
			-- (2.4.1) keys stay in Keys, a favorite or not
			if not r.empty and r.itemID and r.cat ~= "Junk" and r.cat ~= "Keys" and ns.Marks:IsFavorite(r.itemID) then favs[#favs + 1] = r else rest[#rest + 1] = r end
		end
		if #favs > 0 then
			table.sort(favs, ns:CurrentSorter(self.st, self:Pref("sort"), self))
			ns:SplitsBeside(favs)   -- (2.4.0-beta5)
			favLane = { id = "~fav", label = "Favorites", items = favs, favorites = true }
			shown = rest
		end
	end
	-- Pinned sections (1.4.0): in All view, their items leave the main list for their own sections near the top
	-- (not repeated below). By Section moves the pinned sections up as they are; By Bag ignores pins.
	local pins = (ns.Sections and not cached and grp ~= "bag") and ns.Sections:PinnedSet() or {}
	local pinLanes
	if grp == "none" and next(pins) then
		local byPin, rest = {}, {}
		for _, r in ipairs(shown) do
			local id = ns.Sections:CatOn(r, self.st.sheet)   -- (1.10.0-beta5) its section on this tab
			if not r.empty and id and pins[id] then byPin[id] = byPin[id] or {}; table.insert(byPin[id], r) else rest[#rest + 1] = r end
		end
		if next(byPin) then
			pinLanes = {}
			local sorter = ns:CurrentSorter(self.st, self:Pref("sort"), self)
			for id, items in pairs(byPin) do
				table.sort(items, sorter)
				ns:SplitsBeside(items)   -- (2.4.0-beta5)
				pinLanes[#pinLanes + 1] = { id = id, label = ns.Sections:Label(id) or id, items = items, pinnedSection = true }
			end
			shown = rest
		end
	end
	local lanes = ns:BuildLanes(shown, grp, { reagentLane = reagentLane, reagentName = reagentName, sorter = ns:CurrentSorter(self.st, self:Pref("sort"), self),
		sheet = self.st.sheet })   -- (1.10.0-beta5) sections as this tab shows them
	local function insertByOrder(lane)
		local order = {}
		for i, id in ipairs(db.laneOrder) do order[id] = i end
		-- (every gear set shares the one "~gs" place: orderId)
		local mine = order[lane.orderId or lane.id] or 1
		local at = #lanes + 1
		local placed = false
		if mine == 1 then at = 1; placed = true else
			for i, l in ipairs(lanes) do
				local o = order[l.orderId or l.id]
				if o then
					placed = true
					if o > mine then at = i; break else at = i + 1 end
				end
			end
		end
		-- Sections not in Section Order (no sections, or By Bag): above them if
		-- it comes before the first item section in the order, else below.
		if not placed then
			local firstCat
			for i, id in ipairs(db.laneOrder) do if id:sub(1, 1) ~= "~" then firstCat = i; break end end
			at = (firstCat and mine < firstCat) and 1 or (#lanes + 1)
		end
		table.insert(lanes, at, lane)
		-- Beside a special section, an unlabeled list gets an "All Items" header.
		for _, l in ipairs(lanes) do if l.id == "" then l.id, l.label = "~all", "All Items" end end
		return at
	end
	if favLane then insertByOrder(favLane) end
	-- The sets together at Gear Sets' place, in name order.
	if setLanes then
		local at = insertByOrder(setLanes[1])
		for i = 2, #setLanes do at = at + 1; table.insert(lanes, at, setLanes[i]) end
	end
	-- Empty custom sections (Show When Empty), so a new one is visible and
	-- takes drops right away. Not while a search or filters narrow the window,
	-- unless the filter picks that very section (a sheet for it).
	-- (1.4.0-beta3: a pinned custom section always shows, empty or not, in By Section and in All view, whatever its
	-- Show When Empty; only a search or filter that narrows the window, a category sheet, or its own vendor and
	-- auction-house hiding put it aside, as for any section)
	if (grp == "type" or (grp == "none" and next(pins))) and not cached and ns.Sections then
		local f = self.st.filters or {}
		local narrowing = ns.FilterCount(f) > 0 or (f.text or "") ~= ""
		-- A built-in category sheet (Gear, Consumables...) shows only its own
		-- category, so it never gains unrelated custom headings.
		local sheet = self.st.sheet
		local savedSheet = false
		for _, s in ipairs(ns.db.sheets or {}) do if s.n == sheet then savedSheet = true end end
		for _, s in ipairs(ns.db.bankSheets or {}) do if s.n == sheet then savedSheet = true end end
		local categorySheet = sheet and sheet ~= "All" and sheet ~= "Bank" and not savedSheet
		local where = ns.Sections:Where()
		local have = {}
		for _, l in ipairs(lanes) do have[l.id] = true end
		-- (1.4.0-beta5: All view's pinned sections with items join the lanes later; they count as present here, or
		-- a pinned custom section with items would also get an empty copy)
		for _, l in ipairs(pinLanes or {}) do have[l.id] = true end
		for _, c in ipairs(ns.Sections:Customs()) do
			local pinnedHere = pins[c.id] == true
			-- (2.3.0-beta1) a pinned one follows Show Empty Pinned Sections and its own choice (it always showed)
			local eligible = not have[c.id] and ((pinnedHere and ns.Sections:ShowsEmptyPinned(c.id)) or (not pinnedHere and grp == "type" and db.showEmptySections and ns.Sections:ShowsEmpty(c.id)))
				-- hidden here (vendor or auction house), unless Show Hidden
				and not (where and not ns.ui.showHidden and not ns.Sections:Shown(c.id, where))
				-- (1.10.0-beta5) a section set to show on some sheets only: never elsewhere; on a category tab it was set
				-- to show on, it belongs like the tab's own
				and ns.Sections:OnSheet(c, sheet)
				and (not categorySheet or sheet == c.id or c.sheets ~= nil)
				-- searching or filtering hides them, unless the filter is for this section
				and (not narrowing or ((f.text or "") == "" and f.cat and f.cat[c.id]))
			if eligible then insertByOrder({ id = c.id, label = c.name, items = {}, emptyCustom = true, pinnedSection = pinnedHere or nil }) end
		end
	end
	-- Empty slots in icon view (no sections, or sections by bag): live views
	-- only, since an empty slot needs its secure button. They follow the items.
	-- whether this view shows empty slots: the drop overlay offers a free slot when it doesn't (1.4.0-beta2)
	local noEmpty = ns.OPTIONAL_TABS and ns.OPTIONAL_TABS[self.st.sheet]   -- optional subset tabs (Recent, Other) never show empty slots
	self.emptyShown = (iconMode and db.emptySlots and not cached and not onSheet and not noEmpty and grp ~= "type" and ns.FilterCount(self.st.filters) == 0 and (self.st.filters.text or "") == "") and true or false
	if iconMode and db.emptySlots and not cached and not onSheet and not noEmpty and grp ~= "type" and ns.FilterCount(self.st.filters) == 0 and (self.st.filters.text or "") == "" then
		local used = {}
		for _, r in ipairs(all) do used[r.bag * 1000 + r.slot] = true end
		local byLane = {}
		for _, lane in ipairs(lanes) do byLane[lane.id] = lane end
		-- Sort: Off (1.4.0-beta4): the grid follows the bags as they are, so empty slots go where they really are
		-- (into the main list even when it carries its "All Items" title), instead of after the items.
		local offOrder = self:Pref("sort") == "off" and not ns:ActiveColSort(self.st, self)   -- (1.12.0-beta7, B6-A1)
		local touched = {}
		for index, bag in ipairs(bags) do
			local size = ns.bagInfo[bag] and ns.bagInfo[bag].size or 0
			if not (db.keys and bag == ns.KEYRING) then
				for slot = 1, size do
					if not used[bag * 1000 + slot] then
						local rec = { bag = bag, slot = slot, empty = true, bagIndex = index, name = "", quality = 1, count = 0, where = ns.bagInfo[bag].name }
						local id, label = ns:LaneOf(rec, grp, { reagentLane = reagentLane, reagentName = reagentName })
						local lane = byLane[id] or (offOrder and id == "" and byLane["~all"]) or nil
						if not lane then
							lane = { id = id, label = label, pinned = id == "~rb", items = {}, bagIndex = index }
							byLane[id] = lane; lanes[#lanes + 1] = lane
						end
						lane.items[#lane.items + 1] = rec
						touched[lane] = true
					end
				end
			end
		end
		if offOrder then
			local pos = {}
			for i, b in ipairs(bags) do pos[b] = i end
			local function asInBags(a, b)
				local x, y = pos[a.bag] or 99, pos[b.bag] or 99
				if x ~= y then return x < y end
				local s1, s2 = a.slot or 0, b.slot or 0
				if s1 ~= s2 then return s1 < s2 end
				return (a.name or "") < (b.name or "")
			end
			for lane in pairs(touched) do table.sort(lane.items, asInBags) end
			-- (1.4.1) All view, within a session: a slot that joins All Items because its item left a section shown
			-- elsewhere (unpinned, unfavorited, swapped out by a drop) goes to the end of All Items instead of its real
			-- place, so nothing already shown moves. A slot leaving All Items (an item going into a pinned section)
			-- just closes up. A fresh layout (opening the bags, a Clean Up, a change of sort, view or grouping) puts
			-- everything back in its true order.
			local mainLane = grp == "none" and (byLane["~all"] or byLane[""]) or nil
			if mainLane then
				local inMain = {}
				for _, r in ipairs(mainLane.items) do if r.bag and r.slot then inMain[r.bag * 1000 + r.slot] = true end end
				local omitted = {}
				for _, r in ipairs(all) do
					if r.bag and r.slot and not r.empty then
						local k = r.bag * 1000 + r.slot
						if not inMain[k] then omitted[k] = true end
					end
				end
				self.freedSlots = self.freedSlots or {}
				self.freedSeq = self.freedSeq or 0
				if self.lastOmitted then
					-- (numbered as they join, so a later one goes after an earlier one and nothing already shown moves)
					local joined = {}
					for k in pairs(self.lastOmitted) do if inMain[k] and not self.freedSlots[k] then joined[#joined + 1] = k end end
					table.sort(joined)
					for _, k in ipairs(joined) do self.freedSeq = self.freedSeq + 1; self.freedSlots[k] = self.freedSeq end
				end
				for k in pairs(self.freedSlots) do if not inMain[k] then self.freedSlots[k] = nil end end
				self.lastOmitted = omitted
				if next(self.freedSlots) then
					local keep, tail = {}, {}
					for _, r in ipairs(mainLane.items) do
						local k = r.bag and r.slot and (r.bag * 1000 + r.slot)
						if k and self.freedSlots[k] then tail[#tail + 1] = r else keep[#keep + 1] = r end
					end
					table.sort(tail, function(a, b) return self.freedSlots[a.bag * 1000 + a.slot] < self.freedSlots[b.bag * 1000 + b.slot] end)
					for _, r in ipairs(tail) do keep[#keep + 1] = r end
					mainLane.items = keep
				end
			end
		end
	end
	-- Pinned sections first, in Section Order (Recent, placed below, still takes the very top) (1.4.0).
	if next(pins) then
		if pinLanes then for _, l in ipairs(pinLanes) do lanes[#lanes + 1] = l end end
		local order = {}
		for i, id in ipairs(db.laneOrder) do order[id] = i end
		local front, rest = {}, {}
		for _, l in ipairs(lanes) do
			if l.pinnedSection or (grp == "type" and pins[l.id]) then l.pinnedSection = true; front[#front + 1] = l else rest[#rest + 1] = l end
		end
		if #front > 0 then
			table.sort(front, function(a, b) return (order[a.id] or 999) < (order[b.id] or 999) end)
			for _, l in ipairs(rest) do front[#front + 1] = l end
			for i = 1, #front do lanes[i] = front[i] end
			-- beside a pinned section, the unlabeled main list gets its "All Items" header
			local hasAll = false
			for _, l in ipairs(lanes) do if l.id == "~all" then hasAll = true end end
			if not hasAll then for _, l in ipairs(lanes) do if l.id == "" then l.id, l.label = "~all", "All Items"; break end end end
		end
	end
	local laneIdx, cachedIdx, linkIdx = 0, 0, 0
	-- (1.7.0-beta2, Shweep) Highlight Pinned Sections: a background in the accent color behind each pinned section, title
	-- and items, in its column; on the list's own canvas, under every header and button.
	local pinIdx = 0
	self.pinBacks = self.pinBacks or {}
	local pinPool = self.pinBacks[host]
	if not pinPool then pinPool = {}; self.pinBacks[host] = pinPool end
	local collapsedSet = {}
	for _, id in ipairs(self:CollapsedList()) do collapsedSet[id] = true end
	self.laneIds = {}

	-- Recent section (bags window only, optional): items first seen since the
	-- session began (or the last Clear Recent), newest first, pinned at the
	-- top. They also stay in their default section; the copies use their own
	-- secure buttons, so they work exactly like the originals.
	-- It takes its place from Section Order (top by default); sections not in
	-- that order (bags, when grouping By Bag) keep theirs, with Recent at the
	-- top if it's first in the order, otherwise at the bottom.
	if self.kind == "main" and not cached and db.recentSection and self.st.sheet ~= "Bank" and self.st.sheet ~= "GearSets" and self.st.sheet ~= "Recent" then
		local recent = ns:RecentRecords(shownAll)
		if #recent > 0 then
			local lane = { id = "~recent", label = "Recent", items = recent, recent = true }
			local order = {}
			for i, id in ipairs(db.laneOrder) do order[id] = i end
			local mine = order["~recent"] or 1
			local at = #lanes + 1
			if mine == 1 then
				at = 1   -- first in Section Order: always the very top
			else
				for i, l in ipairs(lanes) do
					if order[l.id] then
						if order[l.id] > mine then at = i; break else at = i + 1 end
					end
				end
			end
			table.insert(lanes, at, lane)
			-- Sections: All has one unlabeled list; with Recent beside it, that
			-- list gets an "All Items" header so the two don't run together.
			-- Not in Section Order and not draggable; collapsible like any section.
			for _, l in ipairs(lanes) do
				if l.id == "" then l.id, l.label = "~all", "All Items" end
			end
		end
	end

	-- (1.10.0-beta10, a player's request relayed by Shweep: "All Items" as part of Section Order) Sections: All. All
	-- Items has a place in Section Order ("~all"), and each section beside it shows above it or below it by its own
	-- place: before All Items in the order, above; after it, below. On each side pinned sections still go first, then
	-- the rest in Section Order; Recent, when it is first in the order, still takes the very top. Before this, pinned
	-- sections were always above, and where Favorites and Gear Sets landed depended on which other sections happened
	-- to be showing (Favorites dropped below All Items whenever a Keys section was there).
	if grp == "none" and #lanes > 1 then
		local order = {}
		for i, id in ipairs(db.laneOrder) do order[id] = i end
		local oAll = order["~all"]
		local mainAt
		for i, l in ipairs(lanes) do if l.id == "" or l.id == "~all" then mainAt = i; break end end
		if oAll and mainAt then
			local mainLane = lanes[mainAt]
			local recentFirst = db.laneOrder[1] == "~recent"
			local keys = {}
			for i, l in ipairs(lanes) do
				local k
				if i == mainAt then k = { 2, 0, 0, i }
				elseif l.recent and recentFirst then k = { 0, 0, 0, i }
				-- (Icons view's empty slots, when they have a list of their own after the items: it stays last)
				elseif l.id == "" or l.id == "~all" then k = { 4, 0, 0, i }
				else
					local o = order[l.orderId or l.id]
					-- (a section with no place in Section Order: a pinned one above, as pinned sections always were; any
					-- other stays on the side it was put)
					local above
					if o then above = o < oAll elseif l.pinnedSection then above = true else above = i < mainAt end
					k = { above and 1 or 3, l.pinnedSection and 0 or 1, o or 1e6, i }
				end
				keys[l] = k
			end
			table.sort(lanes, function(a, b)
				local x, y = keys[a], keys[b]
				for j = 1, 4 do if x[j] ~= y[j] then return x[j] < y[j] end end
				return false
			end)
			-- with a section above it, the main list needs its title, or the two run together
			if lanes[1] ~= mainLane and mainLane.id == "" then mainLane.id, mainLane.label = "~all", "All Items" end
		end
	end

	-- (1.9.0-beta3) Global Inventory's accordion: an open item's row per character goes right under it, after sorting,
	-- so no sort can part them
	if self.isMain and ns.ui.global and ns.ui.globalOpen and next(ns.ui.globalOpen) then
		local open = ns.ui.globalOpen
		for _, lane in ipairs(lanes) do
			local out, any = {}, false
			for _, r in ipairs(lane.items or {}) do
				out[#out + 1] = r
				if r.globalKids and open[r.itemID] then any = true; for _, k in ipairs(r.globalKids) do out[#out + 1] = k end end
			end
			if any then lane.items = out end
		end
	end
	-- Icon Split View (optional, icon view): two columns of sections that fill
	-- left to right, top to bottom; each pair is top-aligned and the row is as
	-- tall as its taller section. Falls back to one column when a half can't
	-- fit MIN_HALF_ICONS icons. Recent pairs like any other section.
	local SPAD = View.SECTION_PAD
	local COL_GAP, MIN_HALF_ICONS = SPAD.side, 4   -- (2.7.2-beta1) 14 between two sections side by side (it was 16)
	local laneH = View.LaneHeight(self.laneMode)   -- (2.7.2-beta1) this window's headers: 26 only while V sits over AH; (beta2) 34 with a line of values under the name
	local rowUp = View.LaneRowUp(self.laneMode)   -- (2.7.2-beta2) where a header's first row stands, with that line under it
	local halfW = math.floor((width - COL_GAP) / 2)
	-- (2.3.0-beta2, the maintainer's word on Auto Width: Icons Across counts the whole window) both halves keep halfW, and
	-- under Auto Width the right one stands against the list's right edge, any spare room going in the gap between them
	local rightX = self.autoWide and (width - halfW) or (halfW + COL_GAP)
	local twoCol = not compact and iconMode and self.big and grp ~= "none" and db.splitView
		and math.floor((halfW + GAP) / (cell + GAP)) >= MIN_HALF_ICONS
	self.twoColumn = twoCol and true or false
	local recentIdx = 0

	local headerInfos = {}
	local shardActions = {}
	local function hasShardAction(lane)
		if shardActions[lane] ~= nil then return shardActions[lane] end
		local shardHere = false
		if not lane.recent and not cached and ns.MakeRoom and ns.MakeRoom:IsWarlock() then
			for _, r in ipairs(lane.items) do
				-- (1.7.2-beta1) a merged row of shards counts any of its members in an ordinary bag
				for _, s in ipairs(r.itemID == 6265 and (r.members or { r }) or {}) do
					if s.bag and ns.MakeRoom:BagFamily(s.bag) == 0 then shardHere = true; break end
				end
				if shardHere then break end
			end
			if shardHere then local _, can = ns.MakeRoom:Shards(); shardHere = can > 0 end
		end
		shardActions[lane] = shardHere
		return shardHere
	end
	-- asCompact: this section is drawn as Compact View draws one (its coin in place of its value, a long title cut
	-- short), though the window as a whole is not in Compact View: a pinned section sharing a row in All (beta16)
	local function placeLane(lane, x0, colW, y0, across, asCompact)
		local compact = compact or asCompact
		local y = y0
		if lane.pinnedSection and db.pinnedHighlight then
			pinIdx = pinIdx + 1
			local t = pinPool[pinIdx]
			if not t then t = host:CreateTexture(nil, "BACKGROUND", nil, -8); pinPool[pinIdx] = t end
			lane.pinBack = t
		end
		local open = true
		if lane.id ~= "" then
			laneIdx = laneIdx + 1
			self.laneIds[#self.laneIds + 1] = lane.id
			open = not collapsedSet[lane.id]
			local h = Buttons:GetLane(host, laneIdx)
			-- Pooled headers return to their natural title width outside compact mode.
			if h.compactTitle then
				h.text:SetWidth(0); h.text:SetWordWrap(h.compactWrap ~= false)
				h.compactTitle, h.compactWrap = nil, nil
			end
			local value = 0
			for _, r in ipairs(lane.items) do if r.sellPrice and not r.hasNoValue then value = value + r.sellPrice * r.count end end
			h.laneId = lane.id
			-- A gear set's title: its icon (your own sets) and a muted
			-- "Gear Set:" before the name, so it never looks like a regular section.
			local setIcon = lane.gearSet and not cached and ns.GearSets and ns.GearSets:Find(lane.gearSet)
			setIcon = setIcon and (setIcon.icon or 134400) or nil
			-- (1.12.0-beta1, Shweep: "be nice to add that") a By Bag section's title: its bag's icon, the same way.
			-- Your own bags as they are now; another character's saved bags, and a slot with no picture, stay text.
			if not setIcon and not cached and type(lane.id) == "string" then
				local bag = tonumber(lane.id:match("^bag:(%-?%d+)$"))
				if bag then setIcon = ns:BagIcon(bag) end
			end
			if setIcon then
				if not h.setIcon then
					h.setIcon = h:CreateTexture(nil, "OVERLAY")
					h.setIcon:SetSize(16, 16); h.setIcon:SetPoint("LEFT", 22, 0); h.setIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
				end
				if (h.setIconUp or 0) ~= rowUp then h.setIcon:ClearAllPoints(); h.setIcon:SetPoint("LEFT", 22, rowUp); h.setIconUp = rowUp end   -- (2.7.2-beta2)
				h.setIcon:SetTexture(setIcon); h.setIcon:Show()
			elseif h.setIcon then
				h.setIcon:Hide()
			end
			local shift = setIcon and 42 or 20
			-- (2.7.2-beta2) the header's first row: in its middle, or over a line of values (the count and the buttons hang on the name)
			if (h.textX or 20) ~= shift or (h.rowUp or 0) ~= rowUp then
				h.text:ClearAllPoints(); h.text:SetPoint("LEFT", shift, rowUp); h.textX = shift
				h.arrow:ClearAllPoints(); h.arrow:SetPoint("LEFT", 8, rowUp)
				h.rowUp = rowUp
			end
			if lane.gearSet then
				local m = Skins:Current().muted
				h.text:SetText(("|cff%02x%02x%02xGear Set:|r %s"):format(math.floor(m[1] * 255 + 0.5), math.floor(m[2] * 255 + 0.5), math.floor(m[3] * 255 + 0.5), lane.label))
			else
				h.text:SetText(lane.label)
			end
			local n = 0
			for _, r in ipairs(lane.items) do if not r.empty then n = n + 1 end end
			-- a pinned section says so beside its count, with the pin (1.4.0)
			h.count:SetText(lane.pinnedSection and ("(%d)   |TInterface\\AddOns\\BagSmith\\Media\\ui-pin.tga:12:12|t Pinned"):format(n) or ("(%d)"):format(n))
			h.showAH = nil
			-- The values are written after every header is placed, in one
			-- format for the whole window (see writeHeaderValues above).
			local info = { h = h, colW = colW, recent = lane.recent, emptyCustom = lane.emptyCustom, emptyHint = lane.emptyCustom and iconMode, emptySet = lane.noteOnly, setNote = lane.setNote, compact = compact }
			-- (2.6.0-beta5) its rows, so its values can be summed again in place (View:RefreshHeaderValues)
			info.keys = {}
			for _, r in ipairs(lane.items) do if not r.empty then info.keys[#info.keys + 1] = View.RowKey(r) end end
			if not lane.recent then
				info.v = value > 0 and ns.Money(value) or "-"
				-- (2.3.0-beta1, the maintainer's pick A: AH on section headers) AH whenever a price addon is installed,
				-- in every window and view, whatever the window's columns (it used to need the AH Price column too, which
				-- the default columns leave out). "AH: -" for a section with nothing to sell there stays. Show Section
				-- Values off still hides them on the header (writeHeaderValues); the name's hover still shows them.
				if ns.AH:Available() then
					h.showAH = true
					local total = 0
					for _, r in ipairs(lane.items) do if not r.empty then total = total + (ns.AH:StackValue(r) or 0) end end
					info.ah = total > 0 and ns.Money(total) or "-"
				end
			end
			headerInfos[#headerInfos + 1] = info
			h.arrow:SetTexture("Interface\\AddOns\\BagSmith\\Media\\" .. (open and "ui-chev-down.tga" or "ui-chev-right.tga"))
			local s = Skins:Current()
			local ar, ag, ab = Skins:Accent()
			h.text:SetTextColor(ar, ag, ab); h.accent:SetVertexColor(ar, ag, ab, 0.9); h.sub:SetTextColor(unpack(s.muted)); h.count:SetTextColor(unpack(s.muted)); for _, k in ipairs({ "vLabel", "vAmt", "aLabel", "aAmt" }) do h[k]:SetTextColor(unpack(s.muted)) end; h.arrow:SetVertexColor(unpack(s.muted)); h.line:SetColorTexture(unpack(s.line))
			h.view = self
			if not h.scriptsSet then
				-- Set once per header; they read h.laneId and h.view at click time.
				h:RegisterForClicks("LeftButtonUp", "RightButtonUp")
				h:SetScript("OnClick", function(btn, mouse)
					-- Holding an item: drop it on this section (it goes back to its slot).
					if ns.Sections and ns.Sections:CursorItem() then
						if ns.Sections:DropOnSection(btn.laneId) then return end
					end
					-- (1.9.0-beta5, Shweep: "right clicking a section header in global shows a menu that makes no sense") every
					-- entry changes your profile's sections; Global Inventory's are its own, so no menu there
					if mouse == "RightButton" then
						if ns.Sections and not (btn.view.isMain and ns.ui.global) then ns.Sections:SectionMenu(btn.laneId, btn) end
						return
					end
					btn.view:ToggleLane(btn.laneId)
				end)
				h:SetScript("OnReceiveDrag", function(btn) if ns.Sections then ns.Sections:DropOnSection(btn.laneId) end end)
				-- (1.10.0-beta10) "All Items" is in Section Order now, so its header drags like the others, and a section
				-- can be dropped on it: that moves the section to its other side.
				-- (1.9.0-beta5) not in Global Inventory: a drag there would reorder your profile's sections
				h:SetScript("OnDragStart", function(btn) if btn.view.isMain and ns.ui.global then return end ns.dragLane = btn.laneId; btn:SetAlpha(0.5) end)
				h:SetScript("OnDragStop", function(btn)
					btn:SetAlpha(1)
					local target = ns.FrameUnderCursor("laneId")
					if ns.dragLane and target and target ~= ns.dragLane then
						-- (1.10.0-beta10) All Items' own title: by what's on screen (ns:MoveAllItems)
						if ns.dragLane == "~all" then ns:MoveAllItems(target, btn.view) else ns:ReorderLane(ns.dragLane, target) end
					end
					ns.dragLane = nil
				end)
				-- Headers explain their numbers on hover (Recent, its copies).
				h:SetScript("OnEnter", function(btn)
					-- Holding an item over a section that takes it: say what dropping does.
					local hint = ns.Sections and ns.Sections:DropHint(btn.laneId)
					if hint then
						GameTooltip:SetOwner(btn, "ANCHOR_TOP"); ns.TipText(GameTooltip, hint, 1, 1, 1); GameTooltip:Show()
						btn.dropLit = true; btn.accent:SetVertexColor(1, 1, 1, 1)
						return
					end
					if btn.compactValues and ns.TooltipsOK() then
						GameTooltip:SetOwner(btn, "ANCHOR_TOP")
						ns.TipText(GameTooltip, btn.text:GetText() or "", 1, 1, 1)
						local values = btn.compactValues
						if values.v then ns.TipLine(GameTooltip, "V: " .. values.v, 0.9, 0.9, 0.9) end
						if values.ah then ns.TipLine(GameTooltip, "AH: " .. values.ah, 0.9, 0.9, 0.9) end
						if btn.laneId == "~recent" then
							ns.TipLine(GameTooltip, "Recent items also appear in their default sections.", nil, nil, nil, true)
						end
						GameTooltip:Show()
						return
					end
					if not ns.HelpTipsOK() then return end
					GameTooltip:SetOwner(btn, "ANCHOR_TOP")
					if btn.laneId == "~recent" then
						ns.TipText(GameTooltip, "Recent Items", 1, 1, 1)
						ns.TipLine(GameTooltip, "Items you picked up since you logged in. They're also in their default sections; Clear Recent empties this list without moving or removing anything.", nil, nil, nil, true)
					else
						ns.TipText(GameTooltip, btn.text:GetText() or "", 1, 1, 1)
						if ns.GearSets and ns.GearSets.IsLane(btn.laneId) then
							ns.TipLine(GameTooltip, "A gear set from the game's Equipment Manager: its items that are in your bags. Right-click for more.", nil, nil, nil, true)
						end
						ns.TipLine(GameTooltip, "Vendor (V): what a merchant pays for everything in this section.", nil, nil, nil, true)
						if btn.showAH then ns.TipLine(GameTooltip, ("AH: the total from %s. Items it hasn't priced are left out."):format(ns.AH:SourceName() or "your price addon"), nil, nil, nil, true) end
					end
					GameTooltip:Show()
				end)
				h:SetScript("OnLeave", function(btn)
					GameTooltip:Hide()
					if btn.dropLit then btn.dropLit = nil; btn.accent:SetVertexColor(Skins:Accent()) end
				end)
				h.scriptsSet = true
			end
			-- Recent's own Clear Recent button, beside its title.
			if lane.recent then
				if not h.clearRecent then
					h.clearRecent = ns.TextButton(h, "Clear Recent", 86, function() ns:ClearRecent() end)
					h.clearRecent:SetHeight(18)
					h.clearRecent:SetScript("OnEnter", nil)
				end
				if compact then h.clearRecent.label:SetText("Clear Recent"); h.clearRecent:SetWidth(86) end
				-- Right after the count: "Recent (23) [Clear Recent]".
				h.clearRecent.tip = (db.newdot and db.newdotClearRecent) and "Empties the Recent list and clears the green dots." or "Empties the Recent list."
				h.clearRecent:ClearAllPoints()
				h.clearRecent:SetPoint("LEFT", h.count, "RIGHT", 8, 0)
				h.clearRecent:Show()
			elseif h.clearRecent then
				h.clearRecent:Hide()
			end
			-- Warlocks: Clear Shards on the section holding Soul Shards in ordinary bags.
			local shardHere = hasShardAction(lane)
			if shardHere then
				if not h.clearShards then
					h.clearShards = ns.TextButton(h, "Clear Shards", 86, function() ns.MakeRoom:ShowShards() end)
					h.clearShards:SetHeight(18)
					h.clearShards.tip = "Destroy Soul Shards kept in your ordinary bags (never ones in a soul bag)."
				end
				h.clearShards:ClearAllPoints()
				h.clearShards:SetPoint("LEFT", h.count, "RIGHT", 8, 0)
				h.clearShards:Show()
			elseif h.clearShards then
				h.clearShards:Hide()
			end
			-- A gear set: Equip beside its count (the bags window, your own
			-- live bags; nothing can be equipped from the bank or an alt).
			local GSm = ns.GearSets
			if lane.gearSet and lane.canEquip and GSm and not cached and self.kind == "main" and self.st.sheet ~= "Bank" then
				if not h.equipSet then
					h.equipSet = ns.TextButton(h, "Equip", 54, function(b) ns.GearSets:Equip(b.setName) end)
					h.equipSet:SetHeight(18)
				end
				h.equipSet.setName = lane.gearSet
				GSm.buttons[h.equipSet] = true
				h.equipSet:ClearAllPoints()
				h.equipSet:SetPoint("LEFT", h.count, "RIGHT", 8, 0)
				h.equipSet:Show()
				GSm:PaintButton(h.equipSet)
			elseif h.equipSet then
				h.equipSet:Hide()
			end
			-- A set you're wearing: "Worn" where Equip would be.
			if lane.allWorn then
				if not h.wornTag then
					h.wornTag = h:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall"))
					h.wornTag:SetText("Worn")
				end
				h.wornTag:ClearAllPoints(); h.wornTag:SetPoint("LEFT", h.count, "RIGHT", 10, 0)
				h.wornTag:SetTextColor(unpack(Skins:Current().muted))
				h.wornTag:Show()
			elseif h.wornTag then
				h.wornTag:Hide()
			end
			if compact then
				local actions = (h.clearRecent and h.clearRecent:IsShown() and h.clearRecent:GetWidth() + 8 or 0)
					+ (h.clearShards and h.clearShards:IsShown() and h.clearShards:GetWidth() + 8 or 0)
					+ (h.equipSet and h.equipSet:IsShown() and h.equipSet:GetWidth() + 8 or 0)
					+ (h.wornTag and h.wornTag:IsShown() and h.wornTag:GetStringWidth() + 10 or 0)
					+ ((lane.recent or lane.emptyCustom or lane.noteOnly or not View.SectionValuesShown()) and 0 or View.COMPACT_COIN_ROOM)   -- (1.9.4-beta1) the coin
				local room = math.max(1, colW - shift - 6 - h.count:GetStringWidth() - actions - 4)
				if h.text:GetStringWidth() > room then
					h.compactWrap = not h.text.CanWordWrap or h.text:CanWordWrap()
					h.text:SetWidth(room); h.text:SetWordWrap(false); h.compactTitle = true
				end
			end
			h:ClearAllPoints()
			h:SetSize(colW, laneH)
			h:SetPoint("TOPLEFT", host, "TOPLEFT", x0, -y)
			if h.lastY and h.lastY ~= y and h.host == host and self.animate then
				h.slide:SetOffset(0, y - h.lastY)
				h.anim:Stop(); h.anim:Play()
			end
			h.lastY, h.host = y, host
			h:Show()
			used[#used + 1] = h; usedSet[h] = true
			y = y + laneH + (iconMode and SPAD.air or 0)   -- icon rows get a little air under the header
		end
		if open then
			local function buttonFor(r)
				if lane.recent then recentIdx = recentIdx + 1; return Buttons:GetRecent(recentIdx, r.bag, r.slot, self.name) end
				if cached or r.display then cachedIdx = cachedIdx + 1; return Buttons:GetCached(host, cachedIdx) end
				-- A shared gear set item's second (third...) showing: a copy button.
				if r.setCopy then recentIdx = recentIdx + 1; return Buttons:GetRecent(recentIdx, r.bag, r.slot, self.name) end
				return Buttons:Get(r.bag, r.slot)
			end
			if iconMode then
				local perRow = across or math.max(1, math.floor((colW - 2 * gutter + GAP) / (cell + GAP)))
				for i, r in ipairs(lane.items) do
					local b = buttonFor(r)
					if b then
						b.inLane, b.inView = lane.id, self   -- (1.4.0-beta5: where a drop on it lands)
						Buttons:SetMode(b, "cell")
						b:ClearAllPoints(); b:SetSize(cell, cell)
						local col, row = (i - 1) % perRow, math.floor((i - 1) / perRow)
						b:SetPoint("TOPLEFT", host, "TOPLEFT", x0 + gutter + col * (cell + GAP), -(y + row * (cell + GAP)))
						if r.empty then Buttons:Blank(b, r) else Buttons:Fill(b, r, r.display and { dim = true } or nil) end
						b:Show()
						used[#used + 1] = b; usedSet[b] = true
					end
				end
				y = y + math.ceil(#lane.items / perRow) * (cell + GAP) + SPAD.under   -- (2.7.2-beta1) the rows' own gap, and no more
			else
				for _, r in ipairs(lane.items) do
					local b = buttonFor(r)
					if b then
						b.inLane, b.inView = lane.id, self
						Buttons:SetMode(b, "row")
						b:ClearAllPoints(); b:SetSize(colW, rowH)
						b:SetPoint("TOPLEFT", host, "TOPLEFT", x0, -y)
						Buttons:ApplyColumns(b, plan, rowH)
						Buttons:Fill(b, r)
						Buttons:SetStripe(b, (#used % 2) == 1)
						b:Show()
						used[#used + 1] = b; usedSet[b] = true
						y = y + rowH
					end
				end
			end
		end
		local t = lane.pinBack
		if t then
			lane.pinBack = nil
			local ar, ag, ab = Skins:Accent()
			t:SetColorTexture(ar, ag, ab, db.pinnedHighlightAlpha or 0.15)
			t:ClearAllPoints(); t:SetPoint("TOPLEFT", host, "TOPLEFT", x0, -y0); t:SetSize(colW, math.max(1, y - y0))
			t:Show()
		end
		return y
	end

	-- Compact View's rows for these sections: each as wide as its items need, sharing rows, the rows filled.
	local function placeCompact(list, asCompact)
		-- Measure in the same font objects as the existing name and count.
		if not self.compactMeasure then
			self.compactMeasure = host:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontNormal"))
			self.compactCountMeasure = host:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall"))
			self.compactMeasure:Hide(); self.compactCountMeasure:Hide()
		end
		local boxes = {}
		for i, lane in ipairs(list) do
			local n = 0
			for _, r in ipairs(lane.items) do
				if not r.empty then n = n + 1 end
			end
			self.compactMeasure:SetText(lane.label)
			self.compactCountMeasure:SetText(lane.pinnedSection and ("(%d)   |TInterface\\AddOns\\BagSmith\\Media\\ui-pin.tga:12:12|t Pinned"):format(n) or ("(%d)"):format(n))
			boxes[i] = { count = #lane.items,
				minWidth = 20 + self.compactMeasure:GetStringWidth() + 6 + self.compactCountMeasure:GetStringWidth() + 4 + (hasShardAction(lane) and 94 or 0) + (lane.recent and 94 or 0)
					+ ((lane.recent or lane.emptyCustom or lane.noteOnly or not View.SectionValuesShown()) and 0 or View.COMPACT_COIN_ROOM),   -- (1.9.4-beta1) the coin
				fullWidth = (lane.recent and db.splitViewRecentWide) or (lane.pinnedSection and db.splitViewPinnedWide) or lane.gearSet or lane.noteOnly or lane.emptyCustom }   -- (1.9.1-beta2) Full-Width Pinned
		end
		local planned = ns.CompactCategories.Rows(boxes, width, cell, GAP, gutter, COL_GAP, laneH + SPAD.air + SPAD.under + SPAD.rows)   -- (what a row of sections costs besides its icons)
		ns.CompactCategories.Justify(planned, boxes, width, cell, GAP, gutter, COL_GAP)   -- (1.9.0-beta6) rows fill the width
		for rowIndex, row in ipairs(planned) do
			if rowIndex > 1 then y = y + SPAD.rows end   -- (2.7.2-beta1) 4 between rows of sections (it was 8)
			local x, bottom = 0, y
			for _, p in ipairs(row) do
				bottom = math.max(bottom, placeLane(list[p.index], x, p.width, y, p.across, asCompact))
				x = x + p.width + COL_GAP
			end
			y = bottom
		end
	end
	-- (2.0.0-beta16, Shweep, of a player's report: "Full Width Pinned, when unchecked pinned sections are still full
	-- width if set to Split View or Compact View"; the player "has it in All tab and set to All"; of the two ways
	-- offered, the first "was the right call") In All the two layouts arrange nothing else (every section there is a
	-- row of its own), so the switch looked live and did nothing. With Full-Width Pinned off, the pinned sections
	-- there follow the layout among themselves: two to a row in Split View (one left over keeps the full width, having
	-- nothing to share with), as wide as their items in Compact View. All Items and the rest keep the full width.
	local pinShare = iconMode and self.big and grp == "none" and not db.splitViewPinnedWide
	local pinCompact = pinShare and db.compactCategories == true
	local pinPairs = pinShare and not pinCompact and db.splitView and math.floor((halfW + GAP) / (cell + GAP)) >= MIN_HALF_ICONS
	self.pinnedShare = (pinCompact and "compact") or (pinPairs and "split") or nil
	if compact then
		placeCompact(lanes)
	else
		local inRow, rowTop, rowBottom = false, y, y
		local i = 1
		while i <= #lanes do
			local lane = lanes[i]
			if pinCompact and lane.pinnedSection then
				-- the pinned sections from here to the next section that is not pinned, planned together
				local run = {}
				while lanes[i] and lanes[i].pinnedSection do run[#run + 1] = lanes[i]; i = i + 1 end
				placeCompact(run, true)
			else
				-- (1.7.0-beta2, Shweep) Full-Width Recent: in Split View, Recent spans both columns, a row of its own;
				-- (1.9.1-beta2, Shweep) Full-Width Pinned: each pinned section the same
				if twoCol and ((lane.recent and db.splitViewRecentWide) or (lane.pinnedSection and db.splitViewPinnedWide)) then
					if inRow then y = rowBottom; inRow = false end
					y = placeLane(lane, 0, width, y)
				elseif pinPairs and lane.pinnedSection and (inRow or (lanes[i + 1] and lanes[i + 1].pinnedSection)) then
					if not inRow then
						rowTop = y
						rowBottom = placeLane(lane, 0, halfW, rowTop)
						inRow = true
					else
						rowBottom = math.max(rowBottom, placeLane(lane, rightX, halfW, rowTop))
						y = rowBottom
						inRow = false
					end
				elseif not twoCol then
					if inRow then y = rowBottom; inRow = false end
					y = placeLane(lane, 0, width, y)
				elseif not inRow then
					rowTop = y
					rowBottom = placeLane(lane, 0, halfW, rowTop)
					inRow = true
				else
					rowBottom = math.max(rowBottom, placeLane(lane, rightX, halfW, rowTop))
					y = rowBottom
					inRow = false
				end
				i = i + 1
			end
		end
		if inRow then y = rowBottom end
	end
	for i = pinIdx + 1, #pinPool do pinPool[i]:Hide() end
	-- (2.7.2-beta1) whether the values chose V over AH is kept for View:Refresh, which lays out once more when that is
	-- not the height these headers have (so two lines written here into short headers never reach the screen)
	local format, _, needs = writeHeaderValues(headerInfos)
	self.laneFormat = format
	self.laneWant = needs   -- (nil, "stacked", or since beta2 "under")
	self.headerInfos = headerInfos   -- (2.6.0-beta5) for View:RefreshHeaderValues
	self.animate = false
	self:HideUnused(usedSet, host)
	self.used = used
	y = self:PlaceGearSetsNote(host, y, width, onSheet, #lanes)
	return self:PlaceHiddenNotice(host, y, width)
end

-- The Gear Sets sheet with nothing on it: no sets yet (with a Create Gear
-- Set button), or another character's bags with no set items saved.
-- (1.11.0-beta1, a player: "how do I add another gear set? I can make one, but theres no way to make a second";
-- Shweep: "I will let you keep doing them in the bags too") And under the sets you have: how many of the game's
-- limit they are, and a New Gear Set button that stays. At the limit it is greyed and says why.
function View:PlaceGearSetsNote(host, y, width, show, lanes)
	local note = self.gsNote
	local GSets = ns.GearSets
	local own = not ns.ui.owner and GSets and GSets:Available()
	local have = own and #GSets:Sets() or 0
	local under = show and (lanes or 0) > 0 and have > 0   -- the footer, under the sets
	if not show or ((lanes or 0) > 0 and not under) then
		if note then note:Hide() end
		return y
	end
	if not note then
		note = CreateFrame("Frame", nil, host)
		note.text = note:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlight"))
		note.text:SetPoint("TOP", note, "TOP", 0, -10); note.text:SetJustifyH("CENTER")
		note.btn = ns.TextButton(note, "Create Gear Set", 130, function() if ns.GearSets then ns.GearSets:PromptNew() end end)
		note.btn:SetHeight(22); note.btn:SetPoint("TOP", note.text, "BOTTOM", 0, -10)
		-- (2.3.0-beta1, the plain-words pass, audit #20, as batch 5 #6)
		note.btn.tip = "Saves what you're wearing now as a gear set, except your shirt and tabard."
		-- (1.11.0-beta5) the count, on a line of its own under the note when no set is showing
		note.count = note:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall"))
		note.count:SetPoint("TOP", note.text, "BOTTOM", 0, -4); note.count:SetJustifyH("CENTER"); note.count:Hide()
		self.gsNote = note
	end
	note.count:Hide()
	note.btn:ClearAllPoints(); note.btn:SetPoint("TOP", note.text, "BOTTOM", 0, -10)
	if under then
		local most = GSets:MaxSets()
		local full = have >= most
		note:SetParent(host)
		note:ClearAllPoints(); note:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -(y + 8)); note:SetWidth(width)
		note.text:SetText(("%d of %d gear sets"):format(have, most)); note.text:SetWidth(math.max(80, width - 24)); note.text:SetTextColor(Skins:Color("muted"))
		note.btn.label:SetText("New Gear Set")
		note.btn:Show()
		if note.btn.SetClassic then note.btn:SetClassic(ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn() or false) end
		note.btn:SetActive(false)
		View.GlobalOff(note.btn, full, "New Gear Set", ("You have the most sets the game allows (%d). Delete one to make another."):format(most), false)
		local h = 10 + math.max(14, math.ceil(note.text:GetStringHeight() or 14)) + 10 + 22 + 10
		note:SetHeight(h)
		note:Show()
		return y + 8 + h + 8
	end
	note.btn.label:SetText("Create Gear Set")
	View.GlobalOff(note.btn, false)
	note:SetParent(host)
	note:ClearAllPoints(); note:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -(y + 8)); note:SetWidth(width)
	local mine = not ns.ui.owner and ns.GearSets and ns.GearSets:Available()
	local f = self.st.filters or {}
	local narrowing = ns.FilterCount(f) > 0 or (f.text or "") ~= ""
	local text
	if not mine then text = "No gear set items saved for this character. Log in as them to see their sets."
	elseif #ns.GearSets:Sets() == 0 then text = "No gear sets yet."
	else text = narrowing and "No gear set items match." or "No gear sets yet." end
	-- (1.11.0-beta5, the beta4 audit's B4-3: "New Gear Set disappears if the current search matches nothing") With sets
	-- of your own and none of them showing, the count and New Gear Set stay, as they do under the sets, greyed at the
	-- game's limit. Still nothing for another character's bags.
	local kept = mine and have > 0
	local countH = 0
	if kept then
		local most = GSets:MaxSets()
		note.count:SetText(("%d of %d gear sets"):format(have, most)); note.count:SetWidth(math.max(80, width - 24)); note.count:SetTextColor(Skins:Color("muted"))
		note.count:Show()
		countH = 4 + math.max(12, math.ceil(note.count:GetStringHeight() or 12))
		note.btn:ClearAllPoints(); note.btn:SetPoint("TOP", note.count, "BOTTOM", 0, -10)
		note.btn.label:SetText("New Gear Set")
		View.GlobalOff(note.btn, have >= most, "New Gear Set", ("You have the most sets the game allows (%d). Delete one to make another."):format(most), false)
	end
	note.text:SetText(text); note.text:SetWidth(math.max(80, width - 24)); note.text:SetTextColor(Skins:Color("muted"))
	local withButton = mine and (kept or #ns.GearSets:Sets() == 0)
	note.btn:SetShown(withButton and true or false)
	if withButton then
		if note.btn.SetClassic then note.btn:SetClassic(ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn() or false) end
		note.btn:SetActive(false)
	end
	local h = 10 + math.max(14, math.ceil(note.text:GetStringHeight() or 14)) + countH + (withButton and (10 + 22) or 0) + 10
	note:SetHeight(h)
	note:Show()
	return y + 8 + h + 8
end

function View:HideUnused(usedSet, host)
	for _, b in ipairs(Buttons.all) do
		if not usedSet[b] and b:IsShown() and b:GetParent():GetParent() == host then b:Hide(); b.rec, b.filled = nil, nil end
	end
	for _, b in pairs(Buttons.cached[host] or {}) do if not usedSet[b] then b:Hide() end end
	for _, b in pairs(Buttons.mirrors[host] or {}) do if not usedSet[b] then b:Hide() end end
	-- This window's own copies only (each window has its own pool).
	for _, b in ipairs(Buttons.copyPools[self.name] or {}) do
		if not usedSet[b] and b:IsShown() then b:Hide(); b.rec, b.filled = nil, nil end
	end
	for _, h in pairs(Buttons.lanes[host] or {}) do if not usedSet[h] then h:Hide(); h.lastY = nil end end
end
