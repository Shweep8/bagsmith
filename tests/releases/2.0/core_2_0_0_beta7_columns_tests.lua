-- ======== 2.0.0-beta7: the Columns, Sheets and Sorting pages, and a title on every page ========
-- The Settings redesign reaches the rest of the Organize pages (beta1 did the frame, Style and Windows; beta5 Item
-- Icons and Automations). The Sections pages are redone in this beta too: of those this set has only their titles,
-- and Global Inv Sections, which shares its opening with the other two Global Inv pages. The pattern is the one
-- Shweep settled with the mockup on 26 Nov: the page's name is its title, a line says what the page is for, what most
-- players set sits on a plain card, and the rest is in folded More cards that say in a line what they hold.
--   Every page in the list has a title now, the nine pages under Sections, Columns and Sheets too. Those nine used to
--   lead with a heading of their own that carried their name and icon; they have no heading at all now. Only the Loot
--   Helper and the Disenchant Helper, not redone yet, still lead with theirs.
--   Columns, Sheets, the three Global Inv pages and Sorting & Filters: an opening line, then one plain card.
--   Bag Columns and Bank Columns: the opening line, the list of columns on a plain card, then two folded cards:
--   Column Widths (how to resize, and the button that puts the widths back) and Narrow Windows (what it always held).
-- Nothing saved changes: every setting keeps its key, its name, its help and what it saves, a search still finds
-- every row, and a link to a heading these pages had still lands.
-- The mock draws nothing: what is tested is what each piece is told (its text, its place, its color). How a page looks
-- in the game is Shweep's to see.
-- (by design since 2.0.0-beta8) The rest of the pages are redone in beta8: the Loot Helper and the Disenchant Helper have
-- the title every page has, the four Columns pages say they are List view's in their opening lines, and General and
-- Advanced have folded More cards. Each check that pinned the older way says so where it stands.

-- o.ah: a price addon is installed (AH Price is greyed without one); o.pawn: Pawn is (its column is greyed without it)
local function noPawn()
	_G.PawnShouldItemLinkHaveUpgradeArrow, _G.PawnGetItemData, _G.PawnIsItemAnUpgrade, _G.PawnBigUpgradeThreshold, _G.PawnCommon = nil, nil, nil, nil, nil
end
local function fakePawn()
	_G.PawnShouldItemLinkHaveUpgradeArrow = function() return false end
	_G.PawnGetItemData = function(link) return { Link = link } end
	_G.PawnIsItemAnUpgrade = function() return nil end
	_G.PawnBigUpgradeThreshold = 100
	_G.PawnCommon = { ShowBagUpgradeAdvisor = true }
end
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.1" }
	_G.BagSmithWhatsNew = nil
	_G.Auctionator = o.ah and { API = { v1 = { GetAuctionPriceByItemID = function() return 1 end, GetAuctionPriceByItemLink = function() return 1 end } } } or nil
	_G.BlackthornesTS_API = nil
	if o.pawn then fakePawn() else noPawn() end
	local n = M.loadAddon("BagSmith")
	n.version = "2.0.0-beta7"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	return n, M, P
