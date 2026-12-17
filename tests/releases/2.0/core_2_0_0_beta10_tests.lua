-- ======== 2.0.0-beta10 (Shweep, 30 Nov): the words ========
-- What he said, and what this set holds to:
--   1. "I really hate Sheets / Sheet Tabs and wonder if we should change all language to simply Tabs": tabs, wherever
--      a player reads. Nothing saved changes, and the old names still find their way (links, search).
--   2. "we should refer to it as Reagent Bag Slot, since you can put other things like Soul Bag in it".
--   3. Of the callout's steps, "if we get rid of both "it's" will it fit one line?"; and "pinned sections and move,
--      pin and hide sections should be at top of "More" under Sections", Move, Pin and Hide Sections first ("You pin
--      there, then choose the highlight").
--   4. The changelog, the README and the version.
-- (beta10's other two sets: core_2_0_0_beta10_quicksetup_tests.lua, Quick Setup's second pass and its coming back
-- after a reload; core_2_0_0_beta10_beside_tests.lua, the windows that open beside the bags.)

local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
-- The six steps' names as wide as the game draws them: measured on Shweep's screenshot of beta8 (Friz Quadrata at the
-- game's small size, the window at its own scale; "Gear set" and "Default section" from the words they share with
-- "Its gear set" and "Its default section"). The mock's letters are 6 wide each, wider than the game's.
local GAME_W = { ["Gear set"] = 43, Junk = 22, Favorites = 45, ["Moved by hand"] = 77, ["Your sections"] = 66, ["Default section"] = 75 }
local function fresh(greet, gameWidths)
	package.loaded.mock = nil
	local M = require("mock")
	M.greetNew = greet and true or nil
	local tex0 = M.tex
	M.tex = function() local t = tex0(); t.SetWidth = function(self, w) self.w = w end; return t end
	if gameWidths then
		local fs0 = M.fs
		M.fs = function()
			local s = fs0()
			local w0 = s.GetStringWidth
			s.GetStringWidth = function(self) return GAME_W[tostring(self.text)] or w0(self) end
			return s
		end
	end
	return M
end
local function boot(skin, profile, o)
	o = o or {}
	local M = fresh(o.greet, o.gameWidths)
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = o.cdb or { version = 1, firstSeen = {} }
	if o.saved == "none" then _G.BagSmithDB = nil
	else _G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.2" } end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel, n.QuickSetup
end
-- The interface reloads ("reload") or the player logs out and in again ("login"): the game writes the saved data
-- (PLAYER_LOGOUT), and the addon loads again with it. before: a change to the saved data in between.
local function again(M, how, before, greet)
	M.fire("PLAYER_LOGOUT")
	local db, cdb = _G.BagSmithDB, _G.BagSmithCharDB
	if before then before(db, cdb) end
	local M2 = fresh(greet ~= false)
	M2.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithDB, _G.BagSmithCharDB, _G.BagSmithWhatsNew = db, cdb, nil
	local n = M2.loadAddon("BagSmith")
	M2.fire("ADDON_LOADED", "BagSmith")
	return n, M2, n.SettingsPanel, n.QuickSetup, function(combat)
		M2.combat = combat and true or false
		if how == "reload" then M2.fire("PLAYER_ENTERING_WORLD", false, true) else M2.fire("PLAYER_ENTERING_WORLD", true, false) end
		M2.runTimers(); M2.runTimers()
	end
