--[[
	BagSmith - Frames/Drawer.lua
	Currency drawer: a side panel attached to the main window. Favorites at
	the top (star to unpin, arrows to reorder), then wallet currencies, then
	token items counted from bags and bank.
--]]

local ADDON, ns = ...
local L = ns.L
local Skins = ns.Skins
local Drawer = {}
ns.Drawer = Drawer

local WIDTH, ROW_H = 280, 26
-- Where a currency is kept, as shown (the words themselves are saved with each character: Core/Currency.lua)
local SOURCE = { Wallet = L["Wallet"], Bags = L["Bags"], Bank = L["Bank"], ["Bags and bank"] = L["Bags and bank"] }

local function fs(parent, template, justify)
	local s = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
	s:SetJustifyH(justify or "LEFT"); s:SetWordWrap(false)
	return s
end

function Drawer:Create()
	if self.frame then return end
	local main = ns.Window.main.frame
	local f = CreateFrame("Frame", "BagSmithDrawer", main, "BackdropTemplate")
	-- The Currencies button follows the drawer itself, however it closes.
	local function syncButton() local m = ns.Window.main; if m and m.btnCurrency then m.btnCurrency:SetActive(f:IsVisible() and true or false) end end
	f:HookScript("OnShow", syncButton); f:HookScript("OnHide", syncButton)
	-- (2.5.0-beta25, Shweep on beta24: "Can't get to Currency Panel anymore after opening it") with a controller, the
	-- bags' ways into it and out of it are read again once it opens, closes or changes (Core/Controller.lua)
	-- (2.5.0-beta32) and Filters, open beside the bags where BagSmith put it, moves past it (Popups:FollowBeside)
	local function beside()
		if ns.Controller and ns.Controller.BesideChanged then ns.Controller:BesideChanged() end
		if ns.Popups and ns.Popups.FollowBeside then ns.Popups:FollowBeside() end
	end
	f:HookScript("OnShow", beside); f:HookScript("OnHide", beside)
	f:SetWidth(WIDTH)
	f:SetFrameStrata("HIGH")
	f:EnableMouse(true)
	f:Hide()
	self.frame = f
	-- (skin callback set below, once the title and close button exist)

	f.title = fs(f, "GameFontNormal"); f.title:SetPoint("TOPLEFT", 12, -12); f.title:SetText(L["Currencies"])
	local close = ns.IconButton(f, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Close"], nil)
	ns.WindowCloseIcon(close)   -- (2.0.0-beta19) the larger X every window's close button wears
	close:SetPoint("TOPRIGHT", -8, -8)
	close:SetScript("OnClick", function() Drawer:Hide() end)
	-- Classic: Blizzard's window frame (no portrait), title in the strip.
	f.hint = fs(f); f.hint:SetPoint("TOPLEFT", 12, -34); f.hint:SetPoint("TOPRIGHT", -12, -34)
	-- (1.9.0-beta18, Shweep: "Can't read the entire description text here and no way to expand it") the note wraps;
	-- the list starts below it (Drawer:PlaceList)
	f.hint:SetWordWrap(true); f.hint:SetJustifyV("TOP")

	local scroll = CreateFrame("ScrollFrame", "BagSmithDrawerScroll", f, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 8, -50)
	scroll:SetPoint("BOTTOMRIGHT", -26, 72)
	f.listDown = 0   -- (beta18) how far a wrapped note pushes the list down
	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(WIDTH - 40, 1)
	scroll:SetScrollChild(child)
	ns.WheelStep(scroll, ROW_H * ns.WHEEL_ROWS)   -- (1.7.5-beta1) the wheel: two rows a notch (Init.lua, ns.WheelStep)
	f.scroll, f.child, f.rows, f.heads = scroll, child, {}, {}

	f.import = ns.TextButton(f, L["Import Blizzard Picks"], 150, function()
		local n = ns.Currency:ImportBlizzard()
		ns:Print(L["Imported %d currencies from the Blizzard backpack."], n)
		Drawer:Refresh()
	end)
	f.import:SetHeight(22); f.import:SetPoint("BOTTOMLEFT", 12, 10)
	-- (1.7.0-beta14) the picks are pinned on their own now; the button brings back any you've unpinned
	f.import.tip = L["Pin your Blizzard picks again"]
	-- (2.3.0-beta1, the plain-words pass, batch 5 #8 and audit #14)
	f.import.tipSub = L["Currencies you check Show on Backpack for in the game's currency tab are pinned for you when the bags open. This pins them all again, including any you've unpinned."]

	-- Add Item: track any item as a currency. Type to search items you have
	-- (bags, bank, other characters' saved bags, ones tracked before), or
	-- paste an item link (shift-click an item) or an item ID, then Enter.
	local add = CreateFrame("EditBox", "BagSmithDrawerAdd", f, "SearchBoxTemplate")
	add:SetSize(WIDTH - 24, 22); add:SetAutoFocus(false)
	add:SetPoint("BOTTOMLEFT", 16, 40)
	if add.Instructions then add.Instructions:SetText(L["Add an item as a currency"]) end
	add:SetScript("OnTextChanged", function(box, user) if SearchBoxTemplate_OnTextChanged then SearchBoxTemplate_OnTextChanged(box) end; Drawer:Suggest() end)
	add:SetScript("OnEnterPressed", function(box) Drawer:AddFromBox() end)
	add:SetScript("OnEscapePressed", function(box) box:SetText(""); box:ClearFocus(); Drawer:Suggest() end)
	f.add = add
	f.addHint = fs(f); f.addHint:SetPoint("BOTTOMLEFT", add, "TOPLEFT", -4, 2); f.addHint:SetPoint("BOTTOMRIGHT", add, "TOPRIGHT", 0, 2)
	f.suggest = {}
	-- Shift-clicking an item while the box has focus puts its link in the box.
	if not Drawer.linkHook and type(ChatEdit_InsertLink) == "function" then
		Drawer.linkHook = true
		hooksecurefunc("ChatEdit_InsertLink", function(link) local b = Drawer.frame and Drawer.frame.add; if b and b:HasFocus() and link then b:SetText(link); Drawer:AddFromBox() end end)
	end

	-- Classic: Blizzard's window frame (no portrait), title in the strip.
	-- Its border is thicker than Modern's, so the list, its scrollbar and the
	-- Import button move in to clear it (Modern's spots are put back after).
	f.classicSpec = {
		title = function() return Drawer:Title() end,
		close = function() Drawer:Hide() end,
		hide = { f.title, close },
		moves = {
			{ scroll, function()
				scroll:ClearAllPoints()
				scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -50 - (f.listDown or 0))
				scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -32, 78)
			end },
			{ add, function() add:ClearAllPoints(); add:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 20, 44) end },
			{ f.import, function() f.import:ClearAllPoints(); f.import:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 14) end },
		},
		restore = function() Skins:ApplyBackdrop(f) end,
	}
	Skins:Register(f, function(fr)
		Skins:ApplyBackdrop(fr)
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
		Drawer:Refresh()   -- rows follow the list's width in either skin
	end)
