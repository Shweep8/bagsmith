-- ======== 2.0.0-beta16 (Shweep, 1 Dec) ========
-- What came back from players on the beta, and his own notes on beta15:
--   * No Tabs. "a player wants an option to have no tabs (hide tabs) - meaning it is just the all tab and no \"+\" tab
--     either - we'll want to make sure there is a disclaimer in the tabs part of settings that they are hidden in
--     Style > Tabs and need to be turned on - if a player goes into any area of Tabs (or its sub settings) under
--     Organize". Settled with him: "yes a third skeleton" (a third picture on Tab Type); "Gear Sets and Bank would
--     still \"open\" if their icons are clicked in header"; of Global Inventory, "it could not hurt to just listen to
--     the setting and hide the tabs if the profile is set to hide them"; the notice "only when it makes sense to
--     show"; Save as Tab "stays available while tabs are hidden; the saved tab waits until tabs are shown. (but has a
--     warning that tabs are set to hidden currently - if applicable)"; and "tab position should be disabled when set
--     to no tabs".
--   * Full-Width Pinned in All. A player's report: "Full Width Pinned, when unchecked pinned sections are still full
--     width if set to Split View or Compact View"; the player "has it in All tab and set to All". In All the two
--     layouts arranged nothing, so the switch looked live and did nothing. Of the two ways offered, the first "was
--     the right call": with it off, pinned sections there share rows with each other; All Items keeps the full width.
--   * "also can we rename \"Along the bottom\"": Bottom Tab Placement ("#1" of the names offered).
--   * "\"anytime\" not \"any time\" for What's New", and "yes fix \"anytime\" everywhere".
--
--   1. No Tabs in the windows: the bags, the bank, Global Inventory.
--   2. No Tabs in Settings: the third picture, the two rows it greys, the card's line.
--   3. The notice on the Tabs pages, and the Filter panel's line.
--   4. Quick Setup.
--   5. Full-Width Pinned in All.
--   6. Bottom Tab Placement; anytime.
--   7. The changelog and the version.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } }
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	if o.stock then o.stock(M) end
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M
end
local function open(n, M) ToggleAllBags(); M.runTimers(); return n.Window.main end
local function click(M, b, mouse) b:GetScript("OnClick")(b, mouse or "LeftButton"); M.runTimers() end
-- where a window's list ends: at its tab bar (the tabs are inside the window under it) or at its footer
local function listEnds(V)
	for i = 1, V.scroll:GetNumPoints() do
		local pt, rel = V.scroll:GetPoint(i)
		if pt == "BOTTOMRIGHT" then return (rel == V.tabs and "tabs") or (rel == V.footer and "footer") or "?" end
	end
