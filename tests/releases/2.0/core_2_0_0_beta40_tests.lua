-- ======== 2.0.0-beta40, the release candidate (Shweep, 3 Dec: "build") ========
-- His look at beta39 in the game (the Tabs page's reminder): "possibly should say hide/collapse if applicable for that
-- reminder / also will they auto collapse on bag close if travel mode is left on and that setting to hide them in travel
-- mode is true?". So, with his "build" on the plan:
--   1. The words follow what happens. With the handle (Collapsible Tabs on, the tabs outside the window), Hide Tabs in
--      Travel Mode collapses them to it: the reminder says "collapse", the fold's line and Quick Setup's column
--      "collapsed in Travel", the signpost's tooltip "collapsed ... Click the handle to show them" (and, shown with it,
--      that they collapse again on close). Without it, as in beta39: "hide", "hidden in Travel". The setting keeps its name.
--   2. Tabs shown with the handle in Travel Mode collapse again when the bags close (beta39: only when Travel Mode
--      changed). The saved fold outside Travel Mode is the player's and is kept, as before.
-- This build replaces beta39 as the release candidate.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local realTex = M.tex
	M.tex = function() local t = realTex(); t.SetRotation = function(self, r) self.rotation = r end; t.SetBlendMode = function(self, m) self.blend = m end; return t end
	if o.clicks then   -- the mock takes RegisterForClicks and keeps nothing: kept here, to be read
		local create = _G.CreateFrame
		_G.CreateFrame = function(...) local f = create(...); f.RegisterForClicks = function(self, ...) self.registeredClicks = { ... } end; return f end
	end
	_G.Auctionator, _G.BlackthornesTS_API, _G.TSM_API = nil, nil, nil
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice, _G.BagSmithDisenchantOffer = nil, nil, nil
	local prof = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do prof[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = prof }, whatsNewSeen = "2.0.0" }
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local n = M.loadAddon("BagSmith")
	n.version = "2.0.0"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false)
	for _ = 1, 5 do M.runTimers() end
	return n, M, n.SettingsPanel
end
local function tick(M) for _ = 1, 5 do M.runTimers() end end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function note(P) local t = shown(P, "pagetitle")[1]; return t and t.note and t.note:IsShown() and t.note or nil end
local function fold(P) for _, w in ipairs(shown(P, "fold")) do return w end end
local function row(P, pool, key) for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end
local function open(n, M) ToggleAllBags(); tick(M); return n.Window.main end
local HIDE = "Reminder: Tabs are currently set to hide in Travel Mode"
local FOLD = "Reminder: Tabs are currently set to collapse in Travel Mode"
local TIP = "Your tabs are hidden while Travel Mode is on. Right-click for the setting."
local TIP_FOLDED = "Your tabs are collapsed while Travel Mode is on. Click the handle to show them, or right-click for the setting."
local TIP_SHOWN = "Your tabs collapse again when you close your bags. Right-click for the setting."
local SIDE = { tabStyle = "text", tabPosition = "left", tabsCollapsible = true, tabsTravelHide = true }
local function with(t, more) local r = {}; for k, v in pairs(t) do r[k] = v end; for k, v in pairs(more or {}) do r[k] = v end; return r end

