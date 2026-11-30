-- ======== 2.0.0-beta9: Quick Setup (Shweep, 30 Nov) ========
-- His brief: "includes a majority of the skeletons if not all of them, it has a progress bar of sorts, so it doesn't
-- feel endless, and that you can skip out of it at any time and keep what you did so far"; "an optional place (maybe
-- a link in a corner) to upload a profile and as such skip past onboarding"; "loading it should default to what you
-- already have configured if you are not new to it"; "the first page should have a reset to defaults ... w/ a warning
-- of course"; then, of two layouts sketched for him, "Layout A" (the picks on the left 70%, Your Setup on the right
-- 30%, the player's own bags as the demo); "want to differentiate skipping to next step and skipping out of
-- onboarding"; "All the words used need to be player friendly ... and match what's in settings always now and in
-- future".
--
--   1. The rows Quick Setup shares with Settings are written once (Panel.ROWS): the same in both, word for word.
--   2. Opening it from the top of Settings: what steps aside, what appears, the first page.
--   3. The seven steps: each one's question, line, rows and where-line; the bar; the column; nothing scrolls.
--   4. A pick is saved at once, and leaving keeps it.
--   5. The two kinds of skip, Back, the column's jumps, the last page.
--   6. A profile code in place of setting up.
--   7. Reset to Defaults on the first page.
--   8. Who it opens for by itself: someone new, once.
--   9. Settings asked for: Quick Setup steps aside, and the window is as it was.
--  10. Beside the bags.
--  11. The changelog and the version.

local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, profile, saved)
	package.loaded.mock = nil
	local M = require("mock")
	-- (the mock's textures keep no size: these do, so the progress bar's fill can be measured)
	M.greetNew = true   -- (this set is the one about Quick Setup: the mock's player is greeted as the game's would be)
	local tex0 = M.tex
	M.tex = function() local t = tex0(); t.SetWidth = function(self, w) self.w = w end; return t end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	if saved == "none" then _G.BagSmithDB = nil
	else
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.2" }
		for k, v in pairs(type(saved) == "table" and saved or {}) do _G.BagSmithDB[k] = v end
	end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel, n.QuickSetup
