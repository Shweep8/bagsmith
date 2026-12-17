-- ======== 2.2.1 (Shweep, 5 Dec: "ready for this hotfix to go to production. tested well in game") ========
-- The production build: 2.2.1-beta1 plus the version (the TOC's version, and the pin in tests/run.lua; its X-Date is
-- the day it was built). No other code changes, and none to the changelog: its 2.2.1 section was written with the beta
-- and already says what the release holds. No What's New card for it (a hotfix, like the ones before it): the 2.2 card
-- still leads, and someone already on 2.2.0 gets no pop-up. This set pins that section, What's New and the version as
-- the release ships them. The fix itself is pinned by tests/releases/2.2/core_2_2_1_beta1_tests.lua.
-- In the game: beta1 "tested well in game" (his words). Not audited (a layout fix; nothing an audit covers).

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
-- The changelog's 2.2.1 section, as the release ships it
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	check(log:sub(1, 10) == "## 2.2.1\n\n" or ((function() local a, b, c = log:match("^## (%d+)%.(%d+)%.(%d+)\n"); return a ~= nil and tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c) > 2002001 end)() and log:find("\n## 2.2.1\n\n", 1, true) ~= nil), "the changelog opens with 2.2.1, or with a later release above it")   -- (by design since 2.3.0-beta1: the 2.3.0 section goes above 2.2.1's)
	local top = ("\n" .. log):match("\n## 2%.2%.1\n(.-)\n## 2%.2%.0\n")
	check(top ~= nil, "the changelog has 2.2.1, right above 2.2.0")
	top = "\n" .. (top or "")
	check(top:find("\nFixed:\n") and not top:find("\nNew:\n") and not top:find("\nChanged:\n") and not top:find("Heads up", 1, true),
		"Fixed only: no Heads up (nothing changes for someone who changes nothing), nothing new")
	local entries = 0
	for _ in top:gmatch("\n%- ") do entries = entries + 1 end
	check(entries == 1, "one entry (" .. entries .. ")")
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long, "no line over 116 characters")
	check(not dash, "no em or en dashes")
	check(not log:find("## 2%.2%.1%-beta") and not log:find("## 2%.2%.1%-rc"), "one 2.2.1 section, no beta entries")
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- With Window Size on Fit to Items, your bags could keep redrawing themselves", 1, true) ~= nil
		and flat:find("They now settle at once.", 1, true) ~= nil, "Fixed: the Fit to Items redraws")
end

------------------------------------------------------------------------
-- What's New, on the release itself
------------------------------------------------------------------------
do
	-- someone already on 2.2.0: no pop-up for the hotfix
	local n = boot("2.2.0", "2.2.1")
	local WN = n.WhatsNew
	check((WN:Latest()[1] or {}).v == "2.2.0" and (WN:Latest()[1] or {}).heading == "BagSmith 2.2", "the 2.2 card still leads What's New (no 2.2.1 card)")   -- (by design since 2.3.0-beta1: the 2.3 card on top of the list; the 2.2 card leads what 2.2.1 shows)
	local any = false
	for _, e in ipairs(WN.ENTRIES) do if e.v == "2.2.1" then any = true end end
	check(not any, "no 2.2.1 entry, as with the hotfixes before it")
	check(not WN:Pending(), "running 2.2.1 after 2.2.0: nothing waiting")
	-- someone coming from 2.1.0 straight to 2.2.1 still gets the 2.2 card, once
	local n2 = boot("2.1.0", "2.2.1")
	check(n2.WhatsNew:Pending() and n2.WhatsNew:UnseenReleases()[1].v == "2.2.0", "running 2.2.1 after 2.1.0: the 2.2 card is waiting")
	check(plain((n2.WhatsNew:Latest()[1] or { items = {} }).items[1]):find("^Upgrade Arrows From More Addons: ") ~= nil, "its bullets as 2.2.0 shipped them")   -- (by design since 2.3.0-beta1: the 2.3 card on top of the list; the 2.2 card leads what 2.2.1 shows)
	check(n.SettingsPanel.NEW.release ~= "2.2", "Settings' NEW tags are 2.4's now (the hotfix added none)")   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	-- The exact version is pinned in tests/run.lua. What holds from this build on: the TOC is at 2.2.1 or later, 2.2.1
	-- itself carries no beta mark any more, its date is the day it was built, and there is no development marker.
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	local num = (tonumber(a) or 0) * 10000 + (tonumber(b) or 0) * 100 + (tonumber(c) or 0)
	check(num >= 20201, "the TOC's version is 2.2.1 or later: " .. ver)
	check(not ver:find("^2%.2%.1%-"), "and 2.2.1 has no beta mark: " .. ver)
	check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")
	check(not toc:find("X%-BagSmith%-Dev"), "no development marker")
end