end
local function click(M, b) b:GetScript("OnClick")(b); M.runTimers() end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function top(w) return -(w.points[1][5]) end
local function sorted(t) table.sort(t, function(a, b) return top(a) < top(b) end); return t end
local function texts(P) local t = {}; for _, w in ipairs(sorted(shown(P, "text"))) do t[#t + 1] = w.text.text end; return t end
local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end
local function mores(P) local t = {}; for _, w in ipairs(sorted(shown(P, "more"))) do t[#t + 1] = w.title end; return table.concat(t, " | "), t end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function same(c, r, g, b, a) return c and math.abs(c[1] - r) < 1e-9 and math.abs(c[2] - g) < 1e-9 and math.abs(c[3] - b) < 1e-9 and (a == nil or math.abs((c[4] or 1) - a) < 1e-9) end
local function openAll(P) P.moreOpen = setmetatable({}, { __index = function() return true end }) end
local function nav(P) local t = {}; for _, b in ipairs(P.navButtons) do t[#t + 1] = b.text.text end; return table.concat(t, " | ") end
local function link(QS, key) for _, l in ipairs(QS.center.links) do if l:IsShown() and l.key == key then return l end end end
local function lines(QS) local t = {}; for _, l in ipairs(QS.center.lines) do if l:IsShown() then t[#t + 1] = l end end; return t end
local function column(QS)
	local t = {}
	for _, b in ipairs(QS.col.rows) do t[#t + 1] = (b.here and ">" or (b.picked and "*" or "")) .. b.name.text .. "=" .. tostring(b.value.text) end
	return table.concat(t, "; ")
end
local function rowOf(P, key) for _, pool in ipairs({ "pick", "seg", "check" }) do for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end end
local function pt(p, names)
	local t = {}
	for _, x in ipairs(p or {}) do t[#t + 1] = type(x) == "table" and ((x == UIParent and "UIParent") or (names and names[x]) or "frame") or tostring(x) end
	return table.concat(t, ",")
end
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } }

------------------------------------------------------------------------
-- 1. Tabs, wherever a player reads
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, { sheets = SHEETS })
	P:Show(); M.runTimers()
	local list = nav(P)
	check(list:find("Tabs | Bag Tabs | Bank Tabs | Global Inv Tabs", 1, true) ~= nil and not list:find("Sheet", 1, true), skin .. ": Settings' list says Tabs, Bag Tabs, Bank Tabs, Global Inv Tabs: " .. list)
	-- the pages are the pages they were: nothing saved or linked by their ids changes
	local ids = {}
	for _, p in ipairs(P:PageLabels()) do ids[p[2]] = p[1] end
	check(ids["Tabs"] == "sheets" and ids["Bag Tabs"] == "bagsheets" and ids["Bank Tabs"] == "banksheets" and ids["Global Inv Tabs"] == "globalsheets", skin .. ": the same four pages under their new names")
	check(ids["Sheets"] == "sheets" and ids["Bag Sheets"] == "bagsheets" and ids["Bank Sheets"] == "banksheets" and ids["Global Inv Sheets"] == "globalsheets", skin .. ": and the names they had still lead to them")
	-- an older note's "Settings > Sheets > Bag Sheets" is still a link to that page; so is the new name
	local old, new = n.WhatsNew.Linkify("See Settings > Sheets > Bag Sheets for more."), n.WhatsNew.Linkify("See Settings > Tabs > Bag Tabs for more.")
	check(old:find("bagsheets", 1, true) ~= nil and new:find("bagsheets", 1, true) ~= nil and old ~= "See Settings > Sheets > Bag Sheets for more.", skin .. ": a note that names the old page still links to it: " .. old)
	local styleOld = n.WhatsNew.Linkify("Settings > Style > Sheet Tabs")
	check(styleOld:find("look", 1, true) ~= nil, skin .. ": (a note that names Style's old card still links to Style: " .. styleOld .. ")")
	-- the pages themselves
	P:ShowPage("sheets"); M.runTimers()
	local t = texts(P)
	local tabsCheck = rowOf(P, "sheetViews")
	-- (by design since 2.0.0-beta18, Shweep: the tab rows "to the primary setting page for Tabs and put it at top of that page as
	-- the primary settings": the page's line says so first, and Tab Type is on it, so no line points at Style for icons)
	-- (by design since 2.0.0-beta28, Shweep: "should the header of this maybe changed to \"setup\" since view is just one
	-- aspect of it?": Tabs Remember Their Setup)
	check(tabsCheck and tabsCheck.text.text == "Tabs Remember Their Setup" and has(t, "How your tabs look and where they sit.\nChoose and order each window's tabs in Bag Tabs and Bank Tabs."), skin .. ": the Tabs page: Tabs Remember Their View, and where to order them")
	check(not has(t, "Want icons instead of names? Settings > Style > Tabs.") and rowOf(P, "tabStyle") ~= nil, skin .. ": Tab Type is on it, and nothing points at Style for icons")
	P:ShowPage("sorting"); M.runTimers()
	local junk = rowOf(P, "hideJunk")
	check(junk and junk.text.text == "Hide Junk on the All Tab" and junk.help.text == "Junk stays on its own tab", skin .. ": Sorting & Filters: Hide Junk on the All Tab")
	P:ShowPage("bagsheets"); M.runTimers()
	t = texts(P)
	local lead = false
	for _, x in ipairs(t) do if x:find("^Your bags window's tabs%. Check a tab to show it%. All is always shown, but you can move it%. Save tabs of your own from the Filter panel") then lead = true end end   -- (by design since 2.3.0-beta1: the plain-words pass, audit #14)
	check(lead, skin .. ": Bag Tabs' first line speaks of tabs: " .. tostring(t[1]))
	P:ShowPage("globalsheets"); M.runTimers()
	t = texts(P)
	check(has(t, "Check a tab to show it in Global Inventory. All is always shown, but you can move it. Only the built-in tabs show there, since tabs you make belong to your profile. Bank shows what's in your characters' banks."),   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #5 and audit #12)
		skin .. ": Global Inv Tabs' line too")
	-- a link that names a page's card by the name it had lands on that card, on each of the four pages
	for _, was in ipairs({ { "sheets", "Sheets", "Tabs" }, { "bagsheets", "Bag Sheets", "Bag Tabs" }, { "banksheets", "Bank Sheets", "Bank Tabs" }, { "globalsheets", "Global Inv Sheets", "Global Inv Tabs" } }) do
		local okOld, yOld = P:Open(was[1], was[2]); M.runTimers()
		local okNew, yNew = P:Open(was[1], was[3]); M.runTimers()
		check(okOld and okNew and type(yNew) == "number" and yOld == yNew, skin .. ": a link to " .. was[2] .. " lands where one to " .. was[3] .. " does (" .. tostring(yOld) .. ", " .. tostring(yNew) .. ")")
	end
	-- Style's folded card, and a link that still says Sheet Tabs
	-- (by design since 2.0.0-beta18: Style has no Tabs card; a link that names Style's Sheet Tabs or Tabs lands on the Tabs page,
	-- whose card holds the rows)
	P:ShowPage("look"); M.runTimers()
	check(more(P, "Tabs") == nil and more(P, "Sheet Tabs") == nil, skin .. ": Style has no Tabs card: " .. mores(P))
	local ok = P:Open("look", "Sheet Tabs"); M.runTimers()
	check(ok and P.page == "sheets" and rowOf(P, "tabStyle") ~= nil, skin .. ": a link to Style's Sheet Tabs opens the Tabs page, Tab Type on it")
	P:Open("look", "Tabs"); M.runTimers()
	check(P.page == "sheets" and rowOf(P, "tabStyle") ~= nil, skin .. ": (and so does one to Style's Tabs)")
	-- search: "sheet" finds what "tab" finds
	P:SetQuery("sheet"); M.runTimers()
	local bySheet = {}
	for _, pool in ipairs({ "check", "pick", "seg", "btn" }) do for _, w in ipairs(shown(P, pool)) do bySheet[#bySheet + 1] = tostring(w.key or (w.label and w.label.text) or (w.text and w.text.text)) end end
	table.sort(bySheet)
	P:SetQuery("tab"); M.runTimers()
	local byTab = {}
	for _, pool in ipairs({ "check", "pick", "seg", "btn" }) do for _, w in ipairs(shown(P, pool)) do byTab[#byTab + 1] = tostring(w.key or (w.label and w.label.text) or (w.text and w.text.text)) end end
	table.sort(byTab)
	check(#bySheet > 3 and table.concat(bySheet, ",") == table.concat(byTab, ",") and has(bySheet, "sheetViews") and has(bySheet, "tabStyle"), skin .. ": searching Settings for \"sheet\" finds what \"tab\" finds (" .. #bySheet .. " rows)")
	check(P.SEARCH_SAME[2][1] == "sheet" and P.SEARCH_SAME[2][2] == "tab" and P.SEARCH_SAME[1][1] == "border", skin .. ": (sheet and tab are one word to the search, as border and frame are)")
	P:SetQuery(""); M.runTimers()
	-- the profile's part
	local part
	for _, x in ipairs(n.PROFILE_PARTS) do if x.key == "Sheets" then part = x end end
	check(part and part.label == "Custom Tabs" and part.help == "The tabs you saved for the bags and the bank, and the order of all your tabs." and part.keys[1] == "sheets", skin .. ": the part a character can keep for itself is Custom Tabs (its key and what it holds unchanged)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the bags' own words
	local n, M = boot("modern", { sheets = SHEETS })
	ToggleAllBags(); M.runTimers()
	local V = n.Window.main
	check(V.tabAdd.tip == "New tab: save a search and its filters as a tab of your own" and V.tabEdit.tip == "Edit this tab: rename, change its filters, or delete it", "the plus and the pencil beside the tabs speak of tabs")
	check(V.tabMore.tip == "More Tabs" and V.tabMore.tipSub == "The tabs that don't fit, and New Tab...", "More Tabs, and what it holds")
	-- the Filter panel: Save as Tab; editing one: Edit Tab, Delete Tab
	n.Popups:OpenFilters(V, "new"); M.runTimers()
	local F = n.Popups.filter
	check(F and F:IsShown() and F.saveBtn.label.text == "Save as Tab" and F.saveHint.text == "A tab shows only these items. A section groups them together wherever they show.", "the Filter panel saves a tab: " .. tostring(F and F.saveBtn.label.text))
	n.Popups:OpenFilters(V, "edit", "Cloth"); M.runTimers()
	F = n.Popups.filter
	check(F.title.text == "Tab: Cloth" and F.sheetLabel.text == "Edit Tab" and F.deleteBtn.label.text == "Delete Tab", "editing one: " .. tostring(F.title.text) .. ", " .. tostring(F.sheetLabel.text) .. ", " .. tostring(F.deleteBtn.label.text))
	-- Sections on a Tab
	n.Sections:OpenSheetSections(); M.runTimers()
	local SS = _G.BagSmithSheetSections
	check(SS and SS:IsShown() and SS.title.text == "Sections on a Tab" and SS.sheetLabel.text == "Tab" and SS.pick.tip == "The tab to set sections for.", "Sections on a Tab: " .. tostring(SS and SS.title.text))
	check(n.Sections.SHEET_GONE == "That tab isn't there any more, so nothing was changed.", "its line for a tab that is gone")
	-- none of the old words is left where a player reads (history's notes keep the names of their day)
	-- (by design since 2.7.1: the lines are gathered and joined once. Adding each line to one growing text copied the
	-- whole text every time, so the memory it took grew with the square of these files' size: several gigabytes by
	-- now, enough that a worker running this set was killed mid-suite. What is read and checked is the same.)
	local parts = {}
	for _, f in ipairs({ "Core/Sections.lua", "Core/Settings.lua", "Core/Slash.lua", "Core/TabIcons.lua", "Core/Classify.lua", "Core/Init.lua", "Frames/Popups.lua", "Frames/SectionEditor.lua", "Frames/SectionsUI.lua",
		"Frames/SettingsPanel.lua", "Frames/View.lua", "Frames/ViewList.lua", "Frames/Window.lua", "Frames/QuickSetup.lua", "Frames/Drawer.lua", "Frames/Bank.lua", "Frames/RuleList.lua" }) do
		-- code only: a comment may name what a thing was called
		local body = slurp("BagSmith/" .. f):gsub("%-%-%[%[.-%]%]", "")
		for line in (body .. "\n"):gmatch("(.-)\n") do parts[#parts + 1] = (line:gsub("%s%-%-.*$", ""):gsub("^%-%-.*$", "")) end
	end
	local src = table.concat(parts, "\n") .. "\n"
	local left = {}
	for _, old in ipairs({ "Save as Sheet", "New Sheet", "Edit Sheet", "Delete Sheet", "More Sheets", "Sections on a Sheet", "Sections on This Sheet", "Custom Sheets", "Sheets Remember", "the All Sheet", "this sheet", "a sheet",
		"every sheet", "some sheets", "your sheets", "saved sheets", "Sheet: ", "sheet name", "No sheet" }) do
		if src:find(old, 1, true) then left[#left + 1] = old end
	end
	check(#left == 0, "none of the old words is left in what the windows say (" .. table.concat(left, ", ") .. ")")
	-- the only places that still say them: the names links and searches are forgiven
	local names = {}
	for q in src:gmatch("\"([^\"\n]*Sheets?[^\"\n]*)\"") do if q:find("%u%l+ Sheets?$") or q == "Sheets" or q == "Sheet Tabs" then names[q] = true end end
	local kept = {}
	for q in pairs(names) do kept[#kept + 1] = q end
	table.sort(kept)
	check(table.concat(kept, ", ") == "Bag Sheets, Bank Sheets, Global Inv Sheets, Sheet Tabs, Sheets", "the old names live on only as names a link may still use: " .. table.concat(kept, ", "))
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The Reagent Bag Slot
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:Show(); M.runTimers()
	openAll(P)
	P:ShowPage("sections"); M.runTimers()
	local r = rowOf(P, "reagent")
	-- (by design since 2.0.0-beta18, Shweep: "Combined", where it said All)
	check(r and r.text.text == "Reagent Bag Slot (Sections: Combined)" and r.help.text == "When Sections is set to By Section, this slot's items are sorted by type.\nBy Bag shows each bag as a section.", skin .. ": the row: " .. tostring(r and r.text.text))
	P.moreOpen = {}
	P:ShowPage("sections"); M.runTimers()
	local m = more(P, "Keys & Reagent Bag Slot")
	check(m and m.summary == "Keys on their own, reagent bag slot on its own" and more(P, "Keys & Reagent Bag") == nil, skin .. ": its folded card: " .. tostring(m and m.summary))
	n:Set("reagent", "inline"); M.runTimers()
	check(more(P, "Keys & Reagent Bag Slot").summary:find("reagent bag slot mixed in", 1, true) ~= nil, skin .. ": and mixed in: " .. more(P, "Keys & Reagent Bag Slot").summary)
	local ok = P:Open("sections", "Keys & Reagent Bag"); M.runTimers()
	check(ok and more(P, "Keys & Reagent Bag Slot").open == true, skin .. ": a link that says Keys & Reagent Bag still opens it")
	check(n.Sections:Label("~rb") == "Reagent Bag Slot", skin .. ": the section's name: " .. tostring(n.Sections:Label("~rb")))
	-- When the Main Window Opens: its third choice, and the folded card's line when it is the one in use
	openAll(P)
	P:ShowPage("window"); M.runTimers()
	local seg
	for _, w in ipairs(shown(P, "seg")) do if w.key == "__openWindows" then seg = w end end
	local choices = {}
	for _, c in ipairs(seg and seg.btns or {}) do if c:IsShown() then choices[#choices + 1] = c.label.text end end
	check(table.concat(choices, " | ") == "Open Main Window Only | Auto-Open All Bags | Auto-Open Reagent Bag Slot", skin .. ": When the Main Window Opens: " .. table.concat(choices, " | "))
	click(M, seg.btns[3])
	P.moreOpen = {}
	P:ShowPage("window"); M.runTimers()
	check(n.db.reagentWindow == true and more(P, "Individual Bag Windows").summary == "Auto-Open Reagent Bag Slot", skin .. ": picked, the folded card says so: " .. tostring(more(P, "Individual Bag Windows").summary))
	local src = slurp("BagSmith/Frames/SettingsPanel.lua")
	check(not src:find("\"Auto%-Open Reagent Bag\"") and not src:find("Reagent Bag %(Sections: All%)"), skin .. ": (the old names are gone from Settings)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	local n, M = boot("modern")
	ToggleAllBags(); M.runTimers()
	local V = n.Window.main
	check(V.btnReagent and V.btnReagent.tip == "Show the bag in your reagent bag slot in its own small window", "the footer's leaf: " .. tostring(V.btnReagent and V.btnReagent.tip))
end

------------------------------------------------------------------------
-- 3. The callout's steps on one line; Sections' folded cards in his order
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, nil, { gameWidths = true })
	P:Show(); M.runTimers()
	P:ShowPage("sections"); M.runTimers()
	local function names(st) local t = {}; for i, c in ipairs(st.chips) do if c:IsShown() then t[#t + 1] = c.name end end; return table.concat(t, " > ") end
	local function laid(st)
		local lines, right, widths = {}, 0, {}
		for _, c in ipairs(st.chips) do
			if c:IsShown() then
				lines[c.points[1][5]] = true
				right = math.max(right, c.points[1][4] + c:GetWidth())
				widths[#widths + 1] = c:GetWidth()
			end
		end
		local nLines = 0
		for _ in pairs(lines) do nLines = nLines + 1 end
		return nLines, right, table.concat(widths, ",")
	end
	local st = shown(P, "steps")[1]
	check(st and names(st) == "Junk > Favorites > Moved by hand > Your sections > Default section", skin .. ": the steps, without \"Its\": " .. tostring(st and names(st)))
	check(P.STEP_PAD == 7 and P.STEP_GAP == 12 and P.STEP_H == 22, skin .. ": 7 either side of a step's name and 12 between steps (8 and 18 until then)")
	local nLines, right, widths = laid(st)
	check(nLines == 1 and widths == "36,59,91,80,89" and right == 2 + 36 + 59 + 91 + 80 + 89 + 4 * 12, skin .. ": five steps, each its name and 14, 12 apart: " .. widths .. ", ending at " .. right)
	-- with a gear set showing as a section there are six, and they stand on one line
	local GS = n.GearSets
	local avail, showing = GS.Available, GS.Showing
	GS.Available = function() return true end; GS.Showing = function() return true end
	P:Refresh(); M.runTimers()
	st = shown(P, "steps")[1]
	local six = names(st)
	nLines, right, widths = laid(st)
	check(six == "Gear set > Junk > Favorites > Moved by hand > Your sections > Default section", skin .. ": with gear sets as sections, six steps: " .. six)
	-- a callout's row is 490 wide (513 less the card's 10 either side and its bar's 3), and a step may end 2 short of it
	check(nLines == 1 and right == 474 and right <= 490 - 2 - 12, skin .. ": at the game's letter widths all six stand on one line, with room to spare (they end at " .. right .. " of 488)")
	-- as beta8 had them (\"Its gear set\", \"Its default section\", 8 and 18) they ran to a second line: the fault he saw
	local was = 2 + (56 + 16) + (22 + 16) + (45 + 16) + (77 + 16) + (66 + 16) + (88 + 16) + 5 * 18
	check(was > 488, skin .. ": (as beta8 had them the six came to " .. was .. ": a second line)")
	-- an arrow between one step and the next, in the middle of the gap
	local arrows = 0
	for i, a in ipairs(st.arrows) do if a:IsShown() then arrows = arrows + 1; if a.points[1][4] ~= (12 - 9) / 2 then arrows = -99 end end end
	check(arrows == 5, skin .. ": five arrows, each in the middle of its gap")
	GS.Available, GS.Showing = avail, showing
	-- the order of the folded cards
	P:ShowPage("sections"); M.runTimers()
	local list = mores(P)
	check(list == "Move, Pin and Hide Sections | Pinned Sections | Keys & Reagent Bag Slot | Consumables | Gear", skin .. ": Sections' folded cards, in his order: " .. list)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. The changelog, the README and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 1.12.3 was published, 30 Nov: its section follows 2.0.0's; this read up to 1.12.2's heading, and before that 1.12.1's)   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- Sheets are called tabs everywhere now. Settings > Sheets is Settings > Tabs, with Bag Tabs, Bank Tabs and Global Inv Tabs under it, and Save as Sheet is Save as Tab. Your saved tabs carry over, and searching Settings for \"sheet\" still finds them.\n", 1, true),
		"Changed: sheets are called tabs")
	check(flat:find("\n- The reagent bag is called the Reagent Bag Slot, since other bags, like a Soul Bag, can go in it.\n", 1, true), "Changed: the Reagent Bag Slot")
	check(flat:find("\n- Windows that open beside your bags, like the Currency Drawer and the Disenchant Helper, open just past your tabs when they stand on that side.\n", 1, true), "Changed: windows beside the bags and the tabs")
	-- (by design since 2.0.0-beta31: ten steps, with Collapsible Tabs' own)
	-- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth)
	check(flat:find("\n- Quick Setup: eleven short steps to set up your bags, each with a small drawing of what it does.", 1, true), "New: Quick Setup, nine steps")
	-- (by design since 2.0.0-beta18: the tab rows are on Settings > Tabs, and the three entries say so)
	-- (by design since 2.0.0-beta32, his Option A: Tab Placement is in the Tabs page's folded Placement and Collapsing, and
	-- the entry says "Tab Placement (Settings > Tabs > Placement and Collapsing)")
	check(flat:find("Settings > Tabs, set Tab Type to Icons", 1, true) and flat:find("Settings > Tabs > Tab Position", 1, true) and flat:find("Tab Placement (Settings > Tabs > Placement, Collapsing & Hiding)", 1, true)   -- (by design since 2.0.0-beta16, Shweep: "also can we rename \"Along the bottom\"": the row is Bottom Tab Placement; since beta26 Tab Placement, for every side)   -- (by design since 2.0.0-beta39: the fold's new name)
		and flat:find("Settings > Tabs > Bag Tabs or Bank Tabs", 1, true), "the entries that send you to the tabs' settings name them as they are now")
	-- the only "Sheet" left in 2.0.0's notes is the entry that says what they were called
	local n = 0
	for _ in top:gmatch("[Ss]heet") do n = n + 1 end
	check(n == 4, "2.0.0's notes say \"sheet\" only where they say what tabs were called (" .. n .. ")")
	local changed = flat:match("\nChanged:\n(.-)\n\nFixed:") or ""
	local nChanged, nAll = 0, 0
	for _ in ("\n" .. changed):gmatch("\n%- ") do nChanged = nChanged + 1 end
	for _ in ("\n" .. top):gmatch("\n%- ") do nAll = nAll + 1 end
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 120 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	-- (by design since 2.0.0-beta12: 25 in all, one more under New for the bag sorting choices)
	-- (by design since 2.0.0-beta14: one more under Changed, menus showing what kind of choice a row is: 26, twelve changed)
	-- (by design since 2.0.0-beta16: one more under New, No Tabs, and one more under Fixed, Full-Width Pinned in All: 28, thirteen new, three fixed)
	-- (by design since 2.0.0-beta17: one more under New, the restart reminder: 29 entries, fourteen new. The section also
	-- opens with a Heads up list of three lines, Shweep: "the idea is a good idea to add to our 2.0 notes", which a count
	-- of every "- " line takes in: 32 lines)
	-- (by design since 2.0.0-beta18: two more under Changed, the Sections choice All called Combined and the icon buttons for
	-- Merge Stacks and List / Icons, and a fourth Heads up line, the rename: 31 entries, fourteen changed; 35 "- " lines)
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry, the beta23 re-audit's BS23-03: 32 entries, four fixed; 36 "- " lines)
	-- (by design since 2.0.0-beta26: a fifth Heads up line, the new look of tabs with names, Shweep: "the new tabs we have for icons, I want to use that with names"; 37 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: 36 entries, sixteen new, sixteen changed; 41 "- " lines)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time)
	check(nChanged == 16 and nAll == 46 and not long and not dash, "sixteen changed, 39 entries in all under five Heads up lines; no long line, no dashes (" .. nChanged .. ", " .. nAll .. ")")
	local readme = slurp("README.md")
	check(readme:find("- **Sorting, Merge Stacks and search,** with filters and saved views as tabs of your own.", 1, true) and not readme:find("(sheets)", 1, true), "the README speaks of tabs")
	local toc = slurp("BagSmith/BagSmith.toc")
	local beta = tonumber(toc:match("## Version: 2%.0%.0%-beta(%d+)\n"))
	local final = toc:find("## Version: 2%.0%.%d+\n") ~= nil or toc:find("## Version: [3-9]%.") ~= nil or toc:find("## Version: 2%.[1-9]") ~= nil
	check((beta and beta >= 10) or final, "the TOC is at 2.0.0-beta10 or later (the exact version is pinned in tests/run.lua)")
	-- no dash in anything a player reads from these files
	for _, f in ipairs({ "BagSmith/Frames/QuickSetup.lua", "README.md" }) do
		local s = slurp(f)
		check(not s:find("\226\128\148") and not s:find("\226\128\147"), "no em or en dash in " .. f)
	end
end
