-- ======== 2.0.0-beta31 (Shweep, 2 Dec: "one beta"; "build") ========
-- Everything left for 2.0, in one beta: his look at beta30 and the 2.1.0 list.
--   His look at beta30 ("all tested well, but I do think we should not set hide tabs in travel mode as a default, also
--   we need to update quick setup w/ collapsable tabs + travel mode setting (be sure to show the icon clearly with that
--   setting in onboarding and in settings so players learn the connection"), and what followed on the plan:
--     1. Turning on Collapsible Tabs no longer turns on Hide Tabs in Travel Mode; it is off until a player turns it on.
--     2. Hide Tabs in Travel Mode is picture cards, the Travel Mode signpost before its name, lit in each card's drawing
--        (the tabs where Tab Position puts them, or gone; the handle only with Collapsible Tabs on: "we will only show
--        the collapse version for travel mode if that is also on?"), its help naming the signpost.
--     3. Quick Setup's tenth step, Collapsible Tabs' own, after Tab Position; the two tab steps under Tabs in Your Setup,
--        one step in ("slightly indented under the first"), named Position and Collapsible ("prefer collapsible from
--        folding"); while the tabs are inside, Collapsible Tabs greyed, its reason in view ("still think a player
--        should be aware"), in Settings too.
--     4. Settings > Tabs: the rows under Tab Type one step in ("and setings?").
--     5. Automations > Auto Travel Mode: the signpost before its name and in its line ("can we also include the sign
--        post under automations for travel mode header?").
--     6. "collapse" where players read "fold" for this feature ("no asking about term collapsible").
--   The 2.1.0 list (settled 1 Dec): auction price sources through BagSmith.API 1.3 (RegisterPriceSource,
--   PricesChanged, IsPriceSourceInUse); TradeSkillMaster as the third built-in source, through the same door, with its
--   "TSM Price" choice (Market Value preselected); and what plugins can do, in Settings > Plugins and the README.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } }
-- TradeSkillMaster's public API as the mock sees it: raises on a bad argument, as the real one does
local function fakeTSM(prices)
	local calls = {}
	local api = {}
	function api.ToItemString(link)
		assert(type(link) == "string", "Invalid link")
		local id = link:match("item:(%d+)")
		assert(id, "Invalid link")
		return "i:" .. id
	end
	function api.GetCustomPriceValue(key, itemString)
		assert(type(key) == "string" and type(itemString) == "string" and itemString:match("^i:%d+$"), "Invalid argument")
		calls[#calls + 1] = key .. " " .. itemString
		local byKey = prices[key]
		return byKey and byKey[tonumber(itemString:match("%d+"))] or nil
	end
	api.calls = calls
	return api
end
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	M.put(0, 2, { id = 2592, name = "Wool Cloth", q = 1, count = 3, class = 7, subclass = 5, price = 33 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	_G.Auctionator, _G.BlackthornesTS_API, _G.TSM_API = o.auctionator, o.bts, o.tsm
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function settle(M, times) for _ = 1, times or 3 do M.runTimers() end end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function note(P, title) for _, w in ipairs(P.pools.note or {}) do if w:IsShown() and w.title == title then return w end end end
-- a text's words, a break between its sentences read as a space (the mock breaks a line past its width there)
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = (w.text.text:gsub("\n", " ")) end; return t end
local function cards(r) local t = {}; for _, c in ipairs(r and r.cards or {}) do if c:IsShown() then t[#t + 1] = c.label.text .. (c.active and "*" or "") .. (c.off and "(off)" or "") end end; return table.concat(t, "|") end
local function lines() return table.concat(GameTooltip.lines or {}, " | ") end
local function fakeAuctionator(price)
	local v1 = {}
	function v1.GetAuctionPriceByItemLink(caller, link) return price end
	function v1.GetAuctionPriceByItemID(caller, id) return price end
	function v1.GetAuctionAgeByItemLink() return 1 end
	function v1.GetAuctionAgeByItemID() return 1 end
	return { API = { v1 = v1 } }
end

------------------------------------------------------------------------
-- 1. Hide Tabs in Travel Mode: off until turned on; picture cards with the signpost
------------------------------------------------------------------------
do
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "below" })
	check(n.db.tabsTravelHide == false, "a fresh profile: Hide Tabs in Travel Mode off")
	n:Set("tabsCollapsible", true); settle(M)
	check(n.db.tabsCollapsible == true and n.db.tabsTravelHide == false, "turning on Collapsible Tabs leaves it off (it turned it on in beta28 to beta30)")
	n:Set("tabsCollapsible", false); n:Set("tabsTravelHide", true); settle(M)
	check(n.db.tabsTravelHide == true and n.db.tabsCollapsible == false, "it can be turned on by itself")
	local P = n.SettingsPanel
	local r = P.ROWS.tabsTravelHide
	check(r and r.kind == "Pick" and r.page == "sheets" and r.icon == P.SIGNPOST and r.label == "Hide Tabs in Travel Mode", "a row of picture cards on Tabs, with the signpost")
	check(P.SIGNPOST == MEDIA .. "ui-signpost.tga", "the signpost is the toolbar's own icon")
	local icon = P.IconText(P.SIGNPOST, 16)
	local ar, ag, ab = n.Skins:Accent()
	check(icon == ("|T%s:16:16:0:0:64:64:0:64:0:64:%d:%d:%d|t"):format(P.SIGNPOST, math.floor(ar * 255 + 0.5), math.floor(ag * 255 + 0.5), math.floor(ab * 255 + 0.5)), "in a line of text, in the look's accent: " .. icon)
	-- (by design since 2.0.0-beta32, his Option A: these rows are in the Tabs page's folded Placement and Collapsing;
	-- opened here, as a player opens it)
	P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] = true   -- (by design since 2.0.0-beta39: the fold is Placement, Collapsing & Hiding)
	P:Show(); settle(M); P:ShowPage("sheets"); settle(M)
	local w = row(P, "pick", "tabsTravelHide")
	check(w and w.text.text == icon .. " Hide Tabs in Travel Mode", "Settings > Tabs: the signpost before its name")
	check(cards(w) == "Off|On*", "Off and On, On in use: " .. cards(w))
	check(w.help.text:gsub("\n", " ") == "Hides your tabs in Travel Mode (the signpost by the close button), for more room. With Collapsible Tabs on, the handle brings them back.", "its help names the signpost: " .. w.help.text)
	w.cards[1]:GetScript("OnClick")(w.cards[1]); settle(M)
	check(n.db.tabsTravelHide == false, "Off picked from its card")
	-- greyed with No Tabs
	n:Set("tabsHidden", true); settle(M); P:Refresh(); settle(M)
	w = row(P, "pick", "tabsTravelHide")
	-- (by design since 2.0.0-beta32, his Option A: in Settings a row none of whose choices can be made is one line, its name and the reason its greyed cards gave, with no cards; Quick Setup keeps the greyed cards)
	check(w.compact and cards(w) == "" and w.help.text:gsub("\n", " ") == n.SettingsPanel.TABS_OFF_WHY, "No Tabs: one line, saying why: " .. cards(w))
	-- its line no longer names the signpost then, and search still finds it by that word
	P:SetQuery("signpost"); settle(M)
	check(not tostring(n.SettingsPanel.TABS_HIDDEN_ROW):lower():find("signpost", 1, true) and row(P, "pick", "tabsTravelHide") ~= nil, "with No Tabs too, searching \"signpost\" finds it")
	P:SetQuery(""); settle(M)
	n:Set("tabsHidden", false); settle(M)
	-- search finds it by its name and by the signpost
	P:SetQuery("signpost"); settle(M)
	check(row(P, "pick", "tabsTravelHide") ~= nil, "searching \"signpost\" finds it")
	P:SetQuery("hide tabs in travel"); settle(M)
	check(row(P, "pick", "tabsTravelHide") ~= nil, "and its name, with the icon's markup not in the way")
	P:SetQuery(""); settle(M); P:Hide()
	check((n.errors or 0) == 0, "no errors")
end
do
	-- its drawings: the window in Travel Mode, the signpost lit; the tabs where Tab Position puts them, or gone; the
	-- handle only with Collapsible Tabs on
	local n = boot("modern")
	local P = n.SettingsPanel
	local function piece(spec, file) for _, r in ipairs(spec) do if r.file and r.file:find(file, 1, true) then return r end end end
	local function count(spec, tone) local c = 0; for _, r in ipairs(spec) do if r[5] == tone and not r.file then c = c + 1 end end return c end
	for _, pos in ipairs({ "bottom", "left", "right" }) do
		for _, collapsible in ipairs({ false, true }) do
			local db = { tabStyle = "text", tabPosition = pos, tabBottom = "below", tabsCollapsible = collapsible }
			local off, on = P.PICTURES.tabsTravelHide[false](db), P.PICTURES.tabsTravelHide[true](db)
			local tag = pos .. (collapsible and ", Collapsible Tabs on" or "")
			local so, sn = piece(off, "ui-signpost"), piece(on, "ui-signpost")
			check(so and sn and so[5] == "accent" and sn[5] == "accent" and count(off, "accentfill") >= 2 and count(on, "accentfill") >= 1, tag .. ": the signpost lit in both drawings")
			check(count(off, "accentfill") == count(on, "accentfill") + 1 and #off > #on, tag .. ": Off has the tabs (the selected one's fill among them), On has none")
			check((piece(off, "tabhandle-card") ~= nil) == collapsible and (piece(on, "tabhandle-card") ~= nil) == collapsible, tag .. ": the handle only with Collapsible Tabs on")
			if pos ~= "bottom" then
				local h = piece(on, "tabhandle-card")
				if h then check(h.file:find("card%-v") and (h.flip and true or false) == (pos == "right"), tag .. ": the handle on the side's edge, turned over on the right") end
				-- the signpost at the window's right end, whatever side the tabs are on
				local win
				for _, r in ipairs(on) do if r[5] == "panel" then win = r end end
				check(win and math.abs((sn[1] + sn[3]) - (win[1] + win[3] - 12)) < 0.01, tag .. ": the signpost at the right end of the title strip, as on the toolbar")
			end
		end
	end
end

------------------------------------------------------------------------
-- 2. Collapsible Tabs: "collapse", and its reason in view while the tabs are inside
------------------------------------------------------------------------
do
	local P0 = boot("modern").SettingsPanel
	check(P0.COLLAPSE_HELP == "Adds a handle where your tabs meet the window. Click it to collapse the tabs, and again to bring them back.", "its help says collapse")
	check(P0.COLLAPSE_WHY == "Only tabs outside the window can collapse. Set Tab Placement to %s to use this.", "and its reason")
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "inside" })
	local P = n.SettingsPanel
	-- (by design since 2.0.0-beta32, his Option A: these rows are in the Tabs page's folded Placement and Collapsing;
	-- opened here, as a player opens it)
	P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] = true   -- (by design since 2.0.0-beta39: the fold is Placement, Collapsing & Hiding)
	P:Show(); settle(M); P:ShowPage("sheets"); settle(M)
	local w = row(P, "pick", "tabsCollapsible")
	-- (by design since 2.0.0-beta32, his Option A: in Settings a row none of whose choices can be made is one line, its name and the reason its greyed cards gave, with no cards; Quick Setup keeps the greyed cards)
	check(w.compact and cards(w) == "" and w.help:IsShown() and w.help.text:gsub("\n", " ") == "Only tabs outside the window can collapse. Set Tab Placement to Outside the Window to use this.", "tabs inside: one line, the reason in view: " .. w.help.text)
	n:Set("tabPosition", "bottom"); settle(M); P:Refresh(); settle(M)
	w = row(P, "pick", "tabsCollapsible")
	check(w.help.text:gsub("\n", " ") == "Only tabs outside the window can collapse. Set Tab Placement to Below the Window to use this.", "along the bottom it names Below the Window")
	n:Set("tabBottom", "below"); settle(M); P:Refresh(); settle(M)
	w = row(P, "pick", "tabsCollapsible")
	check(cards(w) == "Off*|On" and w.help.text:gsub("\n", " ") == P.COLLAPSE_HELP, "outside: its help again")
	P:Hide()
	-- the handle's tooltip
	n:Set("tabsCollapsible", true); settle(M)
	ToggleAllBags(); settle(M)
	local V = n.Window.main
	V:UpdateTabs(); settle(M)
	local h = V.tabHandle
	local realSet = GameTooltip.SetText
	GameTooltip.SetText = function(self, t) self.title = t end   -- (the mock keeps no title)
	h:GetScript("OnEnter")(h)
	check(GameTooltip.title == "Collapse Tabs", "the handle says Collapse Tabs (it said Fold Tabs Away): " .. tostring(GameTooltip.title))
	h:GetScript("OnLeave")(h)
	h:GetScript("OnClick")(h); settle(M)
	h:GetScript("OnEnter")(h)
	check(GameTooltip.title == "Show Tabs", "collapsed: Show Tabs")
	h:GetScript("OnLeave")(h)
	GameTooltip.SetText = realSet
	-- What's New and the changelog
	local wn = slurp("BagSmith/Frames/WhatsNew.lua")
	-- (by design since 2.0.0-beta32, Shweep: "can we somewhat condense the what's new verbage on tabs": "a handle collapses
	-- tabs outside the window"; it was "with your tabs outside the window, a handle collapses them")
	check(wn:find("a handle collapses tabs outside the window.", 1, true) and not wn:find("folds them away", 1, true), "What's New: a handle collapses them")
	local log = slurp("BagSmith/CHANGELOG.md")
	local top = (log:match("## 2%.0%.0\n(.-)\n## 1%.") or ""):gsub("\n  ", " ")   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	check(top:find("Click it to collapse the tabs, and again to bring them back.", 1, true) and not top:find("fold the tabs away", 1, true), "the changelog: collapse")
	check(top:find("\n- Hide Tabs in Travel Mode: hides your tabs while Travel Mode (the signpost by the close button) is on, giving your items more room. With Collapsible Tabs on, they collapse to the handle instead: click it to bring them back anytime, and they collapse again when you close your bags. While it's on, Settings > Tabs reminds you, and so does the signpost's tooltip in Travel Mode: right-click the signpost to go to the setting.\n", 1, true)   -- (by design since 2.0.0-beta39, Shweep: "my concern is a player finding the setting": the entry says the reminder and the signpost; by design since 2.0.0-beta40, Shweep: "possibly should say hide/collapse if applicable": collapse with the handle, again on close)
		and not top:find("turns this on too", 1, true), "the changelog: the signpost named, and not turned on with Collapsible Tabs")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Settings > Tabs: the rows under Tab Type, one step in
------------------------------------------------------------------------
do
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "below" })
	local P = n.SettingsPanel
	-- (by design since 2.0.0-beta32, his Option A: these rows are in the Tabs page's folded Placement and Collapsing;
	-- opened here, as a player opens it)
	P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] = true   -- (by design since 2.0.0-beta39: the fold is Placement, Collapsing & Hiding)
	P:Show(); settle(M); P:ShowPage("sheets"); settle(M)
	local function x(pool, key) local w = row(P, pool, key); return w and w.points[1][4] end
	local base = x("pick", "tabStyle")
	-- (by design since 2.0.0-beta32, his Option A: Tab Position and the folded Placement and Collapsing one step in under
	-- Tab Type; in its box, set in a card's padding, Tab Placement and Collapsible Tabs, with Hide Tabs in Travel Mode
	-- beside Collapsible Tabs)
	local fd = shown(P, "fold")[1]
	local ins = { x("pick", "tabPosition"), fd and fd.points[1][4], x("pick", "tabBottom"), x("pick", "tabsCollapsible"), x("pick", "tabsTravelHide") }
	check(base and ins[1] and ins[1] > base and ins[1] == ins[2] and ins[3] == ins[2] + 10 and ins[4] == ins[3] and ins[5] > ins[4], "Tab Position and Placement and Collapsing one step in under Tab Type, its rows in its box: " .. tostring(base) .. " / " .. table.concat(ins, ","))
	check(x("check", "sheetViews") == base, "Tabs Remember Their Setup at the page's edge again")
	P:Hide()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Quick Setup: Collapsible Tabs' own step, the tab steps under Tabs
