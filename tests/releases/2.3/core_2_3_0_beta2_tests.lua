-- ======== 2.3.0-beta2: the 2.3 card and changelog as beta2 ships them (Shweep, 5 Dec) ========
-- The 2.3 What's New card, settled in his words: bullet 1 his "Improved Section Values: with a price addon like
-- Auctionator, section headers now show what your items are worth at the auction house, by default."; bullets on
-- Dim Junk, the X, section visibility and the plainer words "perfect"; Improved Fit to Items for Auto Width and Auto
-- Height, new in beta2 (a draft for his word). And his rule for every player-facing line, "please also make sure What's
-- New follows same rules as what we just did w/ settings - and that should apply across the board": plain words, turn
-- on/off and check/uncheck (never tick), no em or en dashes, no semicolons, no explaining parentheses, exact setting
-- names, nothing improved worded as if it were new. This set pins the card's words and the changelog's 2.3.0 section to
-- those rules. The features themselves are pinned by the 2.3 sets beside this one.

local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function rules(s, what)
	check(not s:find("\226\128\148") and not s:find("\226\128\147"), what .. ": no em or en dashes")
	check(not s:find(";", 1, true), what .. ": no semicolons")
	check(not s:lower():find("tick", 1, true), what .. ": never \"tick\"")
end

