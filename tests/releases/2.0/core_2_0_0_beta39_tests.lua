-- ======== 2.0.0-beta39, the release candidate (Shweep, 3 Dec: "build + that fix") ========
-- His feedback on beta38 (a screenshot of Settings > Tabs' header): "update Placement and Collapsing to Placement,
-- Collapsing & Hiding"; "a small red "Reminder: Tabs are currently set to hide in Travel Mode (icon)" when applicable as I
-- fear a player forgetting and thinking there is a bug when they can't make them show up w/out leaving travel mode"; on
-- the mockup, "I do like A" (at the right of the title's line); "now my concern is a player finding the setting"; "also
-- from that setting page them finding where to undo it". And the beta38 audit's BS38-01 (Low): What's New over outside
-- tabs but short of the bags' body was not moved; with its note, a card opened by hand with the bags already open at the
-- left edge kept the left place. So:
--   1. The fold is Placement, Collapsing & Hiding; its old name still finds it.
--   2. Hide Tabs in Travel Mode on (the tabs not off): a red reminder at the right of the Tabs page's title, a link that
--      opens the fold at the switch.
--   3. In the bag window, while Travel Mode has the tabs put away: the signpost's tooltip says so, and a right-click
--      opens Settings at the switch.
--   4. What's New clears the bags' tabs too, and WN:Open takes the side with room.
-- This build replaces beta38 as the release candidate.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local G
	if o.layout then G = dofile("tests/layout.lua"); G.mode = o.mode or "fresh"; G.install(M); G.screen(o.w or 1920, o.h or 1080) end
	if o.clicks then   -- the mock takes RegisterForClicks and keeps nothing: kept here, to be read
		local create = _G.CreateFrame
		_G.CreateFrame = function(...) local f = create(...); f.RegisterForClicks = function(self, ...) self.registeredClicks = { ... } end; return f end
	end
	_G.Auctionator, _G.BlackthornesTS_API, _G.TSM_API = nil, nil, nil
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice, _G.BagSmithDisenchantOffer = nil, nil, nil
	local prof = { skin = o.skin or "modern" }
	for k, v in pairs(o.profile or {}) do prof[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = prof }, whatsNewSeen = o.seen or "2.0.0" }
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local n = M.loadAddon("BagSmith")
	n.version = "2.0.0"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false)
	for _ = 1, 5 do M.runTimers() end
	return n, M, n.SettingsPanel, G
end
local function tick(M) for _ = 1, 5 do M.runTimers() end end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function note(P) local t = shown(P, "pagetitle")[1]; return t and t.note and t.note:IsShown() and t.note or nil end
local function fold(P) for _, w in ipairs(shown(P, "fold")) do return w end end
local function row(P, pool, key) for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end
local function same(c, r, g, b) return c and math.abs(c[1] - r) < 1e-6 and math.abs(c[2] - g) < 1e-6 and math.abs(c[3] - b) < 1e-6 end
local REMINDER = "Reminder: Tabs are currently set to hide in Travel Mode"
local TIP = "Your tabs are hidden while Travel Mode is on. Right-click for the setting."

