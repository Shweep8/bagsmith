-- ======== 2.4.0-beta1 (Shweep, 7 Dec: "build") ========
-- A small 2.4 of four players' reports (Shweep: "let's package these all as a small 2.4 release and move gamepad to
-- 2.5"): keys in Recent Items, windows opened from Settings, splitting with Merge Stacks on, and the bag bar's free
-- slots by kind of bag. Each change has its own set beside this one (_keys, _windows, _split, _bagbar). This set pins the
-- changelog's 2.4.0 section, the 2.4 What's New card, Settings' NEW list for 2.4 and the version.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The changelog's 2.4.0 section
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	check(log:sub(1, 10) == "## 2.4.0\n\n" or ((function() local a, b, c = log:match("^## (%d+)%.(%d+)%.(%d+)\n"); return a ~= nil and tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c) > 2004000 end)() and log:find("\n## 2.4.0\n\n", 1, true) ~= nil),
		"the changelog opens with 2.4.0, or with a later release above it")
	local top = ("\n" .. log):match("\n## 2%.4%.0\n(.-)\n## 2%.3%.2\n")
	check(top ~= nil, "the changelog has 2.4.0, right above 2.3.2")
	top = "\n" .. (top or "")
	local nw, fx = top:find("\nNew:\n"), top:find("\nFixed:\n")
	check(nw and fx and nw < fx, "New, then Fixed")
	local entries = 0
	for _ in top:gmatch("\n%- ") do entries = entries + 1 end
	-- (2.4.0-beta2, by design: the Modern looting stutter's entry makes four fixed; 2.4.0-beta3: the split dropped
	-- anywhere makes three new; 2.4.0-beta5: the drop area under Changed, and a split in Recent Items fixed; 2.4.0: the
	-- split window in List view fixed)
	check(entries == 10, "ten entries: three new, one changed, six fixed (" .. entries .. ")")
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no line over 116 characters, no em or en dashes")
	check(not log:find("## 2%.4%.0%-beta"), "one 2.4.0 section, no beta entries")
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- The bag bar now shows your free slots by kind of bag", 1, true)
		and flat:find("\n- Keys in Recent Items, in Settings > Dynamic Sections > Recent Items Options.", 1, true)
		and flat:find("\n- Keys you already had could show up in Recent Items again", 1, true)
		and flat:find("\n- With Merge Stacks on, a stack you split was merged right back", 1, true)
		and flat:find("\n- Sections on a Tab and Moved Items opened behind Settings, and on top of each other.", 1, true),
		"its entries: free slots by kind, Keys in Recent Items; keys, split stacks, the windows")
end

------------------------------------------------------------------------
-- What's New: the 2.4 card leads
------------------------------------------------------------------------
do
	local function boot(seen)
		package.loaded.mock = nil
		local M = require("mock")
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = seen }
		_G.BagSmithWhatsNew = nil
		local n = M.loadAddon("BagSmith")
		n.version = "2.4.0-beta1"
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
		return n, M
	end
	local n = boot("2.3.0")
	local WN = n.WhatsNew
	local card = WN:Latest()[1] or {}
	check(card.v == "2.4.0" and card.heading == "BagSmith 2.4", "the 2.4 card leads")
	check(WN:Pending() and WN:UnseenReleases()[1].v == "2.4.0", "someone on 2.3 gets it once")
	local items = table.concat(card.items or {}, "\n")
	check(#(card.items or {}) == 4, "four bullets")
	check(items:find("Free Slots by Kind of Bag:", 1, true) and items:find("Keys Stay Put in Recent Items:", 1, true)
		and items:find("Split Stacks With Merge Stacks On:", 1, true) and items:find("Windows That Open From Settings:", 1, true),
		"free slots by kind, keys, split stacks, the windows")
	check(items:find("Settings > Dynamic Sections > Recent Items Options", 1, true), "it says where Keys in Recent Items is, as a link to that card")
	local link = n.WhatsNew.Linkify(items):match("|Hbagsmith:settings:dynamic:([^|]*)|h")
	check(link == "Recent Items Options", "the link opens Dynamic Sections with Recent Items Options unfolded (" .. tostring(link) .. ")")
	check(not items:find("\226\128\148") and not items:find("\226\128\147"), "no em or en dashes")
	check((n.errors or 0) == 0, "no errors")
	-- Settings' NEW list is 2.4's
	local P = n.SettingsPanel
	check(P.NEW.release ~= "2.4" and P.NEW.keys.recentKeys == nil and P.NEW.heads["dynamic/Recent Items Options"] == nil,
		"Settings' NEW list is 2.5's now: 2.4's Keys in Recent Items and its card are no longer listed")   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	check(not P:InRelease("keys", "autoWidth"), "2.3's no longer listed")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	check(ver == "2.4.0-beta1" or ver:find("^2%.4%.0%-beta%d+$") or ver:find("^2%.4%.%d+$") or ver:find("^2%.4%.[1-9]%d*%-beta%d+$") or ver:find("^2%.[5-9]"), "the TOC's version is 2.4.0-beta1 or later: " .. ver)   -- (by design since 2.4.1-beta1: a patch's beta comes after 2.4.0)
	check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")
end
