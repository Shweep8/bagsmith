-- ======== 2.0.0-beta38, the release candidate (Shweep, 3 Dec: "build w/ A"; asked whether it should be the release
-- candidate: yes, this fix and nothing else, then frozen) ========
-- The audit of beta37: "keep in beta until the exact release build passes the native WoW Forever checks"; BS36-01
-- fixed; one new finding, confirmed first by rerunning the auditor's probe on the audited build:
--   BS37-01 (Low): a visible What's New card can cover the bags. Opened by hand with the bags closed it stands at the
--     middle of the screen, and since beta37 WN:Check leaves a showing card where it is, so the bags opening could put
--     them under it (on a narrow screen, or with the bags saved at the centre). Their recommendation: keep the guard;
--     move only an untouched card in BagSmith's place, only when it covers the newly opened bags and there is room, not
--     through WN:Open, keeping its tab, scroll, by-hand or by-itself, and a place the player chose. Now (his A): a frame
--     after the bags open, WN:Follow moves such a card beside them, to their left where it fits, else their right, and
--     leaves it if neither has room; a drag makes the place the player's.
-- The geometry comes from tests/layout.lua (the frames' anchors and sizes, as the auditor's probe works it out), with
-- the screen's size set per case. The auditor's probe (docs/plugins/audit-2.0.0-beta37/card-state-layout.lua in the dev
-- kit) is adapted there as card-state-layout-b38.lua.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local CENTRE = { "CENTER", "UIParent", "CENTER", 0, 60 }
local LEFT_EDGE = { "TOPLEFT", "UIParent", "TOPLEFT", 20, -100 }
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = "fresh"; G.install(M); G.screen(o.w or 1920, o.h or 1080)
	_G.Auctionator, _G.BlackthornesTS_API, _G.TSM_API = nil, nil, nil
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice, _G.BagSmithDisenchantOffer = nil, nil, nil
	local prof = { skin = o.skin or "modern", point = o.point }
	for k, v in pairs(o.profile or {}) do prof[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = prof }, whatsNewSeen = o.seen or "1.12.4" }
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local n = M.loadAddon("BagSmith")
	n.version = "2.0.0"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false)
	for _ = 1, 5 do M.runTimers() end
	return n, M, G
end
local function tick(M) for _ = 1, 5 do M.runTimers() end end
local function box(f) return { f:GetLeft(), f:GetBottom(), f:GetRight(), f:GetTop() } end
local function overlap(a, b) return math.max(0, math.min(a[3], b[3]) - math.max(a[1], b[1])), math.max(0, math.min(a[4], b[4]) - math.max(a[2], b[2])) end
local function covers(f, m) local x, y = overlap(box(f), box(m)); return x > 0 and y > 0 end
-- the card opened by hand with the bags closed, on its second tab, scrolled, its copy field open
local function byHand(n, M)
	SlashCmdList.BAGSMITH("new"); tick(M)
	local f = _G.BagSmithWhatsNew
	n.WhatsNew:Select(2); tick(M)
	f.body:SetVerticalScroll(34)
	n.WhatsNew:StartCopy(); tick(M)
	return f
end
local function kept(n, f) return f:IsShown() and f.sel == 2 and f.body.verticalScroll == 34 and f.url:IsShown() and not n.WhatsNew.auto end

