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
--
-- (by design since 2.0.0-beta10, on Shweep's look at beta9: "it feel really tall ... more wide than tall", "the
-- wording sounds VERY ai", "Don't think we need "Exit Quick Setup" since we have close button", "maybe should just be
-- bold blue/silver color links? basically Start button needs to stand out", ""A few more" seems off centered", "7
-- quick steps feels like an after thought at the top", and of the three lesser picks "don't want to remove those")
-- Quick Setup's second pass changed what this set reads, and the checks follow it: the window is 820 by 520 while it
-- runs; nine steps (seven until then), none taller than two rows of cards; the first and the last page are centered
-- lines with one button that stands out and plain links under it; there is no Exit button (the X closes it); the
-- count is in the footer, not beside the title; Your Setup is one line a step, 235 wide; and every word of its own is
-- the plainer one he approved ("they seem better"). What each check is about is unchanged. beta10's own set
-- (core_2_0_0_beta10_tests.lua) holds what is new there.
--
-- (by design since 2.0.0-beta11, on his look at beta10 in the game) The first page has two lines and is the same for
-- everyone ("we can get rid of the already setup language, that's implied"), with his words for the second; the last
-- page's line is his ("you can return to Quick Setup anytime from settings"); inside Quick Setup, Reload Interface
-- beside the Skin choice, and Back and Skip Step, are links ("reload interface should be a blue/silver link inside
-- setup" / "skip step and back as well"); three rows' words changed (Currency Drawer Opens to the; Rarity Frames'
-- hint; how to pin a section); and a line under a setting that runs past its width breaks between its sentences
-- ("instead start second sentence on a new line"), which in the mock's letter widths puts a line break in several
-- of the help lines read here.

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
	-- (by design since 2.0.0-beta11: inside Quick Setup it is a link, with the same words)
	parts[#parts + 1] = tostring((w.extraBtn and w.extraBtn:IsShown() and w.extraBtn.label.text) or (w.extraLink and w.extraLink:IsShown() and w.extraLink.label.text) or "")
	if w.box and w.box.GetChecked then parts[#parts + 1] = tostring(w.box:GetChecked()) end
	return table.concat(parts, " | ")
end
-- (by design since 2.0.0-beta10) what there is to press: on the first and the last page the one button that stands
-- out and the links under it, then the footer's buttons, left to right. (Until then they were all buttons in the
-- footer, Exit Quick Setup among them.)
local function buttons(QS)
	local t = {}
	local c = QS.center
	if c:IsShown() then
		t[#t + 1] = c.go.label.text
		for _, l in ipairs(c.links) do if l:IsShown() then t[#t + 1] = l.label.text end end
	end
	for _, k in ipairs({ "back", "skip", "next" }) do local b = QS.buttons[k]; if b:IsShown() then t[#t + 1] = b.label.text end end
	return table.concat(t, " | ")
end
-- a link of the first or the last page, by what it does; and those pages' lines, top to bottom
local function link(QS, key) for _, l in ipairs(QS.center.links) do if l:IsShown() and l.key == key then return l end end end
local function lines(QS) local t = {}; for _, l in ipairs(QS.center.lines) do if l:IsShown() then t[#t + 1] = l end end; return t end
-- (by design since 2.0.0-beta10: no Exit button) leaving is the window's X, which hides the window
local function exit(M, P) P:Hide(); M.runTimers() end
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

-- (by design since 2.0.0-beta10) nine steps and the plainer words; a step whose rows say it all has no line
local STEPS = {
	{ name = "Skin", ask = "Pick a look", line = "Modern is flat. Classic looks like the game's own windows.",
		rows = "pick:skin", where = "Find this later in Settings > Style." },
	-- (by design since 2.0.0-beta16, Shweep: "yes fix \"anytime\" everywhere")
	-- (by design since 2.1.0-beta1, Shweep's pick A on a player's report: View and Sections set the bank too, and say so)
	{ name = "View", ask = "List or icons?", line = "Your bags and bank both open this way. You can switch either one anytime at the top of its window.",
		rows = "pick:view > pick:iconLayout", where = "Find these later in Settings > Windows and Style." },
	{ name = "Windows", ask = "How big?",
		rows = "pick:sizeMode > pick:side", where = "Find these later in Settings > Windows." },
	-- (by design since 2.3.0-beta2: Auto Width and Auto Height: Auto Size, under Windows, its two rows of cards with Settings' own numbers beside them)
	{ name = "Auto Size", ask = "Grow with your items?",
		-- (by design since 2.3.1, Shweep: "approve production then with this added": no "Find these later" line, for the room
		-- Auto Height's tradeoff in red needs; the Windows step above says it)
		rows = "pick:autoHeight > step:maxH > pick:autoWidth > step:iconsAcross > step:maxW", where = nil },
	{ name = "Sections", ask = "Group your items?", line = "By type, by bag, or not at all. Your bags and bank both open this way.",
		rows = "pick:grp > pick:reagent", where = "Find these later in Settings > Sections." },
	-- (by design since 2.3.0-beta5, Shweep: "a sub section for item icons in Quick Setup for unusable and Dim Junk"; "update finishing touches too as it is kinda odd what it is called and where it is in the order": Pinned Sections under Sections, Frame Weight and Junk & Unusable under Item Icons, no Finishing Touches)
	{ name = "Pinned Sections", ask = "Highlight your pinned sections?",
		rows = "pick:pinnedHighlight", where = "Find this later in Settings > Sections." },
	-- (by design since 2.3.0-beta6, Shweep: "what if Frame Weight and Iconsize was the Item Icons step and then Rarity and Quest was under it?"; "Frame Colors?")
	{ name = "Item Icons", ask = "How should your icons look?",
		rows = "step:iconSize > pick:borderWeight", where = "Find these later in Settings > Item Icons." },
	{ name = "Frame Colors", ask = "Frames on your icons?", line = "They show an item's rarity at a glance.",
		rows = "pick:border > pick:questFrame", where = "Find these later in Settings > Item Icons." },
	{ name = "Junk & Unusable", ask = "Spot junk and what you can't use?",
		rows = "pick:__dimJunk > pick:unusableOverlay > step:unusableOverlayOpacity", where = "Find these later in Settings > Item Icons." },
	-- (by design since 2.0.0-beta16: Tab Type has a third choice, No Tabs, and the question names it)
	-- (by design since 2.0.0-beta26: and a fourth, Icons and Names: a question for four choices)
	{ name = "Tabs", ask = "How should your tabs look?",
		rows = "pick:tabStyle", where = "Find this later in Settings > Tabs." },   -- (by design since 2.0.0-beta18: was Style)
	-- (by design since 2.0.0-beta31, Shweep: "update quick setup w/ collapsable tabs + travel mode setting": the tab steps under Tabs are Position and Collapsible, his "prefer collapsible from folding"; Collapsible
	-- the eighth, with Collapsible Tabs and Hide Tabs in Travel Mode, no line of its own)
	{ name = "Position", ask = "Where do your tabs go?",
		rows = "pick:tabPosition > pick:tabBottom", where = "Find these later in Settings > Tabs." },   -- (by design since 2.0.0-beta18: was Style)
	{ name = "Collapsible", ask = "Collapse your tabs?",
		rows = "pick:tabsCollapsible > pick:tabsTravelHide", where = "Find these later in Settings > Tabs." },
	-- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat so players are not
	-- surprised": twelve steps, Combat the tenth, Settings' own two rows)
	{ name = "Combat", ask = "What happens in combat?", line = "Your windows fade in combat, and clicks on them go to the game so you don't use an item by accident. Turn off Prevent Accidental Clicks in Combat to use your bags fully in combat.",   -- (by design since 2.3.0-beta5, Shweep: "inform that those with it turned off have more they can do in combat now")   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
		rows = "check:combatFade > check:combatLock > check:combatHover", where = "Find these later in Settings > Windows." },   -- (by design since 2.4.1: and Brighten on Mouseover)
	-- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth): its line says what the Loot Helper does (a sentence more for a warlock and for a character with
	-- Enchanting, whose rows show only for them; not this one)
	{ name = "Helpers", ask = "Want a helping hand?", line = "When your bags are too full for your loot, the Loot Helper shows ways to make room, then picks up the rest.",
		rows = "check:makeRoom", where = "Find this later in Settings > Loot Helper." },
	{ name = "A Few More", ask = "A few extras",
		rows = "seg:sort > check:autoSellJunk > toggles:Open My Bags At > check:minimap", where = "Find these later in Settings > Sorting & Filters, Automations and General." },
}
local WELCOME1 = "Let's set up your bags."
-- (by design since 2.0.0-beta11: his words for the second line and for the last page; no line for someone who has
-- used BagSmith before)
local WELCOME2 = "Your bags have been opened so you can preview your choices."
local DONE = "You can return to Quick Setup anytime from Settings."
-- (by design since 2.0.0-beta26: Tab Position says where and how, "Bottom, inside" in Modern and "Bottom, below" in Classic)
-- (by design since 2.0.0-beta31, Shweep: "update quick setup w/ collapsable tabs + travel mode setting": the tab steps under Tabs are Position and Collapsible, which says nothing while the tabs are inside)
-- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth): Helpers says Loot, the Loot Helper being on as BagSmith comes
local FRESH_COLUMN = "Skin=Modern; View=List; Windows=Scalable; Auto Size=; Sections=By Section; Pinned Sections=Off; Item Icons=Size 37, Normal; Frame Colors=All; Junk & Unusable=Junk not dimmed, unusable items in red; Tabs=Names; Position=Bottom, inside; Collapsible=; Combat=Fades, clicks go to the game; Helpers=Loot; A Few More="   -- (by design since 2.1.0-beta1: Combat, both on as BagSmith comes)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Auto Size under Windows, saying nothing while Window Size is Scalable)

------------------------------------------------------------------------
-- 1. The shared rows: written once, the same in Settings and in Quick Setup
------------------------------------------------------------------------
-- (by design since 2.0.0-beta28: nineteen, with Collapsible Tabs, on the Tabs page; it was eighteen)
-- (by design since 2.0.0-beta31, Shweep: "update quick setup w/ collapsable tabs + travel mode setting": twenty, with Hide Tabs in Travel Mode as picture cards, on the Tabs page)
-- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": twenty-three, with the Loot Helper's and the Disenchant Helper's switches and Soul Shards to Keep, on their pages, for Quick Setup's Helpers step; compared as an enchanting warlock, who sees all three)
-- (by design since 2.3.0-beta4: Unusable Items and its Opacity are written once too, on Item Icons, Settings' own rows)
-- (by design since 2.3.0-beta6, Shweep: "what if Frame Weight and Iconsize was the Item Icons step and then Rarity and Quest was under it?"; "Frame Colors?") Icon Size is written once too, for the Item Icons step
local ROW_IDS = { "skin", "view", "iconLayout", "sizeMode", "side", "grp", "reagent", "pinnedHighlight", "iconSize", "border", "questFrame", "borderWeight", "dimJunk", "unusableOverlay", "unusableOverlayOpacity", "tabStyle", "tabPosition", "tabBottom", "tabsCollapsible", "tabsTravelHide", "makeRoom", "shardKeep", "deEnabled", "sort", "autoSellJunk", "openAt", "minimap", "combatFade", "combatLock", "combatHover", "autoHeight", "autoWidth", "iconsAcross", "maxW", "maxH", "ctlWrap", "ctlWrapTo", "ctlViewSearch" }   -- (by design since 2.7.1-beta2: View Button Opens Search, on Windows, in the Gamepad card)   -- (by design since 2.5.0-beta28: Wrap Around at the Edges and Wrap Around To, on Windows, for Quick Setup's Gamepad Setup)   -- (by design since 2.4.1: Brighten on Mouseover for combat, a third combat row, Shweep: "and that should be in Quick Setup")   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twenty-five, with Settings' two combat rows for Quick Setup's Combat step)   -- (by design since 2.3.0-beta1: Dim Junk Look is written once too, a picture row on Item Icons)   -- (by design since 2.3.0-beta2: Dim Junk as four cards, the row dimJunk in place of dimJunkLook)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: with Quick Setup's Auto Size step's two picture rows and Fit to Items' three numbers, on Windows)
-- (by design since 2.0.0-beta18, Shweep: the tab rows "to the primary setting page for Tabs": their page is Tabs, "sheets")
local ROW_PAGE = { ctlViewSearch = "window", ctlWrap = "window", ctlWrapTo = "window", skin = "look", iconLayout = "look", tabStyle = "sheets", tabPosition = "sheets", tabBottom = "sheets", tabsCollapsible = "sheets", tabsTravelHide = "sheets", view = "window", sizeMode = "window", side = "window",
	grp = "sections", reagent = "sections", pinnedHighlight = "sections", iconSize = "icons", border = "icons", questFrame = "icons", borderWeight = "icons", dimJunk = "icons", unusableOverlay = "icons", unusableOverlayOpacity = "icons", sort = "sorting",   -- (by design since 2.3.0-beta1: Dim Junk Look is written once too, a picture row on Item Icons) (by design since 2.3.0-beta2: Dim Junk as four cards, the row dimJunk in place of dimJunkLook)
	autoSellJunk = "automation", openAt = "automation", minimap = "general", makeRoom = "loothelper", shardKeep = "automation", deEnabled = "dehelper",
	combatFade = "window", combatLock = "window", combatHover = "window", autoHeight = "window", autoWidth = "window", iconsAcross = "window", maxW = "window", maxH = "window" }   -- (by design since 2.1.0-beta1: on Windows, where they always were)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: on Windows)
-- (2.0.0-beta35) the character all three Helpers rows show for: Enchanting, and a warlock
local function enchantingWarlock(n) _G.IsSpellKnown = function(id) return id == n.Disenchant.SPELL_ID end; _G.UnitClass = function() return "Warlock", "WARLOCK" end end
for _, skin in ipairs({ "modern", "classic" }) do
	-- two profiles: BagSmith as it comes, and one where the rows that depend on other settings have something to say
	for _, prof in ipairs({ { tag = "as it comes", p = nil }, { tag = "icons on tabs at the left, fit to items", p = { tabStyle = "icons", tabPosition = "left", sizeMode = "auto", splitView = true, autoSellJunk = true, replaceBlizzardBags = false } } }) do
		local n, M, P = boot(skin, prof.p)
		enchantingWarlock(n)   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": twenty-three, with the Loot Helper's and the Disenchant Helper's switches and Soul Shards to Keep, on their pages, for Quick Setup's Helpers step; compared as an enchanting warlock, who sees all three)
		local S = skin .. ", " .. prof.tag .. ": "
		local ids, pages = {}, {}
		for id, r in pairs(P.ROWS) do ids[#ids + 1] = id; if r.page ~= ROW_PAGE[id] then pages[#pages + 1] = id end end
		table.sort(ids)
		local want = {}
		for _, id in ipairs(ROW_IDS) do want[#want + 1] = id end
		table.sort(want)
		check(table.concat(ids, ",") == table.concat(want, ",") and #pages == 0, S .. "twenty rows are written once, each naming the page it lives on (" .. table.concat(ids, ",") .. ")")
		-- as Settings draws them, every folded card open
		P:Show(); M.runTimers()
		P.moreOpen = setmetatable({}, { __index = function() return true end })
		local inSettings, oneLine = {}, {}
		for _, id in ipairs(ROW_IDS) do
			P:ShowPage(P.ROWS[id].page); M.runTimers()
			local r = P.ROWS[id]
			local w
			local _, t = rows(P)
			for _, x in ipairs(t) do if (r.key and x.key == r.key) or (not r.key and x.text and x.text.text == r.label) then w = x end end
			inSettings[id] = says(w)
			oneLine[id] = w and w.compact
		end
		P.moreOpen = {}
		-- as Quick Setup draws them
		local QS = open(n, M, P)
		local differ, blank = {}, {}
		for i, step in ipairs(QS.STEPS) do
			QS:Go(i); M.runTimers()
			local _, t = rows(P)
			-- (by design since 2.3.0-beta2: Auto Width and Auto Height: the Auto Size step's number rows beside its cards come after their row, top to bottom)
			local ids = {}
			for _, id in ipairs(step.rows) do ids[#ids + 1] = id; for _, sid in ipairs(step.beside and step.beside[id] or {}) do ids[#ids + 1] = sid end end
			for j, id in ipairs(ids) do
				local got = says(t[j])
				-- (by design since 2.0.0-beta31: a help line breaks between its sentences where its row has no room for it
				-- on one line, and Quick Setup's rows are narrower than Settings'; Hide Tabs in Travel Mode's help is the first
				-- to fit Settings' row and not Quick Setup's. The words are compared, the break as a space.)
				local function words(x) return x and (x:gsub("\n", " ")) end
				-- (by design since 2.0.0-beta32, his Option A: in Settings a row none of whose choices can be made is one
				-- line, its name and its reason, with no cards (Collapsible Tabs with the tabs inside, as Modern has them);
				-- Quick Setup keeps its greyed cards. There the cards are left out of the comparison, and the rest of the
				-- row, its name and its line, still reads the same.)
				if oneLine[id] then got = (got:gsub("^([^|]*|[^|]*| )[^|]*( | )", "%1%2")) end
				-- (by design since 2.1.0-beta1, Shweep's pick A on a player's report: Start In and Open with Sections set the bags only
				-- in Settings and say so there, in a line of Settings' own; in Quick Setup they set the bank too and its step's line
				-- says that. The rest of the row reads the same; Settings' line is checked to be there.)
				local want = inSettings[id]
				local own = P.ROWS[id].settingsHelp
				if own and want then
					local flat = words(want)
					local a, b = flat:find(own, 1, true)
					if not a then differ[#differ + 1] = id .. ": Settings lacks its own line" else want = flat:sub(1, a - 1) .. flat:sub(b + 1) end
				end
				-- (by design since 2.3.0-beta2: Auto Width and Auto Height: Settings shows the two switches as check boxes under Width & Height, Quick Setup as Off and On cards; and the three numbers only in Fit to Items, where Quick Setup shows them greyed on Scalable)
				local own2 = (id == "autoHeight" or id == "autoWidth") or ((id == "iconsAcross" or id == "maxW" or id == "maxH") and n.db.sizeMode ~= "auto")
				if not own2 and words(got) ~= words(want) then differ[#differ + 1] = id .. ": " .. got .. " ~= " .. tostring(inSettings[id]) end
				if not own2 and (not inSettings[id] or inSettings[id]:find("(no row)", 1, true) or inSettings[id]:find("nil", 1, true)) then blank[#blank + 1] = id end
			end
		end
		check(#differ == 0 and #blank == 0, S .. "every row reads the same in Quick Setup as in Settings: name, choices, the one in use, help, the small button (" .. table.concat(differ, " ;; ") .. table.concat(blank, ",") .. ")")
		check((n.errors or 0) == 0, S .. "no errors")
		_G.IsSpellKnown = nil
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
	QS:Go(11); M.runTimers()   -- (by design since 2.0.0-beta10: Tab Position is a step of its own, the seventh)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the eighth, after Auto Size)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	_, t = rows(P)
	-- (by design since 2.0.0-beta26: Tab Placement on a side, Outside the Window in use and Inside greyed with its line)
	-- (by design since 2.0.0-beta28, Shweep: "I like the one setting idea": Inside can be chosen on a side, no line)
	check(says(t[1]) == "pick | Tab Position | Bottom/Left*/Right |  | " and says(t[2]) == "pick | Tab Placement | Outside the Window*/Inside the Window |  | ",   -- (by design since 2.0.0-beta16, Shweep: "also can we rename \"Along the bottom\"": Bottom Tab Placement)
		"a row that depends on other settings says the same here: Tab Position with icons on, the bottom placement greyed with its line (" .. says(t[1]) .. " ;; " .. says(t[2]) .. ")")
	QS:Go(15); M.runTimers()   -- (A Few More is the tenth: (by design since 2.0.0-beta31, Shweep: "update quick setup w/ collapsable tabs + travel mode setting": Collapsible is the eighth) (by design since 2.0.0-beta35: the eleventh, after Helpers) (by design since 2.1.0-beta1: the twelfth, after Combat)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the thirteenth, after Auto Size)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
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
		-- (by design since 2.3.0-beta5, Shweep: "a sub section for item icons in Quick Setup for unusable and Dim Junk": Junk & Unusable's rows, Opacity beside Unusable Items)
		dimJunk = "pick | Dim Junk | Off*/Sepia/Grayscale/Black and White | Junk looks like the rest of your items. | ",
		unusableOverlay = "pick | Unusable Items | Red Overlay*/Off | Puts a see-through red overlay on gear, recipes and consumables whose requirements this character doesn't meet. | ",
		unusableOverlayOpacity = "step | Opacity |  |  | ",
		iconSize = "step | Icon Size |  | Cooldown numbers show on an icon only when they fit. At smaller sizes, the dark sweep still shows the cooldown. List rows work the same way. | ",   -- (by design since 2.3.0-beta6, Shweep: "what if Frame Weight and Iconsize was the Item Icons step and then Rarity and Quest was under it?"; "Frame Colors?")
		skin = "pick | Skin | Modern*/Classic | If anything looks off after switching skins, reload the interface. | Reload Interface",
		view = "pick | Start In | List*/Icons |  | ",
		iconLayout = "pick | Icons View Layout | Full Width*/Split View/Compact View | Each section spans the full width of the window. | ",
		sizeMode = "pick | Window Size | Fit to Items/Scalable* | Stays the size you set. Drag the corner to resize it. | ",
		-- (by design since 2.0.0-beta11: it names what opens, since no card above it does in Quick Setup)
		side = "pick | Currency Drawer Opens to the | Left*/Right | Switches sides when there isn't room. | ",
		-- (by design since 2.0.0-beta18, Shweep: "Combined", where it said None; and the switch named in the reagent row's line)
		grp = "pick | Open with Sections | Combined/By Section*/By Bag |  | ",
		-- (by design since 2.0.0-beta10, Shweep: "we should refer to it as Reagent Bag Slot, since you can put other things like Soul Bag in it")
		reagent = "pick | Reagent Bag Slot (Sections: Combined) | Mixed In/Own Section* | When Sections is set to By Section, this slot's items are sorted by type.\nBy Bag shows each bag as a section. | ",
		-- (by design since 2.0.0-beta11: how to pin a section, his sentence, on a line of its own by the sentence rule;
		-- Rarity Frames' own line is the next note's)
		pinnedHighlight = "pick | Highlight Pinned Sections | Highlighted/Off* | A light background in your accent color behind each pinned section.\nPin a section by right-clicking it and selecting Pin Section. | ",
		-- (by design since 2.0.0-beta12: beta11's hint at Icon Frame Weight is taken out again, on his look at it in the game)
		border = "pick | Rarity Frames | All*/Green and Up/Off |  | ",
		questFrame = "pick | Quest Item Frame | Gold Frame*/Off | Shows a gold frame on quest items. | ",   -- (by design since 2.3.0-beta4: Quest Item Frame, its subject first)
		borderWeight = "pick | Icon Frame Weight | Normal*/Bold | Bold makes frames brighter in the Classic skin and thicker in the Modern skin. | ",
		-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences; in the mock's letters this one is)
		-- (by design since 2.0.0-beta15, Shweep: "and not point at it, but name shows in a tooltip on mouseover"; here and
		-- in the varied profile below)
		-- (by design since 2.0.0-beta16: Tab Type's third picture, No Tabs, and the row under Tab Position named Bottom
		-- Tab Placement; here and in the varied profile below)
		-- (by design since 2.0.0-beta26: Tab Type's fourth card and its line for four choices; Left and Right open to names,
		-- with no line; Tab Placement, for every side; here and in the varied profile below)
		tabStyle = "pick | Tab Type | Names*/Icons and Names/Icons/No Tabs | Right-click any tab to choose its icon.\nWith Icons alone, its name shows in a tooltip on mouseover. | ",
		tabPosition = "pick | Tab Position | Bottom*/Left/Right |  | ",
		tabBottom = "pick | Tab Placement | Below the Window/Inside the Window* |  | ",
		-- (by design since 2.0.0-beta28: Collapsible Tabs, greyed while the tabs are inside the window, as here)
		-- (by design since 2.0.0-beta31, Shweep: "update quick setup w/ collapsable tabs + travel mode setting": while the tabs are inside, its line is the reason, in view; "collapse", his word, for "fold")
		tabsCollapsible = "pick | Collapsible Tabs | [Off]/[On] | Only tabs outside the window can collapse.\nSet Tab Placement to Below the Window to use this. | ",
		sort = "seg | Open Sorted By | Rarity*/A-Z/iLvl/New/Old/Off | Off keeps items in bag order, where they sit in your bags. | ",
		autoSellJunk = "check | Sell Junk Automatically at Vendors |  | Sells your grey and junk-marked items whenever you visit a vendor, grey favorites included. You can buy back the last 12. |  | false",
		openAt = "toggles | Open My Bags At | Vendors*/Mailbox*/Trading*/Auction House*/Bank*/Guild Bank* | BagSmith opens your bags when you visit these, and closes them when you leave. | ",
		minimap = "check | Show Minimap Button |  | With it off, you can still open BagSmith with /bs or from the game's addon list. |  | true",
		-- (by design since 2.1.0-beta1: Quick Setup's Combat step, Settings' own two rows)
		combatFade = "check | Fade in Combat |  | Dims every BagSmith window during combat, including the helpers. |  | true",
		combatLock = "check | Prevent Accidental Clicks in Combat |  | In combat, clicks on your windows go to the game instead, so you can't use an item by accident. Turn it off to use your bags fully in combat. |  | true",   -- (by design since 2.3.0-beta5: with it off, the bags work fully in combat, and the help says so)   -- (by design since 2.3.0-beta1: the plain-words pass, batch 3 #11)   -- (by design since 2.4.1: it works on its own, faded or not)   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
		combatHover = "check | Brighten on Mouseover |  | In combat, pointing at a window brings it back to normal until you move the pointer away. |  | false",   -- (by design since 2.4.1: a third combat row)
		-- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": twenty-three, with the Loot Helper's and the Disenchant Helper's switches and Soul Shards to Keep, on their pages, for Quick Setup's Helpers step; compared as an enchanting warlock, who sees all three)
		makeRoom = "check | Show Loot Helper When Loot Won't Fit |  |  |  | true",
		shardKeep = "step | Soul Shards to Keep |  | |cff8788eeWarlocks|r only. | ",
		deEnabled = "check | Disenchant Helper |  | Adds the Disenchant Helper button by the Gear Sets shield. /bs de and its keybinding open it too. |  | false",
		-- (by design since 2.3.0-beta2: Auto Width and Auto Height: Quick Setup's Auto Size step, greyed on Scalable, the reason under the cards and in the numbers' tooltips)
		autoHeight = "pick | Auto Height | [Off]/[On] | Works only with Window Size set to |cfffac775Fit to Items|r. | ",   -- (by design since 2.3.1-beta3, Shweep: "Fit to Items maybe gold"; "use \"set to\" not \"on\"")
		maxH = "step | Max Height |  |  | ",
		autoWidth = "pick | Auto Width | [Off]/[On] | Works only with Window Size set to |cfffac775Fit to Items|r. | ",   -- (by design since 2.3.1-beta3, as Auto Height)
		iconsAcross = "step | Icons Across |  |  | ",
		maxW = "step | Max Width |  |  | ",
	}
	local VARIED = {
		-- (by design since 2.0.0-beta11: each breaks between its two sentences; Window Size's is the one his screenshot showed with "size." alone on its second line)
		-- (by design since 2.0.0-beta18: the switch named in Split View's line, and Width & Height where it said Size Limits)
		iconLayout = "pick | Icons View Layout | Full Width/Split View*/Compact View | Sections side by side in two columns.\nWorks when Sections is set to By Section or By Bag and the window is wide enough. | ",
		sizeMode = "pick | Window Size | Fit to Items*/Scalable | Shrinks to fit your items, up to the max size under Width & Height.\nDragging the corner sets the max size. | ",
		questFrame = "pick | Quest Item Frame | Gold Frame/Off* | Shows a gold frame on quest items. | ",   -- (by design since 2.3.0-beta4)
		tabStyle = "pick | Tab Type | Names/Icons and Names/Icons*/No Tabs | Right-click any tab to choose its icon.\nWith Icons alone, its name shows in a tooltip on mouseover. | ",
		tabPosition = "pick | Tab Position | Bottom/Left*/Right |  | ",
		-- (by design since 2.0.0-beta28: Inside can be chosen on a side, no line; and Collapsible Tabs, open with tabs outside)
		tabBottom = "pick | Tab Placement | Outside the Window*/Inside the Window |  | ",
		tabsCollapsible = "pick | Collapsible Tabs | Off*/On | Adds a handle where your tabs meet the window.\nClick it to collapse the tabs, and again to bring them back. | ",
		sort = "seg | Open Sorted By | Rarity/A-Z*/iLvl/New/Old/Off | Off keeps items in bag order, where they sit in your bags. | ",
		autoSellJunk = "check | Sell Junk Automatically at Vendors |  | Sells your grey and junk-marked items whenever you visit a vendor, grey favorites included. You can buy back the last 12. |  | true",
		-- with the bag key left to the game, only the Bank can open the bags: the others are greyed, showing what is saved
		openAt = "toggles | Open My Bags At | Vendors*!/Mailbox!/Trading*!/Auction House*!/Bank*/Guild Bank*! | BagSmith opens your bags when you visit these, and closes them when you leave. | ",
		minimap = "check | Show Minimap Button |  | With it off, you can still open BagSmith with /bs or from the game's addon list. |  | false",
		-- (by design since 2.3.0-beta2: Auto Width and Auto Height: in Fit to Items, both off: Icons Across greyed, saying why)
		autoHeight = "pick | Auto Height | Off*/On | You set the height with Max Height. Longer lists scroll. | ",   -- (by design since 2.3.0-beta3, his "go" on the reworded Auto Width and Auto Height: what each adjusts the size from)
		autoWidth = "pick | Auto Width | Off*/On | You set the width with Max Width. | ",   -- (by design since 2.3.0-beta3, his "go" on the reworded Auto Width and Auto Height: what each adjusts the size from)
		iconsAcross = "step | Icons Across |  | Works only while Auto Width is on. | ",
	}
	for _, prof in ipairs({ { tag = "as BagSmith comes", p = nil, want = FULL },
		{ tag = "a varied profile", p = { tabStyle = "icons", tabPosition = "left", sizeMode = "auto", splitView = true, autoSellJunk = true, replaceBlizzardBags = false, autoOpenMail = false, minimap = false, sort = "name", questFrame = false },
			want = setmetatable(VARIED, { __index = FULL }) } }) do
		local n, M, P = boot("modern", prof.p)
		-- (2.3.1-beta3, Shweep: "the red text should only show when auto height or width is selected": with Auto Height off,
		-- as in this profile, its help has no tradeoff line; core_2_3_1_beta3_tests.lua pins it with Auto Height on)
		enchantingWarlock(n)   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": twenty-three, with the Loot Helper's and the Disenchant Helper's switches and Soul Shards to Keep, on their pages, for Quick Setup's Helpers step; compared as an enchanting warlock, who sees all three)
		-- (by design since 2.0.0-beta31, Shweep: "update quick setup w/ collapsable tabs + travel mode setting": Hide Tabs in Travel Mode, the Travel Mode signpost before its name, in the accent)
		FULL.tabsTravelHide = "pick | " .. P.IconText(P.SIGNPOST, 16) .. " Hide Tabs in Travel Mode | Off*/On | Hides your tabs in Travel Mode (the signpost by the close button), for more room.\nWith Collapsible Tabs on, the handle brings them back. | "
		local QS = open(n, M, P)
		local wrong, count = {}, 0
		for i, step in ipairs(QS.STEPS) do
			QS:Go(i); M.runTimers()
			local _, t = rows(P)
			-- (by design since 2.3.0-beta2: Auto Width and Auto Height: the Auto Size step's number rows beside its cards, each after its row)
			local ids = {}
			for _, id in ipairs(step.rows) do ids[#ids + 1] = id; for _, sid in ipairs(step.beside and step.beside[id] or {}) do ids[#ids + 1] = sid end end
			for j, id in ipairs(ids) do
				count = count + 1
				if says(t[j]) ~= prof.want[id] then wrong[#wrong + 1] = id .. ": " .. says(t[j]) end
			end
		end
		check(count == 35 and #wrong == 0, prof.tag .. ": all twenty-five rows say exactly what they should (by design since 2.4.1: thirty-five, with Brighten on Mouseover for combat) (by design since 2.1.0-beta1: twenty-five, with the Combat step's two) (" .. table.concat(wrong, " ;; ") .. ")")   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": twenty-three, with the Loot Helper's and the Disenchant Helper's switches and Soul Shards to Keep, on their pages, for Quick Setup's Helpers step; compared as an enchanting warlock, who sees all three)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirty, with the Auto Size step's two rows and three numbers)   -- (by design since 2.3.0-beta5: thirty-three, with Junk & Unusable's three)
		-- a help line that sits behind an (i) in Settings sits behind it here; one that is written out is written out
		QS:Go(15); M.runTimers()   -- (A Few More, the tenth since 2.0.0-beta31) (by design since 2.0.0-beta35: the eleventh, after Helpers) (by design since 2.1.0-beta1: the twelfth, after Combat)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the thirteenth, after Auto Size)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
		local mini, sell = rowOf(P, "minimap"), rowOf(P, "autoSellJunk")
		check(mini.info and mini.info:IsShown() and not (mini.help and mini.help:IsShown()) and sell.help and sell.help:IsShown() and not (sell.info and sell.info:IsShown()),
			prof.tag .. ": Show Minimap Button keeps its help behind an (i); Sell Junk's is written under it")
		check((n.errors or 0) == 0, prof.tag .. ": no errors")
		_G.IsSpellKnown = nil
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
	-- (by design since 2.3.0-beta5, Shweep: "we kinda are wasting a ton of space on top"; "just in classic we have that
	-- problem": in Classic the page starts right under the title strip, 34 down, not under the portrait where the list
	-- does; in Modern, where the list did, as before)
	local topOk = skin == "classic" and (sc.points[1][2] == f and sc.points[1][4] == 12 and sc.points[1][5] == -34)
		or (sc.points[1][2] == P.nav and sc.points[1][4] == 0)
	check(sc.points[1][1] == "TOPLEFT" and topOk and sc.points[1][3] == "TOPLEFT" and sc.points[2][1] == "BOTTOMRIGHT" and sc.points[2][2] == f and sc.points[2][4] == -(34 + 235 + 14) and sc.points[2][5] == 34 + 12,
		skin .. ": the page starts where the list did (in Classic, right under the title strip) and stops short of the column")
	local col = QS.col
	check(col:IsShown() and QS.SETUP_W == 235 and col.points[1][1] == "TOPLEFT" and col.points[1][2] == sc and col.points[1][3] == "TOPRIGHT" and col.points[1][4] == 36 and col.points[2][1] == "BOTTOMRIGHT" and col.points[2][2] == f and col.points[2][4] == -12,
		skin .. ": Your Setup down the right, 235 wide (172 until 2.0.0-beta10): the page keeps Settings' width")
	-- (by design since 2.0.0-beta10: the window is 820 by 520 while Quick Setup runs; the page is as wide as a page of Settings still)
	check(QS.WIN_W - 12 - (34 + 235 + 14) == 525 and QS.WIN_W == 820 and QS.WIN_H == 520 and P.WIN_W == 757 and f:GetWidth() == 820 and f:GetHeight() == 520,
		skin .. ": (the page is 525 wide, as a page of Settings is, in a window 820 by 520)")
	-- (by design since 2.0.0-beta31, Shweep: "update quick setup w/ collapsable tabs + travel mode setting": ten)
	-- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth)
	check(col.head.text == "Your Setup" and #col.rows == 15 and column(QS) == (skin == "classic" and FRESH_COLUMN:gsub("Skin=Modern", "Skin=Classic"):gsub("Bottom, inside", "Bottom, below"):gsub("Collapsible=;", "Collapsible=Off;") or FRESH_COLUMN), skin .. ": it lists the ten steps with what each is set to now: " .. column(QS))   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirteen steps, Auto Size the fourth)   -- (by design since 2.3.0-beta5: fifteen steps)
	local mr, mg, mb = n.Skins:Color("muted")
	check(same(col.head.textColor, mr, mg, mb) and same(col.rows[1].value.textColor, mr, mg, mb), skin .. ": its heading and the choices are quiet")
	-- the progress bar
	local bar = QS.bar
	check(bar:IsShown() and bar.done == 0 and bar.of == 15 and not bar.fill:IsShown() and bar:GetHeight() == 3 and (skin == "classic" and bar.points[1][2] == f and bar.points[1][4] == 62 and bar.points[1][5] == -34 and bar:GetWidth() == 820 - 62 - 12 or bar.points[1][2] == P.nav and bar:GetWidth() == 820 - 24), skin .. ": a progress bar across the window under the header, empty on the first page")   -- (by design since 2.1.0-beta1: twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirteen steps)   -- (by design since 2.3.0-beta5: fifteen steps)   -- (by design since 2.3.0-beta5: in Classic from the portrait's right, 62 in, right under the title strip)
	-- (by design since 2.0.0-beta10, Shweep: "7 quick steps feels like an after thought at the top") nothing beside the title
	check(f.sub.text == "", skin .. ": nothing beside the title: " .. tostring(f.sub.text))
	-- the first page (by design since 2.0.0-beta10: centered lines of the window's own, not rows of the page)
	local c = QS.center
	local t = lines(QS)
	-- (by design since 2.0.0-beta11: "we can get rid of the already setup language, that's implied": two lines, for someone who has used BagSmith before too)
	check(c:IsShown() and c.ask.text == "Welcome to BagSmith" and #t == 2 and t[1].text == WELCOME1 and t[2].text == WELCOME2 and QS.WELCOME.again == nil and #texts(P) == 0 and #shown(P, "ptitle") == 0,
		skin .. ": the welcome and its two lines, with no third for someone who has used BagSmith before")
	local xr, xg, xb = n.Skins:Color("text")
	check(same(t[1].textColor, xr, xg, xb) and same(t[2].textColor, mr, mg, mb), skin .. ": its first line in the text color, the other quiet")
	check(rows(P) == "" and #shown(P, "card") == 0, skin .. ": no settings on the first page")
	check(buttons(QS) == "Start | Import a profile code | Reset to defaults", skin .. ": what there is to press: " .. buttons(QS))
	local B = QS.buttons
	-- (by design since 2.0.0-beta10, Shweep: "basically Start button needs to stand out") Start in the middle of the
	-- page, the profile code and the reset as links under it; nothing in the footer
	local imp, res = link(QS, "import"), link(QS, "reset")
	check(c.go.points[1][1] == "TOP" and c.go.points[1][2] == c and c.go.primary == true and imp.points[1][1] == "RIGHT" and imp.points[1][2] == c.sep and res.points[1][1] == "LEFT" and res.points[1][2] == c.sep
		and c.sep:IsShown() and -c.sep.points[1][5] > -c.go.points[1][5] and not B.next:IsShown() and not B.back:IsShown() and not B.skip:IsShown(),
		skin .. ": Start in the middle of the page; the profile code and the reset under it, either side of a divider; no button in the footer")
	check(B.exit == nil and QS.BUTTONS.exit == nil and imp.tip == "Paste a profile code someone gave you, and use that profile instead of setting up here.", skin .. ": no Exit button; what the profile code does, when pointed at")
	check((n.errors or 0) == 0, skin .. ": no errors")
	-- with the bags already open, they are left open
	exit(M, P)
	check(main:IsShown(), skin .. ": (the bags stay open when it closes)")
	P:Show(); M.runTimers(); click(M, P.frame.quick)
	check(main:IsShown() and P.wizard == QS and QS.step == 0, skin .. ": opened again with the bags open: they stay open, and it starts at the first page")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. The steps (seven until 2.0.0-beta10, nine since)
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	local QS = open(n, M, P)
	local f = P.frame
	check(#QS.STEPS == 15 and #STEPS == 15, skin .. ": ten steps")   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth)   -- (by design since 2.0.0-beta31, Shweep: "update quick setup w/ collapsable tabs + travel mode setting": it was nine)   -- (by design since 2.1.0-beta1: twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirteen steps, Auto Size the fourth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	click(M, QS.center.go)   -- Start
	for i, want in ipairs(STEPS) do
		local S = skin .. ", step " .. i .. ": "
		-- (by design since 2.0.0-beta10) the count is in the footer, at its left
		check(QS.step == i and QS.count:IsShown() and QS.count.text == ("Step %d of 15"):format(i) and f.sub.text == "" and QS.count.points[1][1] == "LEFT", S .. "the footer says so: " .. tostring(QS.count.text))   -- (by design since 2.1.0-beta1: twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirteen steps)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
		local t = texts(P)
		-- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth): a step's line can be made for the character (lineFor), as the Helpers step's is
		local itsLine = QS.STEPS[i].lineFor and QS.STEPS[i].lineFor(QS.STEPS[i]) or QS.STEPS[i].line
		-- (by design since 2.1.0-beta1: a line of two sentences may break between them, as a help line does; the words are compared)
		check(title(P) == want.ask and (want.line == nil or (t[1].text.text:gsub("\n", " ")) == want.line) and itsLine == want.line, S .. "its question and its line: " .. title(P))
		check(rows(P) == want.rows, S .. "its rows, in this order: " .. rows(P))
		-- (by design since 2.3.1: a step can have no where-line, Auto Size's)
		check((want.where == nil and #t == (want.line and 1 or 0)) or (t[#t] ~= nil and t[#t].text.text == want.where and #t == (want.line and 2 or 1)),
			S .. "and where to find them later, by the pages' own names: " .. tostring(t[#t] and t[#t].text.text or "(no line)"))
		check(QS.STEPS[i].name == want.name and QS.col.rows[i].name.text == want.name and QS.col.rows[i].here == true and QS.col.rows[i].bar:IsShown(), S .. "it is the one marked in the column: " .. want.name)
		-- the rows sit on one card, between the line and the where-line
		local cards = shown(P, "card")
		local _, rw = rows(P)
		local inside = #cards == 1
		for _, w in ipairs(rw) do if not (inside and top(w) >= top(cards[1]) and top(w) + w:GetHeight() <= top(cards[1]) + cards[1]:GetHeight() + 1 and (w.points[1][4] == 10 or (QS.STEPS[i].beside and w.pool_ == "step" and w.points[1][4] > 10))) then inside = false end end   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the Auto Size step's numbers stand beside its cards, on the same card)
		check(inside and (want.line == nil or top(cards[1]) > top(t[1])) and (want.where == nil or top(t[#t]) >= top(cards[1]) + cards[1]:GetHeight()), S .. "its rows on one card, under the line and above the where-line")
		local own = 0; for _, w in ipairs(rw) do if w.points[1][4] == 10 then own = own + 1 end end
		check(own <= 2 or i == #STEPS or QS.STEPS[i].key == "combat", S .. "no more than two rows of picture cards (the last step's four are a switch, toggles and a row of words)")   -- (by design since 2.4.1: the Combat step's three are switches, not picture cards; that it fits without scrolling is checked below)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the Auto Size step's two rows of cards have their numbers beside them, not under them)
		check(#shown(P, "head") == 0 and #shown(P, "more") == 0 and #shown(P, "pagetitle") == 0 and #shown(P, "caption") == 0, S .. "no heading, no folded card, no page title of Settings")
		-- nothing scrolls: the least room the page has is the Classic skin's, 408 in a window 520 tall (544 of 656 until 2.0.0-beta10)
		check(f.child:GetHeight() <= 520 - 66 - 46, S .. "the step fits the window without scrolling (" .. f.child:GetHeight() .. ")")
		-- (by design since 2.0.0-beta31: ten steps, a tenth of the bar each; it was a ninth)
		check(QS.bar.done == i and QS.bar.fill:IsShown() and math.abs(QS.bar.fill.w - (skin == "classic" and 820 - 62 - 12 or 820 - 24) * i / 15) < 1e-6, S .. "the bar is " .. i .. " tenths full")   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth)   -- (by design since 2.1.0-beta1: twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirteen steps)   -- (by design since 2.3.0-beta5: fifteen steps)   -- (by design since 2.3.0-beta8: the fill across the bar's own width, in Classic from the portrait's right)
		check(buttons(QS) == "Back | Skip Step | Next" and not QS.center:IsShown(), S .. "its buttons: " .. buttons(QS))
		local B = QS.buttons
		-- (by design since 2.0.0-beta11, Shweep: "skip step and back as well": Back and Skip Step are links, either side of a divider, before Next)
		check(B.next.points[1][1] == "RIGHT" and B.next.points[1][2] == f.foot and B.skip.points[1][2] == B.next and QS.sep:IsShown() and QS.sep.points[1][2] == B.skip and B.back.points[1][2] == QS.sep
			and B.next.primary == true and not B.skip.primary and not B.back.primary and B.skip.isLink and B.back.isLink and not B.next.isLink,
			S .. "Back, a divider, Skip Step and Next at the right, Next last and the one button")
		click(M, QS.buttons.next)
		-- (by design since 2.3.1-beta3, Shweep: "quick setup should disable Auto Size if Scalable is selected previously and
		-- pass it by": Window Size is on Scalable as BagSmith comes, so Next passes Auto Size by; the walk still visits it,
		-- by its row in Your Setup, which still opens it)
		if QS.Off(i + 1) then
			check(QS.STEPS[i + 1].key == "autosize" and QS.step == i + 2, S .. "Next passes Auto Size by, Window Size on Scalable (" .. QS.step .. ")")
			local row = QS.col.rows[i + 1]
			row:GetScript("OnClick")(row); M.runTimers()
		end
	end
	-- (by design since 2.0.0-beta31: ten steps; the last page is the eleventh)
	check(QS.step == 16 and (n.errors or 0) == 0, skin .. ": after the last step, the last page; no errors")   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth)   -- (by design since 2.1.0-beta1: twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the fourteenth)   -- (by design since 2.3.0-beta5: fifteen steps)
	-- every picture card of these steps has its drawing
	QS:Go(1); M.runTimers()
	local cards = 0
	for i = 1, 12 do   -- (by design since 2.3.0-beta5: through Collapsible, the twelfth now, with Pinned Sections, Frame Weight and Junk & Unusable's rows)   -- (by design since 2.0.0-beta10: the same fourteen rows, over eight steps where there were six)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: sixteen rows over nine steps, with Auto Size's two)
		QS:Go(i); M.runTimers()
		for _, w in ipairs(shown(P, "pick")) do for _, c in ipairs(w.cards) do if c:IsShown() then cards = cards + 1 end end end
	end
	-- (by design since 2.0.0-beta16: 33 with Tab Type's third card, No Tabs)
	-- (by design since 2.0.0-beta26: 34 with its fourth, Icons and Names)
	check(cards == 48, skin .. ": the first eight steps show 34 picture cards, fourteen kinds: the skeletons (" .. cards .. ")")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: 38 with Auto Size's four, over the first nine steps)   -- (by design since 2.3.0-beta5: fifteen steps)
	local kinds = {}
	for i = 1, 12 do for _, id in ipairs(QS.STEPS[i].rows) do kinds[#kinds + 1] = id end end   -- (by design since 2.3.0-beta5: through Collapsible, the twelfth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the first nine steps)
	local have = 0
	for _, id in ipairs(kinds) do if P.PICTURES[P.ROWS[id].key] then have = have + 1 end end
	check(#kinds == 21 and have == 20, skin .. ": each of those fourteen rows has drawings of its own")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: sixteen, with Auto Height and Auto Width)   -- (by design since 2.3.0-beta5: twenty, with Highlight Pinned Sections, Icon Frame Weight, Dim Junk and Unusable Items)   -- (by design since 2.3.0-beta6, Shweep: "what if Frame Weight and Iconsize was the Item Icons step and then Rarity and Quest was under it?"; "Frame Colors?"): twenty-one rows, Icon Size a number row with no drawings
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
	click(M, QS.center.go)   -- Start
	local r = rowOf(P, "skin")
	click(M, r.cards[skin == "modern" and 2 or 1])
	check(n.db.skin == other and BagSmithDB.profiles.Default.skin == other, skin .. ": a card clicked on step 1 is the setting at once: " .. tostring(n.db.skin))
	check(P.wizard == QS and QS.step == 1 and f:IsShown() and not P.nav:IsShown() and not f.search:IsShown() and QS.col:IsShown() and f.title.text == "BagSmith Quick Setup" and P.classicSpec.title() == "BagSmith Quick Setup",
		skin .. ": the skin changed under it and Quick Setup is still Quick Setup, on the same step")
	check(QS.col.rows[1].value.text == (other == "classic" and "Classic" or "Modern") and rowOf(P, "skin").cards[skin == "modern" and 2 or 1].active == true, skin .. ": the column and the card say the new choice")
	click(M, QS.buttons.next)
	click(M, rowOf(P, "view").cards[2])
	check(n.db.view == "icons" and QS.col.rows[2].value.text == "Icons", skin .. ": step 2: Icons picked, saved, and said in the column")
	QS:Go(15); M.runTimers()   -- (A Few More, the tenth since 2.0.0-beta31) (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth) (by design since 2.1.0-beta1: the twelfth, after Combat)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the thirteenth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	local sell = rowOf(P, "autoSellJunk")
	sell.box:SetChecked(true); click(M, sell.box)
	check(n.db.autoSellJunk == true, skin .. ": step 10: a switch turned on is saved at once")
	local _, t = rows(P)
	local pills = t[3].pills
	local vendors; for _, p in ipairs(pills) do if p:IsShown() and p.label and p.label.text == "Vendors" then vendors = p end end
	local before = n.db.autoOpenVendor
	click(M, vendors)
	check(vendors ~= nil and n.db.autoOpenVendor == (not before), skin .. ": and a round toggle too")
	-- leaving now keeps all of it
	exit(M, P)
	check(not f:IsShown() and P.wizard == nil and n.db.skin == other and n.db.view == "icons" and n.db.autoSellJunk == true and n.db.autoOpenVendor == (not before), skin .. ": the X closes it, and everything picked is kept")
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
	-- (by design since 2.0.0-beta10: "Don't think we need "Exit Quick Setup" since we have close button") skipping a
	-- step is a button; leaving is the window's X
	check(B.skip.label.text == "Skip Step" and B.exit == nil and B.skip.tip == "Leaves this step as it is and goes to the next.", skin .. ": Skip Step says what it does; leaving is the window's X")
	click(M, QS.center.go)   -- Start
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
	check(QS.step == 0 and QS.center.ask.text == "Welcome to BagSmith" and buttons(QS) == "Start | Import a profile code | Reset to defaults", skin .. ": Back from step 1 is the first page")
	click(M, B.back)
	check(QS.step == 0, skin .. ": (and no further)")
	-- the column jumps
	click(M, QS.col.rows[7])   -- (by design since 2.3.0-beta5: Item Icons is the seventh, after Pinned Sections)
	check(QS.step == 7 and title(P) == "How should your icons look?" and QS.col.rows[7].here, skin .. ": a click on a step in the column goes there")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the sixth)
	QS:Go(99); M.runTimers()
	check(QS.step == 16, skin .. ": (a step past the end is the last page)")   -- (by design since 2.0.0-beta31: the eleventh) (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth)   -- (by design since 2.1.0-beta1: twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the fourteenth)   -- (by design since 2.3.0-beta5: fifteen steps)
	-- the last page (by design since 2.0.0-beta10: centered like the first, Done the button that stands out, Open
	-- Settings a link under it, Back alone in the footer)
	local t = lines(QS)
	check(QS.center:IsShown() and QS.center.ask.text == "You're all set" and #t == 1 and t[1].text == DONE and rows(P) == "" and #texts(P) == 0 and #shown(P, "ptitle") == 0, skin .. ": the last page: " .. tostring(QS.center.ask.text))
	check(buttons(QS) == "Done | Open Settings | Back" and B.back.points[1][1] == "RIGHT" and B.back.points[1][2] == f.foot and not QS.center.sep:IsShown() and link(QS, "settings").points[1][1] == "TOP", skin .. ": what there is to press: " .. buttons(QS))
	check(QS.bar.done == 15 and math.abs(QS.bar.fill.w - (skin == "classic" and 820 - 62 - 12 or 820 - 24)) < 1e-6 and f.sub.text == "" and QS.count.text == "", skin .. ": the bar is full")   -- (by design since 2.1.0-beta1: twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirteen steps)   -- (by design since 2.3.0-beta5: fifteen steps)   -- (by design since 2.3.0-beta8: full across the bar's own width)
	local noneHere = true
	for _, b in ipairs(QS.col.rows) do if b.here then noneHere = false end end
	check(noneHere, skin .. ": no step is in hand")
	click(M, B.back)
	check(QS.step == 15, skin .. ": Back from the last page is the last step")   -- (by design since 2.0.0-beta31: ten steps) (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth)   -- (by design since 2.1.0-beta1: twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the thirteenth)   -- (by design since 2.3.0-beta5: fifteen steps)
	click(M, B.next); click(M, QS.center.go)
	check(not f:IsShown() and P.wizard == nil, skin .. ": Done closes it")
	-- opened again, it starts clean: the first page, and no step marked from the last time
	P:Show(); M.runTimers(); click(M, f.quick)
	local marks = 0
	for _, b in ipairs(QS.col.rows) do if b.picked or b.mark:IsShown() or b.here then marks = marks + 1 end end
	check(QS.step == 0 and marks == 0 and next(QS.picked) == nil, skin .. ": opened again it starts over: no step marked from the last time")
	exit(M, P)
	-- Open Settings
	P:Show(); M.runTimers(); click(M, f.quick); QS:Go(#QS.STEPS + 1); M.runTimers()   -- (the last page: by design since 2.0.0-beta31 the eleventh; it was the tenth)
	click(M, link(QS, "settings"))
	check(f:IsShown() and P.wizard == nil and P.nav:IsShown() and f.title.text == "BagSmith Settings" and f.sub.text == "Profile: Default" and #shown(P, "pagetitle") == 1, skin .. ": Open Settings: the same window is Settings again")
	-- Esc, and the window's X
	click(M, f.quick); click(M, QS.center.go)
	f:Hide(); M.runTimers()
	check(P.wizard == nil and not f:IsShown(), skin .. ": Esc closes it (the window hidden directly): Quick Setup has ended")
	P:Show(); M.runTimers()
	check(P.wizard == nil and P.nav:IsShown() and f.search:IsShown() and f.about:IsShown() and not QS.col:IsShown() and not QS.bar:IsShown() and not QS.center:IsShown() and not QS.count:IsShown() and buttons(QS) == ""
		and f.title.text == "BagSmith Settings" and f:GetWidth() == 757 and f:GetHeight() == 656, skin .. ": opened next, the window is Settings, at Settings' size")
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
	click(M, link(QS, "import"))
	local share = n.Popups.share
	check(share and share:IsShown() and share.title.text == "Import Profile" and type(n.ShareWindowImported) == "function" and P.wizard == QS, skin .. ": the link opens the import box Settings has, with Quick Setup still open")
	share.edit:SetText(code); share.name:SetText("From A Friend")
	local said = #M.log
	click(M, share.ok)
	check(BagSmithDB.profiles["From A Friend"] ~= nil and n.profileName == "From A Friend" and n.db.view == "icons", skin .. ": the code imported is the profile in use: " .. tostring(n.profileName))
	local line = tostring(M.log[#M.log])
	check(#M.log == said + 1 and line:find("Imported the profile \"From A Friend\" and switched to it.", 1, true) ~= nil, skin .. ": and chat says so: " .. line)
	local t = lines(QS)
	local xr, xg, xb = n.Skins:Color("text")
	-- (by design since 2.0.0-beta31: ten steps; the last page is the eleventh)
	check(P.wizard == QS and QS.step == 16 and QS.center.ask.text == "You're all set" and #t == 2 and t[1].text == "You're using your imported profile, From A Friend." and same(t[1].textColor, xr, xg, xb) and t[2].text == DONE,   -- (by design since 2.1.0-beta1: twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta1: the plain-words pass, batch 9 #2)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the fourteenth)
		skin .. ": Quick Setup ends on its last page, naming the profile")
	check(n.ShareWindowImported == nil and not share:IsShown(), skin .. ": (asked for once: the hand-over is gone)")
	click(M, QS.center.go)   -- Done
	-- from Settings the import is as it was: a profile made, not switched to
	P:Show(); M.runTimers()
	n.ShareWindow("import")
	share.edit:SetText(code); share.name:SetText("Another")
	said = #M.log
	click(M, share.ok)
	check(BagSmithDB.profiles.Another ~= nil and n.profileName == "From A Friend" and tostring(M.log[#M.log]):find("Imported the profile \"Another\". Assign it in Settings > Profile to use it.", 1, true) ~= nil and #M.log == said + 1,
		skin .. ": from Settings an import makes the profile and says where to assign it, as before")
	-- the hand-over does not outlive Quick Setup, nor a box opened again from elsewhere
	click(M, f.quick); click(M, link(QS, "import"))
	check(type(n.ShareWindowImported) == "function", skin .. ": (setup) the box opened from Quick Setup again")
	exit(M, P)
	check(n.ShareWindowImported == nil, skin .. ": Quick Setup closed with the box open: an import made now is an ordinary one")
	share.edit:SetText(code); share.name:SetText("Third")
	click(M, share.ok)
	check(BagSmithDB.profiles.Third ~= nil and n.profileName == "From A Friend", skin .. ": (it makes the profile and switches to nothing)")
	P:Show(); M.runTimers(); click(M, f.quick); click(M, link(QS, "import"))
	n.ShareWindow("import")
	check(n.ShareWindowImported == nil, skin .. ": the box opened again from elsewhere starts afresh")
	-- a bad code changes nothing
	click(M, link(QS, "import"))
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
	check(QS.col.rows[2].value.text == "Icons" and QS.col.rows[5].value.text == "By Bag" and QS.col.rows[6].value.text == "Off", skin .. ": (setup) someone with settings of their own sees them in the column: " .. column(QS))   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Sections and Item Icons the fifth and sixth)
	check(link(QS, "reset").label.text == "Reset to defaults", skin .. ": (by design since 2.0.0-beta10: a link under Start, in a sentence's capitals)")
	click(M, link(QS, "reset"))
	local confirm = n.Popups.confirm
	check(confirm and confirm:IsShown() and confirm.text.text == "Reset the \"Default\" profile to defaults?\nThis cannot be undone.", skin .. ": Reset to Defaults asks first, with its warning: " .. tostring(confirm and confirm.text.text))
	check(n.db.view == "icons", skin .. ": nothing is reset until Yes")
	click(M, confirm.no)
	check(n.db.view == "icons" and n.db.grp == "bag" and P.wizard == QS, skin .. ": Cancel leaves everything")
	click(M, link(QS, "reset"))
	click(M, confirm.yes)
	check(n.db.view == "list" and n.db.grp == "type" and n.db.border == "all", skin .. ": Yes puts the profile back as BagSmith came")
	check(P.wizard == QS and QS.step == 0 and P.frame:IsShown() and QS.col.rows[2].value.text == "List" and QS.col.rows[5].value.text == "By Section" and QS.col.rows[8].value.text == "All", skin .. ": Quick Setup carries on, its column showing the defaults: " .. column(QS))   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Sections and Item Icons the fifth and sixth)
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
	local t = lines(QS)
	check(QS.center.ask.text == "Welcome to BagSmith" and #t == 2 and t[1].text == WELCOME1 and t[2].text == WELCOME2, "someone new is not told they have used BagSmith before")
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
	-- (by design since 2.0.0-beta11: the first page is the same for everyone; that they are not new still shows in QS.new)
	check(#lines(QS2) == 2 and lines(QS2)[2].text == WELCOME2 and QS2.new == false and QS2.opened == "hand", "opened by hand then, the first page is the same two lines")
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
	-- (by design since 2.0.0-beta10: what waits is the opening itself, as coming back after a reload waits the same way)
	check(P.wizard == nil and BagSmithDB.quickOffered == false and type(QS.afterCombat) == "function", "a first login in combat: Quick Setup waits, and is not yet marked as offered")
	M.combat = false
	M.fire("PLAYER_REGEN_ENABLED"); M.runTimers()
	check(P.wizard == QS and P.frame:IsShown() and BagSmithDB.quickOffered == true and QS.afterCombat == nil, "it opens when the fight ends")
	exit(M, P)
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
	check(P.wizard == QS and QS.new == true and #lines(QS) == 2, "(Quick Setup opens by hand there all the same, for someone new)")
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
	check(anchors() ~= before and f.headShade.points[2][4] == 36 + 235 and f.headShade.fade.points[1][3] == "TOPLEFT" and f:GetWidth() == 820 and f:GetHeight() == 520, skin .. ": (in Quick Setup the page and the header's shadow are laid out its way, in its own shape)")
	-- a link to a place in Settings
	QS:Go(3); M.runTimers()
	local ok, y = P:Open("icons", "Marks")
	M.runTimers()
	-- (by design since 2.3.0-beta4: Marks is on Corners & Marks, under Item Icons, and a link that names it lands there)
	check(ok and P.wizard == nil and P.page == "iconcorners" and f:IsShown() and P.nav:IsShown() and f.search:IsShown() and anchors() == before and f.title.text == "BagSmith Settings" and f:GetWidth() == 757 and f:GetHeight() == 656,
		skin .. ": a link into Settings ends Quick Setup and lands on its page, the window as it was, its size too")
	check(not QS.col:IsShown() and not QS.bar:IsShown() and not QS.center:IsShown() and not QS.count:IsShown() and buttons(QS) == "" and f.about:IsShown() and f.whatsNew:IsShown() and f.version:IsShown() and f.sub.text == "Profile: Default", skin .. ": nothing of Quick Setup is left showing")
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
	check(P.query == nil and f.search.text == "" and QS.center:IsShown() and QS.center.ask.text == "Welcome to BagSmith", skin .. ": Quick Setup opened over a search: the search ends")
	exit(M, P)
	-- a setting changed from elsewhere redraws the step in hand
	P:Show(); M.runTimers(); click(M, f.quick); QS:Go(5); M.runTimers()   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Sections is the fifth)
	n:Set("grp", "bag"); M.runTimers()
	check(P.wizard == QS and QS.step == 5 and QS.col.rows[5].value.text == "By Bag" and rowOf(P, "grp").cards[3].active == true, skin .. ": a setting changed under it shows in the step and the column at once")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Sections the fifth)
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
	-- (by design since 2.0.0-beta10: Quick Setup's window is 820 wide, so that is the width the game would report)
	rect(bags, 900, 1400, 100); rect(f, 600, 1420, 200)
	click(M, f.quick)
	local p = f.points[1]
	check(QS.movedBeside == true and #f.points == 1 and p[1] == "BOTTOMLEFT" and p[2] == UIParent and p[3] == "BOTTOMLEFT" and p[4] == 900 - 12 - 820 and p[5] == 200, "the windows would overlap: Quick Setup stands to the left of the bags, 12 apart, at the height it had")
	check(n.db.settingsPoint[1] == "CENTER" and n.db.settingsPoint[4] == 0, "the place Settings is saved at is untouched")
	exit(M, P)
	P:Show(); M.runTimers()
	check(QS.movedBeside == nil and f.points[1][1] == "CENTER" and f.points[1][4] == 0 and f.points[1][5] == 40, "closed, the window is back where Settings lives")
	-- a link into Settings while it stands beside the bags: the window stays open, and goes back where Settings lives
	rect(bags, 900, 1400, 100); rect(f, 600, 1420, 200)
	click(M, f.quick)
	check(QS.movedBeside == true and f.points[1][1] == "BOTTOMLEFT", "(setup) beside the bags again")
	P:Open("icons"); M.runTimers()
	check(P.wizard == nil and f:IsShown() and QS.movedBeside == nil and #f.points == 1 and f.points[1][1] == "CENTER" and f.points[1][4] == 0 and f.points[1][5] == 40, "Settings asked for with the window still open: it is back at its own place at once")
	-- already side by side: left alone
	rect(bags, 1500, 1900, 100); rect(f, 600, 1420, 200)
	click(M, f.quick)
	check(QS.movedBeside == nil and f.points[1][1] == "CENTER", "already side by side: nothing moves")
	exit(M, P); P:Show(); M.runTimers()
	-- no room to the left of the bags: left alone
	rect(bags, 300, 800, 100); rect(f, 200, 1020, 200)
	click(M, f.quick)
	check(QS.movedBeside == true and f.points[1][1] == "BOTTOMLEFT" and f.points[1][4] == 8, "no room to the left of the bags: Quick Setup at the screen's left edge")   -- (by design since 2.5.0-beta20, Shweep on a handheld: "could they be more separated left and right?"; it was left alone)
	exit(M, P); P:Show(); M.runTimers()
	-- the bags drawn at half size (BagSmith's Scale): their place is read in the screen's units, not their own
	rect(bags, 1800, 2800, 200); rect(f, 600, 1420, 200)
	bags.GetEffectiveScale = function() return 0.5 end
	click(M, f.quick)
	check(QS.movedBeside == true and f.points[1][4] == 900 - 12 - 820, "bags at half scale: Quick Setup stands left of where they really are on the screen (" .. tostring(f.points[1][4]) .. ")")
	exit(M, P); P:Show(); M.runTimers()
	bags.GetEffectiveScale = function() return 1 end
	-- a client that cannot say where a window is: nothing moves, nothing breaks
	rect(bags, nil, nil, nil); rect(f, 600, 1420, 200)
	click(M, f.quick)
	check(QS.movedBeside == nil and P.wizard == QS and (n.errors or 0) == 0, "where a window's place cannot be read, nothing moves and nothing breaks")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 11. The changelog and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 1.12.3 was published, 30 Nov: its section follows 2.0.0's; this read up to 1.12.2's heading, and before that 1.12.1's)   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = top:gsub("\n  ", " ")
	-- (by design since 2.0.0-beta10: nine steps, and the plainer words its pages got)
	-- (by design since 2.0.0-beta31: ten, with Collapsible Tabs' step)
	-- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven, with the Helpers step)
	check(flat:find("\n- Quick Setup: eleven short steps to set up your bags, each with a small drawing of what it does. It opens by itself the first time you install BagSmith, and anytime from the top of Settings. Your bags open beside it, so you see each change as you make it. Close it whenever you want: what you picked is kept.\n", 1, true),
		"New: Quick Setup")
	local newAt, calm = flat:find("\n- Quick Setup:", 1, true), flat:find("\n- Picture cards:", 1, true)
	check(newAt and calm and newAt < calm and flat:find("\n- Settings has a new look.", 1, true) < newAt, "it stands second under New, after the new look")
	local entries, long, dash = 0, false, false
	for _ in ("\n" .. top):gmatch("\n%- ") do entries = entries + 1 end
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 120 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	-- (by design since 2.0.0-beta10: two more under Changed, tabs for sheets and the Reagent Bag Slot)
	-- (by design since 2.0.0-beta12: one more under New, the bag sorting choices)
	-- (by design since 2.0.0-beta14: one more under Changed, menus showing what kind of choice a row is: 26, twelve changed)
	-- (by design since 2.0.0-beta16: one more under New, No Tabs, and one more under Fixed, Full-Width Pinned in All: 28, thirteen new, three fixed)
	-- (by design since 2.0.0-beta17: one more under New, the restart reminder: 29 entries, fourteen new. The section also
	-- opens with a Heads up list of three lines, Shweep: "the idea is a good idea to add to our 2.0 notes", which a count
	-- of every "- " line takes in: 32 lines)
	-- (by design since 2.0.0-beta18: two more under Changed, the Sections choice All called Combined and the icon buttons for
	-- Merge Stacks and List / Icons, and a fourth Heads up line, the rename: 31 entries, fourteen changed; 35 "- " lines)
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry, the beta23 re-audit's BS23-03: 32 entries, four fixed; 36 "- " lines)
	-- (by design since 2.0.0-beta26: a fifth Heads up line, the new look of tabs with names; 37 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: 36 entries, sixteen new, sixteen changed; 41 "- " lines)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time: 41 entries, twenty-one new; 46 "- " lines)
	check(entries == 46 and not long and not dash, "twenty-one new, sixteen changed, four fixed, under five Heads up lines; no long line, no dashes (" .. entries .. ")")
	local toc = slurp("BagSmith/BagSmith.toc")
	local beta = tonumber(toc:match("## Version: 2%.0%.0%-beta(%d+)\n"))
	local final = toc:find("## Version: 2%.0%.%d+\n") ~= nil or toc:find("## Version: [3-9]%.") ~= nil or toc:find("## Version: 2%.[1-9]") ~= nil
	check((beta and beta >= 9) or final, "the TOC is at 2.0.0-beta9 or later (the exact version is pinned in tests/run.lua)")
	check(toc:find("\nFrames\\SettingsPanel.lua\r?\nFrames\\QuickSetup.lua\r?\n") ~= nil, "Quick Setup's file loads right after Settings'")
	-- its own words: no dash, no tired phrases, and none of them empty
	local src = slurp("BagSmith/Frames/QuickSetup.lua")
	check(not src:find("\226\128\148") and not src:find("\226\128\147"), "no em or en dash in Quick Setup's file")
end
