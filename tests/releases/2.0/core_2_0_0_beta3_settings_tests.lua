-- ======== 2.0.0-beta3: the Settings window (Shweep, 29 Nov, after 2.0.0-beta2 in the game) ========
-- Four changes to Settings, each asked for or approved by him that day.
--   The Classic skin's picture card, toned down ("I think classic skeleton needs to be toned down to fit better
--   alongside the skeletons"): the tones every other drawing uses, no gold and no dark fill of its own. What says
--   Classic is its shape: the portrait ring over the corner, the title strip, the tabs hanging below.
--   Style's More card "Tabs" is named "Sheet Tabs". A search or a link that names the old heading still lands on it.
--   General leads the page list ("General under System.. I feel like that belongs at the top above Look as a
--   dedicated spot"), above the Look heading, with no heading of its own, and Settings opens on it ("yes open on
--   General"). System starts at Keybindings. The list has as many rows as before, at the same spacing.
--   The Sheets pages explain icons on tabs. While the tabs show icons, the Bag Sheets and Bank Sheets lists show each
--   tab's icon before its name, and a click on it opens the chooser for that tab. With names on the tabs those pages
--   are exactly as they were.
-- Nothing saved changes. Whether the tabs show icons is asked of Core/TabIcons.lua (its On) when it can answer, and
-- read from the tabStyle setting when it cannot: section 5 runs both, by putting an On there and taking it away.

local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
-- two sheets of the player's own in the bags and two in the bank; the two named Cloth are two sheets, each with its icon
local function sheets()
	return { sheets = { { n = "Cloth", f = { text = "cloth" }, i = 132889 }, { n = "Plain", f = { text = "" } } },
		bankSheets = { { n = "Cloth", f = { text = "" }, i = 135000 }, { n = "Vault", f = { text = "" } } } }
end
local function boot(skin, profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 25, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13, type = "Trade Goods", sub = "Cloth" })
	M.put(0, 2, { id = 50, name = "Minor Potion", q = 1, count = 2, class = 0, subclass = 1, price = 20, type = "Consumable", sub = "Potion" })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.1" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	if n.Locale then n.Locale.Choices = function() return {} end end   -- (by design since 2.8.0-beta1: with a language file there, General starts with the Language card; that card is checked in 2.8's own set, and this page here as it is without it)
	n.version = "2.0.0-beta3"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel
