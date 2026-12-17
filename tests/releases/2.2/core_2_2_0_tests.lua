-- ======== 2.2.0 (Shweep, 5 Dec: "all tested well. approve production") ========
-- The production build: 2.2.0-beta4 plus the version (the TOC's version, and the pin in tests/run.lua; its X-Date is the
-- day it was built). No other code changes, and none to the changelog or What's New: the 2.2.0 section and the 2.2 card
-- were written with each beta and already say what the release holds. This set pins that section, the card and the
-- version as the release ships them.
-- In the game: beta4 "all tested well" (his words, not item by item). Not audited (his call, none asked), though 2.2
-- touches what the Loot and Disenchant Helpers hold back and adds BagSmith.API 1.4.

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
-- The changelog's 2.2.0 section, as the release ships it
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	check(log:sub(1, 10) == "## 2.2.0\n\n" or ((log:match("^## 2%.2%.[1-9]%d*\n") ~= nil or (function() local a, b, c = log:match("^## (%d+)%.(%d+)%.(%d+)\n"); return a ~= nil and tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c) > 2002000 end)()) and log:find("\n## 2.2.0\n\n", 1, true) ~= nil),   -- (by design since 2.3.0-beta1: the 2.3.0 section goes above 2.2.1's and 2.2.0's)
		"the changelog opens with 2.2.0, or with a 2.2 patch or a later release above it")   -- (by design since 2.2.1-beta1: the 2.2.1 hotfix goes above it)   -- (by design since 2.3.0-beta1: the 2.3.0 section goes above 2.2.1's and 2.2.0's)
	local top = ("\n" .. log):match("\n## 2%.2%.0\n(.-)\n## 2%.1%.0\n")
	check(top ~= nil, "the changelog has 2.2.0, above 2.1.0")
	top = "\n" .. (top or "")
	local h, n, f = top:find("\n%*Heads up:%*\n"), top:find("\nNew:\n"), top:find("\nFixed:\n")
	check(h and n and f and h < n and n < f and not top:find("\nChanged:\n"), "Heads up, then New and Fixed")
	local entries = 0
	for _ in top:gmatch("\n%- ") do entries = entries + 1 end
	check(entries == 11, "11 entries: two Heads up, six new, three fixed (" .. entries .. ")")
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long, "no line over 116 characters")
	check(not dash, "no em or en dashes")
	check(not log:find("## 2%.2%.0%-beta") and not log:find("## 2%.2%.0%-rc") and not log:find("\n## 2%.1%.1\n"), "one 2.2.0 section, no beta entries, no 2.1.1 (never released)")
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- *Pawn's card in Settings > Addon Sources is now Gear Upgrades", 1, true) ~= nil
		and flat:find("\n- *If you have Sharpie's Gear Judge or Forever Leveling BiS", 1, true) ~= nil,
		"its Heads up: the renamed card, column and mark, and the other upgrade addons")
	check(flat:find("\n- Upgrade arrows from more addons", 1, true) and flat:find("\n- The Upgrade column in List view", 1, true)
		and flat:find("\n- The Loot Helper and Disenchant Helper hold back", 1, true) and flat:find("\n- Hide the Free Slot Counts and Hide the Bag Bar Button", 1, true)
		and flat:find("\n- Brighten on Mouseover, under Fade While Moving", 1, true) and flat:find("\n- For addon authors: BagSmith.API 1.4", 1, true),
		"New: the upgrade addons, the column, the helpers, the two Hides, Brighten on Mouseover, the API")
	check(flat:find("\n- Searching for a slot", 1, true) and flat:find("\n- With your tabs on the side of a short window", 1, true)
		and flat:find("\n- BagSmith does less work at a vendor or the auction house", 1, true),
		"Fixed: search by slot, the side tabs, less work at a vendor")
end

------------------------------------------------------------------------
-- The What's New card, on the release itself
------------------------------------------------------------------------
do
	-- someone updating from 2.1.0
	local n = boot("2.1.0", "2.2.0")
	local WN = n.WhatsNew
	local e = WN:Latest()[1] or { items = {} }   -- (by design since 2.3.0-beta1: the 2.3 card on top of the list; the 2.2 card leads what 2.2.0 shows)
	check(e.v == "2.2.0" and e.heading == "BagSmith 2.2" and #e.items == 4, "the 2.2 card leads What's New, four bullets")
	check(plain(e.items[1]):find("^Upgrade Arrows From More Addons: ") and plain(e.items[2]):find("^Search by Slot: ")
		and plain(e.items[3]):find("^A Tidier Bottom Row: ") and plain(e.items[4]):find("^Brighten on Mouseover: "), "its four bullets, in order")
	for i, it in ipairs(e.items) do check(not it:find("\226\128\148", 1, true), "bullet " .. i .. ": no em dash") end
	check(WN:Pending() and WN:UnseenReleases()[1].v == "2.2.0", "running 2.2.0 after 2.1.0: the card is waiting")
	-- someone who saw it during the betas (a beta counts as its release for this) is not shown it again
	local n2 = boot("2.2.0", "2.2.0")
	check(not n2.WhatsNew:Pending(), "a beta tester who has seen the card does not get it again from the release")
	check(n.SettingsPanel.NEW.release ~= "2.2", "Settings' NEW tags are 2.4's now")   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	-- The exact version is pinned in tests/run.lua. What holds from this build on: the TOC is at 2.2.0 or later, 2.2.0
	-- itself carries no beta mark any more, its date is the day it was built, and there is no development marker.
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	local num = (tonumber(a) or 0) * 10000 + (tonumber(b) or 0) * 100 + (tonumber(c) or 0)
	check(num >= 20200, "the TOC's version is 2.2.0 or later: " .. ver)
	check(not ver:find("^2%.2%.0%-"), "and 2.2.0 has no beta mark: " .. ver)
	check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")
	check(not toc:find("X%-BagSmith%-Dev"), "no development marker")
end