------------------------------------------------------------------------
-- 1. Settings: the reminder, the fold's line and Quick Setup's column say collapse with the handle, hide without
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local S0 = skin .. ": "
	local n, M, P = boot(skin, SIDE)
	P:Show(); M.runTimers(); P:ShowPage("sheets"); M.runTimers()
	local QS = n.QuickSetup
	local step = QS.STEPS[QS.IndexOf("collapsible")]
	-- each placement: what the reminder, the fold's line and Quick Setup's column say
	local cases = {
		{ "outside on a side, the handle on", {}, true, "Outside, collapsible, collapsed in Travel", "On, collapsed in Travel" },
		{ "the handle off", { tabsCollapsible = false }, false, "Outside, hidden in Travel", "Off, hidden in Travel" },
		{ "inside on a side", { tabsCollapsible = true, tabBottom = "inside" }, false, "Inside, hidden in Travel", "hidden in Travel" },
		{ "below the window", { tabPosition = "bottom", tabBottom = "below" }, true, "Below, collapsible, collapsed in Travel", "On, collapsed in Travel" },
		-- along the bottom on Auto: inside in Modern, below in Classic
		{ "the bottom on Auto", { tabBottom = "auto" }, skin == "classic", skin == "classic" and "Below, collapsible, collapsed in Travel" or "Inside, hidden in Travel",
			skin == "classic" and "On, collapsed in Travel" or "hidden in Travel" },
	}
	for _, c in ipairs(cases) do
		for k, v in pairs(c[2]) do n:Set(k, v) end
		M.runTimers()
		local b = note(P)
		check(P.TravelCollapses(n.db) == c[3], S0 .. c[1] .. ": collapses to the handle: " .. tostring(c[3]))
		check(b ~= nil and b.label.text == (c[3] and FOLD or HIDE), S0 .. c[1] .. ": the reminder: " .. tostring(b and b.label.text))
		check(fold(P) and fold(P).sum.text == c[4] and P.PlacementSummary(n.db) == c[4], S0 .. c[1] .. ": the fold's line: " .. tostring(fold(P) and fold(P).sum.text))
		check(QS.Says(step) == c[5], S0 .. c[1] .. ": Quick Setup's column: " .. QS.Says(step))
	end
	-- the link is the same link in both: it opens the fold at the switch
	n:Set("tabPosition", "left"); n:Set("tabBottom", "auto"); n:Set("tabsCollapsible", true); M.runTimers()
	local b = note(P)
	check(b and b.label.text == FOLD and b.tip == "Click to show the setting." and b.icon.texture == P.SIGNPOST, S0 .. "(setup) the collapse words, the same tooltip and signpost")
	check(b and b:GetWidth() == math.ceil(b.label:GetStringWidth() or 0) + 5 + 14, S0 .. "its width follows its words")
	P.moreOpen = {}; P:Refresh(); M.runTimers()
	b = note(P); b:GetScript("OnClick")(b); M.runTimers()
	check(P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] == true and row(P, "pick", "tabsTravelHide") ~= nil, S0 .. "clicked: the fold opens, the switch in view")
	-- the switch's own card there turns it off: no reminder, nothing in Travel on the line
	local sw = row(P, "pick", "tabsTravelHide")
	sw.cards[1]:GetScript("OnClick")(sw.cards[1]); M.runTimers()
	check(n.db.tabsTravelHide == false and note(P) == nil and fold(P).sum.text == "Outside, collapsible" and QS.Says(step) == "On", S0 .. "turned off: no reminder; the line: " .. fold(P).sum.text)
	-- the Collapsible Tabs card turned off on the page: the words change there and then
	n:Set("tabsTravelHide", true); M.runTimers()
	check(note(P) and note(P).label.text == FOLD, S0 .. "(on again: collapse)")
	local co = row(P, "pick", "tabsCollapsible")
	co.cards[1]:GetScript("OnClick")(co.cards[1]); M.runTimers()
	check(n.db.tabsCollapsible == false and note(P) and note(P).label.text == HIDE and fold(P).sum.text == "Outside, hidden in Travel", S0 .. "Collapsible Tabs turned off on the page: hide, there and then")
	-- No Tabs: nothing to remind, the line says the tabs are off
	n:Set("tabsCollapsible", true); n:Set("tabsHidden", true); M.runTimers()
	check(note(P) == nil and fold(P).sum.text == "Your tabs are off", S0 .. "No Tabs: no reminder")
	check(P.TRAVEL_REMINDER == HIDE and P.TRAVEL_REMINDER_FOLD == FOLD and QS.SAYS_TRAVEL == "hidden in Travel" and QS.SAYS_TRAVEL_FOLD == "collapsed in Travel", S0 .. "the words")
	check(P.TravelCollapses(nil) == false, S0 .. "no profile: false")
	check((n.errors or 0) == 0, S0 .. "no errors")
end