------------------------------------------------------------------------
-- 1. BS37-01: the auditor's cases, and the two sides
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local cases = {
		{ tag = "1920x1080, the bags where they start", w = 1920, h = 1080, want = "stays" },
		{ tag = "1440x900, the bags where they start", w = 1440, h = 900, want = "left" },
		{ tag = "1920x1080, the bags saved at the centre", w = 1920, h = 1080, point = CENTRE, want = "left" },
		{ tag = "1440x900, the bags at the left edge", w = 1440, h = 900, point = LEFT_EDGE, want = "right" },
		{ tag = "1100x900, the bags at the centre (no room either side)", w = 1100, h = 900, point = CENTRE, want = "stays, covering" },
	}
	for _, c in ipairs(cases) do
		local tag = skin .. ", " .. c.tag
		local n, M = boot({ skin = skin, w = c.w, h = c.h, point = c.point })
		local f = byHand(n, M)
		check(f:IsShown() and f.points[1][1] == "CENTER" and f.placed == true and not n.WhatsNew.auto, tag .. ": (setup) by hand, at the middle of the screen, BagSmith's place")
		n.Window:Show(); tick(M)
		local m = n.Window.main.frame
		local where = f.points[1]
		if c.want == "stays" then
			check(where[1] == "CENTER" and not covers(f, m), tag .. ": not over the bags: it stays where it is")
		elseif c.want == "left" then
			check(where[1] == "TOPRIGHT" and where[2] == m and where[3] == "TOPLEFT" and not covers(f, m) and f:GetLeft() >= 0, tag .. ": over the bags: moved to their left, clear of them (" .. table.concat(box(f), ",") .. ")")
		elseif c.want == "right" then
			check(where[1] == "TOPLEFT" and where[2] == m and where[3] == "TOPRIGHT" and not covers(f, m) and f:GetRight() <= c.w, tag .. ": no room on the left: moved to their right (" .. table.concat(box(f), ",") .. ")")
		else
			check(where[1] == "CENTER" and covers(f, m), tag .. ": no room on either side: it stays (the player can drag it)")
		end
		check(kept(n, f), tag .. ": its tab, scroll and copy field kept, still opened by hand")
		-- the bags closed and opened again: no further move while it is clear of them
		local before = table.concat(box(f), ",")
		n.Window:Hide(); tick(M); n.Window:Show(); tick(M)
		check(table.concat(box(f), ",") == before and kept(n, f), tag .. ": the bags again: it stays where it is")
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end
do
	-- a card the player dragged stays where they put it, even over the bags
	local n, M = boot({ w = 1440, h = 900 })
	local f = byHand(n, M)
	f:GetScript("OnDragStart")(f); f:ClearAllPoints(); f:SetPoint("CENTER", UIParent, "CENTER", 100, 0); f:GetScript("OnDragStop")(f)
	check(f.placed == false, "(setup) dragged: the place is the player's")
	n.Window:Show(); tick(M)
	local m = n.Window.main.frame
	check(f.points[1][1] == "CENTER" and f.points[1][4] == 100 and covers(f, m) and kept(n, f), "the bags opened under a card the player placed: it stays there")
	-- opened again by hand, it is BagSmith's place again
	n.WhatsNew:Close(); tick(M); n.Window:Hide(); tick(M)
	n.WhatsNew:ShowLatest(); tick(M)
	check(f.placed == true and f.points[1][1] == "CENTER", "opened again by hand: BagSmith's place again")
	n.Window:Show(); tick(M)
	check(f.points[1][1] == "TOPRIGHT" and not covers(f, m), "and it moves off the bags when they open")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- an automatic card (WN:Check at the bag-open) beside bags at the left edge: placed past the screen's edge, so moved
	-- to their right; still opened by itself
	local n, M = boot({ w = 1440, h = 900, point = LEFT_EDGE })
	n.Window:Show(); tick(M)
	local f, m = _G.BagSmithWhatsNew, n.Window.main.frame
	check(f:IsShown() and n.WhatsNew.auto == true, "(setup) What's New opened by itself at the bag-open")
	check(f.points[1][1] == "TOPLEFT" and f.points[1][3] == "TOPRIGHT" and f:GetLeft() >= 0 and not covers(f, m), "no room on the bags' left: on their right (it stood past the screen's edge)")
	check(n.WhatsNew.auto == true and (n.errors or 0) == 0, "still opened by itself; no errors")
	-- with room on the left, as before: where WN:Open puts it, not moved
	local n2, M2 = boot({ w = 1920, h = 1080 })
	n2.Window:Show(); tick(M2)
	local f2, m2 = _G.BagSmithWhatsNew, n2.Window.main.frame
	check(f2.points[1][1] == "TOPRIGHT" and f2.points[1][3] == "TOPLEFT" and not covers(f2, m2), "with room: on the bags' left, as WN:Open places it")