------------------------------------------------------------------------
-- 1. The fold's name
------------------------------------------------------------------------
do
	local n, M, P = boot()
	check(P.PLACEMENT_FOLD == "Placement, Collapsing & Hiding" and P.PLACEMENT_FOLD_WAS == "Placement and Collapsing", "the fold is Placement, Collapsing & Hiding")
	P:Show(); M.runTimers(); P:ShowPage("sheets"); M.runTimers()
	local f = fold(P)
	check(f and f.title == "Placement, Collapsing & Hiding", "Settings > Tabs draws it by its new name: " .. tostring(f and f.title))
	-- (by design since 2.1.0-beta1: each release's NEW list replaces the last; 2.0's named the fold by its new name, 2.1's by neither)
	check(P.NEW.release ~= "2.0" and P.NEW.heads["sheets/Placement, Collapsing & Hiding"] == nil and P.NEW.heads["sheets/Placement and Collapsing"] == nil, "its NEW tag went by its new name in 2.0; 2.4's list names neither")   -- (by design since 2.2.0-beta1: each release's NEW list replaces the last; it is 2.2's now)   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	-- a link that names it, by either name, or names a setting in it, opens it
	for _, name in ipairs({ "Placement, Collapsing & Hiding", "Placement and Collapsing", "Hide Tabs in Travel Mode" }) do
		P.moreOpen = {}; P:Hide(); M.runTimers()
		local ok = P:Open("sheets", name); M.runTimers()
		check(ok and P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] == true and row(P, "pick", "tabsTravelHide") ~= nil, "a link naming \"" .. name .. "\" opens it, the switch in view")
	end
	-- search finds all three it holds by its name, new or old, and by the new word
	for _, q in ipairs({ "placement, collapsing & hiding", "placement and collapsing", "hiding" }) do
		P:SetQuery(q); M.runTimers()
		check(row(P, "pick", "tabBottom") ~= nil and row(P, "pick", "tabsCollapsible") ~= nil and row(P, "pick", "tabsTravelHide") ~= nil and row(P, "pick", "tabPosition") == nil,
			"search \"" .. q .. "\" finds the three it holds, not Tab Position")
	end
	-- a setting's own name finds that setting alone, as before
	P:SetQuery("tab placement"); M.runTimers()
	check(row(P, "pick", "tabBottom") ~= nil and row(P, "pick", "tabsTravelHide") == nil, "search \"tab placement\": Tab Placement alone")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The reminder on Settings > Tabs
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot({ skin = skin })
	P:Show(); M.runTimers(); P:ShowPage("sheets"); M.runTimers()
	check(note(P) == nil, skin .. ": Hide Tabs in Travel Mode off: no reminder")
	n:Set("tabsTravelHide", true); M.runTimers()
	local b = note(P)
	check(b ~= nil and b.label.text == REMINDER and b.icon.texture == P.SIGNPOST, skin .. ": on: the reminder and the signpost, on the title's line")
	local t = shown(P, "pagetitle")[1]
	check(b and b.points[1][1] == "RIGHT" and b.points[1][2] == t and b.points[1][3] == "RIGHT" and b.icon.points[1][1] == "RIGHT", skin .. ": at the right end of the title's line, the icon last")
	check(b and same(b.label.textColor, 0.91, 0.36, 0.31) and same(b.icon.vertexColor or b.icon.color, 0.91, 0.36, 0.31) and not b.line:IsShown(), skin .. ": in the soft red, no underline at rest")
	-- pointed at: brighter, underlined, a tooltip
	b:GetScript("OnEnter")(b)
	check(same(b.label.textColor, 1, 0.52, 0.46) and b.line:IsShown() and GameTooltip.shown and GameTooltip.owner == b and b.tip == "Click to show the setting.", skin .. ": pointed at: brighter, underlined, \"Click to show the setting.\"")
	b:GetScript("OnLeave")(b)
	check(same(b.label.textColor, 0.91, 0.36, 0.31) and not b.line:IsShown() and not GameTooltip.shown, skin .. ": and back")
	-- clicked: the fold opens at the switch
	P.moreOpen = {}; P:Refresh(); M.runTimers()
	check(row(P, "pick", "tabsTravelHide") == nil, skin .. ": (setup) the fold closed: the switch out of sight")
	b = note(P)
	b:GetScript("OnClick")(b); M.runTimers()
	check(P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] == true and row(P, "pick", "tabsTravelHide") ~= nil and P.page == "sheets", skin .. ": clicked: the fold opens, the switch in view")
	-- turned off there: the reminder goes
	local sw = row(P, "pick", "tabsTravelHide")
	sw.cards[1]:GetScript("OnClick")(sw.cards[1]); M.runTimers()
	check(n.db.tabsTravelHide == false and note(P) == nil, skin .. ": turned off there: the reminder goes")
	-- No Tabs: nothing to remind
	n:Set("tabsTravelHide", true); n:Set("tabsHidden", true); M.runTimers()
	check(note(P) == nil, skin .. ": No Tabs: no reminder")
	n:Set("tabsHidden", false); M.runTimers()
	check(note(P) ~= nil, skin .. ": tabs back: the reminder again")
	-- another page: none (the title's row is shared)
	P:ShowPage("look"); M.runTimers()
	check(note(P) == nil, skin .. ": another page: none")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. The signpost in the bag window
------------------------------------------------------------------------
do
	local n, M, P = boot({ clicks = true, profile = { tabStyle = "text", tabPosition = "left" } })
	n.Window:Show(); tick(M)
	local W = n.Window.main
	local s = W.btnTravel
	local function tip() GameTooltip.lines = {}; s:GetScript("OnEnter")(s); local l = table.concat(GameTooltip.lines or {}, " | "); s:GetScript("OnLeave")(s); return l end
	check(not tip():find(TIP, 1, true), "Hide Tabs in Travel Mode off: the tooltip as before")
	n:Set("tabsTravelHide", true); M.runTimers()
	check(not W:TravelOn() and not tip():find(TIP, 1, true), "on, but Travel Mode off: as before")
	s:GetScript("OnClick")(s, "LeftButton"); tick(M)
	check(n.db.travelMode == true and W:TravelOn() and W:TabsTravelHidden(), "(setup) the signpost clicked: Travel Mode on, the tabs put away")
	local l = tip()
	check(l:find(n:TravelTip(), 1, true) ~= nil and l:find(TIP, 1, true) ~= nil, "the tooltip says the tabs are hidden, and to right-click: " .. l)
	check(not (P.frame and P.frame:IsShown()), "(Settings closed)")
	s:GetScript("OnClick")(s, "RightButton"); tick(M)
	check(P.frame and P.frame:IsShown() and P.page == "sheets" and P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] == true and row(P, "pick", "tabsTravelHide") ~= nil and n.db.travelMode == true,
		"right-click: Settings > Tabs, the fold open at the switch; Travel Mode as it was")
	-- held off (at a vendor): the tabs show; nothing extra
	P:Hide(); tick(M)
	n.ui.travelHold = n.ui.travelHold or {}; n.ui.travelHold.vendor = true
	check(not W:TabsTravelHidden() and not tip():find(TIP, 1, true), "Travel Mode held off: nothing extra")
	s:GetScript("OnClick")(s, "RightButton"); tick(M)
	check(not (P.frame and P.frame:IsShown()) and n.db.travelMode == true, "and a right-click does nothing")
	n.ui.travelHold.vendor = nil
	-- No Tabs: nothing to undo
	n:Set("tabsHidden", true); M.runTimers()
	check(not W:TabsTravelHidden() and not tip():find(TIP, 1, true), "No Tabs: nothing extra")
	n:Set("tabsHidden", false); M.runTimers()
	-- Travel Mode off again by a left click, as always
	s:GetScript("OnClick")(s, "LeftButton"); tick(M)
	check(n.db.travelMode == false and not W:TabsTravelHidden(), "a left click still turns Travel Mode off")
	s:GetScript("OnClick")(s, "RightButton"); tick(M)
	check(not (P.frame and P.frame:IsShown()), "Travel Mode off: a right-click does nothing")
	check(s.registeredClicks ~= nil and table.concat(s.registeredClicks, ",") == "LeftButtonUp,RightButtonUp", "the signpost takes right clicks as well as left")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. BS38-01: What's New clears the bags' tabs too
