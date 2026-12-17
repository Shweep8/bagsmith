-- ======== 2.0.0-beta18 (Shweep, 1 Dec) ========
-- His beta feedback of 1 Dec, all of it settled with him before his "build":
--   * "moving the new settings for Tabs ... to the primary setting page for Tabs and put it at top of that page as the
--     primary settings": Tab Type, Tab Position and Bottom Tab Placement lead Settings > Tabs; Style has no Tabs card.
--   * "Should Full Width Recent go into Dynamic Sections > Recent Item Options? / Should full width pinned go into
--     Sections > Pinned Sections?": yes. "Not sure where Show Empty Slots could go": under Icons View Layout.
--   * "when we say things like \"By Section\" at end of a sentence it's hard to know it is speaking of a function": help
--     lines name the switch ("when Sections is set to ...").
--   * "List View Rows, I think we could move this to Settings > Columns".
--   * "Size and Text, could we improve that name?": "#3 and can use an ampersand": Scale, Text Size & Font.
--   * All (Sections) is Combined ("wonder if All was ever the best name?"; "Combined").
--   * Bag Cleanup in two cards ("Agreed"); labels with the setting first ("Scale of Individual Bag Windows"); card names
--     ("all sounds good"); the offer card, "Helper Opt-In", shown only while it has something to say.
--   * Merge Stacks and List / Icons as icon buttons at every width, and List / Icons in Travel Mode beside the collapse
--     arrows ("filled grid, the list you showed, and origin merge"; of Modern's room, "accept it folds sooner").
--
--   1. Settings > Tabs.             2. The moved rows: Full-Width Recent and Pinned, Show Empty Slots, List view's rows.
--   3. Names: Combined, cards, labels, help lines.     4. Helper Opt-In.
--   5. The toolbar's icon buttons.  6. Travel Mode's List / Icons button.   7. The grid icon.
--   8. The changelog, What's New, the version.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	M.put(0, 2, { id = 2589, name = "Linen Cloth", q = 1, count = 3, class = 7, subclass = 5, price = 13 })
	M.put(0, 3, { id = 6948, name = "Hearthstone", q = 1, count = 1, class = 15, subclass = 0, price = 0 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = o.cdb or { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M
end
local function open(n, M) ToggleAllBags(); M.runTimers(); return n.Window.main end
local function click(M, b, mouse) b:GetScript("OnClick")(b, mouse or "LeftButton"); M.runTimers() end
-- a checkbox's click, as the game makes it: the box flips, then its script runs
local function tick(M, w) w.box:SetChecked(not w.box:GetChecked()); click(M, w.box) end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function top(w) return -(w.points[1][5]) end
local function sorted(t) table.sort(t, function(a, b) return top(a) < top(b) end); return t end
local function rowOf(P, key) for _, pool in ipairs({ "pick", "seg", "check", "step" }) do for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function mores(P) local t = {}; for _, w in ipairs(sorted(shown(P, "more"))) do t[#t + 1] = w.title end; return table.concat(t, " | ") end
local function texts(P) local t = {}; for _, w in ipairs(sorted(shown(P, "text"))) do t[#t + 1] = (w.text.text or ""):gsub("\n", " ") end; return t end
local function hasText(P, s) for _, x in ipairs(texts(P)) do if x == s then return true end end return false end
local function button(P, label) for _, b in ipairs(shown(P, "btn")) do if b.label.text == label then return b end end end
local function cards(r)
	local t = {}
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() then t[#t + 1] = (c.off and "(" or "") .. c.label.text .. (c.off and ")" or "") .. (c.active and "*" or "") end end
	return table.concat(t, "|")
end
local function card(r, label) for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.label.text == label then return c end end end
local function tag(w) return w and w.viewTag and w.viewTag:IsShown() and w.viewTag.view or nil end
local function help(w) return w and w.help and (w.help.text or ""):gsub("\n", " ") or nil end
local function page(P, id, heading) P.moreOpen = {}; P:Open(id, heading); return P end
local HIDDEN = "Your tabs are hidden. Turn them on in Settings > Tabs."
local SHOWN_ROW = "This applies when your tabs are shown."

------------------------------------------------------------------------
-- 1. Settings > Tabs
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { tabStyle = "icons", tabPosition = "left" })
	local V = open(n, M)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	page(P, "sheets"); M.runTimers()
	-- (by design since 2.0.0-beta32, his Option A: Tab Placement is in the Tabs page's folded Placement and Collapsing,
	-- where it stood, before Tabs Remember Their Setup; opened here, as a player opens it)
	P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] = true; P:Refresh(); M.runTimers()   -- (by design since 2.0.0-beta39: the fold is Placement, Collapsing & Hiding)
	local ts, tp, tb, sv = rowOf(P, "tabStyle"), rowOf(P, "tabPosition"), rowOf(P, "tabBottom"), rowOf(P, "sheetViews")
	check(ts and tp and tb and sv, skin .. ": Settings > Tabs has Tab Type, Tab Position, Bottom Tab Placement and Tabs Remember Their View")
	check(ts and tp and tb and sv and top(ts) < top(tp) and top(tp) < top(tb) and top(tb) < top(sv), skin .. ": in that order, the three tab rows first")
	check(#shown(P, "more") == 0 and #shown(P, "head") == 0, skin .. ": all on the page's plain card, no folded card")
	-- (by design since 2.0.0-beta26: Tab Type's fourth card, Icons and Names)
	check(cards(ts) == "Names|Icons and Names|Icons*|No Tabs" and cards(tp) == "Bottom|Left*|Right", skin .. ": the rows as ever: " .. cards(ts) .. " / " .. cards(tp))
	check(texts(P)[1] == "How your tabs look and where they sit. Choose and order each window's tabs in Bag Tabs and Bank Tabs.", skin .. ": its opening line: " .. tostring(texts(P)[1]))
	-- (by design since 2.0.0-beta19, Shweep: "shouldn't that part at bottom of tabs be a callout?": how to change a tab's
	-- icon is the callout Changing a Tab's Icon at the foot of the page; it was the card's last line, "Your tabs show
	-- icons. To change one, click its icon in Bag Tabs or Bank Tabs, or right-click the tab itself.")
	local callout = false
	for _, w in ipairs(P.pools.note or {}) do if w:IsShown() and w.title == "Changing a Tab's Icon" then callout = true end end
	check(callout and hasText(P, "Click a tab's icon in Bag Tabs or Bank Tabs, or right-click the tab itself."), skin .. ": with icons, how to change one")
	for _, x in ipairs(texts(P)) do check(not x:find("Style > Tabs", 1, true) and not x:find("Want icons instead", 1, true), skin .. ": nothing sends you to Style for them: " .. x) end
	check(sv.box:IsEnabled() and help(sv) == "Each tab keeps its own view, sort and sections. The All tab uses the window's.", skin .. ": Tabs Remember Their View live, its line as ever")
	-- names: no line about icons, and none sending you elsewhere
	click(M, card(ts, "Names"))
	check(n.db.tabStyle == "text" and #texts(P) == 1, skin .. ": names on the tabs: only the opening line (" .. #texts(P) .. ")")
	-- No Tabs, picked right here: no notice on this page, the rows below greyed and saying when they apply
	click(M, card(rowOf(P, "tabStyle"), "No Tabs"))
	sv = rowOf(P, "sheetViews")
	check(n.db.tabsHidden == true and not V.tabs:IsShown(), skin .. ": No Tabs picked on the Tabs page hides them")
	check(not hasText(P, HIDDEN) and button(P, "Open Tabs") == nil, skin .. ": no notice on the page that has the switch")
	-- (by design since 2.0.0-beta32, his Option A: Tab Position, none of whose choices can be made, is one line, the
	-- reason its greyed cards gave: what to change)
	check(not sv.box:IsEnabled() and help(sv) == SHOWN_ROW and (help(rowOf(P, "tabPosition")) or ""):gsub("\n", " ") == P.TABS_OFF_WHY, skin .. ": Tabs Remember Their View greyed too, saying when it applies")
	-- the pages under it keep the notice, which now goes to the Tabs page
	for _, sub in ipairs({ "bagsheets", "banksheets", "globalsheets" }) do
		page(P, sub); M.runTimers()
		local b = button(P, "Open Tabs")
		check(texts(P)[1] == HIDDEN and b ~= nil and button(P, "Open Style > Tabs") == nil, skin .. ": " .. sub .. ": the notice, in its new words, with Open Tabs: " .. tostring(texts(P)[1]))
		if b then click(M, b); check(P.page == "sheets" and rowOf(P, "tabStyle") ~= nil, skin .. ": " .. sub .. ": Open Tabs opens the Tabs page, the switch on it") end
	end
	check(n.Popups.TABS_HIDDEN_HINT == "Tabs are hidden right now. Turn them on in Settings > Tabs to see this one.", skin .. ": Save as Tab's hint says Settings > Tabs")
	click(M, card(rowOf(P, "tabStyle"), "Icons"))
	check(n.db.tabsHidden == false and V.tabs:IsShown(), skin .. ": (shown again)")
	-- Style has no Tabs card, and the rows say their page is Tabs (Quick Setup's "later in Settings")
	page(P, "look"); M.runTimers()
	check(more(P, "Tabs") == nil and rowOf(P, "tabStyle") == nil, skin .. ": Style has no Tabs card")
	check(P.RowPage("tabStyle") == "Tabs" and P.RowPage("tabPosition") == "Tabs" and P.RowPage("tabBottom") == "Tabs", skin .. ": the three rows' page is Tabs")
	-- a link to Style's old card names lands on the Tabs page's card
	local ok, y = P:Open("sheets", "Sheet Tabs")
	check(ok and y ~= nil and P.page == "sheets", skin .. ": a link that names Sheet Tabs lands on the Tabs page")
	-- the NEW tags follow the rows
	-- (by design since 2.0.0-beta32, his Option A: the folded Placement and Collapsing, holding Tab Placement, is listed too)
	-- (by design since 2.1.0-beta1: each release's NEW list replaces the last; 2.0's named these rows on the Tabs page, 2.1's does not)
	check(P.NEW.release ~= "2.0" and P.NEW.keys.tabStyle == nil and P.NEW.keys.tabPosition == nil and P.NEW.keys.tabBottom == nil and P.NEW.heads["sheets/Placement, Collapsing & Hiding"] == nil, skin .. ": the rows' NEW tags were 2.0's; 2.4's list does not carry them")   -- (by design since 2.2.0-beta1: each release's NEW list replaces the last; it is 2.2's now)   -- (by design since 2.0.0-beta39, Shweep: "update Placement and Collapsing to Placement, Collapsing & Hiding")   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	-- search finds them under Tabs
	P:SetQuery("tab type"); M.runTimers()
	check(rowOf(P, "tabStyle") ~= nil, skin .. ": searching \"tab type\" finds Tab Type")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. The moved rows
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { splitView = true, compactCategories = false, recentSection = true })
	open(n, M)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	-- Style: its top card and one folded card
	page(P, "look"); M.runTimers()
	check(mores(P) == "Scale, Text Size & Font", skin .. ": Style's one folded card: " .. mores(P))
	local es = rowOf(P, "emptySlots")
	check(es ~= nil and es.text.text == "Show Empty Slots" and tag(es) == "Icons view", skin .. ": Show Empty Slots on Style's top card, tagged Icons view")
	check(es and top(es) > top(rowOf(P, "iconLayout")) and top(es) < top(more(P, "Scale, Text Size & Font")), skin .. ": right under Icons View Layout")
	check(help(es) == "Shows your free bag spaces as empty squares in Icons view, when Sections is set to Combined or By Bag.", skin .. ": its line names the switch: " .. tostring(help(es)))
	check(rowOf(P, "splitViewRecentWide") == nil and rowOf(P, "splitViewPinnedWide") == nil and rowOf(P, "rowHeight") == nil and rowOf(P, "dense") == nil and rowOf(P, "rtext") == nil, skin .. ": none of the moved rows is on Style")
	-- old names of the cards still land
	for _, old in ipairs({ "Size and Text", "Size" }) do
		page(P, "look", old); M.runTimers()
		check(more(P, "Scale, Text Size & Font").open == true and rowOf(P, "scale") ~= nil, skin .. ": a link that says " .. old .. " opens Scale, Text Size & Font")
	end
	-- Dynamic Sections > Recent Items Options
	page(P, "dynamic", "Recent Items Options"); M.runTimers()
	local rw = rowOf(P, "splitViewRecentWide")
	check(rw ~= nil and rw.text.text == "Full-Width Recent" and tag(rw) == "Icons view" and rw.box:IsEnabled(), skin .. ": Full-Width Recent with Recent Items' options, live with Split View")
	check(rw and top(rw) > top(rowOf(P, "recentMax")), skin .. ": after Recent Items Shown")
	check(help(rw) == "Gives Recent Items its own full-width row instead of sharing space with other sections. Works with Split View and Compact View, under Icons View Layout in Settings > Style.", skin .. ": its line: " .. tostring(help(rw)))   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #4)
	check(more(P, "Recent Items Options").summary == "Since login, all shown", skin .. ": the card's line, off: " .. tostring(more(P, "Recent Items Options").summary))
	tick(M, rw)
	check(n.db.splitViewRecentWide == true and more(P, "Recent Items Options").summary == "Since login, all shown, full width", skin .. ": ticked: the setting, and the card's line says it: " .. tostring(more(P, "Recent Items Options").summary))
	-- Sections > Pinned Sections
	page(P, "sections", "Pinned Sections"); M.runTimers()
	local pw = rowOf(P, "splitViewPinnedWide")
	check(pw ~= nil and pw.text.text == "Full-Width Pinned" and tag(pw) == "Icons view" and pw.box:IsEnabled(), skin .. ": Full-Width Pinned on Pinned Sections, live with Split View")
	check(pw and top(pw) > top(rowOf(P, "pinnedHighlight")), skin .. ": after Highlight Pinned Sections")
	check(help(pw) == "Gives each pinned section its own full-width row instead of sharing space with other sections. Works with Split View and Compact View, under Icons View Layout in Settings > Style.", skin .. ": its line: " .. tostring(help(pw)))   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #4)
	check(more(P, "Pinned Sections").summary == "Not highlighted, sharing rows", skin .. ": the card's line: " .. tostring(more(P, "Pinned Sections").summary))
	tick(M, pw)
	check(n.db.splitViewPinnedWide == true and more(P, "Pinned Sections").summary == "Not highlighted, full width", skin .. ": ticked: " .. tostring(more(P, "Pinned Sections").summary))
	-- Full Width: both greyed, keeping their ticks, and the cards' lines leave them out
	n:Set("iconLayout", "full"); M.runTimers()
	page(P, "sections", "Pinned Sections"); M.runTimers()
	pw = rowOf(P, "splitViewPinnedWide")
	check(not pw.box:IsEnabled() and pw.box:GetChecked() == true and more(P, "Pinned Sections").summary == "Not highlighted", skin .. ": Full Width: Full-Width Pinned greyed, its tick kept, the line without it")
	page(P, "dynamic", "Recent Items Options"); M.runTimers()
	rw = rowOf(P, "splitViewRecentWide")
	check(not rw.box:IsEnabled() and rw.box:GetChecked() == true and more(P, "Recent Items Options").summary == "Since login, all shown", skin .. ": and Full-Width Recent likewise")
	-- Recent Items off: its options card, and Full-Width Recent with it, are not there (it applies to nothing then)
	n:Set("recentSection", false); M.runTimers()
	page(P, "dynamic"); M.runTimers()
	check(more(P, "Recent Items Options") == nil, skin .. ": with Recent Items off, its options card is not there")
	-- Columns: the rows first
	page(P, "columns"); M.runTimers()
	local rh, de, rt, im = rowOf(P, "rowHeight"), rowOf(P, "dense"), rowOf(P, "rtext"), rowOf(P, "itemMenuButton")
	check(rh and de and rt and im and rh.text.text == "Row Height" and de.text.text == "Compact Rows" and rt.text.text == "Color Item Names by Rarity", skin .. ": Settings > Columns has List view's three row settings")
	check(rh and de and rt and im and top(rh) < top(de) and top(de) < top(rt) and top(rt) < top(im), skin .. ": the rows first, then Item Menu Button")
	check(texts(P)[1] == "How List view looks: its rows and its columns. Choose and order each window's columns in Bag Columns and Bank Columns.", skin .. ": its opening line: " .. tostring(texts(P)[1]))
	check(#shown(P, "more") == 0, skin .. ": on plain cards")
	local ok, y = P:Open("columns", "List View Rows")
	check(ok and y ~= nil, skin .. ": a link that names List View Rows lands on Columns' Rows")
	P:SetQuery("row height"); M.runTimers()
	check(rowOf(P, "rowHeight") ~= nil, skin .. ": searching \"row height\" finds it")
	P:SetQuery(""); M.runTimers()
	-- they still work from their new places
	page(P, "columns"); M.runTimers()
	tick(M, rowOf(P, "dense"))
	check(n.db.dense == true, skin .. ": Compact Rows ticks from Columns")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Names: Combined, cards, labels, help lines
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { grp = "none" })
	local V = open(n, M)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	-- Combined
	page(P, "sections"); M.runTimers()
	check(cards(rowOf(P, "grp")) == "Combined*|By Section|By Bag", skin .. ": Open with Sections: " .. cards(rowOf(P, "grp")))
	check(P.RowValue("grp") == "Combined", skin .. ": Quick Setup's column says Combined")
	local labels, roomy = {}, true
	for _, b in ipairs(V.grpSegBtns) do
		labels[#labels + 1] = b.label.text
		if b:GetWidth() + 0.5 < b.label:GetStringWidth() + 2 * n.View.SEG_PAD then roomy = false end
	end
	-- (by design since 2.5.0-beta20, Shweep's screenshot on a handheld: each button as wide as its words need, never
	-- narrower than 60, 64, 54; in the test client's letters By Section is wider)
	check(table.concat(labels, " ") == "Combined By Section By Bag" and roomy, skin .. ": the window's switch, each holding its words: " .. table.concat(labels, " "))
	check(n.View.GRP_CHOICES[1][1] == "none" and n.View.GRP_CHOICES[1][2] == "Combined", skin .. ": and its one-button menu in a narrow window")
	V.tools.w = 300; V:LayoutTools()
	check(V.toolsLevel >= 3 and V.btnGrpMenu:IsShown() and V.btnGrpMenu.label.text == "Combined", skin .. ": narrow: the one button names Combined (level " .. tostring(V.toolsLevel) .. ")")
	V.tools.w = nil; V:LayoutTools()
	page(P, "globalsections"); M.runTimers()
	local gg = rowOf(P, "__globalGrp")
	check(gg and cards(gg):gsub("%*", "") == "Combined|By Section", skin .. ": Global Inv Sections: " .. cards(gg))
	P:SetQuery("all"); M.runTimers()
	check(rowOf(P, "grp") ~= nil, skin .. ": searching \"all\" still finds Open with Sections")
	P:SetQuery(""); M.runTimers()
	-- the switch named in help lines
	page(P, "look"); M.runTimers()
	n:Set("iconLayout", "split"); M.runTimers(); page(P, "look"); M.runTimers()
	check(help(rowOf(P, "iconLayout")) == "Sections side by side in two columns. Works when Sections is set to By Section or By Bag and the window is wide enough.", skin .. ": Split View's line: " .. tostring(help(rowOf(P, "iconLayout"))))
	n:Set("iconLayout", "compact"); M.runTimers(); page(P, "look"); M.runTimers()
	check(help(rowOf(P, "iconLayout")) == "Sections share rows, each as wide as its items need. Works when Sections is set to By Section.", skin .. ": Compact View's line")
	page(P, "sections", "Keys & Reagent Bag Slot"); M.runTimers()
	local k, rg = rowOf(P, "keys"), rowOf(P, "reagent")
	check(k.text.text == "Keys in Their Own Section" and help(k) == "Applies when Sections is set to Combined or By Bag. By Section always gives keys their own section.", skin .. ": Keys in Their Own Section: " .. tostring(help(k)))   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #2)
	check(rg.text.text == "Reagent Bag Slot (Sections: Combined)" and help(rg) == "When Sections is set to By Section, this slot's items are sorted by type. By Bag shows each bag as a section.", skin .. ": the Reagent Bag Slot row: " .. tostring(help(rg)))
	page(P, "sections", "Move, Pin and Hide Sections"); M.runTimers()
	check(hasText(P, "Pin shows a section ahead of your other sections, just under Recent. You can also pin one by right-clicking its title. Pins don't apply when Sections is set to By Bag.")
		and hasText(P, "All Items is the list you see when Sections is set to Combined. There, a pinned or dynamic section shows above it or below it by its place in this list."), skin .. ": the order card's lines name the switch")
	local src = slurp("BagSmith/Frames/SettingsPanel.lua")
	local words = {}   -- what Settings says: its quoted strings, not its comments
	for line in src:gmatch("[^\n]+") do
		local code = line:match("^%s*%-%-") and "" or line:gsub("%-%-[^\"]*$", "")   -- (a comment line, or a comment after the code)
		for q in code:gmatch('"([^"]*)"') do words[#words + 1] = q end
	end
	words = table.concat(words, "\n")
	check(src:find('"When Sections is set to Combined, the sections above this one in the list show above All Items, and the ones below it show below. With the other two choices, its place doesn\'t matter."', 1, true) ~= nil   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #3)
		and src:find('When Sections is set to Combined, it sits above or below All Items by its place here."', 1, true) ~= nil, skin .. ": All Items' tip and the Pin column's tip name the switch")
	-- no help line left that names one of the switch's choices bare
	for _, bad in ipairs({ "Sections: All", "(All and By Bag)", "By Bag ignores pins", "Works with By Section", "Not shown in By Section", "With Sections: All" }) do
		check(not words:find(bad, 1, true), skin .. ": no \"" .. bad .. "\" left in what Settings says")
	end
	-- Automations: two cards
	local _, yClean = P:Open("automation", "Cleanup & Junk")
	local _, yOpen = P:Open("automation", "Opening & Closing")
	local _, yOld = P:Open("automation", "Bag Cleanup")
	local _, yAuto = P:Open("automation", "Auto-Open and Auto-Close")
	check(yClean and yOpen and yClean < yOpen and yOld == yClean and yAuto == yOpen, skin .. ": Automations: Cleanup & Junk, then Opening & Closing; the old names land on them")
	page(P, "automation"); M.runTimers()
	local co, ao, cl = rowOf(P, "cleanOnOpen"), rowOf(P, "closeOnLeave"), rowOf(P, "shardKeep")
	check(co and ao and cl and top(co) < top(cl) and yOpen and top(cl) < yOpen and top(ao) > yOpen, skin .. ": cleanup, junk and shards on the first; Open My Bags At and When I Leave on the second")
	-- Windows: names, the setting first
	page(P, "window", "Individual Bag Windows"); M.runTimers()
	check(rowOf(P, "bagCols").text.text == "Icons per Row in Individual Bag Windows" and rowOf(P, "bagScale").text.text == "Scale of Individual Bag Windows" and rowOf(P, "bagMaxH").text.text == "Max Height of Individual Bag Windows",
		skin .. ": the setting first, then what it edits")
	page(P, "window", "Size Limits"); M.runTimers()
	check(more(P, "Width & Height") and more(P, "Width & Height").open == true and rowOf(P, "globalResize").text.text == "Custom Window Size for Global Inventory", skin .. ": Width & Height (a link to Size Limits opens it), with Custom Window Size for Global Inventory")
	page(P, "window", "Opacity and Fading"); M.runTimers()
	check(more(P, "Opacity, Fading & Combat") and more(P, "Opacity, Fading & Combat").open == true and rowOf(P, "combatLock") ~= nil, skin .. ": Opacity, Fading & Combat (a link to its old name opens it)")
	n:Set("sizeMode", "auto"); M.runTimers(); page(P, "window"); M.runTimers()
	check(help(rowOf(P, "sizeMode")) == "Shrinks to fit your items, up to the max size under Width & Height. Dragging the corner sets the max size.", skin .. ": Window Size's line names Width & Height")
	-- Item Icons
	-- (by design since 2.3.0-beta4: Frames and Junk & Unusable Items are At a Glance now, so their old names land there)
	local _, yFrames = P:Open("icons", "Frames")
	local _, yAppear = P:Open("icons", "Appearance")
	local _, yGlance = P:Open("icons", "At a Glance")
	check(yFrames ~= nil and yFrames == yAppear and yFrames == yGlance, skin .. ": a link to Frames or Appearance lands on At a Glance")
	local _, ySize = P:Open("icons", "Size and Dimming"); M.runTimers()
	check(ySize == yGlance and P.page == "icons" and rowOf(P, "__dimJunk") ~= nil, skin .. ": and so does Size and Dimming, with Dim Junk under it")   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. Helper Opt-In
------------------------------------------------------------------------
do
	local function dePage(state)
		local cdb = { version = 1, firstSeen = {}, deOfferDeclined = state.declined or nil }
		local n, M = boot("modern", { deEnabled = state.on or false }, { cdb = cdb })
		_G.IsSpellKnown = function(id) return state.enchanter and id == n.Disenchant.SPELL_ID or false end
		n.Disenchant.offeredThisSession = state.later or nil
		local P = n.SettingsPanel
		P:Show(); M.runTimers()
		P.moreOpen = setmetatable({}, { __index = function() return true end })
		P:ShowPage("dehelper"); M.runTimers()
		return n, M, P
	end
	local n, M, P = dePage({ on = true, enchanter = true })
	check(more(P, "Helper Opt-In") == nil and more(P, "Opt-in") == nil, "the helper on: no offer card (the switch above says it)")
	n, M, P = dePage({ on = true, enchanter = false })
	check(more(P, "Helper Opt-In") == nil, "the helper on, no Enchanting: no card, and nothing says this character opted in")
	n, M, P = dePage({ enchanter = false })
	check(more(P, "Helper Opt-In") == nil, "no Enchanting, never declined: no card (nothing is offered)")
	n, M, P = dePage({ enchanter = true })
	local m = more(P, "Helper Opt-In")
	check(m and m.summary == "Offered when you open your bags" and hasText(P, "This character has Enchanting, so BagSmith offers the helper the next time you open your bags. Or turn it on above."), "an enchanter not yet offered: " .. tostring(m and m.summary))
	check(button(P, "Ask Again") == nil and n.Disenchant:OfferDue() == true, "(no Ask Again; the offer is due)")
	n, M, P = dePage({ enchanter = true, later = true })
	m = more(P, "Helper Opt-In")
	check(m and m.summary == "Offered at your next login" and hasText(P, "This character has Enchanting, so BagSmith offers the helper again the next time you log in. Or turn it on above."), "Ask Later this session: at the next login: " .. tostring(m and m.summary))
	n, M, P = dePage({ enchanter = true, declined = true, later = true })
	m = more(P, "Helper Opt-In")
	check(m and m.summary == "You chose Don't Ask Again" and hasText(P, "This character chose Don't Ask Again when BagSmith offered the helper. Ask Again brings the offer back the next time you open your bags, or turn it on above."), "Don't Ask Again: " .. tostring(m and m.summary))
	local b = button(P, "Ask Again")
	check(b ~= nil, "with Ask Again")
	click(M, b)
	check(n.cdb.deOfferDeclined == nil and n.Disenchant.offeredThisSession == nil and n.Disenchant:OfferDue() == true, "Ask Again: the offer is due at the next bag open, even when Don't Ask Again was chosen this session")
	m = more(P, "Helper Opt-In")
	check(m and m.summary == "Offered when you open your bags", "and the card says so: " .. tostring(m and m.summary))
	n, M, P = dePage({ enchanter = false, declined = true })
	check(more(P, "Helper Opt-In") ~= nil and button(P, "Ask Again") ~= nil, "declined on a character that has since dropped Enchanting: the card is there to take it back")
	local ok, y = P:Open("dehelper", "Opt-in")
	check(ok and y ~= nil, "a link that names Opt-in lands on Helper Opt-In")
	_G.IsSpellKnown = nil
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The toolbar's icon buttons
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { view = "list", mergeStacks = false })
	local V = open(n, M)
	V:LayoutTools()
	local inTools = {}
	for _, it in ipairs(V.toolItems) do inTools[it.frame] = true end
	check(V.toolsLevel == 0, skin .. ": (a wide window: the toolbar's full form)")
	check(V.btnMergeIcon:IsShown() and V.btnViewIcon:IsShown() and not V.btnMerge:IsShown() and not inTools[V.btnMerge], skin .. ": Merge Stacks and List / Icons are their icon buttons at full width; the worded Merge Stacks is not drawn")
	check(#V.segBoxes == 1 and V.viewSegBtns == nil, skin .. ": the worded List / Icons switch is gone: one switch left, Sections")
	local labels = {}
	for _, it in ipairs(V.toolItems) do if it.isLabel then labels[#labels + 1] = it.frame.text end end
	check(table.concat(labels, ",") == "Sections", skin .. ": and its View label with it: " .. table.concat(labels, ","))
	-- the view button: last, at the row's right end; merge after Sort
	local function leftOf(f) return f.points[1][4] end
	check(leftOf(V.btnViewIcon) + V.btnViewIcon:GetWidth() == V.tools:GetWidth(), skin .. ": List / Icons at the row's right end")
	check(leftOf(V.btnMergeIcon) > leftOf(V.btnSort) and leftOf(V.btnMergeIcon) < leftOf(V.btnViewIcon), skin .. ": Merge Stacks after Sort")
	check(V.btnViewIcon.tex.texture == "Interface\\AddOns\\BagSmith\\Media\\ui-list.tga" and V.btnViewIcon.tip == "List View" and V.btnViewIcon.tipSub() == "Click to switch to Icons", skin .. ": in List view: the list icon")
	click(M, V.btnViewIcon)
	check(n.db.view == "icons" and V.btnViewIcon.tex.texture == "Interface\\AddOns\\BagSmith\\Media\\ui-grid.tga" and V.btnViewIcon.tip == "Icons View" and V.btnViewIcon.tipSub() == "Click to switch to List", skin .. ": a click: Icons view, and the grid icon")
	check(not V.header:IsShown(), skin .. ": the bags are drawn in Icons view at once (no List view header)")
	click(M, V.btnViewIcon)
	check(n.db.view == "list" and V.header:IsShown(), skin .. ": a click again: List view, drawn with its header")
	check(not V.btnMergeIcon.active, skin .. ": Merge Stacks off: its button unlit")
	click(M, V.btnMergeIcon)
	-- (by design since 2.0.0-beta21, Shweep: "seems odd that merge is the only one that changes color of those 3": Merge
	-- Stacks never lights; its picture says on (two boxes overlapping) or off (side by side), as its neighbours' do)
	check(n.db.mergeStacks == true and not V.btnMergeIcon.active and V.btnMergeIcon.tex.texture:find("ui%-merge%.tga") and V.btnMergeIcon.tipSub() == "On: each item shows once, with its total count", skin .. ": a click: Merge Stacks on, its button shows the overlapping boxes (not lit since beta21)")
	click(M, V.btnMergeIcon)
	check(n.db.mergeStacks == false and not V.btnMergeIcon.active, skin .. ": and off")
	-- Global Inventory greys both, saying why
	V:SetGlobal(true); M.runTimers()
	check(V.btnMergeIcon.offReason ~= nil and V.btnViewIcon.offReason ~= nil, skin .. ": in Global Inventory both are greyed, with their reasons")
	V:SetGlobal(false); M.runTimers()
	-- the room it frees: the full toolbar is narrower than it was with the words (Sections, Sort, Merge Stacks, View)
	local full = V:ToolsTotal(0)
	-- (in the test client's letters: Sections and its label 248, the arrows 24, Sort 104, the two buttons 52; with the
	-- words, Merge Stacks 104 and View with its label 148 took the place of the two buttons: 600 in all)
	-- (by design since 2.0.0-beta19, Shweep: "option B" and, for Classic, "yes" to square collapse arrows: the arrows are
	-- 26 wide in Classic, as the square buttons beside them, and sit 4 from Merge Stacks where they sat 10 from Sort:
	-- 436 in Classic, 432 in Modern)
	check(full <= 444, skin .. ": the full toolbar needs " .. full .. ", where it needed 600 with the words")   -- (by design since 2.5.0-beta20: the Sections switch holds its words, By Section 4 wider in the test client's letters)
	-- narrowing: the two icon buttons stay at every step
	for _, w in ipairs({ 360, 300, 240 }) do
		V.tools.w = w; V:LayoutTools()
		check(V.btnMergeIcon:IsShown() and V.btnViewIcon:IsShown() and not V.btnMerge:IsShown(), skin .. ": at " .. w .. " (level " .. V.toolsLevel .. "): both icon buttons, never the words")
	end
	V.tools.w = nil; V:LayoutTools()
	-- the Classic skin dresses them as its square buttons
	if skin == "classic" then
		check(V.btnMergeIcon.squareBg and V.btnMergeIcon.squareOn and V.btnViewIcon.squareBg and V.btnViewIcon.squareOn, skin .. ": dressed as Classic's square buttons")
	end
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. Travel Mode's List / Icons button
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { view = "list" })
	local V = open(n, M)
	local T, B = V.btnLanesTravel, V.btnViewTravel
	check(B ~= nil and not B:IsShown(), skin .. ": out of Travel Mode, its List / Icons button is not shown")
	n:ToggleTravel(); M.runTimers()
	check(V:TravelOn() and B:IsShown(), skin .. ": in Travel Mode it is")
	local p = B.points[1]
	check(p[1] == "RIGHT" and p[2] == V.btnClean and p[3] == "LEFT", skin .. ": just before the broom")
	local q = T.points[1]
	check(q[1] == "RIGHT" and q[2] == B and q[3] == "LEFT", skin .. ": the collapse arrows before it: the arrows, then List / Icons, then the broom")
	check(B.tex.texture == "Interface\\AddOns\\BagSmith\\Media\\ui-list.tga" and B.tip == "List View" and B.tipSub() == "Click to switch to Icons", skin .. ": in List view: the list icon, as on the toolbar")
	click(M, B)
	check(n.db.view == "icons" and B.tex.texture == "Interface\\AddOns\\BagSmith\\Media\\ui-grid.tga" and V.btnViewIcon.tex.texture == B.tex.texture, skin .. ": a click: Icons view; both buttons show the grid")
	check(not V.header:IsShown(), skin .. ": the bags are drawn in Icons view at once")
	click(M, B)
	check(n.db.view == "list" and V.header:IsShown(), skin .. ": and back, drawn in List view")
	check(V.btnMergeIcon:IsVisible() == false, skin .. ": no Merge Stacks button in Travel Mode")
	-- the search box ends at the arrows when they show, else at this button
	local function searchEnd() for i = 1, #V.search.points do local pt = V.search.points[i]; if pt[1] == "RIGHT" then return pt[2] end end end
	if not V.searchFolded then
		check(searchEnd() == (T:IsShown() and T or B), skin .. ": the search box ends at the arrows, or at List / Icons without them")
		T:Hide(); V:PlaceSearch()
		check(searchEnd() == B, skin .. ": without the arrows, at List / Icons")
		T:Show(); V:PlaceSearch()
	end
	-- the title row counts it: what sits right of the search is the button's width further from the row's right end
	local FR = n.View.FromRight
	check(FR(B, V.title) - FR(V.btnClean, V.title) == B:GetWidth() + 2, skin .. ": the title row gives it its width and its gap (" .. tostring(FR(B, V.title) - FR(V.btnClean, V.title)) .. ")")
	V:LayoutTitleRow()
	check(T:IsShown() and V.titleFit and V.titleFit.right == FR(T, V.title), skin .. ": with the arrows, the title row ends at the arrows (" .. tostring(V.titleFit and V.titleFit.right) .. ")")
	-- Classic dresses it as the arrows are dressed
	if skin == "classic" then
		check(B.squareBg and B.squareOn and T.squareBg and T.squareOn and B:GetWidth() == T:GetWidth(), skin .. ": dressed as the arrows are, Classic's square button")
	end
	n:ToggleTravel(); M.runTimers()
	check(not B:IsShown(), skin .. ": out of Travel Mode again, gone")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
-- With no sections to collapse (Sections: Combined, no Recent Items, nothing pinned), the arrows are not shown, and the
-- List / Icons button still is: the search box and the title row end at it.
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { view = "list", grp = "none", recentSection = false })
	local V = open(n, M)
	local T, B = V.btnLanesTravel, V.btnViewTravel
	n:ToggleTravel(); M.runTimers()
	local FR = n.View.FromRight
	check(#(V.laneIds or {}) == 0 and not T:IsShown() and B:IsShown(), skin .. ": no sections: no arrows, and the List / Icons button shows")
	local function searchEnd() for i = 1, #V.search.points do local pt = V.search.points[i]; if pt[1] == "RIGHT" then return pt[2] end end end
	check(V.searchFolded or searchEnd() == B, skin .. ": the search box ends at it")
	V:LayoutTitleRow()
	check(V.titleFit and V.titleFit.right == FR(B, V.title) and FR(B, V.title) > FR(V.btnClean, V.title), skin .. ": the title row ends at it, not at the broom (" .. tostring(V.titleFit and V.titleFit.right) .. ")")
	click(M, B)
	check(n.db.view == "icons" and not V.header:IsShown(), skin .. ": its click works here too")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 7. The grid icon
------------------------------------------------------------------------
do
	local TGA = require("tga")
	local g = TGA.load("BagSmith/Media/ui-grid.tga")
	check(g and g.w == 64 and g.h == 64 and g.bpp == 32, "ui-grid.tga: 64 by 64, 32 bits, as the other icons")
	local function alpha(x, y) local i = (y * 64 + x) * 4; return g.pixels:byte(i + 4) end
	if g then
		local filled = alpha(16, 16) == 255 and alpha(47, 16) == 255 and alpha(16, 47) == 255 and alpha(47, 47) == 255
		check(filled, "four filled squares (their middles solid)")
		check(alpha(32, 32) == 0 and alpha(32, 16) == 0 and alpha(16, 32) == 0 and alpha(0, 0) == 0, "with gaps between them and clear corners")
		local w = 0
		for x = 0, 63 do if alpha(x, 16) > 128 then w = w + 1 end end
		check(w >= 40 and w <= 52, "the two squares across fill about two thirds of the width (" .. w .. ")")
	end
end

------------------------------------------------------------------------
-- 8. Old names, in a link and in a search
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, {})
	local V = open(n, M)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	-- a link to a heading that left Style lands where it went, whatever its case; a heading still on Style stays
	for _, it in ipairs({ { "Tabs", "sheets" }, { "tabs", "sheets" }, { "Sheet Tabs", "sheets" }, { "SHEET TABS", "sheets" }, { "List View Rows", "columns" }, { "Scale, Text Size & Font", "look" }, { "Size and Text", "look" } }) do
		P.moreOpen = {}
		local ok, y = P:Open("look", it[1])
		check(ok and y ~= nil and P.page == it[2], skin .. ": a link to Style > " .. it[1] .. " lands on " .. it[2] .. " (" .. tostring(P.page) .. ")")
	end
	local pages = 0
	for _ in pairs(n.SettingsPanel.MOVED) do pages = pages + 1 end
	-- (by design since 2.3.0-beta4: Item Icons' too, to its two pages, Corners & Marks and Special Bags)
	check(n.SettingsPanel.MOVED.look and n.SettingsPanel.MOVED.icons and pages == 2, skin .. ": only Style's and Item Icons' headings moved")
	-- a search by a card's old name finds the card under its new name, with its settings
	local function heads() local t = {}; for _, w in ipairs(sorted(shown(P, "head"))) do t[#t + 1] = w.text.text end; return "," .. table.concat(t, ",") .. "," end
	for _, it in ipairs({
		{ "size and text", "Scale, Text Size & Font", "scale" },
		{ "appearance", "At a Glance", "border" },   -- (by design since 2.3.0-beta4: the card was Frames; its rows are under At a Glance)
		{ "size and dimming", "At a Glance", "__dimJunk" },   -- (by design since 2.3.0-beta4: and Junk & Unusable Items' too)   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
		{ "bag cleanup", "Cleanup & Junk", "cleanOnOpen" },
		{ "auto-close", "Opening & Closing", "closeOnLeave" },
		{ "size limits", "Width & Height", "fixW" },
		{ "opacity and fading", "Opacity, Fading & Combat", "combatLock" },
		{ "list view rows", "Rows", "rowHeight" },
	}) do
		P:SetQuery(it[1]); M.runTimers()
		check(heads():find("," .. it[2] .. ",", 1, true) ~= nil and rowOf(P, it[3]) ~= nil, skin .. ": searching \"" .. it[1] .. "\" finds " .. it[2] .. ", with " .. it[3] .. " (headings: " .. heads() .. ")")
	end
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 9. The changelog, What's New, the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local sec = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = sec:gsub("\n  ", " ")
	local WANT = "\n*Heads up:*\n"
		.. "- *Restart the game fully after updating, not just /reload. 2.0 adds files.*\n"
		.. "- *Sell Junk: if you told the game to have Sell Junk ignore a bag, BagSmith's junk selling now leaves that bag alone too.*\n"
		.. "- *Sections: All is now called Combined, so it isn't mixed up with the All tab.*\n"
		.. "- *With Sections set to Combined and Split View or Compact View, pinned sections now share rows. Turn on Full-Width Pinned in Settings > Sections > Pinned Sections to give each a row of its own again.*\n"
		-- (by design since 2.0.0-beta26: a fifth line, the new look of tabs with names, shown to Shweep)
		.. "- *Tabs with names now look like icon tabs. In the Classic skin, that's the tabs of the Professions window.*\n"
		.. "\nNew:\n"
	check(flat:sub(1, #WANT) == WANT, "the Heads up list: the rename, and where Full-Width Pinned is now")
	check(flat:find("\n- The Sections choice All is called Combined, so it isn't mixed up with the All tab.\n", 1, true) ~= nil, "Changed: Combined")
	-- (by design since 2.0.0-beta19, Shweep: "option B" and Merge Stacks' two icons: the entry says where the buttons are
	-- and what Merge Stacks shows; it was "... are icon buttons now. Travel Mode has the List and Icons button too,
	-- beside the collapse arrows.")
	check(flat:find("\n- Merge Stacks and the List and Icons switch at the top of your bags are icon buttons now, at the right end of the row with the collapse arrows. Merge Stacks shows two boxes side by side when it's off and overlapping when it's on. Travel Mode has the List and Icons button too, beside the collapse arrows.\n", 1, true) ~= nil, "Changed: the icon buttons")
	check(flat:find("Full-Width Pinned is there too, and Full-Width Recent is with Recent Items' options on Dynamic Sections.", 1, true) ~= nil, "Changed: where the full-width switches are")
	check(flat:find("- Full-Width Pinned works with Sections set to Combined too.", 1, true) ~= nil, "Fixed: Full-Width Pinned's entry names the switch")
	check(flat:find("in Settings > Tabs, set Tab Type to Icons", 1, true) ~= nil and flat:find("Settings > Tabs > Tab Position", 1, true) ~= nil and flat:find("Tab Placement (Settings > Tabs > Placement, Collapsing & Hiding)", 1, true) ~= nil, "the three tab entries say Settings > Tabs")   -- (by design since 2.0.0-beta32: Tab Placement in the folded Placement and Collapsing)   -- (by design since 2.0.0-beta26: Tab Placement, for every side; it was Bottom Tab Placement)   -- (by design since 2.0.0-beta39: the fold's new name)
	check(not flat:find("Style > Tabs", 1, true) and not flat:find("In All with", 1, true) and not flat:find("a By Bag section", 1, true), "nothing left that says Style > Tabs, \"In All\", or a bare By Bag section")
	local body = "\n" .. sec .. "\n"
	local cHeads, cNew, cChanged, cFixed = body:find("\n*Heads up:*\n", 1, true), body:find("\nNew:\n", 1, true), body:find("\nChanged:\n", 1, true), body:find("\nFixed:\n", 1, true)
	local function count(from, to) return select(2, body:sub(from, to):gsub("\n%- ", "")) end
	local nH, nN, nC, nF = count(cHeads, cNew), count(cNew, cChanged), count(cChanged, cFixed), count(cFixed, #body)
	local long, dash = false, false
	for line in sec:gmatch("[^\n]+") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry, the beta23 re-audit's BS23-03: four fixed, 32)
	-- (by design since 2.0.0-beta26: a fifth Heads up line, the new look of tabs with names, Shweep: "the new tabs we have for icons, I want to use that with names"; 37 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: sixteen new, sixteen changed)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time)
	check(nH == 5 and nN == 21 and nC == 16 and nF == 4 and not long and not dash, "five heads up, then twenty-one new, sixteen changed, four fixed: 39 entries; no long line, no dashes (" .. nH .. ", " .. nN .. ", " .. nC .. ", " .. nF .. ")")
	local wn = slurp("BagSmith/Frames/WhatsNew.lua")
	-- (by design since 2.0.0-beta26: "set Tab Type to Icons, or Icons and Names, in Settings > Tabs")
	check(wn:find("set Tab Type to Icons, or Icons and Names, in Settings > Tabs. Right-click any tab to choose its icon.", 1, true) ~= nil and wn:find("a bag window's icon or a bag's section (Sections: By Bag) to set it.", 1, true) ~= nil, "What's New's 2.0 card: Settings > Tabs, and the switch named")
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\r\n]+)")
	local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
	final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
	check((beta and beta >= 18) or final, "the TOC is at 2.0.0-beta18 or later (the exact version is pinned in tests/run.lua)")
end