end

-- Row width: Modern's list is 240 wide; Classic's is 10 narrower to clear
-- its border, so the rows shrink with it and the reorder arrows stay inside.
local function rowWidth(f)
	local st = f.classicState
	return (st and st.on) and (WIDTH - 50) or (WIDTH - 40)
end

local function head(f, i, text, sub)
	local h = f.heads[i]
	if not h then
		h = CreateFrame("Frame", nil, f.child); h:SetSize(WIDTH - 40, 22)
		h.text = fs(h, "GameFontNormalSmall"); h.text:SetPoint("LEFT", 2, -2)
		h.sub = fs(h, nil, "RIGHT"); h.sub:SetPoint("RIGHT", -2, -2)
		h.line = h:CreateTexture(nil, "ARTWORK"); h.line:SetPoint("BOTTOMLEFT"); h.line:SetPoint("BOTTOMRIGHT"); h.line:SetHeight(1)
		f.heads[i] = h
	end
	h:SetWidth(rowWidth(f))
	h.text:SetText(text); h.sub:SetText(sub or "")
	h.text:SetTextColor(Skins:Color("heading")); h.sub:SetTextColor(Skins:Color("muted")); h.line:SetColorTexture(Skins:Color("line"))
	return h
end

local function row(f, i)
	local r = f.rows[i]
	if r then return r end
	r = CreateFrame("Frame", nil, f.child); r:SetSize(WIDTH - 40, ROW_H)
	r.star = CreateFrame("Button", nil, r); r.star:SetSize(18, 18); r.star:SetPoint("LEFT", 0, 0)
	-- The pin: currencies pinned to the bag footer (item Favorites are the star).
	r.star.tex = r.star:CreateTexture(nil, "ARTWORK"); r.star.tex:SetAllPoints(); r.star.tex:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-pin.tga")
	r.star:SetScript("OnEnter", function(b)
		if not ns.TooltipsOK() then return end
		GameTooltip:SetOwner(b, "ANCHOR_TOP")
		ns.TipText(GameTooltip, ns.Currency:IsFavorite(b:GetParent().key) and L["Unpin"] or L["Pin to Footer"])
		GameTooltip:Show()
	end)
	r.star:SetScript("OnLeave", function() GameTooltip:Hide() end)
	r.star:SetScript("OnClick", function(b) ns.Currency:ToggleFavorite(b:GetParent().key); Drawer:Refresh() end)
	-- (1.9.0-beta4) In Global Inventory a row's tooltip says who has how many
	r:EnableMouse(true)
	r:SetScript("OnEnter", function(self)
		-- (1.9.1-beta1, Shweep: "yes to showing both places") in your own bags too, when anyone else has it
		local per, total = self.per, self.total
		if not per and not self.kid and ns.Currency and ns.Currency.Breakdown then per, total = ns.Currency:Breakdown(self.key) end
		if not (per and ns.TooltipsOK()) then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddDoubleLine(self.nameText or "", L["Total: %d"]:format(total or 0), 1, 0.82, 0, 0.55, 0.78, 1)
		for _, p in ipairs(per) do
			local cr, cg, cb = ns.ClassColor(p.class)
			GameTooltip:AddDoubleLine((ns.Inventory and ns.Inventory.ClassIcon(p.class) or "") .. (p.name or "?"), tostring(p.count), cr, cg, cb, 1, 1, 1)
		end
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- (1.9.0-beta18) In Global Inventory a currency more than one character has opens into a row per character
	r:SetScript("OnMouseUp", function(self, button)
		if button ~= "LeftButton" or not self.kids then return end
		Drawer.open = Drawer.open or {}
		Drawer.open[self.key] = not Drawer.open[self.key] or nil
		Drawer:Refresh()
	end)
	ns.HoverWash(r.star, 0)
	r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", r.star, "RIGHT", 4, 0)
	r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	r.name = fs(r); r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0); r.name:SetPoint("RIGHT", -100, 4)
	r.src = fs(r); r.src:SetPoint("LEFT", r.icon, "RIGHT", 6, -9); r.src:SetPoint("RIGHT", -100, -9)
	r.count = fs(r, nil, "RIGHT"); r.count:SetPoint("RIGHT", -46, 0); r.count:SetWidth(52)
	r.up = ns.IconButton(r, "Interface\\AddOns\\BagSmith\\Media\\ui-chev-up.tga", L["Move Up"], function(b) ns.Currency:MoveFavorite(b:GetParent().key, -1); Drawer:Refresh() end)
	r.up:SetSize(20, 20); r.up:SetPoint("RIGHT", -20, 0)
	r.down = ns.IconButton(r, "Interface\\AddOns\\BagSmith\\Media\\ui-chev-down.tga", L["Move Down"], function(b) ns.Currency:MoveFavorite(b:GetParent().key, 1); Drawer:Refresh() end)
	r.down:SetSize(20, 20); r.down:SetPoint("RIGHT", 0, 0)
	r.remove = ns.IconButton(r, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Stop Tracking"], function(b) ns.Marks:Untrack(b:GetParent().id); Drawer:Refresh() end)
	r.remove:SetSize(16, 16); r.remove:SetPoint("RIGHT", -2, 0)
	-- (2.5.0-beta24) with a controller the row is the stop: Select pins it, More Actions has the rest (Core/Controller.lua)
	if ns.Controller and ns.Controller.DrawerRowMade then ns.Controller:DrawerRowMade(r) end
	f.rows[i] = r
	return r
end

-- (1.9.0-beta4, Shweep: "confirm whose currencies") The title names whose they are: yours, the character you're viewing,
-- or Global Inventory's (every character's).
function Drawer:Title()
	if ns.ui.global and not ns.ui.owner then return L["Global Currencies"] end
	local data = ns.ui.owner and BagSmithDB.cache[ns.ui.owner]
	local name = data and data.name or (ns.DisplayName and ns:DisplayName("player")) or ""
	local first = name:match("^(%S+)") or name
	return first ~= "" and L["%s's Currencies"]:format(first) or L["Currencies"]