------------------------------------------------------------------------
local function box(f) return { f:GetLeft(), f:GetBottom(), f:GetRight(), f:GetTop() } end
local function hits(a, b) return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4] end
do
	-- the auditor's case: named tabs outside on the left, the bags' body clear of the card, the tabs under it
	local n, M = boot({ layout = true, seen = "1.12.4", profile = { sizeMode = "fixed", fixW = 650, fixH = 620, tabPosition = "left", tabBottom = "below", tabStyle = "both", point = { "TOPLEFT", "UIParent", "BOTTOMLEFT", 1226, 820 } } })
	SlashCmdList.BAGSMITH("new"); tick(M)
	local f = _G.BagSmithWhatsNew
	check(f:IsShown() and f.points[1][1] == "CENTER" and f.placed, "(setup) by hand, at the middle of the screen")
	n.Window:Show(); tick(M)
	local W = n.Window.main
	local under = 0
	for _, t in ipairs(W.tabButtons or {}) do if t:IsShown() and hits(box(f), box(t)) then under = under + 1 end end
	check(W:TabsPast("left") > 0 and not hits(box(f), box(W.frame)) and under == 0 and f.points[1][1] == "TOPRIGHT" and f:GetRight() <= W.frame:GetLeft() - W:TabsPast("left"),
		"fixed: the card moved past the tabs on the bags' left: no tab under it (" .. table.concat(box(f), ",") .. ")")
	check((n.errors or 0) == 0, "no errors")
	-- tabs below the window, the card over them only
	local n2, M2 = boot({ layout = true, seen = "1.12.4", skin = "classic", profile = { sizeMode = "fixed", fixW = 650, fixH = 400, tabPosition = "bottom", tabBottom = "below", tabStyle = "text", point = { "TOPLEFT", "UIParent", "BOTTOMLEFT", 700, 1000 } } })
	SlashCmdList.BAGSMITH("new"); tick(M2)
	local f2 = _G.BagSmithWhatsNew
	n2.Window:Show(); tick(M2)
	local W2 = n2.Window.main
	local strip = W2.tabs and W2.tabs:IsShown() and box(W2.tabs)
	check(strip and strip[2] < W2.frame:GetBottom() and not hits(box(f2), strip) and not hits(box(f2), box(W2.frame)), "tabs below the window: the card clear of the strip too (" .. table.concat(box(f2), ",") .. ")")
	check((n2.errors or 0) == 0, "no errors")