end
local function click(M, b) b:GetScript("OnClick")(b); M.runTimers() end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function top(w) return -(w.points[1][5]) end
local function sorted(t) table.sort(t, function(a, b) return top(a) < top(b) end); return t end
local function texts(P) return sorted(shown(P, "text")) end
local function title(P) local t = shown(P, "ptitle"); return #t == 1 and t[1].text.text or ("(" .. #t .. " titles)") end
-- the rows of the page in hand, top to bottom: "pick:skin", "toggles:Open My Bags At"
local ROW_POOLS = { "pick", "seg", "check", "toggles", "step", "color", "dropdown" }
local function rows(P)
	local t = {}
	for _, pool in ipairs(ROW_POOLS) do for _, w in ipairs(shown(P, pool)) do t[#t + 1] = w; w.pool_ = pool end end
	sorted(t)
	local out = {}
	for _, w in ipairs(t) do out[#out + 1] = w.pool_ .. ":" .. tostring(w.key or w.label or (w.text and w.text.text)) end
	return table.concat(out, " > "), t
end
local function rowOf(P, key) local _, t = rows(P); for _, w in ipairs(t) do if w.key == key then return w end end end
-- everything a row says, as one string: its kind, name, choices (the one in use starred, a greyed one in brackets),
-- help and the small button beside its help
local function says(w)
	if not w then return "(no row)" end
	local parts = { w.pool_ or "?", tostring(w.text and w.text.text) }
	local opts = {}
	for _, c in ipairs(w.cards or w.btns or {}) do
		if c:IsShown() then
			local label = (c.label and c.label.text) or (c.text and c.text.text) or "?"
			opts[#opts + 1] = (c.off and ("[" .. label .. "]") or label) .. (c.active and "*" or "")
		end
	end
	for _, c in ipairs(w.pills or {}) do if c:IsShown() then opts[#opts + 1] = tostring(c.label and c.label.text or "?") .. ((c.checked or c.on) and "*" or "") .. (c.disabled and "!" or "") end end
	parts[#parts + 1] = table.concat(opts, "/")
	parts[#parts + 1] = tostring(w.help and w.help:IsShown() and w.help.text or (w.info and w.info:IsShown() and w.info.lines and w.info.lines[1]) or "")
	parts[#parts + 1] = tostring(w.extraBtn and w.extraBtn:IsShown() and w.extraBtn.label.text or "")
	if w.box and w.box.GetChecked then parts[#parts + 1] = tostring(w.box:GetChecked()) end
	return table.concat(parts, " | ")
end
local function buttons(QS)
	local t = {}
	for _, k in ipairs({ "exit", "import", "reset", "back", "skip", "settings", "next" }) do local b = QS.buttons[k]; if b:IsShown() then t[#t + 1] = b.label.text end end
	return table.concat(t, " | ")
end
local function column(QS)
	local t = {}
	for _, b in ipairs(QS.col.rows) do t[#t + 1] = (b.here and ">" or (b.picked and "*" or "")) .. b.name.text .. "=" .. tostring(b.value.text) end
	return table.concat(t, "; ")
end
local function same(c, r, g, b, a) return c and math.abs(c[1] - r) < 1e-9 and math.abs(c[2] - g) < 1e-9 and math.abs(c[3] - b) < 1e-9 and (a == nil or math.abs((c[4] or 1) - a) < 1e-9) end
local function open(n, M, P)
	P:Show(); M.runTimers()
	click(M, P.frame.quick)
	return n.QuickSetup
end

local STEPS = {
	{ name = "Skin", ask = "Pick a look", line = "Modern is flat and quiet. Classic matches the game's own windows.",
		rows = "pick:skin", where = "You can change this any time in Settings, under Style." },
	{ name = "View", ask = "How should your bags open?", line = "A list with details beside each item, or a grid of icons. This is only where they start: the view button at the top of your bags switches any time.",
		rows = "pick:view > pick:iconLayout", where = "You can change these any time in Settings, under Windows and Style." },
	{ name = "Windows", ask = "How big should the window be?", line = "It can hug your items, or stay the size you drag it to.",
		rows = "pick:sizeMode > pick:side", where = "You can change these any time in Settings, under Windows." },
	{ name = "Sections", ask = "How should your items be grouped?", line = "All together, in sections like Gear and Consumables, or by the bag they are in.",
		rows = "pick:grp > pick:reagent > pick:pinnedHighlight", where = "You can change these any time in Settings, under Sections." },
	{ name = "Item Icons", ask = "What should item icons show?", line = "A frame in the color of an item's rarity, and a gold one on quest items.",
		rows = "pick:border > pick:questFrame > pick:borderWeight", where = "You can change these any time in Settings, under Item Icons." },
	{ name = "Sheet Tabs", ask = "Where should your tabs go?", line = "Tabs switch between your sheets, like All, Gear and Consumables.",
		rows = "pick:tabStyle > pick:tabPosition > pick:tabBottom", where = "You can change these any time in Settings, under Style." },
	{ name = "A Few More", ask = "A few more questions", line = "These are about what BagSmith does for you. Each one stays as it is until you change it.",
		rows = "seg:sort > check:autoSellJunk > toggles:Open My Bags At > check:minimap", where = "You can change these any time in Settings, under Sorting & Filters, Automations and General." },
}
local WELCOME1 = "A few quick picks and your bags are set up the way you like. Each one shows you what it looks like, and your bags are open next to this window so you can watch them change."
local WELCOME2 = "Stop whenever you like. What you picked is kept, and everything here is in Settings too."
local AGAIN = "You've used BagSmith before, so each step starts on what you have now. Change what you like and skip the rest."
local DONE = "Run Quick Setup again any time from the top of Settings. Everything else is in Settings when you want it."
local FRESH_COLUMN = "Skin=Modern; View=List; Windows=Scalable; Sections=By Section; Item Icons=All; Sheet Tabs=Names, Bottom; A Few More="

------------------------------------------------------------------------
-- 1. The shared rows: written once, the same in Settings and in Quick Setup
------------------------------------------------------------------------
local ROW_IDS = { "skin", "view", "iconLayout", "sizeMode", "side", "grp", "reagent", "pinnedHighlight", "border", "questFrame", "borderWeight", "tabStyle", "tabPosition", "tabBottom", "sort", "autoSellJunk", "openAt", "minimap" }
local ROW_PAGE = { skin = "look", iconLayout = "look", tabStyle = "look", tabPosition = "look", tabBottom = "look", view = "window", sizeMode = "window", side = "window",
	grp = "sections", reagent = "sections", pinnedHighlight = "sections", border = "icons", questFrame = "icons", borderWeight = "icons", sort = "sorting",
	autoSellJunk = "automation", openAt = "automation", minimap = "general" }
for _, skin in ipairs({ "modern", "classic" }) do
	-- two profiles: BagSmith as it comes, and one where the rows that depend on other settings have something to say
	for _, prof in ipairs({ { tag = "as it comes", p = nil }, { tag = "icons on tabs at the left, fit to items", p = { tabStyle = "icons", tabPosition = "left", sizeMode = "auto", splitView = true, autoSellJunk = true, replaceBlizzardBags = false } } }) do
		local n, M, P = boot(skin, prof.p)
		local S = skin .. ", " .. prof.tag .. ": "
		local ids, pages = {}, {}
		for id, r in pairs(P.ROWS) do ids[#ids + 1] = id; if r.page ~= ROW_PAGE[id] then pages[#pages + 1] = id end end
		table.sort(ids)
		local want = {}
		for _, id in ipairs(ROW_IDS) do want[#want + 1] = id end
		table.sort(want)
		check(table.concat(ids, ",") == table.concat(want, ",") and #pages == 0, S .. "eighteen rows are written once, each naming the page it lives on (" .. table.concat(ids, ",") .. ")")
		-- as Settings draws them, every folded card open
		P:Show(); M.runTimers()
		P.moreOpen = setmetatable({}, { __index = function() return true end })
		local inSettings = {}
		for _, id in ipairs(ROW_IDS) do
			P:ShowPage(P.ROWS[id].page); M.runTimers()
			local r = P.ROWS[id]
			local w
			local _, t = rows(P)
			for _, x in ipairs(t) do if (r.key and x.key == r.key) or (not r.key and x.text and x.text.text == r.label) then w = x end end
			inSettings[id] = says(w)
		end
		P.moreOpen = {}
		-- as Quick Setup draws them
		local QS = open(n, M, P)
		local differ, blank = {}, {}
		for i, step in ipairs(QS.STEPS) do
			QS:Go(i); M.runTimers()
			local _, t = rows(P)
			for j, id in ipairs(step.rows) do
				local got = says(t[j])
				if got ~= inSettings[id] then differ[#differ + 1] = id .. ": " .. got .. " ~= " .. tostring(inSettings[id]) end
				if not inSettings[id] or inSettings[id]:find("(no row)", 1, true) or inSettings[id]:find("nil", 1, true) then blank[#blank + 1] = id end
			end
		end
		check(#differ == 0 and #blank == 0, S .. "every row reads the same in Quick Setup as in Settings: name, choices, the one in use, help, the small button (" .. table.concat(differ, " ;; ") .. table.concat(blank, ",") .. ")")
		check((n.errors or 0) == 0, S .. "no errors")
	end
end
do
	local n, M, P = boot("modern", { tabStyle = "icons", tabPosition = "left" })
	-- the words are not blanks: a few read out in full
	P:Show(); M.runTimers()
	P:ShowPage("look"); M.runTimers()
	local _, t = rows(P)
	local skinRow; for _, w in ipairs(t) do if w.key == "skin" then skinRow = w end end
	check(says(skinRow) == "pick | Skin | Modern*/Classic | If anything looks off after switching skins, reload the interface. | Reload Interface", "Skin, in full: " .. says(skinRow))
	local QS = open(n, M, P)
	QS:Go(6); M.runTimers()
	_, t = rows(P)
	check(says(t[2]) == "pick | Tab Position | Bottom/Left*/Right |  | " and says(t[3]) == "pick | Along the Bottom | [Below the Window]/[Inside the Window] | This applies when your tabs are along the bottom. | ",
		"a row that depends on other settings says the same here: Tab Position with icons on, Along the Bottom greyed with its line (" .. says(t[2]) .. " ;; " .. says(t[3]) .. ")")
	QS:Go(7); M.runTimers()
	_, t = rows(P)
	check(says(t[1]):find("^seg | Open Sorted By | Rarity%*/A%-Z/iLvl/New/Old/Off | Off keeps items in bag order, where they sit in your bags%.") ~= nil, "Open Sorted By, in full: " .. says(t[1]))
	check(says(t[3]):find("^toggles | Open My Bags At | Vendors") ~= nil and says(t[3]):find("BagSmith opens your bags when you visit these, and closes them when you leave.", 1, true) ~= nil, "Open My Bags At, with its six places and its help: " .. says(t[3]))
	-- written once: a name changed in the one place changes in both
	local was = P.ROWS.skin.label
	P.ROWS.skin.label = "Look and Feel"
	QS:Go(1); M.runTimers()
	local inQuick = rowOf(P, "skin").text.text
	P:ShowPage("look"); M.runTimers()
	check(inQuick == "Look and Feel" and rowOf(P, "skin").text.text == "Look and Feel", "a row renamed where it is written reads so in Quick Setup and in Settings alike")
	P.ROWS.skin.label = was
	-- what a row is set to, in its own choices' words; and where it lives, by the page's own name
	check(P.RowValue("skin") == "Modern" and P.RowValue("tabPosition") == "Left" and P.RowValue("grp") == "By Section" and P.RowValue("sort") == "Rarity" and P.RowValue("questFrame") == "Gold Frame",
		"a row's choice in its own words: " .. tostring(P.RowValue("skin")) .. ", " .. tostring(P.RowValue("tabPosition")) .. ", " .. tostring(P.RowValue("grp")) .. ", " .. tostring(P.RowValue("sort")) .. ", " .. tostring(P.RowValue("questFrame")))
	n:Set("skin", "classic"); M.runTimers()
	check(P.RowValue("skin") == "Classic" and P.RowValue("autoSellJunk") == nil and P.RowValue("openAt") == nil and P.RowValue("nothing") == nil, "it follows the setting; a switch or a row of toggles has no such word")
	check(P.RowPage("skin") == "Style" and P.RowPage("view") == "Windows" and P.RowPage("grp") == "Sections" and P.RowPage("border") == "Item Icons" and P.RowPage("sort") == "Sorting & Filters"
		and P.RowPage("autoSellJunk") == "Automations" and P.RowPage("minimap") == "General" and P.RowPage("nothing") == nil, "a row's page by its name in Settings' list")
	check((n.errors or 0) == 0, "no errors")
end

do
	-- Each row in full, word for word: its kind, name, choices (the one in use starred, a greyed one in brackets, a
	-- greyed toggle with a !), help, the small button beside its help, and a switch's state. First as BagSmith comes,
	-- then for a profile where the rows that depend on other settings have something else to say.
	local FULL = {
		skin = "pick | Skin | Modern*/Classic | If anything looks off after switching skins, reload the interface. | Reload Interface",
		view = "pick | Start In | List*/Icons |  | ",
		iconLayout = "pick | Icons View Layout | Full Width*/Split View/Compact View | Each section spans the full width of the window. | ",
		sizeMode = "pick | Window Size | Fit to Items/Scalable* | Stays the size you set. Drag the corner to resize it. | ",
		side = "pick | Opens to the | Left*/Right | Switches sides when there isn't room. | ",
		grp = "pick | Open with Sections | None/By Section*/By Bag |  | ",
		reagent = "pick | Reagent Bag (Sections: All) | Mixed In/Own Section* | By Section sorts reagent-bag items by type; By Bag shows each bag as a section. | ",
		pinnedHighlight = "pick | Highlight Pinned Sections | Highlighted/Off* | A light background in your accent color behind each pinned section. | ",
		border = "pick | Rarity Frames | All*/Green and Up/Off |  | ",
		questFrame = "pick | Gold Frame for Quest Items | Gold Frame*/Off | Shows a gold frame on quest items. | ",
		borderWeight = "pick | Icon Frame Weight | Normal*/Bold | Bold makes frames brighter in the Classic skin and thicker in the Modern skin. | ",
		tabStyle = "pick | Tab Type | Names*/Icons | With icons, a tab's name shows when you point at it. Right-click any tab to choose its icon. | ",
		tabPosition = "pick | Tab Position | Bottom*/[Left]/[Right] | To put your tabs on the left or right, set Tab Type to Icons. | ",
		tabBottom = "pick | Along the Bottom | Below the Window/Inside the Window* |  | ",
		sort = "seg | Open Sorted By | Rarity*/A-Z/iLvl/New/Old/Off | Off keeps items in bag order, where they sit in your bags. | ",
		autoSellJunk = "check | Sell Junk Automatically at Vendors |  | Sells your grey and junk-marked items whenever you visit a vendor, grey favorites included. You can buy back the last 12. |  | false",
		openAt = "toggles | Open My Bags At | Vendors*/Mailbox*/Trading*/Auction House*/Bank*/Guild Bank* | BagSmith opens your bags when you visit these, and closes them when you leave. | ",
		minimap = "check | Show Minimap Button |  | With it off, you can still open BagSmith with /bs or from the game's addon list. |  | true",
	}
	local VARIED = {
		iconLayout = "pick | Icons View Layout | Full Width/Split View*/Compact View | Sections side by side in two columns. Works with By Section or By Bag when the window is wide enough. | ",
		sizeMode = "pick | Window Size | Fit to Items*/Scalable | Shrinks to fit your items, up to the max size under Size Limits. Dragging the corner sets the max size. | ",
		questFrame = "pick | Gold Frame for Quest Items | Gold Frame/Off* | Shows a gold frame on quest items. | ",
		tabStyle = "pick | Tab Type | Names/Icons* | With icons, a tab's name shows when you point at it. Right-click any tab to choose its icon. | ",
		tabPosition = "pick | Tab Position | Bottom/Left*/Right |  | ",
		tabBottom = "pick | Along the Bottom | [Below the Window]/[Inside the Window] | This applies when your tabs are along the bottom. | ",
		sort = "seg | Open Sorted By | Rarity/A-Z*/iLvl/New/Old/Off | Off keeps items in bag order, where they sit in your bags. | ",
		autoSellJunk = "check | Sell Junk Automatically at Vendors |  | Sells your grey and junk-marked items whenever you visit a vendor, grey favorites included. You can buy back the last 12. |  | true",
		-- with the bag key left to the game, only the Bank can open the bags: the others are greyed, showing what is saved
		openAt = "toggles | Open My Bags At | Vendors*!/Mailbox!/Trading*!/Auction House*!/Bank*/Guild Bank*! | BagSmith opens your bags when you visit these, and closes them when you leave. | ",
		minimap = "check | Show Minimap Button |  | With it off, you can still open BagSmith with /bs or from the game's addon list. |  | false",
	}
	for _, prof in ipairs({ { tag = "as BagSmith comes", p = nil, want = FULL },
		{ tag = "a varied profile", p = { tabStyle = "icons", tabPosition = "left", sizeMode = "auto", splitView = true, autoSellJunk = true, replaceBlizzardBags = false, autoOpenMail = false, minimap = false, sort = "name", questFrame = false },
			want = setmetatable(VARIED, { __index = FULL }) } }) do
		local n, M, P = boot("modern", prof.p)
		local QS = open(n, M, P)
		local wrong, count = {}, 0
		for i, step in ipairs(QS.STEPS) do
			QS:Go(i); M.runTimers()
			local _, t = rows(P)
			for j, id in ipairs(step.rows) do
				count = count + 1
				if says(t[j]) ~= prof.want[id] then wrong[#wrong + 1] = id .. ": " .. says(t[j]) end
			end
		end
		check(count == 18 and #wrong == 0, prof.tag .. ": all eighteen rows say exactly what they should (" .. table.concat(wrong, " ;; ") .. ")")
		-- a help line that sits behind an (i) in Settings sits behind it here; one that is written out is written out
		QS:Go(7); M.runTimers()
		local mini, sell = rowOf(P, "minimap"), rowOf(P, "autoSellJunk")
		check(mini.info and mini.info:IsShown() and not (mini.help and mini.help:IsShown()) and sell.help and sell.help:IsShown() and not (sell.info and sell.info:IsShown()),
			prof.tag .. ": Show Minimap Button keeps its help behind an (i); Sell Junk's is written under it")
		check((n.errors or 0) == 0, prof.tag .. ": no errors")
	end
end

------------------------------------------------------------------------
-- 2. Opening it from the top of Settings
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:Show(); M.runTimers()
	local f = P.frame
	local q = f.quick
	check(q and q:IsShown() and q.label.text == "Quick Setup" and q.ready == true and q:GetAlpha() == 1 and q.tip == "Set up the basics in a few quick picks" and type(P.QuickSetup) == "function",
		skin .. ": the Quick Setup button at the top of Settings is alive: " .. tostring(q.tip))
	check(P.wizard == nil and P.nav:IsShown() and f.search:IsShown() and f.about:IsShown() and f.whatsNew:IsShown() and f.version:IsShown() and f.title.text == "BagSmith Settings", skin .. ": (setup) Settings as it is")
	local main = n.Window.main
	main:Hide(); M.runTimers()
	click(M, q)
	local QS = n.QuickSetup
	check(P.wizard == QS and f:IsShown() and QS.step == 0, skin .. ": a click opens Quick Setup, in the Settings window, on its first page")
	check(f.title.text == "BagSmith Quick Setup" and QS.TITLE == "BagSmith Quick Setup" and P.classicSpec.title() == "BagSmith Quick Setup", skin .. ": the window says BagSmith Quick Setup (the Classic skin's title strip too)")
	if skin == "classic" then check(f.classicState and f.classicState.title and f.classicState.title.text == "BagSmith Quick Setup", "classic: the title strip reads so: " .. tostring(f.classicState and f.classicState.title and f.classicState.title.text)) end
	check(not P.nav:IsShown() and not f.search:IsShown() and not f.about:IsShown() and not f.whatsNew:IsShown() and not f.version:IsShown(), skin .. ": the page list, the search and the footer's version, What's New and About step aside")
	check(main:IsShown(), skin .. ": the bags open beside it")
	-- Layout A: the page on the left, Your Setup on the right
	local sc = P.scroll
	check(sc.points[1][1] == "TOPLEFT" and sc.points[1][2] == P.nav and sc.points[1][3] == "TOPLEFT" and sc.points[1][4] == 0 and sc.points[2][1] == "BOTTOMRIGHT" and sc.points[2][2] == f and sc.points[2][4] == -(34 + 172 + 14) and sc.points[2][5] == 34 + 12,
		skin .. ": the page starts where the list did and stops short of the column")
	local col = QS.col
	check(col:IsShown() and QS.SETUP_W == 172 and col.points[1][1] == "TOPLEFT" and col.points[1][2] == sc and col.points[1][3] == "TOPRIGHT" and col.points[1][4] == 36 and col.points[2][1] == "BOTTOMRIGHT" and col.points[2][2] == f and col.points[2][4] == -12,
		skin .. ": Your Setup down the right, 172 wide: the page keeps Settings' width, about 70 to 30")
	check(P.WIN_W - 12 - (34 + 172 + 14) == 525 and P.WIN_W == 757, skin .. ": (the page is 525 of the window's 757, as a page of Settings is)")
	check(col.head.text == "Your Setup" and #col.rows == 7 and column(QS) == (skin == "classic" and FRESH_COLUMN:gsub("Skin=Modern", "Skin=Classic") or FRESH_COLUMN), skin .. ": it lists the seven steps with what each is set to now: " .. column(QS))
	local mr, mg, mb = n.Skins:Color("muted")
	check(same(col.head.textColor, mr, mg, mb) and same(col.rows[1].value.textColor, mr, mg, mb), skin .. ": its heading and the choices are quiet")
	-- the progress bar
	local bar = QS.bar
	check(bar:IsShown() and bar.done == 0 and bar.of == 7 and not bar.fill:IsShown() and bar:GetHeight() == 3 and bar.points[1][2] == P.nav and bar:GetWidth() == 757 - 24, skin .. ": a progress bar across the window under the header, empty on the first page")
	check(f.sub.text == "7 quick steps", skin .. ": the line beside the title says how many steps: " .. tostring(f.sub.text))
	-- the first page
	local t = texts(P)
	check(title(P) == "Welcome to BagSmith" and #t == 3 and t[1].text.text == WELCOME1 and t[2].text.text == WELCOME2 and t[3].text.text == AGAIN, skin .. ": the welcome, its two lines, and a third for someone who has used BagSmith before")
	check(t[3].emphasis == "text" and t[1].emphasis == nil, skin .. ": that third line in the text color")
	check(rows(P) == "" and #shown(P, "card") == 0, skin .. ": no settings on the first page")
	check(buttons(QS) == "Exit Quick Setup | Have a profile code? Import it | Reset to Defaults | Start", skin .. ": its buttons: " .. buttons(QS))
	local B = QS.buttons
	check(B.exit.points[1][1] == "LEFT" and B.exit.points[1][2] == f.foot and B.import.points[1][2] == B.exit and B.reset.points[1][2] == B.import and B.next.points[1][1] == "RIGHT" and B.next.points[1][2] == f.foot,
		skin .. ": leaving, the profile code and the reset at the left of the footer; Start at the right")
	check(B.exit.tip == "Closes Quick Setup. What you picked so far is kept." and B.import.tip == "Paste a profile code someone gave you, and use that profile instead of setting up here.", skin .. ": what Exit and the profile code do, when pointed at")
	check((n.errors or 0) == 0, skin .. ": no errors")
	-- with the bags already open, they are left open
	click(M, B.exit)
	check(main:IsShown(), skin .. ": (the bags stay open when it closes)")
	P:Show(); M.runTimers(); click(M, P.frame.quick)
	check(main:IsShown() and P.wizard == QS and QS.step == 0, skin .. ": opened again with the bags open: they stay open, and it starts at the first page")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. The seven steps
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	local QS = open(n, M, P)
	local f = P.frame
	check(#QS.STEPS == 7, skin .. ": seven steps")
	click(M, QS.buttons.next)
	for i, want in ipairs(STEPS) do
		local S = skin .. ", step " .. i .. ": "
		check(QS.step == i and f.sub.text == ("Step %d of 7"):format(i), S .. "the line beside the title says so: " .. tostring(f.sub.text))
		local t = texts(P)
		check(title(P) == want.ask and t[1].text.text == want.line, S .. "its question and its line: " .. title(P))
		check(rows(P) == want.rows, S .. "its rows, in this order: " .. rows(P))
		check(t[#t].text.text == want.where and #t == 2, S .. "and where to find them later, by the pages' own names: " .. t[#t].text.text)
		check(QS.STEPS[i].name == want.name and QS.col.rows[i].name.text == want.name and QS.col.rows[i].here == true and QS.col.rows[i].bar:IsShown(), S .. "it is the one marked in the column: " .. want.name)
		-- the rows sit on one card, between the line and the where-line
		local cards = shown(P, "card")
		local _, rw = rows(P)
		local inside = #cards == 1
		for _, w in ipairs(rw) do if not (inside and top(w) >= top(cards[1]) and top(w) + w:GetHeight() <= top(cards[1]) + cards[1]:GetHeight() + 1 and w.points[1][4] == 10) then inside = false end end
		check(inside and top(cards[1]) > top(t[1]) and top(t[#t]) >= top(cards[1]) + cards[1]:GetHeight(), S .. "its rows on one card, under the line and above the where-line")
		check(#shown(P, "head") == 0 and #shown(P, "more") == 0 and #shown(P, "pagetitle") == 0 and #shown(P, "caption") == 0, S .. "no heading, no folded card, no page title of Settings")
		-- nothing scrolls: the tallest room the page has is the Classic skin's, 544
		check(f.child:GetHeight() <= 656 - 66 - 46, S .. "the step fits the window without scrolling (" .. f.child:GetHeight() .. ")")
		check(QS.bar.done == i and QS.bar.fill:IsShown() and math.abs(QS.bar.fill.w - (757 - 24) * i / 7) < 1e-6, S .. "the bar is " .. i .. " sevenths full")
		check(buttons(QS) == "Exit Quick Setup | Back | Skip Step | Next", S .. "its buttons: " .. buttons(QS))
		local B = QS.buttons
		check(B.next.points[1][1] == "RIGHT" and B.next.points[1][2] == f.foot and B.skip.points[1][2] == B.next and B.back.points[1][2] == B.skip and B.exit.points[1][1] == "LEFT" and B.exit.points[1][2] == f.foot,
			S .. "Exit at the left; Back, Skip Step and Next at the right, Next last")
		click(M, QS.buttons.next)
	end
	check(QS.step == 8 and (n.errors or 0) == 0, skin .. ": after the seventh, the last page; no errors")
	-- every picture card of these steps has its drawing
	QS:Go(1); M.runTimers()
	local cards = 0
	for i = 1, 6 do
		QS:Go(i); M.runTimers()
		for _, w in ipairs(shown(P, "pick")) do for _, c in ipairs(w.cards) do if c:IsShown() then cards = cards + 1 end end end
	end
	check(cards == 32, skin .. ": the first six steps show 32 picture cards, fourteen kinds: the skeletons (" .. cards .. ")")
	local kinds = {}
	for i = 1, 6 do for _, id in ipairs(QS.STEPS[i].rows) do kinds[#kinds + 1] = id end end
	local have = 0
	for _, id in ipairs(kinds) do if P.PICTURES[P.ROWS[id].key] then have = have + 1 end end
	check(#kinds == 14 and have == 14, skin .. ": each of those fourteen rows has drawings of its own")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. A pick is saved at once, and leaving keeps it
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	local QS = open(n, M, P)
	local f = P.frame
	local other = skin == "modern" and "classic" or "modern"
	click(M, QS.buttons.next)
	local r = rowOf(P, "skin")
	click(M, r.cards[skin == "modern" and 2 or 1])
	check(n.db.skin == other and BagSmithDB.profiles.Default.skin == other, skin .. ": a card clicked on step 1 is the setting at once: " .. tostring(n.db.skin))
	check(P.wizard == QS and QS.step == 1 and f:IsShown() and not P.nav:IsShown() and not f.search:IsShown() and QS.col:IsShown() and f.title.text == "BagSmith Quick Setup" and P.classicSpec.title() == "BagSmith Quick Setup",
		skin .. ": the skin changed under it and Quick Setup is still Quick Setup, on the same step")
	check(QS.col.rows[1].value.text == (other == "classic" and "Classic" or "Modern") and rowOf(P, "skin").cards[skin == "modern" and 2 or 1].active == true, skin .. ": the column and the card say the new choice")
	click(M, QS.buttons.next)
	click(M, rowOf(P, "view").cards[2])
	check(n.db.view == "icons" and QS.col.rows[2].value.text == "Icons", skin .. ": step 2: Icons picked, saved, and said in the column")
	QS:Go(7); M.runTimers()
	local sell = rowOf(P, "autoSellJunk")
	sell.box:SetChecked(true); click(M, sell.box)
	check(n.db.autoSellJunk == true, skin .. ": step 7: a switch turned on is saved at once")
	local _, t = rows(P)
	local pills = t[3].pills
	local vendors; for _, p in ipairs(pills) do if p:IsShown() and p.label and p.label.text == "Vendors" then vendors = p end end
	local before = n.db.autoOpenVendor
	click(M, vendors)
	check(vendors ~= nil and n.db.autoOpenVendor == (not before), skin .. ": and a round toggle too")
	-- leaving now keeps all of it
	click(M, QS.buttons.exit)
	check(not f:IsShown() and P.wizard == nil and n.db.skin == other and n.db.view == "icons" and n.db.autoSellJunk == true and n.db.autoOpenVendor == (not before), skin .. ": Exit Quick Setup closes it, and everything picked is kept")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. The two kinds of skip, Back, the column's jumps, the last page
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	local QS = open(n, M, P)
	local f = P.frame
	local B = QS.buttons
	check(B.skip.label.text == "Skip Step" and B.exit.label.text == "Exit Quick Setup" and B.skip.tip == "Leaves this step as it is and goes to the next.", skin .. ": two different things to press, saying what each does")
	click(M, B.next)   -- Start
	check(QS.step == 1 and not QS.col.rows[1].picked, skin .. ": Start goes to step 1")
	click(M, B.next)
	check(QS.step == 2 and QS.col.rows[1].picked == true and QS.col.rows[1].mark:IsShown() and not QS.col.rows[1].bar:IsShown(), skin .. ": Next: step 1 is marked as gone through, and step 2 is in hand")
	click(M, B.skip)
	check(QS.step == 3 and QS.col.rows[2].picked == false and not QS.col.rows[2].mark:IsShown() and f:IsShown() and P.wizard == QS, skin .. ": Skip Step: on to step 3, step 2 not marked, Quick Setup still open")
	-- a pick made before skipping is kept all the same
	click(M, rowOf(P, "sizeMode").cards[1])
	click(M, B.skip)
	check(n.db.sizeMode == "auto" and QS.step == 4 and QS.col.rows[3].picked == false, skin .. ": a card clicked and then Skip Step: the pick is kept")
	-- Back, and a step gone through again with Skip loses its mark
	click(M, B.back)
	check(QS.step == 3, skin .. ": Back goes one step back")
	-- the step in hand wears the bar, not the mark, even one gone through before
	QS:Go(1); M.runTimers()
	check(QS.picked[1] == true and QS.col.rows[1].here and QS.col.rows[1].bar:IsShown() and QS.col.rows[1].picked == false and not QS.col.rows[1].mark:IsShown(), skin .. ": back on a step gone through before: it is the one in hand, without the mark")
	QS:Go(3); M.runTimers()
	check(QS.col.rows[1].picked == true and QS.col.rows[1].mark:IsShown(), skin .. ": (and wears its mark again once left)")
	QS:Go(1); M.runTimers()
	click(M, B.skip)
	check(QS.col.rows[1].picked == false, skin .. ": a step skipped the second time through is no longer marked")
	QS:Go(1); M.runTimers()
	click(M, B.back)
	check(QS.step == 0 and title(P) == "Welcome to BagSmith" and buttons(QS):find("Start", 1, true) ~= nil, skin .. ": Back from step 1 is the first page")
	click(M, B.back)
	check(QS.step == 0, skin .. ": (and no further)")
	-- the column jumps
	click(M, QS.col.rows[5])
	check(QS.step == 5 and title(P) == "What should item icons show?" and QS.col.rows[5].here, skin .. ": a click on a step in the column goes there")
	QS:Go(99); M.runTimers()
	check(QS.step == 8, skin .. ": (a step past the end is the last page)")
	-- the last page
	local t = texts(P)
	check(title(P) == "You're all set" and #t == 1 and t[1].text.text == DONE and rows(P) == "", skin .. ": the last page: " .. title(P))
	check(buttons(QS) == "Exit Quick Setup | Back | Open Settings | Done" and B.next.points[1][2] == f.foot and B.settings.points[1][2] == B.next and B.back.points[1][2] == B.settings, skin .. ": its buttons: " .. buttons(QS))
	check(QS.bar.done == 7 and math.abs(QS.bar.fill.w - (757 - 24)) < 1e-6 and f.sub.text == "", skin .. ": the bar is full")
	local noneHere = true
	for _, b in ipairs(QS.col.rows) do if b.here then noneHere = false end end
	check(noneHere, skin .. ": no step is in hand")
	click(M, B.back)
	check(QS.step == 7, skin .. ": Back from the last page is step 7")
	click(M, B.next); click(M, B.next)
	check(not f:IsShown() and P.wizard == nil, skin .. ": Done closes it")
	-- opened again, it starts clean: the first page, and no step marked from the last time
	P:Show(); M.runTimers(); click(M, f.quick)
	local marks = 0
	for _, b in ipairs(QS.col.rows) do if b.picked or b.mark:IsShown() or b.here then marks = marks + 1 end end
	check(QS.step == 0 and marks == 0 and next(QS.picked) == nil, skin .. ": opened again it starts over: no step marked from the last time")
	click(M, B.exit)
	-- Open Settings
	P:Show(); M.runTimers(); click(M, f.quick); QS:Go(8); M.runTimers()
	click(M, B.settings)
	check(f:IsShown() and P.wizard == nil and P.nav:IsShown() and f.title.text == "BagSmith Settings" and f.sub.text == "Profile: Default" and #shown(P, "pagetitle") == 1, skin .. ": Open Settings: the same window is Settings again")
	-- Esc, and the window's X
	click(M, f.quick); click(M, B.next)
	f:Hide(); M.runTimers()
	check(P.wizard == nil and not f:IsShown(), skin .. ": Esc closes it (the window hidden directly): Quick Setup has ended")
	P:Show(); M.runTimers()
	check(P.wizard == nil and P.nav:IsShown() and f.search:IsShown() and f.about:IsShown() and not QS.col:IsShown() and not QS.bar:IsShown() and not B.exit:IsShown() and f.title.text == "BagSmith Settings", skin .. ": opened next, the window is Settings")
	click(M, f.quick)
	P:Hide(); M.runTimers()
	check(P.wizard == nil and not f:IsShown(), skin .. ": the X closes it the same way")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. A profile code in place of setting up
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, { view = "icons" })
	local code = n.Share:Export("Default")
	check(type(code) == "string" and #code > 20, skin .. ": (setup) a code of this profile")
	local QS = open(n, M, P)
	local f = P.frame
	n:Set("view", "list"); M.runTimers()   -- what the code will bring back
	click(M, QS.buttons.import)
	local share = n.Popups.share
	check(share and share:IsShown() and share.title.text == "Import Profile" and type(n.ShareWindowImported) == "function" and P.wizard == QS, skin .. ": the link opens the import box Settings has, with Quick Setup still open")
	share.edit:SetText(code); share.name:SetText("From A Friend")
	local said = #M.log
	click(M, share.ok)
	check(BagSmithDB.profiles["From A Friend"] ~= nil and n.profileName == "From A Friend" and n.db.view == "icons", skin .. ": the code imported is the profile in use: " .. tostring(n.profileName))
	local line = tostring(M.log[#M.log])
	check(#M.log == said + 1 and line:find("Imported the profile \"From A Friend\" and switched to it.", 1, true) ~= nil, skin .. ": and chat says so: " .. line)
	local t = texts(P)
	check(P.wizard == QS and QS.step == 8 and title(P) == "You're all set" and #t == 2 and t[1].text.text == "Your imported profile, From A Friend, is in use." and t[1].emphasis == "text" and t[2].text.text == DONE,
		skin .. ": Quick Setup ends on its last page, naming the profile")
	check(n.ShareWindowImported == nil and not share:IsShown(), skin .. ": (asked for once: the hand-over is gone)")
	click(M, QS.buttons.next)
	-- from Settings the import is as it was: a profile made, not switched to
	P:Show(); M.runTimers()
	n.ShareWindow("import")
	share.edit:SetText(code); share.name:SetText("Another")
	said = #M.log
	click(M, share.ok)
	check(BagSmithDB.profiles.Another ~= nil and n.profileName == "From A Friend" and tostring(M.log[#M.log]):find("Imported the profile \"Another\". Assign it in Settings > Profile to use it.", 1, true) ~= nil and #M.log == said + 1,
		skin .. ": from Settings an import makes the profile and says where to assign it, as before")
	-- the hand-over does not outlive Quick Setup, nor a box opened again from elsewhere
	click(M, f.quick); click(M, QS.buttons.import)
	check(type(n.ShareWindowImported) == "function", skin .. ": (setup) the box opened from Quick Setup again")
	click(M, QS.buttons.exit)
	check(n.ShareWindowImported == nil, skin .. ": Quick Setup closed with the box open: an import made now is an ordinary one")
	share.edit:SetText(code); share.name:SetText("Third")
	click(M, share.ok)
	check(BagSmithDB.profiles.Third ~= nil and n.profileName == "From A Friend", skin .. ": (it makes the profile and switches to nothing)")
	P:Show(); M.runTimers(); click(M, f.quick); click(M, QS.buttons.import)
	n.ShareWindow("import")
	check(n.ShareWindowImported == nil, skin .. ": the box opened again from elsewhere starts afresh")
	-- a bad code changes nothing
	click(M, QS.buttons.import)
	share.edit:SetText("not a code"); share.name:SetText("Bad")
	click(M, share.ok)
	check(BagSmithDB.profiles.Bad == nil and n.profileName == "From A Friend" and P.wizard == QS and QS.step == 0 and type(n.ShareWindowImported) == "function", skin .. ": a code that is not one changes nothing, and the box waits")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 7. Reset to Defaults on the first page
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, { view = "icons", grp = "bag", border = "off" })
	local QS = open(n, M, P)
	check(QS.col.rows[2].value.text == "Icons" and QS.col.rows[4].value.text == "By Bag" and QS.col.rows[5].value.text == "Off", skin .. ": (setup) someone with settings of their own sees them in the column: " .. column(QS))
	click(M, QS.buttons.reset)
	local confirm = n.Popups.confirm
	check(confirm and confirm:IsShown() and confirm.text.text == "Reset the \"Default\" profile to defaults?\nThis cannot be undone.", skin .. ": Reset to Defaults asks first, with its warning: " .. tostring(confirm and confirm.text.text))
	check(n.db.view == "icons", skin .. ": nothing is reset until Yes")
	click(M, confirm.no)
	check(n.db.view == "icons" and n.db.grp == "bag" and P.wizard == QS, skin .. ": Cancel leaves everything")
	click(M, QS.buttons.reset)
	click(M, confirm.yes)
	check(n.db.view == "list" and n.db.grp == "type" and n.db.border == "all", skin .. ": Yes puts the profile back as BagSmith came")
	check(P.wizard == QS and QS.step == 0 and P.frame:IsShown() and QS.col.rows[2].value.text == "List" and QS.col.rows[4].value.text == "By Section" and QS.col.rows[5].value.text == "All", skin .. ": Quick Setup carries on, its column showing the defaults: " .. column(QS))
	-- Settings > Advanced asks in the same words
	P:Show(); M.runTimers()
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	P:ShowPage("advanced"); M.runTimers()
	local resetBtn
	for _, b in ipairs(shown(P, "btn")) do if b.label and b.label.text == "Reset to Defaults" then resetBtn = b end end
	click(M, resetBtn)
	check(resetBtn ~= nil and confirm:IsShown() and confirm.text.text == "Reset the \"Default\" profile to defaults?\nThis cannot be undone.", skin .. ": Settings > Advanced asks the same question in the same words")
	click(M, confirm.no)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 8. Who it opens for by itself: someone new, once
------------------------------------------------------------------------
do
	-- a first install: no saved data at all
	local n, M, P, QS = boot("modern", nil, "none")
	check(P.wizard == QS and P.frame and P.frame:IsShown() and QS.step == 0 and QS.opened == "auto", "a first install: Quick Setup opens by itself after login")
	check(BagSmithDB.quickOffered == true and QS.new == true, "and that is on record, so it does not open by itself again")
	local t = texts(P)
	check(title(P) == "Welcome to BagSmith" and #t == 2 and t[1].text.text == WELCOME1 and t[2].text.text == WELCOME2, "someone new is not told they have used BagSmith before")
	check(n.Window.main:IsShown(), "their bags open beside it")
	check(not (_G.BagSmithWhatsNew and _G.BagSmithWhatsNew:IsShown()), "(What's New does not open over it: a first install has seen nothing to compare)")
	check((n.errors or 0) == 0, "no errors")
	-- the next login, with what the first one saved
	local saved = {}
	for k, v in pairs(BagSmithDB) do saved[k] = v end
	package.loaded.mock = nil
	local M2 = require("mock")
	M2.greetNew = true
	_G.BagSmithDB = saved
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local n2 = M2.loadAddon("BagSmith")
	M2.fire("ADDON_LOADED", "BagSmith"); M2.fire("PLAYER_ENTERING_WORLD"); M2.runTimers(); M2.runTimers()
	local P2, QS2 = n2.SettingsPanel, n2.QuickSetup
	check(P2.wizard == nil and not (P2.frame and P2.frame:IsShown()) and BagSmithDB.quickOffered == true and QS2.new == false, "the next login: it does not open by itself")
	P2:Show(); M2.runTimers(); click(M2, P2.frame.quick)
	check(#texts(P2) == 3 and texts(P2)[3].text.text == AGAIN and QS2.opened == "hand", "opened by hand then, it knows they have used BagSmith before")
	check((n2.errors or 0) == 0, "no errors")
end
do
	-- someone updating: saved data from before Quick Setup existed
	local n, M, P, QS = boot("modern")
	check(P.wizard == nil and not (P.frame and P.frame:IsShown()) and BagSmithDB.quickOffered == true and QS.new == false, "someone updating is never interrupted: saved data without the mark counts as offered")
	check(not n.Window.main:IsShown(), "(and their bags are not opened for them)")
	-- a first install whose first session ended before it could open (the mark saved as false)
	n, M, P, QS = boot("modern", nil, { quickOffered = false })
	check(P.wizard == QS and BagSmithDB.quickOffered == true and QS.new == true, "a first install that never got to see it is offered it at the next login")
	-- anything else saved under the mark counts as offered
	n, M, P, QS = boot("modern", nil, { quickOffered = "no" })
	check(P.wizard == nil and BagSmithDB.quickOffered == true, "(a damaged mark counts as offered)")
	n, M, P, QS = boot("modern", nil, { quickOffered = true })
	check(P.wizard == nil and BagSmithDB.quickOffered == true, "(offered stays offered)")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- in combat at login: it waits for the fight to end, and stays unoffered until it has opened
	package.loaded.mock = nil
	local M = require("mock")
	M.greetNew = true
	_G.BagSmithDB, _G.BagSmithCharDB, _G.BagSmithWhatsNew = nil, { version = 1, firstSeen = {} }, nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith")
	M.combat = true
	M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P, QS = n.SettingsPanel, n.QuickSetup
	check(P.wizard == nil and BagSmithDB.quickOffered == false and QS.afterCombat == true, "a first login in combat: Quick Setup waits, and is not yet marked as offered")
	M.combat = false
	M.fire("PLAYER_REGEN_ENABLED"); M.runTimers()
	check(P.wizard == QS and P.frame:IsShown() and BagSmithDB.quickOffered == true and QS.afterCombat == nil, "it opens when the fight ends")
	click(M, QS.buttons.exit)
	M.fire("PLAYER_REGEN_ENABLED"); M.runTimers()
	M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	check(P.wizard == nil and not P.frame:IsShown(), "closed, it does not come back at the next fight's end or the next loading screen")
	check((n.errors or 0) == 0, "no errors")
end

do
	-- the mock's own default: its player has been asked already, so older scenarios that start with no saved data go on
	-- as they did (tests/mock.lua says why); Quick Setup stays unoffered in the saved data, and opens by hand
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithDB, _G.BagSmithCharDB, _G.BagSmithWhatsNew = nil, { version = 1, firstSeen = {} }, nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P, QS = n.SettingsPanel, n.QuickSetup
	check(M.greetNew == nil and QS.asked == true and P.wizard == nil and not (P.frame and P.frame:IsShown()) and BagSmithDB.quickOffered == false and not n.Window.main:IsShown(),
		"(the mock, left to itself, does not greet: a scenario with no saved data starts as it always did)")
	P:Show(); M.runTimers(); click(M, P.frame.quick)
	check(P.wizard == QS and QS.new == true and #texts(P) == 2, "(Quick Setup opens by hand there all the same, for someone new)")
end

------------------------------------------------------------------------
-- 9. Settings asked for: Quick Setup steps aside, and the window is as it was
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:Show(); M.runTimers()
	local f = P.frame
	local function anchors()
		local sc, sh = P.scroll, f.headShade
		return table.concat({ sc.points[1][1], tostring(sc.points[1][2] == P.nav), sc.points[1][3], sc.points[1][4], sc.points[2][4], sc.points[2][5],
			sh.points[2][4], sh.fade.points[1][3], sh.fade.points[1][4], tostring(f.points[1][1]), tostring(f.points[1][4]), tostring(f.points[1][5]) }, ",")
	end
	local before = anchors()
	check(before == "TOPLEFT,true,TOPRIGHT,16,-34,46,22,TOPRIGHT,1,CENTER,0,40", skin .. ": (setup) Settings' own layout: " .. before)
	local QS = open(n, M, P)
	check(anchors() ~= before and f.headShade.points[2][4] == 36 + 172 and f.headShade.fade.points[1][3] == "TOPLEFT", skin .. ": (in Quick Setup the page and the header's shadow are laid out its way)")
	-- a link to a place in Settings
	QS:Go(3); M.runTimers()
	local ok, y = P:Open("icons", "Marks")
	M.runTimers()
	check(ok and P.wizard == nil and P.page == "icons" and f:IsShown() and P.nav:IsShown() and f.search:IsShown() and anchors() == before and f.title.text == "BagSmith Settings", skin .. ": a link into Settings ends Quick Setup and lands on its page, the window as it was")
	check(not QS.col:IsShown() and not QS.bar:IsShown() and buttons(QS) == "" and f.about:IsShown() and f.whatsNew:IsShown() and f.version:IsShown() and f.sub.text == "Profile: Default", skin .. ": nothing of Quick Setup is left showing")
	if skin == "classic" then check(f.classicState.title.text == "BagSmith Settings", "classic: the title strip says BagSmith Settings again") end
	-- Settings opened over it
	click(M, f.quick); QS:Go(2); M.runTimers()
	P:Show(); M.runTimers()
	check(P.wizard == nil and anchors() == before and P.nav:IsShown() and #shown(P, "pagetitle") == 1, skin .. ": Settings opened while it runs: Quick Setup steps aside")
	-- a page chosen
	click(M, f.quick)
	P:ShowPage("general"); M.runTimers()
	check(P.wizard == nil and P.page == "general" and anchors() == before, skin .. ": a page of Settings asked for does the same")
	-- a search under way ends when Quick Setup opens
	P:SetQuery("minimap"); M.runTimers()
	check(P.query ~= nil, skin .. ": (setup) a search under way")
	click(M, f.quick)
	check(P.query == nil and f.search.text == "" and title(P) == "Welcome to BagSmith", skin .. ": Quick Setup opened over a search: the search ends")
	click(M, QS.buttons.exit)
	-- a setting changed from elsewhere redraws the step in hand
	P:Show(); M.runTimers(); click(M, f.quick); QS:Go(4); M.runTimers()
	n:Set("grp", "bag"); M.runTimers()
	check(P.wizard == QS and QS.step == 4 and QS.col.rows[4].value.text == "By Bag" and rowOf(P, "grp").cards[3].active == true, skin .. ": a setting changed under it shows in the step and the column at once")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 10. Beside the bags
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	P:Show(); M.runTimers()
	local f = P.frame
	local QS = n.QuickSetup
	local main = n.Window.main
	local bags = main.frame or main
	local function rect(fr, l, r, b) fr.GetLeft = function() return l end; fr.GetRight = function() return r end; fr.GetBottom = function() return b end end
	-- the two windows over each other, with room to the left of the bags
	rect(bags, 900, 1400, 100); rect(f, 600, 1357, 200)
	click(M, f.quick)
	local p = f.points[1]
	check(QS.movedBeside == true and #f.points == 1 and p[1] == "BOTTOMLEFT" and p[2] == UIParent and p[3] == "BOTTOMLEFT" and p[4] == 900 - 12 - 757 and p[5] == 200, "the windows would overlap: Quick Setup stands to the left of the bags, 12 apart, at the height it had")
	check(n.db.settingsPoint[1] == "CENTER" and n.db.settingsPoint[4] == 0, "the place Settings is saved at is untouched")
	click(M, QS.buttons.exit)
	P:Show(); M.runTimers()
	check(QS.movedBeside == nil and f.points[1][1] == "CENTER" and f.points[1][4] == 0 and f.points[1][5] == 40, "closed, the window is back where Settings lives")
	-- a link into Settings while it stands beside the bags: the window stays open, and goes back where Settings lives
	rect(bags, 900, 1400, 100); rect(f, 600, 1357, 200)
	click(M, f.quick)
	check(QS.movedBeside == true and f.points[1][1] == "BOTTOMLEFT", "(setup) beside the bags again")
	P:Open("icons"); M.runTimers()
	check(P.wizard == nil and f:IsShown() and QS.movedBeside == nil and #f.points == 1 and f.points[1][1] == "CENTER" and f.points[1][4] == 0 and f.points[1][5] == 40, "Settings asked for with the window still open: it is back at its own place at once")
	-- already side by side: left alone
	rect(bags, 1400, 1900, 100); rect(f, 600, 1357, 200)
	click(M, f.quick)
	check(QS.movedBeside == nil and f.points[1][1] == "CENTER", "already side by side: nothing moves")
	click(M, QS.buttons.exit); P:Show(); M.runTimers()
	-- no room to the left of the bags: left alone
	rect(bags, 300, 800, 100); rect(f, 200, 957, 200)
	click(M, f.quick)
	check(QS.movedBeside == nil and f.points[1][1] == "CENTER", "no room to the left of the bags: nothing moves")
	click(M, QS.buttons.exit); P:Show(); M.runTimers()
	-- the bags drawn at half size (BagSmith's Scale): their place is read in the screen's units, not their own
	rect(bags, 1800, 2800, 200); rect(f, 600, 1357, 200)
	bags.GetEffectiveScale = function() return 0.5 end
	click(M, f.quick)
	check(QS.movedBeside == true and f.points[1][4] == 900 - 12 - 757, "bags at half scale: Quick Setup stands left of where they really are on the screen (" .. tostring(f.points[1][4]) .. ")")
	click(M, QS.buttons.exit); P:Show(); M.runTimers()
	bags.GetEffectiveScale = function() return 1 end
	-- a client that cannot say where a window is: nothing moves, nothing breaks
	rect(bags, nil, nil, nil); rect(f, 600, 1357, 200)
	click(M, f.quick)
	check(QS.movedBeside == nil and P.wizard == QS and (n.errors or 0) == 0, "where a window's place cannot be read, nothing moves and nothing breaks")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 11. The changelog and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	local top = log:match("^## 2%.0%.0\n(.-)\n## 1%.12%.2\n") or ""
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- Quick Setup: a few quick picks that set your bags up the way you like, each with a small drawing of what it does. It opens by itself the first time you install BagSmith, and any time from the top of Settings. Your bags open beside it so you can watch them change, and you can stop whenever you like and keep what you picked.\n", 1, true),
		"New: Quick Setup")
	local newAt, calm = flat:find("\n- Quick Setup:", 1, true), flat:find("\n- Picture cards:", 1, true)
	check(newAt and calm and newAt < calm and flat:find("\n- Settings has a new look.", 1, true) < newAt, "it stands second under New, after the new look")
	local entries, long, dash = 0, false, false
	for _ in ("\n" .. top):gmatch("\n%- ") do entries = entries + 1 end
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 120 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(entries == 22 and not long and not dash, "eleven new, nine changed, two fixed; no long line, no dashes (" .. entries .. ")")
	local toc = slurp("BagSmith/BagSmith.toc")
	local beta = tonumber(toc:match("## Version: 2%.0%.0%-beta(%d+)\n"))
	local final = toc:find("## Version: 2%.0%.%d+\n") ~= nil or toc:find("## Version: [3-9]%.") ~= nil or toc:find("## Version: 2%.[1-9]") ~= nil
	check((beta and beta >= 9) or final, "the TOC is at 2.0.0-beta9 or later (the exact version is pinned in tests/run.lua)")
	check(toc:find("\nFrames\\SettingsPanel.lua\r?\nFrames\\QuickSetup.lua\r?\n") ~= nil, "Quick Setup's file loads right after Settings'")
	-- its own words: no dash, no tired phrases, and none of them empty
	local src = slurp("BagSmith/Frames/QuickSetup.lua")
	check(not src:find("\226\128\148") and not src:find("\226\128\147"), "no em or en dash in Quick Setup's file")
end
