-- ======== 2.3.1 (Shweep, 6 Dec: "and otherwise all tests well, approve production") ========
-- The production build: 2.3.1-beta3 plus its one fix from his look in the game ("found one tiny issue - icons view is not
-- fitting well here - classic or modern same issue": no "Icons view" tag on Icons Across beside the cards, pinned in
-- core_2_3_1_beta3_tests.lua) and the version. (An earlier production build, beta2 plus the red line, was approved and
-- then held back: "Actually I can't approve this patch"; beta3 answered it.) No What's New card (a hotfix): the 2.3 card
-- still leads. This set pins the 2.3.1 section, What's New and the version as the release ships them; the changes are
-- pinned by the 2.3.1-beta sets.
-- In the game: beta3 "all tests well" but for the tag (his words); the tag's fix not seen in the game. Not audited.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(seen, version)
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = seen or "2.3.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	if version then n.version = version end
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end

------------------------------------------------------------------------
-- The changelog's 2.3.1 section, as the release ships it
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	check(log:sub(1, 10) == "## 2.3.1\n\n" or ((function() local a, b, c = log:match("^## (%d+)%.(%d+)%.(%d+)\n"); return a ~= nil and tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c) > 2003001 end)() and log:find("\n## 2.3.1\n\n", 1, true) ~= nil),
		"the changelog opens with 2.3.1, or with a later release above it")
	local top = ("\n" .. log):match("\n## 2%.3%.1\n(.-)\n## 2%.3%.0\n")
	check(top ~= nil, "the changelog has 2.3.1, right above 2.3.0")
	top = "\n" .. (top or "")
	local h, ch, fx = top:find("\n%*Heads up:%*\n"), top:find("\nChanged:\n"), top:find("\nFixed:\n")
	check(h and ch and fx and h < ch and ch < fx and not top:find("\nNew:\n"), "Heads up, Changed, then Fixed")
	local entries = 0
	for _ in top:gmatch("\n%- ") do entries = entries + 1 end
	check(entries == 5, "five entries: one Heads up, two changed, two fixed (" .. entries .. ")")
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no line over 116 characters, no em or en dashes")
	check(not log:find("## 2%.3%.1%-beta"), "one 2.3.1 section, no beta entries")
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- *With Auto Height on, your bags now grow downward", 1, true)
		and flat:find("\n- Settings > Windows > Width & Height now shows Auto Height and Auto Width as picture cards", 1, true)
		and flat:find("\n- Quick Setup skips its Auto Size step when Window Size is set to Scalable", 1, true)
		and flat:find("\n- Icons Across could show more icons in a row", 1, true)
		and flat:find("\n- Turning Travel Mode on or off could leave your bags the wrong height", 1, true),
		"its entries: Auto Height downward; the cards in Settings, Auto Size passed by; Icons Across, Travel Mode's height")
end

------------------------------------------------------------------------
-- What's New: no 2.3.1 card; the 2.3 card still leads
------------------------------------------------------------------------
do
	local n = boot("2.3.0", "2.3.1")
	local WN = n.WhatsNew
	check((WN:Latest()[1] or {}).v == "2.3.0", "no 2.3.1 card: the 2.3 card still leads")
	check(not WN:Pending(), "someone already on 2.3.0 gets no pop-up from 2.3.1")
	local n2 = boot("2.2.1", "2.3.1")
	check(n2.WhatsNew:Pending() and n2.WhatsNew:UnseenReleases()[1].v == "2.3.0", "someone coming from 2.2.1 gets the 2.3 card")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	local num = (tonumber(a) or 0) * 10000 + (tonumber(b) or 0) * 100 + (tonumber(c) or 0)
	check(num >= 20301, "the TOC's version is 2.3.1 or later: " .. ver)
	check(not ver:find("^2%.3%.1%-"), "and 2.3.1 has no beta mark: " .. ver)
	check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")
	check(not toc:find("X%-BagSmith%-Dev"), "no development marker")
end
