-- (by design since 2.0.0-beta1) Settings was redesigned in 2.0: on Style and Windows the settings beyond the essentials
-- sit in folded More cards. This set is about those settings, not the fold, so wherever it loads the addon it reads
-- Settings with every More card open (SettingsPanel.moreOpen). The fold itself, closed by default, is tested in
-- tests/releases/2.0/core_2_0_0_beta1_tests.lua.
;(function()
	-- 1.5.0-beta2 (Shweep's feedback): a top-level Item Icons page directly below Style, holding everything about an
	-- item's picture and its marks; Style keeps the window. Settings move without changing; one set of words:
	-- Icons view (the view), item icon (an item's picture), mark (anything drawn on it), Icon Corners.
	for _, skin in ipairs({ "modern", "classic" }) do
		package.loaded.mock = nil
		local M = require("mock")
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin, border = "unc", iconSize = 40, dimJunk = false, iconItemLevel = true } } }
		local n = M.loadAddon("BagSmith")
		if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta1: every More card open; the note at the top of this file)
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
		local P = n.SettingsPanel
		P:Show()
		-- the menu: Item Icons right below Style
		local navOrder = {}
		for _, b in ipairs(P.navButtons or {}) do
			local t = (b.label and b.label.text) or (b.text and b.text.text) or (b.GetText and b:GetText())
			if b:IsShown() and t then navOrder[#navOrder + 1] = t end
		end
		local nav = table.concat(navOrder, "|")
		check(nav:find("Style|Item Icons|Windows", 1, true) ~= nil, skin .. ": Item Icons is its own page, right below Style (" .. nav .. ")")
		local function page(id)
			P:ShowPage(id)
			local heads, keys, texts = {}, {}, {}
			for kind, pool in pairs(P.pools) do
				for _, w in ipairs(pool) do
					if w:IsShown() then
						-- (by design since 2.0.0-beta1: a folded More card's name counts as a heading here)
						if kind == "head" or kind == "more" then heads[#heads + 1] = { y = -(w.points[1] and w.points[1][5] or 0), t = kind == "more" and w.title or w.text.text } end
						if w.key then keys[w.key] = w end
						for _, f in ipairs({ w.text, w.help, w.label }) do if f and f.text then texts[#texts + 1] = f.text end end
					end
				end
			end
			table.sort(heads, function(a, b) return a.y < b.y end)
			local h = {}; for _, x in ipairs(heads) do h[#h + 1] = x.t end
			return table.concat(h, " > "), keys, table.concat(texts, " || ")
		end
		local styleHeads, styleKeys, styleText = page("look")
		-- (by design since 2.0.0-beta1: Style's essentials sit on a plain card and the rest in three More cards; it had four
		-- headed cards, Skin > Colors > Size > Layout)
		-- (by design since 2.0.0-beta2: a fourth More card, Tabs, for whether a tab shows its name or an icon)
		-- (by design since 2.0.0-beta3, settled with Shweep on 29 Nov, with no words of his to quote: that card is named
		-- Sheet Tabs; it was Tabs)
		-- (by design since 2.0.0-beta10: sheets are called tabs, so the card "Sheet Tabs" is "Tabs" again)
		-- (by design since 2.0.0-beta15, Shweep: "also move Tabs just under More": Tabs is the first of Style's folded cards; it stood third)
		-- (by design since 2.0.0-beta18, Shweep: the Tabs rows "to the primary setting page for Tabs"; "List View Rows, I think
		-- we could move this to Settings > Columns"; Full-Width Recent and Pinned to the sections they act on; Show Empty
		-- Slots under Icons View Layout; "Size and Text" renamed, "#3 and can use an ampersand": one folded card is left)
		check(styleHeads == "Scale, Text Size & Font", skin .. ": Style keeps the window: " .. styleHeads)
		check(not styleKeys.border and not styleKeys.iconSize and not styleKeys.__dimJunk and not styleKeys.dimJunk and not styleKeys.newdot and not styleKeys.iconItemLevel and styleKeys.scale and not styleKeys.rowHeight and styleKeys.iconLayout and styleKeys.emptySlots, skin .. ": the item-picture settings left Style (and, by design since 2.0.0-beta18, the rows went to Columns); scale, rows and layout stayed")   -- (by design since 2.3.0-beta2: Dim Junk as four cards, a picture row under the key __dimJunk; it was the switch dimJunk)
		local iconHeads, iconKeys, iconText = page("icons")
		-- (1.8.0-beta5, by design) Special Bag Slot Indicators (the glow per kind of bag; beta7: renamed) joins before Icon Corners
		-- (by design since 2.0.0-beta5: Item Icons is redone like Style. Rarity Borders and Icon Border Weight sit on a plain
		-- card with no heading, and the rest in four More cards, whose names count as headings here; it had four headed
		-- cards, Appearance > Marks > Special Bag Slot Indicators > Icon Corners)
		-- (by design since 2.0.0-beta18, Shweep, of the names offered: "all sounds good": Icon Size & Dimming, was Size and Dimming)
		-- (by design since 2.3.0-beta4, Shweep: "Item Icons needs to become multiple sections w/ some goals"; of the drawing, "what
		-- you shared originally was fine": Icon Size on a card of its own, then At a Glance; Icon Corners, Item Level and the
		-- green dot on Corners & Marks, and the special bag indicators on Special Bags, two pages under Item Icons)
		local cornerHeads, cornerKeys, cornerText = page("iconcorners")
		check(iconHeads == "At a Glance" and cornerHeads == "Icon Corners > Marks", skin .. ": Item Icons: " .. iconHeads .. "; Corners & Marks: " .. cornerHeads)
		check(iconKeys.border and iconKeys.iconSize and iconKeys.__dimJunk and cornerKeys.newdot and cornerKeys.iconItemLevel, skin .. ": Rarity Borders, Icon Size and Dim Junk are on Item Icons, Green Dot and Item Level under it on Corners & Marks")   -- (by design since 2.3.0-beta2: Dim Junk as four cards, a picture row under the key __dimJunk; it was the switch dimJunk)
		check(n.db.border == "unc" and n.db.iconSize == 40 and n.db.dimJunk == false and n.db.iconItemLevel == true, skin .. ": moving them changed no value")
		-- the words
		local all = styleText .. " || " .. iconText .. " || " .. cornerText
		check(not all:find("Icon View", 1, true) and not all:find("icon view", 1, true) and not all:find("Icon view", 1, true), skin .. ": no \"Icon View\" or \"icon view\" left: it's Icons view")
		-- (by design since 2.0.0-beta2, Shweep's choice: Icon Layout is named Icons View Layout, since it changes Icons view only)
		-- (by design since 2.0.0-beta7, Shweep: "let's use the word frame": Rarity Borders is named Rarity Frames)
		-- (by design since 2.0.0-beta8: Icon Size's view is a tag after its name; it was in the name, "Icon Size (Icons View)")
		check(all:find("Icons View Layout", 1, true) and all:find("Icon Size", 1, true) and not all:find("Icon Size (Icons View)", 1, true) and all:find("Rarity Frames", 1, true) and not all:find("Rarity Borders", 1, true) and all:find("Item Level (ilvl)", 1, true) and all:find("Green Dot on New Items", 1, true), skin .. ": the new labels")
		check(not all:find("on Icons", 1, true), skin .. ": no \"on Icons\" in labels: the page says it")
		-- (1.6.0-beta4, by design) the approved wording for Show Empty Slots
		-- (by design since 2.0.0-beta18, Shweep: "when we say things like \"By Section\" at end of a sentence it's hard to know it
		-- is speaking of a function": the line names the Sections switch and where it does show)
		check(all:find("Shows your free bag spaces as empty squares in Icons view, when Sections is set to Combined or By Bag.", 1, true) and not all:find("grouping by type", 1, true), skin .. ": Show Empty Slots no longer says \"grouping by type\" (By Section since 1.4.0)")
		-- search still finds them on their new page
		local box = P.frame.search
		box:SetText("rarity"); box:GetScript("OnTextChanged")(box, true)
		local found = false
		-- (by design since 2.0.0-beta5: Rarity Borders is picture cards, so its row is a picture row; it was a row of
		-- written buttons)
		for _, w in ipairs(P.pools.pick) do if w:IsShown() and w.key == "border" then found = true end end
		check(found, skin .. ": searching \"rarity\" finds Rarity Borders")
		box:SetText(""); box:GetScript("OnTextChanged")(box, true)
		P:Hide()
	end
end)()