end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
local function card(P, key, value) local r = row(P, "pick", key); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = w.text.text end; return t end
local function heads(P) local t = {}; for _, w in ipairs(shown(P, "head")) do t[#t + 1] = w.text.text end; return table.concat(t, "|") end
local function titles(P) local t = {}; for _, w in ipairs(shown(P, "ptitle")) do t[#t + 1] = w.text.text end; return table.concat(t, "|") end
-- (2.0.0-beta8) a page's folded More cards by name, top to bottom
local function moreNames(P) local t = {}; for _, w in ipairs(shown(P, "more")) do t[#t + 1] = w.title end; return table.concat(t, "|") end
local GENERAL_TEXT = "How BagSmith opens, what it adds to tooltips, and what it tells you."
local function top(w) return -(w.points[1][5] or w.points[1][3]) end   -- how far down its parent a widget starts
-- the list's rows as they stand on screen, top to bottom
local function navRows(P)
	local t = {}
	for _, b in ipairs(P.navRows) do if b:IsShown() then t[#t + 1] = b end end
	table.sort(t, function(a, b) return top(a) < top(b) end)
	return t
end
local function navNames(P) local t = {}; for _, b in ipairs(navRows(P)) do t[#t + 1] = b.group and ("[" .. b.group .. "]") or b.text.text end; return table.concat(t, "|") end
-- a page's ordered list (Bag Sheets and the like): its rows on screen
local function listRows(P)
	local l = shown(P, "list")[1]
	local t = {}
	for _, r in ipairs(l and l.rows or {}) do if r:IsShown() then t[#t + 1] = r end end
	return t, l
end
local function listRow(P, id) for _, r in ipairs((listRows(P))) do if r.id == id then return r end end end
local function iconOf(r) return r.iconBtn and r.iconBtn:IsShown() and r.iconBtn.tex.texture or nil end
-- each row as id:label:tick:where its label starts:its icon ("-" for none; a tick is x when ticked, o when not)
local function listSig(P)
	local t = {}
	for _, r in ipairs((listRows(P))) do
		t[#t + 1] = ("%s:%s:%s:%s:%s"):format(tostring(r.id), tostring(r.text.text), r.box:IsShown() and (r.box:GetChecked() and "x" or "o") or "-", tostring(r.text.points[1][2]), tostring(iconOf(r) or "-"))
	end
	return table.concat(t, " ")
end

-- (by design since 2.0.0-beta10: sheets are called tabs, so the page Sheets is listed as Tabs)
local LIST = "General|[Look]|Style|Item Icons|Windows|[Organize]|Sections|Columns|Tabs|Sorting & Filters|[Helpers]|Automations|Loot Helper|Disenchant Helper|[System]|Keybindings|Addon Sources|Profile|Plugins|Advanced"

------------------------------------------------------------------------
-- 1. The page list: General first, with no heading; System from Keybindings; Settings opens on General
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:Show(); M.runTimers()
	check(P.page == "general", skin .. ": opened for the first time, Settings is on General: " .. tostring(P.page))
	local title = shown(P, "pagetitle")[1]
	-- (by design since 2.0.0-beta8: General is redone and has no headings. It is known by its title, the line saying
	-- what the page is for, its plain card with the bag key's switch, and its three More cards under the names its
	-- cards had. It was known by its four headings: "Opening BagSmith|Tooltips|Blizzard's Interface|Notices".)
	check(title and title.page == "general" and title.text.text == "General" and heads(P) == "" and texts(P)[1] == GENERAL_TEXT and #texts(P) == 1
		and row(P, "check", "replaceBlizzardBags") ~= nil and #shown(P, "card") == 1 and moreNames(P) == "Tooltips|Blizzard's Interface|Notices", skin .. ": and General's page is the one drawn: " .. tostring(texts(P)[1]) .. " / " .. moreNames(P))
	check(navNames(P) == LIST, skin .. ": the list, General first and then the four groups: " .. navNames(P))
	-- the rows were made in the order they stand in
	local made = {}
	for _, b in ipairs(P.navRows) do if b:IsShown() then made[#made + 1] = b.group and ("[" .. b.group .. "]") or b.text.text end end
	check(table.concat(made, "|") == LIST, skin .. ": and its rows are kept in that order")
	local by = {}
	for _, b in ipairs(P.navButtons) do by[b.page] = b end
	local rows = navRows(P)
	check(rows[1] == by.general and P.navRows[1] == by.general and P.navButtons[1] == by.general and not rows[1].group and top(rows[1]) == 36, skin .. ": General is the first row, 36 down, where the list starts")
	check(rows[2].group == "Look" and top(rows[2]) == 58 and rows[3] == by.look, skin .. ": the Look heading is under it, then Style")
	-- General is a page like the others at the left edge: its icon, not indented, not under a page
	check(by.general.icon and by.general.icon.texture == "Interface\\AddOns\\BagSmith\\Media\\ui-set-general.tga" and by.general.icon.points[1][2] == 8 and not by.general.parent and not by.general.arrow, skin .. ": General keeps its icon, at the left edge")
	check(by.general.bar:IsShown() and not by.look.bar:IsShown() and not by.keys.bar:IsShown(), skin .. ": and is marked as the open page")
	-- four headings, none of them General's, and as many rows as before
	local hs, groups = {}, {}
	for _, b in ipairs(P.navRows) do if b.group then hs[#hs + 1] = b.group; if b.GetScript and b:GetScript("OnClick") then hs[#hs + 1] = "(a button)" end end end
	for _, g in ipairs(P.GROUPS) do groups[#groups + 1] = g[1] .. "=" .. g[2] end
	check(table.concat(hs, "|") == "Look|Organize|Helpers|System", skin .. ": four headings, rows of the list and not buttons: " .. table.concat(hs, "|"))
	check(table.concat(groups, " ") == "Look=look Organize=sections Helpers=automation System=keys", skin .. ": each heading above the first page of its group; System's is Keybindings: " .. table.concat(groups, " "))
	-- (by design since 2.3.0-beta4: two more pages, Corners & Marks and Special Bags, under Item Icons; hidden with no
	-- sub-pages open, so the rows in view are as many as before)
	check(#P.navRows == 31 and #P.navButtons == 27 and #rows == 20, skin .. ": 31 rows in all (27 pages and 4 headings), 20 in view with no sub-pages open: the same number in view as before")
	-- System's five pages, the end of the list
	local sys, at = {}, nil
	for i, b in ipairs(rows) do if b.group == "System" then at = i elseif at then sys[#sys + 1] = b.text.text end end
	check(at == 15 and table.concat(sys, "|") == "Keybindings|Addon Sources|Profile|Plugins|Advanced", skin .. ": System holds Keybindings, Addon Sources, Profile, Plugins and Advanced: " .. table.concat(sys, "|"))
	-- the spacing: 22 apart from 36 down, all in view, with a page's three sub-pages open (the page or one of its own)
	for _, page in ipairs({ "sections", "columns", "sheets", "custom", "bankcols", "globalsheets" }) do
		P:ShowPage(page); M.runTimers()
		local now = navRows(P)
		local even = true
		for i = 2, #now do if top(now[i]) - top(now[i - 1]) ~= 22 then even = false end end
		check(#now == 23 and even and top(now[1]) == 36 and now[1] == by.general and top(now[23]) == 36 + 22 * 22 and P:NavRoom() >= 22 * 22 + 22 and not P.nav.moreUp:IsShown() and not P.nav.moreDown:IsShown(),
			skin .. ": " .. page .. " open: 23 rows, 22 apart from 36 down, General at the top, all in view (" .. P:NavRoom() .. " of room)")
	end
	-- it stays on the page it was left on
	P:ShowPage("window"); M.runTimers()
	P:Hide(); P:Show(); M.runTimers()
	check(P.page == "window" and by.window.bar:IsShown() and not by.general.bar:IsShown(), skin .. ": closed and opened again, Settings is on the page it was left on")
	P:Toggle(); P:Toggle(); M.runTimers()
	check(P.page == "window" and P.frame:IsShown(), skin .. ": and again by its button")
	click(M, by.general)
	check(P.page == "general" and by.general.bar:IsShown() and shown(P, "pagetitle")[1].text.text == "General", skin .. ": a click on General opens it")
	-- search lists its pages in the list's order where they match equally well: General's now come first
	P:SetQuery("show"); M.runTimers()
	check(titles(P):find("^Results:|General|Style|") ~= nil, skin .. ": search results follow the list's order, General first: " .. titles(P))
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- links that open Settings on a page, before it was ever opened and after
	local n, M, P = boot("modern")
	local ok = P:Open("sheets"); M.runTimers()
	check(ok == true and P.page == "sheets" and P.frame:IsShown(), "a link that opens a page before Settings was ever opened lands on that page, not on General")
	ok = P:Open("general"); M.runTimers()
	-- (by design since 2.0.0-beta8: General has no headings; it is known by its title, its opening line and its More
	-- cards. It was known by its first heading, Opening BagSmith.)
	check(ok == true and P.page == "general" and heads(P) == "" and shown(P, "pagetitle")[1].text.text == "General" and texts(P)[1] == GENERAL_TEXT and row(P, "check", "replaceBlizzardBags") ~= nil
		and moreNames(P):find("^Tooltips|") ~= nil, "a link to General still opens General")
	local okHead, y = P:Open("general", "Notices")
	check(okHead and y and y > 0, "and one to a heading on it scrolls there")
	check(P:Open("nosuchpage") == false and P.page == "general", "(a page Settings does not have opens nothing, as before)")
	local t = n.WhatsNew.Linkify("See Settings > General for it")
	check(t:find("|Hbagsmith:settings:general:|hSettings > General|h|r for it", 1, true) ~= nil, "What's New still links Settings > General to it")
	local labels = {}
	for _, p in ipairs(P:PageLabels()) do labels[#labels + 1] = p[1] end
	-- (by design since 2.0.0-beta10: sheets are called tabs, and the four pages named for sheets until then are listed
	-- once more after the 26, under the names they had, so an older note that says "Settings > Sheets > Bag Sheets"
	-- still opens them: 30 in all; it was 26)
	-- (by design since 2.3.0-beta4: 28 pages with Item Icons' two, Corners & Marks and Special Bags: 32 in all)
	check(labels[1] == "general" and labels[2] == "look" and #labels == 32 and labels[28] == "about", "the pages What's New can link to: the 28, General first, and four more entries after them (32)")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Style: the More card is named Sheet Tabs
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:Show(); M.runTimers()
	-- (by design since 2.0.0-beta18, Shweep: "moving the new settings for Tabs ... to the primary setting page for Tabs and put
	-- it at top of that page as the primary settings") Style has no Tabs card. Its rows lead the Tabs page, on that page's
	-- plain card, named Tabs as Style's was; a link that names Style > Tabs or Style > Sheet Tabs (the names it had) lands
	-- there. Through this section the rows are read on the Tabs page; what is tried is as it was.
	P:ShowPage("look"); M.runTimers()
	local order = {}
	for _, w in ipairs(shown(P, "more")) do order[#order + 1] = w.title end
	check(table.concat(order, "|") == "Scale, Text Size & Font" and not more(P, "Tabs") and not more(P, "Sheet Tabs"), skin .. ": Style's More cards: none is named Tabs or Sheet Tabs any more: " .. table.concat(order, "|"))
	P:ShowPage("sheets"); M.runTimers()
	local r = row(P, "pick", "tabStyle")
	local cards = {}
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() then cards[#cards + 1] = c.label.text .. (c.active and "*" or "") end end
	-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences, so the row shows this help with
	-- a line break where the space between its two sentences was)
	-- (by design since 2.0.0-beta26: Tab Type's fourth card, Icons and Names, and its line said for four choices)
	check(r and r.text.text == "Tab Type" and table.concat(cards, "|") == "Names*|Icons and Names|Icons|No Tabs" and r.help.text == "Right-click any tab to choose its icon.\nWith Icons alone, its name shows in a tooltip on mouseover.",
		skin .. ": the Tabs page holds what Style's card held: Tab Type, its picture cards and its help")   -- (by design since 2.0.0-beta4, Shweep: "rename Tabs Show to Tab Type (no S)")
	click(M, card(P, "tabStyle", "icons"))
	check(n.db.tabStyle == "icons" and card(P, "tabStyle", "icons").active, skin .. ": a choice there is saved")
	click(M, card(P, "tabStyle", "text"))
	-- a link that names the old heading lands on it, and so does one that names the new
	P:ShowPage("general"); M.runTimers()
	local ok, y = P:Open("look", "Tabs"); M.runTimers()
	check(ok and y and y > 0 and P.page == "sheets" and row(P, "pick", "tabStyle") ~= nil, skin .. ": a link to Style > Tabs opens the Tabs page at its card")
	P.moreOpen = {}; P:ShowPage("general"); M.runTimers()
	local ok2, y2 = P:Open("look", "Sheet Tabs"); M.runTimers()
	check(ok2 and y2 == y and P.page == "sheets" and row(P, "pick", "tabStyle") ~= nil, skin .. ": and so does a link to Style > Sheet Tabs")
	-- as What's New writes them (its 2.0 note said Settings > Style > Tabs until 2.0.0-beta18; it says Settings > Tabs now)
	local WN = n.WhatsNew
	local old = WN.Linkify("in Settings > Style > Tabs, choose Icons")
	local new = WN.Linkify("Want icons? Settings > Style > Sheet Tabs.")
	local now = WN.Linkify("set Tab Type to Icons in Settings > Tabs.")
	check(old:find("|Hbagsmith:settings:look:Tabs|hSettings > Style > Tabs|h|r, choose Icons", 1, true) ~= nil and new:find("|Hbagsmith:settings:look:Sheet Tabs|hSettings > Style > Sheet Tabs|h|r.", 1, true) ~= nil
		and now:find("|Hbagsmith:settings:sheets:|hSettings > Tabs|h|r.", 1, true) ~= nil, skin .. ": What's New links every way of writing it: " .. now)
	P.moreOpen = {}; P:ShowPage("general"); M.runTimers()
	check(WN.OnLink("bagsmith:settings:look:Tabs") == true and P.page == "sheets" and row(P, "pick", "tabStyle") ~= nil, skin .. ": the link that says Style > Tabs, clicked, opens the Tabs page")
	P.moreOpen = {}; P:ShowPage("general"); M.runTimers()
	check(WN.OnLink("bagsmith:settings:look:Sheet Tabs") == true and P.page == "sheets", skin .. ": and the one that says Sheet Tabs")
	P.moreOpen = {}; P:ShowPage("general"); M.runTimers()
	check(WN.OnLink("bagsmith:settings:sheets:") == true and P.page == "sheets" and row(P, "pick", "tabStyle") ~= nil, skin .. ": and the one that says Settings > Tabs")
	-- search: by the old word, by the new name, by the setting's own
	P:ShowPage("general"); M.runTimers()
	for _, q in ipairs({ "tabs", "sheet tabs", "tab type", "Sheet Tabs" }) do   -- (by design since 2.0.0-beta4: "tab type", the row's new name; it was "tabs show")
		P:SetQuery(q); M.runTimers()
		check(row(P, "pick", "tabStyle") ~= nil and ("|" .. heads(P) .. "|"):find("|Tabs|", 1, true) ~= nil and #shown(P, "more") == 0, skin .. ": a search for \"" .. q .. "\" finds Tab Type, under Tabs: " .. heads(P))   -- (by design since 2.0.0-beta10: sheets are called tabs, so the card Sheet Tabs is named Tabs)
	end
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. The Classic skin's picture card, toned down
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:Show(); M.runTimers()
	P:ShowPage("look"); M.runTimers()
	local Skins = n.Skins
	local spec = P.PICTURES.skin.classic()
	-- every piece, as x,y,w,h,tone,round,level
	local sig = {}
	for _, r in ipairs(spec) do sig[#sig + 1] = ("%s,%s,%s,%s,%s,%s,%s"):format(tostring(r[1]), tostring(r[2]), tostring(r[3]), tostring(r[4]), tostring(r[5]), r[6] and "r" or "-", tostring(r[7] or 0)) end
	local want = table.concat({
		"8,5,110,44,panel,-,0",                                                                   -- the window
		"8,5,110,2,edge,-,1 8,47,110,2,edge,-,1 8,5,2,44,edge,-,1 116,5,2,44,edge,-,1",           -- its frame, two thick
		"10,7,106,9,faint,-,1",                                                                   -- the title strip
		"14,48,22,1,edge,-,1 14,54,22,1,edge,-,1 14,48,1,7,edge,-,1 35,48,1,7,edge,-,1",          -- the open tab, an outline
		"38,49,22,5,dim,-,1 62,49,22,5,dim,-,1",                                                  -- the other two tabs
		"30,10,46,3,bar,-,2 107,9,6,5,dim,-,2",                                                   -- the title's bar, the close box
		"16,22,5,5,block,-,2 25,23,37.6,3,bar,-,2 80,23,12,3,dim,-,2 96,23,14,3,dim,-,2",         -- three rows
		"16,29,5,5,block,-,2 25,30,37.6,3,bar,-,2 80,30,12,3,dim,-,2 96,30,14,3,dim,-,2",
		"16,36,5,5,block,-,2 25,37,37.6,3,bar,-,2 80,37,12,3,dim,-,2 96,37,14,3,dim,-,2",
		"1,0,22,22,circle,r,4 4,3,16,16,hole,r,5 8,7,8,8,bar,r,6",                                -- the portrait: ring, middle, dot
	}, " ")
	check(table.concat(sig, " ") == want, skin .. ": the Classic drawing, piece by piece: " .. table.concat(sig, " "))
	-- no gold: every tone is one every drawing may use, and its color comes from the look's text, line or background
	local tr, tg, tb = Skins:Color("text")
	local lr, lg, lb = Skins:Color("line")
	local bg = Skins:Current().bg
	local function neutral(tone)
		local r, g, b, a = P.ToneColor(tone)
		if r == tr and g == tg and b == tb and (a == 0.38 or a == 0.24 or a == 0.16 or a == 0.09) then return true end
		if r == lr and g == lg and b == lb and (a == 0.9 or a == 1) then return true end
		if r == 1 and g == 1 and b == 1 and a == 0.045 then return true end
		if r == bg[1] and g == bg[2] and b == bg[3] and a == 1 then return true end
		return false
	end
	local ALLOWED = { panel = true, edge = true, faint = true, dim = true, bar = true, block = true, circle = true, hole = true }
	local tones, quiet, known = {}, true, true
	for _, r in ipairs(spec) do
		if not tones[r[5]] then tones[r[5]] = true; tones[#tones + 1] = r[5] end
		if not neutral(r[5]) then quiet = false end
		if not ALLOWED[r[5]] then known = false end
	end
	table.sort(tones)
	check(quiet and known and table.concat(tones, ",") == "bar,block,circle,dim,edge,faint,hole,panel", skin .. ": no gold tone is left in it; its tones: " .. table.concat(tones, ","))
	local function same(tone, r, g, b, a) local x, y, z, w = P.ToneColor(tone); return x == r and y == g and z == b and w == a end
	check(same("circle", lr, lg, lb, 1), skin .. ": the ring is the look's line color, solid (the frame under it must not show through)")
	check(same("hole", bg[1], bg[2], bg[3], 1) and bg[4] ~= 1, skin .. ": its middle is the look's background, solid")
	check(same("faint", tr, tg, tb, 0.09), skin .. ": the title strip is the text color at 0.09")
	check(same("bar", tr, tg, tb, 0.38) and same("dim", tr, tg, tb, 0.16) and same("block", tr, tg, tb, 0.24) and same("edge", lr, lg, lb, 0.9) and same("panel", 1, 1, 1, 0.045), skin .. ": the tones every drawing uses are as they were")
	local ar, ag, ab = Skins:Accent()
	check(same("accent", ar, ag, ab, 0.9) and same("accentfill", ar, ag, ab, 0.14), skin .. ": the accent's two as well")
	-- the gold tones are gone: each is now just a name Settings does not know (a plain block)
	local gone = true
	for _, tone in ipairs({ "gold", "goldtab", "goldstrip", "goldlight", "goldfill", "golddark", "portrait", "inset", "goldblock", "goldtext", "golddim" }) do if not same(tone, tr, tg, tb, 0.24) then gone = false end end
	-- (by design since 2.0.0-beta5: the Marks card on the redone Item Icons page says in its line which marks are on,
	-- one of them "gold frame on quest items". Those are the only quoted words in the file that begin with gold and
	-- are no tone, so they are set aside before the source is searched; any other is still caught.)
	local src = slurp("BagSmith/Frames/SettingsPanel.lua"):gsub('"gold frame on quest items"', "")
	-- (by design since 2.0.0-beta7: the note over Settings' search now says what a search for "frame" or "gold" used to
	-- find, Show Section Values' coin. Those are the only quoted words in the file that begin with gold and are no
	-- tone, so that one phrase of the note is set aside before the source is searched; any other is still caught.)
	src = src:gsub('a search for "frame" or "gold" used to find', "")
	-- (by design since 2.3.0-beta4: Quest Item Frame, renamed, is still found by its old name, "gold frame for quest
	-- items", among its search words; set aside the same way)
	src = src:gsub('"gold frame for quest items"', "")
	check(gone and not src:find('"gold', 1, true) and not src:find('"portrait"', 1, true) and not src:find('"inset"', 1, true), skin .. ": the eleven gold tones are removed")
	-- three round pieces, each as wide as tall: the ring, its middle, the dot, one over the other
	local rounds, square, inside, rising, last = {}, true, true, true, 0
	for i, r in ipairs(spec) do
		if r[6] then rounds[#rounds + 1] = r[5] .. "@" .. tostring(r[7]); if r[3] ~= r[4] then square = false end end
		if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120 or r[2] + r[4] > 56 then inside = false end
		if (r[7] or 0) < last then rising = false end
		last = r[7] or 0
	end
	check(#spec == 29 and table.concat(rounds, " ") == "circle@4 hole@5 bar@6" and square, skin .. ": 29 pieces; the portrait is three round ones, each as wide as tall: " .. table.concat(rounds, " "))
	check(inside, skin .. ": every piece inside the 120 by 56 field")
	check(rising and spec[1][7] == nil and spec[2][7] == 1 and spec[12][7] == 1 and spec[13][7] == 2 and spec[26][7] == 2 and spec[29][7] == 6, skin .. ": pieces that overlap are drawn in order: the window, its frame and tabs, the bar and rows, the portrait on top")
	-- on its card: each piece in its tone's color, at its level, the round ones round
	local c = card(P, "skin", "classic")
	local colored, layered, round = true, true, 0
	for i = 1, c.drawn do
		local t, r = c.px[i], spec[i]
		local x, y, z, w = P.ToneColor(r[5])
		if not (t:IsShown() and t.tone == r[5] and t.color and t.color[1] == x and t.color[2] == y and t.color[3] == z and t.color[4] == w) then colored = false end
		if (t.sublayer or 0) ~= (r[7] or 0) then layered = false end
		if t.round then round = round + 1; if t.texture ~= "Interface\\CharacterFrame\\TempPortraitAlphaMask" or math.abs(t:GetWidth() - t:GetHeight()) > 0.001 then round = -99 end
		elseif t.texture ~= "Interface\\Buttons\\WHITE8X8" then round = -99 end
	end
	check(c and c.drawn == 29 and colored and layered and round == 3, skin .. ": on its card every piece has its tone's color and its level, and the three round ones are round")
	check(c.px[27].color[4] == 1 and c.px[28].color[4] == 1 and c.px[27].color[1] == lr and c.px[28].color[1] == bg[1], skin .. ": the ring and its middle are solid there")
	for i = 30, #c.px do if c.px[i]:IsShown() then colored = false end end
	check(colored, skin .. ": and no piece of an older drawing is left showing on the card")
	-- the other drawings: as many pieces as they had, in the tones they had
	local COUNTS = { skin = { modern = 23, classic = 29 }, view = { list = 25, icons = 45 }, iconLayout = { full = 25, split = 27, compact = 27 }, sizeMode = { auto = 17, fixed = 20 },
		side = { left = 26, right = 26 }, tabStyle = { text = 39, both = 42, icons = 54, none = 32 },   -- (by design since 2.0.0-beta16: its third drawing, No Tabs; since beta26 its fourth, Icons and Names)
		-- (by design since 2.0.0-beta26: Tab Position's and Tab Placement's drawings show the tabs as they are, names here,
		-- outside or inside: bottom 33, left and right 44, below 33, inside 35; they were 38, 40, 40, 38, 40)
		tabPosition = { bottom = 33, left = 44, right = 44 },   -- (Tab Position's three are new in this beta: core_2_0_0_beta3_tests.lua's neighbors below)
		tabBottom = { below = 33, inside = 35 },   -- (by design since 2.0.0-beta4: two more, for tabs below or inside the window)
		-- (by design since 2.0.0-beta5: eleven more, for the Item Icons page: core_2_0_0_beta5_itemicons_tests.lua)
		border = { all = 25, unc = 17, off = 5 }, borderWeight = { normal = 15, bold = 15 },
		glowEmpty = { glow = 17, frame = 5, off = 5 }, glowFilled = { glow = 18, frame = 6, off = 6 },
		-- (by design since 2.0.0-beta6: two more, Gold Frame for Quest Items' gold frame and none: core_2_0_0_beta6_tests.lua)
		questFrame = { [true] = 9, [false] = 5 }, __dimJunk = (skin == "classic") and { off = 3, sepia = 3, gray = 3, bw = 3 } or { off = 6, sepia = 6, gray = 6, bw = 6 },   -- (by design since 2.3.0-beta1: Dim Junk Look's three drawings, two framed items and a junk one in the look, 18 pieces each) (by design since 2.3.0-beta2: Dim Junk as four cards, Off and the three looks, each two pieces, the item and its junk coin)   -- (by design since 2.3.0-beta3: the Dim Junk cards' item in the bags' frame for a grey item, a piece of art of its own: Modern four edges, Classic one)
		-- (by design since 2.0.0-beta7: seven more, for the redone Sections pages: Open with Sections' three, Global
		-- Inventory's two of them, and Reagent Bag's two)
		grp = { none = 44, type = 35, bag = 35 }, __globalGrp = { none = 44, type = 35 }, reagent = { inline = 28, lane = 29 },
		-- (by design since 2.0.0-beta8: two more, Highlight Pinned Sections' band behind a pinned section and none)
		pinnedHighlight = { [true] = 37, [false] = 36 },
		-- (by design since 2.0.0-beta28: two more, Collapsible Tabs' Off and On, names hanging below, the second with its
		-- handle)
		-- (by design since 2.0.0-beta30, Shweep: "fix the skeleton for the collapsible tabs so the handle looks better and
		-- more like a pointy thing": the On card's handle is one piece drawn from a small file; it was three)
		tabsCollapsible = { [false] = 33, [true] = 34 },
		-- (by design since 2.0.0-beta31, Shweep: "be sure to show the icon clearly with that setting": two more, Hide Tabs in
		-- Travel Mode's Off and On, the window in Travel Mode with its signpost lit, the tabs below it or gone)
		tabsTravelHide = { [false] = 37, [true] = 21 },
		autoHeight = { [false] = 27, [true] = 25 }, autoWidth = { [false] = 26, [true] = 20 },
		-- (by design since 2.3.0-beta4: Unusable Items' two, Red Overlay and Off: an uncommon item, the red over it or not)
		unusableOverlay = { [true] = 6, [false] = 5 },
		-- (by design since 2.5.0-beta28: Wrap Around at the Edges' On and Off, Wrap Around To's Your Bags and Your Tabs)
		ctlWrap = { [true] = 24, [false] = 19 }, ctlWrapTo = { bags = 39, tabs = 40 } }   -- (by design since 2.3.0-beta2: Auto Width and Auto Height): their four drawings, Off and On each, for Quick Setup's Auto Size step
	local OTHERS = { panel = true, edge = true, dim = true, bar = true, block = true, accent = true, accentfill = true }
	-- (by design since 2.0.0-beta5: Item Icons' drawings show item icons and a bag slot, not a window, so they have tones
	-- of their own, the five rarity colors and the glow's two, and a slot's pieces say how far up they are drawn where
	-- they overlap, as the Classic drawing's do. None is round, and none uses the Classic drawing's own tones.)
	-- (by design since 2.0.0-beta6: the quest frame's two drawings are Item Icons' too, with a tone of their own, its gold)
	local ICONS = { border = true, borderWeight = true, glowEmpty = true, glowFilled = true, questFrame = true, __dimJunk = true, unusableOverlay = true }   -- (by design since 2.3.0-beta4: Unusable Items' drawings are Item Icons' too, with a tone of their own, its red, drawn over the item)   -- (by design since 2.3.0-beta1: Dim Junk Look's drawings are Item Icons' too, items in their rarity colors)   -- (by design since 2.3.0-beta2: Dim Junk as four cards)
	-- (by design since 2.3.0-beta2: Dim Junk's two pieces are pictures of their own, the item's icon and the junk coin, named
	-- by their tones, the coin drawn over the item; they were Dim Junk Look's junk tones, junk_sepia and the rest)
	local ICON_TONES = { q0 = true, q1 = true, q2 = true, q3 = true, q4 = true, glow1 = true, glow2 = true, quest = true, item = true, coin = true, frame = true, unusable = true }   -- (by design since 2.3.0-beta1: Dim Junk Look's junk item has tones of its own, its fill, frame and shape in each look)   -- (by design since 2.3.0-beta2: Dim Junk as four cards)   -- (by design since 2.3.0-beta3: the Dim Junk cards' item in the bags' frame for a grey item, a piece of art of its own: Modern four edges, Classic one)
	local total, counts, plainTones = 0, true, true
	for key, values in pairs(P.PICTURES) do
		for value, fn in pairs(values) do
			total = total + 1
			-- (by design since 2.0.0-beta26: a drawing is given the settings, and the Tabs rows' follow them; these are
			-- counted for names, tabs hanging below)
			local s = fn({ tabBottom = "below" })
			if not (COUNTS[key] and COUNTS[key][value] == #s) then counts = false end
			if ICONS[key] then
				for _, r in ipairs(s) do if not (OTHERS[r[5]] or ICON_TONES[r[5]]) or r[6] or (r[7] and not key:find("^glow") and key ~= "__dimJunk" and not (key == "unusableOverlay" and r[5] == "unusable")) or (r[5] == "quest" and key ~= "questFrame") or ((r[5] == "unusable") ~= (key == "unusableOverlay" and r[7] == 1)) or ((r[5] == "item" or r[5] == "coin" or (r[5] == "frame" and r.art ~= nil)) ~= (key == "__dimJunk" and r.art ~= nil)) then plainTones = false end end   -- (by design since 2.3.0-beta2: Dim Junk as four cards)   -- (by design since 2.3.0-beta3: the Dim Junk cards' item in the bags' frame for a grey item, a piece of art of its own: Modern four edges, Classic one)
			elseif not (key == "skin" and value == "classic") then for _, r in ipairs(s) do if not OTHERS[r[5]] or r[6] or r[7] then plainTones = false end end end
		end
	end
	-- (by design since 2.0.0-beta5: twenty-nine with Item Icons' eleven; it was eighteen)
	-- (by design since 2.0.0-beta6: thirty-one with the quest frame's two)
	-- (by design since 2.0.0-beta7: thirty-eight with the Sections pages' seven; it was thirty-one)
	-- (by design since 2.0.0-beta8: forty with Highlight Pinned Sections' two; it was thirty-eight)
	-- (by design since 2.0.0-beta16: forty-one with Tab Type's third, No Tabs; it was forty)
	-- (by design since 2.0.0-beta26: forty-two with Tab Type's fourth, Icons and Names; it was forty-one)
	-- (by design since 2.0.0-beta28: forty-four with Collapsible Tabs' two)
	-- (by design since 2.0.0-beta31: forty-six with Hide Tabs in Travel Mode's two)
	-- (by design since 2.3.0-beta4: fifty-six with Unusable Items' two)
	-- (by design since 2.5.0-beta28: sixty with Wrap Around's four)
	check(total == 60 and counts, skin .. ": sixty drawings: Tab Position's three were new, beta4 added two, beta5 eleven, beta6 two, beta7 seven, beta8 two, 2.3.0-beta1 three, 2.3.0-beta2 four in their place and four more, 2.3.0-beta4 two, and each of the other twelve beside the Classic one has as many pieces as it had")   -- (by design since 2.3.0-beta1: forty-nine with Dim Junk Look's three; it was forty-six)   -- (by design since 2.3.0-beta2: Dim Junk as four cards, Dim Junk's four in place of Dim Junk Look's three)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: fifty-four with their four)
	check(plainTones, skin .. ": the others use none of the Classic drawing's own tones, round pieces or levels")
	-- the look changed with Settings open: the drawing takes the new look's line and background
	local other = skin == "modern" and "classic" or "modern"
	n:Set("skin", other); M.runTimers(); M.runTimers()
	local c2 = card(P, "skin", "classic")
	local l2r = Skins:Color("line")
	local bg2 = Skins:Current().bg
	check(l2r ~= lr and c2.px[27].color[1] == l2r and c2.px[27].color[4] == 1 and c2.px[28].color[1] == bg2[1] and c2.px[28].color[4] == 1 and c2.active == (other == "classic"), skin .. ": switched to " .. other .. ", the ring and its middle take that look's colors")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. The Sheets pages: what they say about icons, and the icons in the lists
------------------------------------------------------------------------
-- (by design since 2.0.0-beta10: sheets are called tabs, so the four pages' opening lines speak of tabs: "Tick a tab
-- to show it", "Save tabs of your own", "tabs of your own belong to your profile", "in Bag Tabs and Bank Tabs"; they
-- said "Tick a sheet to show its tab", "Save your own sheets", "your own sheets belong to your profile" and "in Bag
-- Sheets and Bank Sheets")
local BAG_TEXT = "Your bags window's tabs. Check a tab to show it. All is always shown, but you can move it. Save tabs of your own from the Filter panel."   -- (by design since 2.3.0-beta1: the plain-words pass, audit #14)
local BANK_TEXT = "Your bank window's tabs. Check a tab to show it. All is always shown, but you can move it. Save tabs of your own from the Filter panel."   -- (by design since 2.3.0-beta1: the plain-words pass, audit #14)
local GLOBAL_TEXT = "These apply to Global Inventory, the globe button, on every character. They aren't part of any profile, so switching profile or character doesn't change them."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #6)
	.. " // Check a tab to show it in Global Inventory. All is always shown, but you can move it. Only the built-in tabs show there, since tabs you make belong to your profile. Bank shows what's in your characters' banks."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #5 and audit #12)
-- (by design since 2.0.0-beta18: the Tabs page holds the three tab rows now, and its opening line says so first)
local SHEETS_TEXT = "How your tabs look and where they sit.\nChoose and order each window's tabs in Bag Tabs and Bank Tabs."   -- (its two sentences on two lines: the beta11 rule)
local BAG_NAMES = "All:All:-:4:- Gear:Gear:x:24:- Consumables:Consumables:x:24:- TradeGoods:Trade Goods:x:24:- Quest:Quest:x:24:- Junk:Junk:x:24:- GearSets:Gear Sets:x:24:- Bank:Bank:x:24:- Cloth:Cloth:x:24:- Plain:Plain:x:24:-"
local BANK_NAMES = "All:All:-:4:- Gear:Gear:x:24:- Consumables:Consumables:x:24:- TradeGoods:Trade Goods:x:24:- Quest:Quest:x:24:- Junk:Junk:x:24:- Cloth:Cloth:x:24:- Vault:Vault:x:24:-"
local GLOBAL_NAMES = "All:All:-:4:- Gear:Gear:x:24:- Consumables:Consumables:x:24:- TradeGoods:Trade Goods:x:24:- Quest:Quest:x:24:- Junk:Junk:x:24:- GearSets:Gear Sets:x:24:- Bank:Bank:x:24:-"
-- with icons: BagSmith's own tabs' icons (Shweep's, 29 Nov), the icon chosen for a sheet, the question mark for a sheet with none
local BAG_ICONS = "All:All:-:48:133652 Gear:Gear:x:48:132686 Consumables:Consumables:x:48:3615514 TradeGoods:Trade Goods:x:48:4624660 Quest:Quest:x:48:134331 Junk:Junk:x:48:133788 GearSets:Gear Sets:x:48:1398087 Bank:Bank:x:48:901746 Cloth:Cloth:x:48:132889 Plain:Plain:x:48:134400"
local BANK_ICONS = "All:All:-:48:133652 Gear:Gear:x:48:132686 Consumables:Consumables:x:48:3615514 TradeGoods:Trade Goods:x:48:4624660 Quest:Quest:x:48:134331 Junk:Junk:x:48:133788 Cloth:Cloth:x:48:135000 Vault:Vault:x:48:134400"
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, sheets())
	local T, K = n.TabIcons, n.IconPicker
	local V, B = n.Window.main, n.Window.bank
	P:Show(); M.runTimers()

	-- names on the tabs: one new line on Sheets, and the three lists exactly as they were
	check(n.db.tabStyle == "text" and P.IconTabsOn() == false, skin .. ": (a fresh profile: names on the tabs)")
	P:ShowPage("sheets"); M.runTimers()
	local tx = shown(P, "text")
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the line says "Settings > Style > Tabs", and the page
	-- that says it is named Tabs)
-- (by design since 2.0.0-beta18: Tab Type is on this page, at its top, so the line "Want icons instead of names?
-- Settings > Style > Tabs." is gone)
	check(table.concat(texts(P), " // ") == SHEETS_TEXT and row(P, "pick", "tabStyle") ~= nil, skin .. ": names: Tabs has Tab Type itself, so no line sends you elsewhere for icons: " .. table.concat(texts(P), " // "))
	-- (by design since 2.0.0-beta7: Sheets is redone. Its name is the page's title and it has no heading; the line
	-- about Bag Sheets and Bank Sheets opens the page, above the card; Sheets Remember Their View is the card's first
	-- row and the line about icons its second. It was: the heading Sheets, the switch, then the two lines.)
	local pt = shown(P, "pagetitle")
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the page's title is Tabs)
	-- (by design since 2.0.0-beta18: the three tab rows come first on the card, then Tabs Remember Their View; with names
	-- on the tabs there is no second line)
	-- (by design since 2.0.0-beta32, his Option A: Tab Placement is in the folded Placement and Collapsing, which stands
	-- where it stood, above Tabs Remember Their Setup)
	check(heads(P) == "" and #pt == 1 and pt[1].text.text == "Tabs" and top(pt[1]) < top(tx[1]) and row(P, "check", "sheetViews") and top(tx[1]) < top(row(P, "pick", "tabStyle")) and shown(P, "fold")[1] and top(shown(P, "fold")[1]) < top(row(P, "check", "sheetViews"))
		and #tx == 1 and #shown(P, "card") == 1 and #shown(P, "list") == 0, skin .. ": names: after what the page already had")
	P:ShowPage("bagsheets"); M.runTimers()
	check(table.concat(texts(P), " // ") == BAG_TEXT and listSig(P) == BAG_NAMES, skin .. ": names: Bag Tabs is as it was, no icon and no added sentence: " .. listSig(P))   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Bag Tabs)
	local anyBtn = false
	for _, r in ipairs((listRows(P))) do if r.iconBtn then anyBtn = true end end
	check(not anyBtn, skin .. ": names: a list that has never shown an icon has made none")
	P:ShowPage("banksheets"); M.runTimers()
	check(table.concat(texts(P), " // ") == BANK_TEXT and listSig(P) == BANK_NAMES, skin .. ": names: Bank Tabs is as it was: " .. listSig(P))   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Bank Tabs)
	P:ShowPage("globalsheets"); M.runTimers()
	check(table.concat(texts(P), " // ") == GLOBAL_TEXT and listSig(P) == GLOBAL_NAMES, skin .. ": names: Global Inv Tabs is as it was: " .. listSig(P))   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Global Inv Tabs)

	-- icons on the tabs
	n:Set("tabStyle", "icons"); M.runTimers()
	check(P.IconTabsOn() == true, skin .. ": (icons on the tabs)")
	P:ShowPage("sheets"); M.runTimers()
	tx = shown(P, "text")
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the line says "in Bag Tabs or Bank Tabs", and the page
	-- that says it is named Tabs)
	-- (by design since 2.0.0-beta19, Shweep: "shouldn't that part at bottom of tabs be a callout?": the line is the callout
	-- Changing a Tab's Icon, at the foot of the page, its words "Click a tab's icon in Bag Tabs or Bank Tabs, or
	-- right-click the tab itself."; it was the card's last line, "Your tabs show icons. To change one, ...")
	local tabCallout = false
	for _, w in ipairs(P.pools.note or {}) do if w:IsShown() and w.title == "Changing a Tab's Icon" then tabCallout = true end end
	check(tabCallout and table.concat(texts(P), " // ") == SHEETS_TEXT .. " // Click a tab's icon in Bag Tabs or Bank Tabs, or right-click the tab itself.", skin .. ": icons: Tabs says how to change one: " .. table.concat(texts(P), " // "))
	-- (by design since 2.0.0-beta7: as above: no heading, the page's title, the opening line, then the switch and the line about icons on the card)
	pt = shown(P, "pagetitle")
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the page's title is Tabs)
	check(heads(P) == "" and #pt == 1 and pt[1].text.text == "Tabs" and top(pt[1]) < top(tx[1]) and row(P, "check", "sheetViews") and top(tx[1]) < top(row(P, "check", "sheetViews")) and top(row(P, "check", "sheetViews")) < top(tx[2])
		and #tx == 2 and #shown(P, "card") == 1, skin .. ": icons: after what the page already had")
	P:ShowPage("bagsheets"); M.runTimers()
	check(table.concat(texts(P), " // ") == BAG_TEXT .. " Click a tab's icon to change it.", skin .. ": icons: Bag Tabs' opening line gains its last sentence: " .. table.concat(texts(P), " // "))   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Bag Tabs)
	check(listSig(P) == BAG_ICONS, skin .. ": icons: each row of Bag Sheets shows its tab's icon, BagSmith's own tabs and the player's sheets alike: " .. listSig(P))
	local rows, list = listRows(P)
	local placed, arrows = true, true
	for i, r in ipairs(rows) do
		local b = r.iconBtn
		if not (b:GetParent() == r and b:GetWidth() == 18 and b:GetHeight() == 18 and b.points[1][1] == "LEFT" and b.points[1][2] == 24 and b.points[1][3] == 0 and b.tip == "Choose this tab's icon" and b.icon == b.tex.texture
			and b.tex.texCoord and b.tex.texCoord[1] == 0.07 and b.tex.texCoord[2] == 0.93 and b:GetScript("OnClick")) then placed = false end
		-- the rest of the row is as it is without icons: its tick at the left, its label after the icon, its arrows at the right
		if not (r.box.points[1][1] == "LEFT" and r.box.points[1][2] == 0 and r.text.points[1][1] == "LEFT" and r.text.points[1][2] == 24 + 18 + 6 and r.text.points[2][1] == "RIGHT" and r.text.points[2][2] == -54
			and r.up:IsShown() == (i > 1) and r.down:IsShown() == (i < #rows) and top(r) == (i - 1) * 26) then arrows = false end
	end
	check(#rows == 10 and placed and P.LIST_ICON == 18, skin .. ": icons: an 18 px icon after the tick's place, in one column, that says Choose this tab's icon")
	check(arrows and list:GetHeight() == 260, skin .. ": icons: the tick, the label and the arrows are where they belong, and the rows are as tall as before")
	-- pointing at one: its tooltip, and its row lights up like under the tick or the arrows
	local gear = listRow(P, "Gear")
	local said
	local realText = GameTooltip.SetText
	GameTooltip.SetText = function(_, text) said = text end
	check(M.enter(gear.iconBtn) and said == "Choose this tab's icon" and GameTooltip.shown and GameTooltip.owner == gear.iconBtn and gear.hover:IsShown(), skin .. ": icons: pointing at an icon says what a click does, and lights its row")
	gear.iconBtn:GetScript("OnLeave")(gear.iconBtn)
	check(not GameTooltip.shown and not gear.hover:IsShown(), skin .. ": icons: and stops when the pointer leaves")
	GameTooltip.SetText = realText
	-- a click opens the chooser for that tab, of that window
	check(not (K.frame and K.frame:IsShown()), skin .. ": (the chooser is closed)")
	click(M, gear.iconBtn)
	check(K.frame and K.frame:IsShown() and K.id == "Gear" and K.view == V and K.frame.sub.text == "Gear" and K.frame.title.text == "Choose an Icon", skin .. ": icons: a click on Gear's icon opens the chooser for Gear, in the bags")
	K.frame:Hide()
	click(M, listRow(P, "Cloth").iconBtn)
	check(K.frame:IsShown() and K.id == "Cloth" and K.view == V and K.selected.icon == 132889, skin .. ": icons: a click on a sheet's icon opens it for that sheet, on the icon it has")
	-- chosen there, it shows in the list at once
	local pick
	for _, cell in ipairs(K.frame.cells) do if cell:IsShown() and cell.entry and cell.entry.icon == 133788 then pick = cell end end
	check(pick ~= nil, skin .. ": (the chooser offers Junk's icon among its suggestions)")
	click(M, pick); click(M, K.frame.use)
	check(not K.frame:IsShown() and n.db.sheets[1].i == 133788 and iconOf(listRow(P, "Cloth")) == 133788 and n.db.bankSheets[1].i == 135000, skin .. ": icons: an icon used in the chooser shows on its row at once, and the bank's sheet of that name keeps its own")
	check(T:Set("Gear", 135009, V) == true and iconOf(listRow(P, "Gear")) == 135009 and listRow(P, "Gear").iconBtn.icon == 135009, skin .. ": icons: an icon set for one of BagSmith's tabs shows on its row at once")
	check(T:Set("Gear", nil, V) == true and iconOf(listRow(P, "Gear")) == 132686 and T:Set("Cloth", 132889, V) and listSig(P) == BAG_ICONS, skin .. ": icons: and its own again when the choice is undone")
	-- the tick and the arrows do what they did
	local junk = listRow(P, "Junk")
	junk.box:SetChecked(false); junk.box:GetScript("OnClick")(junk.box); M.runTimers()
	check(n.IndexOf(n.db.hiddenTabs, "Junk") ~= nil and listSig(P):find("Junk:Junk:o:48:133788", 1, true) ~= nil, skin .. ": icons: unticking a row still hides its tab, and the row keeps its icon")
	junk = listRow(P, "Junk")
	junk.box:SetChecked(true); junk.box:GetScript("OnClick")(junk.box); M.runTimers()
	local all = listRow(P, "All")
	all.down:GetScript("OnClick")(all.down); M.runTimers()
	check(n.db.tabOrder[1] == "Gear" and n.db.tabOrder[2] == "All" and listSig(P):find("^Gear:Gear:x:48:132686 All:All:%-:48:133652 Consumables") ~= nil, skin .. ": icons: moving a row moves its icon with it: " .. listSig(P))
	all = listRow(P, "All")
	all.up:GetScript("OnClick")(all.up); M.runTimers()
	check(listSig(P) == BAG_ICONS, skin .. ": icons: and back")

	-- the bank: its own sheets' icons, and the chooser opens for the bank's window
	P:ShowPage("banksheets"); M.runTimers()
	check(table.concat(texts(P), " // ") == BANK_TEXT .. " Click a tab's icon to change it.", skin .. ": icons: Bank Tabs' opening line gains the sentence too")   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Bank Tabs)
	check(listSig(P) == BANK_ICONS, skin .. ": icons: Bank Sheets shows the bank's sheets' icons (its Cloth is not the bags' Cloth): " .. listSig(P))
	click(M, listRow(P, "Cloth").iconBtn)
	check(K.frame:IsShown() and K.id == "Cloth" and K.view == B and K.view.isBank and K.selected.icon == 135000, skin .. ": icons: a click there opens the chooser for the bank's sheet")
	K.frame:Hide()
	check(T:Set("Vault", 135010, B) == true and iconOf(listRow(P, "Vault")) == 135010 and n.db.bankSheets[2].i == 135010, skin .. ": icons: an icon set for a bank sheet shows on its row")
	check(T:Set("Vault", nil, B) == true and listSig(P) == BANK_ICONS, skin .. ": icons: and the question mark again without one")
	-- without the window itself (it is always made today): a stand-in that still says bank or bags
	n.Window.bank = nil
	P:ShowPage("banksheets")
	check(iconOf(listRow(P, "Cloth")) == 135000, skin .. ": icons: with no bank window to ask, the row still shows the bank's sheet's icon")
	listRow(P, "Cloth").iconBtn:GetScript("OnClick")(listRow(P, "Cloth").iconBtn)
	check(K.frame:IsShown() and K.id == "Cloth" and K.view ~= V and K.view.isBank == true and K.selected.icon == 135000, skin .. ": icons: and the chooser opens for the bank")
	K.frame:Hide()
	n.Window.bank = B
	n.Window.main = nil
	P:ShowPage("bagsheets")
	listRow(P, "Cloth").iconBtn:GetScript("OnClick")(listRow(P, "Cloth").iconBtn)
	check(iconOf(listRow(P, "Cloth")) == 132889 and K.frame:IsShown() and K.id == "Cloth" and K.view ~= B and K.view.isBank == false and K.selected.icon == 132889, skin .. ": icons: with no bags window, for the bags")
	K.frame:Hide()
	n.Window.main = V

	-- Global Inventory: one added line, and no icons in its list. Its rows are the ones Bag Sheets just used.
	P:ShowPage("bagsheets"); M.runTimers()
	local _, bagList = listRows(P)
	check(listSig(P) == BAG_ICONS, skin .. ": (Bag Sheets, its rows showing icons)")
	P:ShowPage("globalsheets"); M.runTimers()
	local grows, globalList = listRows(P)
	check(table.concat(texts(P), " // ") == GLOBAL_TEXT .. " // Global Inventory's tabs wear the same icons as your bags' tabs.", skin .. ": icons: Global Inv Tabs gains one line: " .. table.concat(texts(P), " // "))   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Global Inv Tabs)
	check(listSig(P) == GLOBAL_NAMES, skin .. ": icons: and no icons in its list, each label back where it was: " .. listSig(P))
	local put, left = true, 0
	for _, r in ipairs(grows) do
		if r.iconBtn then left = left + 1; if r.iconBtn:IsShown() or r.iconBtn.icon or r.iconBtn.tip or r.onIcon then put = false end end
	end
	check(globalList == bagList and left == 8 and put, skin .. ": icons: the rows it took over from Bag Sheets have put their icons away, and a click has nothing to open")
	-- another kind of list altogether
	P:ShowPage("bagcols"); M.runTimers()
	local crows, colList = listRows(P)
	local clean = true
	for _, r in ipairs(crows) do if iconOf(r) or r.onIcon or r.text.points[1][2] ~= 24 then clean = false end end
	check(colList == bagList and #crows > 0 and clean, skin .. ": icons: Bag Columns' list, on the same rows, shows no icon")
	-- search finds the pages' rows as before, with their icons
	P:SetQuery("plain"); M.runTimers()
	check(titles(P):find("^Results:|Bag Tabs") ~= nil and listSig(P) == BAG_ICONS, skin .. ": icons: a search for a tab's name finds Bag Tabs' list: " .. titles(P))   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Bag Tabs)
	P:SetQuery("vault"); M.runTimers()
	check(titles(P) == "Results:|Bank Tabs" and listSig(P) == BANK_ICONS, skin .. ": icons: and Bank Tabs' by one of its own: " .. titles(P))   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Bank Tabs)
	P:SetQuery(""); M.runTimers()

	-- names again, on the page: everything as it was
	P:ShowPage("bagsheets"); M.runTimers()
	n:Set("tabStyle", "text"); M.runTimers()
	check(table.concat(texts(P), " // ") == BAG_TEXT and listSig(P) == BAG_NAMES, skin .. ": names again: Bag Tabs goes back as soon as the choice changes: " .. listSig(P))   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Bag Tabs)
	local off = true
	for _, r in ipairs((listRows(P))) do if r.iconBtn:IsShown() or r.onIcon or r.iconBtn.tip then off = false end end
	check(off, skin .. ": names again: the icons are put away, with nothing left to click")
	P:SetQuery("plain"); M.runTimers()
	check(titles(P):find("^Results:|Bag Tabs") ~= nil and listSig(P) == BAG_NAMES, skin .. ": names: the same search finds the same list, without icons")   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Bag Tabs)
	P:SetQuery("vault"); M.runTimers()
	check(titles(P) == "Results:|Bank Tabs" and listSig(P) == BANK_NAMES, skin .. ": names: and the bank's")   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Bank Tabs)
	P:SetQuery(""); M.runTimers()
	P:ShowPage("globalsheets"); M.runTimers()
	check(table.concat(texts(P), " // ") == GLOBAL_TEXT, skin .. ": names again: Global Inv Tabs loses its added line")   -- (by design since 2.0.0-beta10: sheets are called tabs, so the page is named Global Inv Tabs)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. Whether the tabs show icons: Core/TabIcons.lua answers when it can, the setting when it cannot
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, sheets())
	local T = n.TabIcons
	local realOn = T.On
	P:Show(); M.runTimers()
	local function pages(what)
		P:ShowPage("sheets"); M.runTimers()
		local s = texts(P)[2]
		P:ShowPage("bagsheets"); M.runTimers()
		local bag = (listSig(P) == BAG_ICONS and texts(P)[1] == BAG_TEXT .. " Click a tab's icon to change it." and "icons") or (listSig(P) == BAG_NAMES and texts(P)[1] == BAG_TEXT and "names") or "?"
		P:ShowPage("banksheets"); M.runTimers()
		local bank = (listSig(P) == BANK_ICONS and texts(P)[1] == BANK_TEXT .. " Click a tab's icon to change it." and "icons") or (listSig(P) == BANK_NAMES and texts(P)[1] == BANK_TEXT and "names") or "?"
		P:ShowPage("globalsheets"); M.runTimers()
		local glob = (#texts(P) == 3 and texts(P)[3] == "Global Inventory's tabs wear the same icons as your bags' tabs." and "icons") or (#texts(P) == 2 and "names") or "?"
		-- (by design since 2.0.0-beta10: sheets are called tabs, so the two lines say "in Bag Tabs or Bank Tabs" and "Settings > Style > Tabs")
		-- (by design since 2.0.0-beta18: with names the Tabs page has no second line, Tab Type being on it; it said "Want icons
		-- instead of names? Settings > Style > Tabs.")
		-- (by design since 2.0.0-beta19: that line is the callout's, "Click a tab's icon in Bag Tabs or Bank Tabs, or
		-- right-click the tab itself."; the note at the top of section 4)
		local sheet = (s == "Click a tab's icon in Bag Tabs or Bank Tabs, or right-click the tab itself." and "icons") or (s == nil and "names") or "?"
		return sheet .. "," .. bag .. "," .. bank .. "," .. glob .. (listSig(P) == GLOBAL_NAMES and "" or ",(icons in Global's list)")
	end
	-- no On there: the setting answers
	T.On = nil
	n:Set("tabStyle", "text"); M.runTimers()
	check(P.IconTabsOn() == false and pages() == "names,names,names,names", skin .. ": TabIcons has no On, and the setting says names: " .. pages())
	n:Set("tabStyle", "icons"); M.runTimers()
	check(P.IconTabsOn() == true and pages() == "icons,icons,icons,icons", skin .. ": TabIcons has no On, and the setting says icons: " .. pages())
	-- an On there: it answers, whatever the setting says, and is asked as TabIcons' own (T:On())
	local asked, as = 0, nil
	T.On = function(self) asked = asked + 1; as = self; return false end
	check(n.db.tabStyle == "icons" and P.IconTabsOn() == false and asked == 1 and as == T, skin .. ": TabIcons' On is asked, as its own")
	check(pages() == "names,names,names,names" and asked > 4, skin .. ": it says no, the setting says icons: the pages are as with names: " .. pages())
	n:Set("tabStyle", "text"); M.runTimers()
	T.On = function() return 1 end
	check(P.IconTabsOn() == true and pages() == "icons,icons,icons,icons", skin .. ": it says yes (in its own way), the setting says names: the pages show icons: " .. pages())
	T.On = function() return nil end
	check(P.IconTabsOn() == false and pages() == "names,names,names,names", skin .. ": it says nothing: names, and a plain false")
	-- no TabIcons at all: names, whatever the setting, and no error
	T.On = realOn
	n.db.tabStyle = "icons"
	n.TabIcons = nil
	check(P.IconTabsOn() == false and pages() == "names,names,names,names", skin .. ": without TabIcons there are no icons to show: " .. pages())
	n.TabIcons = T
	n:Set("tabStyle", "text"); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. A list's icons are Panel:List's own: any list can have them, and one that has none is untouched
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	P:Show(); M.runTimers()
	P:ShowPage("bagsheets"); M.runTimers()
	local rows0 = listSig(P)
	-- a list drawn by hand on the page: no ticks at all, one item with an icon and a click, one with an icon only, one plain
	local clicked = {}
	local function draw(items)
		P.counts.list = 0
		for _, l in ipairs(P.pools.list) do l:Hide() end
		P:List(items, function() end, function() end)
	end
	draw({ { id = "a", label = "Apple", icon = 134400, onIcon = function(id) clicked[#clicked + 1] = id end, iconTip = "Pick me" }, { id = "b", label = "Berry", icon = "Interface\\Icons\\INV_Misc_QuestionMark" }, { id = "c", label = "Cherry" } })
	local rows = listRows(P)
	check(#rows == 3 and iconOf(rows[1]) == 134400 and iconOf(rows[2]) == "Interface\\Icons\\INV_Misc_QuestionMark" and iconOf(rows[3]) == nil, "a list's items can carry an icon, a file number or a path; one without shows none")
	check(rows[1].iconBtn.points[1][2] == 4 and rows[1].text.points[1][2] == 4 + 18 + 6 and rows[2].text.points[1][2] == 28 and rows[3].text.points[1][2] == 4 and not rows[1].box:IsShown(), "in a list with no ticks the icons stand at the left edge, and a row without one keeps its label there")
	rows[1].iconBtn:GetScript("OnClick")(rows[1].iconBtn)
	rows[2].iconBtn:GetScript("OnClick")(rows[2].iconBtn)
	check(#clicked == 1 and clicked[1] == "a" and rows[1].iconBtn.tip == "Pick me" and rows[2].iconBtn.tip == nil, "a click on an icon tells the list which row, and an icon with nothing to do does nothing")
	-- the same rows, used again with other items
	draw({ { id = "c", label = "Cherry", checked = true }, { id = "a", label = "Apple", icon = 135000, checked = false } })
	rows = listRows(P)
	check(#rows == 2 and iconOf(rows[1]) == nil and rows[1].onIcon == nil and rows[1].text.points[1][2] == 24 and iconOf(rows[2]) == 135000 and rows[2].iconBtn.points[1][2] == 24 and rows[2].text.points[1][2] == 48 and rows[2].onIcon == nil and rows[2].iconBtn.tip == nil,
		"a row used again takes its new item's icon or puts its own away, and with ticks in the list the icon stands clear of them")
	rows[1].iconBtn:GetScript("OnClick")(rows[1].iconBtn)
	rows[2].iconBtn:GetScript("OnClick")(rows[2].iconBtn)
	check(#clicked == 1 and not rows[1].iconBtn:IsShown(), "and the click a row had before is forgotten")
	P:Refresh(); M.runTimers()
	check(listSig(P) == rows0, "(the page drawn again is as it was)")
	-- the source has no long dash, and neither does this set
	local src = slurp("BagSmith/Frames/SettingsPanel.lua") .. slurp("tests/releases/2.0/core_2_0_0_beta3_settings_tests.lua")
	check(not src:find("\226\128\148", 1, true) and not src:find("\226\128\147", 1, true), "no em dash or en dash in Settings' file or in this set")
	check((n.errors or 0) == 0, "no errors")
end