------------------------------------------------------------------------
do
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "below" })
	local P, QS = n.SettingsPanel, n.QuickSetup
	-- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth)
	check(#QS.STEPS == 15, "ten steps")   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirteen, Auto Size the fourth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	local names = {}
	for i, s in ipairs(QS.STEPS) do names[i] = s.name .. (s.sub and "(sub)" or "") end
	check(table.concat(names, ",") == "Skin,View,Windows,Auto Size(sub),Sections,Pinned Sections(sub),Item Icons,Frame Colors(sub),Junk & Unusable(sub),Tabs,Position(sub),Collapsible(sub),Combat,Helpers,A Few More", "the steps: " .. table.concat(names, ","))   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Auto Size under Windows)   -- (by design since 2.3.0-beta5: fifteen steps; Tabs, Position and Collapsible the tenth, eleventh and twelfth)
	local s8 = QS.STEPS[12]   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Collapsible is the ninth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	check(s8.ask == "Collapse your tabs?" and s8.line == nil and table.concat(s8.rows, ",") == "tabsCollapsible,tabsTravelHide", "the eighth asks \"Collapse your tabs?\", with Collapsible Tabs and Hide Tabs in Travel Mode")
	check(QS.STEPS[11].ask == "Where do your tabs go?", "the seventh keeps its question")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the eighth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	P:Show(); settle(M); P.frame.quick:GetScript("OnClick")(P.frame.quick); settle(M)
	-- the column: under Tabs, one step in, on a guide
	local col = QS.col
	-- (by design since 2.0.0-beta32, Shweep: "the indent lines seem not aligned well": one step in is 20 (it was 16), the
	-- names at 40, so the guide's line can stand under "Tabs" and its ticks end 6 before them)
	check(QS.SUB_IN == 20 and col.rows[11].name.points[1][2] == 40 and col.rows[12].name.points[1][2] == 40 and col.rows[10].name.points[1][2] == 20 and col.rows[13].name.points[1][2] == 20, "Your Setup: Position and Collapsible one step (20) in under Tabs")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Tabs, Position, Collapsible and Finishing Touches the seventh to tenth)   -- (by design since 2.3.0-beta5: fifteen steps; Tabs, Position and Collapsible the tenth, eleventh and twelfth)
	check(col.rows[11].guide and col.rows[12].guide and not col.rows[10].guide and col.rows[11].guide:IsShown(), "on a faint guide")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the eighth and ninth)   -- (by design since 2.3.0-beta5: fifteen steps; Tabs, Position and Collapsible the tenth, eleventh and twelfth)
	check(col.rows[11].name.text == "Position" and col.rows[12].name.text == "Collapsible", "named Position and Collapsible")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the eighth and ninth)   -- (by design since 2.3.0-beta5: fifteen steps; Tabs, Position and Collapsible the tenth, eleventh and twelfth)
	-- what Collapsible says
	check(QS.Says(s8) == "Off", "with the handle off: Off")
	n:Set("tabsCollapsible", true); n:Set("tabsTravelHide", true); settle(M)
	check(QS.Says(s8) == "On, collapsed in Travel", "both on: " .. QS.Says(s8))   -- (by design since 2.0.0-beta40, Shweep: "possibly should say hide/collapse if applicable": with the handle they collapse)
	n:Set("tabsCollapsible", false)
	check(QS.Says(s8) == "Off, hidden in Travel", "the handle off, hidden in Travel: " .. QS.Says(s8))
	-- the step itself: Settings' rows, the signpost before the second's name
	QS:Go(12); settle(M)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Collapsible is the ninth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	local c, t = row(P, "pick", "tabsCollapsible"), row(P, "pick", "tabsTravelHide")
	check(c and t and t.text.text == P.IconText(P.SIGNPOST, 16) .. " Hide Tabs in Travel Mode", "the step's rows, the signpost before Hide Tabs in Travel Mode's name")
	check(QS.count.text == "Step 12 of 15", "Step 8 of 10")   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth)   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the ninth of thirteen)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	-- the tabs inside: Collapsible Tabs greyed, its reason in view; Hide Tabs in Travel Mode can be picked
	n:Set("tabBottom", "inside"); settle(M); QS:Go(12); settle(M)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the ninth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	c, t = row(P, "pick", "tabsCollapsible"), row(P, "pick", "tabsTravelHide")
	check(cards(c):gsub("%*", "") == "Off(off)|On(off)" and c.help:IsShown() and c.help.text:gsub("\n", " ") == "Only tabs outside the window can collapse. Set Tab Placement to Outside the Window to use this.", "tabs inside: Collapsible Tabs greyed, the reason in view: " .. c.help.text)
	check(not cards(t):find("(off)", 1, true), "Hide Tabs in Travel Mode still to pick")
	check(QS.Says(s8) == "hidden in Travel", "the column: nothing for the greyed handle: " .. QS.Says(s8))
	-- No Tabs: both greyed, the step still shown
	n:Set("tabsHidden", true); settle(M); QS:Go(12); settle(M)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the ninth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	c, t = row(P, "pick", "tabsCollapsible"), row(P, "pick", "tabsTravelHide")
	check(QS.step == 12 and cards(c):gsub("%*", "") == "Off(off)|On(off)" and cards(t):gsub("%*", "") == "Off(off)|On(off)", "No Tabs: the step shows, both rows greyed")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the ninth)   -- (by design since 2.3.0-beta5: fifteen steps; Collapsible the twelfth, the last page the sixteenth)
	n:Set("tabsHidden", false); settle(M)
	QS:Go(99); settle(M)
	check(QS.step == 16, "the last page is the eleventh")   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth)   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the fourteenth)   -- (by design since 2.3.0-beta5: fifteen steps; Collapsible the twelfth, the last page the sixteenth)
	P:Hide()
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the tallest step fits the room Quick Setup has, in each skin (the beta10 set's measure; the new step two rows)
	for _, skin in ipairs({ "modern", "classic" }) do
		local n, M = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "below" })
		local P, QS = n.SettingsPanel, n.QuickSetup
		P:Show(); settle(M); P.frame.quick:GetScript("OnClick")(P.frame.quick); settle(M)
		local room = 520 - (skin == "classic" and 66 or 50) - 46
		QS:Go(12); settle(M)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Collapsible is the ninth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
		check(P.frame.child:GetHeight() <= room, skin .. ": the Collapsible step fits: " .. P.frame.child:GetHeight() .. " of " .. room)
	end
