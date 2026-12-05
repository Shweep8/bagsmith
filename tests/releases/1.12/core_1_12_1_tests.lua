-- ======== 1.12.1 (Shweep, 29 Nov: "all tested well, approve production") ========
-- The production build: 1.12.1-beta1 plus the version (the TOC's version and release date, and the pin in
-- tests/run.lua). No code changes, and none to the changelog or the What's New update, which he was shown with the
-- beta. This set pins both as the patch ships them.

local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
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
-- The changelog's 1.12.1 section, as the patch ships it
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	local top = ("\n" .. log):match("\n## 1%.12%.1\n(.-)\n## 1%.12%.0\n")
	check(top ~= nil, "the changelog has 1.12.1, above 1.12.0")
	top = top or ""
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- Global Inventory borrowed your bags' sort even when it has no such column. With your bags sorted by Pawn it said Sort: Pawn and listed everything by name; sorted by Favorite, Age, Junk or Currency, it was sorted that way with no heading to show it. It now uses its own sort, and your bags are sorted as you left them when you switch back.\n", 1, true),
		"Fixed: Global Inventory borrowing the bags' sort")
	check(flat:find("\n- The same the other way round: sorting Global Inventory by Who put Sort: Who on your bags' Sort button.\n", 1, true), "Fixed: the other way round")
	check((flat .. "\n"):find("\n- Untick a column you had sorted by (Settings > Bag Columns, Bank Columns or Global Inv Columns) and the list goes back to your usual sort, with the Sort button saying so. Tick the column again and its sort returns.\n", 1, true),
		"Changed: unticking the column a list is sorted by")
	local a, b = top:find("^\nFixed:\n"), top:find("\n\nChanged:\n")
	check(a and b and a < b and not top:find("\nNew:\n"), "Fixed, then Changed; nothing under New")
	local entries, long, dash = 0, false, false
	for _ in ("\n" .. top):gmatch("\n%- ") do entries = entries + 1 end
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 120 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(entries == 3, "three entries (two fixed, one changed)")
	check(not long and not dash, "no line over 120 characters, no em or en dashes")
	check(not log:find("## 1%.12%.1%-beta") and not log:find("## 1%.12%.1%-rc"), "one 1.12.1 section, no beta entries")
	-- 1.12.0's section is as it shipped: five entries
	local prev = ("\n" .. log):match("\n## 1%.12%.0\n(.-)\n## 1%.11%.0\n") or ""
	local n0 = 0
	for _ in ("\n" .. prev):gmatch("\n%- ") do n0 = n0 + 1 end
	check(n0 == 5, "1.12.0's section under it is untouched: five entries")
end

------------------------------------------------------------------------
-- The What's New update, on the patch itself
------------------------------------------------------------------------
do
	local n, M = boot("1.12.0", "1.12.1")
	local WN = n.WhatsNew
	local e, at = (function() for i, x in ipairs(WN.ENTRIES) do if x.v == "1.12.1" then return x, i end end return { items = {} }, 0 end)()   -- (by design since 2.0.0-beta11: one more place down, after the 2.0 card on top of What's New; under the version this set runs as, newer cards are left out, so it is still the first one shown)   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the entry found by its version, not its place)
	check(e.v == "1.12.1" and e.heading == "BagSmith 1.12.1" and #e.items == 2 and not e.opens, "1.12.1's entry leads the list: two bullets, an ordinary update (shown to Shweep with beta1)")
	check(plain(e.items[1]):find("^Sorting Stays Where You Chose It: ") and plain(e.items[2]):find("^Unticked Columns: "), "its two bullets, in the order he was shown them")
	check((WN.ENTRIES[at + 1] or {}).v == "1.12.0" and #WN.ENTRIES[at + 1].items == 4, "the 1.12 card is under it, its four bullets as they shipped")   -- (by design since 2.0.0-beta11: one more place down, after the 2.0 card on top of What's New)   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 1.12 card right under 1.12.1's, wherever it now stands)
	check(#WN:UnseenReleases() == 0 and not WN:UnseenOpener() and not WN:Pending(), "running 1.12.1 after 1.12.0: the card does not open by itself for the patch")
	ToggleAllBags(); M.runTimers(); M.runTimers()
	check(n.Window:IsShown() and not (BagSmithWhatsNew and BagSmithWhatsNew:IsShown()), "opening the bags: no card")
	-- someone who skipped 1.12.0 still gets the 1.12 card
	local n2 = boot("1.11.0", "1.12.1")
	local unseen = n2.WhatsNew:UnseenReleases()
	check(#unseen == 1 and unseen[1].v == "1.12.0" and n2.WhatsNew:Pending(), "running 1.12.1 after 1.11.0: the 1.12 card is what opens")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	-- The exact version is pinned in tests/run.lua. What holds from this build on: the TOC is at 1.12.1 or later,
	-- 1.12.1 itself carries no beta mark any more, and there is no development marker.
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	a, b, c = tonumber(a) or 0, tonumber(b) or 0, tonumber(c) or 0
	check(a > 1 or (a == 1 and (b > 12 or (b == 12 and c >= 1))), "the TOC's version is 1.12.1 or later: " .. ver)
	check(not ver:find("^1%.12%.1%-"), "and 1.12.1 has no beta mark: " .. ver)
	check(not toc:find("X%-BagSmith%-Dev"), "no development marker")
	-- (by design since 2.0.0-beta31: the API is 1.3, which adds auction price sources; 1.2's column functions are unchanged)
	check(slurp("BagSmith/Core/API.lua"):find("VERSION = { major = 1, minor = 4 }", 1, true), "BagSmith.API is 1.4 (2.0.0 added price sources, 2.2.0 upgrade sources); the 1.12.1 patch added nothing to it")   -- (by design since 2.2.0-beta1: the API is 1.4, which adds upgrade sources; nothing before it changed)
end
