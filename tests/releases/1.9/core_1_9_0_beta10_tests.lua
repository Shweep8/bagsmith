-- (by design since 2.0.0-beta1) Settings was redesigned in 2.0: on Style and Windows the settings beyond the essentials
-- sit in folded More cards. This set is about those settings, not the fold, so wherever it loads the addon it reads
-- Settings with every More card open (SettingsPanel.moreOpen). The fold itself, closed by default, is tested in
-- tests/releases/2.0/core_2_0_0_beta1_tests.lua.
-- (by design since 1.10.0-beta12: the 1.10 card leads What's New, so every older entry is one place further down)
-- ======== 1.9.0-beta10 (Shweep, 17 Nov) ========
-- Settings: an icon for each main page (Shweep's concepts, drawn twice), a title with its icon at the top of each main
-- page, every Settings icon in the accent color, dimmed ("maybe 80-50%"), the open page's at full strength. The Total
-- row's sums read "V:" and "AH:". The What's New card: "ruleset", and the tooltip bullet about tooltips and alts.
local function boot(skin)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern", view = "list" } } }
	local n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta1: every More card open; the note at the top of this file)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); M.runTimers(); M.runTimers()
	return n, M, n.Window.main
end

;(function()
	for _, skin in ipairs({ "modern", "classic" }) do
		local S = skin .. ": "
		local n, M = boot(skin)
		local P = n.SettingsPanel
		P:Show(); P:ShowPage("general")
		local by = {}
		for _, b in ipairs(P.navButtons) do by[b.page] = b end
		local main = { general = "general", look = "style", icons = "icons", window = "windows", sections = "sections", columns = "columns",
			sheets = "sheets", sorting = "filter", automation = "auto", keys = "keys", plugins = "plugins", profile = "profile", advanced = "advanced" }
		local all = true
		for page, f in pairs(main) do
			local b = by[page]
			if not (b and b.icon and tostring(b.icon.texture):find("ui%-set%-" .. f .. "%.tga")) then all = false; check(false, S .. page .. ": its icon") end
		end
		check(all, S .. "each of the 13 main pages has its icon in the list")
		-- the accent, dimmed; the open page's at full strength
		local ar, ag, ab = n.Skins:Accent()
		local on, off = by.general.icon.color or {}, by.look.icon.color or {}
		check(on[1] == ar and on[2] == ag and on[3] == ab and on[4] == 1, S .. "the open page's icon: the accent, full")
		check(off[1] == ar and off[4] == P.ICON_DIM and P.ICON_DIM >= 0.5 and P.ICON_DIM <= 0.8, S .. "the others: the accent, dimmed (" .. tostring(off[4]) .. ")")
		-- a title with its icon at the top of a main page, snug above the first section
		local title
		for _, t in ipairs(P.pools.pagetitle) do if t:IsShown() then title = t end end
		check(title and title.text.text == "General" and tostring(title.icon.texture):find("ui%-set%-general") and (title.icon.color or {})[4] == 1, S .. "General's title, with its icon")
		-- (by design since 2.0.0-beta8: General is redone and has no headings. Under its title comes the line saying what
		-- the page is for, and the page's plain card starts where that line ends. It was the page's first heading that
		-- had to start within 20 px of the title's top: the line is held to the same 20 px, 18 in fact, and the card to
		-- the line's end.)
		local top, line, cardTop, headings = nil, nil, nil, 0
		for _, h in ipairs(P.pools.head) do if h:IsShown() then headings = headings + 1 end end
		for _, w in ipairs(P.pools.text) do if w:IsShown() then local y = -select(5, w:GetPoint(1)); if not top or y < top then top = y; line = w end end end
		for _, c in ipairs(P.pools.card) do if c:IsShown() then local y = -select(5, c:GetPoint(1)); if not cardTop or y < cardTop then cardTop = y end end end
		local ty = -select(5, title:GetPoint(1))
		check(headings == 0 and top and top - ty <= 20 and top - ty == 18 and line.text.text == "How BagSmith opens, what it adds to tooltips, and what it tells you." and cardTop == top + line:GetHeight(),
			S .. "the first section right under it (" .. tostring(top and top - ty) .. " px): the page's opening line, then its plain card where the line ends")
		-- (by design since 2.0.0-beta7: a page under another has the title every page has, its name with its icon before
		-- it in the accent at full strength, in the same row and place as General's, and it has no heading. It had no
		-- title: its first heading carried the icon, dimmed.) Not while searching, as before.
		local tx = select(4, title:GetPoint(1))   -- (where General's title was, before the row is used again)
		P:ShowPage("bagcols")
		local shown = false
		local sub, subs, headed = nil, 0, 0
		for _, t in ipairs(P.pools.pagetitle) do if t:IsShown() then sub = t; subs = subs + 1 end end
		for _, h in ipairs(P.pools.head) do if h:IsShown() then headed = headed + 1 end end
		local sc = sub and sub.icon.color or {}
		local sip, stp = sub and sub.icon.points[1] or {}, sub and sub.text.points[1] or {}
		check(subs == 1 and headed == 0 and sub == title and sub.page == "bagcols" and sub.text.text == "Bag Columns" and sub.icon:IsShown() and sub.icon.texture == P.PAGE_ICON.bagcols
			and sc[1] == ar and sc[2] == ag and sc[3] == ab and sc[4] == 1 and -select(5, sub:GetPoint(1)) == ty and select(4, sub:GetPoint(1)) == tx
			and sip[1] == "LEFT" and sip[2] == 2 and stp[1] == "LEFT" and stp[2] == sub.icon and stp[3] == "RIGHT",
			S .. "Bag Columns: its title, where General's was, with its icon before its name in the accent at full strength, and no heading")
		-- (by design since 2.0.0-beta7: Bag Columns has no heading now, so a heading's icon is read on the Loot Helper's
		-- page, which still leads with one; it is dimmed there as it was on Bag Columns)
		-- (by design since 2.0.0-beta8: the Loot Helper's page is redone too and takes the title every page has. No page
		-- leads with a heading that carries its icon any more, so there is no heading's icon left to read: the page's
		-- icon is on its title, in the accent at full strength, and the page has no heading. It was "a heading's icon:
		-- the accent, dimmed", read from the Loot Helper's first heading. The icons that are still dimmed are the list's,
		-- checked above.)
		P:ShowPage("loothelper")
		local hc, lt, lts, lheads = nil, nil, 0, 0
		for _, h in ipairs(P.pools.head) do if h:IsShown() then lheads = lheads + 1 end end
		for _, t in ipairs(P.pools.pagetitle) do if t:IsShown() then lt = t; lts = lts + 1 end end
		hc = lt and lt.icon:IsShown() and lt.icon.color
		check(lts == 1 and lheads == 0 and lt.page == "loothelper" and lt.text.text == "Loot Helper" and lt.icon.texture == P.PAGE_ICON.loothelper and tostring(lt.icon.texture):find("ui%-pouch%.tga")
			and hc and hc[1] == ar and hc[2] == ag and hc[3] == ab and hc[4] == 1 and P.ICON_DIM < 1,
			S .. "the Loot Helper's icon is on its title: the accent, at full strength, not dimmed; and the page has no heading")
		P:SetQuery("bag")
		shown = false
		for _, t in ipairs(P.pools.pagetitle) do if t:IsShown() then shown = true end end
		check(not shown, S .. "searching: no title")
		P:SetQuery("")
		check((n.errors or 0) == 0, S .. "no errors")
	end
	for _, f in ipairs({ "general", "style", "icons", "windows", "sections", "columns", "sheets", "filter", "auto", "keys", "plugins", "profile", "advanced" }) do
		local h = io.open("BagSmith/Media/ui-set-" .. f .. ".tga", "rb")
		local head = h and h:read(18)
		if h then h:close() end
		-- (by design since 1.9.5-beta1: stored compressed, type 10, or plainly, type 2)
		check(head and (head:byte(3) == 2 or head:byte(3) == 10) and head:byte(13) == 64 and head:byte(15) == 64 and head:byte(17) == 32, "ui-set-" .. f .. ".tga: 64x64, 32-bit")
	end
end)()

;(function()
	-- the Total row: "V:" and "AH:"
	local n, M, V = boot()
	n.AH.Available = function() return true end
	n.AH.StackValue = function(_, r) return 100 * (r.count or 1) end
	V.btnGlobal:GetScript("OnClick")(V.btnGlobal); M.runTimers(); M.runTimers()
	local T = V.totalRow
	check(tostring(T.cells.v.text):find("^V: ") and tostring(T.cells.ah.text):find("^AH: "), "the sums read V: and AH:, as section headers write theirs")
	check((n.errors or 0) == 0, "no errors")
end)()

;(function()
	-- What's New: Shweep's rewording
	local n = boot()
	local e = (function() for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "1.9.0" then return x end end return { items = {} } end)()   -- (by design since 1.9.8: eight places down, after 1.9.8's, 1.9.7's, 1.9.6's, 1.9.5's, 1.9.4's, 1.9.3's, 1.9.2's and 1.9.1's entries)   -- (by design since 1.10.1: one more place down, after 1.10.1's entry)   -- (by design since 1.12.0-beta4 and 1.12.1-beta1: one more place down each time, after the 1.12 card and after its 1.12.1 update)   -- (by design since 2.0.0-beta11: one more place down, after the 2.0 card on top of What's New)   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the entry found by its version, not its place)
	check(e.items[1]:find("on this ruleset", 1, true) and not e.items[1]:find("realm", 1, true), "Global Inventory: \"ruleset\", not \"realm\"")
	check(e.items[1]:find("Down at the bottom, the Total tells you what it's all worth.", 1, true), "its last sentence, reworded")
	check(e.items[2]:find("^|cfffac775Alts in Your Tooltips:|r") and e.items[2]:find("you and your alts", 1, true) and e.items[2]:find("Settings > General > Tooltips", 1, true),
		"the tooltip bullet: about tooltips and alts")
	check(not table.concat(e.items, " "):find("\226\128\148"), "no em dashes")
	check((n.errors or 0) == 0, "no errors")
end)()
