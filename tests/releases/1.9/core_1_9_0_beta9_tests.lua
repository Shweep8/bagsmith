-- (by design since 2.0.0-beta1) Settings was redesigned in 2.0: on Style and Windows the settings beyond the essentials
-- sit in folded More cards. This set is about those settings, not the fold, so wherever it loads the addon it reads
-- Settings with every More card open (SettingsPanel.moreOpen). The fold itself, closed by default, is tested in
-- tests/releases/2.0/core_2_0_0_beta1_tests.lua.
-- (by design since 1.10.0-beta12: the 1.10 card leads What's New, so every older entry is one place further down)
-- ======== 1.9.0-beta9 (Shweep, 16 Nov) ========
-- The Total row at small widths ("can the new pinned total fit somehow at smaller widths?") and its backing ("too
-- transparent in classic theme"); heading icons centered ("BagSmith icon is not centered vertically well"); sub-pages'
-- NEW tags given room; Item Text Size (was Text Size); the 1.9 What's New card ("easy to understand and does not
-- sound like AI").
local function boot(skin)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern", view = "list" } }, whatsNewSeen = "1.8.0" }
	local n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta1: every More card open; the note at the top of this file)
	n.version = "1.9.0-beta9"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); M.runTimers(); M.runTimers()
	return n, M, n.Window.main
end