------------------------------------------------------------------------
-- 2. The signpost's tooltip says what Travel Mode does to the tabs
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local S0 = skin .. ": "
	local n, M, P = boot(skin, SIDE, { clicks = true })
	local W = open(n, M)
	local s, h = W.btnTravel, W.tabHandle
	local function tip() GameTooltip.lines = {}; s:GetScript("OnEnter")(s); local l = table.concat(GameTooltip.lines or {}, " | "); s:GetScript("OnLeave")(s); return l end
	local function says(l) return (l:find(TIP_FOLDED, 1, true) and "folded" or "") .. (l:find(TIP_SHOWN, 1, true) and "shown" or "") .. (l:find(TIP, 1, true) and "hidden" or "") end
	check(says(tip()) == "" and W:TabsTravelTip() == nil, S0 .. "Travel Mode off: as before")
	s:GetScript("OnClick")(s, "LeftButton"); tick(M)
	check(W:TravelOn() and W.tabsAway == "fold" and not W.tabs:IsShown() and h:IsShown() and h.folded, S0 .. "(setup) Travel Mode on: collapsed to the handle")
	local l = tip()
	check(says(l) == "folded" and l:find(n:TravelTip(), 1, true) ~= nil, S0 .. "collapsed: the tooltip says so, and the handle: " .. l)
	-- shown with the handle: they come back until the bags close
	h:GetScript("OnClick")(h); tick(M)
	check(W.tabs:IsShown() and not h.folded and n.ui.tabsTravelShown == true, S0 .. "(setup) the handle clicked: shown")
	check(says(tip()) == "shown", S0 .. "shown with the handle: the tooltip says they collapse again on close")
	h:GetScript("OnClick")(h); tick(M)
	check(not W.tabs:IsShown() and says(tip()) == "folded", S0 .. "collapsed again by the handle: as collapsed")
	-- the right-click opens the setting, as in beta39
	s:GetScript("OnClick")(s, "RightButton"); tick(M)
	check(P.frame and P.frame:IsShown() and P.page == "sheets" and row(P, "pick", "tabsTravelHide") ~= nil and n.db.travelMode == true, S0 .. "right-click: Settings at the switch; Travel Mode as it was")
	-- the reminder in Settings agrees
	check(note(P) and note(P).label.text == FOLD, S0 .. "and the reminder there says collapse")
	P:Hide(); tick(M)
	-- without the handle: hidden, as beta39 said
	n:Set("tabsCollapsible", false); tick(M)
	check(W.tabsAway == "hide" and says(tip()) == "hidden", S0 .. "the handle off: hidden")
	n:Set("tabsCollapsible", true); n:Set("tabBottom", "inside"); tick(M)
	check(W.tabsAway == "hide" and says(tip()) == "hidden", S0 .. "inside the window: hidden")
	-- along the bottom on Auto: inside in Modern (hidden), below in Classic (collapsed)
	n:Set("tabPosition", "bottom"); n:Set("tabBottom", "auto"); tick(M)
	local want = skin == "classic" and "folded" or "hidden"
	check(says(tip()) == want and (W.tabsAway == "fold") == (skin == "classic"), S0 .. "along the bottom on Auto: " .. want)
	check((says(tip()) == "folded") == P.TravelCollapses(n.db), S0 .. "the tooltip and Settings agree")
	n:Set("tabBottom", "below"); tick(M)
	check(says(tip()) == "folded" and W.tabsAway == "fold" and P.TravelCollapses(n.db), S0 .. "below the window: collapsed, both agree")
	-- held off at a vendor: nothing extra
	n.ui.travelHold = n.ui.travelHold or {}; n.ui.travelHold.vendor = true
	check(says(tip()) == "" and W:TabsTravelTip() == nil, S0 .. "held off: nothing extra")
	n.ui.travelHold.vendor = nil
	local V = n.View
	check(V.TRAVEL_TABS_TIP == TIP and V.TRAVEL_TABS_FOLDED_TIP == TIP_FOLDED and V.TRAVEL_TABS_SHOWN_TIP == TIP_SHOWN, S0 .. "the words")
	check(s.registeredClicks ~= nil and table.concat(s.registeredClicks, ",") == "LeftButtonUp,RightButtonUp", S0 .. "right clicks taken, as before")
	check((n.errors or 0) == 0, S0 .. "no errors")
end