end
do
	-- nothing to do: the card hidden, the bags closed, the geometry not to be read
	local n, M = boot({ w = 1440, h = 900 })
	check(n.WhatsNew:Follow() == false, "no card: nothing")
	local f = byHand(n, M)
	check(n.WhatsNew:Follow() == false and f.points[1][1] == "CENTER", "the bags closed: nothing")
	n.WhatsNew:Close(); tick(M); n.Window:Show(); tick(M)
	check(not f:IsShown() and n.WhatsNew:Follow() == false, "the card closed: nothing")
	local real = f.GetLeft
	f:Show(); f.placed = true; f:ClearAllPoints(); f:SetPoint("CENTER", UIParent, "CENTER", 0, 80); f.GetLeft = nil
	local ok, moved = pcall(n.WhatsNew.Follow, n.WhatsNew)
	check(ok and moved == false and (n.errors or 0) == 0, "no way to read where it stands: it stays, without an error")
	f.GetLeft = real
	check(n.WhatsNew:Follow() == true and f.points[1][1] == "TOPRIGHT", "(and with it: moved)")
	-- nothing unread (the auditor's control, where the overlap always was): the same move
	local n2, M2 = boot({ w = 1440, h = 900, seen = "2.0.0" })
	local f2 = byHand(n2, M2)
	n2.Window:Show(); tick(M2)
	check(not n2.WhatsNew:Pending() and f2.points[1][1] == "TOPRIGHT" and not covers(f2, n2.Window.main.frame) and kept(n2, f2), "nothing unread: moved off the bags too, kept as it was")
	for _, x in ipairs({ n, n2 }) do check((x.errors or 0) == 0, "no errors") end
end
do
	-- the bags' tabs on their left count in the room there: the card goes past them, or to the right when they leave none
	local TABS = { tabStyle = "icons", tabPosition = "left", sheets = { { n = "One", f = { text = "a" }, i = 134401 }, { n = "Two", f = { text = "b" }, i = 134402 } } }
	local n, M = boot({ w = 1920, h = 1080, point = { "TOPLEFT", "UIParent", "TOPLEFT", 700, -100 }, profile = TABS })
	local f = byHand(n, M)
	n.Window:Show(); tick(M)
	local W, m = n.Window.main, n.Window.main.frame
	local past = W:TabsPast("left")
	check(past > 0, "(setup) tabs on the bags' left, " .. past .. " past their edge")
	check(f.points[1][1] == "TOPRIGHT" and f:GetRight() <= m:GetLeft() - past and f:GetLeft() >= 0, "room on the left past the tabs: there, clear of them (" .. table.concat(box(f), ",") .. ")")
	-- (by design since 2.7.0-beta9: the card is 612 wide, was 512, so the bags stand 100 further right for the same room: 648, was 548)
	local n2, M2 = boot({ w = 1920, h = 1080, point = { "TOPLEFT", "UIParent", "TOPLEFT", 648, -100 }, profile = TABS })
	local f2 = byHand(n2, M2)
	n2.Window:Show(); tick(M2)
	local m2 = n2.Window.main.frame
	check(m2:GetLeft() - 10 - f2:GetWidth() >= 0 and m2:GetLeft() - 10 - n2.Window.main:TabsPast("left") - f2:GetWidth() < 0, "(setup) room on the left only if the tabs are not counted")
	check(f2.points[1][1] == "TOPLEFT" and f2.points[1][3] == "TOPRIGHT" and f2:GetLeft() >= m2:GetRight() and f2:GetRight() <= 1920, "the tabs leave no room on the left: on the right (" .. table.concat(box(f2), ",") .. ")")
	for _, x in ipairs({ n, n2 }) do check((x.errors or 0) == 0, "no errors") end
end
do
	-- Quick Setup and the enchanter offer keep their order (beta35 to 37): a card by hand stays through Quick Setup
	local n, M = boot({ w = 1440, h = 900 })
	local f = byHand(n, M)
	n.Window:Show(); tick(M)
	n.SettingsPanel:QuickSetup(); tick(M)
	check(n.QuickSetup:IsOpen() and f:IsShown() and kept(n, f), "by hand, moved off the bags, then Quick Setup: it stays (BS36-01's fix kept)")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The version
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta39: the version moves on; this build's set pins it and its date)
	-- (by design since 2.0.0: the release itself, 2.0.0 with no beta mark, is later than any beta)
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local v = (toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and math.huge or tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "0")
	check(v >= 38 and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "the TOC is 2.0.0-beta38 or later, with a date")
	check(not slurp("BagSmith/Frames/WhatsNew.lua"):find("\226\128\148", 1, true), "no em dashes")
end
