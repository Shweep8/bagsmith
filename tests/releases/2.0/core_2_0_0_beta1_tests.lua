-- ======== 2.0.0-beta1 (Shweep, 29 Nov: "build") ========
-- The first beta of 2.0: the Settings redesign he settled with the mockup on 26 Nov, started.
--   The frame: the page list grouped under Look, Organize, Helpers and System, Quick Setup above it (dimmed until the
--   setup is built, by his word), and a fixed footer with the version, What's New and About & Support.
--   Three new pieces: picture cards for a choice whose options look different, folded More cards that say in a line
--   what they hold, and a setting's help behind an (i).
--   Two pages redone with them: Style and Windows. Every setting keeps its key, name and help.
--   About & Support thanks Jeor.
-- Nothing saved changes, and no page but those two is laid out differently.

local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, version)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern" } }, whatsNewSeen = "1.12.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	if n.Locale then n.Locale.Choices = function() return {} end end   -- (by design since 2.8.0-beta1: with a language file there, General starts with the Language card; that card is checked in 2.8's own set, and this page here as it is without it)
	n.version = version or "2.0.0-beta1"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	return n, M, P
end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function mores(P) local t = {}; for _, w in ipairs(shown(P, "more")) do t[#t + 1] = w.title .. " = " .. tostring(w.summary) end; return table.concat(t, " | ") end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
local function keysShown(P)
	local t = {}
	for _, pool in ipairs({ "check", "seg", "pick", "step", "color", "dropdown" }) do for _, w in ipairs(shown(P, pool)) do t[w.key] = pool end end
	return t
end
local function card(P, key, value) local r = row(P, "pick", key); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end

------------------------------------------------------------------------
-- 1. The frame: the grouped list, Quick Setup, the footer
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	local f = P.frame
	-- (by design since 2.0.0-beta3, Shweep: "yes open on General": Settings opens on General, which leads the list
	-- again; in this beta and the next it opened on Style, the first page of the list then)
	check(f:GetHeight() == 656 and P.page == "general", skin .. ": Settings is 656 tall and opens on General, the first page of its list")
	local rows = {}
	for _, b in ipairs(P.navRows) do if b:IsShown() then rows[#rows + 1] = b.group and ("[" .. b.group .. "]") or b.text.text end end
	-- (by design since 2.0.0-beta3, Shweep: "General under System.. I feel like that belongs at the top above Look as a
	-- dedicated spot": General is the first row, above the Look heading, with no heading of its own, and System starts
	-- at Keybindings; General was the first page under System)
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the page Sheets is listed as Tabs)
	check(table.concat(rows, "|") == "General|[Look]|Style|Item Icons|Windows|[Organize]|Sections|Columns|Tabs|Sorting & Filters|[Helpers]|Automations|Loot Helper|Disenchant Helper|[System]|Keybindings|Addon Sources|Profile|Plugins|Advanced",
		skin .. ": the list: General, then its four groups: " .. table.concat(rows, "|"))
	local by, tops = {}, {}
	for _, b in ipairs(P.navButtons) do by[b.page] = b end
	check(by.loothelper and by.dehelper and by.loothelper:IsShown() and by.dehelper:IsShown() and not by.loothelper.parent and not by.automation.arrow, skin .. ": Loot Helper and Disenchant Helper are pages of their own, always listed; Automations has nothing under it")
	check(by.look.icon and by.loothelper.icon and by.general.icon, skin .. ": the pages keep their icons")
	-- a heading is a row of the list, not a button: nothing to press, and not one of the pages' buttons
	local heads = 0
	for _, b in ipairs(P.navRows) do if b.group then heads = heads + 1; if b.GetScript and b:GetScript("OnClick") then heads = -99 end end end
	check(heads == 4 and #P.navButtons == #P.navRows - 4, skin .. ": four headings, rows of the list and not buttons")
	-- every row at full spacing, 22 apart, under Quick Setup and above the footer, with a page's three sub-pages open
	for _, page in ipairs({ "sections", "columns", "sheets" }) do
		P:ShowPage(page); M.runTimers()
		local ys, count = {}, 0
		for _, b in ipairs(P.navRows) do if b:IsShown() then count = count + 1; ys[#ys + 1] = -(b.points[1][3] or b.points[1][5]) end end
		table.sort(ys)
		local even = true
		for i = 2, #ys do if ys[i] - ys[i - 1] ~= 22 then even = false end end
		-- (by design since 2.0.0-beta2, Shweep on this beta: "Quick Setup button could use some space above it, maybe 3-5px":
		-- 4 px, so the list starts 36 down; it was 32)
		check(count == 23 and even and ys[1] == 36 and P:NavRoom() >= 22 * 22 + 22 and not P.nav.moreUp:IsShown() and not P.nav.moreDown:IsShown(),
			skin .. ": " .. page .. " open: 23 rows, 22 apart from 36 down, all in view (" .. P:NavRoom() .. " of room)")
	end
	P:ShowPage("look"); M.runTimers()
	-- (by design since 2.0.0-beta9: Quick Setup is built, so its button is alive. It was there, dimmed, saying "Quick
	-- Setup is coming in a later 2.0 beta." (the words are still kept, for a build whose Quick Setup file is missing),
	-- and pressing it did nothing. Pressing it opens Quick Setup in this window, the page Settings was on kept for
	-- after; what Quick Setup is, is tests/releases/2.0/core_2_0_0_beta9_tests.lua's. Settings is asked for again
	-- before the footer is read below.)
	local q = f.quick
	check(q and q:IsShown() and q.label.text == "Quick Setup" and q.tip == "Set up the basics in a few quick picks" and q:GetAlpha() == 1 and type(P.QuickSetup) == "function"
		and P.QUICK_SOON == "Quick Setup is coming in a later 2.0 beta.", skin .. ": Quick Setup above the list, alive, saying what it is for")
	local before = P.page
	click(M, q)
	check(P.page == before and P.wizard ~= nil and (n.errors or 0) == 0, skin .. ": pressing it opens Quick Setup, the page kept for after")
	P:Show(); M.runTimers()
	check(P.wizard == nil and P.page == before, skin .. ": (Settings asked for again: it is back on that page)")
	-- the footer
	check(f.version.text == "BagSmith 2.0.0-beta1" and f.sub.text == "Profile: Default", skin .. ": the footer has the version, the header's line the profile: " .. tostring(f.version.text))
	check(f.whatsNew:GetParent() == f.foot and f.about:GetParent() == f.foot and f.about.label.text == "About & Support" and f.whatsNew.label.text == "What's New", skin .. ": What's New and About & Support are in the footer")
	check(f.about.points[1][1] == "RIGHT" and f.whatsNew.points[1][1] == "RIGHT" and f.whatsNew.points[1][2] == f.about, skin .. ": About & Support at the right end, What's New before it")
	click(M, f.about)
	check(P.page == "about" and f.about.active, skin .. ": About & Support opens its page")
	local a = shown(P, "about")[1]
	-- (by design since 2.0.0-beta2, Shweep on this beta: "Jeor's name should have a distinct color and the hyphen before it
	-- looks oddd": the name in the soft blue of BagSmith's links, nothing before it; it began "- Jeor:")
	-- (by design since 2.0.0-beta3, Shweep: "can we shorten the contrib line for Jeor and keep it simple": the sentence
	-- ends at "contributed"; it went on to name the Unusable Item Overlay and Compact View)
	check(a and a.contribHead.text == "Contributors" and a.contribs[1] and plain(a.contribs[1].text) == "Jeor: thank you for the code you've contributed."
		and a.contribs[1].text:find("^|cff8cc8ffJeor|r: "), skin .. ": About thanks Jeor, one line under Contributors")
	-- the page and the list end above the footer
	check(P.nav.points[2][1] == "BOTTOMLEFT" and P.nav.points[2][5] == 46 and P.scroll.points[2][1] == "BOTTOMRIGHT" and P.scroll.points[2][5] == 46 and f.foot:GetHeight() == 30, skin .. ": the list and the page end 46 px up, above the footer")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- What's New's NEW tag: the button widens to hold it after its words
	local n, M, P = boot("modern")
	local b = P.frame.whatsNew
	local base = b.baseW
	local old = n.WhatsNew.ButtonNew
	n.WhatsNew.ButtonNew = function() return true end
	P:SyncWhatsNewTag()
	check(b.newTag and b.newTag:IsShown() and b:GetWidth() > base and b.label.points[1][1] == "LEFT", "What's New with a NEW tag: wider, its words at the left and the tag after them")
	n.WhatsNew.ButtonNew = function() return false end
	P:SyncWhatsNewTag()
	check(not b.newTag:IsShown() and b:GetWidth() == base and b.label.points[1][1] == "CENTER", "without it: as wide as its words again")
	n.WhatsNew.ButtonNew = old
	-- an older What's New note's "Settings > Automations > Loot Helper" still opens the Loot Helper page
	local t = n.WhatsNew.Linkify("Turn it on in Settings > Automations > Loot Helper. Then")
	check(t:find("|Hbagsmith:settings:loothelper:|hSettings > Automations > Loot Helper|h|r. Then", 1, true) ~= nil, "an older note's Settings > Automations > Loot Helper still links to the Loot Helper page")
	P:ShowPage("loothelper"); M.runTimers()
	-- (by design since 2.0.0-beta8: the Loot Helper's page is redone and takes the title every page has: its name and
	-- icon are on that title, once, and the page has no heading. Until then it had no title and led with a heading,
	-- named Loot Helper, that carried the icon.)
	local heads, lt = shown(P, "head"), shown(P, "pagetitle")
	check(#lt == 1 and #heads == 0 and lt[1].page == "loothelper" and lt[1].text.text == "Loot Helper" and lt[1].icon and lt[1].icon:IsShown() and lt[1].icon.texture == P.PAGE_ICON.loothelper
		and tostring(lt[1].icon.texture):find("ui%-pouch%.tga") ~= nil, "the Loot Helper page still leads with its name and icon once, on its title now, and has no heading")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Style: picture cards, the (i), three More cards
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("look"); M.runTimers()
	check(#shown(P, "head") == 0 and shown(P, "text")[1].text.text == "The look of your bags, bank and helpers.", skin .. ": Style opens with a line saying what the page is for, and no headed card")
	local s = row(P, "pick", "skin")
	local names = {}
	for _, c in ipairs(s.cards) do if c:IsShown() then names[#names + 1] = c.label.text .. (c.active and "*" or "") end end
	check(table.concat(names, "|") == (skin == "modern" and "Modern*|Classic" or "Modern|Classic*") and s.text.text == "Skin" and s.help.text == "If anything looks off after switching skins, reload the interface.",
		skin .. ": Skin is two picture cards, the one in use marked: " .. table.concat(names, "|"))
	check(card(P, "skin", "modern").drawn > 5 and card(P, "skin", "classic").drawn > 5, skin .. ": each with a drawing")
	local round = false
	for _, t in ipairs(card(P, "skin", "classic").px) do if t:IsShown() and t.tone == "circle" then round = true end end
	check(round, skin .. ": the Classic drawing has its round mark at the top left (Shweep, 26 Nov)")
	local l = row(P, "pick", "iconLayout")
	names = {}
	for _, c in ipairs(l.cards) do if c:IsShown() then names[#names + 1] = c.label.text .. (c.active and "*" or "") end end
	check(table.concat(names, "|") == "Full Width*|Split View|Compact View" and l.help.text == "Each section spans the full width of the window.", skin .. ": Icon Layout is three picture cards: " .. table.concat(names, "|"))
	click(M, card(P, "iconLayout", "split"))
	check(n.db.splitView and not n.db.compactCategories and card(P, "iconLayout", "split").active and not card(P, "iconLayout", "full").active, skin .. ": pressing Split View sets it, and the accent moves to it")
	check(row(P, "pick", "iconLayout").help.text:find("^Sections side by side"), skin .. ": its one help line follows the choice")
	click(M, card(P, "iconLayout", "full"))
	-- the cards sit side by side under the name, each no wider than 132
	local c1, c2 = l.cards[1], l.cards[2]
	check(c1:GetWidth() <= 132 and c2.points[1][4] == c1:GetWidth() + 8 and c1.points[1][5] == c2.points[1][5], skin .. ": the cards sit side by side under the name")
	-- Accent Color: its help behind an (i)
	local a = row(P, "color", "accent")
	check(a and a.info and a.info:IsShown() and a.info.lines[1] == "Used for highlights, selected buttons and section titles." and a.info.title == "Accent Color" and not a.help:IsShown(), skin .. ": Accent Color's help is behind an (i), not a line under it")   -- (by design since 2.3.0-beta1: the plain-words pass, batch 3 #1)
	-- (by design since 2.0.0-beta2, Shweep on this beta: Reload Interface "just after the instructions explaining to use
	-- it - but aligned right": a small button at the right end of Skin's help line; it had a row of its own)
	local rl = row(P, "pick", "skin").extraBtn
	check(#shown(P, "btn") == 0 and rl and rl:IsShown() and rl.label.text == "Reload Interface" and rl.points[1][1] == "TOPRIGHT", skin .. ": Reload Interface is still there, under Skin")
	-- the More cards: closed, each saying what it holds
	check(shown(P, "caption")[1] and shown(P, "caption")[1].label == "More", skin .. ": a quiet More above them")
	-- (by design since 2.0.0-beta2: a fourth More card, Tabs, for what a tab shows)
	-- (by design since 2.0.0-beta3, settled with Shweep on 29 Nov, with no words of his to quote: that card is named
	-- Sheet Tabs; it was Tabs)
	-- (by design since 2.0.0-beta10: sheets are called tabs, so that card is named Tabs again; it was Sheet Tabs)
	-- (by design since 2.0.0-beta15, Shweep: "also move Tabs just under More": Tabs is the first of Style's folded cards; it stood third)
	-- (by design since 2.0.0-beta18, Shweep's notes of 1 Dec: Tabs "to the primary setting page for Tabs"; "List View Rows, I
	-- think we could move this to Settings > Columns"; Full-Width Recent and Pinned to the sections they act on; Show Empty
	-- Slots under Icons View Layout; "Size and Text" renamed, "#3 and can use an ampersand". One More card is left on
	-- Style, and what this part tested of the fold (opening, its line following its settings, staying as left, folding
	-- again) is tested on it.)
	check(mores(P) == "Scale, Text Size & Font = Scale 100%, text 100%, Default Font", skin .. ": one More card and what it holds: " .. mores(P))
	local k = keysShown(P)
	check(not k.scale and not k.fontName and k.skin and k.accent and k.iconLayout and k.emptySlots == "check", skin .. ": closed, its settings are not on the page; Show Empty Slots is on the plain card")
	click(M, more(P, "Scale, Text Size & Font"))
	k = keysShown(P)
	check(more(P, "Scale, Text Size & Font").open and k.scale == "step" and k.textScale == "step" and k.footerTextScale == "step" and k.fontName, skin .. ": it opens to its four settings")
	n:Set("scale", 1.1); M.runTimers()
	check(more(P, "Scale, Text Size & Font").summary == "Scale 110%, text 100%, Default Font" and more(P, "Scale, Text Size & Font").open, skin .. ": its line follows the settings, and it stays open")
	P:ShowPage("window"); P:ShowPage("look"); M.runTimers()
	check(more(P, "Scale, Text Size & Font").open, skin .. ": coming back to the page, it is as it was left")
	click(M, more(P, "Scale, Text Size & Font"))
	check(not more(P, "Scale, Text Size & Font").open and not keysShown(P).scale, skin .. ": pressed again, it folds")
	-- every setting Style had is still there, under the same key: eight on Style, and the five that moved where they went
	-- (by design since 2.0.0-beta2, Shweep on this beta: opening a More card folds the one open before it. To read the
	-- page with every card open, as this check does, they are all held open at once.)
	P.moreOpen = setmetatable({}, { __index = function() return true end }); P:Refresh(); M.runTimers()
	k = keysShown(P)
	local all = true
	for _, key in ipairs({ "skin", "accent", "scale", "textScale", "footerTextScale", "fontName", "iconLayout", "emptySlots" }) do if not k[key] then all = false end end
	check(all and not k.rtext and not k.rowHeight and not k.dense and not k.splitViewRecentWide and not k.splitViewPinnedWide, skin .. ": with its card open, Style's eight settings are there under their keys")
	local moved = {}
	for _, where in ipairs({ { "columns", { "rowHeight", "dense", "rtext" } }, { "dynamic", { "splitViewRecentWide" } }, { "sections", { "splitViewPinnedWide" } } }) do
		n:Set("recentSection", true)
		P:ShowPage(where[1]); M.runTimers()
		local kk = keysShown(P)
		for _, key in ipairs(where[2]) do if kk[key] then moved[#moved + 1] = key end end
	end
	check(#moved == 5, skin .. ": and the five that moved are on Columns, Dynamic Sections and Sections (" .. table.concat(moved, " ") .. ")")
	P:ShowPage("dynamic"); M.runTimers()
	local r = row(P, "check", "splitViewRecentWide")
	check(r and not r.box:IsEnabled(), skin .. ": Full-Width Recent is greyed under Full Width, as before")
	P:ShowPage("look"); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Windows: picture cards, Lock Windows' (i), five More cards
-- (by design since 2.0.0-beta18, Shweep, of the names offered: "all sounds good": Size Limits is Width & Height, and Opacity
-- and Fading is Opacity, Fading & Combat. A link that names the old ones still lands on them, as tried below.)
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	n:Set("sizeMode", "auto"); n:Set("maxW", 720); n:Set("maxH", 600); n:Set("combatFade", false); n:Set("fadeMoving", false); n:Set("bgOpacity", 1); n:Set("side", "left"); M.runTimers()
	P:ShowPage("window"); M.runTimers()
	check(#shown(P, "head") == 0 and shown(P, "text")[1].text.text == "How your bags open and sit on your screen.", skin .. ": Windows opens with its line, and no headed card")
	local v, z = row(P, "pick", "view"), row(P, "pick", "sizeMode")
	check(v and v.text.text == "Start In" and card(P, "view", "list") and card(P, "view", "icons") and card(P, "view", n.db.view).active, skin .. ": Start In is two picture cards")
	-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences, so the row shows this help with
	-- a line break where the space between its two sentences was)
	check(z and z.text.text == "Window Size" and card(P, "sizeMode", "auto").active and card(P, "sizeMode", "auto").label.text == "Fit to Items" and card(P, "sizeMode", "fixed").label.text == "Scalable"
		and z.help.text == "Shrinks to fit your items, up to the max size under Width & Height.\nDragging the corner sets the max size.", skin .. ": Window Size is two picture cards, its help saying where the max size is now")
	local lock = row(P, "check", "lockWindows")
	check(lock and lock.info and lock.info:IsShown() and lock.info.lines[1] == "Stops your bags, bank, bag windows and both helpers from being moved or resized." and not lock.help:IsShown(), skin .. ": Lock Windows' help is behind an (i)")   -- (by design since 2.3.0-beta1: the plain-words pass, batch 3 #7)
	-- (by design since 2.5.0-beta4: Settings' Controller card, after Opacity, Fading & Combat; no controller here, so off)
	check(mores(P) == "Width & Height = Up to 720 wide and 600 tall | Opacity, Fading & Combat = Solid, and no fading | Gamepad = Controller UI is off | Individual Bag Windows = Open Main Window Only | Currency Drawer = Opens to the left | Free Slot Count = Exclude Special Bags",   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad": the card is Gamepad)
		skin .. ": six More cards and what each holds: " .. mores(P))
	click(M, card(P, "sizeMode", "fixed"))
	check(n.db.sizeMode == "fixed" and more(P, "Width & Height").summary == ("%d wide and %d tall"):format(n.db.fixW, n.db.fixH) and row(P, "pick", "sizeMode").help.text == "Stays the size you set. Drag the corner to resize it.", skin .. ": Scalable: the card, the help and Width & Height' line follow")
	n:Set("bgOpacity", 0.85); n:Set("fadeMoving", true); M.runTimers()
	check(more(P, "Opacity, Fading & Combat").summary == "Background 85%, fades while moving", skin .. ": Opacity and Fading's line: " .. tostring(more(P, "Opacity, Fading & Combat").summary))
	n:Set("combatFade", true); M.runTimers()
	check(more(P, "Opacity, Fading & Combat").summary == "Background 85%, fades while moving and in combat", skin .. ": and with both fades")
	n:Set("bgOpacity", 1); n:Set("fadeMoving", false); M.runTimers()
	check(more(P, "Opacity, Fading & Combat").summary == "Solid, fades in combat", skin .. ": and solid with one")
	n:Set("__openWindows", "reagent"); n:Set("bagSlotCount", "all"); M.runTimers()
	-- (by design since 2.0.0-beta10: Reagent Bag Slot, so the choice reads "Auto-Open Reagent Bag Slot")
	check(more(P, "Individual Bag Windows").summary == "Auto-Open Reagent Bag Slot" and more(P, "Free Slot Count").summary == "All Free Slots", skin .. ": the other lines follow their settings")
	-- the drawer's side: picture cards inside its More card
	click(M, more(P, "Currency Drawer"))
	-- (by design since 2.0.0-beta11: the row is named "Currency Drawer Opens to the"; it was "Opens to the")
	check(card(P, "side", "left").active and card(P, "side", "left").label.text == "Left" and row(P, "pick", "side").text.text == "Currency Drawer Opens to the", skin .. ": Currency Drawer opens to its two picture cards")
	click(M, card(P, "side", "right"))
	check(n.db.side == "right" and more(P, "Currency Drawer").summary == "Opens to the right", skin .. ": pressing Right sets it")
	-- every setting Windows had is still there, under the same key
	P.moreOpen = setmetatable({}, { __index = function() return true end }); P:Refresh(); M.runTimers()   -- (by design since 2.0.0-beta2: as on Style, above)
	local k = keysShown(P)
	local all, missing = true, {}
	for _, key in ipairs({ "view", "sizeMode", "fixW", "fixH", "globalResize", "__globalW", "__globalH", "bagSlotCount", "lockWindows", "bgOpacity", "bgWhole", "fadeMoving", "movingAlpha", "combatFade", "combatAlpha", "combatLock", "__openWindows", "bagCols", "bagScale", "bagMaxH", "side" }) do
		if not k[key] then all = false; missing[#missing + 1] = key end
	end
	check(all, skin .. ": with every card open, each of Windows' settings is there under its key " .. table.concat(missing, ","))
	local subs = {}
	for _, w in ipairs(shown(P, "sub")) do subs[#subs + 1] = w.label end
	check(table.concat(subs, "|") == "Always|While Moving|In Combat", skin .. ": Opacity and Fading keeps its three parts")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. Search and links see through the fold
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	P:ShowPage("look"); M.runTimers()
	-- (by design since 2.0.0-beta18: Row Height is on Settings > Columns' plain card now (Shweep: "List View Rows, I think we
	-- could move this to Settings > Columns"); Item Text Size, in Style's one closed card, is the setting behind a fold here)
	check(not keysShown(P).textScale, "(Item Text Size is in a closed More card)")
	P:SetQuery("item text size"); M.runTimers()
	local heads = {}
	for _, h in ipairs(shown(P, "head")) do heads[#heads + 1] = h.text.text end
	check(keysShown(P).textScale == "step" and table.concat(heads, "|"):find("Scale, Text Size & Font", 1, true) and #shown(P, "more") == 0, "searching finds it, under its card's name as a heading: " .. table.concat(heads, "|"))
	P:SetQuery("moved or resized"); M.runTimers()
	check(keysShown(P).lockWindows == "check", "a setting is still found by its help, though the help is behind an (i)")
	P:SetQuery("split view"); M.runTimers()
	heads = {}
	for _, h in ipairs(shown(P, "head")) do heads[#heads + 1] = h.text.text end
	check(keysShown(P).iconLayout == "pick" and table.concat(heads, "|"):find("Skin", 1, true), "picture cards are found by their options' names, under the plain card's name: " .. table.concat(heads, "|"))
	P:SetQuery(""); M.runTimers()
	-- links: a card answers to its name and to the headings it took over
	local ok, y = P:Open("window", "Opacity and Fading")
	check(ok and y and more(P, "Opacity, Fading & Combat").open, "a link to Windows > Opacity and Fading opens that card and scrolls to it")
	P.moreOpen = {}
	ok, y = P:Open("window", "Opacity")
	check(ok and y and more(P, "Opacity, Fading & Combat").open, "so does a link to the heading it replaced, Opacity")
	ok, y = P:Open("look", "Size")
	-- (by design since 2.0.0-beta18: the card is Scale, Text Size & Font, Style's only one; "Size" and "Size and Text" still land on it)
	local openCards = 0
	for _, w in ipairs(shown(P, "more")) do if w.open then openCards = openCards + 1 end end
	check(ok and y and more(P, "Scale, Text Size & Font").open and openCards == 1, "Style > Size opens Scale, Text Size & Font, and only that")
	local ok2, y2 = P:Open("look", "Layout")
	local ok3, y3 = P:Open("window", "Main Window")
	check(ok2 and y2 and ok3 and y3, "Style > Layout and Windows > Main Window land on the plain card")
	local ok4, y4 = P:Open("look", "No Such Heading")
	check(ok4 and y4 == nil, "(a heading no page has leaves it at the top, as before)")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Every picture card has a drawing; the other pages are as they were
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	local pics = P.PICTURES
	local ok = true
	-- (by design since 2.0.0-beta2, Shweep on this beta: the Classic drawing's oval. The field is the card's own 120 by 56
	-- now, drawn at one scale both ways; it was 100 by 56, stretched to the card)
	for key, values in pairs({ skin = { "modern", "classic" }, view = { "list", "icons" }, iconLayout = { "full", "split", "compact" }, sizeMode = { "auto", "fixed" }, side = { "left", "right" } }) do
		for _, v in ipairs(values) do
			local spec = pics[key] and pics[key][v] and pics[key][v]()
			if not (spec and #spec >= 6) then ok = false end
			for _, r in ipairs(spec or {}) do if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120 or r[2] + r[4] > 56 then ok = false end end
		end
	end
	check(ok, "eleven drawings, each made of rectangles inside its 120 by 56 field")
	-- a page not yet redone: headed cards, written buttons, no More cards
	P:ShowPage("icons"); M.runTimers()
	-- (by design since 2.0.0-beta5: Item Icons' turn came. It is redone as Style and Windows are: no headed card, two
	-- picture rows on a plain card and four More cards, read in core_2_0_0_beta5_itemicons_tests.lua. In this beta it
	-- was laid out as it had been: three or more headed cards, written buttons, no More cards. General, just below,
	-- is still a page not yet redone.)
	-- (by design since 2.0.0-beta6: three picture rows; Gold Frame for Quest Items is one, under Rarity Borders. It was two.)
	-- (by design since 2.3.0-beta4, Shweep: "Item Icons needs to become multiple sections w/ some goals": Icon Size on a card
	-- of its own, then At a Glance, a heading, over five picture rows: Rarity Frames, Quest Item Frame, Dim Junk, Unusable
	-- Items and Icon Frame Weight; nothing folded. The rest went to two pages under it, Corners & Marks and Special Bags.)
	check(#shown(P, "head") == 1 and #shown(P, "more") == 0 and #shown(P, "pick") == 5 and #shown(P, "seg") == 0, "Item Icons is redone too, since beta5")   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	P:ShowPage("general"); M.runTimers()
	-- (by design since 2.0.0-beta8: General's turn came. It is redone as the others are: no headed card, how BagSmith
	-- opens on a plain card under a line saying what the page is for, and three More cards, read in
	-- core_2_0_0_beta8_system_tests.lua. Until this beta it was laid out as it had been: three or more headed cards
	-- and no More cards. No page in the list is laid out the old way any more.)
	check(#shown(P, "head") == 0 and #shown(P, "more") == 3 and #shown(P, "pagetitle") == 1 and #shown(P, "card") == 1 and #shown(P, "caption") == 1 and #shown(P, "seg") == 0, "General is redone too, since beta8")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. The changelog, What's New and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n")   -- (by design since 1.12.3 was published, 30 Nov: its section follows 2.0.0's; this read up to 1.12.2's heading, and before that 1.12.1's)   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	check(top ~= nil, "the changelog opens with 2.0.0, above 1.12.1")
	top = top or ""
	local flat = top:gsub("\n  ", " ")
	-- (by design since 2.0.0-beta3, Shweep: General "belongs at the top above Look as a dedicated spot": the entry says so)
	check(flat:find("\n- Settings has a new look. General sits at the top of its list, the other pages are grouped under Look, Organize, Helpers and System, and a bar along the bottom shows your version with What's New and About & Support.\n", 1, true), "New: the new look")
	-- (by design since 2.0.0-beta2: Icon Layout is named Icons View Layout, and opening a More card folds the one open
	-- before it; both asked for by Shweep on this beta, and the two entries say so)
	check(flat:find("\n- Picture cards: choices that change how things look, such as Skin, Icons View Layout, Start In and Window Size, show a small drawing of each option instead of a written button.\n", 1, true), "New: picture cards")
	-- (by design since 2.0.0-beta5: Item Icons and Automations are redone too, and the entry names all four)
	-- (by design since 2.0.0-beta7: the Organize group is redone too, and the entry names all eight pages; it named four)
	-- (by design since 2.0.0-beta8: every page is redone, so the entry says "every page"; it named the eight pages done
	-- by beta7: "Calmer pages: Style, Item Icons, Windows, Sections, Columns, Sheets, Sorting & Filters and Automations
	-- show what most players change, ...")
	check(flat:find("\n- Calmer pages: every page shows what most players change, and the rest sits in folded More cards that say in a line what they hold. Click one to open it, and the one you had open folds away. Search still finds every setting.\n", 1, true)
		and not flat:find("Calmer pages: Style", 1, true), "New: calmer pages, on every page now")
	check(flat:find("\n- Loot Helper and Disenchant Helper are pages of their own in Settings, under Helpers. They were listed under Automations.\n", 1, true)
		-- (by design since 2.0.0-beta3, Shweep: "yes open on General": Settings opens on General again, as in 1.12.1, so
		-- the entry no longer speaks of the first page; it ended ", and opens on Style, the first page of the list.")
		and flat:find("\n- Settings is a little taller, to fit the grouped list.\n", 1, true)
		and (flat .. "\n"):find("\n- About & Support thanks Jeor for the code contributed to BagSmith.\n", 1, true), "Changed: the Helpers' pages, the height and first page, the thank-you")
	local entries, long, dash = 0, false, false
	for _ in ("\n" .. top):gmatch("\n%- ") do entries = entries + 1 end
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 120 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	-- (by design since 2.0.0-beta2: this beta adds two New entries, icons on tabs and their chooser, and two Changed,
	-- the new name and Reload Interface's place; they are read in core_2_0_0_beta2_tests.lua. It was three and three.)
	-- (by design since 2.0.0-beta3: one more New, tabs on the left or right, and one more Changed, the Currency
	-- Drawer's side; they are read in core_2_0_0_beta3_tests.lua's neighbors. It was five and five.)
	-- (by design since 2.0.0-beta4: one more New, tabs below or inside the window; it was six and six)
	-- (by design since 2.0.0-beta5: one more New, the round toggles; it was seven and six)
	-- (by design since 2.0.0-beta7: one more Changed, the word frame, and a first Fixed list of two, the red tint's
	-- corners in the Classic skin and search results; they are read in core_2_0_0_beta7_tests.lua. It was eight and six.)
	-- (by design since 2.0.0-beta8: two more New, callouts and the view tag, and two more Changed, Pinned Sections'
	-- card and the words "default section". It was eight, seven and two: 17.)
	local newN, changedN, fixedN = 0, 0, 0
	local part
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if line == "New:" or line == "Changed:" or line == "Fixed:" then part = line
		elseif line:find("^%- ") then
			if part == "New:" then newN = newN + 1 elseif part == "Changed:" then changedN = changedN + 1 elseif part == "Fixed:" then fixedN = fixedN + 1 end
		end
	end
	-- (by design since 2.0.0-beta8, Shweep: "please fix that": one more under Fixed, unticking Custom Sections under
	-- Shared Between Characters; it was 21 entries, two of them fixed. By design since 1.12.2 was published, 30 Nov:
	-- that fix went out in 1.12.2 first, so it is listed there and no longer under 2.0.0: 21 entries, two fixed, again.
	-- By design since 2.0.0-beta9: Quick Setup is one more under New: 22 entries, eleven of them new.)
	-- (by design since 2.0.0-beta10: the changelog's 2.0.0 section has two more Changed entries, tabs for sheets and
	-- the Reagent Bag Slot: 24 entries, eleven of them changed; it was 22 and nine)
	-- (by design since 2.0.0-beta12: one more under New, the game's bag sorting choices in BagSmith: 25, twelve new)
	-- (by design since 2.0.0-beta14: one more under Changed, menus showing what kind of choice a row is: 26, twelve changed)
	-- (by design since 2.0.0-beta16: one more under New, No Tabs, and one more under Fixed, Full-Width Pinned in All: 28, thirteen new, three fixed)
	-- (by design since 2.0.0-beta17: one more under New, the restart reminder: 29 entries, fourteen new. The section also
	-- opens with a Heads up list of three lines, Shweep: "the idea is a good idea to add to our 2.0 notes", which a count
	-- of every "- " line takes in: 32 lines)
	-- (by design since 2.0.0-beta18: two more under Changed, the Sections choice All called Combined and the icon buttons for
	-- Merge Stacks and List / Icons, and a fourth Heads up line, the rename: 31 entries, fourteen changed; 35 "- " lines)
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry selling only marked items after a marked sale,
	-- the beta23 re-audit's BS23-03: 32 entries, four fixed; 36 "- " lines)
	-- (by design since 2.0.0-beta26: a fifth Heads up line, the new look of tabs with names, Shweep: "the new tabs we have for icons, I want to use that with names"; 37 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: 36 entries, sixteen new, sixteen changed; 41 "- " lines)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time)
	check(entries == 46 and newN == 21 and changedN == 16 and fixedN == 4 and not long and not dash, "twenty-one new, sixteen changed, four fixed, under five Heads up lines; no long line, no dashes (" .. entries .. ": " .. newN .. ", " .. changedN .. ", " .. fixedN .. ")")
	local n, M, P = boot("modern")
	local WN = n.WhatsNew
	-- (by design since 2.0.0-beta11: What's New has a 2.0 card on top; until then 1.12.1's entry led, the 2.0 card
	-- being left for the candidate)
	check(WN:Latest()[1].v == "2.0.0", "What's New has its 2.0 card, on top")   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top of the list; the 2.0 card leads what this 2.0 build shows)
	-- (by design since 2.0.0-beta11: with the 2.0 card there, it is the one release unseen by someone updating from
	-- 1.12, as this boot is, and it is waiting to open; until then none was)
	check(#WN:UnseenReleases() == 1 and WN:Pending(), "so it is waiting to open for someone updating from 1.12")
	-- (by design since 2.0.0-beta11: Settings' NEW list is 2.0's; it was still 1.11's)
	check(P.NEW.release ~= "2.0", "and Settings' NEW list is 2.3's")   -- (by design since 2.2.0-beta1: each release's NEW list replaces the last; it is 2.2's now)   -- (by design since 2.1.0-beta1: each release's list replaces the last; it was 2.0's)   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check(toc:find("\n## Version: 2%.0%.0") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%.")), "the TOC version is 2.0.0's (the exact one is pinned in tests/run.lua)")
	check(not toc:find("X%-BagSmith%-Dev"), "no development marker in the TOC")
	-- (by design since 2.0.0-beta31: 2.0 adds price sources, so the API is 1.3; still not API 2.0)
	check(slurp("BagSmith/Core/API.lua"):find("VERSION = { major = 1, minor = 4 }", 1, true), "BagSmith.API is 1.4: BagSmith 2.x is not API 2.0")   -- (by design since 2.2.0-beta1: the API is 1.4, which adds upgrade sources; nothing before it changed)
	check((n.errors or 0) == 0, "no errors")
end
