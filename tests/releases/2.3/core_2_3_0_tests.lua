-- ======== 2.3.0 (Shweep, 6 Dec: "tests well, approve production") ========
-- The production build: 2.3.0-beta8 plus the version (the TOC's version, and the pin in tests/run.lua; its X-Date is
-- the day it was built, 6 Dec US Eastern). No other code changes, and none to the changelog or What's New: the 2.3.0
-- section and the 2.3 card were written with each beta and already say what the release holds. This set pins that
-- section, the card and the version as the release ships them.
-- In the game: beta8 "tests well" (his words, not item by item), on top of beta4 to beta7's looks. Not audited (his
-- call, none asked), though 2.3 is audit-worthy by the workflow's list: protected combat behavior (beta5 lifted the
-- combat freeze) and the Disenchant Helper's estimates (beta8).

local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(seen, version)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = seen }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = version   -- (the mock's own version is a stand-in; What's New goes by the running one)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end

------------------------------------------------------------------------
-- The changelog's 2.3.0 section, as the release ships it
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	check(log:sub(1, 10) == "## 2.3.0\n\n" or ((function() local a, b, c = log:match("^## (%d+)%.(%d+)%.(%d+)\n"); return a ~= nil and tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c) > 2003000 end)() and log:find("\n## 2.3.0\n\n", 1, true) ~= nil),
		"the changelog opens with 2.3.0, or with a later release above it")
	local top = ("\n" .. log):match("\n## 2%.3%.0\n(.-)\n## 2%.2%.1\n")
	check(top ~= nil, "the changelog has 2.3.0, right above 2.2.1")
	top = "\n" .. (top or "")
	local h, nw, ch, fx = top:find("\n%*Heads up:%*\n"), top:find("\nNew:\n"), top:find("\nChanged:\n"), top:find("\nFixed:\n")
	check(h and nw and ch and fx and h < nw and nw < ch and ch < fx, "Heads up, then New, Changed and Fixed")
	local entries = 0
	for _ in top:gmatch("\n%- ") do entries = entries + 1 end
	check(entries == 21, "21 entries: six Heads up, five each under New, Changed and Fixed (" .. entries .. ")")
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long, "no line over 116 characters")
	check(not dash, "no em or en dashes")
	check(not log:find("## 2%.3%.0%-beta") and not log:find("## 2%.3%.0%-rc"), "one 2.3.0 section, no beta entries")
	local flat = top:gsub("\n  ", " ")
	-- (it adds two files, beta4's Settings icons, Media/ui-set-corners.tga and ui-set-specialbag.tga, which a running game
	-- can't load on /reload: as 2.0 and 2.1 said)
	check(top:find("\n%*Heads up:%*\n%- %*Restart the game fully after updating, not just /reload%. 2%.3 adds files%.%*\n") ~= nil, "its Heads up opens with the restart: 2.3 adds files")
	check(flat:find("\n- *With a price addon like Auctionator, section headers now show", 1, true) and flat:find("\n- *Settings > Item Icons is laid out anew.", 1, true)
		and flat:find("\n- *With Window Size on Fit to Items, your bags now fit the items on your first tab", 1, true),
		"its Heads up: section values by default, Item Icons laid out anew, Fit to Items and the first tab")
	check(flat:find("\n- More you can do in combat: with Prevent Accidental Clicks in Combat turned off", 1, true) and flat:find("\n- Auto Width and Auto Height", 1, true)
		and flat:find("\n- More ways to dim junk", 1, true), "New: combat, Auto Width and Auto Height, the ways to dim junk")
	check(flat:find("\n- Quick Setup's Item Icons step now sets Icon Size and Icon Frame Weight.", 1, true)
		and flat:find("\n- The Disenchant Helper's likely results for green items up to item level 25 now follow real disenchants on WoW Forever.", 1, true),
		"Changed: Quick Setup's steps, the Disenchant Helper's odds from Forever")
	check(flat:find("\n- Turning Travel Mode on or off could leave an empty strip", 1, true) and flat:find("\n- In the Classic look, Quick Setup left an empty band", 1, true),
		"Fixed: Travel Mode's scrollbar, Quick Setup's empty band in Classic")
end

------------------------------------------------------------------------
-- The What's New card, on the release itself
------------------------------------------------------------------------
do
	-- someone updating from 2.2.1
	local n = boot("2.2.1", "2.3.0")
	local WN = n.WhatsNew
	local e = WN:Latest()[1] or { items = {} }
	check(e.v == "2.3.0" and e.heading == "BagSmith 2.3" and #e.items == 7, "the 2.3 card leads What's New, seven bullets")
	local want = { "More You Can Do in Combat: ", "Improved Window Size Settings: ", "Improved Section Values: ", "More Ways to Dim Junk: ",
		"Clear Your Search and Filters More Easily: ", "Improved Section Visibility: ", "Contextual Improvements: " }
	local order = true
	for i, t in ipairs(want) do if plain(e.items[i]):sub(1, #t) ~= t then order = false end end
	check(order, "its seven bullets, in order")
	for i, it in ipairs(e.items) do check(not it:find("\226\128\148", 1, true) and not it:find("\226\128\147", 1, true), "bullet " .. i .. ": no em or en dash") end
	check(WN:Pending() and WN:UnseenReleases()[1].v == "2.3.0", "running 2.3.0 after 2.2.1: the card is waiting")
	-- someone who saw it during the betas (a beta counts as its release for this) is not shown it again
	local n2 = boot("2.3.0", "2.3.0")
	check(not n2.WhatsNew:Pending(), "a beta tester who has seen the card does not get it again from the release")
	check(n.SettingsPanel.NEW.release ~= "2.3", "Settings' NEW tags are 2.4's now")   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	-- The exact version is pinned in tests/run.lua. What holds from this build on: the TOC is at 2.3.0 or later, 2.3.0
	-- itself carries no beta mark any more, its date is the day it was built, and there is no development marker.
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	local num = (tonumber(a) or 0) * 10000 + (tonumber(b) or 0) * 100 + (tonumber(c) or 0)
	check(num >= 20300, "the TOC's version is 2.3.0 or later: " .. ver)
	check(not ver:find("^2%.3%.0%-"), "and 2.3.0 has no beta mark: " .. ver)
	check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")
	check(not toc:find("X%-BagSmith%-Dev"), "no development marker")
end
