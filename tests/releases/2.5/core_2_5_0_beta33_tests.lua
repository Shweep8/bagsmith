-- ======== 2.5.0-beta33: the 2.5 What's New card with its names in single quotes ========
-- Shweep on beta32 (13 Dec): "noticed there were no single quotes added in What's New", then "want to see it, can this
-- be a quick beta?". His convention of 13 Dec ("strategically use ' ' to surround words so they can be easily
-- understood as functionals and not part of the sentence structure"), planned for production and brought forward to
-- see it: on the card, the names a player turns on, picks or presses; not the "Settings > ..." paths (What's New links
-- them by their capital words), the gold titles, item names or words a player types. Frames/WhatsNew.lua only.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function bootWN(seen, version, skin)
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern" } }, whatsNewSeen = seen }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	if version then n.version = version end
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function count(s, plain) return select(2, s:gsub(plain:gsub("[%p]", "%%%0"), "")) end

------------------------------------------------------------------------
-- 1. The names in quotes, and nothing else changed
------------------------------------------------------------------------
do
	local n = bootWN("2.4.1", "2.5.0-beta33")
	local WN = n.WhatsNew
	local card = (function() for _, e in ipairs(WN.ENTRIES) do if e.v == "2.5.0" then return e end end return {} end)()   -- (by design since 2.6.0-beta5: found by its release, under the 2.6 card)
	check(card.v == "2.5.0" and #(card.items or {}) == 9, "(setup) the 2.5 card, nine bullets")
	local items = table.concat(card.items, "\n")
	-- the bodies, without their gold titles
	local bodies = items:gsub("|cfffac775.-:|r", "")
	local quoted = {
		{ "'Controller UI'", 1 }, { "'More Actions'", 2 }, { "'Move & Size'", 1 }, { "'Gamepad Setup'", 1 },
		{ "'All Tab Shows Combined'", 1 }, { "'All'", 2 }, { "'Recent Items'", 2 }, { "'Recent Tab'", 1 },
		{ "'Tooltip'", 1 }, { "'Move to Section'", 1 },
	}
	for _, q in ipairs(quoted) do
		check(count(bodies, q[1]) == q[2], ("%s, %d time(s) (%d)"):format(q[1], q[2], count(bodies, q[1])))
	end
	-- none of them left bare in a body
	local bare = {}
	local strip = bodies
	for _, q in ipairs(quoted) do strip = strip:gsub(q[1]:gsub("[%p]", "%%%0"), "") end
	for _, w in ipairs({ "Controller UI", "More Actions", "Move & Size", "Gamepad Setup", "All Tab Shows Combined", "Recent Items", "Recent Tab", "Move to Section" }) do
		if strip:find(w, 1, true) then bare[#bare + 1] = w end
	end
	if strip:find("%f[%w]All%f[%W]") then bare[#bare + 1] = "All" end
	if strip:find("Tooltip rule", 1, true) then bare[#bare + 1] = "Tooltip" end
	check(#bare == 0, "none of them left without quotes (" .. table.concat(bare, ", ") .. ")")
	-- not quoted: the paths, the gold titles, an item's name, the words a player types
	check(not bodies:find("'Settings") and not bodies:find("Settings > [^%.,]*'[%.,]"), "the \"Settings > ...\" paths stay as they were")
	local titles = {}
	for t in items:gmatch("|cfffac775(.-):|r") do titles[#titles + 1] = t end
	check(table.concat(titles, " | ") == "Gamepad Support, Built In | Type With Your Gamepad | Move and Resize With Your Gamepad | Gamepad Settings | Everything in One Grid on All | Recent Items as a Tab | Library Books Get Their Own Section | Custom Sections Can Check Tooltips | A Shorter Item Menu",
		"the gold titles as they were, no quotes")
	check(bodies:find("books like Everyday Etiquette no longer", 1, true) ~= nil, "an item's name, no quotes")
	check(bodies:find("\"library's collection\"", 1, true) ~= nil, "the words a player types, still in double quotes")
	check(bodies:find("the separate BagSmith Gamepad add-on", 1, true) ~= nil, "an add-on's name, no quotes")
	check(not items:find("\226\128\148") and not items:find("\226\128\147"), "no em or en dashes")
	-- the links: the same five, to the same places
	local links = {}
	for key, heading in WN.Linkify(items):gmatch("|Hbagsmith:settings:([%w]+):([^|]*)|h") do links[#links + 1] = key .. (heading ~= "" and ("/" .. heading) or "") end
	check(table.concat(links, ", ") == "window, window/Gamepad, sections, dynamic, custom", "its five directions still link where they did (" .. table.concat(links, ", ") .. ")")
	check(WN:Pending() and WN:UnseenReleases()[1].v == "2.5.0", "someone updating from 2.4.1 still sees it once")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Opened, in both looks: it still fits
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = bootWN("2.4.1", "2.5.0-beta33", skin)
	n.WhatsNew:ShowLatest(); for _ = 1, 3 do M.runTimers() end
	local f = _G.BagSmithWhatsNew
	check(f and f:IsShown() and f.sel == 1, skin .. ": the card opens on 2.5's tab")
	local h = f and f:GetHeight() or 0
	check(h > 0 and h <= (UIParent:GetHeight() or 768), skin .. ": the card fits on the screen")
	check(f and (f.contentH or 0) > 0 and ((f.contentH or 0) <= (f.bodyH or 0) + 0.5 or (f.body.ScrollBar == nil or f.body.ScrollBar:IsShown() ~= false)), skin .. ": its bullets fit, or the body scrolls to them")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	-- (by design since 2.5.0-beta34: on to the next beta)
	local b = tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)") or "") or 0
	check(RELEASED_25 or b >= 33, "the version: 2.5.0-beta33 or later")   -- (by design since 2.5.0: RELEASED_25)
end