end
do
	-- a place read before the game has laid the bags out again is not used: the stale model answers where they stood
	-- (IsRectValid false), here over the card; where they stand now is clear of it
	local n, M, P, G = boot({ layout = true, mode = "stale", w = 1920, h = 1080, profile = { point = { "CENTER", "UIParent", "CENTER", 0, 60 } } })
	SlashCmdList.BAGSMITH("new"); tick(M)
	local f, m = _G.BagSmithWhatsNew, n.Window.main.frame
	n.Window:Show(); tick(M)
	f:ClearAllPoints(); f:SetPoint("CENTER", UIParent, "CENTER", 0, 80); f.placed = true; tick(M)
	check(hits(box(f), box(m)), "(setup) the card over the bags, both laid out")
	m:ClearAllPoints(); m:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 1300, -100)   -- (by design since 2.7.0-beta9: 1300, was 1250; the card is 612 wide, was 512, and reaches 1266)
	check(not m:IsRectValid() and hits(box(f), box(m)), "(setup) the bags moved, not laid out yet: the model reads their old place")
	check(n.WhatsNew:Follow() == false and f.points[1][1] == "CENTER", "not laid out yet: nothing moves on a stale place")
	tick(M)
	check(m:IsRectValid() and not hits(box(f), box(m)) and n.WhatsNew:Follow() == false and f.points[1][1] == "CENTER", "laid out: clear of the card, so nothing to move")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the audit's note: the bags already open at the left edge, then What's New by hand: on their right
	local n, M = boot({ layout = true, w = 1440, h = 900, profile = { point = { "TOPLEFT", "UIParent", "TOPLEFT", 20, -100 } } })
	n.Window:Show(); tick(M)
	n.WhatsNew:ShowLatest(); tick(M)
	local f, m = _G.BagSmithWhatsNew, n.Window.main.frame
	check(f.points[1][1] == "TOPLEFT" and f.points[1][3] == "TOPRIGHT" and f:GetLeft() >= m:GetRight() and f:GetRight() <= 1440, "the bags open at the left edge: opened on their right (it stood past the screen's edge)")
	-- with room on the left, as before
	local n2, M2 = boot({ layout = true })
	n2.Window:Show(); tick(M2)
	n2.WhatsNew:ShowLatest(); tick(M2)
	local f2 = _G.BagSmithWhatsNew
	check(f2.points[1][1] == "TOPRIGHT" and f2.points[1][3] == "TOPLEFT" and f2:GetLeft() >= 0, "with room: on the bags' left, as before")
	-- no way to read where the bags stand: the left, as before
	local n3, M3 = boot()
	n3.Window:Show(); tick(M3)
	n3.Window.main.frame.GetLeft = nil
	n3.WhatsNew:ShowLatest(); tick(M3)
	check(_G.BagSmithWhatsNew.points[1][1] == "TOPRIGHT" and (n3.errors or 0) == 0, "no geometry: the left, as before, without an error")
	for _, x in ipairs({ n, n2 }) do check((x.errors or 0) == 0, "no errors") end
end

------------------------------------------------------------------------
-- 5. The notes and the version
------------------------------------------------------------------------
do
	local cl = slurp("BagSmith/CHANGELOG.md"):gsub("\n  ", " ")
	check(cl:find("Tab Placement (Settings > Tabs > Placement, Collapsing & Hiding) puts your tabs", 1, true) ~= nil and cl:find("Collapsible Tabs (Settings > Tabs > Placement, Collapsing & Hiding) adds a handle", 1, true) ~= nil
		and not cl:find("Placement and Collapsing", 1, true), "the CHANGELOG names the fold by its new name")
	check(cl:find("While it's on, Settings > Tabs reminds you, and so does the signpost's tooltip in Travel Mode: right-click the signpost to go to the setting.", 1, true) ~= nil, "and says the reminder and the signpost")
	for _, f in ipairs({ "BagSmith/CHANGELOG.md", "BagSmith/Frames/SettingsPanel.lua", "BagSmith/Frames/View.lua", "BagSmith/Frames/WhatsNew.lua" }) do
		check(not slurp(f):find("\226\128\148", 1, true), f .. ": no em dashes")
	end
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta40: the version moves on; this build's set pins it and its date)
	-- (by design since 2.0.0: the release itself, 2.0.0 with no beta mark, is later than any beta)
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local v = (toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and math.huge or tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "0")
	check(v >= 39 and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "the TOC is 2.0.0-beta39 or later, with a date")
end