------------------------------------------------------------------------
-- 3. Shown with the handle in Travel Mode: collapsed again when the bags close
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local S0 = skin .. ": "
	local n, M = boot(skin, with(SIDE, { travelMode = true }))
	local W = open(n, M)
	local h = W.tabHandle
	check(W:TravelOn() and not W.tabs:IsShown() and h.folded, S0 .. "(setup) Travel Mode on, opened: collapsed")
	h:GetScript("OnClick")(h); tick(M)
	check(W.tabs:IsShown() and n.ui.tabsTravelShown == true, S0 .. "(setup) shown with the handle")
	-- the bank window closing is not the bags closing
	n.Window.bank.frame:Show(); tick(M); n.Window.bank.frame:Hide(); tick(M)
	check(n.ui.tabsTravelShown == true and W.tabs:IsShown(), S0 .. "the bank window shown and closed: still shown")
	n.Window:Hide(); tick(M)
	check(not W.frame:IsShown() and n.ui.tabsTravelShown == nil, S0 .. "the bags closed: shown no longer")
	check(n.db.travelMode == true and n.db.tabsFolded == false and n.db.tabsTravelHide == true and n.db.tabsCollapsible == true, S0 .. "nothing saved changed: Travel Mode on, the saved fold as it was")
	W = open(n, M)
	check(W.frame:IsShown() and not W.tabs:IsShown() and h.folded and W.tabsAway == "fold", S0 .. "opened again: collapsed to the handle")
	-- the window's own close (Escape, its close button) is the same close
	h:GetScript("OnClick")(h); tick(M)
	check(W.tabs:IsShown(), S0 .. "(setup) shown again")
	W.frame:Hide(); tick(M)
	ToggleAllBags(); tick(M)
	check(W.frame:IsShown() and not W.tabs:IsShown() and h.folded, S0 .. "closed by the window itself and opened: collapsed")
	-- left collapsed: opening and closing changes nothing
	n.Window:Hide(); tick(M); W = open(n, M)
	check(not W.tabs:IsShown() and h.folded and n.ui.tabsTravelShown == nil, S0 .. "collapsed through a close: still collapsed")
	-- Travel Mode off: the saved fold is the player's, and a close keeps it, folded or open
	n:Set("travelMode", false); tick(M)
	check(W.tabs:IsShown() and not h.folded, S0 .. "(setup) Travel Mode off: open, as saved")
	h:GetScript("OnClick")(h); tick(M)
	check(n.db.tabsFolded == true and not W.tabs:IsShown(), S0 .. "(setup) folded by the handle, saved")
	n.Window:Hide(); tick(M); W = open(n, M)
	check(n.db.tabsFolded == true and not W.tabs:IsShown() and h.folded, S0 .. "outside Travel Mode, closed and opened: still folded")
	h:GetScript("OnClick")(h); tick(M)
	n.Window:Hide(); tick(M); W = open(n, M)
	check(n.db.tabsFolded == false and W.tabs:IsShown() and not h.folded, S0 .. "and open stays open")
	-- Hide Tabs in Travel Mode off: Travel Mode keeps the saved fold too
	n:Set("tabsTravelHide", false); n:Set("travelMode", true); tick(M)
	check(W:TravelOn() and W.tabs:IsShown(), S0 .. "Hide Tabs in Travel Mode off: Travel Mode leaves them out")
	n.Window:Hide(); tick(M); W = open(n, M)
	check(W.tabs:IsShown() and n.db.tabsFolded == false, S0 .. "and a close leaves them out")
	check((n.errors or 0) == 0, S0 .. "no errors")
end

------------------------------------------------------------------------
-- 4. The notes and the TOC
------------------------------------------------------------------------
do
	local cl = slurp("BagSmith/CHANGELOG.md")
	local top = (cl:match("## 2%.0%.0\n(.-)\n## 1%.") or ""):gsub("\n  ", " ")   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	check(top:find("\n- Hide Tabs in Travel Mode: hides your tabs while Travel Mode (the signpost by the close button) is on, giving your items more room. With Collapsible Tabs on, they collapse to the handle instead: click it to bring them back anytime, and they collapse again when you close your bags. While it's on, Settings > Tabs reminds you, and so does the signpost's tooltip in Travel Mode: right-click the signpost to go to the setting.\n", 1, true) ~= nil,
		"the CHANGELOG: with the handle they collapse, and again when the bags close")
	for line in (cl:match("## 2%.0%.0\n(.-)\n## 1%.") or ""):gmatch("[^\n]+") do   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
		if #line > 116 then check(false, "a 2.0.0 line over 116: " .. line) end
	end
	for _, f in ipairs({ "BagSmith/CHANGELOG.md", "BagSmith/Frames/SettingsPanel.lua", "BagSmith/Frames/View.lua", "BagSmith/Frames/QuickSetup.lua" }) do
		check(not slurp(f):find("\226\128\148", 1, true), f .. ": no em dashes")
	end
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta41: the version moves on; this build's set pins it and its date)
	-- (by design since 2.0.0: the release itself, 2.0.0 with no beta mark, is later than any beta)
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local v = (toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and math.huge or tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "0")
	check(v >= 40 and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "the TOC is 2.0.0-beta40 or later, with a date")
end