end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function mores(P) local t = {}; for _, w in ipairs(shown(P, "more")) do t[#t + 1] = w.title .. " = " .. tostring(w.summary) end; return table.concat(t, " | ") end
local function openOnes(P) local t = {}; for _, w in ipairs(shown(P, "more")) do if w.open then t[#t + 1] = w.title end end; return table.concat(t, "|") end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
local function tick(M, r, on) r.box:SetChecked(on); r.box:GetScript("OnClick")(r.box); M.runTimers() end
local function go(P, M, page) P:ShowPage(page); M.runTimers() end
local POOLS = { "check", "seg", "pick", "step", "color", "dropdown" }
local function keysShown(P)
	local t = {}
	for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do t[w.key] = pool end end
	return t
end
local function keyList(P)
	local t = {}
	for k in pairs(keysShown(P)) do t[#t + 1] = k end
	table.sort(t)
	return table.concat(t, ",")
end
-- the page's texts, top to bottom, and the same as one string
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = w.text.text end; return t end
local function said(P) return table.concat(texts(P), " // ") end
local function heads(P) local t = {}; for _, h in ipairs(shown(P, "head")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
-- search results' page names
local function titles(P) local t = {}; for _, h in ipairs(shown(P, "ptitle")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
-- where a row sits on the page: how far down, how far in from the left, and where it ends
local function top(w) return -(w.points[1][5]) end
local function left(w) return w.points[1][4] end
local function bottom(w) return top(w) + w:GetHeight() end
local function inside(c, w) return c ~= nil and w ~= nil and top(c) < top(w) and bottom(w) <= bottom(c) end
-- the heading a row is listed under (search results): the last one above it; and the page name above that
local function under(P, w)
	local best
	for _, h in ipairs(shown(P, "head")) do if w and top(h) < top(w) and (not best or top(h) > top(best)) then best = h end end
	return best and best.text.text or nil
end
local function onPage(P, w)
	local best
	for _, h in ipairs(shown(P, "ptitle")) do if w and top(h) < top(w) and (not best or top(h) > top(best)) then best = h end end
	return best and best.text.text or nil
end
local function openAll(P, M) P.moreOpen = setmetatable({}, { __index = function() return true end }); P:Refresh(); M.runTimers() end
local function same(c, r, g, b) return c ~= nil and math.abs(c[1] - r) < 1e-6 and math.abs(c[2] - g) < 1e-6 and math.abs(c[3] - b) < 1e-6 end
-- a list's rows as words: each id, + ticked or - not (nothing: no tick box), ~ greyed, ^ and v for its arrows
local function sig(l)
	local t = {}
	for _, r in ipairs(l and l.rows or {}) do
		if r:IsShown() then
			t[#t + 1] = tostring(r.id) .. (r.box:IsShown() and (r.box:GetChecked() and "+" or "-") or "") .. (r.box:IsEnabled() and "" or "~") .. (r.up:IsShown() and "^" or "") .. (r.down:IsShown() and "v" or "")
		end
	end
	return table.concat(t, " ")
end
local function names(l) local t = {}; for _, r in ipairs(l and l.rows or {}) do if r:IsShown() then t[#t + 1] = tostring(r.text.text) end end; return table.concat(t, "|") end
local function lrow(l, id) for _, r in ipairs(l and l.rows or {}) do if r:IsShown() and r.id == id then return r end end end
local function list(P, i) return shown(P, "list")[i or 1] end
local function btn(P, label) for _, b in ipairs(shown(P, "btn")) do if b.label.text == label then return b end end end
local function btns(P) local t = {}; for _, b in ipairs(shown(P, "btn")) do t[#t + 1] = b.label.text end; table.sort(t); return table.concat(t, "|") end
-- a row's choices as words: each value and name, a star on the one in use (a row of picture cards answers the same way)
local function seg(r) local t = {}; for _, b in ipairs(r and r.btns or {}) do if b:IsShown() then t[#t + 1] = tostring(b.value) .. "=" .. b.label.text .. (b.active and "*" or "") end end; return table.concat(t, ",") end
-- everything saved, as one string, to see that nothing changed
local function ser(v, seen)
	local t = type(v); if t ~= "table" then return t .. ":" .. tostring(v) end
	seen = seen or {}; if seen[v] then return "<cycle>" end; seen[v] = true
	local keys = {}; for k in pairs(v) do keys[#keys + 1] = k end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	local out = {}; for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. "=" .. ser(v[k], seen) end
	return "{" .. table.concat(out, ",") .. "}"
end
-- the settings a change tells the rest of BagSmith about, in order
local function heard(n) local t = {}; n:OnSignal("SETTINGS_CHANGED", function(key) t[#t + 1] = tostring(key) end); return t end

local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
-- every page in the list, top to bottom, with its name
-- (by design since 2.3.0-beta4: two pages under Item Icons, Corners & Marks and Special Bags: 27 pages)
local PAGES = { { "general", "General" }, { "look", "Style" }, { "icons", "Item Icons" }, { "iconcorners", "Corners & Marks" }, { "specialbags", "Special Bags" }, { "window", "Windows" },
	{ "sections", "Sections" }, { "dynamic", "Dynamic Sections" }, { "custom", "Custom Sections" }, { "globalsections", "Global Inv Sections" },
	{ "columns", "Columns" }, { "bagcols", "Bag Columns" }, { "bankcols", "Bank Columns" }, { "globalcols", "Global Inv Columns" },
	-- (by design since 2.0.0-beta10: sheets are called tabs: these four pages were named Sheets, Bag Sheets, Bank Sheets
	-- and Global Inv Sheets; their ids are unchanged)
	{ "sheets", "Tabs" }, { "bagsheets", "Bag Tabs" }, { "banksheets", "Bank Tabs" }, { "globalsheets", "Global Inv Tabs" },
	{ "sorting", "Sorting & Filters" }, { "automation", "Automations" }, { "loothelper", "Loot Helper" }, { "dehelper", "Disenchant Helper" },
	{ "keys", "Keybindings" }, { "addons", "Addon Sources" }, { "profile", "Profile" }, { "plugins", "Plugins" }, { "advanced", "Advanced" } }
-- the nine pages under another, in the list's order, each with its icon's file
-- (by design since 2.3.0-beta4: eleven, with Item Icons' two)
local SUBS = { { "iconcorners", "ui-set-corners.tga" }, { "specialbags", "ui-set-specialbag.tga" }, { "dynamic", "ui-dynamic.tga" }, { "custom", "ui-sliders.tga" }, { "globalsections", "ui-globe.tga" }, { "bagcols", "mark.tga" }, { "bankcols", "ui-bank.tga" },
	{ "globalcols", "ui-globe.tga" }, { "bagsheets", "mark.tga" }, { "banksheets", "ui-bank.tga" }, { "globalsheets", "ui-globe.tga" } }
-- (by design since 2.0.0-beta8: the Loot Helper and the Disenchant Helper are redone and have the title every page has,
-- so no page is left out of the count below; until then these two had no title and led with their heading)
local HELPERS = {}

-- (by design since 2.0.0-beta8: Columns' opening line begins by saying its columns are List view's; it was "Choose and
-- order each window's columns in Bag Columns and Bank Columns." alone)
-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences, so the page shows this line with a
-- line break where the space between its two sentences was; the words are the same)
-- (by design since 2.0.0-beta18, Shweep: "List View Rows, I think we could move this to Settings > Columns": the page holds List
-- view's rows too, and its line says so)
local COLUMNS_TEXT = "How List view looks: its rows and its columns.\nChoose and order each window's columns in Bag Columns and Bank Columns."
local MENU_HELP = "Adds three dots to each List view row that open the item menu, like Alt+Left-click."
-- (by design since 2.0.0-beta8: Bag Columns' and Bank Columns' opening lines say "columns in List view"; they said
-- "Your bags window's columns (its Bank tab uses them too). ..." and "Your bank window's columns. ...")
-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences, sentences sharing a line while they
-- fit: the bags' line is shown with a line break after its first sentence, the bank's after its second, each where a
-- space was; the words are the same)
local BAG_COLS_TEXT = "Your bags window's columns in List view. Its Bank tab uses them too.\nCheck a column to show it. Item is always shown, but you can move it."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 7 #4 and #5)
local BANK_COLS_TEXT = "Your bank window's columns in List view. Check a column to show it.\nItem is always shown, but you can move it."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 7 #5)
local RESIZE_TEXT = "To resize columns, drag the line between two headers: the two columns beside it trade width, and Item fills the rest of the row. Double-click a line to reset both."
local NARROW_TEXT = "When the window is too narrow for every column, the checked ones are set aside first, top to bottom. The rest shrink to fit."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 7 #6)
local ALWAYS_TEXT = "Item and Qty are always shown."
local GLOBAL_TEXT = "These apply to Global Inventory, the globe button, on every character. They aren't part of any profile, so switching profile or character doesn't change them."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #6)
-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences, so the card shows this text with a
-- line break where the space between its two sentences was; the words are the same)
local GLOBAL_COLS_TEXT = "Item, Who, Where and Vendor always show, in that order.\nCheck other columns to show them after. The arrows reorder them."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 7 #5)
-- (by design since 2.0.0-beta10: sheets are called tabs: it said "your own sheets belong to your profile")
local GLOBAL_SHEETS_TEXT = "Check a tab to show it in Global Inventory. All is always shown, but you can move it. Only the built-in tabs show there, since tabs you make belong to your profile. Bank shows what's in your characters' banks."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #5 and audit #12)
local GLOBAL_ICONS_TEXT = "Global Inventory's tabs wear the same icons as your bags' tabs."
local GLOBAL_SECTIONS_TEXT = "Global Inventory always uses BagSmith's standard sections in their standard order. Consumables and Gear aren't split, and custom sections, moved items, pinned sections, Favorites, Recent and gear sets don't appear there. Your own section settings apply to your bags and bank."
-- (by design since 2.0.0-beta10: sheets are called tabs: the pages are Bag Tabs and Bank Tabs, Style's card is Tabs,
-- and the lists' opening lines say "Tick a tab to show it" and "Save tabs of your own". These five lines said "Bag
-- Sheets and Bank Sheets", "Settings > Style > Sheet Tabs", "Tick a sheet to show its tab" and "Save your own sheets".)
-- (by design since 2.0.0-beta18, Shweep: the tab rows "to the primary setting page for Tabs and put it at top of that page as
-- the primary settings": the page's line says so first, and with names no line sends you to Style for icons)
local SHEETS_TEXT = "How your tabs look and where they sit.\nChoose and order each window's tabs in Bag Tabs and Bank Tabs."
local VIEWS_HELP = "Each tab keeps its own view, sort and sections. The All tab uses the window's."
local NAMES_TEXT = "Want icons instead of names? Settings > Style > Tabs."
local ICONS_TEXT = "Your tabs show icons. To change one, click its icon in Bag Tabs or Bank Tabs, or right-click the tab itself."
local BAG_SHEETS_TEXT = "Your bags window's tabs. Check a tab to show it. All is always shown, but you can move it. Save tabs of your own from the Filter panel."   -- (by design since 2.3.0-beta1: the plain-words pass, audit #14)
local BANK_SHEETS_TEXT = "Your bank window's tabs. Check a tab to show it. All is always shown, but you can move it. Save tabs of your own from the Filter panel."   -- (by design since 2.3.0-beta1: the plain-words pass, audit #14)
local ICON_SENTENCE = " Click a tab's icon to change it."
local SORTING_TEXT = "How your items are sorted and filtered."
local SORT_HELP = "Off keeps items in bag order, where they sit in your bags."
local HEADER_TEXT = "Click a column header to sort by it. Click again to reverse the order."
local MERGE_HELP = "Shows each item once, with its total count"
local JUNK_HELP = "Junk stays on its own tab"   -- (by design since 2.0.0-beta10: sheets are called tabs: it was "Junk stays on its own sheet")
local SHORTCUTS_TEXT = "Search shortcuts: boe, bop, new, q:rare, t:herb, il>20."
-- (2.0.0-beta19, Shweep: "shouldn't that part at bottom of tabs be a callout?"; "yes to both") the line about icons on
-- the Tabs page and the search shortcuts on Sorting & Filters are callouts at the foot of their pages, in these words
local ICONS_CALLOUT = "Click a tab's icon in Bag Tabs or Bank Tabs, or right-click the tab itself."
local SHORTCUTS_CALLOUT = "Type one in the search box: boe, bop, new, q:rare, t:herb, il>20."
local function callout(P, title) for _, w in ipairs(P.pools.note or {}) do if w:IsShown() and w.title == title then return w end end end
local ITEM_TIP = "Item is always shown. You can still move it, like the other columns."
-- (by design since 2.0.0-beta31: TradeSkillMaster is the third price addon; its prices come from its Desktop App, not
-- scans, so the hint says "the auction house prices they have")
local AH_HINT = "Shows auction house prices from Auctionator, Blackthornes Tradeskills or TradeSkillMaster. Install one to use this column."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 1 #9 and audit #4)
local AH_TIP = "Prices from Auctionator's last auction house scan. Shows the stack's value, or \"-\" when an item hasn't been scanned. Auction Price Source is in Settings > Addon Sources."
-- a fresh profile's columns, as the list shows them, and the columns its Narrow Windows list holds
local FRESH_COLS = "c+v n+~^v pawn-~^v t+^v bd+^v v+^v w+^v age+^v fv+^v cc+^v jk+^v il-^v rq-^v sl-^v ah-~^"
local FRESH_NAMES = "Qty|Item|Upgrade|Type|Bind|Vendor|Where|Age|Favorite|Currency|Junk|iLvl|Req lvl|Slot|AH Price"   -- (by design since 2.2.0-beta1: the column is Upgrade now, from whichever upgrade addon is in use; its key stays pawn)
local FRESH_ASIDE = "t+v age+^v v+^v w+^v bd+^v fv+^v cc+^v jk+^"
local FRESH_MORES = "Column Widths = Usual widths | Narrow Windows = 8 columns set aside first"
local ALL_ASIDE = "t,age,v,ah,w,sl,rq,il,bd,pawn,fv,cc,jk"
-- the two pages that are one page drawn for either window: what each is called and where each saves
local WINDOWS = {
	{ page = "bagcols", name = "Bag Columns", text = BAG_COLS_TEXT, cols = "cols", order = "colOrder", widths = "colWidths", aside = "colAside", reset = "Reset Bags Column Widths" },
	{ page = "bankcols", name = "Bank Columns", text = BANK_COLS_TEXT, cols = "bankCols", order = "bankColOrder", widths = "bankColWidths", aside = "bankColAside", reset = "Reset Bank Column Widths" },
}

-- Where the look matters (a title, a color, a card's wash, what the Classic look dresses) a block runs in both looks.
-- What a tick, an arrow, a search or a link does is the same code in either, so those blocks run once: where a page
-- is drawn for either window, the bags' in one look and the bank's in the other, so that both looks still run them.
local LOOKS = { "modern", "classic" }
-- Bag Sheets, Bank Sheets and Global Inv Sheets: each row as id:name, its tick (a colon where it has no tick box) and
-- its arrows; and each row's icon ("-" for none)
local function tabs(l)
	local t = {}
	for _, r in ipairs(l and l.rows or {}) do
		if r:IsShown() then t[#t + 1] = tostring(r.id) .. ":" .. tostring(r.text.text) .. (r.box:IsShown() and (r.box:GetChecked() and "+" or "-") or ":") .. (r.up:IsShown() and "^" or "") .. (r.down:IsShown() and "v" or "") end
	end
	return table.concat(t, " ")
end
local function icons(l)
	local t = {}
	for _, r in ipairs(l and l.rows or {}) do if r:IsShown() then t[#t + 1] = tostring(r.id) .. "=" .. tostring(r.iconBtn and r.iconBtn:IsShown() and r.iconBtn.tex.texture or "-") end end
	return table.concat(t, " ")
end
local BAG_TABS = "All:All:v Gear:Gear+^v Consumables:Consumables+^v TradeGoods:Trade Goods+^v Quest:Quest+^v Junk:Junk+^v GearSets:Gear Sets+^v Bank:Bank+^v Cloth:Cloth+^"
local BANK_TABS = "All:All:v Gear:Gear+^v Consumables:Consumables+^v TradeGoods:Trade Goods+^v Quest:Quest+^v Junk:Junk+^v Vault:Vault+^"
local GLOBAL_TABS = "All:All:v Gear:Gear+^v Consumables:Consumables+^v TradeGoods:Trade Goods+^v Quest:Quest+^v Junk:Junk+^v GearSets:Gear Sets+^v Bank:Bank+^"
-- BagSmith's own tabs' icons, the icon chosen for a sheet (Cloth), and the question mark for a sheet with none (Vault)
local BAG_ICONS = "All=133652 Gear=132686 Consumables=3615514 TradeGoods=4624660 Quest=134331 Junk=133788 GearSets=1398087 Bank=901746 Cloth=132889"
local BANK_ICONS = "All=133652 Gear=132686 Consumables=3615514 TradeGoods=4624660 Quest=134331 Junk=133788 Vault=134400"
local SHEETS = {
	-- (by design since 2.0.0-beta10: sheets are called tabs: the two pages' names were Bag Sheets and Bank Sheets)
	{ page = "bagsheets", name = "Bag Tabs", text = BAG_SHEETS_TEXT, order = "tabOrder", hidden = "hiddenTabs", rows = BAG_TABS, icons = BAG_ICONS, n = 9, own = "Cloth", ui = "ui" },
	{ page = "banksheets", name = "Bank Tabs", text = BANK_SHEETS_TEXT, order = "bankTabOrder", hidden = "bankHiddenTabs", rows = BANK_TABS, icons = BANK_ICONS, n = 7, own = "Vault", ui = "uiBank" },
}

------------------------------------------------------------------------
-- 1. A title on every page in the list
------------------------------------------------------------------------
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin)
	local ar, ag, ab = n.Skins:Accent()
	local hr, hg, hb = n.Skins:Color("heading")
	-- the list of pages this set goes by is the list on the left
	local listed = {}
	for _, b in ipairs(P.navButtons) do listed[#listed + 1] = b.page .. "=" .. tostring(b.text.text) end
	local mine = {}
	for _, p in ipairs(PAGES) do mine[#mine + 1] = p[1] .. "=" .. p[2] end
	check(#PAGES == 27 and table.concat(listed, ",") == table.concat(mine, ","), skin .. ": (the 27 pages of the list, by name)")
	-- General's title: the row, and where it is
	go(P, M, "general")
	local first = shown(P, "pagetitle")[1]
	check(first and first == P.pools.pagetitle[1] and #P.pools.pagetitle == 1 and first.text.text == "General" and first.points[1][1] == "TOPLEFT" and first.points[1][2] == P.frame.child and first.points[1][3] == "TOPLEFT" and left(first) == 0 and top(first) == 4,
		skin .. ": General's title is at the top left of the page")
	check(first.icon.w == 18 and first.icon.h == 18 and first.icon.points[1][1] == "LEFT" and first.icon.points[1][2] == 2 and first.icon.points[1][3] == 0
		and first.text.points[1][1] == "LEFT" and first.text.points[1][2] == first.icon and first.text.points[1][3] == "RIGHT" and first.text.points[1][4] == 7 and first.text.points[1][5] == 0 and first.text.fontObject == "GameFontNormalLarge",
		skin .. ": an 18 px icon at its left, and the name in the large font right after it")
	-- every page: one title with its name and icon, in that row, place and color; the two Helpers none
	local bad, counted = {}, 0
	for _, p in ipairs(PAGES) do
		local page, name = p[1], p[2]
		go(P, M, page)
		local t = shown(P, "pagetitle")
		if HELPERS[page] then
			local h = shown(P, "head")[1]
			if not (#t == 0 and h and top(h) == 4 and h.text.text == name and h.icon and h.icon:IsShown() and h.icon.texture == P.PAGE_ICON[page] and same(h.icon.color, ar, ag, ab) and h.icon.color[4] == P.ICON_DIM) then bad[#bad + 1] = page end
		else
			counted = counted + 1
			local w = t[1]
			if not (#t == 1 and w == first and w.page == page and w.text.text == name and w.icon:IsShown() and P.PAGE_ICON[page] ~= nil and w.icon.texture == P.PAGE_ICON[page]
				and same(w.icon.color, ar, ag, ab) and w.icon.color[4] == 1 and same(w.text.textColor, hr, hg, hb)
				and #w.points == 1 and left(w) == 0 and top(w) == 4 and w:GetWidth() == 513) then bad[#bad + 1] = page end
		end
	end
	-- (by design since 2.0.0-beta8: all 25 pages are counted, the two Helpers among them, each with exactly one title.
	-- It was "each of the 23 other pages has exactly one title...; the two Helpers have none and lead with their
	-- heading and its dimmed icon". The branch above that read a Helper's heading is not taken any more.)
	check(#bad == 0 and counted == 27 and next(HELPERS) == nil, skin .. ": each of the 27 pages has exactly one title, its name with its icon in the accent at full strength, in the one row and place; the two Helpers too (" .. table.concat(bad, ",") .. ")")
	for _, page in ipairs({ "loothelper", "dehelper" }) do
		go(P, M, page)
		local t = shown(P, "pagetitle")
		check(#t == 1 and t[1].page == page and t[1].icon.texture == P.PAGE_ICON[page] and t[1].icon.color[4] == 1 and same(t[1].icon.color, ar, ag, ab) and #shown(P, "head") == 0 and top(shown(P, "text")[1]) == top(t[1]) + 18,
			skin .. ": " .. page .. " has its title, with its own icon at full strength, no heading, and its opening line 18 under the title's top")
	end
	check(P.ICON_DIM == 0.65, skin .. ": (a heading's icon is dimmed to 65%; a title's is not dimmed)")
	-- the nine pages under another: the title every page has, their own icon, and no heading at all
	-- (by design since 2.3.0-beta4: but Corners & Marks, whose two parts, Icon Corners and Marks, have headings, as the
	-- drawing Shweep settled showed them)
	for _, s in ipairs(SUBS) do
		local page, file = s[1], s[2]
		go(P, M, page)
		local t = shown(P, "pagetitle")
		local w, line = t[1], shown(P, "text")[1]
		local name
		for _, p in ipairs(PAGES) do if p[1] == page then name = p[2] end end
		check(#t == 1 and w.page == page and w.text.text == name and w.icon.texture == MEDIA .. file and w.icon.color[4] == 1 and same(w.icon.color, ar, ag, ab) and (#shown(P, "head") == 0 or page == "iconcorners")
			and line and top(w) == 4 and top(line) == top(w) + 18 and left(line) == 0,
			skin .. ": " .. name .. " has its title, with its own icon (" .. file .. ") at full strength, no heading, and its opening line 18 under the title's top")
	end
	-- the title's icon follows the accent
	go(P, M, "bagcols")
	n:Set("accent", "33cc66"); M.runTimers()
	local nr, ng, nb = n.Skins:Accent()
	check(math.abs(nr - 0.2) < 1e-6 and same(shown(P, "pagetitle")[1].icon.color, nr, ng, nb) and shown(P, "pagetitle")[1].icon.color[4] == 1, skin .. ": a new accent color: the title's icon takes it")
	n:Set("accent", "fac775"); M.runTimers()
	-- pages outside the list have none
	go(P, M, "about")
	check(P.page == "about" and #shown(P, "pagetitle") == 0 and #shown(P, "head") == 0, skin .. ": About & Support has no title")
	n.API:RegisterPlugin({ id = "title-probe", addon = "Title_Probe", apiMajor = 1 }, { onEnable = function(ctx)
		ctx:RegisterOptions({ title = "Probe options", render = function(ui) ui:Text("A line of the plugin's own.") end })
	end })
	M.runTimers()
	P:ShowPluginOptions("title-probe", "Title_Probe"); M.runTimers()
	check(P.page == "pluginoptions" and heads(P) == "Probe options" and #shown(P, "pagetitle") == 0, skin .. ": a plugin's options page has no title, only the heading it gave")
	-- nor do search results; and the title is back when the search is over
	go(P, M, "bankcols")
	P:SetQuery("merge"); M.runTimers()
	check(P:Searching() and #shown(P, "pagetitle") == 0 and titles(P) == "Results:|Sorting & Filters" and top(shown(P, "ptitle")[1]) == 4, skin .. ": search results have no page title, only their own page names, from the top of the page")
	P:SetQuery(""); M.runTimers()
	check(not P:Searching() and #shown(P, "pagetitle") == 1 and shown(P, "pagetitle")[1].text.text == "Bank Columns", skin .. ": the search over, Bank Columns has its title again")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. Columns: its line, and one plain card with Item Menu Button
------------------------------------------------------------------------
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin)
	go(P, M, "columns")
	local t, line, cardF = shown(P, "pagetitle"), shown(P, "text")[1], shown(P, "card")[1]
	check(#t == 1 and t[1].text.text == "Columns" and t[1].icon.texture == MEDIA .. "ui-set-columns.tga", skin .. ": Columns has its title and icon")
	check(said(P) == COLUMNS_TEXT, skin .. ": Columns opens with one line saying what the page is for: " .. said(P))
	local mr, mg, mb = n.Skins:Color("muted")
	check(same(line.text.textColor, mr, mg, mb) and left(line) == 0 and line:GetWidth() == 513, skin .. ": the line is quiet text, the page's full width (it is above the card, not on it)")
	-- (by design since 2.0.0-beta18: two plain cards, Rows (Row Height, Compact Rows, Color Item Names by Rarity) and then
	-- Columns (Item Menu Button); it was one card holding Item Menu Button)
	local cs = shown(P, "card")
	table.sort(cs, function(x, z) return top(x) < top(z) end)
	cardF = cs[2]
	check(#shown(P, "head") == 0 and #cs == 2 and #shown(P, "caption") == 0 and #shown(P, "more") == 0 and #shown(P, "list") == 0 and #shown(P, "btn") == 0 and #shown(P, "sep") == 2,
		skin .. ": no heading; two plain cards, and nothing folded")
	local c = row(P, "check", "itemMenuButton")
	local rh, de, rt = row(P, "step", "rowHeight"), row(P, "check", "dense"), row(P, "check", "rtext")
	check(keyList(P) == "dense,itemMenuButton,rowHeight,rtext" and c and c.text.text == "Item Menu Button" and c.help:IsShown() and c.help.text == MENU_HELP and not (c.info and c.info:IsShown()),
		skin .. ": the second card holds Item Menu Button, with its help under it")
	check(rh and de and rt and rh.text.text == "Row Height" and top(cs[1]) < top(rh) and top(rh) < top(de) and top(de) < top(rt) and bottom(rt) <= bottom(cs[1]),
		skin .. ": the first holds List view's rows: Row Height, Compact Rows, Color Item Names by Rarity")
	check(top(t[1]) < top(line) and bottom(line) == top(cs[1]) and bottom(cs[1]) <= top(cardF) and top(c) == top(cardF) + 6 and left(c) == 10 and c:GetWidth() == 493 and bottom(cardF) == bottom(c) + 6 and left(cardF) == 0 and cardF:GetWidth() == 513,
		skin .. ": the title, the line, the Rows card, then the Columns card with the switch on it")
	-- the card's own wash follows the look
	local f = cardF.fill.color
	if skin == "classic" then check(f[1] == 0 and f[4] == 0.18, skin .. ": the card is a dark wash in the Classic look")
	else check(f[1] == 1 and f[4] == 0.025, skin .. ": the card is a light wash in the Modern look") end
	-- it saves what it saved
	check(n.db.itemMenuButton == true and c.box:GetChecked() == true and c.box:IsEnabled(), skin .. ": it is on, as it starts")
	tick(M, c, false)
	check(n.db.itemMenuButton == false and row(P, "check", "itemMenuButton").box:GetChecked() == false, skin .. ": unticking it turns the item menu button off")
	tick(M, row(P, "check", "itemMenuButton"), true)
	check(n.db.itemMenuButton == true and row(P, "check", "itemMenuButton").box:GetChecked() == true, skin .. ": and ticking it turns it on again")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Bag Columns and Bank Columns: the line, the list on a plain card, and two folded cards
------------------------------------------------------------------------
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin)
	for _, W in ipairs(WINDOWS) do
		local S = skin .. ": " .. W.name .. ": "
		go(P, M, W.page)
		local t, line, cardF, cap = shown(P, "pagetitle"), shown(P, "text")[1], shown(P, "card")[1], shown(P, "caption")
		check(#t == 1 and t[1].text.text == W.name and #shown(P, "head") == 0, S .. "its title, and no heading")
		check(said(P) == W.text, S .. "one opening line, the first three sentences of the old one: " .. said(P))
		-- the plain card holds the list, and only that
		local l = list(P)
		check(#shown(P, "card") == 1 and #shown(P, "list") == 1 and #shown(P, "btn") == 0 and keyList(P) == "" and sig(l) == FRESH_COLS, S .. "one plain card with the list of columns and nothing else: " .. sig(l))
		check(names(l) == FRESH_NAMES, S .. "every column by its name: " .. names(l))
		check(bottom(line) == top(cardF) and top(l) == top(cardF) + 6 and left(l) == 10 and l:GetWidth() == 493 and l:GetHeight() == 15 * 26 and bottom(cardF) == bottom(l) + 16,
			S .. "the list starts the card, right under the line, 15 rows of 26")
		-- a quiet More, then the two folded cards, each one line
		local cw, nw = more(P, "Column Widths"), more(P, "Narrow Windows")
		check(#cap == 1 and cap[1].label == "More" and cap[1].text.text == "More" and top(cap[1]) == bottom(cardF) + 8 and #shown(P, "more") == 2, S .. "a quiet More under the card, and two folded cards")
		check(mores(P) == FRESH_MORES, S .. "Column Widths and Narrow Windows, in that order, each saying what it holds: " .. mores(P))
		check(cw and nw and top(cw) == top(cap[1]) + 22 and top(nw) == top(cw) + 36 and left(cw) == 0 and cw:GetWidth() == 513 and cw:GetHeight() == 30 and nw:GetHeight() == 30,
			S .. "one under the other, 30 tall and 6 apart, the page's full width")
		check(cw.key == W.page .. "/Column Widths" and nw.key == W.page .. "/Narrow Windows" and cw.text.text == "Column Widths" and cw.sum.text == "Usual widths" and nw.text.text == "Narrow Windows" and nw.sum.text == "8 columns set aside first",
			S .. "each shows its name and its line, and is this page's own")
		local hr, hg, hb = n.Skins:Color("heading")
		local mr, mg, mb = n.Skins:Color("muted")
		check(same(cw.text.textColor, hr, hg, hb) and same(cw.sum.textColor, mr, mg, mb) and cw.arrow.texture == MEDIA .. "ui-chev-right.tga" and nw.arrow.texture == MEDIA .. "ui-chev-right.tga",
			S .. "the name bright, the line quiet, the arrow pointing right while folded")
		-- closed by default: their rows are not on the page
		check(not cw.open and not nw.open and openOnes(P) == "" and #texts(P) == 1 and btn(P, W.reset) == nil and list(P, 2) == nil,
			S .. "both closed at first: no resize text, no Reset button, no second list")
		check(P.frame.child:GetHeight() == bottom(nw) + 6 + 10, S .. "and the page ends under the second folded card")
	end
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. What the two folded cards say (the bags' page in one look, the bank's in the other)
------------------------------------------------------------------------
for i, skin in ipairs(LOOKS) do
	local W, other = WINDOWS[i], WINDOWS[3 - i]
	local S = skin .. ": " .. W.name .. ": "
	-- Column Widths: Usual widths, or Changed by you
	local n, M, P = boot(skin)
	go(P, M, W.page)
	check(more(P, "Column Widths").summary == "Usual widths" and next(n.db[W.widths]) == nil, S .. "a fresh profile has no widths of its own: Usual widths")
	n.db[W.widths].t = 80
	P:Refresh(); M.runTimers()
	check(more(P, "Column Widths").summary == "Changed by you" and more(P, "Column Widths").sum.text == "Changed by you", S .. "a column given a width: Changed by you")
	go(P, M, other.page)
	check(more(P, "Column Widths").summary == "Usual widths", S .. "the other window's card still says Usual widths")
	go(P, M, W.page)
	-- the Reset button puts it back
	click(M, more(P, "Column Widths"))
	local said0 = heard(n)
	local b = btn(P, W.reset)
	check(b ~= nil and more(P, "Column Widths").open and more(P, "Column Widths").summary == "Changed by you", S .. "open, the card still says so, and holds the Reset button")
	n.db[other.widths].v = 70
	click(M, b)
	check(type(n.db[W.widths]) == "table" and next(n.db[W.widths]) == nil and more(P, "Column Widths").summary == "Usual widths" and more(P, "Column Widths").open,
		S .. W.reset .. " empties the widths: Usual widths again, the card still open")
	check(table.concat(said0, ",") == W.widths and n.db[other.widths].v == 70, S .. "it tells the windows about its own widths, and leaves the other window's alone")
	-- a widths table that is missing altogether reads as usual
	n.db[W.widths] = nil
	P:Refresh(); M.runTimers()
	check(more(P, "Column Widths").summary == "Usual widths" and (n.errors or 0) == 0, S .. "(no widths saved at all reads as Usual widths)")
	check((n.errors or 0) == 0, skin .. ": no errors")

	-- Narrow Windows: Every column shrinks to fit, 1 column, N columns
	n, M, P = boot(skin, { colAside = {}, bankColAside = {} })
	go(P, M, W.page)
	check(more(P, "Narrow Windows").summary == "Every column shrinks to fit", S .. "nothing ticked: Every column shrinks to fit")
	click(M, more(P, "Narrow Windows"))
	check(sig(list(P, 2)) == "t- bd- v- w- age- fv- cc- jk-", S .. "its list: the shown columns, none ticked, none with arrows: " .. sig(list(P, 2)))
	tick(M, lrow(list(P, 2), "t"), true)
	check(more(P, "Narrow Windows").summary == "1 column set aside first" and table.concat(n.db[W.aside], ",") == "t", S .. "Type ticked: 1 column set aside first")
	tick(M, lrow(list(P, 2), "v"), true)
	check(more(P, "Narrow Windows").summary == "2 columns set aside first" and table.concat(n.db[W.aside], ",") == "t,v", S .. "Vendor too: 2 columns set aside first")
	tick(M, lrow(list(P, 2), "jk"), true)
	check(more(P, "Narrow Windows").summary == "3 columns set aside first" and more(P, "Narrow Windows").sum.text == "3 columns set aside first", S .. "and Junk: 3 columns set aside first")
	tick(M, lrow(list(P, 2), "t"), false); tick(M, lrow(list(P, 2), "jk"), false)
	check(more(P, "Narrow Windows").summary == "1 column set aside first" and table.concat(n.db[W.aside], ",") == "v", S .. "two unticked: 1 column again")
	tick(M, lrow(list(P, 2), "v"), false)
	check(more(P, "Narrow Windows").summary == "Every column shrinks to fit" and #n.db[W.aside] == 0 and more(P, "Narrow Windows").open, S .. "the last unticked: Every column shrinks to fit, the card still open")
	check(#n.db[other.aside] == 0, S .. "(the other window's list is its own)")
	-- only the ticked columns that are showing count: AH Price and Pawn cannot show here, and iLvl is not ticked above
	n.db[W.aside] = { "ah", "pawn", "il", "t" }
	P:Refresh(); M.runTimers()
	check(more(P, "Narrow Windows").summary == "1 column set aside first" and sig(list(P, 2)) == "t+ bd- v- w- age- fv- cc- jk-", S .. "ticked columns that are not showing are not counted, or listed: " .. tostring(more(P, "Narrow Windows").summary))
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- a fresh profile: all thirteen are ticked, and the eight that show are counted; a saved profile reads the same
	local n, M, P = boot("modern")
	check(table.concat(n.db.colAside, ",") == ALL_ASIDE and table.concat(n.db.bankColAside, ",") == ALL_ASIDE, "(a fresh profile ticks every column but Item and Qty, in both windows)")
	go(P, M, "bagcols")
	check(more(P, "Narrow Windows").summary == "8 columns set aside first", "a fresh profile: 8 columns set aside first, the eight that are showing")
	n, M, P = boot("classic", { colAside = { "t", "age" }, colWidths = { v = 90 }, bankColAside = { "jk" } })
	go(P, M, "bagcols")
	check(mores(P) == "Column Widths = Changed by you | Narrow Windows = 2 columns set aside first", "a saved profile: the bags' two lines say what it holds: " .. mores(P))
	go(P, M, "bankcols")
	check(mores(P) == "Column Widths = Usual widths | Narrow Windows = 1 column set aside first", "and the bank's: " .. mores(P))
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Opening each folded card: its rows, one open at a time, kept while Settings stays loaded
------------------------------------------------------------------------
for i, skin in ipairs(LOOKS) do
	local W = WINDOWS[3 - i]   -- (the bank's page in the Modern look here, the bags' in the Classic one)
	local S = skin .. ": " .. W.name .. ": "
	local n, M, P = boot(skin)
	go(P, M, W.page)
	local closedH = P.frame.child:GetHeight()
	-- Column Widths
	click(M, more(P, "Column Widths"))
	local cw, nw = more(P, "Column Widths"), more(P, "Narrow Windows")
	check(openOnes(P) == "Column Widths" and cw.arrow.texture == MEDIA .. "ui-chev-down.tga" and nw.arrow.texture == MEDIA .. "ui-chev-right.tga", S .. "pressed, Column Widths opens, its arrow pointing down")
	local tx, b = shown(P, "text"), btn(P, W.reset)
	check(#tx == 2 and tx[2].text.text == RESIZE_TEXT and btns(P) == W.reset and #shown(P, "list") == 1 and keyList(P) == "",
		S .. "it holds how to resize columns, word for word, and the Reset button; nothing else: " .. tostring(tx[2] and tx[2].text.text))
	local cards = shown(P, "card")
	check(#cards == 2 and top(cards[2]) == bottom(cw) - 1 and inside(cards[2], tx[2]) and inside(cards[2], b) and left(tx[2]) == 10 and left(b) == 10 and top(tx[2]) == bottom(cw) + 6 and top(b) == bottom(tx[2]) + 4
		and bottom(cards[2]) == top(b) + 26 + 6, S .. "on a card hanging from its line: the text, then the button under it")
	check(top(nw) == bottom(cards[2]) + 8 and #shown(P, "sep") == 1, S .. "Narrow Windows moves down under that card, and a hairline parts the text from the button")
	local f = cards[2].fill.color
	check(f[4] == (skin == "classic" and 0.18 or 0.025) and cw.fill.color[4] == f[4] and f[1] == (skin == "classic" and 0 or 1), S .. "the card and its line wear the look's own wash")
	-- Narrow Windows: and Column Widths folds
	click(M, more(P, "Narrow Windows"))
	cw, nw = more(P, "Column Widths"), more(P, "Narrow Windows")
	check(openOnes(P) == "Narrow Windows" and btn(P, W.reset) == nil and top(nw) == top(cw) + 36, S .. "opening Narrow Windows folds Column Widths: one open at a time")
	tx = shown(P, "text")
	local l2 = list(P, 2)
	check(#tx == 3 and tx[2].text.text == NARROW_TEXT and tx[3].text.text == ALWAYS_TEXT and #shown(P, "list") == 2 and sig(l2) == FRESH_ASIDE and #shown(P, "btn") == 0 and keyList(P) == "",
		S .. "it holds its two texts and its list, as the card of that name did: " .. sig(l2))
	cards = shown(P, "card")
	check(#cards == 2 and top(cards[2]) == bottom(nw) - 1 and inside(cards[2], tx[2]) and inside(cards[2], tx[3]) and inside(cards[2], l2) and top(tx[2]) == bottom(nw) + 6 and top(tx[3]) == bottom(tx[2]) and top(l2) == bottom(tx[3])
		and left(l2) == 10 and bottom(cards[2]) == bottom(l2) + 16, S .. "on a card hanging from its line: the two texts, then the list")
	check(names(l2) == "Type|Age|Vendor|Where|Bind|Favorite|Currency|Junk" and l2 ~= list(P, 1) and sig(list(P, 1)) == FRESH_COLS, S .. "the list of columns above is as it was")
	-- pressed again it folds, and the page is as it started
	click(M, more(P, "Narrow Windows"))
	check(openOnes(P) == "" and #texts(P) == 1 and #shown(P, "list") == 1 and #shown(P, "card") == 1 and P.frame.child:GetHeight() == closedH, S .. "pressed again, it folds: the page is as it started")
	-- what is open is kept, page by page
	go(P, M, "bagcols"); click(M, more(P, "Column Widths"))
	go(P, M, "bankcols")
	check(openOnes(P) == "", skin .. ": a card opened on Bag Columns is not open on Bank Columns")
	click(M, more(P, "Narrow Windows"))
	go(P, M, "bagcols")
	check(openOnes(P) == "Column Widths" and btn(P, "Reset Bags Column Widths") ~= nil, skin .. ": back on Bag Columns, Column Widths is still the open one")
	go(P, M, "general"); go(P, M, "bankcols")
	check(openOnes(P) == "Narrow Windows" and list(P, 2) ~= nil, skin .. ": and on Bank Columns, Narrow Windows")
	P:Hide(); P:Show(); M.runTimers()
	check(P.page == "bankcols" and openOnes(P) == "Narrow Windows", skin .. ": Settings closed and opened again: still so")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. Narrow Windows' list still ticks and reorders, and says when the kept columns widen the window
------------------------------------------------------------------------
for i, skin in ipairs(LOOKS) do
	local W, other = WINDOWS[i], WINDOWS[3 - i]
	local S = skin .. ": " .. W.name .. ": "
	local n, M, P = boot(skin, { colAside = { "t", "age", "v", "ah" }, bankColAside = { "t", "age", "v", "ah" } })
	go(P, M, W.page)
	click(M, more(P, "Narrow Windows"))
	check(sig(list(P, 2)) == "t+v age+^v v+^ bd- w- fv- cc- jk-", S .. "the ticked ones first, in order, with arrows among themselves; the rest unticked, in column order: " .. sig(list(P, 2)))
	local said0 = heard(n)
	tick(M, lrow(list(P, 2), "jk"), true)
	check(table.concat(n.db[W.aside], ",") == "t,age,v,ah,jk" and sig(list(P, 2)) == "t+v age+^v v+^v jk+^ bd- w- fv- cc-" and more(P, "Narrow Windows").summary == "4 columns set aside first",
		S .. "ticking Junk adds it last among the ticked: " .. sig(list(P, 2)))
	click(M, lrow(list(P, 2), "jk").up)
	check(table.concat(n.db[W.aside], ",") == "t,age,jk,ah,v" and sig(list(P, 2)) == "t+v age+^v jk+^v v+^ bd- w- fv- cc-", S .. "its up arrow moves it past the shown ticked column above it: " .. table.concat(n.db[W.aside], ","))
	click(M, lrow(list(P, 2), "t").down)
	check(table.concat(n.db[W.aside], ",") == "age,t,jk,ah,v" and sig(list(P, 2)) == "age+v t+^v jk+^v v+^ bd- w- fv- cc-", S .. "a down arrow moves one later: " .. table.concat(n.db[W.aside], ","))
	tick(M, lrow(list(P, 2), "t"), false)
	check(not n.IndexOf(n.db[W.aside], "t") and sig(list(P, 2)) == "age+v jk+^v v+^ t- bd- w- fv- cc-" and more(P, "Narrow Windows").summary == "3 columns set aside first", S .. "unticking Type: it is never set aside, and takes its place among the rest: " .. sig(list(P, 2)))
	check(table.concat(said0, ",") == W.aside .. "," .. W.aside .. "," .. W.aside .. "," .. W.aside and table.concat(n.db[other.aside], ",") == "t,age,v,ah",
		S .. "each change tells the windows about this window's list, and the other window's is untouched")
	check(more(P, "Narrow Windows").open and sig(list(P, 1)) == FRESH_COLS, S .. "the card stays open, and the columns above are as they were")
	-- a column turned off above leaves this list; turned on again, it is back with its tick
	tick(M, lrow(list(P, 1), "age"), false)
	check(sig(list(P, 2)) == "jk+v v+^ t- bd- w- fv- cc-" and table.concat(n.db[W.aside], ",") == "age,jk,ah,v" and more(P, "Narrow Windows").summary == "2 columns set aside first",
		S .. "Age unticked in the list of columns: gone from this one, its tick kept: " .. sig(list(P, 2)))
	tick(M, lrow(list(P, 1), "age"), true)
	check(sig(list(P, 2)) == "age+v jk+^v v+^ t- bd- w- fv- cc-", S .. "and back, first, when it shows again: " .. sig(list(P, 2)))
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the line about the window's narrowest width: only when the kept columns need more than the window's usual least
	local n, M, P = boot("modern")
	local all = {}
	for _, k in ipairs(n.db.colOrder) do if k ~= "n" then all[#all + 1] = k end end
	go(P, M, "bagcols"); click(M, more(P, "Narrow Windows"))
	check(#texts(P) == 3 and n.View.MinWidthFor(false) == 440, "the defaults: no line about the window's width")
	n:Set("cols", all); n:Set("colAside", {}); M.runTimers()
	local tx = shown(P, "text")
	check(n.View.MinWidthFor(false) == 496 and #tx == 4 and tx[4].text.text == "With these columns kept, the bags window can't be narrower than 496 pixels.", "every column kept: the bags window's line: " .. tostring(tx[4] and tx[4].text.text))
	check(top(tx[4]) == bottom(tx[3]) and top(list(P, 2)) == bottom(tx[4]) and inside(shown(P, "card")[2], tx[4]) and texts(P)[2] == NARROW_TEXT and texts(P)[3] == ALWAYS_TEXT, "it is the card's third text, above the list")
	n:Set("bankCols", n.Copy(all)); n:Set("bankColAside", { "jk" }); M.runTimers()
	go(P, M, "bankcols"); click(M, more(P, "Narrow Windows"))
	check(#texts(P) == 3 and n.View.MinWidthFor(true) == 500, "Bank Columns: no line while the bank's 500 still covers its columns")
	go(P, M, "bagcols")
	n:Set("colAside", { "t", "age", "v", "ah" }); M.runTimers()
	check(#texts(P) == 3 and said(P):find("can't be narrower than", 1, true) == nil, "four ticked again: the line goes")
	check((n.errors or 0) == 0, "no errors")
	-- with a price addon the thirteenth column counts, and the bank says so as the bank
	n, M, P = boot("classic", nil, { ah = true })
	n:Set("cols", all); n:Set("colAside", {}); n:Set("bankCols", n.Copy(all)); n:Set("bankColAside", {}); M.runTimers()
	go(P, M, "bankcols"); click(M, more(P, "Narrow Windows"))
	check(texts(P)[4] == "With these columns kept, the bank window can't be narrower than 526 pixels.", "with AH Price as well, the bank window's line: " .. tostring(texts(P)[4]))
	go(P, M, "bagcols"); click(M, more(P, "Narrow Windows"))
	check(texts(P)[4] == "With these columns kept, the bags window can't be narrower than 526 pixels.", "and the bags window's: " .. tostring(texts(P)[4]))
	check(sig(list(P, 2)) == "t- bd- v- w- age- fv- cc- jk- il- rq- sl- ah-", "with nothing ticked its list is every shown column but Qty, in column order: " .. sig(list(P, 2)))
	-- no column to list: the card is its two texts
	n:Set("cols", { "c" }); M.runTimers()
	check(openOnes(P) == "Narrow Windows" and #shown(P, "list") == 1 and #texts(P) == 3 and more(P, "Narrow Windows").summary == "Every column shrinks to fit", "with only Qty showing there is nothing to list: the card is its texts")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. The list of columns does what it did: tick, move, Item fixed, AH Price and Pawn greyed with their reasons
------------------------------------------------------------------------
for i, skin in ipairs(LOOKS) do
	local W, other = WINDOWS[3 - i], WINDOWS[i]   -- (the bank's page in the Modern look here, the bags' in the Classic one)
	local S = skin .. ": " .. W.name .. ": "
	local n, M, P = boot(skin)
	local otherCols, otherOrder = table.concat(n.db[other.cols], ","), table.concat(n.db[other.order], ",")
	go(P, M, W.page)
	local said0 = heard(n)
	-- tick a column on, and off
	tick(M, lrow(list(P), "il"), true)
	check(table.concat(n.db[W.cols], ",") == "c,t,bd,v,w,age,fv,cc,jk,il" and lrow(list(P), "il").box:GetChecked() == true and said0[1] == W.cols, S .. "ticking iLvl shows that column")
	check(more(P, "Narrow Windows").summary == "9 columns set aside first", S .. "and the Narrow Windows line counts it at once: " .. tostring(more(P, "Narrow Windows").summary))
	tick(M, lrow(list(P), "t"), false)
	check(table.concat(n.db[W.cols], ",") == "c,bd,v,w,age,fv,cc,jk,il" and lrow(list(P), "t").box:GetChecked() == false and more(P, "Narrow Windows").summary == "8 columns set aside first", S .. "unticking Type hides it")
	tick(M, lrow(list(P), "t"), true); tick(M, lrow(list(P), "il"), false)
	check(table.concat(n.db[W.cols], ",") == "c,bd,v,w,age,fv,cc,jk,t" and sig(list(P)) == FRESH_COLS, S .. "ticked and unticked back: the list reads as it did")
	-- move one: the arrows
	local first, last = lrow(list(P), "c"), lrow(list(P), "ah")
	check(not first.up:IsShown() and first.down:IsShown() and last.up:IsShown() and not last.down:IsShown(), S .. "the first row has no up arrow and the last no down arrow")
	click(M, first.down)
	check(table.concat(n.db[W.order], ",") == "n,c,pawn,t,bd,v,w,age,fv,cc,jk,il,rq,sl,ah" and sig(list(P)):find("^n%+~v c%+%^v pawn") ~= nil and said0[#said0] == W.order, S .. "Qty's down arrow moves it under Item: " .. table.concat(n.db[W.order], ","))
	-- Item: always shown, greyed, but it moves like the others
	local item = lrow(list(P), "n")
	local mr, mg, mb = n.Skins:Color("muted")
	local tr, tg, tb = n.Skins:Color("text")
	check(item.text.text == "Item" and item.box:GetChecked() == true and not item.box:IsEnabled() and item.box.alpha == 0.5 and item.tip == ITEM_TIP and same(item.text.textColor, mr, mg, mb)
		and same(lrow(list(P), "c").text.textColor, tr, tg, tb) and lrow(list(P), "c").box.alpha == 1 and lrow(list(P), "c").tip == nil, S .. "Item is ticked and greyed, and says why; an ordinary row is neither")
	click(M, item.down)
	check(table.concat(n.db[W.order], ",") == "c,n,pawn,t,bd,v,w,age,fv,cc,jk,il,rq,sl,ah" and sig(list(P)) == FRESH_COLS, S .. "Item's own arrow moves it back under Qty")
	click(M, lrow(list(P), "ah").up)
	check(table.concat(n.db[W.order], ",") == "c,n,pawn,t,bd,v,w,age,fv,cc,jk,il,rq,ah,sl", S .. "an up arrow moves a column earlier")
	-- AH Price and Pawn: listed, greyed, each with its reason
	local ah, pawn = lrow(list(P), "ah"), lrow(list(P), "pawn")
	check(ah.text.text == "AH Price" and ah.box:GetChecked() == false and not ah.box:IsEnabled() and ah.box.alpha == 0.5 and ah.tip == AH_HINT, S .. "without a price addon AH Price is greyed and says what to install")
	check(pawn.text.text == "Upgrade" and pawn.box:GetChecked() == false and not pawn.box:IsEnabled() and pawn.tip == "Shows when Pawn, Sharpie's Gear Judge or Forever Leveling BiS is installed.", S .. "without Pawn its column is greyed and says why")   -- (by design since 2.2.0-beta1: the column is Upgrade now, from whichever upgrade addon is in use; its key stays pawn)
	-- pointing at a greyed row shows its reason
	local tipText
	local realTip = n.TipText
	n.TipText = function(tip, text, ...) tipText = text; return realTip(tip, text, ...) end
	ah:GetScript("OnEnter")(ah)
	check(tipText == AH_HINT and GameTooltip.shown and GameTooltip.owner == ah, S .. "pointing at AH Price's row says it")
	ah:GetScript("OnLeave")(ah)
	n.TipText = realTip
	-- the other window's columns are its own
	check(table.concat(n.db[other.cols], ",") == otherCols and table.concat(n.db[other.order], ",") == otherOrder, S .. "none of it touched the other window's columns")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- with a price addon and Pawn: both live; a tick saved while they were missing is kept
	local saved = { cols = { "c", "t", "ah", "pawn" }, bankCols = { "c", "pawn" }, fvccCols = true, jkCol = true }
	local n, M, P = boot("classic", saved, { ah = true, pawn = true })
	go(P, M, "bagcols")
	local ah, pawn = lrow(list(P), "ah"), lrow(list(P), "pawn")
	check(ah.box:IsEnabled() and ah.box.alpha == 1 and ah.box:GetChecked() == true and ah.tip == AH_TIP, "with a price addon AH Price is live, ticked as saved, and says where its prices come from")
	check(pawn.box:IsEnabled() and pawn.box:GetChecked() == true and pawn.tip == "Pawn's upgrade amount.", "with Pawn its column is live and says what it shows")
	click(M, more(P, "Narrow Windows"))
	check(sig(list(P, 2)) == "t+v ah+^v pawn+^" and more(P, "Narrow Windows").summary == "3 columns set aside first", "Narrow Windows lists both once they can show: " .. sig(list(P, 2)))
	tick(M, lrow(list(P, 1), "ah"), false)
	check(not n.IndexOf(n.db.cols, "ah") and lrow(list(P, 1), "ah").box:IsEnabled() and sig(list(P, 2)) == "t+v pawn+^", "and AH Price can be unticked")
	go(P, M, "bankcols")
	check(lrow(list(P), "pawn").box:GetChecked() == true and lrow(list(P), "ah").box:GetChecked() == false and lrow(list(P), "ah").box:IsEnabled(), "Bank Columns has both, with the bank's own ticks")
	check((n.errors or 0) == 0, "no errors")
	noPawn()
	-- the same profile without either: the ticks are kept, greyed, and neither counts
	n, M, P = boot("modern", { cols = { "c", "t", "ah", "pawn" }, bankCols = { "c", "pawn" }, fvccCols = true, jkCol = true })
	go(P, M, "bagcols")
	check(sig(list(P)) == "c+v n+~^v pawn+~^v t+^v bd-^v v-^v w-^v age-^v fv-^v cc-^v jk-^v il-^v rq-^v sl-^v ah+~^" and lrow(list(P), "ah").tip == AH_HINT, "without them a saved tick still shows, greyed: " .. sig(list(P)))
	check(more(P, "Narrow Windows").summary == "1 column set aside first", "and neither counts in the Narrow Windows line: " .. tostring(more(P, "Narrow Windows").summary))
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 8. Global Inv Columns: its line, and a plain card with its text, its list and its Reset button
------------------------------------------------------------------------
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin)
	go(P, M, "globalcols")
	local t, tx, cardF, l, b = shown(P, "pagetitle"), shown(P, "text"), shown(P, "card")[1], list(P), btn(P, "Reset Global Column Widths")
	check(#t == 1 and t[1].text.text == "Global Inv Columns" and #shown(P, "head") == 0, skin .. ": Global Inv Columns has its title and no heading")
	check(#tx == 2 and tx[1].text.text == GLOBAL_TEXT and tx[2].text.text == GLOBAL_COLS_TEXT, skin .. ": it opens saying these live outside your profiles, then what its columns are: " .. said(P))
	check(#shown(P, "card") == 1 and #shown(P, "caption") == 0 and #shown(P, "more") == 0 and #shown(P, "list") == 1 and btns(P) == "Reset Global Column Widths" and keyList(P) == "", skin .. ": one plain card, nothing folded")
	check(left(tx[1]) == 0 and bottom(tx[1]) == top(cardF) and top(tx[2]) == top(cardF) + 6 and left(tx[2]) == 10 and top(l) == bottom(tx[2]) and top(b) == bottom(l) + 10 + 4 and left(b) == 10 and bottom(cardF) == top(b) + 26 + 6 and #shown(P, "sep") == 2,
		skin .. ": the opening line above the card; on it the text, the list, then the Reset button")
	check(sig(l) == "c+v t+^v bd+^v il-^v rq-^v sl-^v ah+~^" and names(l) == "Qty|Type|Bind|iLvl|Req lvl|Slot|AH Price", skin .. ": the columns Global Inventory offers, not its four fixed ones: " .. sig(l))
	check(lrow(l, "ah").tip == AH_HINT and not lrow(l, "ah").box:IsEnabled() and lrow(l, "c").tip == nil, skin .. ": AH Price greyed without a price addon, as in Bag Columns")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- its ticks and arrows save to Global Inventory's own settings, not the profile
	local n, M, P = boot("modern")
	local G = n.Inventory:Settings()
	go(P, M, "globalcols")
	local cols0, order0 = table.concat(n.db.cols, ","), table.concat(n.db.colOrder, ",")
	local said0 = heard(n)
	tick(M, lrow(list(P), "il"), true)
	check(n.IndexOf(G.cols, "il") ~= nil and table.concat(n.db.cols, ",") == cols0 and lrow(list(P), "il").box:GetChecked() == true and said0[1] == "globalInv", "ticking iLvl there: Global Inventory's columns, not your bags'")
	tick(M, lrow(list(P), "t"), false)
	check(n.IndexOf(G.cols, "t") == nil and n.IndexOf(n.db.cols, "t") ~= nil and sig(list(P)) == "c+v t-^v bd+^v il+^v rq-^v sl-^v ah+~^", "unticking Type there leaves your bags' Type: " .. sig(list(P)))
	click(M, lrow(list(P), "c").down)
	check(sig(list(P)) == "t-v c+^v bd+^v il+^v rq-^v sl-^v ah+~^" and table.concat(G.colOrder, ",") == "t,n,pawn,c,bd,v,w,age,fv,cc,jk,il,rq,sl,ah" and table.concat(n.db.colOrder, ",") == order0,
		"Qty's down arrow changes places with Type, the next column listed there, in Global Inventory's own order: " .. table.concat(G.colOrder, ","))
	click(M, lrow(list(P), "c").up)
	check(sig(list(P)) == "c+v t-^v bd+^v il+^v rq-^v sl-^v ah+~^" and table.concat(G.colOrder, ",") == order0, "and its up arrow moves it back")
	check(not lrow(list(P), "c").up:IsShown() and not lrow(list(P), "ah").down:IsShown(), "the first row has no up arrow and the last no down arrow")
	-- the Reset button empties Global Inventory's widths, and only those
	G.colWidths.t = 70; n.db.colWidths.t = 80; n.db.bankColWidths.v = 60
	local before = #said0
	click(M, btn(P, "Reset Global Column Widths"))
	check(next(n.Inventory:Settings().colWidths) == nil and n.db.colWidths.t == 80 and n.db.bankColWidths.v == 60 and said0[before + 1] == "globalInv" and BagSmithDB.globalInv == G, "Reset Global Column Widths empties Global Inventory's widths, and not your bags' or bank's")
	check((n.errors or 0) == 0, "no errors")
	-- with a price addon AH Price is live there too
	n, M, P = boot("classic", nil, { ah = true })
	go(P, M, "globalcols")
	check(lrow(list(P), "ah").box:IsEnabled() and lrow(list(P), "ah").tip == AH_TIP and sig(list(P)) == "c+v t+^v bd+^v il-^v rq-^v sl-^v ah+^", "with a price addon AH Price is live there: " .. sig(list(P)))
	tick(M, lrow(list(P), "ah"), false)
	check(n.IndexOf(n.Inventory:Settings().cols, "ah") == nil and n.IndexOf(n.Inventory:Settings().colOrder, "ah") ~= nil, "and can be unticked")
	-- an order saved before a column was offered: the page lists the missing ones last, unticked
	local G2 = n.Inventory:Settings()
	G2.colOrder = { "n", "bd", "c" }; G2.cols = { "c" }
	go(P, M, "globalsheets"); go(P, M, "globalcols")
	check(sig(list(P)) == "bd-v c+^v il-^v rq-^v t-^v sl-^v ah-^" and table.concat(G2.colOrder, ",") == "n,bd,c,il,rq,t,sl,ah", "a saved order that lacks some columns: they are listed after it, unticked: " .. sig(list(P)))
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 9. Sheets: its line, and one plain card with Sheets Remember Their View and the text about icons
------------------------------------------------------------------------
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin)
	go(P, M, "sheets")
	local t, tx, cardF = shown(P, "pagetitle"), shown(P, "text"), shown(P, "card")[1]
	-- (by design since 2.0.0-beta10: sheets are called tabs: the page "Sheets" is "Tabs"; its id and its icon's file are unchanged)
	check(#t == 1 and t[1].text.text == "Tabs" and t[1].icon.texture == MEDIA .. "ui-set-sheets.tga" and #shown(P, "head") == 0, skin .. ": Tabs has its title and no heading")
	-- (by design since 2.0.0-beta18: the card leads with Tab Type, Tab Position and Bottom Tab Placement, then Tabs Remember
	-- Their View; with names there is no second line, and with icons the line about changing one follows the switch)
	check(said(P) == SHEETS_TEXT, skin .. ": its opening line, and with names nothing more: " .. said(P))
	local c = row(P, "check", "sheetViews")
	-- (by design since 2.0.0-beta28: Collapsible Tabs and Hide Tabs in Travel Mode under Tab Placement, two more rows and
	-- two more lines between rows; and the switch is Tabs Remember Their Setup, Shweep: "should the header of this maybe
	-- changed to \"setup\"")
	-- (by design since 2.0.0-beta32, his Option A: Tab Placement, Collapsible Tabs and Hide Tabs in Travel Mode are in the
	-- folded Placement and Collapsing, one step in under Tab Type; as the page opens it is folded, so its rows don't show
	-- and it is the one fold on the card. Opened, its rows are read with every card's below)
	-- (by design since 2.0.0-beta39, Shweep: "update Placement and Collapsing to Placement, Collapsing & Hiding")
	check(keyList(P) == "sheetViews,tabPosition,tabStyle" and #shown(P, "fold") == 1 and shown(P, "fold")[1].title == "Placement, Collapsing & Hiding" and c.text.text == "Tabs Remember Their Setup" and c.help:IsShown() and c.help.text == VIEWS_HELP, skin .. ": Tab Type, Tab Position, Tab Placement, Collapsible Tabs, Hide Tabs in Travel Mode and Tabs Remember Their Setup, with its help: " .. keyList(P))
	check(#shown(P, "card") == 1 and #shown(P, "caption") == 0 and #shown(P, "more") == 0 and #shown(P, "list") == 0 and #shown(P, "btn") == 0 and #shown(P, "sep") == 1, skin .. ": one plain card, no folded More card; one line between rows, none at the fold (" .. #shown(P, "sep") .. ")")
	check(left(tx[1]) == 0 and bottom(tx[1]) == top(cardF) and top(row(P, "pick", "tabStyle")) == top(cardF) + 6 and top(shown(P, "fold")[1]) < top(c) and left(c) == 10 and bottom(cardF) == bottom(c) + 6,
		skin .. ": the opening line above the card; on it the three tab rows, then the switch")
	check(n.db.sheetViews == false and c.box:GetChecked() == false, skin .. ": it is off, as it starts")
	tick(M, c, true)
	check(n.db.sheetViews == true and row(P, "check", "sheetViews").box:GetChecked() == true, skin .. ": ticking it turns it on")
	tick(M, row(P, "check", "sheetViews"), false)
	check(n.db.sheetViews == false, skin .. ": and off again")
	-- with icons on the tabs the second line says how to change one
	n:Set("tabStyle", "icons"); M.runTimers()
	-- (by design since 2.0.0-beta19: the callout Changing a Tab's Icon at the foot of the page, below the card, where the
	-- card's last line said it: ICONS_TEXT, right under the switch)
	local tc = callout(P, "Changing a Tab's Icon")
	check(said(P) == SHEETS_TEXT .. " // " .. ICONS_CALLOUT and tc and top(shown(P, "text")[2]) > top(tc) and top(tc) > bottom(row(P, "check", "sheetViews")), skin .. ": with icons on the tabs the card's line says how to change one: " .. said(P))
	n:Set("tabStyle", "text"); M.runTimers()
	check(said(P) == SHEETS_TEXT, skin .. ": and with names again, nothing more (Tab Type is on this page)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 10. Bag Sheets and Bank Sheets: the line, and the list on a plain card (the bags' in one look, the bank's in the other)
------------------------------------------------------------------------
for i, skin in ipairs(LOOKS) do
	local W, other = SHEETS[i], SHEETS[3 - i]
	local S = skin .. ": " .. W.name .. ": "
	-- a sheet of the player's own in each window (the bags' has an icon of its own)
	local n, M, P = boot(skin, { sheets = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } }, bankSheets = { { n = "Vault", f = { text = "" } } } })
	local otherOrder = table.concat(n.db[other.order], ",")
	go(P, M, W.page)
	local t, line, cardF, l = shown(P, "pagetitle"), shown(P, "text")[1], shown(P, "card")[1], list(P)
	check(#t == 1 and t[1].text.text == W.name and #shown(P, "head") == 0, S .. "its title, and no heading")
	check(said(P) == W.text, S .. "its opening line, as it was: " .. said(P))
	local isBag = W.page == "bagsheets"
	check(#shown(P, "card") == 1 and #shown(P, "caption") == 0 and #shown(P, "more") == 0 and #shown(P, "list") == 1 and #shown(P, "btn") == 0
		and keyList(P) == (isBag and "__otherTab" or "") and #shown(P, "sep") == (isBag and 1 or 0), S .. "one plain card with the list, and nothing folded")
	check(left(line) == 0 and bottom(line) == top(cardF) and top(l) == top(cardF) + 6 and left(l) == 10 and l:GetHeight() == W.n * 26
		and (isBag and bottom(cardF) > bottom(l) + 16 or bottom(cardF) == bottom(l) + 16), S .. "the list starts the card, right under the line")
	check(tabs(l) == W.rows and icons(l):find("%d") == nil, S .. "BagSmith's tabs and your own sheet, each with a tick but All; no icons with names on the tabs: " .. tabs(l))
	-- tick: hide a tab, show it again
	local said0 = heard(n)
	n[W.ui].sheet = "Junk"; n[other.ui].sheet = "Junk"
	tick(M, lrow(list(P), "Junk"), false)
	check(table.concat(n.db[W.hidden], ",") == "Junk" and lrow(list(P), "Junk").box:GetChecked() == false and said0[1] == W.hidden, S .. "unticking Junk hides its tab")
	check(n[W.ui].sheet == "All" and n[other.ui].sheet == "Junk", S .. "and the window, open on Junk, goes to All (the other window stays where it is)")
	tick(M, lrow(list(P), W.own), false)
	check(table.concat(n.db[W.hidden], ",") == "Junk," .. W.own, S .. "a sheet of your own can be hidden too")
	tick(M, lrow(list(P), "Junk"), true); tick(M, lrow(list(P), W.own), true)
	check(#n.db[W.hidden] == 0 and tabs(list(P)) == W.rows, S .. "ticked again, they show")
	-- All: always shown, no tick, but it moves
	local all = lrow(list(P), "All")
	check(not all.box:IsShown() and all.text.points[1][2] == 4 and lrow(list(P), "Gear").text.points[1][2] == 24 and not all.up:IsShown() and all.down:IsShown(), S .. "All has no tick box, its name at the row's left; it has its arrow")
	all.onCheck("All", false)
	check(#n.db[W.hidden] == 0, S .. "All cannot be hidden")
	click(M, all.down)
	check(n.db[W.order][1] == "Gear" and n.db[W.order][2] == "All" and tabs(list(P)):find("^Gear:Gear%+v All:All:%^v ") ~= nil and said0[#said0] == W.order, S .. "All's down arrow moves it under Gear: " .. tabs(list(P)))
	click(M, lrow(list(P), "All").up)
	check(tabs(list(P)) == W.rows, S .. "and its up arrow moves it back")
	click(M, lrow(list(P), W.own).up)
	check(n.db[W.order][W.n - 1] == W.own and n.db[W.order][W.n] ~= W.own, S .. "your own sheet moves like the rest")
	click(M, lrow(list(P), W.own).down)
	check(tabs(list(P)) == W.rows and table.concat(n.db[other.order], ",") == otherOrder and #n.db[other.hidden] == 0, S .. "none of it touched the other window's tabs")
	-- icons on the tabs: the line gains a sentence, and each row carries its tab's icon
	n:Set("tabStyle", "icons"); M.runTimers()
	l = list(P)
	check(said(P) == W.text .. ICON_SENTENCE, S .. "with icons on the tabs the line gains its last sentence: " .. said(P))
	check(icons(l) == W.icons and tabs(l) == W.rows, S .. "and each row carries its tab's icon: " .. icons(l))
	local gear = lrow(l, "Gear")
	check(gear.iconBtn.tip == "Choose this tab's icon" and gear.iconBtn.points[1][1] == "LEFT" and gear.iconBtn.points[1][2] == 24 and gear.text.points[1][2] == 48 and lrow(l, "All").text.points[1][2] == 48 and type(gear.onIcon) == "function",
		S .. "the icon stands after the tick's place, the name after it, and it can be clicked to choose another")
	click(M, gear.iconBtn)
	local K = n.IconPicker
	check(K.frame and K.frame:IsShown() and K.id == "Gear" and K.view == (W.page == "banksheets" and n.Window.bank or n.Window.main), S .. "a click on Gear's icon opens the chooser for that tab, of this window")
	K.frame:Hide()
	tick(M, lrow(list(P), "Junk"), false)
	click(M, lrow(list(P), "All").down)
	check(table.concat(n.db[W.hidden], ",") == "Junk" and n.db[W.order][2] == "All" and icons(list(P)):find("^Gear=132686 All=133652 ") ~= nil, S .. "with icons the ticks and arrows work as they did, each icon moving with its row")
	click(M, lrow(list(P), "All").up); tick(M, lrow(list(P), "Junk"), true)
	n:Set("tabStyle", "text"); M.runTimers()
	check(said(P) == W.text and icons(list(P)):find("%d") == nil and tabs(list(P)) == W.rows, S .. "names again: the sentence and the icons go")
	-- the other window's page, in this look: its own line and list
	go(P, M, other.page)
	check(said(P) == other.text and tabs(list(P)) == other.rows and shown(P, "pagetitle")[1].text.text == other.name and #shown(P, "head") == 0 and #shown(P, "card") == 1, S .. "(and " .. other.name .. " has its own line and list)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 11. Global Inv Sheets and Global Inv Sections
------------------------------------------------------------------------
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin, { sheets = { { n = "Cloth", f = { text = "cloth" } } } })
	-- Global Inv Sheets
	go(P, M, "globalsheets")
	local t, tx, cardF, l = shown(P, "pagetitle"), shown(P, "text"), shown(P, "card")[1], list(P)
	-- (by design since 2.0.0-beta10: sheets are called tabs: the page "Global Inv Sheets" is "Global Inv Tabs")
	check(#t == 1 and t[1].text.text == "Global Inv Tabs" and #shown(P, "head") == 0, skin .. ": Global Inv Tabs has its title and no heading")
	check(said(P) == GLOBAL_TEXT .. " // " .. GLOBAL_SHEETS_TEXT, skin .. ": it opens saying these live outside your profiles, then what its tabs are: " .. said(P))
	check(#shown(P, "card") == 1 and #shown(P, "caption") == 0 and #shown(P, "more") == 0 and #shown(P, "list") == 1 and #shown(P, "btn") == 0 and keyList(P) == "" and #shown(P, "sep") == 1, skin .. ": one plain card, nothing folded")
	check(left(tx[1]) == 0 and bottom(tx[1]) == top(cardF) and top(tx[2]) == top(cardF) + 6 and left(tx[2]) == 10 and top(l) == bottom(tx[2]) and left(l) == 10 and bottom(cardF) == bottom(l) + 16,
		skin .. ": the opening line above the card; on it the text, then the list")
	check(tabs(l) == GLOBAL_TABS, skin .. ": the built-in tabs only, not your own sheets: " .. tabs(l))
	-- Global Inv Sections
	go(P, M, "globalsections")
	t, tx, cardF = shown(P, "pagetitle"), shown(P, "text"), shown(P, "card")[1]
	check(#t == 1 and t[1].text.text == "Global Inv Sections" and #shown(P, "head") == 0, skin .. ": Global Inv Sections has its title and no heading")
	check(said(P) == GLOBAL_TEXT .. " // " .. GLOBAL_SECTIONS_TEXT, skin .. ": it opens saying these live outside your profiles; its own text is on the card: " .. said(P))
	local pk = row(P, "pick", "__globalGrp")
	-- (by design since 2.0.0-beta18, Shweep, of names for All: "Combined")
	check(keyList(P) == "__globalGrp" and pk and pk.text.text == "Open with Sections" and seg(pk) == "none=Combined,type=By Section*" and not pk.help:IsShown() and #shown(P, "seg") == 0, skin .. ": Open with Sections is two picture cards, the one in use marked: " .. seg(pk))
	check(#shown(P, "card") == 1 and #shown(P, "caption") == 0 and #shown(P, "more") == 0 and #shown(P, "list") == 0 and #shown(P, "btn") == 0 and #shown(P, "sep") == 1, skin .. ": one plain card, nothing folded")
	check(left(tx[1]) == 0 and bottom(tx[1]) == top(cardF) and top(pk) == top(cardF) + 6 and left(pk) == 10 and top(tx[2]) == bottom(pk) and left(tx[2]) == 10 and bottom(cardF) == bottom(tx[2]) + 6,
		skin .. ": the opening line above the card; on it the choice, then its text")
	check(pk.cards[1].drawn == #P.PICTURES.__globalGrp.none() and pk.cards[2].drawn == #P.PICTURES.__globalGrp.type() and pk.cards[1].drawn == 44 and pk.cards[2].drawn == 35, skin .. ": each card has its drawing: " .. tostring(pk.cards[1].drawn) .. ", " .. tostring(pk.cards[2].drawn))
	local ar, ag, ab = n.Skins:Accent()
	check(same(pk.cards[2].edge[1].color, ar, ag, ab) and pk.cards[2].edge[1].color[4] == 1 and pk.cards[1].edge[1].color[4] == 0.7, skin .. ": the one in use has the accent around it")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- what they save is Global Inventory's own, not the profile's
	local n, M, P = boot("classic", { sheets = { { n = "Cloth", f = { text = "cloth" } } } })
	local G = n.Inventory:Settings()
	go(P, M, "globalsheets")
	local order0 = table.concat(n.db.tabOrder, ",")
	local said0 = heard(n)
	tick(M, lrow(list(P), "Junk"), false)
	check(table.concat(G.hiddenTabs, ",") == "Junk" and #n.db.hiddenTabs == 0 and lrow(list(P), "Junk").box:GetChecked() == false and said0[1] == "globalInv", "unticking Junk hides it in Global Inventory only")
	tick(M, lrow(list(P), "Junk"), true)
	check(#G.hiddenTabs == 0 and tabs(list(P)) == GLOBAL_TABS, "ticked again, it shows")
	lrow(list(P), "All").onCheck("All", false)
	check(#G.hiddenTabs == 0 and not lrow(list(P), "All").box:IsShown(), "All cannot be hidden there either")
	click(M, lrow(list(P), "All").down)
	check(G.tabOrder[1] == "Gear" and G.tabOrder[2] == "All" and table.concat(n.db.tabOrder, ",") == order0 and tabs(list(P)):find("^Gear:Gear%+v All:All:%^v ") ~= nil, "All's down arrow moves it in Global Inventory's own order, not your bags'")
	click(M, lrow(list(P), "All").up)
	check(tabs(list(P)) == GLOBAL_TABS and table.concat(G.tabOrder, ",") == "All,Gear,Consumables,TradeGoods,Quest,Junk,GearSets,Bank", "and back")
	-- Global Inventory open on a tab that is then hidden goes to All
	n.Window:Show(); M.runTimers(); M.runTimers()
	local V = n.Window.main
	click(M, V.btnGlobal); M.runTimers()
	V:SetSheet("Junk"); M.runTimers()
	check(n.ui.global and V.st.sheet == "Junk", "(Global Inventory is open on its Junk tab)")
	tick(M, lrow(list(P), "Junk"), false)
	check(V.st.sheet == "All" and table.concat(G.hiddenTabs, ",") == "Junk" and #n.db.hiddenTabs == 0, "hiding the tab it is on sends Global Inventory to All")
	tick(M, lrow(list(P), "Junk"), true)
	-- icons on the tabs: one more line, and no icons in its list
	n:Set("tabStyle", "icons"); M.runTimers()
	local tx = shown(P, "text")
	check(said(P) == GLOBAL_TEXT .. " // " .. GLOBAL_SHEETS_TEXT .. " // " .. GLOBAL_ICONS_TEXT and inside(shown(P, "card")[1], tx[3]) and top(tx[3]) == bottom(tx[2]) and top(list(P)) == bottom(tx[3]) and icons(list(P)):find("%d") == nil,
		"with icons on the tabs the card gains one line above the list, and the list has no icons")
	n:Set("tabStyle", "text"); M.runTimers()
	check(#texts(P) == 2, "names again: the line goes")
	-- Global Inv Sections
	go(P, M, "globalsections")
	local grp0 = n.db.grp
	local before = #said0
	click(M, row(P, "pick", "__globalGrp").cards[1])
	check(G.grp == "none" and n.db.grp == grp0 and seg(row(P, "pick", "__globalGrp")) == "none=Combined*,type=By Section" and said0[before + 1] == "globalInv", "pressing Combined sets Global Inventory's own choice, not your profile's (" .. "by design since 2.0.0-beta18: was All)")
	click(M, row(P, "pick", "__globalGrp").cards[2])
	check(G.grp == "type" and n.db.grp == grp0 and seg(row(P, "pick", "__globalGrp")) == "none=Combined,type=By Section*", "and By Section sets it back")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 12. Sorting & Filters: a new opening line, and its two short cards as one
------------------------------------------------------------------------
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin)
	go(P, M, "sorting")
	local t, tx, cardF = shown(P, "pagetitle"), shown(P, "text"), shown(P, "card")[1]
	check(#t == 1 and t[1].text.text == "Sorting & Filters" and t[1].icon.texture == MEDIA .. "ui-set-filter.tga" and #shown(P, "head") == 0, skin .. ": Sorting & Filters has its title and no heading")
	-- (by design since 2.0.0-beta19: the search shortcuts are the callout Search Shortcuts at the foot of the page, in its
	-- own words; they were the card's last line, SHORTCUTS_TEXT, so the card has one row and one hairline fewer)
	local sc = callout(P, "Search Shortcuts")
	check(said(P) == SORTING_TEXT .. " // " .. HEADER_TEXT .. " // " .. SHORTCUTS_CALLOUT and sc ~= nil, skin .. ": a new opening line, then the two texts the page had: " .. said(P))
	check(#shown(P, "card") == 1 and #shown(P, "caption") == 0 and #shown(P, "more") == 0 and #shown(P, "list") == 0 and #shown(P, "btn") == 0 and #shown(P, "sep") == 3, skin .. ": one plain card, nothing folded, a hairline between each row and the next")
	local s, ms, hj = row(P, "seg", "sort"), row(P, "check", "mergeStacks"), row(P, "check", "hideJunk")
	check(keyList(P) == "hideJunk,mergeStacks,sort" and #shown(P, "seg") == 1 and #shown(P, "check") == 2 and #shown(P, "pick") == 0, skin .. ": three settings on it: " .. keyList(P))
	check(s.text.text == "Open Sorted By" and seg(s) == "quality=Rarity*,name=A-Z,ilvl=iLvl,newest=New,oldest=Old,off=Off" and s.help:IsShown() and s.help.text == SORT_HELP, skin .. ": Open Sorted By, six written buttons, with its help: " .. seg(s))
	check(ms.text.text == "Merge Stacks" and ms.help:IsShown() and ms.help.text == MERGE_HELP and hj.text.text == "Hide Junk on the All Tab" and hj.help:IsShown() and hj.help.text == JUNK_HELP, skin .. ": Merge Stacks and Hide Junk on the All Tab, each with its help")   -- (by design since 2.0.0-beta10: sheets are called tabs: it was "Hide Junk on the All Sheet")
	-- in order down the one card
	-- (by design since 2.0.0-beta19: the card ends after Hide Junk; the search shortcuts are in the callout below it)
	check(left(tx[1]) == 0 and bottom(tx[1]) == top(cardF) and top(s) == top(cardF) + 6 and top(tx[2]) == bottom(s) and top(ms) == bottom(tx[2]) and top(hj) == bottom(ms) and bottom(cardF) == bottom(hj) + 6 and sc and top(sc) > bottom(cardF) and top(tx[3]) > top(sc),
		skin .. ": the opening line above the card; on it Open Sorted By, the text about headers, Merge Stacks, Hide Junk; the search shortcuts in the callout under it")
	check(left(s) == 10 and left(tx[2]) == 10 and left(ms) == 10 and left(hj) == 10 and tx[2].text.text == HEADER_TEXT and tx[3].text.text == SHORTCUTS_CALLOUT, skin .. ": all four on the card")
	-- each saves what it saved
	check(n.db.sort == "quality" and n.db.mergeStacks == false and n.db.hideJunk == false, skin .. ": (a fresh profile: by rarity, stacks apart, junk shown)")
	local saved = {}
	for i, want in ipairs({ "name", "ilvl", "newest", "oldest", "off", "quality" }) do
		local b
		for _, x in ipairs(row(P, "seg", "sort").btns) do if x.value == want then b = x end end
		click(M, b)
		local on
		for _, x in ipairs(row(P, "seg", "sort").btns) do if x.active then on = (on and on .. "," or "") .. x.value end end
		saved[i] = tostring(n.db.sort) .. "/" .. tostring(on)
	end
	check(table.concat(saved, " ") == "name/name ilvl/ilvl newest/newest oldest/oldest off/off quality/quality", skin .. ": each of the six buttons sets how the bags open sorted, and is then the marked one: " .. table.concat(saved, " "))
	tick(M, ms, true)
	check(n.db.mergeStacks == true and n.db.hideJunk == false and row(P, "check", "mergeStacks").box:GetChecked() == true, skin .. ": ticking Merge Stacks turns it on, and only that")
	tick(M, row(P, "check", "hideJunk"), true)
	check(n.db.hideJunk == true and row(P, "check", "hideJunk").box:GetChecked() == true, skin .. ": ticking Hide Junk on the All Tab turns it on")   -- (by design since 2.0.0-beta10: sheets are called tabs: the message names the row as it is now)
	tick(M, row(P, "check", "mergeStacks"), false); tick(M, row(P, "check", "hideJunk"), false)
	check(n.db.mergeStacks == false and n.db.hideJunk == false, skin .. ": and both off again")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 13. Every setting and button these pages had is still there, once, and opening the pages saves nothing
------------------------------------------------------------------------
-- what each page held before this beta: its settings (kind of row, key, name, help), its lists and its buttons. Global
-- Inv Sections' choice is the one row whose kind changed: written buttons then, picture cards now.
local WAS = {
	-- (by design since 2.0.0-beta18, Shweep's notes of 1 Dec: Columns holds List view's three row settings, which were on
	-- Style; Tabs holds the three tab rows, which were Style's Tabs card)
	{ "columns", rows = { { "check", "itemMenuButton", "Item Menu Button", MENU_HELP }, { "step", "rowHeight", "Row Height" }, { "check", "dense", "Compact Rows", "Shorter rows in List view" }, { "check", "rtext", "Color Item Names by Rarity" } }, lists = 0, btns = "" },
	{ "bagcols", rows = {}, lists = 2, btns = "Reset Bags Column Widths" },
	{ "bankcols", rows = {}, lists = 2, btns = "Reset Bank Column Widths" },
	{ "globalcols", rows = {}, lists = 1, btns = "Reset Global Column Widths" },
	-- (by design since 2.0.0-beta10: sheets are called tabs: the two names below were "Sheets Remember Their View" and
	-- "Hide Junk on the All Sheet"; their keys and what they save are unchanged)
	-- (by design since 2.0.0-beta26: Tab Type's line said for four choices; Tab Position with no line, since names stand on a
	-- side too; Bottom Tab Placement is Tab Placement, for every side)
	-- (by design since 2.0.0-beta28: Collapsible Tabs and Hide Tabs in Travel Mode, and Tabs Remember Their Setup)
	{ "sheets", rows = { { "check", "sheetViews", "Tabs Remember Their Setup", VIEWS_HELP }, { "pick", "tabStyle", "Tab Type", "Right-click any tab to choose its icon.\nWith Icons alone, its name shows in a tooltip on mouseover." }, { "pick", "tabPosition", "Tab Position" }, { "pick", "tabBottom", "Tab Placement" },
		-- (by design since 2.0.0-beta31, Shweep: "still think a player should be aware": with the tabs inside, as Modern's
		-- are here, Collapsible Tabs' line is its reason, in view; "prefer collapsible from folding": the handle collapses
		-- them. Hide Tabs in Travel Mode is picture cards, the Travel Mode signpost before its name; its line names the
		-- signpost, and fits its width here without a break. A name or line given as a function is worked out for the skin.)
		-- (by design since 2.0.0-beta32, his Option A: in the folded Placement and Collapsing, opened here, Collapsible Tabs
		-- stands beside Hide Tabs in Travel Mode at half the width, where a sentence is wider than a line, so its line no
		-- longer breaks between its sentences; with the tabs inside (Modern here) it is the one-line row, its reason)
		{ "pick", "tabsCollapsible", "Collapsible Tabs", function(n, skin) return skin == "modern" and "Only tabs outside the window can collapse. Set Tab Placement to Below the Window to use this." or "Adds a handle where your tabs meet the window. Click it to collapse the tabs, and again to bring them back." end },
		{ "pick", "tabsTravelHide", function(n) return n.SettingsPanel.IconText("Interface\\AddOns\\BagSmith\\Media\\ui-signpost.tga", 16) .. " Hide Tabs in Travel Mode" end, "Hides your tabs in Travel Mode (the signpost by the close button), for more room. With Collapsible Tabs on, the handle brings them back." } }, lists = 0, btns = "" },
	{ "bagsheets", rows = { { "check", "__otherTab", "Other Tab", "Adds an Other tab after Junk for items no other visible tab shows.\nHiding a tab moves its items to Other." } }, lists = 1, btns = "" },
	{ "banksheets", rows = {}, lists = 1, btns = "" },
	{ "globalsheets", rows = {}, lists = 1, btns = "" },
	{ "globalsections", rows = { { "pick", "__globalGrp", "Open with Sections" } }, lists = 0, btns = "" },
	{ "sorting", rows = { { "seg", "sort", "Open Sorted By", SORT_HELP }, { "check", "mergeStacks", "Merge Stacks", MERGE_HELP }, { "check", "hideJunk", "Hide Junk on the All Tab", JUNK_HELP } }, lists = 0, btns = "" },
}
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin)
	local G = n.Inventory:Settings()
	local db0, g0 = ser(n.db), ser(G)
	-- every page of the list, folded as it opens
	for _, p in ipairs(PAGES) do go(P, M, p[1]) end
	check(ser(n.db) == db0 and ser(n.Inventory:Settings()) == g0 and BagSmithDB.globalInv == G, skin .. ": opening every page saves nothing, in the profile or in Global Inventory's settings")
	openAll(P, M)
	local wrong, pages = {}, 0
	for _, was in ipairs(WAS) do
		local page = was[1]
		pages = pages + 1
		go(P, M, page)
		local keys = {}
		for _, r in ipairs(was.rows) do
			keys[#keys + 1] = r[2]
			local w = row(P, r[1], r[2])
			if not w then wrong[#wrong + 1] = page .. ": " .. r[2] .. " is missing"
			else
				local name, want = r[3], r[4]
				if type(name) == "function" then name = name(n, skin) end
				if type(want) == "function" then want = want(n, skin) end
				if w.text.text ~= name then wrong[#wrong + 1] = page .. ": " .. r[2] .. " is named " .. tostring(w.text.text) end
				local help = w.help:IsShown() and w.help.text or nil
				if help ~= want then wrong[#wrong + 1] = page .. ": " .. r[2] .. "'s help is " .. tostring(help) end
			end
		end
		table.sort(keys)
		if keyList(P) ~= table.concat(keys, ",") then wrong[#wrong + 1] = page .. " shows " .. keyList(P) end
		-- each once: no key on two rows, no button twice
		local seen = {}
		for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do if seen[w.key] then wrong[#wrong + 1] = page .. ": " .. tostring(w.key) .. " twice" end; seen[w.key] = true end end
		local labels = {}
		for _, b in ipairs(shown(P, "btn")) do if labels[b.label.text] then wrong[#wrong + 1] = page .. ": " .. b.label.text .. " twice" end; labels[b.label.text] = true end
		if #shown(P, "list") ~= was.lists then wrong[#wrong + 1] = page .. " has " .. #shown(P, "list") .. " list(s)" end
		if btns(P) ~= was.btns then wrong[#wrong + 1] = page .. "'s buttons are " .. btns(P) end
		if #shown(P, "head") ~= 0 then wrong[#wrong + 1] = page .. " has a heading" end
	end
	check(pages == 10 and #wrong == 0, skin .. ": with every card open, each of the ten pages holds every setting, list and button it had, under its key or name, with its help, once, and nothing else (" .. table.concat(wrong, "; ") .. ")")
	-- both folded cards held open at once (a test's doing): each on its own card, in order
	go(P, M, "bagcols")
	check(#shown(P, "card") == 3 and top(list(P, 1)) < top(more(P, "Column Widths")) and top(more(P, "Column Widths")) < top(btn(P, "Reset Bags Column Widths")) and top(btn(P, "Reset Bags Column Widths")) < top(more(P, "Narrow Windows")) and top(more(P, "Narrow Windows")) < top(list(P, 2)),
		skin .. ": (both held open: the list, Column Widths with its button, Narrow Windows with its list)")
	check(ser(n.db) == db0 and ser(n.Inventory:Settings()) == g0, skin .. ": and with every card open, still nothing saved")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 14. Search still finds every row, under the heading it had or its card's name
------------------------------------------------------------------------
do   -- (what a search finds does not depend on the look: the Modern look here, and the Classic look runs the links, below)
	local n, M, P = boot("modern")
	go(P, M, "general")
	local function find(q) P:SetQuery(q); M.runTimers(); return keysShown(P) end
	-- Columns
	local k = find("item menu button")
	local w = row(P, "check", "itemMenuButton")
	check(k.itemMenuButton == "check" and under(P, w) == "Columns" and onPage(P, w) == "Columns" and titles(P) == "Results:|Columns" and #shown(P, "pagetitle") == 0, "Item Menu Button is found by its name, under Columns, the plain card's name: " .. titles(P) .. " / " .. heads(P))
	k = find("three dots")
	check(k.itemMenuButton == "check" and under(P, row(P, "check", "itemMenuButton")) == "Columns", "and by its help")
	-- Bag Columns and Bank Columns: the list under the page's name, the folded cards under their own
	k = find("req lvl")
	local l1, l2, l3 = list(P, 1), list(P, 2), list(P, 3)
	check(titles(P) == "Results:|Bag Columns|Bank Columns|Global Inv Columns" and heads(P) == "Bag Columns|Bank Columns|Global Inv Columns" and #shown(P, "list") == 3 and sig(l1) == FRESH_COLS and sig(l2) == FRESH_COLS,
		"a column's name finds each window's list of columns, whole, under the page's name as a heading: " .. heads(P))
	check(under(P, l1) == "Bag Columns" and onPage(P, l1) == "Bag Columns" and under(P, l2) == "Bank Columns" and onPage(P, l2) == "Bank Columns" and under(P, l3) == "Global Inv Columns" and #shown(P, "more") == 0 and #shown(P, "caption") == 0,
		"each under its own page, with no folded card or More in the results")
	k = find("narrow windows")
	check(titles(P) == "Results:|Bag Columns|Bank Columns" and heads(P) == "Narrow Windows|Narrow Windows" and #shown(P, "list") == 2 and sig(list(P, 1)) == FRESH_ASIDE and sig(list(P, 2)) == FRESH_ASIDE and #shown(P, "more") == 0,
		"Narrow Windows finds that card on both pages, as a heading with its list (the fold does not count): " .. titles(P) .. " / " .. heads(P))
	check(said(P) == NARROW_TEXT .. " // " .. ALWAYS_TEXT .. " // " .. NARROW_TEXT .. " // " .. ALWAYS_TEXT and #shown(P, "btn") == 0, "whole, its texts too, and not the Reset buttons")
	k = find("column widths")
	check(heads(P):find("^Column Widths|Column Widths|Global Inv Columns") ~= nil and btn(P, "Reset Bags Column Widths") and under(P, btn(P, "Reset Bags Column Widths")) == "Column Widths" and onPage(P, btn(P, "Reset Bags Column Widths")) == "Bag Columns"
		and under(P, btn(P, "Reset Bank Column Widths")) == "Column Widths" and onPage(P, btn(P, "Reset Bank Column Widths")) == "Bank Columns" and texts(P)[1] == RESIZE_TEXT and texts(P)[2] == RESIZE_TEXT,
		"Column Widths finds that card on both pages, with how to resize and each Reset button: " .. heads(P))
	check(under(P, btn(P, "Reset Global Column Widths")) == "Global Inv Columns" and onPage(P, btn(P, "Reset Global Column Widths")) == "Global Inv Columns", "and Global Inventory's Reset button, under its page's name")
	-- the Reset buttons by name
	k = find("reset bags column widths")
	check(btns(P) == "Reset Bags Column Widths" and titles(P) == "Results:|Bag Columns" and heads(P) == "Column Widths" and #shown(P, "text") == 0 and #shown(P, "list") == 0, "Reset Bags Column Widths is found by its name, alone, under Column Widths: " .. btns(P))
	k = find("reset bank column widths")
	check(btns(P) == "Reset Bank Column Widths" and titles(P) == "Results:|Bank Columns" and heads(P) == "Column Widths", "Reset Bank Column Widths likewise: " .. btns(P))
	k = find("reset global column widths")
	check(btns(P) == "Reset Global Column Widths" and titles(P) == "Results:|Global Inv Columns" and heads(P) == "Global Inv Columns", "and Reset Global Column Widths, under Global Inv Columns: " .. btns(P))
	-- a button in the results is the real thing
	n.db.colWidths.t = 80; n.db.bankColWidths.t = 80
	k = find("reset bank column widths")
	click(M, btn(P, "Reset Bank Column Widths"))
	check(next(n.db.bankColWidths) == nil and n.db.colWidths.t == 80 and P:Searching(), "pressed in the results, it empties the bank's widths")
	n.db.colWidths.t = nil
	-- a page's name finds the whole page
	k = find("bank columns")
	check(titles(P) == "Results:|Bank Columns|Style" and heads(P) == "Bank Columns|Column Widths|Narrow Windows|Scale, Text Size & Font" and #shown(P, "list") == 2 and btns(P) == "Reset Bank Column Widths" and said(P) == RESIZE_TEXT .. " // " .. NARROW_TEXT .. " // " .. ALWAYS_TEXT,   -- (by design since 2.3.0-beta1: the plain-words pass, batch 3 #4: Item Text Size's help now names columns and the bank, so Style's card is found too)
		"Bank Columns, the page's name, finds all of it under its three headings (and Style's card, whose Item Text Size help names columns and the bank): " .. heads(P))
	-- Sheets
	k = find("sheets remember")
	w = row(P, "check", "sheetViews")
	-- (by design since 2.0.0-beta10: sheets are called tabs: the row is Tabs Remember Their View, on the page and the card
	-- named Tabs; the words typed here, "sheets remember", still find it, since "sheet" finds what "tab" finds)
	check(k.sheetViews == "check" and under(P, w) == "Tabs" and onPage(P, w) == "Tabs" and titles(P) == "Results:|Tabs", "Tabs Remember Their Setup is found by the name it had, under Tabs: " .. heads(P))
	k = find("keeps its own view")
	check(k.sheetViews == "check" and titles(P) == "Results:|Tabs", "and by its help")   -- (by design since 2.0.0-beta10: sheets are called tabs: the page Sheets is Tabs)
	k = find("trade goods")
	local found = {}
	for _, l in ipairs(shown(P, "list")) do found[#found + 1] = tostring(onPage(P, l)) .. ">" .. tostring(under(P, l)) end
	-- (by design since 2.0.0-beta10: sheets are called tabs: the three pages and their cards are Bag Tabs, Bank Tabs and Global Inv Tabs)
	check(table.concat(found, ","):find("Bag Tabs>Bag Tabs,Bank Tabs>Bank Tabs,Global Inv Tabs>Global Inv Tabs", 1, true) ~= nil, "a tab's name finds each window's list of tabs, under the page's name: " .. table.concat(found, ","))
	k = find("global inv sheets")
	-- (the three Global Inventory pages keep their explanation in search results, as the card's first line: Shweep's
	-- 1.9.0-beta6 request that each says its settings live outside the profile)
	-- (by design since 2.0.0-beta10: sheets are called tabs: the page and its card are Global Inv Tabs; the words typed
	-- above, "global inv sheets", still find it, since "sheet" finds what "tab" finds)
	check(titles(P) == "Results:|Global Inv Tabs" and heads(P) == "Global Inv Tabs" and said(P) == GLOBAL_TEXT .. " // " .. GLOBAL_SHEETS_TEXT and tabs(list(P)) == GLOBAL_TABS, "Global Inv Tabs, by the name it had: its card whole, under the page's name, the explanation first: " .. said(P))
	-- Global Inv Sections
	k = find("open with sections")
	w = row(P, "pick", "__globalGrp")
	check(k.__globalGrp == "pick" and k.grp == "pick" and under(P, w) == "Global Inv Sections" and onPage(P, w) == "Global Inv Sections" and seg(w) == "none=Combined,type=By Section*", "Open with Sections finds Global Inventory's choice under Global Inv Sections (and your bags' on Sections)")
	-- Sorting & Filters: each row under the heading it had
	k = find("open sorted by")
	w = row(P, "seg", "sort")
	check(k.sort == "seg" and not k.mergeStacks and not k.hideJunk and under(P, w) == "Sorting" and onPage(P, w) == "Sorting & Filters" and heads(P) == "Sorting" and titles(P) == "Results:|Sorting & Filters", "Open Sorted By is found under Sorting: " .. heads(P))
	k = find("a-z")
	check(k.sort == "seg" and heads(P) == "Sorting", "by an option's name")
	k = find("where they sit")
	check(k.sort == "seg" and not k.mergeStacks, "and by its help")
	k = find("merge stacks")
	w = row(P, "check", "mergeStacks")
	check(k.mergeStacks == "check" and not k.sort and not k.hideJunk and under(P, w) == "Filters" and onPage(P, w) == "Sorting & Filters" and heads(P) == "Filters", "Merge Stacks is found under Filters, the heading it had: " .. heads(P))
	k = find("total count")
	check(k.mergeStacks == "check" and heads(P) == "Filters", "and by its help")
	k = find("hide junk on the all sheet")
	w = row(P, "check", "hideJunk")
	-- (by design since 2.0.0-beta10: sheets are called tabs: the row is Hide Junk on the All Tab, and the message says so;
	-- the words typed above, "hide junk on the all sheet", still find it, since "sheet" finds what "tab" finds)
	check(k.hideJunk == "check" and not k.mergeStacks and under(P, w) == "Filters" and titles(P) == "Results:|Sorting & Filters", "Hide Junk on the All Tab is found by the name it had, under Filters too: " .. heads(P))
	k = find("junk stays")
	check(k.hideJunk == "check" and under(P, row(P, "check", "hideJunk")) == "Filters", "and by its help")
	-- a row in the results is the real thing
	tick(M, row(P, "check", "hideJunk"), true)
	check(n.db.hideJunk == true and P:Searching(), "ticked in the results, Hide Junk is on")
	n:Set("hideJunk", false); M.runTimers()
	-- the two old headings, and the page's name
	k = find("filters")
	-- (by design since 2.0.0-beta19: and the callout Search Shortcuts under its own title, as a callout is found)
	check(k.sort == "seg" and k.mergeStacks == "check" and k.hideJunk == "check" and heads(P) == "Sorting|Filters|Search Shortcuts" and said(P) == HEADER_TEXT .. " // " .. SHORTCUTS_CALLOUT
		and under(P, row(P, "seg", "sort")) == "Sorting" and under(P, row(P, "check", "mergeStacks")) == "Filters" and under(P, shown(P, "text")[2]) == "Search Shortcuts" and under(P, shown(P, "text")[1]) == "Sorting",
		"the page's name finds all of it under the two headings it had, each text under its own: " .. heads(P))
	check(said(P):find(SORTING_TEXT, 1, true) == nil, "(the opening line is not part of the results)")
	-- the search over, the page it started from; a page left with a card open is as it was left
	P:SetQuery(""); M.runTimers()
	check(not P:Searching() and P.page == "general" and #shown(P, "pagetitle") == 1, "clearing the box is back on the page it started from")
	go(P, M, "bagcols")
	check(openOnes(P) == "" and #shown(P, "list") == 1 and #texts(P) == 1, "searching opened nothing: Bag Columns is folded as before")
	click(M, more(P, "Narrow Windows"))
	find("narrow windows")
	check(#shown(P, "more") == 0 and heads(P) == "Narrow Windows|Narrow Windows", "(searched from Bag Columns with Narrow Windows open)")
	P:SetQuery(""); M.runTimers()
	check(P.page == "bagcols" and openOnes(P) == "Narrow Windows" and mores(P) == FRESH_MORES and sig(list(P, 2)) == FRESH_ASIDE, "the search over, the page is as it was left: Narrow Windows open, Column Widths folded")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 15. Links to the headings these pages had still land
------------------------------------------------------------------------
do
	local n, M, P = boot("classic")
	-- a heading that is now a plain card's name: the link lands on the card and opens nothing
	local PLAIN = { { "columns", "Columns" }, { "bagcols", "Bag Columns" }, { "bankcols", "Bank Columns" }, { "globalcols", "Global Inv Columns" }, { "sheets", "Sheets" }, { "bagsheets", "Bag Sheets" },
		{ "banksheets", "Bank Sheets" }, { "globalsheets", "Global Inv Sheets" }, { "globalsections", "Global Inv Sections" }, { "sorting", "Sorting" }, { "sorting", "Filters" }, { "sorting", "filters" }, { "bagcols", "bag columns" } }
	for _, link in ipairs(PLAIN) do
		go(P, M, "general")
		local ok, y = P:Open(link[1], link[2])
		M.runTimers()
		-- (by design since 2.0.0-beta18: Columns has two plain cards, Rows then Columns, and a link that names Columns lands on
		-- the second; every other page here has one)
		local cs = shown(P, "card")
		table.sort(cs, function(x, z) return top(x) < top(z) end)
		local two = link[1] == "columns"
		local c = cs[two and 2 or 1]
		check(ok == true and y ~= nil and P.page == link[1] and c and y == top(c) and (two or y == bottom(shown(P, "text")[1])) and openOnes(P) == "" and #cs == (two and 2 or 1) and #shown(P, "head") == 0,
			"a link to " .. link[1] .. " > " .. link[2] .. " lands on the plain card, and opens nothing (" .. tostring(y) .. ")")
	end
	-- a heading that is now a folded card: the link opens it, and only it
	for _, W in ipairs(WINDOWS) do
		for _, h in ipairs({ "Narrow Windows", "Column Widths", "narrow windows" }) do
			go(P, M, "general")
			local ok, y = P:Open(W.page, h)
			M.runTimers()
			local want = h == "Column Widths" and "Column Widths" or "Narrow Windows"
			local m = more(P, want)
			check(ok == true and y ~= nil and P.page == W.page and openOnes(P) == want and y == top(m) and y > bottom(shown(P, "card")[1]), "a link to " .. W.name .. " > " .. h .. " opens " .. want .. ", only that, and lands on it (" .. tostring(y) .. ")")
		end
		-- as the page stands once the card a link opened before has folded
		local ok, y = P:Open(W.page, "Column Widths")
		check(ok and openOnes(P) == "Column Widths" and y == top(more(P, "Column Widths")) and btn(P, W.reset) ~= nil and list(P, 2) == nil, W.name .. ": a link to the other card folds the one a link opened")
		ok, y = P:Open(W.page, "Narrow Windows")
		check(ok and openOnes(P) == "Narrow Windows" and y == top(more(P, "Narrow Windows")) and y == top(more(P, "Column Widths")) + 36 and list(P, 2) ~= nil, W.name .. ": and back, to where Narrow Windows stands with Column Widths folded")
	end
	-- the scroll goes there
	local ok, y = P:Open("bagcols", "Narrow Windows")
	local room = math.max(0, P.frame.child:GetHeight() - P.scroll:GetHeight())
	check(ok and room > 0 and y - 4 > 0 and P.scroll:GetVerticalScroll() == math.min(room, y - 4), "the page is scrolled to the card a link names")
	-- a heading of another page, or none
	ok, y = P:Open("bagcols", "Columns")
	check(ok == true and y == nil and P.page == "bagcols", "(a heading the page does not have leaves it at the top, as before)")
	ok, y = P:Open("sorting")
	check(ok == true and y == nil and P.page == "sorting" and row(P, "seg", "sort") ~= nil, "(and a link to the page alone opens it)")
	check(P:Open("nosuchpage", "Columns") == false, "(a page Settings does not have opens nothing)")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- as What's New's notes link to them
	local n, M, P = boot("modern")
	local WN = n.WhatsNew
	local MINE = { columns = true, bagcols = true, bankcols = true, globalcols = true, sheets = true, bagsheets = true, banksheets = true, globalsheets = true, sorting = true, dynamic = true, custom = true, globalsections = true }
	local t = WN.Linkify("Tick Pawn in Settings > Bag Columns or Bank Columns.")
	check(t == "Tick Pawn in " .. WN.LINK_COLOR .. "|Hbagsmith:settings:bagcols:|hSettings > Bag Columns|h|r or Bank Columns.", "an older note's Settings > Bag Columns is still a link: " .. t)
	go(P, M, "general")
	check(WN.OnLink("bagsmith:settings:bagcols:") == true and P.page == "bagcols" and openOnes(P) == "" and shown(P, "pagetitle")[1].text.text == "Bag Columns", "and it opens Bag Columns, folded")
	t = WN.Linkify("you choose which in Settings > Bag Columns > Narrow Windows.")
	check(t:find("|Hbagsmith:settings:bagcols:Narrow Windows|hSettings > Bag Columns > Narrow Windows|h|r.", 1, true) ~= nil and WN.OnLink("bagsmith:settings:bagcols:Narrow Windows") == true and openOnes(P) == "Narrow Windows",
		"a note's Settings > Bag Columns > Narrow Windows opens that card")
	t = WN.Linkify("see Settings > Columns > Bank Columns.")
	check(t:find("|Hbagsmith:settings:bankcols:|hSettings > Columns > Bank Columns|h|r.", 1, true) ~= nil and WN.OnLink("bagsmith:settings:bankcols:") == true and P.page == "bankcols", "a page named under its parent, Settings > Columns > Bank Columns, opens it")
	t = WN.Linkify("see Settings > Sorting & Filters > Filters.")
	check(t:find("|Hbagsmith:settings:sorting:Filters|h", 1, true) ~= nil and WN.OnLink("bagsmith:settings:sorting:Filters") == true and P.page == "sorting" and row(P, "check", "mergeStacks") ~= nil, "Settings > Sorting & Filters > Filters opens the page at its card")
	-- every direction in What's New that names one of these pages opens it
	local count, failed = {}, {}
	for _, e in ipairs(WN.ENTRIES) do
		for _, it in ipairs(e.items) do
			for key, heading in WN.Linkify(it):gmatch("|Hbagsmith:settings:([%w]+):([^|]*)|h") do
				if MINE[key] then
					count[key] = (count[key] or 0) + 1
					go(P, M, "general")
					local ok = WN.OnLink("bagsmith:settings:" .. key .. ":" .. heading)
					local title = shown(P, "pagetitle")[1]
					if not (ok == true and P.page == key and title and title.page == key and #shown(P, "head") == 0) then failed[#failed + 1] = key .. ":" .. heading end
				end
			end
		end
	end
	check((count.bagcols or 0) >= 4 and (count.sheets or 0) >= 1 and (count.custom or 0) >= 4 and (count.dynamic or 0) >= 2 and #failed == 0,
		"every note in What's New that says Settings > Bag Columns, Sheets, Custom Sections or Dynamic Sections still opens that page, under its title (" .. table.concat(failed, ", ") .. ")")
	local notes = {}
	for _, e in ipairs(WN.ENTRIES) do for _, it in ipairs(e.items) do notes[#notes + 1] = it end end
	local all = table.concat(notes, "\n")
	check(all:find("Tick Pawn in Settings > Bag Columns or Bank Columns.", 1, true) ~= nil and all:find("(you choose which in Settings > Bag Columns)", 1, true) ~= nil and all:find("add an AH Price column in Settings > Bag Columns.", 1, true) ~= nil,
		"(the notes that send players to Bag Columns are still in What's New)")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 16. The pages this did not touch are as they were, and nothing here has a long dash
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	go(P, M, "general")
	-- (by design since 2.0.0-beta8: the four pages read here are redone in that beta, so each is now held to the new
	-- layout, as strictly: no heading, its title, and its More cards by name with what a fresh profile's say. In this
	-- beta they were as they had been: General and Advanced headed cards under their title with no More cards, and
	-- the two Helpers led with their own heading and had no title.)
	check(heads(P) == "" and mores(P) == "Tooltips = All three on | Blizzard's Interface = Bank window replaced, bag bar shown | Notices = Login message on, What's New on"
		and #shown(P, "pagetitle") == 1 and #shown(P, "card") == 1 and row(P, "check", "replaceBlizzardBags") ~= nil, "General is redone since beta8: no headed cards under its title, three More cards: " .. mores(P))
	go(P, M, "loothelper")
	check(heads(P) == "" and mores(P) == "Loot Exclusion List = Empty | Protected Items = None yet" and #shown(P, "pagetitle") == 1 and shown(P, "pagetitle")[1].text.text == "Loot Helper" and row(P, "check", "makeRoom") ~= nil,
		"the Loot Helper's page leads with its title since beta8, and has no heading: " .. heads(P) .. " / " .. mores(P))
	go(P, M, "dehelper")
	check(heads(P) == "" and #shown(P, "pagetitle") == 1 and shown(P, "pagetitle")[1].text.text == "Disenchant Helper" and row(P, "check", "deEnabled") ~= nil
		-- (by design since 2.0.0-beta18, Shweep: "I've also thought we could improve that opt-in one to make more sense": its card,
		-- Helper Opt-In, shows only while it has something to say; this character has no Enchanting and never declined)
		and mores(P) == "What It Suggests = Disenchanting must beat selling by 10% | DE Exclusion List = Empty | Learned Results = None yet", "and the Disenchant Helper's: " .. mores(P))
	go(P, M, "advanced")
	check(heads(P) == "" and #shown(P, "pagetitle") == 1 and #shown(P, "card") == 1 and row(P, "check", "debug") ~= nil
		and mores(P) == "Troubleshooting Commands = /bs check, /bs errors, /bs dump | Reset = Puts this profile back the way BagSmith came", "Advanced is redone since beta8: " .. mores(P))
	local f = assert(io.open("tests/releases/2.0/core_2_0_0_beta7_columns_tests.lua", "r"))
	local src = f:read("*a"); f:close()
	check(not src:find("\226\128\148", 1, true) and not src:find("\226\128\147", 1, true), "no em dash or en dash in this set")
	check((n.errors or 0) == 0, "no errors")
	noPawn()
end
