-- (by design since 2.0.0-beta1) Settings was redesigned in 2.0: on Style and Windows the settings beyond the essentials
-- sit in folded More cards. This set is about those settings, not the fold, so wherever it loads the addon it reads
-- Settings with every More card open (SettingsPanel.moreOpen). The fold itself, closed by default, is tested in
-- tests/releases/2.0/core_2_0_0_beta1_tests.lua.
-- (by design since 1.9.0-beta1) these sets test the NEW-tag mechanism with 1.8's list, which the panel's own list (each
-- release's) replaced
local NEW18 = { release = "1.8", pages = { look = true, icons = true, profile = true },
	heads = { ["Special Bag Slot Indicators"] = "icons", ["Shared Between Characters"] = "profile" },
	keys = { textScale = "look", fontName = "look", questFrame = "icons" } }
;(function()
	-- ======== 1.8.0-beta18 (Shweep): What's New's directions are links; Settings marks what's new ========
	-- A "Settings > Page > Heading" in a bullet shows in soft blue and opens Settings there; the 1.8 card's titles
	-- (Fonts, Special Bag Indicators, Profile Sharing Improved) and no Quick Tip.
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = {} } }
	local n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta1: every More card open; the note at the top of this file)
	n.SettingsPanel.NEW = NEW18
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local WN, P = n.WhatsNew, n.SettingsPanel
	local L = WN.Linkify

	local t = L("Try it in Settings > Style > Size.")
	check(t == "Try it in " .. WN.LINK_COLOR .. "|Hbagsmith:settings:look:Size|hSettings > Style > Size|h|r.", "a page and its heading: one soft-blue link, the full stop outside: " .. t)
	t = L("in Settings > Item Icons > Special Bag Slot Indicators.")
	check(t:find("|Hbagsmith:settings:icons:Special Bag Slot Indicators|hSettings > Item Icons > Special Bag Slot Indicators|h|r.", 1, true), "a heading of several words")
	t = L("(you can turn it off in Settings > Item Icons). In Classic")
	check(t:find("|Hbagsmith:settings:icons:|hSettings > Item Icons|h|r). In Classic", 1, true), "a page alone, in brackets")
	-- (by design since 1.9.0-beta22, Shweep: "rename to Automations"; was "Automations & Actions")
	t = L("Turn on Ask Before Destroying in Settings > Automations > Loot Helper. Want blue")
	check(t:find("|Hbagsmith:settings:loothelper:|hSettings > Automations > Loot Helper|h|r. Want blue", 1, true), "a sub-page: opens the sub-page")
	t = L("Settings > Profile > Shared Between Characters.")
	check(t:find("|Hbagsmith:settings:profile:Shared Between Characters|h", 1, true), "Shared Between Characters")
	t = L("Links are in Settings > About & Support.")
	check(t:find("|Hbagsmith:settings:about:|hSettings > About & Support|h|r.", 1, true), "About & Support")
	check(L("Settings > Nowhere Else.") == "Settings > Nowhere Else.", "a page Settings doesn't have: left as it is")
	check(L("Settings > Sectionsless") == "Settings > Sectionsless", "a page name only as part of a longer word: no link")
	check(L("Settings > Dynamic Sections.") :find("settings:dynamic:", 1, true), "the longest page name wins (Dynamic Sections, not Sections)")

	-- every direction in every card resolves to a page
	local bad = {}
	for _, e in ipairs(WN.ENTRIES) do
		for _, line in ipairs(e.items) do
			local linked = L(line)
			local plain = linked:gsub("|H.-|h.-|h", "")
			if plain:find("Settings > ", 1, true) then bad[#bad + 1] = e.v .. ": " .. line:sub(1, 40) end
			for page in linked:gmatch("|Hbagsmith:settings:(%w+):") do
				local found = false
				for _, p in ipairs(P:PageLabels()) do if p[1] == page then found = true end end
				if not found then bad[#bad + 1] = "no page " .. page end
			end
		end
	end
	check(#bad == 0, "every card's directions are links to a real page: " .. table.concat(bad, "; "))

	-- the 1.8 card
	local card
	for _, e in ipairs(WN.ENTRIES) do if e.v == "1.8.0" then card = e end end
	local all = table.concat(card.items, "\n")
	check(all:find("|cfffac775Fonts:|r", 1, true) and all:find("|cfffac775Special Bag Indicators:|r", 1, true) and all:find("|cfffac775Profile Sharing Improved:|r", 1, true), "the renamed titles")
	check(not all:find("Quick Tip", 1, true) and not all:find("Text Your Way", 1, true) and not all:find("Profiles, Your Way", 1, true) and not all:find("Special Bags:", 1, true), "the old titles and Quick Tip are gone")
	check(#card.items == 6, "six bullets: " .. #card.items)

	-- drawn as links
	WN:Open({ card }, 1)
	local f = WN.Card()
	local linked = 0
	for _, s in ipairs(f.lines) do if s.shown ~= false and (s.text or ""):find("|Hbagsmith:settings:", 1, true) then linked = linked + 1 end end
	check(linked >= 4, "the open card draws its directions as links: " .. linked)
	check(f.content.scripts.OnHyperlinkClick and f.content.scripts.OnDragStart, "the body takes the clicks, and still drags the card")

	-- a click opens Settings on the page, at the heading
	f.content.scripts.OnHyperlinkClick(f.content, "bagsmith:settings:icons:Special Bag Slot Indicators", "Settings > Item Icons", "LeftButton")
	-- (by design since 2.3.0-beta4: the indicators have a page of their own, Special Bags, under Item Icons; a link that
	-- names them by their old heading lands there, at the top of its settings)
	check(P.frame and P.frame:IsShown() and P.page == "specialbags", "the link opens Settings on Item Icons > Special Bags")
	local ok, y = P:Open("icons", "Special Bag Slot Indicators")
	check(ok and type(y) == "number" and P.page == "specialbags", "Open finds where its settings start: " .. tostring(y))
	-- (by design since 2.3.0-beta4: the indicators' card, Special Bag Slot Indicators, opens its page under the page's
	-- line, the Special Bag list first; the place Open names is that card's, below the line)
	local pick
	for _, w in ipairs(P.pools.dropdown or {}) do if w:IsShown() and w.key == "bagKindPick" then pick = w end end
	check(pick and y > 0 and math.abs(y - (pick.rowY or -999)) <= 12, "the card's place is the one named, where the Special Bag list stands: " .. tostring(y) .. ", " .. tostring(pick and pick.rowY))
	check(P.scroll:GetVerticalScroll() >= 0, "the page scrolls there, within its room")
	ok, y = P:Open("look", "No Such Heading")
	check(ok and y == nil and P.page == "look" and P.scroll:GetVerticalScroll() == 0, "a heading the page doesn't have: the top of the page")
	check(P:Open("nowhere") == false, "a page that doesn't exist: nothing happens")
	check(WN.OnLink("item:6948") == false, "another kind of link: not ours")
	check(P.seek == nil and P.seekY == nil, "nothing left waiting")
	check((n.errors or 0) == 0, "no errors")
end)()

;(function()
	-- NEW beside a page in the list, and beside the new headings and settings on it; a page's tags go once it has
	-- been opened, from the next time Settings opens. Per account, per release.
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = {} } }
	local n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta1: every More card open; the note at the top of this file)
	n.SettingsPanel.NEW = NEW18
	n.version = "1.8.0-beta18"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	local function navTag(page)
		for _, b in ipairs(P.navButtons) do if b.page == page then return b.newTag and b.newTag.shown ~= false and b.newTag:IsShown() end end
	end
	local function rowTag(kind, test)
		for _, w in ipairs(P.pools[kind] or {}) do if w:IsShown() and test(w) then return w.newTag and w.newTag:IsShown() or false end end
	end
	P.page = "general"
	P:Show()
	check(navTag("look") and navTag("icons") and navTag("profile"), "Style, Item Icons and Profile: NEW in the list")
	check(not navTag("general") and not navTag("sorting"), "the others: no NEW")
	P:ShowPage("look")
	check(rowTag("step", function(w) return w.key == "textScale" end) == true, "Text Size: NEW")
	check(rowTag("dropdown", function(w) return w.key == "fontName" end) == true, "Font: NEW")
	check(rowTag("step", function(w) return w.key == "scale" end) == false, "Scale: no NEW")
	check(navTag("look"), "opened, Style keeps its NEW while Settings stays open")
	P:ShowPage("icons")
	-- (by design since 2.0.0-beta5: on the redone Item Icons page Special Bag Slot Indicators and Marks are folded More
	-- cards; they were headed cards. A More card's line wears no NEW tag (Panel:More has drawn none since 2.0.0-beta1),
	-- so on the page this heading's tag is gone. The new settings inside a card still wear theirs, as Gold Frame for
	-- Quest Items does just below, and in search results, where a card's name is a heading again, it wears it still.)
	-- (by design since 2.3.0-beta4: Special Bag Slot Indicators and Marks left Item Icons for its two pages, Special Bags
	-- and Corners & Marks, so neither has a line here)
	check(rowTag("more", function(w) return w.text.text == "Special Bag Slot Indicators" end) == nil, "Special Bag Slot Indicators: no line on Item Icons now")
	-- (by design since 2.0.0-beta6: Gold Frame for Quest Items is a row of picture cards on the plain card; it was a switch)
	check(rowTag("pick", function(w) return w.key == "questFrame" end) == true, "Gold Frame for Quest Items: NEW")
	check(rowTag("more", function(w) return w.text.text == "Marks" end) == nil, "Marks: no line on Item Icons now")
	P:SetQuery("special bag slot")
	check(rowTag("head", function(w) return w.text.text == "Special Bag Slot Indicators" end) == true, "Special Bag Slot Indicators: NEW where it is a heading, in search results")
	check(rowTag("head", function(w) return w.text.text == "Marks" end) == nil, "(and Marks is not among them)")
	P:SetQuery("")
	check(BagSmithDB.newSeen["1.8"].look and BagSmithDB.newSeen["1.8"].icons and BagSmithDB.newSeen["1.8"].general == nil, "opened pages are remembered (only pages with something new)")
	P:Hide(); P:Show()
	check(not navTag("look") and not navTag("icons"), "reopened: the pages you opened lose their NEW")
	check(navTag("profile"), "Profile, not opened yet, keeps it")
	P:ShowPage("profile")
	-- (by design since 2.0.0-beta8: on the redone Profile page Shared Between Characters is a folded More card; it was a
	-- headed card, and its heading wore the tag. A More card's line wears no NEW tag, as on Item Icons above, so on the
	-- page this heading's tag is gone. In search results, where the card's name is a heading again, it wears it this
	-- time: Profile had not been opened when Settings was.)
	check(rowTag("more", function(w) return w.text.text == "Shared Between Characters" end) == false, "Shared Between Characters, a More card now: no NEW on its line")
	P:SetQuery("shared between")
	check(rowTag("head", function(w) return w.text.text == "Shared Between Characters" end) == true, "Shared Between Characters: NEW this time, where it is a heading, in search results")
	P:SetQuery("")
	P:ShowPage("look")
	check(rowTag("step", function(w) return w.key == "textScale" end) == false, "Text Size: no NEW any more")

	-- saved per account, checked on load
	M.fire("PLAYER_LOGOUT")
	local saved = BagSmithDB
	saved.newSeen["1.8"].bad = "yes"; saved.newSeen["1.8"]["no spaces"] = true; saved.newSeen.junk = { look = true }; saved.newSeen["1.7"] = "x"
	package.loaded.mock = nil
	M = require("mock")
	_G.BagSmithDB = saved
	n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta1: every More card open; the note at the top of this file)
	n.SettingsPanel.NEW = NEW18
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers()
	local ns18 = BagSmithDB.newSeen and BagSmithDB.newSeen["1.8"]
	-- (by design since 1.9.1-beta3: a page remembers the version it was opened at, "1.8.0" here; true from older saves)
	check(ns18 and ns18.look == "1.8.0" and ns18.profile == "1.8.0" and ns18.bad == nil and ns18["no spaces"] == nil, "kept: the pages seen; dropped: anything else")
	check(BagSmithDB.newSeen.junk == nil and BagSmithDB.newSeen["1.7"] == nil, "only releases, each a list of pages")
	-- another release shows none of 1.8's
	n.version = "1.9.0"
	P = n.SettingsPanel
	BagSmithDB.newSeen = nil
	P:Show()
	local any = false
	for _, b in ipairs(P.navButtons) do if b.newTag and b.newTag:IsShown() then any = true end end
	check(not any, "1.9: 1.8's NEW tags don't show")
	check((n.errors or 0) == 0, "no errors")
end)()