end
function Drawer:Refresh()
	local f = self.frame
	if not f or not f:IsShown() then return end
	local owner = ns.ui.owner
	local global = ns.ui.global and not owner
	local favs, all = ns.Currency:Favorites(owner)
	local favSet = {}
	for _, e in ipairs(favs) do favSet[e.key] = true end
	local main = ns.Window.main
	f.title:SetText(self:Title())
	if ns.Classic and ns.Classic.Retitle then ns.Classic:Retitle(f, f.title:GetText()) end
	if global then
		f.hint:SetText(#favs > 0 and L["Pinned currencies show in Global Inventory's footer, totalled for all your characters."] or L["All your characters' currencies. Pin one to show it in Global Inventory's footer."])
	else
		f.hint:SetText(#favs > 0 and L["%d of %d pinned fit in the footer"]:format(main.favShown or 0, #favs) or L["Pin a currency to show it in the bag footer."])
	end
	f.hint:SetTextColor(Skins:Color("muted"))
	self:PlaceList()

	local y, ri, hi = 0, 0, 0
	local ar, ag, ab = Skins:Accent()
	local arrow = function(open) return ("|TInterface\\AddOns\\BagSmith\\Media\\%s:12:12:0:0:64:64:0:64:0:64:%d:%d:%d|t "):format(open and "ui-chev-down.tga" or "ui-chev-right.tga",
		math.floor(ar * 255 + 0.5), math.floor(ag * 255 + 0.5), math.floor(ab * 255 + 0.5)) end
	-- (1.9.0-beta18) a character's own row under an opened currency: indented, class icon, name in class color, count
	local function addKid(p)
		ri = ri + 1
		local r = row(f, ri)
		r.key, r.id, r.per, r.kids, r.kid = nil, nil, nil, nil, true
		r:SetWidth(rowWidth(f) - 14)
		if CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[p.class] then
			r.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"); r.icon:SetTexCoord(unpack(CLASS_ICON_TCOORDS[p.class]))
		else
			r.icon:SetTexture(nil)
		end
		r.icon:SetDesaturated(false)
		r.name:SetText(p.name or "?"); r.name:SetTextColor(ns.ClassColor(p.class))
		r.src:SetText("")
		r.count:SetText(BreakUpLargeNumbers and BreakUpLargeNumbers(p.count) or p.count); r.count:SetTextColor(Skins:Color("text"))
		r.star:Hide(); r.up:Hide(); r.down:Hide(); r.remove:Hide()
		r:ClearAllPoints(); r:SetPoint("TOPLEFT", f.child, "TOPLEFT", 14, -y); r:Show()
		y = y + ROW_H
	end
	local function addRow(e, isFav)
		ri = ri + 1
		local r = row(f, ri)
		r.key, r.id, r.kid = e.key, e.id, nil
		r.per, r.total, r.nameText = e.per, e.count, e.name   -- (beta4) Global Inventory's breakdown
		r.kids = global and e.per and #e.per > 1 or nil
		local open = r.kids and Drawer.open and Drawer.open[e.key]
		r:SetWidth(rowWidth(f))
		r.icon:SetTexture(e.icon); r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		local none = e.custom and (e.count or 0) == 0   -- a tracked item you have none of: dimmed
		r.name:SetText((r.kids and arrow(open) or "") .. e.name); r.name:SetTextColor(Skins:Color(none and "muted" or "text"))
		r.src:SetText(SOURCE[e.source] or e.source or ""); r.src:SetTextColor(Skins:Color("muted"))
		r.count:SetText(BreakUpLargeNumbers and BreakUpLargeNumbers(e.count) or e.count)
		r.count:SetTextColor(Skins:Color(none and "muted" or "text"))
		r.icon:SetDesaturated(none and true or false)
		r.remove:SetShown(e.custom and not isFav and not owner and not global and true or false)
		r.star.tex:SetVertexColor(isFav and 0.98 or 0.4, isFav and 0.78 or 0.4, isFav and 0.46 or 0.4)
		r.up:SetShown(isFav and not owner); r.down:SetShown(isFav and not owner)
		r.star:SetShown(not owner)
		r:ClearAllPoints(); r:SetPoint("TOPLEFT", f.child, "TOPLEFT", 0, -y); r:Show()
		y = y + ROW_H
		if open then for _, p in ipairs(e.per) do addKid(p) end end
	end
	local function addHead(text, sub)
		hi = hi + 1
		local h = head(f, hi, text, sub)
		h:ClearAllPoints(); h:SetPoint("TOPLEFT", f.child, "TOPLEFT", 0, -y); h:Show()
		y = y + 24
	end
	addHead(L["Pinned"], "")
	for _, e in ipairs(favs) do addRow(e, true) end
	local wallet, tokens, tracked = {}, {}, {}
	for _, e in ipairs(all) do
		if not favSet[e.key] then
			if e.key:sub(1, 2) == "c:" then wallet[#wallet + 1] = e
			elseif e.custom then tracked[#tracked + 1] = e
			else tokens[#tokens + 1] = e end
		end
	end
	if #wallet > 0 then addHead(L["Wallet"]); for _, e in ipairs(wallet) do addRow(e, false) end end
	if #tokens > 0 then addHead(L["Carried Tokens"], L["bags and bank"]); for _, e in ipairs(tokens) do addRow(e, false) end end
	if #tracked > 0 then addHead(L["Tracked Items"], L["bags and bank"]); for _, e in ipairs(tracked) do addRow(e, false) end end
	for j = ri + 1, #f.rows do f.rows[j]:Hide() end
	for j = hi + 1, #f.heads do f.heads[j]:Hide() end
	f.child:SetSize(rowWidth(f), math.max(1, y))
	f.import:SetShown(not owner and not global)
	f.add:SetShown(not owner and not global); f.addHint:SetShown(not owner and not global)
	if owner or global then for _, s in ipairs(f.suggest) do s:Hide() end end
	if ns.Classic and self.frame then ns.Classic:DressButtons(self.frame) end
	if ns.Controller and ns.Controller.BesideChanged then ns.Controller:BesideChanged() end   -- (2.5.0-beta25) its rows changed
end

-- Add Item: candidates matching the typed name (items BagSmith has seen),
-- shown just above the box; Enter or a click adds one.
local MAX_SUGGEST = 6
local function candidates(text)
	text = ns.Lower(text)
	local out, seen = {}, {}
	local function consider(id, name, icon)
		if not id or seen[id] or not name then return end
		seen[id] = true
		if ns.Marks:IsTracked(id) or (ns.TOKEN_IDS and ns.TOKEN_IDS[id]) then return end
		if ns.Lower(name):find(text, 1, true) then out[#out + 1] = { id = id, name = name, icon = icon } end
	end
	for _, r in ipairs(ns.items or {}) do consider(r.itemID, r.name, r.icon) end
	for _, r in ipairs((ns.bankScanned and ns.bankItems) or ns:SavedBank() or {}) do consider(r.itemID, r.name, r.icon) end
	for _, data in pairs(BagSmithDB and BagSmithDB.cache or {}) do
		for _, l in ipairs({ data.items or {}, data.bank or {} }) do for _, r in ipairs(l) do consider(r.itemID, r.name, r.icon) end end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end
Drawer.Candidates = candidates
function Drawer:Suggest()
	local f = self.frame
	if not f then return end
	local text = f.add:GetText() or ""
	local list = {}
	if #text >= 2 and not text:find("item:%d+") and not text:match("^%s*%d+%s*$") then list = candidates(text) end
	for i = 1, math.min(#list, MAX_SUGGEST) do
		local s = f.suggest[i]
		if not s then
			s = CreateFrame("Button", nil, f, "BackdropTemplate")
			s:SetSize(WIDTH - 24, 20)
			s:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
			s.icon = s:CreateTexture(nil, "ARTWORK"); s.icon:SetSize(16, 16); s.icon:SetPoint("LEFT", 4, 0)
			s.text = fs(s); s.text:SetPoint("LEFT", s.icon, "RIGHT", 6, 0); s.text:SetPoint("RIGHT", -4, 0)
			s:SetScript("OnClick", function(b) Drawer:AddItem(b.id) end)
			s:SetFrameLevel(f:GetFrameLevel() + 20)
			f.suggest[i] = s
		end
		local sk = Skins:Current()
		s:SetBackdropColor(sk.bg[1], sk.bg[2], sk.bg[3], 0.97)
		s.id = list[i].id
		s.icon:SetTexture(list[i].icon); s.text:SetText(list[i].name); s.text:SetTextColor(Skins:Color("text"))
		s:ClearAllPoints(); s:SetPoint("BOTTOMLEFT", f.add, "TOPLEFT", -4, 2 + (i - 1) * 21)
		s:Show()
	end
	for i = math.min(#list, MAX_SUGGEST) + 1, #f.suggest do f.suggest[i]:Hide() end
	f.addHint:SetText((#text >= 2 and #list == 0 and not text:find("item:%d+") and not text:match("^%s*%d+%s*$"))
		and L["No items match. Paste an item link (shift-click an item) or an item ID to add any item."] or "")
	f.addHint:SetTextColor(Skins:Color("muted"))
end
function Drawer:AddItem(id)
	local f = self.frame
	if ns.Marks:Track(id) then
		local name = (C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(id)) or ("item " .. id)
		ns:Print(L["Tracking %s as a currency."], name)
	end
	if f then f.add:SetText(""); f.add:ClearFocus(); self:Suggest() end
	self:Refresh()
end
function Drawer:AddFromBox()
	local f = self.frame
	local text = f.add:GetText() or ""
	local id = tonumber(text:match("item:(%d+)")) or tonumber(text:match("^%s*(%d+)%s*$"))
	if not id then
		local list = #text >= 2 and candidates(text) or {}
		if #list == 1 then id = list[1].id end
	end
	if id then self:AddItem(id) end
end

function Drawer:Position()
	local f, main = self.frame, ns.Window.main.frame
	f:ClearAllPoints()
	f:SetHeight(main:GetHeight())
	-- Flip to the other side if the preferred side would leave the screen.
	local side = ns.db.side
	local left = main:GetLeft() or 0
	local right = main:GetRight() or 0
	local screenW = UIParent:GetWidth() / ns.db.scale
	-- (2.0.0-beta3) The window's tabs can stand on its left or right edge.
	-- (2.0.0-beta4, Shweep: "currency can open on same side as tabs just past them") The drawer keeps the side it is set
	-- to and, when the tabs stand there, opens just past them (beta3 moved it to the other side). The screen's edge
	-- still turns it round, counting the tabs' width on the side they stand.
	-- (2.0.0-beta10) how far the tabs reach past an edge is View:TabsPast now, shared with the other windows that open
	-- beside the bags
	local pastL, pastR = ns.Window.main:TabsPast("left"), ns.Window.main:TabsPast("right")
	if side == "left" and left - WIDTH - pastL < 0 then side = "right" end
	if side == "right" and right + WIDTH + pastR > screenW then side = "left" end
	local beyond = side == "left" and pastL or pastR
	self.side, self.beyond = side, beyond
	if side == "left" then f:SetPoint("TOPRIGHT", main, "TOPLEFT", -4 - beyond, 0) else f:SetPoint("TOPLEFT", main, "TOPRIGHT", 4 + beyond, 0) end
end

-- (1.9.0-beta18) the list starts below the note, however many lines it takes
function Drawer:PlaceList()
	local f = self.frame
	if not f then return end
	local h = f.hint:GetStringHeight() or 0
	local line = 14
	local down = math.max(0, math.floor(h - line + 0.5))
	if down == f.listDown then return end
	f.listDown = down
	local sc = f.scroll
	sc:ClearAllPoints()
	if ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn() then
		sc:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -50 - down); sc:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -32, 78)
	else
		sc:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -50 - down); sc:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -26, 72)
	end
end
function Drawer:Show()
	self:Create()
	self.open = nil   -- (beta18) currencies start closed each time the drawer opens
	self:Position()
	self.frame:Show()
	self:Refresh()
	ns.Window.main.btnCurrency:SetActive(true)
end
function Drawer:Hide()
	if self.frame then self.frame:Hide() end
	if ns.Window.main then ns.Window.main.btnCurrency:SetActive(false) end
end
function Drawer:Toggle() if self.frame and self.frame:IsShown() then self:Hide() else self:Show() end end