end
-- the tabs a window draws, by name ("" when its bar is not drawn at all)
local function tabsOf(V)
	if not V.tabs:IsShown() then return "" end
	local t = {}
	for _, b in ipairs(V.tabButtons or {}) do if b:IsShown() and b.sheet then t[#t + 1] = b.sheet end end
	return table.concat(t, " ")
end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function rowOf(P, key) for _, pool in ipairs({ "pick", "seg", "check" }) do for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
-- a picture row's cards as words: the one in use starred, a greyed one in brackets
local function cards(r)
	local t = {}
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() then t[#t + 1] = (c.off and "(" or "") .. c.label.text .. (c.off and ")" or "") .. (c.active and "*" or "") end end
	return table.concat(t, "|")
end
local function card(r, label) for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.label.text == label then return c end end end
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = (w.text.text or ""):gsub("\n", " ") end; return t end
local function hasText(P, s) for _, x in ipairs(texts(P)) do if x == s then return true end end return false end
local function button(P, label) for _, b in ipairs(shown(P, "btn")) do if b.label.text == label then return b end end end
-- (by design since 2.0.0-beta18, Shweep: the tab rows "to the primary setting page for Tabs and put it at top of that page as
-- the primary settings": the notice says Settings > Tabs and its button is Open Tabs; the Tabs page itself, which has the
-- switch, has no notice. They said Style > Tabs and Open Style > Tabs, on all four pages.)
local HIDDEN = "Your tabs are hidden. Turn them on in Settings > Tabs."

------------------------------------------------------------------------
-- 1. No Tabs in the windows
------------------------------------------------------------------------
for _, case in ipairs({
	{ "modern", { tabStyle = "icons", tabPosition = "left" }, "left", "footer" },
	{ "classic", { tabStyle = "icons", tabPosition = "right" }, "right", "footer" },
	{ "modern", { tabStyle = "text", tabPosition = "bottom" }, nil, "tabs" },
	{ "classic", { tabStyle = "text", tabPosition = "bottom" }, nil, "footer" },
	{ "modern", { tabStyle = "icons", tabPosition = "bottom", tabBottom = "below" }, nil, "footer" },
}) do
	local skin, prof, side, ends = case[1], case[2], case[3], case[4]
	local S = skin .. ", " .. prof.tabStyle .. " " .. prof.tabPosition .. (prof.tabBottom and (" " .. prof.tabBottom) or "") .. ": "
	prof.sheets = SHEETS
	local n, M = boot(skin, prof)
	n.GearSets.Available = function() return true end   -- (gear sets on this client: the tab and the header's button)
	local V = open(n, M)
	local View = getmetatable(V).__index
	check(V.tabs:IsShown() and tabsOf(V):find("^All Gear") ~= nil and V.tabsSide == side and listEnds(V) == ends and not n.db.tabsHidden, S .. "(setup) the tabs as they come: " .. tabsOf(V))
	local had, past = tabsOf(V), V:TabsPast(side or "left")
	-- on a tab of the player's own, which brings its filters
	V:SetSheet("Cloth"); M.runTimers()
	check(V.st.sheet == "Cloth" and V.st.filters.text == "cloth", S .. "(setup) on a tab of the player's own, with its filters")
	-- No Tabs
	n:Set("tabStyle", "none"); M.runTimers()
	check(n.db.tabsHidden == true and n.db.tabStyle == prof.tabStyle and n.db.tabPosition == prof.tabPosition, S .. "No Tabs is a switch of its own: the type and the place the tabs had are kept")
	check(not V.tabs:IsShown() and tabsOf(V) == "" and V.tabsGone == true, S .. "the bags draw no tab bar at all")
	check(not (V.tabAdd and V.tabAdd:IsVisible()) and not (V.tabEdit and V.tabEdit:IsVisible()) and not (V.tabMore and V.tabMore:IsVisible()) and not (V.tabMoreI and V.tabMoreI:IsVisible()) and not (V.tabShelf and V.tabShelf:IsVisible()),
		S .. "no plus, no pencil, no more, and no shelf of tabs outside the window")
	check(listEnds(V) == "footer" and V.tabsOut == true, S .. "the list ends at the footer: nothing is left empty where the tabs were")
	check(V.tabsSide == nil and V:TabsPast("left") == 0 and V:TabsPast("right") == 0 and View.TabSide() == nil and V.tabsClamp == nil, S .. "nothing stands past the window's edge, so nothing that opens beside it keeps clear")
	check(V.st.sheet == "All" and (V.st.filters.text or "") == "", S .. "the window goes to All, and the tab's filters go with the tab")
	-- the header's two buttons still open their views, and a second click is the way back
	click(M, V.btnBank)
	check(V.st.sheet == "Bank" and not V.tabs:IsShown(), S .. "the header's Bank button still opens the bank's view")
	click(M, V.btnBank)
	check(V.st.sheet == "All", S .. "and a second click is the way back to All")
	check(V.btnGearSets:IsShown(), S .. "(setup) gear sets on this client: the header has its Gear Sets button")
	click(M, V.btnGearSets)
	check(V.st.sheet == "GearSets" and not V.tabs:IsShown(), S .. "the header's Gear Sets button still opens that view")
	click(M, V.btnGearSets)
	check(V.st.sheet == "All", S .. "and back")
	-- the tabs hidden while the window is on one of those two views: it stays there (they can still be reached)
	n:Set("tabStyle", prof.tabStyle); M.runTimers()
	V:SetSheet("Bank"); M.runTimers()
	n:Set("tabStyle", "none"); M.runTimers()
	check(V.st.sheet == "Bank" and not V.tabs:IsShown(), S .. "hidden while on the Bank view: it stays on it")
	n:Set("tabStyle", prof.tabStyle); M.runTimers()
	V:SetSheet("GearSets"); M.runTimers()
	n:Set("tabStyle", "none"); M.runTimers()
	check(V.st.sheet == "GearSets" and not V.tabs:IsShown(), S .. "hidden while on the Gear Sets view: it stays on it")
	click(M, V.btnGearSets)
	check(V.st.sheet == "All", S .. "(and its button is the way back)")
	-- a refresh, the bags closed and opened: still none
	n:RefreshViews(true); M.runTimers()
	n.Window:Hide(); if n.OnMainHidden then n:OnMainHidden() end; M.runTimers()
	ToggleAllBags(); M.runTimers()
	check(not V.tabs:IsShown() and listEnds(V) == "footer", S .. "closed and opened again: still no tabs")
	-- the other skin, and back
	local other = skin == "modern" and "classic" or "modern"
	n:Set("skin", other); M.runTimers(); n:RefreshViews(true); M.runTimers()
	check(not V.tabs:IsShown() and listEnds(V) == "footer" and V.tabsSide == nil, S .. "in the other skin: still none")
	n:Set("skin", skin); M.runTimers(); n:RefreshViews(true); M.runTimers()
	-- shown again, by picking the type they had: exactly what was there
	n:Set("tabStyle", prof.tabStyle); M.runTimers()
	check(n.db.tabsHidden == false and V.tabs:IsShown() and tabsOf(V) == had and V.tabsSide == side and listEnds(V) == ends and V:TabsPast(side or "left") == past and not V.tabsGone,
		S .. "shown again: the same tabs, in the same place: " .. tabsOf(V))
	V:SetSheet("Gear"); M.runTimers()
	n:Set("dense", not n.db.dense); M.runTimers()
	n:Fire("SETTINGS_CHANGED"); M.runTimers()
	check(V.st.sheet == "Gear", S .. "with the tabs shown, a window keeps its tab whatever setting changes, and when a profile is put in place")
	check((n.errors or 0) == 0, S .. "no errors")
end
-- the bank's window, Global Inventory, a login with the tabs hidden
do
	local n, M = boot("modern", { tabStyle = "icons", tabPosition = "left", tabsHidden = true, sheets = SHEETS })
	local V = open(n, M)
	check(n.db.tabsHidden == true and not V.tabs:IsShown() and listEnds(V) == "footer" and V.tabsSide == nil, "saved with the tabs hidden: none at login, and nothing down the left")
	-- the bank
	M.bags[-1] = {}; M.sizes[-1] = 28
	M.put(-1, 1, { id = 25, name = "Linen Cloth", q = 1, count = 9, class = 7, subclass = 5, price = 13 })
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	local B = n.Window.bank
	check(B:IsShown() and not B.tabs:IsShown() and tabsOf(B) == "" and listEnds(B) == "footer" and B.st.sheet == "All", "the bank's window has no tabs either, and shows All")
	-- Global Inventory follows the same choice
	V:SetGlobal(true); M.runTimers()
	check(n.ui.global and not V.tabs:IsShown() and tabsOf(V) == "", "Global Inventory has no tabs either")
	click(M, V.btnBank)
	check(V.st.sheet == "Bank", "and its banks are still a click on the header's Bank button away")
	click(M, V.btnBank)
	V:SetGlobal(false); M.runTimers()
	-- shown again: all three
	n:Set("tabStyle", "icons"); M.runTimers()
	check(V.tabs:IsShown() and V.tabsSide == "left" and B.tabs:IsShown() and tabsOf(B):find("^All") ~= nil, "shown again: the bags' and the bank's tabs are back, down the left")
	V:SetGlobal(true); M.runTimers()
	check(V.tabs:IsShown() and tabsOf(V):find("Bank", 1, true) ~= nil, "and Global Inventory's")
	V:SetGlobal(false); M.runTimers()
	-- the bank on one of its own tabs when the tabs are hidden: it goes to All too
	B:SetSheet("Gear"); M.runTimers()
	check(B.st.sheet == "Gear", "(setup) the bank on its Gear tab")
	n:Set("tabStyle", "none"); M.runTimers()
	check(B.st.sheet == "All" and not B.tabs:IsShown(), "hidden: the bank goes to All (it has no header buttons for anything else)")
	-- picking the other type while hidden shows the tabs as that type
	n:Set("tabStyle", "text"); M.runTimers()
	-- (by design since 2.0.0-beta26: names stand on a side too, so they are shown on the left, where the tabs were; until
	-- then names went along the bottom)
	check(n.db.tabsHidden == false and n.db.tabStyle == "text" and n.db.tabPosition == "left" and V.tabs:IsShown() and V.tabsSide == "left", "Names picked while hidden: the tabs are shown, as names on the left")
	check((n.errors or 0) == 0, "no errors")
	-- a profile saved with the tabs hidden keeps its choice through a logout
	n:Set("tabStyle", "none"); M.runTimers()
	M.fire("PLAYER_LOGOUT")
	check(_G.BagSmithDB.profiles.Default.tabsHidden == true and _G.BagSmithDB.profiles.Default.tabStyle == "text", "(saved so)")
	-- a profile that says nothing of it shows its tabs, and so does someone new
	local n2 = boot("modern", {})
	check(n2.db.tabsHidden == false and n2.DEFAULTS.tabsHidden == false, "a profile that says nothing of it shows its tabs: hiding them is never the default")
	-- a window found on a tab it cannot reach when a profile is put in place goes to All
	local n3, M3 = boot("modern", { sheets = SHEETS })
	local V3 = open(n3, M3)
	V3:SetSheet("Cloth"); M3.runTimers()
	n3.db.tabsHidden = true
	n3:Fire("SETTINGS_CHANGED"); M3.runTimers()
	check(V3.st.sheet == "All" and (V3.st.filters.text or "") == "" and not V3.tabs:IsShown(), "a profile put in place with the tabs hidden: a window on a tab of its own goes to All")
end

------------------------------------------------------------------------
-- 2. No Tabs in Settings
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { tabStyle = "icons", tabPosition = "left" })
	local V = open(n, M)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	P:Open("look", "Tabs"); M.runTimers()
	-- (by design since 2.0.0-beta32, his Option A: Tab Placement is in the Tabs page's folded Placement and Collapsing;
	-- opened here, as a player opens it)
	P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] = true; P:Refresh(); M.runTimers()   -- (by design since 2.0.0-beta39: the fold is Placement, Collapsing & Hiding)
	local r = rowOf(P, "tabStyle")
	-- (by design since 2.0.0-beta26: a fourth, Icons and Names, before Icons; here and below)
	check(r ~= nil and r.text.text == "Tab Type" and cards(r) == "Names|Icons and Names|Icons*|No Tabs", skin .. ": Tab Type has a third picture, No Tabs: " .. cards(r))
	local none = card(r, "No Tabs")
	check(none ~= nil and (none.drawn or 0) > 5 and none.value == "none", skin .. ": with a drawing of its own")
	check(card(r, "Names"):GetWidth() == none:GetWidth() and none.points[1][#none.points[1] - 1] > card(r, "Icons").points[1][#card(r, "Icons").points[1] - 1], skin .. ": (four cards of one width, No Tabs last)")
	-- (by design since 2.0.0-beta26: Tab Placement on a side, outside in use and inside greyed for now)
	-- (by design since 2.0.0-beta28, Shweep: "I like the one setting idea": Inside can be chosen on a side too)
	check(cards(rowOf(P, "tabPosition")) == "Bottom|Left*|Right" and cards(rowOf(P, "tabBottom")) == "Outside the Window*|Inside the Window", skin .. ": (setup) Tab Position live, Tab Placement on a side")
	check(P.page == "sheets" and more(P, "Tabs") == nil, skin .. ": (setup) a link to Style's Tabs lands on the Tabs page, its rows on its plain card (by design since 2.0.0-beta18)")
	-- picked
	click(M, none)
	r = rowOf(P, "tabStyle")
	check(n.db.tabsHidden == true and n.db.tabStyle == "icons" and n.db.tabPosition == "left" and cards(r) == "Names|Icons and Names|Icons|No Tabs*", skin .. ": picked: " .. cards(r))
	check(not V.tabs:IsShown(), skin .. ": and the bags beside it lose their tabs at once")
	check((r.help.text or ""):gsub("\n", " ") == "Your bags, bank and Global Inventory show no tabs. The Gear Sets and Bank buttons at the top of your bags still open those.", skin .. ": its line says what that means: " .. tostring(r.help.text))
	-- (his: "tab position should be disabled when set to no tabs")
	local pos, bot = rowOf(P, "tabPosition"), rowOf(P, "tabBottom")
	-- (by design since 2.0.0-beta26: on a side, Tab Placement's cards are Outside and Inside the Window)
	-- (by design since 2.0.0-beta32, his Option A: in Settings a row none of whose choices can be made is one line, its
	-- name and the reason its greyed cards gave, with no cards; Quick Setup keeps the greyed cards. It was every card
	-- greyed, and the line "This applies when your tabs are shown.")
	check(pos.compact and bot.compact and cards(pos) == "" and cards(bot) == "", skin .. ": Tab Position and the placement are one line each, no cards: " .. cards(pos) .. " / " .. cards(bot))
	check(pos.help.text:gsub("\n", " ") == "Your tabs are turned off. Set Tab Type to Names, Icons and Names, or Icons to use this." and bot.help.text:gsub("\n", " ") == "Your tabs are turned off. Set Tab Type to Names, Icons and Names, or Icons to use this.", skin .. ": each says why, and what to change")
	check(n.db.tabPosition == "left" and n.db.tabBottom == "auto" and n.db.tabsHidden == true, skin .. ": and with no cards there is nothing to click: unchanged")
	check(cards(rowOf(P, "tabStyle")) == "Names|Icons and Names|Icons|No Tabs*", skin .. ": the row says it (by design since 2.0.0-beta18: no folded card, so no card's line)")
	-- No Tabs clicked again changes nothing
	click(M, card(rowOf(P, "tabStyle"), "No Tabs"))
	check(n.db.tabsHidden == true and n.db.tabStyle == "icons", skin .. ": No Tabs clicked again: still hidden, the type untouched")
	-- the type they had, picked: back as they were
	click(M, card(rowOf(P, "tabStyle"), "Icons"))
	check(n.db.tabsHidden == false and n.db.tabStyle == "icons" and n.db.tabPosition == "left" and cards(rowOf(P, "tabStyle")) == "Names|Icons and Names|Icons*|No Tabs" and cards(rowOf(P, "tabPosition")) == "Bottom|Left*|Right" and V.tabs:IsShown() and V.tabsSide == "left",
		skin .. ": Icons picked: the tabs are back down the left, and the rows live again")
	-- hidden, then the other type: shown as that type
	click(M, card(rowOf(P, "tabStyle"), "No Tabs"))
	click(M, card(rowOf(P, "tabStyle"), "Names"))
	-- (by design since 2.0.0-beta26: names stay on the side the tabs were on, the left; Tab Type's fourth card; its line for four choices)
	check(n.db.tabsHidden == false and n.db.tabStyle == "text" and n.db.tabPosition == "left" and cards(rowOf(P, "tabStyle")) == "Names*|Icons and Names|Icons|No Tabs" and V.tabs:IsShown(), skin .. ": hidden, then Names: shown as names on the left")
	check((rowOf(P, "tabStyle").help.text or ""):gsub("\n", " ") == "Right-click any tab to choose its icon. With Icons alone, its name shows in a tooltip on mouseover.", skin .. ": (and the row's usual line is back)")
	-- tabs along the bottom, where the bottom placement is live: No Tabs greys it as well
	-- (by design since 2.0.0-beta26: names no longer go along the bottom by themselves, so the tabs are put there here)
	n:Set("tabPosition", "bottom"); M.runTimers()
	check(cards(rowOf(P, "tabBottom")):find("(", 1, true) == nil, skin .. ": (setup) names along the bottom: the bottom placement is live: " .. cards(rowOf(P, "tabBottom")))
	click(M, card(rowOf(P, "tabStyle"), "No Tabs"))
	-- (by design since 2.0.0-beta32: one line each, as above)
	check(rowOf(P, "tabBottom").compact and cards(rowOf(P, "tabBottom")) == "" and rowOf(P, "tabBottom").help.text:gsub("\n", " ") == "Your tabs are turned off. Set Tab Type to Names, Icons and Names, or Icons to use this." and rowOf(P, "tabPosition").compact and cards(rowOf(P, "tabPosition")) == "",
		skin .. ": No Tabs from there: the bottom placement is one line too, saying why")
	click(M, card(rowOf(P, "tabStyle"), "Names"))
	-- the row says what is chosen, for Quick Setup's column
	n:Set("tabStyle", "none"); M.runTimers()
	check(P.RowValue("tabStyle") == "No Tabs" and P.RowValue("tabPosition") == nil, skin .. ": asked what it is set to: No Tabs; Tab Position, greyed, says nothing")
	n:Set("tabStyle", "icons"); M.runTimers()
	check(P.RowValue("tabStyle") == "Icons" and P.RowValue("tabPosition") == "Bottom", skin .. ": (and shown: Icons, Bottom)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. The notice on the Tabs pages, and the Filter panel's line
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { tabStyle = "icons", tabPosition = "left" })
	local V = open(n, M)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	-- while the tabs are shown: nothing of it anywhere
	local any = false
	for _, page in ipairs({ "sheets", "bagsheets", "banksheets", "globalsheets" }) do
		P:ShowPage(page); M.runTimers()
		if hasText(P, HIDDEN) or button(P, "Open Tabs") then any = true end
	end
	check(not any, skin .. ": with the tabs shown, no Tabs page says anything of it")
	P:ShowPage("sheets"); M.runTimers()
	-- (by design since 2.0.0-beta19, Shweep: "shouldn't that part at bottom of tabs be a callout?": the line about icons is
	-- the callout Changing a Tab's Icon, in these words; it was "Your tabs show icons. To change one, ...")
	check(hasText(P, "Click a tab's icon in Bag Tabs or Bank Tabs, or right-click the tab itself."), skin .. ": (setup) the Tabs page has its line about icons")
	n:Set("tabStyle", "none"); M.runTimers()
	-- hidden: each of the three pages under Tabs opens with the notice and its button; the Tabs page has the switch itself
	for _, page in ipairs({ "bagsheets", "banksheets", "globalsheets" }) do
		P:ShowPage(page); M.runTimers()
		local first = shown(P, "text")[1]
		check(first ~= nil and (first.text.text or ""):gsub("\n", " ") == HIDDEN and first.emphasis == "heading", skin .. ": " .. page .. ": the page opens with the notice, in the heading color: " .. tostring(first and first.text.text))
		check(button(P, "Open Tabs") ~= nil, skin .. ": " .. page .. ": and a button to go there")
	end
	P:ShowPage("sheets"); M.runTimers()
	check(not hasText(P, HIDDEN) and button(P, "Open Tabs") == nil and cards(rowOf(P, "tabStyle")) == "Names|Icons and Names|Icons|No Tabs*", skin .. ": sheets: no notice, the switch being right there, No Tabs chosen on it")
	-- the Tabs page's two lines about icons make no sense then, and are not shown
	P:ShowPage("sheets"); M.runTimers()
	-- (by design since 2.0.0-beta19: the line about icons is the callout Changing a Tab's Icon: it steps aside too, so its
	-- words are looked for, as well as the line's)
	local tabCallout = false
	for _, w in ipairs(P.pools.note or {}) do if w:IsShown() and w.title == "Changing a Tab's Icon" then tabCallout = true end end
	check(not tabCallout and not hasText(P, "Click a tab's icon in Bag Tabs or Bank Tabs, or right-click the tab itself.") and not hasText(P, "Your tabs show icons. To change one, click its icon in Bag Tabs or Bank Tabs, or right-click the tab itself.") and not hasText(P, "Want icons instead of names? Settings > Style > Tabs."), skin .. ": the Tabs page's lines about icons step aside")
	-- the button goes to the Tabs page, where the switch is
	P:ShowPage("bagsheets"); M.runTimers()
	click(M, button(P, "Open Tabs"))
	check(P.page == "sheets" and rowOf(P, "tabStyle") ~= nil, skin .. ": the button opens the Tabs page, Tab Type on it")
	-- a search shows nothing of the notice
	P:SetQuery("bag tabs"); M.runTimers()
	check(not hasText(P, HIDDEN) and not button(P, "Open Tabs"), skin .. ": a search's results carry no notice")
	P:SetQuery("open tabs"); M.runTimers()
	check(not hasText(P, HIDDEN) and not button(P, "Open Tabs"), skin .. ": not even a search for its button's own words")
	P:SetQuery(""); M.runTimers()
	-- the Filter panel: Save as Tab still there, with its warning
	n.Popups:OpenFilters(V, "browse"); M.runTimers()
	local F = n.Popups.filter
	check(F:IsShown() and F.saveBtn:IsShown() and F.saveBtn.label.text == "Save as Tab" and F.saveHint.text == "Tabs are hidden right now. Turn them on in Settings > Tabs to see this one.", skin .. ": the Filter panel still saves a tab, and warns that tabs are hidden: " .. tostring(F.saveHint.text))
	-- and it does save: the tab waits
	F.search:SetText("linen"); M.runTimers()
	F.sheetBox:SetText("Linens")
	n.Popups:CommitSheet(); M.runTimers()
	local saved
	for _, s in ipairs(n.db.sheets) do if s.n == "Linens" then saved = s end end
	check(saved ~= nil and not V.tabs:IsShown() and V.st.sheet == "All", skin .. ": a tab saved while they are hidden is kept, and the window stays on All")
	n:Set("tabStyle", "icons"); M.runTimers()
	check(tabsOf(V):find("Linens", 1, true) ~= nil, skin .. ": shown again, it is among the tabs: " .. tabsOf(V))
	n.Popups:OpenFilters(V, "browse"); M.runTimers()
	check(n.Popups.filter.saveHint.text == "A tab shows only these items. A section groups them together wherever they show.", skin .. ": and with tabs shown the Filter panel's line is its usual one")
	n.Popups.filter.sheetBox:SetText("Second")
	n.Popups:CommitSheet(); M.runTimers()
	check(V.st.sheet == "Second" and tabsOf(V):find("Second", 1, true) ~= nil, skin .. ": with tabs shown, saving a tab takes the window to it, as ever")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. Quick Setup
------------------------------------------------------------------------
do
	local n, M = boot("modern", { tabStyle = "icons", tabPosition = "left" })
	local P, QS = n.SettingsPanel, n.QuickSetup
	P:Show(); M.runTimers(); click(M, P.frame.quick)
	-- (by design since 2.0.0-beta26: a question for four choices, and Tab Type's fourth card; the column says where and how)
	check(QS.STEPS[10].name == "Tabs" and QS.STEPS[10].ask == "How should your tabs look?", "Quick Setup's Tabs step asks: " .. tostring(QS.STEPS[10].ask))   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Tabs is the seventh, after Auto Size)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	QS:Go(10); M.runTimers()   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Tabs is the seventh)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	local r = rowOf(P, "tabStyle")
	check(cards(r) == "Names|Icons and Names|Icons*|No Tabs", "its row has the four pictures: " .. cards(r))
	click(M, card(r, "No Tabs"))
	local col = QS.col
	check(n.db.tabsHidden == true and col.rows[10].value.text == "No Tabs" and (col.rows[11].value.text or "") == "", "No Tabs picked there: the column says so, and says nothing for Tab Position: " .. tostring(col.rows[10].value.text) .. " / " .. tostring(col.rows[8].value.text))   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Tabs and Position the seventh and eighth)   -- (by design since 2.3.0-beta5: Tabs and Position the tenth and eleventh)
	QS:Go(11); M.runTimers()   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Position is the eighth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	check(cards(rowOf(P, "tabPosition")) == "(Bottom)|(Left)|(Right)" and rowOf(P, "tabPosition").help.text == "This applies when your tabs are shown." and rowOf(P, "tabBottom").text.text == "Tab Placement", "the Tab Position step's rows are greyed, and say why")
	QS:Go(10); M.runTimers()   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Tabs is the seventh)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	click(M, card(rowOf(P, "tabStyle"), "Icons"))
	check(n.db.tabsHidden == false and col.rows[10].value.text == "Icons" and col.rows[11].value.text == "Left, outside", "Icons picked again: Icons, Left, outside")   -- (by design since 2.3.0-beta5: Tabs and Position the tenth and eleventh)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Tabs and Position the seventh and eighth)
	-- (by design since 2.1.0-beta1, Shweep's pick A on a player's report: the line says the bank opens that way too; still "anytime")
	check(QS.STEPS[2].line == "Your bags and bank both open this way. You can switch either one anytime at the top of its window.", "the View step's line says anytime")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Full-Width Pinned in All
------------------------------------------------------------------------
do
	local function start(prof)
		package.loaded.mock = nil
		local M = require("mock")
		-- (a |T...|t texture code measured as the 12 px icon it is, not as fifty letters: as the 1.9.1 set does)
		local mk = M.fs
		M.fs = function() local fs = mk(); fs.GetStringWidth = function(self) return #(tostring(self.text or ""):gsub("|T.-|t", "xx")) * 6 end; return fs end
		M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 1 })
		M.put(0, 2, { id = 118, name = "Minor Healing Potion", q = 1, count = 3, class = 0, subclass = 1, price = 5 })
		M.put(1, 1, { id = 2318, name = "Light Leather", q = 1, count = 2, class = 7, subclass = 6, price = 2 })
		M.put(1, 3, { id = 6948, name = "Hearthstone", q = 1, count = 1, class = 15, subclass = 0, price = 0 })
		M.put(1, 4, { id = 9001, name = "Sealed Letter", q = 1, count = 1, class = 12, subclass = 0, price = 0 })
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		local pr = { skin = "modern", view = "icons", grp = "none", sizeMode = "fixed", fixW = 900 }
		for k, v in pairs(prof or {}) do pr[k] = v end
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = pr }, whatsNewSeen = "2.0.0" }
		local n = M.loadAddon("BagSmith")
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
		n.Window:Show(); M.runTimers(); M.runTimers()
		return n, M, n.Window.main
	end
	-- the sections drawn, top to bottom and left to right: "Name w<width>", a new row marked " // ", sharers " | "
	local function rows(n, V)
		local t = {}
		for _, h in pairs(n.Buttons.lanes[V.child] or {}) do if h:IsShown() and h.laneId then t[#t + 1] = h end end
		table.sort(t, function(a, b) local ya, yb = a.points[1][5] or 0, b.points[1][5] or 0; if ya ~= yb then return ya > yb end return (a.points[1][4] or 0) < (b.points[1][4] or 0) end)
		local out, lastY = {}, nil
		for _, h in ipairs(t) do
			local y = h.points[1][5] or 0
			out[#out + 1] = (lastY ~= nil and (y ~= lastY and " // " or " | ") or "") .. h.laneId .. " w" .. h:GetWidth()
			lastY = y
		end
		return table.concat(out)
	end
	local function pin(n, M, list) for _, id in ipairs(list) do n.Sections:SetPinned(id, true) end n:RefreshViews(true); M.runTimers() end

	-- Split View, in All: two pinned sections share a row; All Items keeps the full width
	local n, M, V = start({ splitView = true })
	pin(n, M, { "Consumables", "TradeGoods" })
	local full = V.child:GetWidth()
	check(n.db.splitViewPinnedWide == false and V.pinnedShare == "split" and not V.twoColumn, "(setup) All, Split View, Full-Width Pinned off, two sections pinned")
	check(rows(n, V):find("^Consumables w293 | TradeGoods w293 // ~all w" .. full) ~= nil, "Split View in All: the two pinned sections share a row, and All Items keeps the full width: " .. rows(n, V))   -- (by design since 2.7.2-beta1, Shweep: "go from 16 to 14": the gap between sections side by side)
	-- a third has nothing to share with: the full width
	pin(n, M, { "Quest" })
	check(rows(n, V):find("^Consumables w293 | TradeGoods w293 // Quest w" .. full .. " // ~all w" .. full) ~= nil, "three pinned: the first two share, the third has the row to itself: " .. rows(n, V))   -- (by design since 2.7.2-beta1, Shweep: "go from 16 to 14": the gap between sections side by side)
	pin(n, M, { "Other" })
	check(rows(n, V):find("^Consumables w293 | TradeGoods w293 // Quest w293 | Other w293 // ~all w" .. full) ~= nil, "four pinned: two rows of two: " .. rows(n, V))   -- (by design since 2.7.2-beta1, Shweep: "go from 16 to 14": the gap between sections side by side)
	-- Full-Width Pinned on: each a row of its own, as before this beta
	n:Set("splitViewPinnedWide", true); M.runTimers(); n:RefreshViews(true); M.runTimers()
	check(V.pinnedShare == nil and rows(n, V):find("^Consumables w" .. full .. " // TradeGoods w" .. full .. " // Quest w" .. full .. " // Other w" .. full .. " // ~all w" .. full) ~= nil, "Full-Width Pinned on: each pinned section a full row: " .. rows(n, V))
	n:Set("splitViewPinnedWide", false); M.runTimers(); n:RefreshViews(true); M.runTimers()
	check(rows(n, V):find("^Consumables w293 | TradeGoods w293 // Quest w293 | Other w293") ~= nil, "off again: sharing again")   -- (by design since 2.7.2-beta1, Shweep: "go from 16 to 14": the gap between sections side by side)
	-- a highlight behind a pinned section is as wide as the section, not the row
	n:Set("pinnedHighlight", true); M.runTimers(); n:RefreshViews(true); M.runTimers()
	local wide = 0
	for _, t in ipairs((V.pinBacks and V.pinBacks[V.child]) or {}) do if t:IsShown() and (t.w or 0) > 300 then wide = wide + 1 end end
	check(wide == 0, "(a pinned section's highlight is as wide as the section)")
	check((n.errors or 0) == 0, "no errors")

	-- one pinned section alone: nothing to share with, so it is as it always was
	n, M, V = start({ splitView = true })
	pin(n, M, { "Consumables" })
	full = V.child:GetWidth()
	check(rows(n, V):find("^Consumables w" .. full .. " // ~all w" .. full) ~= nil, "one pinned section in All: the full width, having nothing to share with: " .. rows(n, V))

	-- Compact View, in All: as wide as their items, sharing rows
	n, M, V = start({ compactCategories = true })
	pin(n, M, { "Consumables", "TradeGoods", "Quest" })
	full = V.child:GetWidth()
	local r = rows(n, V)
	local firstRow = r:match("^(.-) // ~all") or ""
	check(V.pinnedShare == "compact" and not V.compactCategories and firstRow:find(" | ", 1, true) ~= nil and r:find("~all w" .. full, 1, true) ~= nil, "Compact View in All: the pinned sections share rows, and All Items keeps the full width: " .. r)
	-- they are drawn as Compact View draws a section (its value as a coin to point at), and All Items as it always was
	local asCompact, allPlain = true, true
	for _, h in pairs(n.Buttons.lanes[V.child] or {}) do
		if h:IsShown() and h.laneId then
			if h.laneId == "~all" then allPlain = h.compactValues == nil
			elseif h.laneId == "Consumables" or h.laneId == "TradeGoods" or h.laneId == "Quest" then if h.compactValues == nil then asCompact = false end end
		end
	end
	check(asCompact and allPlain, "(drawn as Compact View draws a section, a coin for their value; All Items is as it always was)")
	-- every row of them is filled to the window's width, the shared one too
	local filled, sharedRows = true, 0
	for line in (firstRow .. " // "):gmatch("(.-) // ") do
		local sum, cnt = 0, 0
		for w in line:gmatch(" w(%d+)") do sum = sum + tonumber(w); cnt = cnt + 1 end
		if cnt >= 2 then sharedRows = sharedRows + 1 end
		if sum + (cnt - 1) * 14 ~= full then filled = false end   -- (by design since 2.7.2-beta1, Shweep: "go from 16 to 14": the gap between sections side by side)
	end
	check(sharedRows >= 1 and filled, "(each of their rows is filled to the window's width, the shared one too)")
	n:Set("splitViewPinnedWide", true); M.runTimers(); n:RefreshViews(true); M.runTimers()
	check(rows(n, V):find("^Consumables w" .. full .. " // TradeGoods w" .. full .. " // Quest w" .. full .. " // ~all w" .. full) ~= nil, "Compact View, Full-Width Pinned on: each a full row: " .. rows(n, V))
	check((n.errors or 0) == 0, "no errors")

	-- Full Width, the layout: every section a row of its own whatever the switch says
	n, M, V = start({})
	pin(n, M, { "Consumables", "TradeGoods" })
	full = V.child:GetWidth()
	check(V.pinnedShare == nil and rows(n, V):find("^Consumables w" .. full .. " // TradeGoods w" .. full .. " // ~all w" .. full) ~= nil, "the Full Width layout in All: nothing shares a row: " .. rows(n, V))

	-- a window too narrow for two columns of four icons: no sharing in Split View
	n, M, V = start({ splitView = true })
	V.RowWidth = function() return 300 end   -- (a list 300 wide: a half holds three icons, and four is the least)
	pin(n, M, { "Consumables", "TradeGoods" })
	check(V.pinnedShare == nil and rows(n, V):find("^Consumables w300 // TradeGoods w300") ~= nil, "a window too narrow for two columns of four icons, in Split View: no halves to share, as in By Section: " .. rows(n, V))

	-- List view has no layouts: untouched
	n, M, V = start({ splitView = true, view = "list" })
	pin(n, M, { "Consumables", "TradeGoods" })
	check(V.pinnedShare == nil, "List view: the layouts are Icons view's, and nothing shares there")

	-- By Section is as it was (the 1.9.1 set has its measure): the switch on and off
	n, M, V = start({ splitView = true, grp = "type" })
	pin(n, M, { "Consumables" })
	full = V.child:GetWidth()
	check(V.twoColumn and V.pinnedShare == nil and rows(n, V):find("^Consumables w293 | ") ~= nil, "By Section, Split View: a pinned section shares its row as before: " .. rows(n, V))   -- (by design since 2.7.2-beta1, Shweep: "go from 16 to 14": the gap between sections side by side)
	n:Set("splitViewPinnedWide", true); M.runTimers(); n:RefreshViews(true); M.runTimers()
	check(rows(n, V):find("^Consumables w" .. full .. " // ") ~= nil, "and with Full-Width Pinned on it has the row, as before")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. Bottom Tab Placement; anytime
------------------------------------------------------------------------
do
	local n, M = boot("modern", { tabStyle = "icons", tabPosition = "bottom" }, nil)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	P:Open("look", "Tabs"); M.runTimers()
	-- (by design since 2.0.0-beta32, his Option A: Tab Placement is in the Tabs page's folded Placement and Collapsing;
	-- opened here, as a player opens it)
	P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] = true; P:Refresh(); M.runTimers()   -- (by design since 2.0.0-beta39: the fold is Placement, Collapsing & Hiding)
	local r = rowOf(P, "tabBottom")
	-- (by design since 2.0.0-beta26: Tab Placement, for every side)
	check(r ~= nil and r.text.text == "Tab Placement" and cards(r) == "Below the Window|Inside the Window*" and P.ROWS.tabBottom.label == "Tab Placement", "the row is named Tab Placement: " .. tostring(r and r.text.text))
	-- a search for the name it had still finds it
	local function found(q)
		P:SetQuery(q); M.runTimers()
		local t = {}
		for _, w in ipairs(shown(P, "pick")) do t[w.key] = true end
		return t
	end
	check(found("along the bottom").tabBottom == true, "a search for Along the Bottom, the name it had, still finds it")
	check(found("bottom tab placement").tabBottom == true and found("placement").tabBottom == true, "and so does its new name")
	check(found("no tabs").tabStyle == true, "a search for No Tabs finds Tab Type")
	P:SetQuery(""); M.runTimers()
	-- What's New: the 2.0 card's two lines, and the 1.11 card's
	local WN = n.WhatsNew
	local e = (function() for _, x in ipairs(WN.ENTRIES) do if x.v == "2.0.0" then return x end end return { items = {} } end)()   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.0 card found by its version, not its place)
	local function plain(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
	-- (by design since 2.0.0-beta28: ten, with Collapsible Tabs)
	-- (by design since 2.0.0-beta31: eleven, with TradeSkillMaster Prices the eleventh)
	-- (by design since 2.0.0-beta32, Shweep: "can we somewhat condense the what's new verbage on tabs especially about
	-- sides and inside and outside": ten, the tabs' two about where they stand one bullet)
	check(e.v == "2.0.0" and #e.items == 10, "(the 2.0 card has ten bullets)")
	check(plain(e.items[2]) == "Quick Setup: onboarding is now here for both new and existing BagSmith users. Open it anytime from the top of Settings.", "What's New, Quick Setup: anytime: " .. plain(e.items[2]))
	-- (by design since 2.0.0-beta26: Tab Placement)
	-- (by design since 2.0.0-beta28, Shweep: "I like the one setting idea": the bullet speaks of every edge)
	-- (by design since 2.0.0-beta32: the fifth, Tabs Where You Want Them, says where the tabs can stand, in fewer words;
	-- the row's name is Settings' own, on the Tabs page)
	check(plain(e.items[5]) == "Tabs Where You Want Them: along the bottom or on either side, outside the window or inside it.", "What's New, where the tabs stand, in fewer words: " .. plain(e.items[5]))
	local all, old111 = {}, nil
	for _, x in ipairs(WN.ENTRIES) do
		for _, it in ipairs(x.items or {}) do
			all[#all + 1] = plain(it)
			if plain(it):find("^Gear Sets From Your Bags:") then old111 = plain(it) end
		end
	end
	check(old111 == "Gear Sets From Your Bags: make a new gear set anytime from the Gear Sets tab, and rename or delete one from its menu, without a trip to Settings.", "the 1.11 card's line says anytime too: " .. tostring(old111))
	local anyTime, along = 0, 0
	for _, it in ipairs(all) do
		if it:lower():find("any time", 1, true) then anyTime = anyTime + 1 end
		if it:find("Along the Bottom", 1, true) then along = along + 1 end
	end
	check(anyTime == 0 and along == 0, "no card of What's New says \"any time\" or names Along the Bottom (" .. anyTime .. ", " .. along .. ")")
	-- Settings > System > Notices
	P:Open("general", "Notices"); M.runTimers()
	local c = rowOf(P, "whatsNew")
	check(c ~= nil and (c.help.text or ""):gsub("\n", " "):find("The What's New button shows it anytime.", 1, true) ~= nil, "the Notices card's line says anytime: " .. tostring(c and c.help.text))
	-- nowhere in what a player reads now: the source's own strings
	local left = {}
	for _, f in ipairs({ "BagSmith/Frames/SettingsPanel.lua", "BagSmith/Frames/QuickSetup.lua", "BagSmith/Frames/WhatsNew.lua", "BagSmith/Frames/Popups.lua", "BagSmith/Frames/View.lua" }) do
		for line in slurp(f):gmatch("[^\n]+") do
			local code = line:gsub("%-%-.*$", "")   -- (a comment may quote what was said)
			if code:find('"[^"]*[Aa]ny time[^"]*"') then left[#left + 1] = f end
		end
	end
	check(#left == 0, "no line a player reads says \"any time\" (" .. table.concat(left, ", ") .. ")")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. The changelog and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local sec = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = sec:gsub("\n  ", " ")
	-- (by design since 2.0.0-beta26: No Tabs is the fourth choice now, so the entry says "also has")
	check(flat:find("\n- No tabs: Tab Type also has No Tabs, for bags, a bank and a Global Inventory with no tab bar at all. The Gear Sets and Bank buttons at the top of your bags still open those views, and your tabs are as you left them when you turn them back on.\n", 1, true) ~= nil, "New: no tabs")
	-- (by design since 2.0.0-beta18: the entry says Settings > Tabs > Bottom Tab Placement)
	-- (by design since 2.0.0-beta26: Tab Placement)
	-- (by design since 2.0.0-beta28, Shweep: "I like the one setting idea": the entry is "Tabs outside or inside the
	-- window", for every edge; it was "Tabs below or inside the window: with your tabs along the bottom, ...")
	-- (by design since 2.0.0-beta32, his Option A: "Tab Placement (Settings > Tabs > Placement and Collapsing)")
	check(flat:find("\n- Tabs outside or inside the window: Tab Placement (Settings > Tabs > Placement, Collapsing & Hiding) puts your tabs outside the window or inside it, along the bottom or on either side, in either skin. Inside on a side, they stand in a sidebar beside your items. Inside the window in the Classic skin, each tab is a framed button in Classic's own style, with a slim strip of the window's edge between your tabs and your items.\n", 1, true) ~= nil, "New: tabs below or inside, by the row's new name")   -- (by design since 2.0.0-beta39: the fold's new name; by design since 2.0.0-beta41: Classic's framed buttons inside)
	-- (by design since 2.0.0-beta18: the entry names the Sections switch and its new choice, Combined; it said "in All")
	check((flat .. "\n"):find("\n- Full-Width Pinned works with Sections set to Combined too. With it off, pinned sections there share rows in Split View and Compact View. Each took a full row whatever it was set to.\n", 1, true) ~= nil, "Fixed: Full-Width Pinned in All")
	check(flat:find("It opens by itself the first time you install BagSmith, and anytime from the top of Settings.", 1, true) ~= nil and not sec:find("any time", 1, true) and not sec:find("Along the Bottom", 1, true), "Quick Setup's entry says anytime, and nothing in 2.0.0's section says \"any time\" or Along the Bottom")
	local cNew, cChanged, cFixed = ("\n" .. sec):find("\nNew:\n", 1, true), ("\n" .. sec):find("\nChanged:\n", 1, true), ("\n" .. sec):find("\nFixed:\n", 1, true)
	local body = "\n" .. sec .. "\n"
	local function count(from, to) return select(2, body:sub(from, to):gsub("\n%- ", "")) end
	local nNew, nChanged, nFixed = count(cNew, cChanged), count(cChanged, cFixed), count(cFixed, #body)
	local long, dash = false, false
	for line in sec:gmatch("[^\n]+") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	-- (by design since 2.0.0-beta17: one more under New, the restart reminder: fourteen new, 29 entries. The Heads up list
	-- the section opens with since then stands above New and is in none of the three counts)
	-- (by design since 2.0.0-beta18: two more under Changed, the Sections choice All called Combined and the icon buttons for
	-- Merge Stacks and List / Icons, and a fourth Heads up line, the rename: 31 entries, fourteen changed; 35 "- " lines)
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry, the beta23 re-audit's BS23-03: 32 entries, four fixed; 36 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: 36 entries, sixteen new, sixteen changed; 41 "- " lines)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time)
	check(nNew == 21 and nChanged == 16 and nFixed == 4 and not long and not dash, "twenty-one new, sixteen changed, four fixed: 39 in all; no long line, no dashes (" .. nNew .. ", " .. nChanged .. ", " .. nFixed .. ")")
	-- older releases' sections are left as they were written
	check(log:find("- Gear sets can be made from your bags any time.", 1, true) ~= nil, "(1.11.0's own section is left as it was written)")
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\r\n]+)")
	local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
	final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
	check((beta and beta >= 16) or final, "the TOC is at 2.0.0-beta16 or later (the exact version is pinned in tests/run.lua)")
end
