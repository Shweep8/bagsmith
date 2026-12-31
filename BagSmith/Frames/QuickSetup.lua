local ADDON, ns = ...
ns.filesRead = ns.filesRead or {}; ns.filesRead["Frames/QuickSetup.lua"] = true   -- (2.0.0-beta17) this file was read: Core/Init.lua's load check
local L = ns.L
-- (2.0.0-beta9) Quick Setup: a few quick picks for someone new, and for anyone who wants to run through the main
-- choices again. It runs in the Settings window, in that window's place and skin: the page list, the search and
-- the footer's buttons step aside, the left 70% shows one step at a time, and the right 30% is Your Setup, the
-- list of steps with what each is set to.
--
-- Shweep's brief (30 Nov): "includes a majority of the skeletons if not all of them, it has a progress bar of
-- sorts, so it doesn't feel endless, and that you can skip out of it at any time and keep what you did so far";
-- "an optional place (maybe a link in a corner) to upload a profile and as such skip past onboarding"; "loading it
-- should default to what you already have configured if you are not new to it"; "the first page should have a
-- reset to defaults ... w/ a warning of course"; "Layout A"; "want to differentiate skipping to next step and
-- skipping out of onboarding"; "All the words used need to be player friendly ... and match what's in settings
-- always now and in future".
--
-- How it keeps those:
--   * Every pick is saved the moment it is clicked, as in Settings: a step's rows ARE Settings' rows (Panel.ROWS,
--     drawn by Panel:Row), with the same names, choices, help and drawings. Nothing is applied at the end, so
--     leaving at any point keeps what was picked.
--   * A step is one entry of QS.STEPS: its name, its question, one line, and the ids of its rows. Adding a setting
--     later is one id here (and its row in Panel.ROWS if it is not there yet).
--   * The demo is the player's own bags, opened beside the window.
--
-- (2.0.0-beta10) The second pass, on Shweep's look at beta9 (30 Nov): "it feel really tall, especially since the
-- first screen is so blank ... usually these kinds of screens are more wide than tall"; "the wording sounds VERY ai
-- and not human friendly"; "Don't think we need "Exit Quick Setup" since we have close button"; ""have a profile
-- code? import it" and "reset to defaults" maybe should just be bold blue/silver color links? basically Start button
-- needs to stand out"; ""A few more" seems off centered since ones above it are two lines"; "7 quick steps feels like
-- an after thought at the top"; of the three lesser picks a shorter window had no room for, "don't want to remove
-- those"; "don't need "seven quick steps, about a minute""; and, asked whether a reload of the interface should bring
-- Quick Setup back where it was, "yes".
--   * The window takes a shape of its own while Quick Setup runs (QS.WIN_W by QS.WIN_H: wider than Settings and a
--     good deal shorter), and Settings' own when it ends.
--   * Nine steps, none taller than two rows of picture cards. (2.0.0-beta31: ten, Collapsible Tabs' own; 2.0.0-beta35:
--     eleven, Helpers; 2.1.0-beta1: twelve, Combat; 2.3.0-beta2: thirteen, Auto Size.)
--   * The first and the last page are a few centered lines, one button that stands out, and plain links under it.
--   * No Exit button: the X closes it. The count ("Step 2 of 9") sits in the footer beside the buttons that move
--     you along, and nothing sits beside the title.
--   * Your Setup is one line a step: its name at the left, what it is set to at the right.
--   * A reload of the interface brings it back on the step it was on (QS:Keep, QS.Resume).
--
-- (2.0.0-beta11) On his look at beta10 in the game (30 Nov): the first page's lines ("simplify that to something more
-- like Your bags have been opened so you can preview your choices in this setup. - we can get rid of the already
-- setup language, that's implied"), the last page's line ("remove the part about quick setup on done page or simplify
-- it to something like "you can return to Quick Setup anytime from settings. ""), and what is a button and what a
-- link ("reload interface should be a blue/silver link inside setup" / "skip step and back as well"): on a step Next
-- is the only button.
--
-- (2.0.0-beta35) On Shweep's question whether Quick Setup and the enchanter offer compete for someone new (they did: the
-- bags Quick Setup opens set the offer off, over it) and "Should we add DE Helper and Loot Helper to Setup (Skip DE
-- Helper in quick setup if you don't have enchanting)": a Helpers step before A Few More, with Settings' own switches,
-- the Disenchant Helper's only for a character with Enchanting and Soul Shards to Keep only for a warlock (step.only).
-- Next there with the Disenchant Helper off answers its offer on this character (QS.AnswerOffer). The offer and What's
-- New wait while Quick Setup is open (QS:IsOpen), and the last page names the addons BagSmith is working with.
--
-- (2.0.0-beta36) The audit of beta35 ("keep in beta"), Shweep's picks: BS35-01, Next answered the offer for a switch the
-- player never saw (a character that learned Enchanting with the step open): the answer now goes by the rows drawn
-- (QS.drawn), the step is drawn again when the character's spells change, and the step's line says what leaving it off
-- means, with his addition, that it can be turned on in Settings anytime. BS35-02, the reload record kept step numbers,
-- which moved when Helpers came in: it keeps each step's key now (step.key), and a record in the old numbered shape
-- brings Quick Setup back on its first page. BS35-03, a What's New that had opened by itself stayed beside Quick
-- Setup opened by hand: Quick Setup puts it away, unread, as it does the enchanter offer.
local Panel = ns.SettingsPanel
local Skins = ns.Skins
local QS = {}
ns.QuickSetup = QS

QS.TITLE = L["BagSmith Quick Setup"]
-- (2.0.0-beta10) its own shape: Settings is 757 by 656. The page keeps Settings' width (the rows are Settings' own),
-- so the extra width is all Your Setup's.
QS.WIN_W, QS.WIN_H = 820, 520
QS.SETUP_W = 235   -- the Your Setup column (172 until 2.0.0-beta10: one line a step needs the room)
QS.BAR_H = 3
QS.ROW_H = 26      -- a step's line in Your Setup
QS.SUB_IN = 20     -- (2.0.0-beta31) how far a step under another sits in, in Your Setup (beta32: 20, was 16)
-- (2.0.0-beta32, Shweep on beta31: "the indent lines seem not aligned well") the guide: one line from under the name of
-- the step they belong to (x 23, under its first letter) on through to the last one's middle, and a tick to each that
-- ends 6 before its name. It hung at x 12, from the middle of the step mark, so with no marks yet (the first page) it
-- hung from nothing, 8 left of the name, and each row drew its own piece, broken between one and the next.
QS.GUIDE_X, QS.TICK_W = 23, 11
QS.CENTER_W = 430  -- how wide the first and last page's lines run before they wrap
QS.GO_W, QS.GO_H = 170, 32   -- the first and last page's one button