------------------------------------------------------------------------
-- The card
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.2.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.3.0"   -- (the release this card is for; What's New goes by the running version)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local card
	for _, e in ipairs(n.WhatsNew.ENTRIES) do if e.v == "2.3.0" then card = e end end
	check(card and card.heading == "BagSmith 2.3" and (n.WhatsNew.ENTRIES[1] == card or n.WhatsNew.ENTRIES[2] == card or n.WhatsNew.ENTRIES[3] == card or n.WhatsNew.ENTRIES[4] == card or n.WhatsNew.ENTRIES[5] == card or n.WhatsNew.ENTRIES[6] == card or n.WhatsNew.ENTRIES[7] == card or n.WhatsNew.ENTRIES[8] == card or n.WhatsNew.ENTRIES[9] == card), "the 2.3 card, on top, or right under later releases'")   -- (by design since 2.7.4-beta1: 2.7.4's update is one more entry above it)   -- (by design since 2.7.3-beta2: 2.7.3's update is one more entry above it)   -- (by design since 2.6.1-beta1: 2.6.1's update is one more entry above it)   -- (by design since 2.4.0-beta1: the 2.4 card goes above it)   -- (by design since 2.5.0-beta31: and the 2.5 card above that)   -- (by design since 2.6.0-beta5: and the 2.6 card)   -- (by design since 2.7.5: 2.7.5's update one more above it)
	local WANT = {
		-- (by design since 2.3.0-beta5, Shweep: "inform that those with it turned off have more they can do in combat now")
		{ "More You Can Do in Combat", "with Prevent Accidental Clicks in Combat turned off, your bags now work in combat just as they do out of it. Switch tabs, search, and use items you just looted. Find it in Settings > Windows > Opacity, Fading & Combat." },   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
		{ "Improved Window Size Settings", "The Fit to Items option can now adjust your bags' size for you. Auto Height sets the height from your first tab's items, up to the top of your screen. Auto Width sets the width from your Icons Across, or your columns in List view. Find both in Settings > Windows > Width & Height, and in Quick Setup." },   -- (by design since 2.3.0-beta3, his "go" on the reworded line)   -- (by design since 2.3.0-beta3: his start, "Improved Window Size Settings: The Fit to Items option now allows you to...")
		{ "Improved Section Values", "with a price addon like Auctionator, section headers now show what your items are worth at the auction house, by default." },
		{ "More Ways to Dim Junk", "Dim Junk now has three looks: Sepia, as before, plus new Grayscale and Black and White. Pick one in Settings > Item Icons > At a Glance." },   -- (by design since 2.3.0-beta4: Dim Junk is in At a Glance on Item Icons)   -- (by design since 2.3.0-beta3: Dim Junk's card is Junk & Unusable Items)
		{ "Clear Your Search and Filters More Easily", "when a search or filter is hiding items, an X shows right after the search box. Click the X to clear the filter." },
		{ "Improved Section Visibility", "hide any of your sections while it's empty, right from its editor. Pinned sections can now hide while empty too, under Settings > Sections > Pinned Sections." },
		{ "Contextual Improvements", "settings, the helpers, chat messages and Quick Setup now read more plainly." },
	}
	local items = card and card.items or {}
	check(#items == #WANT, "seven bullets (" .. #items .. ")")   -- (by design since 2.3.0-beta5: More You Can Do in Combat first)
	for i, w in ipairs(WANT) do
		local s = plain(items[i])
		local title, body = s:match("^(.-): (.*)$")
		check(title == w[1], "bullet " .. i .. ": its title, \"" .. tostring(title) .. "\"")
		check(body == w[2], "bullet " .. i .. ": its words, as settled")
		check(items[i] and items[i]:find("^|cfffac775" .. w[1]:gsub("%p", "%%%0") .. ":|r ") ~= nil, "bullet " .. i .. ": its title in the card's gold")
		rules(s, "bullet " .. i)
		check(not s:find("(", 1, true), "bullet " .. i .. ": no parentheses")
	end
	check(n.WhatsNew:Pending() and (n.WhatsNew:UnseenReleases()[1] or {}).v == "2.3.0", "someone coming from 2.2: the 2.3 card is waiting")
	-- Window Size's line, true in every state (with Auto Width or Auto Height on there is no one max size)
	local help = n.SettingsPanel.ROWS.sizeMode.help
	check(help({ sizeMode = "auto" }) == "Shrinks to fit your items, up to the max size under Width & Height. Dragging the corner sets the max size.", "Window Size on Fit to Items, both switches off: as before")
	check(help({ sizeMode = "auto", autoHeight = true }) == "Fits your items, as set under Width & Height." and help({ sizeMode = "auto", autoWidth = true }) == "Fits your items, as set under Width & Height.", "with Auto Height or Auto Width on: where the size is set, no max size")
	check(help({ sizeMode = "fixed", autoWidth = true }) == "Stays the size you set. Drag the corner to resize it.", "on Scalable: as before")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- The changelog's 2.3.0 section
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	check(log:sub(1, 10) == "## 2.3.0\n\n" or ((log:match("^## 2%.3%.[1-9]%d*") ~= nil or log:match("^## 2%.[4-9]%.") ~= nil) and log:find("\n## 2.3.0\n\n", 1, true) ~= nil), "the changelog opens with 2.3.0, or with a later release above it")   -- (by design since 2.4.0-beta1: and 2.4.0 above those)   -- (by design since 2.3.1-beta1: the 2.3.1 section goes above it)
	local top = ("\n" .. log):match("\n## 2%.3%.0\n(.-)\n## 2%.2%.1\n")
	check(top ~= nil, "2.3.0, right above 2.2.1")
	top = "\n" .. (top or "")
	rules(top, "the 2.3.0 section")
	check(not top:find("(", 1, true), "the 2.3.0 section: no parentheses")
	local long = false
	for line in (top .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = true end end
	check(not long, "no line over 116 characters")
	check(not log:find("## 2%.3%.0%-beta"), "one 2.3.0 section, no beta entries")
	local function part(name)
		local body = top:match("\n" .. name .. "\n(.-)\n\n") or top:match("\n" .. name .. "\n(.-)\n?$") or ""
		local k = 0
		for _ in ("\n" .. body):gmatch("\n%- ") do k = k + 1 end
		return k, body:gsub("\n  ", " ")
	end
	local h, heads = part("%*Heads up:%*")
	local nw, new = part("New:")
	local ch = part("Changed:")
	local fx, fixed = part("Fixed:")
	check(h == 6 and nw == 5 and ch == 5 and fx == 5, "Heads up 6, New 5, Changed 5, Fixed 5 (" .. h .. ", " .. nw .. ", " .. ch .. ", " .. fx .. ")")   -- (by design since 2.3.0-beta5: New gains More you can do in combat)   -- (by design since 2.3.0-beta3: the window keeping its size while searching, Junk & Unusable Items, the Disenchant Helper's header tooltip)   -- (by design since 2.3.0-beta4: Item Icons laid out anew)   -- (by design since 2.3.0-beta5: Changed gains Quick Setup's new steps)   -- (by design since 2.3.0-beta6: Fixed gains Quick Setup's empty band in Classic)   -- (by design since 2.3.0-beta7: Fixed gains Travel Mode's scrollbar)   -- (by design since 2.3.0-beta8: Changed gains the Disenchant Helper's odds from Forever)   -- (by design since 2.3.0: Heads up gains the restart, 2.3 adds two icon files)
	check(heads:find("Turn off Show Section Values in Settings > Sections", 1, true) and heads:find("Dim Junk is now one row of four choices", 1, true)
		and heads:find("Your setting carries over.", 1, true) and heads:find("right after the search box", 1, true), "Heads up: AH by default, the note's place, Dim Junk's one row")
	check(new:find("Auto Width and Auto Height", 1, true) and new:find("Settings > Windows > Width & Height", 1, true)
		and new:find("Click the X to clear the filter.", 1, true) and new:find("More you can do in combat: with Prevent Accidental Clicks in Combat turned off", 1, true) and new:find("Show Empty Pinned Sections in Settings > Sections > Pinned Sections", 1, true), "New: Auto Width and Auto Height, the X, hiding sections while empty")
	check(fixed:find("cut off by the window's title bar", 1, true) and fixed:find("Keep these filters", 1, true) and fixed:find("\"All done.\"", 1, true), "Fixed: the bank's note, the Filters name, the done card")
end
