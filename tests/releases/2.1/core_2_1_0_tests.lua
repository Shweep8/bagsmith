-- ======== 2.1.0 (Shweep, 4 Dec: "approve production") ========
-- The production build: 2.1.0-beta3 plus the version (the TOC's version, and the pin in tests/run.lua; its X-Date is the
-- day it was built) and his words for the What's New card's first bullet ("Rather not see the headers dedicated Clean Up
-- button? Hide it in Settings > Style.", with the apostrophe). No other code changes, and none to the changelog: its
-- 2.1.0 section was written with each beta and already says what the release holds. This set pins that section, the
-- What's New card and the version as the release ships them.
-- In the game: beta1 "tests well" but for the glow, beta3 "perfect" (his words, not item by item). Not audited (no
-- selling, destroying, mail or trade; his call, none asked).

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
-- The changelog's 2.1.0 section, as the release ships it
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	local top = ("\n" .. log):match("\n## 2%.1%.0\n(.-)\n## 2%.0%.0\n")
	check(top ~= nil, "the changelog has 2.1.0, above 2.0.0")   -- (by design since 2.2.0-beta1: the changelog opens with 2.2.0 now; 2.1.0's section comes after it)
	top = "\n" .. (top or "")
	local h, n, c, f = top:find("\n%*Heads up:%*\n"), top:find("\nNew:\n"), top:find("\nChanged:\n"), top:find("\nFixed:\n")
	check(h and n and c and f and h < n and n < c and c < f, "Heads up, then New, Changed and Fixed")
	local entries = 0
	for _ in top:gmatch("\n%- ") do entries = entries + 1 end
	check(entries == 8, "8 entries: two Heads up, three new, two changed, one fixed (" .. entries .. ")")
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long, "no line over 116 characters")
	check(not dash, "no em or en dashes")
	check(not log:find("## 2%.1%.0%-beta") and not log:find("## 2%.1%.0%-rc"), "one 2.1.0 section, no beta entries")
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- *Restart the game fully after updating, not just /reload. 2.1 adds a file.*", 1, true) ~= nil
		and flat:find("\n- *Right-clicking the bag icon at the top left of your bags or bank now cleans them up.*", 1, true) ~= nil,
		"its Heads up: the restart, and what a right-click on the bag icon does now")
	check(flat:find("its ring glows softly in the Classic skin, and in Modern the icon itself glows in your accent color", 1, true) ~= nil
		and flat:find("\n- Hide the Clean Up Button, in Settings > Style", 1, true) ~= nil and flat:find("\n- Quick Setup asks what happens in combat", 1, true) ~= nil,
		"the last betas' entries are in it, as the glow ended up")
end

------------------------------------------------------------------------
-- The What's New card, on the release itself
------------------------------------------------------------------------
do
	-- someone updating from 2.0.0
	local n = boot("2.0.0", "2.1.0")
	local WN = n.WhatsNew
	local e = (function() for _, x in ipairs(WN.ENTRIES) do if x.v == "2.1.0" then return x end end return { items = {} } end)()   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.1 card found by its version, not its place)
	check(e.v == "2.1.0" and e.heading == "BagSmith 2.1" and #e.items == 3, "the 2.1 card leads What's New, three bullets")
	check(plain(e.items[1]) == "Clean Up From the Bag Icon: right-click the bag icon at the top left of your bags or bank to clean up. Rather not see the header's dedicated Clean Up button? Hide it in Settings > Style.",
		"its first bullet, in his words: " .. plain(e.items[1]))
	check(plain(e.items[2]):find("^Quick Setup Asks About Combat: ") and plain(e.items[3]):find("^Your Bank Follows Quick Setup: "), "the other two, as drafted and kept")
	check(WN:Pending() and WN:UnseenReleases()[1].v == "2.1.0", "running 2.1.0 after 2.0.0: the card is waiting")
	-- someone who saw it during the betas (a beta counts as its release for this) is not shown it again
	local n2 = boot("2.1.0", "2.1.0")
	check(not n2.WhatsNew:Pending(), "a beta tester who has seen the card does not get it again from the release")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	-- The exact version is pinned in tests/run.lua. What holds from this build on: the TOC is at 2.1.0 or later, 2.1.0
	-- itself carries no beta mark any more, its date is the day it was built, and there is no development marker.
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	local num = (tonumber(a) or 0) * 10000 + (tonumber(b) or 0) * 100 + (tonumber(c) or 0)
	check(num >= 20100, "the TOC's version is 2.1.0 or later: " .. ver)
	check(not ver:find("^2%.1%.0%-"), "and 2.1.0 has no beta mark: " .. ver)
	check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")
	check(not toc:find("X%-BagSmith%-Dev"), "no development marker")
end