;(function()
	-- the Total row: sums run into the empty cells to their left; when even that's too tight, "(N)", then rounder sums
	-- (money as the game writes it, "2g 60s 22c", so rounding shows; the mock writes "<copper>c")
	local n, M, V = boot()
	local oldMoney = _G.GetMoneyString
	_G.GetMoneyString = function(c)
		local g, s2, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
		local t = {}
		if g > 0 then t[#t + 1] = g .. "g" end
		if s2 > 0 then t[#t + 1] = s2 .. "s" end
		if k > 0 then t[#t + 1] = k .. "c" end
		return table.concat(t, " ")
	end
	V.btnGlobal:GetScript("OnClick")(V.btnGlobal); M.runTimers(); M.runTimers()
	local T = V.totalRow
	-- a narrow plan: Item 0-100, Who 100-140, Where 140-180, Vendor 180-220, Type 220-260, AH Price 260-300 (the mock
	-- measures 6 px a character; its money reads "<copper>c")
	local plan = { { key = "n", colX = 0, x = 26, width = 70 }, { key = "who", x = 104, width = 32 }, { key = "w", x = 144, width = 32 },
		{ key = "v", x = 184, width = 32 }, { key = "t", x = 224, width = 32 }, { key = "ah", x = 264, width = 32 } }
	n.AH.Available = function() return true end
	n.AH.StackValue = function() return 4794 end
	local rows = { { count = 1, sellPrice = 26022 } }
	V:UpdateTotalRow(rows, plan)
	local function at(cell) local p = { cell:GetPoint(1) }; return p[4], p[4] + cell.width end
	local vl, vr = at(T.cells.v)
	-- (by design since 1.9.0-beta10: "V:" and "AH:" before the sums)
	check(T.cells.v.text == "V: 2g 60s 22c" and vr == 216 and vl < 184, "Vendor: the whole sum, ending at its column's right edge, using the empty cells to its left (" .. vl .. ")")
	local al, ar = at(T.cells.ah)
	check(T.cells.ah.text == "AH: 47s 94c" and ar == 296 and al >= vr, "AH Price: the same, after Vendor's (" .. al .. ")")
	check(T.count.text == "(1)" or T.count.text == "(1 item shown)", "the count: " .. tostring(T.count.text))
	-- tighter: the copper goes first
	plan[4] = { key = "v", x = 104, width = 12 }; plan[2] = { key = "who", x = 104, width = 0 }; plan[3] = { key = "w", x = 104, width = 0 }
	V:UpdateTotalRow(rows, plan)
	check(T.count.text == "(1)" or T.count.text == "", "tighter: the count shortens: " .. tostring(T.count.text))
	check(T.cells.v.text == "V: 2g 60s" or T.cells.v.text == "V: 2g", "and the sum is rounded, not cut: " .. tostring(T.cells.v.text))
	-- the exact sums in the tooltip
	GameTooltip.lines = {}
	T:GetScript("OnEnter")(T)
	local tip = table.concat(GameTooltip.lines or {}, " | ")
	check(tip:find("2g 60s 22c", 1, true) and tip:find("47s 94c", 1, true), "hover: the exact sums: " .. tip)
	check((n.errors or 0) == 0, "no errors")
	_G.GetMoneyString = oldMoney
end)()

;(function()
	-- the Total row's backing: the window's own color, solid, in both skins
	for _, skin in ipairs({ "modern", "classic" }) do
		local n, M, V = boot(skin)
		V.btnGlobal:GetScript("OnClick")(V.btnGlobal); M.runTimers(); M.runTimers()
		local T = V.totalRow
		local bg = n.Skins:Current().bg
		local c = T.bg.color or {}
		check(T.bg and c[4] == 1 and c[1] == bg[1] and c[2] == bg[2] and c[3] == bg[3], skin .. ": a solid backing in the window's color")
		check(T.tint and T.tint:IsShown(), skin .. ": with the light tint over it")
		check((n.errors or 0) == 0, skin .. ": no errors")
	end
end)()

;(function()
	-- Settings: icons centered on their heading; the BagSmith mark a touch lower; sub-pages' NEW tags have room
	local n, M = boot()
	local P = n.SettingsPanel
	P:Show()
	-- (by design since 2.0.0-beta7: these three pages' name and icon are their page title, as on every page, and they have
	-- no heading. The title puts the icon at the left of its row and the name right after it, on the row's middle line.
	-- The BagSmith mark on Bag Columns is one pixel lower there, as it was on the heading, and its name stays on the
	-- middle line: what this set is about holds on the title. It was the page's first heading that carried the icon,
	-- hung from the heading's text.)
	for page, nudge in pairs({ bagcols = -1, bankcols = 0, dynamic = 0 }) do
		P:ShowPage(page)
		local first, headed = nil, 0
		for _, t in ipairs(P.pools.pagetitle) do if t:IsShown() and t.icon and t.icon:IsShown() then first = t end end
		for _, h in ipairs(P.pools.head) do if h:IsShown() then headed = headed + 1 end end
		local p = first and { first.icon:GetPoint(1) }
		local tp = first and { first.text:GetPoint(1) }
		check(p and headed == 0 and first.page == page and first.icon.texture == P.PAGE_ICON[page] and p[1] == "LEFT" and p[2] == 2 and p[3] == nudge
			and tp[1] == "LEFT" and tp[2] == first.icon and tp[3] == "RIGHT" and tp[4] == 7 and tp[5] == -nudge,
			page .. ": the icon on the page's title, a pixel lower for the mark, its name on the row's middle line (" .. tostring(p and p[3]) .. ")")
	end
	local by = {}
	for _, b in ipairs(P.navButtons) do by[b.page] = b end
	-- (by design since 2.0.0-beta7: the mark a touch lower is so in the list on the left too, read here; no page's
	-- heading shows the mark now)
	check(P.ICON_NUDGE[P.PAGE_ICON.bagcols] == -1 and by.bagcols.icon.texture == P.PAGE_ICON.bagcols and by.bagcols.icon.points[1][3] == -1 and by.bagcols.text.points[1][5] == 1
		and by.bankcols.icon.points[1][3] == 0, "the BagSmith mark sits a pixel lower in the list, its name where it was; the bank's icon is not moved")
	check(by.bagcols.icon.points[1][2] == 18, "sub-pages: a little less indent (18)")
	-- a sub-page with NEW: its tag may sit where a page's arrow would
	P:ShowPage("columns")
	local b = by.globalcols
	if b.newTag and b.newTag:IsShown() then
		local x = select(4, b.newTag:GetPoint(1)) or 0
		check(x > 170 - 10 - 12 - 40, "the tag sits in the arrow's room: " .. x)
	else
		check(true, "(the name is still too long here: no tag, its page and heading say NEW)")
	end
	-- Item Text Size
	P:ShowPage("look")
	local label
	for _, w in ipairs(P.pools.step) do if w:IsShown() and w.key == "textScale" then label = w.text.text end end
	check(label == "Item Text Size", "Text Size is Item Text Size: " .. tostring(label))
	P:SetQuery("text size")
	local found = {}
	for _, w in ipairs(P.pools.step) do if w:IsShown() then found[w.key] = true end end
	check(found.textScale and found.footerTextScale, "searching \"text size\" finds both")
	P:SetQuery("")
	check((n.errors or 0) == 0, "no errors")
end)()

;(function()
	-- the 1.9 What's New card
	local n, M = boot()
	local WN = n.WhatsNew
	local e = (function() for _, x in ipairs(WN.ENTRIES) do if x.v == "1.9.0" then return x end end return { items = {} } end)()   -- (by design since 1.9.8: eight places down, after 1.9.8's, 1.9.7's, 1.9.6's, 1.9.5's, 1.9.4's, 1.9.3's, 1.9.2's and 1.9.1's entries)   -- (by design since 1.10.1: one more place down, after 1.10.1's entry)   -- (by design since 1.12.0-beta4 and 1.12.1-beta1: one more place down each time, after the 1.12 card and after its 1.12.1 update)   -- (by design since 2.0.0-beta11: one more place down, after the 2.0 card on top of What's New)   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the entry found by its version, not its place)
	check(e.v == "1.9.0" and e.heading == "BagSmith 1.9" and #e.items == 7, "the 1.9 card leads, with seven bullets")
	local heads = {}
	for _, it in ipairs(e.items) do heads[#heads + 1] = it:match("^|cfffac775(.-):|r") end
	-- (by design since 1.9.0-beta10: Alts in Your Tooltips, Shweep's rewording; since beta20: Text and Fonts, was Footer
	-- Text Size, Shweep approved)
	check(table.concat(heads, "|") == "Global Inventory|Alts in Your Tooltips|Compact View|Shared Disenchanting|Text and Fonts|Bolder Borders|Count Every Free Slot",
		"its bullets, as Shweep approved: " .. table.concat(heads, "|"))
	local text = table.concat(e.items, " ")
	check(not text:find("\226\128\148") and not text:find("\226\128\147"), "no em or en dashes")
	check(select(2, text:gsub("Thanks to Jeor!", "")) == 2, "Jeor thanked for Compact View and Bolder Borders")
	-- every "Settings > ..." opens a real page and heading
	local P = n.SettingsPanel
	local links = 0
	for _, it in ipairs(e.items) do
		local linked = WN.Linkify(it)
		for key, heading in linked:gmatch("|Hbagsmith:settings:([%w]+):([^|]*)|h") do
			links = links + 1
			P:Show(); P:ShowPage(key)
			local ok = heading == ""
			for _, h in ipairs(P.pools.head) do if h:IsShown() and h.text.text == heading then ok = true end end
			-- (by design since 2.0.0-beta1: Style and Windows no longer have every one of these headings (Size, Layout, Main
			-- Window); the card that took a heading's settings over answers to its name, so the link still lands: opening
			-- Settings there finds a place to scroll to)
			if not ok then local opened, y = P:Open(key, heading); ok = opened and y ~= nil end
			check(ok, "the link to " .. key .. " > " .. heading .. " lands on that heading")
		end
	end
	check(links == 5, "five links into Settings: " .. links)
	-- an update from 1.8 shows it once, on the 1.9 tab
	WN:ShowLatest(); M.runTimers()
	local c = WN.Card()
	check(c and c:IsShown() and c.sel == 1, "it opens on 1.9")
	check((n.errors or 0) == 0, "no errors")
end)()