end

------------------------------------------------------------------------
-- 5. Automations > Auto Travel Mode: the signpost
------------------------------------------------------------------------
do
	local n, M = boot("modern")
	local P = n.SettingsPanel
	P:Show(); settle(M); P:ShowPage("automation"); settle(M)
	local m = more(P, "Auto Travel Mode")
	check(m and m.title == "Auto Travel Mode" and m.text.text == P.IconText(P.SIGNPOST, 16) .. " Auto Travel Mode", "the signpost before the card's name; the card known by its plain name")
	m:GetScript("OnClick")(m); settle(M)
	local found = false
	for _, s in ipairs(texts(P)) do if s:find("The signpost " .. P.IconText(P.SIGNPOST, 14) .. " by the close button", 1, true) then found = true end end
	check(found, "and in its first line, where it names it")
	P:SetQuery("auto travel"); settle(M)
	check(P.pools.head and #shown(P, "head") > 0, "search still finds the card by its name")
	P:SetQuery(""); settle(M); P:Hide()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. BagSmith.API 1.3: auction price sources
------------------------------------------------------------------------
do
	local n, M = boot("modern")
	local api = _G.BagSmith.API
	local major, minor = api:GetVersion()
	check(major == 1 and minor == 4, "API 1.4")   -- (by design since 2.2.0-beta1: the API is 1.4, which adds upgrade sources; 1.3's price sources are unchanged)
	check(type(api.RegisterPriceSource) == "function" and type(api.PricesChanged) == "function" and type(api.IsPriceSourceInUse) == "function", "three new functions")
	local said = #M.log
	check(api.RegisterPriceSource("", "a", function() end) == false and api.RegisterPriceSource("Name", "bad id!", function() end) == false
		and api.RegisterPriceSource("Name", "ok", "not a function") == false, "refused: no name, a bad id, no function")
	check(#M.log > said and M.log[#M.log]:find("couldn't be added", 1, true), "a refusal is said in chat: " .. tostring(M.log[#M.log]))
	local asked = {}
	local function mine(d) asked[#asked + 1] = tostring(d.itemLink) .. "/" .. tostring(d.itemID); if d.itemID == 2589 then return 1234, 2 end if d.itemID == 2592 then return 50 end return nil end
	check(api.RegisterPriceSource("My Prices", "myprices", mine) == true, "a source registered")
	check(api.RegisterPriceSource("My Prices", "myprices", mine) == false, "the same id again: refused")
	check(api:RegisterPriceSource("Other|cffff0000 Red%s", "other", function() return 7 end) == true, "a colon call, and a name with markup in it")
	settle(M)   -- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: a source registered after load joins at the end of the frame)
	local AH = n.AH
	check(table.concat(AH.ORDER, ",") == "auctionator,blackthornes,tsm,x:myprices,x:other", "listed after BagSmith's own, in the order they came: " .. table.concat(AH.ORDER, ","))
	check(AH.SOURCES["x:other"].name == "Other cffff0000 Reds", "the name made plain for BagSmith's own sentences: " .. AH.SOURCES["x:other"].name)
	-- Automatic: BagSmith's own first; with none installed, the first registered
	check(AH:Source() == "x:myprices" and api.IsPriceSourceInUse("myprices") and not api.IsPriceSourceInUse("other"), "with no price addon of BagSmith's own, Automatic uses the first registered")
	n.db.priceSource = "x:other"; n:Fire("SETTINGS_CHANGED", "priceSource")
	check(AH:Source() == "x:other" and api.IsPriceSourceInUse("other"), "picked: x:<id>")
	n.db.priceSource = "auto"; n:Fire("SETTINGS_CHANGED", "priceSource")
	-- its answers, through the same test as every source's
	check(AH:Price({ itemID = 2589, link = "item:2589" }) == 1234 and AH:Price({ itemID = 2592 }) == 50 and AH:Price({ itemID = 1 }) == nil, "prices in copper each; none for an item it has none for")
	check(AH:AgeInfo({ itemID = 2589 }) == 2 and AH:AgeInfo({ itemID = 2592 }) == "unknown", "an age in days when it says one, unknown when not")
	check(AH:NoPriceText("Linen Cloth") == "My Prices has no price for Linen Cloth yet." and AH:ColumnText() == "Prices from My Prices.", "our words, naming it")
	-- the tooltip: no date, the source named
	n.db.tipAHPrice = true
	local tip = { lines = {} }
	function tip:AddDoubleLine(a, b) self.lines[#self.lines + 1] = a .. "=" .. tostring(b) end
	function tip:AddLine(a) self.lines[#self.lines + 1] = a end
	AH:AddTooltipLines(tip, { itemID = 2592, count = 1 })
	check(table.concat(tip.lines, " | "):find("From My Prices", 1, true), "the tooltip, a price with no date: From My Prices: " .. table.concat(tip.lines, " | "))
	-- bad answers are no price
	local odd = { "12", 0, -5, 0 / 0, math.huge, true }
	local i = 0
	api.RegisterPriceSource("Odd", "odd", function() i = i + 1; return odd[i] end)
	settle(M)   -- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: a source registered after load joins at the end of the frame)
	n.db.priceSource = "x:odd"; n:Fire("SETTINGS_CHANGED", "priceSource")
	local any = false
	for _ = 1, #odd do if AH:Price({ itemID = 1 }) then any = true end end
	check(not any, "a string, zero, below zero, NaN, infinity or true: no price")
	-- errors: switched off after five, said once, the next source used
	api.RegisterPriceSource("Broken", "broken", function() error("boom") end)
	settle(M)   -- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: a source registered after load joins at the end of the frame)
	n.db.priceSource = "x:broken"; n:Fire("SETTINGS_CHANGED", "priceSource")
	check(AH:Source() == "x:broken", "(setup) the broken one in use")
	local before = #M.log
	-- (by design since 2.0.0-beta33, the beta32 audit's BS32-01: a source switched off by its fifth error stops answering at
	-- once and is switched off at the end of that frame, so nothing changes source inside a pass; read after the frame)
	for _ = 1, 5 do AH:Price({ itemID = 1 }) end
	check(AH:Source() == "x:broken" and AH:Price({ itemID = 1 }) == nil, "five errors: it answers no more, still the source until the frame ends")
	settle(M)
	check(not AH:Installed("x:broken") and AH:Source() == "x:myprices", "five errors: switched off, the next source in use")
	check(#M.log == before + 1 and M.log[#M.log]:find("Broken kept failing to give prices, so BagSmith won't ask it again until you reload.", 1, true), "said once in chat: " .. tostring(M.log[#M.log]))   -- (by design since 2.3.0-beta1: the plain-words pass, batch 2 #12)
	for _ = 1, 5 do AH:Price({ itemID = 1 }) end
	check(#M.log == before + 1, "and only once")
	-- PricesChanged: a redraw, and the helpers told, while it is in use
	n.db.priceSource = "auto"; n:Fire("SETTINGS_CHANGED", "priceSource")
	local fired = 0
	n:OnSignal("PRICE_SOURCE_CHANGED", function(now) if now == "x:myprices" then fired = fired + 1 end end)
	check(api.PricesChanged("myprices") == true and api.PricesChanged("myprices") == true, "PricesChanged: true")
	settle(M)
	check(fired == 1, "two calls in a frame make one redraw and one notice: " .. fired)
	check(api.PricesChanged("other") == true and api.PricesChanged("nope") == false, "a source not in use: true, nothing to redraw; an unknown id: false")
	settle(M)
	check(fired == 1, "(nothing for one not in use)")
	-- one not in use first, then the one in use, in the same frame: the one in use still redraws
	api.PricesChanged("other"); api.PricesChanged("myprices")
	settle(M)
	check(fired == 2, "a source not in use calling first doesn't swallow the one in use: " .. fired)
	-- the saved choice: x:<id> is kept; a source that isn't there falls back to Automatic
	n.db.priceSource = "x:gone"; n:Fire("SETTINGS_CHANGED", "priceSource")
	check(AH:Source() == "x:myprices", "a registered source that isn't loaded: Automatic until it is")
	-- the eighth from addons is the last
	for k = 1, 4 do api.RegisterPriceSource("More " .. k, "more" .. k, function() return 1 end) end
	check(api.RegisterPriceSource("Ninth", "ninth", function() return 1 end) == false, "eight sources from addons at most")
	n.db.priceSource = "auto"
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the saved setting accepts a registered id, and Settings lists the source (each boot is a fresh game: the one
	-- booted last is the one whose globals stand, so each is used before the next)
	local n2 = boot("modern", { priceSource = "x:bad id!", tsmPrice = "Nope" })
	check(n2.db.priceSource == "auto" and n2.db.tsmPrice == "DBMarket", "a bad id, or a TSM price that isn't one: the defaults")
	local n, M = boot("modern", { priceSource = "x:myprices" })
	check(n.db.priceSource == "x:myprices", "priceSource keeps x:<id> across a reload")
	_G.BagSmith.API.RegisterPriceSource("My Prices", "myprices", function() return 99 end)
	-- one switched off after five errors is left out of the list
	_G.BagSmith.API.RegisterPriceSource("Flaky", "flaky", function() error("boom") end)
	settle(M)   -- (by design since 2.0.0-beta34, the beta33 re-audit's BS33-01: a source registered after load joins at the end of the frame)
	n.db.priceSource = "x:flaky"; n:Fire("SETTINGS_CHANGED", "priceSource")
	-- (by design since 2.0.0-beta33, the beta32 audit's BS32-01: a source switched off by its fifth error stops answering at
	-- once and is switched off at the end of that frame, so nothing changes source inside a pass; read after the frame)
	for _ = 1, 5 do n.AH:Price({ itemID = 1 }) end
	settle(M)
	n.db.priceSource = "x:myprices"; n:Fire("SETTINGS_CHANGED", "priceSource")
	check(not n.AH:Installed("x:flaky"), "(setup) Flaky switched off")
	local P = n.SettingsPanel
	P:Show(); settle(M); P:ShowPage("addons"); settle(M)
	local m = more(P, "Auction Prices")
	if m and not m.open then m:GetScript("OnClick")(m); settle(M) end
	local dd = row(P, "dropdown", "priceSource")
	local labels = {}
	for _, c in ipairs(dd and dd.choices or {}) do labels[#labels + 1] = c.label end
	check(dd and table.concat(labels, ",") == "Automatic,Auctionator (not installed),Blackthornes Tradeskills (not installed),TradeSkillMaster (not installed),My Prices", "Auction Price Source lists it after BagSmith's own, and not one switched off: " .. table.concat(labels, ","))
	local works = false
	for _, s in ipairs(texts(P)) do if s == "Works with: Auctionator (not installed), Blackthornes Tradeskills (not installed), TradeSkillMaster (not installed)" then works = true end end
	check(works, "Works with names BagSmith's own three")
	check(m and m.summary == "Using My Prices", "the card's line: Using My Prices")
	P:Hide()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. TradeSkillMaster, the third built-in source
------------------------------------------------------------------------
do
	local prices = { DBMarket = { [2589] = 400, [2592] = 900 }, DBMinBuyout = { [2589] = 350 }, DBRegionMarketAvg = { [2589] = 420 } }
	local tsm = fakeTSM(prices)
	local n, M = boot("modern", nil, { tsm = tsm })
	local AH = n.AH
	check(AH:Installed("tsm") and AH:Source() == "tsm" and AH:SourceName() == "TradeSkillMaster", "TSM_API there: TradeSkillMaster in use on Automatic")
	check(AH:Price({ itemID = 2589, link = "|cffffffff|Hitem:2589::::::::60:::::|h[Linen Cloth]|h|r" }) == 400, "Market Value by default, through ToItemString")
	check(AH:Price({ itemID = 2592 }) == 900 and tsm.calls[#tsm.calls] == "DBMarket i:2592", "an item known only by its number: i:<itemID>")
	check(AH:Price({ itemID = 2592, link = "not a link" }) == 900, "a link TSM refuses (it raises): the number instead")
	n:Set("tsmPrice", "DBMinBuyout")
	check(AH:Price({ itemID = 2589 }) == 350 and AH:Price({ itemID = 2592 }) == nil, "Minimum Buyout picked: its price, none where it has none")
	n:Set("tsmPrice", "DBRegionMarketAvg")
	check(AH:Price({ itemID = 2589 }) == 420, "Region Market Average")
	-- the tooltip names the price; the hint names the app
	n.db.tipAHPrice = true
	local tip = { lines = {} }
	function tip:AddDoubleLine(a, b) self.lines[#self.lines + 1] = a .. "=" .. tostring(b) end
	function tip:AddLine(a) self.lines[#self.lines + 1] = a end
	AH:AddTooltipLines(tip, { itemID = 2589, count = 1 })
	check(table.concat(tip.lines, " | "):find("From TradeSkillMaster (Region Market Average)", 1, true), "the tooltip: From TradeSkillMaster (Region Market Average): " .. table.concat(tip.lines, " | "))
	check(AH:NoPriceText("Wool Cloth") == "TradeSkillMaster has no price for Wool Cloth yet. Its prices come from the TSM Desktop App.", "no price: the TSM Desktop App")
	-- TSM Price in Settings while TSM is the source in use, picked or by Automatic
	local P = n.SettingsPanel
	P:Show(); settle(M); P:ShowPage("addons"); settle(M)
	local m = more(P, "Auction Prices")
	if m and not m.open then m:GetScript("OnClick")(m); settle(M) end
	local dd = row(P, "dropdown", "tsmPrice")
	local labels = {}
	for _, c in ipairs(dd and dd.choices or {}) do labels[#labels + 1] = c.label end
	check(dd and table.concat(labels, ",") == "Market Value,Minimum Buyout,Region Market Average", "TSM Price under the source, on Automatic: " .. table.concat(labels, ","))
	P:Hide()
	-- Automatic's order: Auctionator, Blackthornes Tradeskills, then TSM
	local n2, M2 = boot("modern", nil, { tsm = fakeTSM(prices), auctionator = fakeAuctionator(77) })
	check(n2.AH:Source() == "auctionator", "with Auctionator too: Auctionator first, so nobody's numbers change")
	n2:Set("priceSource", "tsm")
	check(n2.AH:Source() == "tsm" and n2.AH:Price({ itemID = 2589 }) == 400, "picked: TradeSkillMaster")
	local P2 = n2.SettingsPanel
	n2:Set("priceSource", "auto")
	P2:Show(); settle(M2); P2:ShowPage("addons"); settle(M2)
	local m2 = more(P2, "Auction Prices")
	if m2 and not m2.open then m2:GetScript("OnClick")(m2); settle(M2) end
	check(row(P2, "dropdown", "tsmPrice") == nil, "with Auctionator in use: no TSM Price")
	P2:Hide()
	check(n.db.tsmPrice ~= nil and boot("modern").db.tsmPrice == "DBMarket", "Market Value preselected")
	-- a TSM loaded after BagSmith is offered as soon as it is
	local n3, M3 = boot("modern")
	check(not n3.AH:Available(), "(setup) no source")
	_G.TSM_API = fakeTSM(prices)
	local cols = 0
	n3:OnSignal("SETTINGS_CHANGED", function(k) if k == "cols" then cols = cols + 1 end end)
	M3.fire("ADDON_LOADED", "TradeSkillMaster")
	check(cols == 1 and n3.AH:Source() == "tsm", "TradeSkillMaster loading late: offered at once")
	_G.TSM_API = nil
	-- the texts that named two addons name three
	check(n.AH.INSTALL_HINT == "Shows auction house prices from Auctionator, Blackthornes Tradeskills or TradeSkillMaster. Install one to use this column.", "the install hint names TradeSkillMaster")   -- (by design since 2.3.0-beta1: the plain-words pass, batch 1 #9 and audit #4)
	local toc = slurp("BagSmith/BagSmith.toc")
	check(toc:find("## OptionalDeps: Pawn, Auctionator, Blackthornes_TS, TradeSkillMaster, ItemTree, SharpiesGearJudge, ForeverLevelingBiS\n", 1, true), "the TOC loads TradeSkillMaster first when it's there")   -- (by design since 2.2.0-beta1: Sharpie's Gear Judge and Forever Leveling BiS join the optional addons, after ItemTree)
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 8. What plugins can do: Settings > Plugins and the README
------------------------------------------------------------------------
do
	local n, M = boot("modern")
	local P = n.SettingsPanel
	P:Show(); settle(M); P:ShowPage("plugins"); settle(M)
	local what, build = note(P, "What plugins can do"), note(P, "Build a plugin")
	local t = table.concat(texts(P), " / ")
	check(what ~= nil and t:find("Add marks to your item icons, like an upgrade arrow or a badge. / Add a column of their own to List view. / Bring auction prices from another addon. / Add their own options on this page, and their own /bs commands.", 1, true), "What plugins can do: " .. t)
	check(build ~= nil and t:find("Want to build on BagSmith? The guide and a starter plugin are in the docs folder on GitHub.", 1, true) and not t:find("docs/plugins", 1, true), "Build a plugin points at the docs folder on GitHub (not docs/plugins)")
	P:Hide()
	local readme = slurp("README.md")
	check(readme:find("### What you can build", 1, true) and readme:find("**Auction prices:** register as a price source", 1, true) and readme:find("The API never performs an item action", 1, true), "the README: What you can build")
	check(readme:find("Auctionator, Blackthornes Tradeskills or\n  TradeSkillMaster", 1, true), "and the three price addons")
	local api = slurp("BagSmith/Core/API.lua")
	check(not api:find("docs/plugins", 1, true) and api:find("docs/API.md is the reference", 1, true), "API.lua's header points at docs/API.md")
	local ref = slurp("docs/API.md")
	check(ref:find("# BagSmith.API 1.4 reference", 1, true) and ref:find("## Auction price sources (1.3)", 1, true) and ref:find("`RegisterPriceSource(name, id, getPrice)`", 1, true), "docs/API.md documents 1.3 (in the 1.4 reference)")   -- (by design since 2.2.0-beta1: the API is 1.4, which adds upgrade sources; 1.3's price sources are unchanged)
	check(slurp("docs/API-CHANGES.md"):find("## 1.3 (BagSmith 2.0.0)", 1, true) and slurp("docs/COMPATIBILITY.md"):find("## BagSmith 2.0 (API 1.3)", 1, true) and slurp("docs/EXAMPLES.md"):find("## An auction price source (BagSmith.API 1.3)", 1, true), "and its changes, compatibility and an example")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 9. The changelog, What's New and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	local top = (log:match("## 2%.0%.0\n(.-)\n## 1%.") or ""):gsub("\n  ", " ")   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	check(top:find("\n- Quick Setup: eleven short steps", 1, true), "Quick Setup: ten steps")   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth)
	check(top:find("\n- TradeSkillMaster prices: BagSmith can take auction prices from TradeSkillMaster too, as well as Auctionator and Blackthornes Tradeskills. Pick it in Settings > Addon Sources, and choose which of its prices to use: Market Value, Minimum Buyout or Region Market Average.\n", 1, true), "New: TradeSkillMaster prices")
	check(top:find("\n- Other addons can give BagSmith their auction prices. Pick one in Settings > Addon Sources, like the others. (For addon authors: BagSmith.API 1.3.)\n", 1, true), "New: other addons' prices")
	check(top:find("\n- Settings > Plugins says what plugins can do, and where to find the guide to building one.\n", 1, true), "New: what plugins can do")
	local long = false
	for line in (log:match("## 2%.0%.0\n(.-)\n## 1%.") .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = true end end   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	check(not long and not top:find("\226\128\148", 1, true), "no long line, no em dash")
	local n = boot("modern")
	local e = (function() for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "2.0.0" then return x end end return { items = {} } end)()   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.0 card found by its version, not its place)
	-- (by design since 2.0.0-beta32, Shweep: "can we somewhat condense the what's new verbage on tabs": ten bullets)
	check(e and e.v == "2.0.0" and #e.items == 10 and e.items[10]:find("TradeSkillMaster Prices:|r BagSmith can take auction prices from TradeSkillMaster too. Pick it in Settings > Addon Sources.", 1, true), "What's New: ten, TradeSkillMaster Prices the last")
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta32: the version moves on; the build day is the newest beta's set's to check)
	local beta = tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "")
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check(((beta and beta >= 31) or toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n"), "the TOC is 2.0.0-beta31 or later, with its build day")
end