-- The steps. key (2.0.0-beta36): the step's name in the record a reload of the interface keeps (QS:Keep), which a step
-- keeps when others come in before it; never shown. name: the step in the Your Setup column. ask and line: its question and the one line under it (a step
-- whose rows say it all has no line). rows: Settings' rows, by their ids in Panel.ROWS. says: the row whose choice
-- the column shows beside the step's name.
-- (2.0.0-beta10) nine (seven until then), so no step is taller than two rows of picture cards: Tab Position and
-- Finishing Touches are new, and take the rows that made Sections, Item Icons and Tabs three rows tall.
-- (2.5.0-beta12) Every step, those shown only sometimes too (hide: Place Your Bags, with the Controller UI on); QS.STEPS is
-- the ones there now (QS.RefreshSteps), so a step's number is its place among them.
QS.ALL_STEPS = {
	{ name = L["Skin"], key = "skin", ask = L["Pick a look"], line = L["Modern is flat. Classic looks like the game's own windows."],
		rows = { "skin" }, says = { "skin" } },
	-- (2.0.1-beta1, Shweep's pick A) View and Sections set the bank too (SettingsPanel.lua, QS_BANK), and their lines say so
	{ name = L["View"], key = "view", ask = L["List or icons?"], line = L["Your bags and bank both open this way. You can switch either one anytime at the top of its window."],
		rows = { "view", "iconLayout" }, says = { "view" } },
	{ name = L["Windows"], key = "windows", ask = L["How big?"],
		rows = { "sizeMode", "side" }, says = { "sizeMode" } },
	-- (2.3.0-beta2, the maintainer's design, settled 5 Dec: "B but fix wording a bit", then "perfect") Auto Size, under
	-- Windows as Position and Collapsible are under Tabs: Auto Height and Auto Width as Off and On cards, Settings' own
	-- numbers beside them (beside: drawn by Panel:RowBeside, behind a soft rule; "I do wan these width and height settings
	-- also in Quick Setup"). With Window Size on Scalable the rows are greyed, saying why. tell: what Your Setup says.
	{ name = L["Auto Size"], key = "autosize", sub = true, ask = L["Grow with your items?"],
		rows = { "autoHeight", "autoWidth" }, beside = { autoHeight = { "maxH" }, autoWidth = { "iconsAcross", "maxW" } },
		-- (2.3.1-beta3) no "Find these later" line: Windows, the step above it, says the same, and Auto Height's tradeoff in red
		-- (Panel.HeightHelp) needs the room
		noWhere = true,
		-- (2.3.1-beta3, Shweep: "quick setup should disable Auto Size if Scalable is selected previously and pass it by")
		-- with Window Size on Scalable, Next, Back and Skip Step pass it by and Your Setup shows it greyed (QS.Off); its
		-- row still opens it, where its greyed cards say why
		off = function() return (ns.db or {}).sizeMode ~= "auto" end,
		tell = function()
			local db = ns.db or {}
			if db.sizeMode ~= "auto" then return "" end   -- (greyed: nothing said, as a greyed choice says nothing)
			if db.autoHeight and db.autoWidth then return QS.TELL.autoBoth end
			return (db.autoHeight and QS.TELL.autoHeight) or (db.autoWidth and QS.TELL.autoWidth) or QS.TELL.off
		end },
	-- (2.5.0-beta12, Shweep on the mockup: "can we make sure this is handled in Quick Setup too for Controller players fresh
	-- downloading", then "add it to beta12 and build") Place Your Bags, under Windows: shown only with the Controller UI on
	-- (hide), so a fresh install with a controller meets it on its first run; mouse players never see it (they drag the
	-- title and the corner) and its place in the count and the bar isn't there for them. No Settings rows: a button that
	-- starts Move & Size on the bags (the controller stays here; A or B brings it back, the line under it updated).
	{ name = L["Place Your Bags"], key = "place", sub = true, ask = L["Where do your bags go?"], kicker = L["WITH A GAMEPAD"],   -- (2.5.0-beta28: Gamepad, his word)
		line = L["Move and size your bags right on your screen. You can do this again anytime from More Actions on the bags' toolbar, or Settings > Windows."],
		rows = {}, noWhere = true,
		hide = function() local c = ns.Controller; return not (c and c.On and c:On()) end,
		draw = function(P) QS.DrawPlace(P) end,
		tell = function() return QS.PlaceWhere(true) or "" end },
	-- (2.5.0-beta28, Shweep: "ideally this is quick setup if using a controller, with the other controller only setting", then
	-- "call it Gamepad Setup in Quick Setup") Gamepad Setup, right after Place Your Bags and like it shown only with the
	-- Controller UI on: Wrap Around at the Edges and Wrap Around To (Settings > Windows > Gamepad), as picture cards
	{ name = L["Gamepad Setup"], key = "gamepad", sub = true, ask = L["What happens at the edge of your bags?"], kicker = L["WITH A GAMEPAD"],
		line = L["At the far end of a row, with nothing more that way, your gamepad can go round to the other end, or out to your tabs at the side."],
		rows = { "ctlWrap", "ctlWrapTo" },
		hide = function() local c = ns.Controller; return not (c and c.On and c:On()) end,
		tell = function()
			local db = ns.db or {}
			if db.ctlWrap == false then return QS.TELL.wrapOff end
			if db.ctlWrapTo == "tabs" and Panel.WrapToWhy(db) == nil then return QS.TELL.wrapTabs end
			return QS.TELL.wrapBags
		end },
	{ name = L["Sections"], key = "sections", ask = L["Group your items?"], line = L["By type, by bag, or not at all. Your bags and bank both open this way."],
		rows = { "grp", "reagent" }, says = { "grp" } },
	-- (2.3.0-beta5, Shweep: "update finishing touches too as it is kinda odd what it is called and where it is in the order
	-- of Quick Setup") Finishing Touches' two rows each go under the step they belong to: Highlight Pinned Sections under
	-- Sections, Icon Frame Weight under Item Icons. Neither fits on its step's page as a third picture row, so each is a
	-- step of its own under it, as Auto Size is under Windows.
	{ name = L["Pinned Sections"], key = "pinned", sub = true, ask = L["Highlight your pinned sections?"],
		rows = { "pinnedHighlight" }, says = { "pinnedHighlight" } },
	-- (2.3.0-beta6, Shweep: "what if Frame Weight and Iconsize was the Item Icons step and then Rarity and Quest was under
	-- it?"; of the name, "Frame Colors?") Item Icons is how every icon looks: Icon Size, then Icon Frame Weight, Settings'
	-- own rows. Under it, Frame Colors (Rarity Frames and Quest Item Frame, with the question and line Item Icons had),
	-- then Junk & Unusable. Frame Weight's own step, beta5's, is gone. tell: the size and the weight.
	{ name = L["Item Icons"], key = "icons", ask = L["How should your icons look?"],
		rows = { "iconSize", "borderWeight" },
		tell = function() return L["Size %d, %s"]:format(tonumber((ns.db or {}).iconSize) or 37, Panel.RowValue("borderWeight") or L["Normal"]) end },
	{ name = L["Frame Colors"], key = "colors", sub = true, ask = L["Frames on your icons?"], line = L["They show an item's rarity at a glance."],
		rows = { "border", "questFrame" }, says = { "border" } },
	{ name = L["Junk & Unusable"], key = "junk", sub = true, ask = L["Spot junk and what you can't use?"],
		rows = { "dimJunk", "unusableOverlay" }, beside = { unusableOverlay = { "unusableOverlayOpacity" } },
		tell = function() return Panel.JunkLine(ns.db or {}) end },
	-- (2.0.0-beta16) Tab Type has a third choice, No Tabs: the question names it
	-- (2.0.0-beta26) and a fourth, Icons and Names: a question for four choices (it was "Names, icons or no tabs?")
	{ name = L["Tabs"], key = "tabs", ask = L["How should your tabs look?"],
		rows = { "tabStyle" }, says = { "tabStyle" } },
	-- (2.0.0-beta26) the column says where and how: "Left, outside" (Tab Placement applies on every side now)
	-- (2.0.0-beta31, Shweep: "wonder if we should show the two secondary tab steps in onboarding slightly indented under
	-- the first") sub: under Tabs in Your Setup, one step in, named without the word Tabs ("prefer collapsible from
	-- folding")
	{ name = L["Position"], key = "position", sub = true, ask = L["Where do your tabs go?"],
		rows = { "tabPosition", "tabBottom" }, says = { "tabPosition", "tabBottom" }, short = { tabBottom = true } },
	-- (2.0.0-beta31, Shweep: "we need to update quick setup w/ collapsable tabs + travel mode setting") Collapsible Tabs
	-- and Hide Tabs in Travel Mode, Settings' own rows. With the tabs inside the window Collapsible Tabs is greyed, its
	-- reason in view under it ("still think a player should be aware"); with No Tabs both are, as Position's are.
	-- (No line of its own: Collapsible Tabs' help right under it says what the handle does, and two rows of cards with
	-- their help fill the room a step has.)
	{ name = L["Collapsible"], key = "collapsible", sub = true, ask = L["Collapse your tabs?"],
		rows = { "tabsCollapsible", "tabsTravelHide" }, says = { "tabsCollapsible", "tabsTravelHide" }, travel = true },
	-- (2.0.1-beta1, Shweep: "we should update Quick Setup w/ Combat Fading and Clicks in Combat so players are not surprised
	-- if they don't want either of those") both are on to start, as ever; this asks. Settings' own rows (Panel.ROWS).
	{ name = L["Combat"], key = "combat", ask = L["What happens in combat?"],
		-- (2.3.0-beta5) the bags work fully in combat with the second off, and the line says so
		line = L["Your windows fade in combat, and clicks on them go to the game so you don't use an item by accident. Turn off Prevent Accidental Clicks in Combat to use your bags fully in combat."],
		-- (2.4.1, Shweep: "and that should be in Quick Setup") and Brighten on Mouseover for combat; the click lock works on
		-- its own now, faded or not, so the summary says so for solid windows too
		rows = { "combatFade", "combatLock", "combatHover" },
		tell = function()
			local db = ns.db or {}
			if not db.combatFade then return db.combatLock and QS.TELL.solidLock or QS.TELL.solid end
			if db.combatHover then return db.combatLock and QS.TELL.fadeHoverLock or QS.TELL.fadeHover end
			return db.combatLock and QS.TELL.fadeLock or QS.TELL.fade
		end },
	-- (2.0.0-beta35) the two Helpers, and a warlock's shards (which the Loot Helper can clear). only: a row shown only
	-- where QS.ONLY says so. lineFor: its line, what each helper shown does, in its page's opening words (the rows are
	-- Settings' own, word for word). offer: Next here answers the Disenchant Helper's offer. tell: what Your Setup says.
	{ name = L["Helpers"], key = "helpers", ask = L["Want a helping hand?"],
		rows = { "makeRoom", "shardKeep", "deEnabled" }, only = { shardKeep = "warlock", deEnabled = "enchanter" }, offer = true,
		lineFor = function(step)
			local t = { QS.HELPERS.loot }
			if QS.Shows(step, "shardKeep") then t[#t + 1] = QS.HELPERS.shards end
			if QS.Shows(step, "deEnabled") then t[#t + 1] = QS.HELPERS.de; t[#t + 1] = QS.HELPERS.deOff end
			return table.concat(t, " ")
		end,
		tell = function(step)
			local t = {}
			if ns.db and ns.db.makeRoom then t[#t + 1] = QS.TELL.loot end
			if ns.db and ns.db.deEnabled and QS.Shows(step, "deEnabled") then t[#t + 1] = QS.TELL.de end
			return #t > 0 and table.concat(t, ", ") or QS.TELL.off
		end },
	{ name = L["A Few More"], key = "more", ask = L["A few extras"],
		rows = { "sort", "autoSellJunk", "openAt", "minimap" } },
}
QS.STEPS = {}
-- (filled at the end of this file, once QS.IndexOf is there: QS.RefreshSteps)
QS.WELCOME = {
	ask = L["Welcome to BagSmith"],
	-- (2.0.0-beta11) his second line, without "in this setup" so it stays on one line. The line that told someone who
	-- has used BagSmith before that each step shows what they have ("Already set up? ...") is gone: "that's implied".
	lines = {
		L["Let's set up your bags."],
		L["Your bags have been opened so you can preview your choices."],
	},
}
QS.DONE = {
	ask = L["You're all set"],
	line = L["You can return to Quick Setup anytime from Settings."],   -- (2.0.0-beta11) his words
	-- (2.3.0-beta1, the plain-words pass, batch 9 #2)
	imported = L["You're using your imported profile, %s."],
	working = L["BagSmith is working with %s."],   -- (2.0.0-beta35) the addons it found (QS.WorkingWith)
}
-- (2.0.0-beta35) the Helpers step: who sees a row (step.only), and what Your Setup says of it
QS.ONLY = {
	enchanter = function() local DE = ns.Disenchant; return DE and DE.Known and DE:Known() and true or false end,
	warlock = function() local MR = ns.MakeRoom; return MR and MR.IsWarlock and MR:IsWarlock() and true or false end,
}
QS.TELL = { loot = L["Loot"], de = L["Disenchant"], off = L["Off"],
	-- (2.0.1-beta1) the Combat step's
	fadeLock = L["Fades, clicks go to the game"], fade = L["Fades"], solid = L["Stays solid"],
	-- (2.4.1) the click lock on its own, and Brighten on Mouseover in combat; short enough for the column beside the
	-- step's name, as "Fades, clicks go to the game" is (a longer one is cut off with "...")
	solidLock = L["Solid, clicks go to the game"], fadeHover = L["Fades, brightens on mouseover"],
	fadeHoverLock = L["Fades, brightens, no clicks"],
	-- (2.3.0-beta2) the Auto Size step's: which of the two grow
	autoBoth = L["Height and width"], autoHeight = L["Height"], autoWidth = L["Width"],
	-- (2.5.0-beta28) the Gamepad Setup step's
	wrapBags = L["Within your bags"], wrapTabs = L["To your tabs"], wrapOff = L["Stops at the edge"] }
-- the Helpers step's line, a sentence for each helper it shows
QS.HELPERS = {
	loot = L["When your bags are too full for your loot, the Loot Helper shows ways to make room, then picks up the rest."],
	shards = L["It can clear Soul Shards too, and always leaves you the number you keep."],
	-- (2.3.0-beta1, the plain-words pass, batch 6 #3)
	de = L["The Disenchant Helper lists the gear in your bags you could disenchant and takes you through it one click at a time."],
	-- (2.0.0-beta36, the audit's BS35-01: "Make the consequence of leaving it off clear on the page"; Shweep: "let them know
	-- while we may not ask again they can always still turn it on in settings anytime")
	deOff = L["If you leave it off, BagSmith won't ask again on this character, but you can turn it on in Settings anytime."],
}
-- (2.0.0-beta36) the first and the last page's keys in the reload record
QS.KEY_WELCOME, QS.KEY_DONE = "welcome", "done"
-- A step's key by its number (0, the first page; #STEPS + 1, the last), and the number by its key (nil: not one of ours).
function QS.KeyOf(i)
	if i <= 0 then return QS.KEY_WELCOME end
	if i > #QS.STEPS then return QS.KEY_DONE end
	return QS.STEPS[i].key
end
function QS.IndexOf(key)
	if key == QS.KEY_WELCOME then return 0 end
	if key == QS.KEY_DONE then return #QS.STEPS + 1 end
	for i, st in ipairs(QS.STEPS) do if st.key == key then return i end end
	return nil
end
QS.BUTTONS = {
	import = L["Import a profile code"], reset = L["Reset to defaults"],
	back = L["Back"], skip = L["Skip Step"], next = L["Next"], start = L["Start"], done = L["Done"], settings = L["Open Settings"],
}
QS.TIPS = {
	skip = L["Leaves this step as it is and goes to the next."],
	import = L["Paste a profile code someone gave you, and use that profile instead of setting up here."],
}
QS.COUNT = L["Step %d of %d"]
QS.WHERE_ONE, QS.WHERE = L["Find this later in Settings > %s."], L["Find these later in Settings > %s."]

-- step 0 is the welcome, 1 to #STEPS the steps, #STEPS + 1 the last page
QS.step = 0
QS.picked = {}   -- [step] = true once it was left with Next (a step left with Skip Step is not marked)

-- (2.0.0-beta35) Is this row shown on its step? A row in step.only only where QS.ONLY says so.
function QS.Shows(step, id)
	local who = step.only and step.only[id]
	if not who then return true end
	local fn = QS.ONLY[who]
	return fn and fn() or false
end
-- The rows a step shows, in order.
function QS.Rows(step)
	local out = {}
	for _, id in ipairs(step.rows) do if QS.Shows(step, id) then out[#out + 1] = id end end
	return out
end
-- "A, B and C"
local andList = ns.AndList
-- "Find these later in Settings > Windows and Style.": the pages the step's rows live on, by their names in
-- Settings' own list. (2.0.0-beta35) the rows it shows.
function QS.Where(step)
	local names, seen = {}, {}
	local rows = QS.Rows(step)
	for _, id in ipairs(rows) do
		local page = Panel.RowPage(id)
		if page and not seen[page] then seen[page] = true; names[#names + 1] = page end
	end
	if #names == 0 then return nil end
	return (#rows == 1 and QS.WHERE_ONE or QS.WHERE):format(andList(names))
end
-- (2.0.0-beta35, Shweep: "including your optional suggestions") The last page's line naming the addons BagSmith is
-- working with: the price source in use, and ItemTree and Pawn when they are there, as Settings > Addon Sources says
-- them. nil when there are none.
function QS.WorkingWith()
	local names = {}
	local using = ns.AH and ns.AH.SourceName and ns.AH:SourceName()
	if using then names[#names + 1] = using end
	if ns.ItemTree and ns.ItemTree.Installed and ns.ItemTree:Installed() then names[#names + 1] = "ItemTree" end
	-- (2.2.0-beta1) the upgrade addon in use, Pawn or another
	local upgrades = ns.Pawn and ns.Pawn.SourceName and ns.Pawn:SourceName()
	if upgrades then names[#names + 1] = upgrades end
	if #names == 0 then return nil end
	return QS.DONE.working:format(andList(names))
end
-- What a step is set to, for the column: its row's choice in its own words ("Fit to Items").
-- (2.0.0-beta26) short: rows said in one lowercase word after the first ("Outside the Window": "outside")
QS.SHORT = { [L["Below the Window"]] = L["below"], [L["Outside the Window"]] = L["outside"], [L["Inside the Window"]] = L["inside"] }
-- (2.0.0-beta31) Collapsible's column: the handle's On or Off, and this when Hide Tabs in Travel Mode is on
QS.SAYS_TRAVEL = L["hidden in Travel"]
QS.SAYS_TRAVEL_FOLD = L["collapsed in Travel"]   -- (2.0.0-beta40) with the handle: they collapse to it (Panel.TravelCollapses)
function QS.Says(step)
	if step.tell then return step.tell(step) end   -- (2.0.0-beta35) the Helpers step's own
	local t = {}
	for _, id in ipairs(step.says or {}) do
		local v = Panel.RowValue(id)
		if v and #t > 0 and step.short and step.short[id] then v = QS.SHORT[v] or ns.Small(v) end
		if id == "tabsTravelHide" then v = (v == L["On"]) and (Panel.TravelCollapses(ns.db) and QS.SAYS_TRAVEL_FOLD or QS.SAYS_TRAVEL) or nil end
		if v then t[#t + 1] = v end
	end
	return table.concat(t, ", ")
end

------------------------------------------------------------------------
-- The page: one step, drawn with Settings' own rows
------------------------------------------------------------------------
function QS:Draw(P, db)
	QS.RefreshSteps()   -- (2.5.0-beta12) the steps there now (the Controller UI may have switched)
	local n = #QS.STEPS
	P.frame.sub:SetText("")   -- (2.0.0-beta10) nothing beside the title: the count is in the footer
	-- (2.0.0-beta36, BS35-01) the rows on the page now, for the step in hand: what the player sees, which is what Next
	-- answers for (QS.AnswerOffer). Every move to another step draws the page again, so this is always the step in hand's.
	QS.drawn = {}
	if self.step >= 1 and self.step <= n then
		local s = QS.STEPS[self.step]
		-- (2.5.0-beta12) a word over the question, in the controller notes' lavender (Place Your Bags)
		if s.kicker then P:Kicker(s.kicker, Panel.CONTROLLER_COLOR, QS.TitleIndent()) end
		P:PageTitle(s.ask, QS.TitleIndent())   -- (2.3.0-beta5) past the Classic portrait
		local line = s.lineFor and s.lineFor(s) or s.line   -- (2.0.0-beta35) the Helpers step's, by what it shows
		if line then P:Text(line) end
		if s.draw then s.draw(P) else   -- (2.5.0-beta12) a step drawn its own way
		P:Card(s.name)
		for _, id in ipairs(QS.Rows(s)) do
			-- (2.3.0-beta2) a row with number rows beside its cards (the Auto Size step)
			local side = s.beside and s.beside[id]
			if side then P:RowBeside(id, side); for _, sid in ipairs(side) do QS.drawn[sid] = true end else P:Row(id) end
			QS.drawn[id] = true   -- (2.0.0-beta35) the rows it shows
		end
		P:CloseCard()
		end
		-- (2.5.0-beta5) the Combat step, with the Controller UI on: the controller's fight rule
		if s.key == "combat" and Panel.ControllerCombatNote then Panel.ControllerCombatNote(P) end
		-- (2.5.0-beta32) Gamepad Setup: Show Input Legend, as in Settings' Gamepad card
		if s.key == "gamepad" and Panel.ControllerLegendNote then Panel.ControllerLegendNote(P) end
		local where = (not s.noWhere) and QS.Where(s)
		if where then P:Text(where) end
	end
	-- (the first and the last page are the window's own centered lines: QS:Sync)
	self:Sync()
end

------------------------------------------------------------------------
-- The window's own pieces: the column, the progress bar, the centered pages, the footer's buttons
------------------------------------------------------------------------
local function fs(parent, template, justify)
	local t = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
	t:SetJustifyH(justify or "LEFT")
	return t
end
local function fit(b, least) b:SetWidth(math.max(least or 56, math.ceil(b.label:GetStringWidth() or 0) + 22)) end
-- (2.0.0-beta11) by Settings' own rule: between sentences where that is no taller (Panel.WrapText)
local function wrapped(t, width) return math.ceil(Panel.WrapText(t, width)) end

-- (2.0.0-beta10, Shweep: "basically Start button needs to stand out") The one button that moves you on: filled with
-- the accent color in the Modern skin, gold letters on the game's own button in Classic.
local function primary(b)
	local base = b.SetActive
	b.primary = true
	function b:SetActive(on)
		base(self, on)
		if self.classicOn then self.label:SetTextColor(1, 0.82, 0) return end
		local ar, ag, ab = Skins:Accent()
		local k = self.hover and 0.44 or 0.32
		self:SetBackdropColor(ar * k, ag * k, ab * k, 1)
		self:SetBackdropBorderColor(ar, ag, ab, 1)
		self.label:SetTextColor(Skins:Color("heading"))
	end
	b:SetActive(false)
	return b
end
-- A plain link (Panel.Link, in Settings' file since 2.0.0-beta11), named for what it does.
local function link(parent, key, onClick)
	local b = Panel.Link(parent)
	b.key, b.go = key, onClick
	return b
end

function QS:Build()
	if self.built then return end
	local f = Panel.frame
	self.built = true
	-- Your Setup, down the right side: one line a step
	local col = CreateFrame("Frame", nil, f)
	col.line = col:CreateTexture(nil, "ARTWORK"); col.line:SetWidth(1)
	col.line:SetPoint("TOPLEFT", -10, 0); col.line:SetPoint("BOTTOMLEFT", -10, 0)
	col.head = fs(col, "GameFontNormalSmall"); col.head:SetPoint("TOPLEFT", 8, -10); col.head:SetText(L["Your Setup"])
	col.rows, col.byKey = {}, {}
	-- (2.5.0-beta12) a line for every step, kept by its key; the column shows the steps there now (QS:PlaceRows)
	for i, step in ipairs(QS.ALL_STEPS) do
		local b = CreateFrame("Button", nil, col)
		b:SetHeight(QS.ROW_H - 2); b:SetPoint("TOPLEFT", 0, -(32 + (i - 1) * QS.ROW_H)); b:SetPoint("RIGHT", col, "RIGHT", 0, 0)
		b.bar = b:CreateTexture(nil, "ARTWORK"); b.bar:SetTexture("Interface\\Buttons\\WHITE8X8"); b.bar:SetWidth(3)
		b.bar:SetPoint("TOPLEFT", 0, -2); b.bar:SetPoint("BOTTOMLEFT", 0, 2)
		b.wash = b:CreateTexture(nil, "BACKGROUND"); b.wash:SetAllPoints(); b.wash:SetTexture("Interface\\Buttons\\WHITE8X8")
		-- a small mark before the name of a step that was gone through with Next
		b.mark = b:CreateTexture(nil, "ARTWORK"); b.mark:SetTexture("Interface\\Buttons\\WHITE8X8"); b.mark:SetSize(5, 5)
		b.mark:SetPoint("LEFT", 9, 0)
		-- (2.0.0-beta31) a step under the one before it (the tab steps under Tabs): one step in, on a faint guide
		local inset = step.sub and QS.SUB_IN or 0
		b.name = fs(b); b.name:SetPoint("LEFT", 20 + inset, 0)
		b.mark:ClearAllPoints()
		if step.sub then
			-- (2.0.0-beta32) the line: the first of the run starts just under the name above it (6 over its own top: the
			-- 2 between rows, then the lower half of the row above less the text's own half); the rest carry it on from
			-- the gap above; the last stops at its middle, the others run to their foot
			local prev, nextStep = QS.ALL_STEPS[i - 1], QS.ALL_STEPS[i + 1]
			local first, last = not (prev and prev.sub), not (nextStep and nextStep.sub)
			b.guide = b:CreateTexture(nil, "ARTWORK"); b.guide:SetTexture("Interface\\Buttons\\WHITE8X8"); b.guide:SetWidth(1)
			b.guide:SetPoint("TOPLEFT", QS.GUIDE_X, first and 6 or 2)
			b.guide:SetPoint("BOTTOMLEFT", QS.GUIDE_X, last and (QS.ROW_H / 2 - 1) or 0)
			b.guideTo = b:CreateTexture(nil, "ARTWORK"); b.guideTo:SetTexture("Interface\\Buttons\\WHITE8X8"); b.guideTo:SetSize(QS.TICK_W, 1)
			b.guideTo:SetPoint("LEFT", QS.GUIDE_X, 0)
			b.guideFirst, b.guideLast = first, last
			-- a step gone through: its mark at the tick's end, so the gap to the name is the same with it or without
			b.mark:SetPoint("LEFT", QS.GUIDE_X + QS.TICK_W - 5, 0)
		else
			b.mark:SetPoint("LEFT", 9, 0)
		end
		b.inset = inset
		-- what it is set to, at the right end of the same line; a long one shortens before it reaches the name
		b.value = fs(b, "GameFontHighlightSmall", "RIGHT"); b.value:SetPoint("RIGHT", -8, 0)
		b.value:SetPoint("LEFT", b.name, "RIGHT", 8, 0)
		if b.value.SetWordWrap then b.value:SetWordWrap(false) end
		b:SetHighlightTexture("Interface\\Buttons\\WHITE8X8"); b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.05)
		b.step, b.key = i, step.key
		b:SetScript("OnClick", function(btn) QS:Go(btn.step) end)
		col.byKey[step.key] = b
	end
	self.col = col
	self:PlaceRows()
	-- the progress bar, under the header's line and across the window
	local bar = CreateFrame("Frame", nil, f)
	bar:SetHeight(QS.BAR_H)
	bar.track = bar:CreateTexture(nil, "BACKGROUND"); bar.track:SetAllPoints(); bar.track:SetTexture("Interface\\Buttons\\WHITE8X8")
	bar.fill = bar:CreateTexture(nil, "ARTWORK"); bar.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
	bar.fill:SetPoint("TOPLEFT"); bar.fill:SetPoint("BOTTOMLEFT")
	self.bar = bar
	-- the first and the last page: centered lines, one button that stands out, plain links under it
	local c = CreateFrame("Frame", nil, f)
	c.ask = fs(c, "GameFontNormalLarge", "CENTER")
	c.lines = {}
	for i = 1, 3 do c.lines[i] = fs(c, "GameFontHighlight", "CENTER") end
	c.go = primary(ns.TextButton(c, "", QS.GO_W, function(btn) if btn.go then btn.go(btn) end end))
	c.go:SetHeight(QS.GO_H)
	if c.go.label.SetFontObject then c.go.label:SetFontObject("GameFontNormal") end
	c.links = { link(c), link(c) }
	c.sep = fs(c, "GameFontNormal", "CENTER"); c.sep:SetText("|")
	self.center = c
	-- the footer: how far along at the left, moving on at the right
	-- (2.0.0-beta11, Shweep: "skip step and back as well") Next is the one button; Back and Skip Step are links, either
	-- side of a divider, before it
	local foot = f.foot
	self.count = fs(foot); self.count:SetPoint("LEFT", 2, -1)
	local B = {}
	local next = ns.TextButton(foot, QS.BUTTONS.next, 60, function() QS:Next() end)
	next:SetHeight(22); next.key = "next"
	B.next = primary(next)
	for _, key in ipairs({ "skip", "back" }) do
		local l = link(foot, key, key == "skip" and function() QS:Skip() end or function() QS:Back() end)
		l.label:SetText(QS.BUTTONS[key]); l.tip = QS.TIPS[key]
		B[key] = l
	end
	self.buttons = B
	self.sep = fs(foot, "GameFontNormal", "CENTER"); self.sep:SetText("|")
end

-- (2.5.0-beta12) Your Setup's lines for the steps there now, one under the other, each numbered as its step; a step
-- under another keeps its guide from the one above it to the last of the run among them
function QS:PlaceRows()
	local col = self.col
	if not col then return end
	QS.RefreshSteps()
	local rows = col.rows
	for i = #rows, 1, -1 do rows[i] = nil end
	local here = {}
	for i, st in ipairs(QS.STEPS) do
		local b = col.byKey[st.key]
		rows[i], b.step, here[b] = b, i, true
		b:ClearAllPoints(); b:SetPoint("TOPLEFT", 0, -(32 + (i - 1) * QS.ROW_H)); b:SetPoint("RIGHT", col, "RIGHT", 0, 0)
		b:Show()
		if b.guide then
			local prev, nextStep = QS.STEPS[i - 1], QS.STEPS[i + 1]
			local first, last = not (prev and prev.sub), not (nextStep and nextStep.sub)
			if first ~= b.guideFirst or last ~= b.guideLast then
				b.guide:ClearAllPoints()
				b.guide:SetPoint("TOPLEFT", QS.GUIDE_X, first and 6 or 2)
				b.guide:SetPoint("BOTTOMLEFT", QS.GUIDE_X, last and (QS.ROW_H / 2 - 1) or 0)
				b.guideFirst, b.guideLast = first, last
			end
		end
	end
	for _, b in pairs(col.byKey) do if not here[b] then b:Hide() end end
end
-- (2.3.0-beta8, Shweep, a screenshot of the last step in Classic: "found a minor bug - only in classic") The progress
-- bar's width, the same for the bar and its fill: in Classic from the portrait's right (beta6), in Modern across the
-- list. The fill was worked out from Modern's width in both, so in Classic a full bar ran 50 past the window's edge.
function QS.BarWidth(classic)
	if classic == nil then classic = QS.ClassicOn() end
	return classic and (QS.WIN_W - QS.CLASSIC_LEFT - 12) or (QS.WIN_W - 24)
end
-- The fill: as far along as the steps reached (QS:Draw), across the bar's width.
function QS:FillBar()
	local bar = self.bar
	if not (bar and bar.fill) then return end
	local done, n = bar.done or 0, bar.of or 0
	local w = bar.GetWidth and bar:GetWidth() or 0
	if not (w and w > 0) then w = QS.BarWidth() end
	bar.fill:SetWidth(math.max(0.001, w * ((n > 0) and (done / n) or 0)))
	bar.fill:SetShown(done > 0)
end
-- (2.3.0-beta5, Shweep: "We need to make this fit a little nicer in Quicksetup - we kinda are wasting a ton of space on
-- top"; "well I gues just in classic we have that problem") In the Classic skin the game's title strip is short, and
-- Settings starts its list under the portrait (66 down) to leave a row for its profile line and search, which Quick
-- Setup hides. There Quick Setup starts right under the strip instead: the header's line and the bar from the
-- portrait's right, a step's question indented past the portrait (QS.TitleIndent), all below it as before. The 32 it
-- gains is also what Your Setup's fifteen lines need.
QS.CLASSIC_TOP, QS.CLASSIC_LEFT, QS.CLASSIC_INDENT = -34, 62, 50
function QS.ClassicOn() return (ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()) and true or false end
function QS.TitleIndent() return QS.ClassicOn() and QS.CLASSIC_INDENT or 0 end
-- Where the page, the column, the bar and the header's line go while Quick Setup runs, for the skin in use (it can
-- change on the Skin step: QS:Sync places them again).
function QS:Place()
	local f = Panel.frame
	if not (f and self.built) then return end
	local nav, scroll, shade = Panel.nav, Panel.scroll, f.headShade
	local FOOT = Panel.FOOT_H + 12
	local classic = QS.ClassicOn()
	if self.placedClassic == classic and self.placedFor == f then return end
	self.placedClassic, self.placedFor = classic, f
	-- the page starts where the list did (in Classic, right under the title strip); the column takes the right
	scroll:ClearAllPoints()
	if classic then scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 12, QS.CLASSIC_TOP) else scroll:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 0) end
	scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(34 + QS.SETUP_W + 14), FOOT)
	self.col:ClearAllPoints()
	self.col:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 36, 0)
	self.col:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, FOOT)
	self.bar:ClearAllPoints()
	if classic then
		self.bar:SetPoint("TOPLEFT", f, "TOPLEFT", QS.CLASSIC_LEFT, QS.CLASSIC_TOP)
	else
		self.bar:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 0)
	end
	self.bar:SetWidth(QS.BarWidth(classic))
	self:FillBar()   -- (2.3.0-beta8) a skin switched on the Skin step: the fill follows the bar's new width
	self.bar:SetFrameLevel(scroll:GetFrameLevel() + 55)
	-- the centered pages lie over the page's own place
	self.center:ClearAllPoints()
	self.center:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
	self.center:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 22, 0)
	self.center:SetFrameLevel(scroll:GetFrameLevel() + 20)
	if shade then
		-- the header's line and its shadow span the page and, while Quick Setup runs, the column too
		shade:ClearAllPoints()
		if classic then shade:SetPoint("TOPLEFT", f, "TOPLEFT", QS.CLASSIC_LEFT, QS.CLASSIC_TOP + 1) else shade:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 1) end
		shade:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 36 + QS.SETUP_W, 1)
		shade.fade:ClearAllPoints()
		if classic then shade.fade:SetPoint("TOPLEFT", f, "TOPLEFT", QS.CLASSIC_LEFT, QS.CLASSIC_TOP) else shade.fade:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 0) end
		shade.fade:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, 0)
	end
end

-- Settings' own pieces step aside while Quick Setup runs, and come back as they were when it ends.
function QS:Chrome(on)
	local f = Panel.frame
	if not f then return end
	self:Build()
	local nav, scroll, shade = Panel.nav, Panel.scroll, f.headShade
	local FOOT = Panel.FOOT_H + 12
	-- (2.0.0-beta10) its own shape while it runs; the window keeps the point it hangs from
	if on then f:SetSize(QS.WIN_W, QS.WIN_H) else f:SetSize(Panel.WIN_W, Panel.WIN_H) end
	nav:SetShown(not on)
	f.search:SetShown(not on)
	f.version:SetShown(not on); f.whatsNew:SetShown(not on); f.about:SetShown(not on)
	if on then
		self.placedClassic = nil   -- (placed afresh each time it opens)
		self:Place()
	else
		scroll:ClearAllPoints()
		scroll:SetPoint("TOPLEFT", nav, "TOPRIGHT", 16, 0)
		scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -34, FOOT)
		if shade then
			shade:ClearAllPoints()
			shade:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 1)
			shade:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 22, 1)
			shade.fade:ClearAllPoints()
			shade.fade:SetPoint("TOPLEFT", nav, "TOPRIGHT", 1, 0)
			shade.fade:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, 0)
		end
	end
	self.col:SetShown(on); self.bar:SetShown(on)
	if not on then self.center:Hide() end
	self.count:SetShown(on)
	for _, b in pairs(self.buttons) do b:Hide() end
	self.sep:Hide()
	f.title:SetText(on and QS.TITLE or L["BagSmith Settings"])
	-- the Classic skin's own title strip says the same
	if ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn() and Panel.classicSpec then
		ns.Classic:Dress(f, Panel.classicSpec, true)
		f.search:SetShown(not on)
	end
end

-- The first and the last page, laid out from the top: the title, its lines, the button, the links.
function QS:Center(page)
	local c = self.center
	if not page then c:Hide() return end
	c:Show()
	c.page = page.key
	local h = (c.GetHeight and c:GetHeight()) or 0
	if h <= 0 then h = QS.WIN_H - 96 end
	-- how tall it all is, so it sits a little above the middle of the page
	c.ask:SetText(page.ask); c.ask:SetTextColor(Skins:Color("heading"))
	local tall = 20 + 12
	for i, t in ipairs(c.lines) do
		local text = page.lines[i]
		t:SetShown(text ~= nil)
		t.h = 0
		if text then
			t:SetText(text[1]); t:SetTextColor(Skins:Color(text[2] or "muted"))
			t.h = wrapped(t, QS.CENTER_W)
			tall = tall + t.h + 8
		else
			t:SetText("")
		end
	end
	tall = tall + 18 + QS.GO_H + 16 + 18
	local y = math.max(16, math.floor((h - tall) * 0.42))
	c.top = y
	c.ask:ClearAllPoints(); c.ask:SetPoint("TOP", c, "TOP", 0, -y)
	y = y + 20 + 12
	for _, t in ipairs(c.lines) do
		if t.h > 0 then
			t:ClearAllPoints(); t:SetPoint("TOP", c, "TOP", 0, -y)
			y = y + t.h + 8
		end
	end
	y = y + 18
	c.go.label:SetText(page.button[1]); c.go.go = page.button[2]
	c.go:ClearAllPoints(); c.go:SetPoint("TOP", c, "TOP", 0, -y)
	c.go:SetActive(false)
	y = y + QS.GO_H + 16
	-- one link sits under the button's middle; two stand either side of a divider
	local widths = {}
	for i, b in ipairs(c.links) do
		local l = page.links[i]
		b:SetShown(l ~= nil)
		b:ClearAllPoints()
		if l then
			b.label:SetText(QS.BUTTONS[l[1]]); b.key, b.go, b.tip = l[1], l[2], QS.TIPS[l[1]]
			widths[i] = math.ceil(b.label:GetStringWidth() or 0) + 4
			b:SetWidth(widths[i]); b:Paint(false)
		end
	end
	c.sep:SetShown(#page.links == 2)
	c.sep:SetTextColor(Skins:Color("muted"))
	c.sep:ClearAllPoints()
	if #page.links == 2 then
		-- the pair is centered as one: the divider stands where the two widths balance
		local off = (widths[1] - widths[2]) / 2
		c.sep:SetPoint("TOP", c, "TOP", off, -y - 2)
		c.links[1]:SetPoint("RIGHT", c.sep, "LEFT", -10, 0)
		c.links[2]:SetPoint("LEFT", c.sep, "RIGHT", 10, 0)
	elseif #page.links == 1 then
		c.links[1]:SetPoint("TOP", c, "TOP", 0, -y)
	end
end

-- The column, the bar, the centered pages and the buttons, as the step in hand has them.
function QS:Sync()
	if not self.built then return end
	if Panel.wizard == self then self:Place() end   -- (2.3.0-beta5) the skin may have changed on the Skin step
	local n = #QS.STEPS
	local step = self.step
	local ar, ag, ab = Skins:Accent()
	local lr, lg, lb = Skins:Color("line")
	-- Your Setup
	self.col.line:SetColorTexture(lr, lg, lb)
	self.col.head:SetTextColor(Skins:Color("muted"))
	self:PlaceRows()   -- (2.5.0-beta12) the rows of the steps there now
	for i, b in ipairs(self.col.rows) do
		local here = i == step
		local picked = self.picked[i] and not here
		b.name:SetText(QS.STEPS[i].name)
		b.value:SetText(QS.Says(QS.STEPS[i]))
		b.bar:SetShown(here); b.bar:SetVertexColor(ar, ag, ab, 1)
		b.wash:SetVertexColor(ar, ag, ab, here and 0.08 or 0)
		b.mark:SetShown(picked); b.mark:SetVertexColor(ar, ag, ab, 1)
		b.name:SetTextColor(Skins:Color(here and "heading" or "text"))
		-- (2.3.1-beta3) a step that doesn't apply as things are set: greyed, as a greyed choice is
		local off = QS.Off(i) and not here
		if off then local r, g, bl = Skins:Color("muted"); b.name:SetTextColor(r, g, bl, 0.6) end
		b.off = off
		if b.guide then b.guide:SetVertexColor(lr, lg, lb, 0.9); b.guideTo:SetVertexColor(lr, lg, lb, 0.9) end
		b.value:SetTextColor(Skins:Color("muted"))
		b.here, b.picked = here, picked and true or false
	end
	-- the bar: how far along. Empty on the welcome, a ninth for each step reached, full on the last page.
	local done = math.max(0, math.min(n, step))
	self.bar.track:SetVertexColor(1, 1, 1, 0.06)
	self.bar.fill:SetVertexColor(ar, ag, ab, 1)
	self.bar.done, self.bar.of = done, n
	self:FillBar()
	-- the first and the last page
	if step <= 0 then
		local lines = { { QS.WELCOME.lines[1], "text" }, { QS.WELCOME.lines[2] } }
		self:Center({ key = "welcome", ask = QS.WELCOME.ask, lines = lines,
			button = { QS.BUTTONS.start, function() QS:Next() end },
			links = { { "import", function() QS:Import() end }, { "reset", function(btn) Panel.ResetToDefaults(btn) end } } })
	elseif step > n then
		local lines = {}
		if self.importedName then lines[#lines + 1] = { QS.DONE.imported:format(self.importedName), "text" } end
		local working = QS.WorkingWith()   -- (2.0.0-beta35)
		if working then lines[#lines + 1] = { working } end
		lines[#lines + 1] = { QS.DONE.line }
		self:Center({ key = "done", ask = QS.DONE.ask, lines = lines,
			button = { QS.BUTTONS.done, function() QS:Exit() end },
			links = { { "settings", function() QS:OpenSettings() end } } })
	else
		self:Center(nil)
	end
	-- the footer: the count at the left; at the right Back | Skip Step as links, then Next, the one button
	local B = self.buttons
	for _, b in pairs(B) do b:Hide(); b:ClearAllPoints() end
	self.sep:Hide(); self.sep:ClearAllPoints()
	local foot = Panel.frame.foot
	local function asLink(l)
		l:SetWidth(math.ceil(l.label:GetStringWidth() or 0) + 4)
		l:Paint(false); l:Show()
		return l
	end
	local inStep = step >= 1 and step <= n
	self.count:SetText(inStep and QS.COUNT:format(step, n) or "")
	self.count:SetTextColor(Skins:Color("muted"))
	if inStep then
		fit(B.next, 72)
		B.next:SetPoint("RIGHT", foot, "RIGHT", 0, -1); B.next:Show()
		asLink(B.skip):SetPoint("RIGHT", B.next, "LEFT", -16, 0)
		self.sep:SetPoint("RIGHT", B.skip, "LEFT", -10, 0)
		self.sep:SetTextColor(Skins:Color("muted")); self.sep:Show()
		asLink(B.back):SetPoint("RIGHT", self.sep, "LEFT", -10, 0)
	elseif step > n then
		asLink(B.back):SetPoint("RIGHT", foot, "RIGHT", -4, -1)
	end
	if ns.Classic then ns.Classic:DressButtons(Panel.frame) end
	B.next:SetActive(false); self.center.go:SetActive(false)   -- (after the skin's own dressing: they stand out in both)
end

------------------------------------------------------------------------
-- Opening, moving through it, leaving
------------------------------------------------------------------------
-- at (2.0.0-beta10): where a reload of the interface left it, { step, picked = { step numbers } }
function QS:Open(auto, at)
	Panel:Create()
	local f = Panel.frame
	-- a search under way in Settings ends
	if Panel.query then Panel.query = nil; if f.search then f.search:SetText("") end end
	Panel.wizard = self
	-- (2.0.0-beta23, the beta22 audit's BS20-04) opened at all, by hand too, the offer to someone new is used up: it
	-- opened again a moment later and started a Quick Setup already under way from its first page
	if type(BagSmithDB) == "table" and BagSmithDB.quickOffered == false then BagSmithDB.quickOffered = true end
	-- (2.0.0-beta35) the enchanter offer, if it is showing, steps aside unanswered: the Helpers step asks it here, or it
	-- comes the next time the bags open after Quick Setup has closed
	if ns.Disenchant and ns.Disenchant.Withdraw then ns.Disenchant:Withdraw() end
	-- (2.0.0-beta36, the audit's BS35-03) and so does a What's New that opened by itself: unread, it comes the next time
	-- the bags open after Quick Setup has closed (one opened by hand stays)
	if ns.WhatsNew and ns.WhatsNew.Withdraw then ns.WhatsNew:Withdraw() end
	self.step, self.picked, self.importedName = 0, {}, nil
	QS.RefreshSteps()   -- (2.5.0-beta12) the steps there now
	-- (2.0.0-beta36, BS35-02) where a reload left it, by the steps' keys: a key this version does not have is the first page
	if type(at) == "table" then
		self.step = QS.IndexOf(at.at) or 0
		for _, key in ipairs(at.done or {}) do
			local i = QS.IndexOf(key)
			if i and QS.STEPS[i] then self.picked[i] = true end
		end
	end
	self.opened = auto and "auto" or (at and "resume" or "hand")
	-- (2.5.0-beta20) where the controller starts in Settings while Quick Setup is open (Next, back from placing the bags)
	f.ctlFirst = QS.FirstStop
	if Panel.MarkPageSeen then Panel:MarkPageSeen(Panel.NEW_QUICK) end   -- (2.0.0-beta11) its NEW tag goes, from the next time Settings opens
	Panel:ApplyPosition()
	self:Chrome(true)
	f:Show()
	if f.Raise then f:Raise() end
	if Panel.scroll then Panel.scroll:SetVerticalScroll(0) end
	Panel:Refresh()
	-- the demo: the player's own bags, open beside it
	local main = ns.Window and ns.Window.main
	if main and main.Show and not (main.IsShown and main:IsShown()) then main:Show() end
	self:Beside()
end
-- The Settings button's and the slash command's way in.
function Panel:QuickSetup() QS:Open() end

-- Where both windows start in the same place (a first install: nothing has been dragged yet), Quick Setup moves
-- left of the bags for this showing so they stand side by side. A window the player has placed is left alone, and
-- nothing is saved.
function QS:Beside()
	local f = Panel.frame
	local main = ns.Window and ns.Window.main
	local bags = main and (main.frame or main)
	if not (f and bags and bags.GetLeft and f.GetLeft) then return end
	local bl, br, fl, fr = bags:GetLeft(), bags:GetRight(), f:GetLeft(), f:GetRight()
	local fb = f:GetBottom()
	if not (bl and br and fl and fr and fb) then return end
	-- the bags are drawn at BagSmith's Scale and this window is not: both in the screen's own units
	local ui = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
	local bs = ((bags.GetEffectiveScale and bags:GetEffectiveScale()) or ui) / ui
	local ws = ((f.GetEffectiveScale and f:GetEffectiveScale()) or ui) / ui
	bl, br, fl, fr, fb = bl * bs, br * bs, fl * ws, fr * ws, fb * ws
	if fr <= bl or fl >= br then return end   -- already side by side
	local to = bl - 12 - (fr - fl)
	if to < 8 then
		-- (2.5.0-beta20, Shweep on a handheld: "hard to see each other as they overlap ... could they be more separated
		-- left and right?") No room left of the bags: Quick Setup at the screen's left edge, and the bags, still where
		-- BagSmith first puts them (nothing dragged), nudged right just enough to clear it, as far as the screen allows.
		-- For this showing only: nothing is saved, and both go back when Quick Setup closes (QS:Leave).
		f:ClearAllPoints()
		f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 8, fb)
		self.movedBeside = true
		local need = 8 + (fr - fl) + 12 - bl
		local W = UIParent.GetWidth and UIParent:GetWidth() or 0
		if need > 0 and main and QS.BagsUntouched() and W > 0 then
			local shift = math.min(need, math.max(0, (W - 8) - br))
			if shift > 0 and main.ApplySize then main.asideX = shift / (bs > 0 and bs or 1); main:ApplySize() end
		end
		return
	end
	f:ClearAllPoints()
	f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", to, fb)
	self.movedBeside = true
end
-- (2.5.0-beta20) The bags still where BagSmith first puts them (their place never dragged or moved)
function QS.BagsUntouched()
	local p, d = ns.db and ns.db.point, ns.DEFAULTS and ns.DEFAULTS.point
	if type(p) ~= "table" or type(d) ~= "table" then return false end
	for i = 1, 5 do if p[i] ~= d[i] then return false end end
	return true
end
-- (2.5.0-beta20) The bags nudged aside for Quick Setup go back to their own place
function QS.BagsBack()
	local main = ns.Window and ns.Window.main
	if main and main.asideX then main.asideX = nil; if main.ApplySize then main:ApplySize() end end
end

-- (2.5.0-beta12) The Controller UI switched on or off: the steps follow, and an open Quick Setup is drawn again
function QS:ControllerChanged()
	if QS.RefreshSteps() and Panel.wizard == QS and Panel.frame and Panel.frame:IsShown() then Panel:Refresh() end
end
-- (2.5.0-beta12) Place Your Bags: the button that starts Move & Size on the bags, and where they are now
QS.PLACE = { button = L["Move & Size Now"], now = L["Your bags now: %s, %s."] }
local PLACE_WORDS = { topleft = L["top left"], topright = L["top right"], bottomleft = L["bottom left"], bottomright = L["bottom right"],
	top = L["top"], bottom = L["bottom"], left = L["left"], right = L["right"], [""] = L["middle"] }
-- Where the bags are on the screen, in a word or two ("bottom right"); cap: with a capital (Your Setup's column)
function QS.PlaceWhere(cap)
	local v = ns.Window and ns.Window.main
	local f = v and v.frame
	local W, H = UIParent and UIParent:GetWidth(), UIParent and UIParent:GetHeight()
	local left, B, w, hh
	if f and f.GetRect and W and H and W > 0 and H > 0 then
		local ok, l, b, ww, h2 = pcall(f.GetRect, f)
		if ok and l and b and ww and h2 then
			local s = ((f.GetEffectiveScale and f:GetEffectiveScale()) or 1) / ((UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1)
			left, B, w, hh = l * s, b * s, ww * s, h2 * s
		end
	end
	local h, vv
	if left then
		-- the side it's nearer: its gap to that edge less than half the other side's
		local gl, gr, gb, gt = left, W - (left + w), B, H - (B + hh)
		h = (gl < gr / 2 and "left") or (gr < gl / 2 and "right") or nil
		vv = (gb < gt / 2 and "bottom") or (gt < gb / 2 and "top") or nil
	else
		-- not laid out yet: the corner its saved place is measured from
		local p = ns.db and ns.db.point
		local pt = type(p) == "table" and tostring(p[1]) or ""
		h = (pt:find("LEFT") and "left") or (pt:find("RIGHT") and "right") or nil
		vv = (pt:find("TOP") and "top") or (pt:find("BOTTOM") and "bottom") or nil
	end
	local t = PLACE_WORDS[(vv or "") .. (h or "")]
	return cap and ns.Capital(t) or t
end
function QS.PlaceLine()
	local size = (Panel.SizeSummary and ns.db) and Panel.SizeSummary(ns.db) or ""
	if size ~= "" then size = ns.Uncapital(size) end
	return QS.PLACE.now:format(QS.PlaceWhere(false), size)
end
function QS.DrawPlace(P)
	P:Button(QS.PLACE.button, function() QS:PlaceNow() end)
	P:Text(QS.PlaceLine(), "text")
end
-- (2.5.0-beta20, Shweep on a handheld: "hard to figure out how to leave out and get back into quick setup ... feel easier
-- to leave when done? I ended up moving and then staying and then closing out of all windows") A round trip: Quick Setup
-- steps aside while you move and size (nothing over your bags; its step kept, as a reload keeps it), the strip's Done
-- says Back to Quick Setup, and Done or Back brings it back on this step with the controller on Next. With Lock Windows
-- on (a question comes first) it stays as it was.
function QS:Here()
	local done = {}
	for i, st in ipairs(QS.STEPS) do if self.picked[i] then done[#done + 1] = st.key end end
	return { at = QS.KeyOf(self.step), done = done }
end
function QS:PlaceNow()
	local ctl = ns.Controller
	if not (ctl and ctl.MoveSizeStart) then return false end
	local main = ns.Window and ns.Window.main
	local aside = not ns:WindowsLocked() and Panel.frame and Panel.frame:IsShown()
	local back = self:Here()
	local function onEnd()
		if aside then
			local function reopen() QS.landOnNext = true; QS:Open(false, back) end
			-- a fight starting ended it (the bags close then): back once the fight is over
			local fighting = (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player"))
			if fighting then QS.afterCombat = reopen else reopen() end
		elseif Panel.wizard == QS and Panel.frame and Panel.frame:IsShown() then
			Panel:Refresh()
		end
	end
	if aside then Panel.frame:Hide() end   -- (Quick Setup leaves: the bags go back to their own place first)
	local ok = ctl:MoveSizeStart(main, { fromSetup = true, onEnd = onEnd, doneWord = ctl.MS_BACK_SETUP })   -- (2.5.0-beta25: its word, Quick Setup's alone)
	if not ok and aside and not ctl.moveSize then QS:Open(false, back) end   -- (refused: a fight) back as it was
	return ok
end
-- (2.5.0-beta20) Back from placing the bags: the controller lands on Next
function QS.FirstStop()
	if QS.landOnNext and Panel.wizard == QS and QS.buttons and QS.buttons.next and QS.buttons.next:IsShown() then return QS.buttons.next end
	return nil
end
-- (2.3.1-beta3) a step that doesn't apply as things are set (Auto Size, with Window Size on Scalable): passed by
function QS.Off(i)
	local s = QS.STEPS[i]
	return s and s.off and s.off() and true or false
end
-- (2.5.0-beta12) The steps there now, from every step: one that isn't there as things are (Place Your Bags without the
-- Controller UI) is left out, so it's not in Your Setup, the count or the bar. Kept in place (the same table). Changed
-- while Quick Setup runs (the Controller UI switched on or off), the step in hand and the steps gone through stay, by
-- their keys. True when the list changed.
function QS.RefreshSteps()
	local want = {}
	for _, st in ipairs(QS.ALL_STEPS) do if not (st.hide and st.hide()) then want[#want + 1] = st end end
	local same = #want == #QS.STEPS
	if same then for i, st in ipairs(want) do if QS.STEPS[i] ~= st then same = false; break end end end
	if same then return false end
	local n = #QS.STEPS
	local step = QS.step or 0
	local hereKey = (step >= 1 and step <= n) and QS.STEPS[step].key or nil
	local after = step > n and n > 0
	local done = {}
	for i in pairs(QS.picked or {}) do local st = QS.STEPS[i]; if st then done[st.key] = true end end
	for i = #QS.STEPS, 1, -1 do QS.STEPS[i] = nil end
	for i, st in ipairs(want) do QS.STEPS[i] = st end
	local picked = {}
	for i, st in ipairs(QS.STEPS) do if done[st.key] then picked[i] = true end end
	QS.picked = picked
	if after then QS.step = #QS.STEPS + 1
	elseif hereKey then
		local at = QS.IndexOf(hereKey)
		if not at then
			-- the step in hand went: the next one there after it
			local past = false
			for _, st in ipairs(QS.ALL_STEPS) do
				if st.key == hereKey then past = true elseif past and QS.IndexOf(st.key) then at = QS.IndexOf(st.key); break end
			end
		end
		QS.step = at or math.min(step, #QS.STEPS + 1)
	end
	return true
end
-- the next step on from here, one way or the other, passing by those that don't apply
function QS.NextFrom(i, dir)
	local to = i + dir
	while to >= 1 and to <= #QS.STEPS and QS.Off(to) do to = to + dir end
	return to
end
function QS:Go(step)
	if Panel.wizard ~= self then return end
	self.step = math.max(0, math.min(#QS.STEPS + 1, step))
	if Panel.scroll then Panel.scroll:SetVerticalScroll(0) end
	Panel:Refresh()
end
-- Next: this step is done. Skip Step: it is left as it is. Both go on to the one after.
function QS:Next()
	if self.step > #QS.STEPS then return self:Exit() end   -- (the last page has no Next since 2.0.0-beta10: Done closes)
	if self.step >= 1 then self.picked[self.step] = true end
	local s = QS.STEPS[self.step]
	if s and s.offer then QS.AnswerOffer(s) end
	self:Go(QS.NextFrom(self.step, 1))
end
-- (2.0.0-beta35) The Helpers step left with Next, where it showed the Disenchant Helper's switch: that is this
-- character's answer to the offer. Left off, the offer does not come (Settings' Helper Opt-In says so, with Ask Again);
-- turned on, it is as Add Now. A Don't Ask Again already given stays as it is.
-- (2.0.0-beta36, the audit's BS35-01) "Showed" is the switch on the page for this step (QS.drawn), not whether the
-- character can disenchant when Next is clicked: one that learned Enchanting with the step open answered for a switch it
-- never saw. (The step is drawn again when the character's spells change, below, so the switch is there to see.)
function QS.AnswerOffer(step)
	if not (ns.cdb and ns.db and QS.drawn and QS.drawn.deEnabled) then return end
	if ns.db.deEnabled then ns.cdb.deOfferSetup = false
	elseif not ns.cdb.deOfferDeclined then ns.cdb.deOfferSetup = true end
end
-- (2.0.0-beta35) Quick Setup is running (the enchanter offer and What's New wait for it). Its window showing goes with it:
-- the window's hiding ends it (QS:Leave, from Settings' OnHide), so that needs no check of its own.
function QS:IsOpen() return Panel.wizard == self end
function QS:Skip()
	if self.step >= 1 and self.step <= #QS.STEPS then self.picked[self.step] = nil end
	self:Go(QS.NextFrom(self.step, 1))
end
function QS:Back() self:Go(QS.NextFrom(self.step, -1)) end

-- Leaving Quick Setup for good: the window closes. Everything picked is already saved.
function QS:Exit() Panel:Hide() end
-- Quick Setup ends and the window is Settings again (the window's own doing when it closes, or Settings asked for).
function QS:Leave()
	if Panel.wizard ~= self then return end
	Panel.wizard = nil
	QS.landOnNext = nil   -- (2.5.0-beta20)
	ns.ShareWindowImported = nil   -- an import box left open no longer ends in Quick Setup
	self:Chrome(false)
	if self.movedBeside then self.movedBeside = nil; Panel:ApplyPosition() end
	QS.BagsBack()   -- (2.5.0-beta20)
end
function QS:OpenSettings()
	Panel:Show()   -- (Settings asked for: Quick Setup steps aside there)
end

-- A profile code in place of setting up: the import box Settings has, and the profile it makes taken into use.
function QS:Import()
	if not ns.ShareWindow then return end
	ns.ShareWindow("import")
	ns.ShareWindowImported = function(name)
		local ok, err = ns.Profiles:Use(name)
		if ok == false then ns:Print(err) return end
		ns:Print(L["Imported the profile \"%s\" and switched to it."], name)
		if Panel.wizard == QS then
			QS.importedName = name
			QS:Go(#QS.STEPS + 1)
		end
	end
end

-- Settings changed under it (a pick, a reset, another profile): the page redraws through Settings' own refresh,
-- which draws the step in hand.

------------------------------------------------------------------------
-- By itself: once for someone new, and again after a reload of the interface
------------------------------------------------------------------------
-- Opening by itself waits for a fight to end.
local function whenCalm(fn)
	if InCombatLockdown and InCombatLockdown() then QS.afterCombat = fn return false end
	fn()
	return true
end
local function offer()
	if type(BagSmithDB) ~= "table" or BagSmithDB.quickOffered ~= false then return end
	whenCalm(function()
		-- (beta23) asked again when it runs (after a fight, too): opened by hand meanwhile, or already open, it stays as it is
		if type(BagSmithDB) ~= "table" or BagSmithDB.quickOffered ~= false then return end
		if Panel.wizard == QS and Panel.frame and Panel.frame:IsShown() then return end
		BagSmithDB.quickOffered = true
		QS:Open(true)
	end)
end

-- (2.0.0-beta10, Shweep: "if you click reload interface when at Skin step (first step) would it kick you out of Step 1
-- on reload and you lose ability to keep onboarding?" It did.) Where Quick Setup is, kept for this character while
-- the interface reloads: the step and the steps gone through with Next. Written when the game writes the saved data
-- (a reload sends PLAYER_LOGOUT too), and used once: by the login that follows if it is a reload, and dropped by any
-- other login. (Until 2.0.0-beta11 it also kept whether this was someone new, for a line of the first page that is
-- gone: the first page is the same for everyone now.)
function QS:Keep()
	if not ns.cdb then return end
	local f = Panel.frame
	if Panel.wizard ~= self or not (f and f:IsShown()) then ns.cdb.quickResume = false return end
	-- (2.0.0-beta36, the audit's BS35-02) by the steps' keys, not their numbers, which move when a step comes in before
	-- them (Helpers, in beta35, read a beta34 record one step off)
	local done = {}
	for i, st in ipairs(QS.STEPS) do if self.picked[i] then done[#done + 1] = st.key end end
	ns.cdb.quickResume = { at = QS.KeyOf(self.step), done = done }
end
function QS.Resume(at)
	whenCalm(function() QS:Open(false, at) end)
end

ns:OnSignal("ADDON_READY", function()
	-- someone new: no saved data before this login, or Quick Setup never got to open for them
	QS.new = type(BagSmithDB) == "table" and BagSmithDB.quickOffered == false
end)
ns:On("PLAYER_LOGOUT", function() pcall(QS.Keep, QS) end)
ns:On("PLAYER_ENTERING_WORLD", function(isInitialLogin, isReloadingUi)
	-- where a reload left Quick Setup: back there, a moment after the interface is up
	local at = ns.cdb and ns.cdb.quickResume
	if ns.cdb then ns.cdb.quickResume = false end
	if isReloadingUi and type(at) == "table" then
		QS.asked = true
		if C_Timer and C_Timer.After then C_Timer.After(0.5, function() QS.Resume(at) end) else QS.Resume(at) end
		return
	end
	if QS.asked or not QS.new then return end
	QS.asked = true
	if C_Timer and C_Timer.After then C_Timer.After(2, offer) else offer() end
end)
-- (2.0.0-beta36, the audit's BS35-01) The character's spells changed (Enchanting learned, or its spells known at last
-- after logging in): the step in hand is drawn again if the rows it shows would change (only a step with rows for some
-- characters can), so a switch is there to see before Next answers for it.
local function spellsChanged()
	if not QS:IsOpen() then return end
	local s = QS.STEPS[QS.step]
	if not (s and QS.drawn) then return end
	local same = true
	for _, id in ipairs(s.rows) do if (QS.drawn[id] or false) ~= QS.Shows(s, id) then same = false end end
	if not same then Panel:Refresh() end
end
ns:On("SPELLS_CHANGED", spellsChanged)
ns:On("SKILL_LINES_CHANGED", spellsChanged)
ns:On("PLAYER_REGEN_ENABLED", function()
	local fn = QS.afterCombat
	if fn then QS.afterCombat = nil; fn() end
end)

QS.RefreshSteps()   -- (2.5.0-beta12) the steps there as the file loads (again whenever Quick Setup draws)
