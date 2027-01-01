--[[
	BagSmith - Frames/SettingsPanel.lua
	A scrolling side panel with every setting. Controls write through ns:Set
	so validation and refresh happen in one place.
--]]

local ADDON, ns = ...
local L = ns.L
local WHEEL_STEP = 40   -- px per mouse wheel notch in Settings (about two rows)
local Skins = ns.Skins
local Panel = {}
ns.SettingsPanel = Panel

local LINE = 30

local function fs(parent, template, justify)
	local s = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
	s:SetJustifyH(justify or "LEFT"); s:SetWordWrap(false)
	return s
end

------------------------------------------------------------------------
-- Layout cursor helpers. Everything is rebuilt on Refresh so the panel is
-- always in sync with the profile; widgets are pooled by type.
------------------------------------------------------------------------
-- (1.8.0-beta6, Shweep) the page side 15% wider: 510 px beside the page list, now 587 (the window 680 to 757)
-- (1.10.0-beta9) 612: one more page in the list (Addon Sources), and it still keeps full spacing with a page's three
-- sub-pages open, in both skins, as 1.9.0-beta6 chose (Shweep then: "we may want to make it 5-10% taller"; 560 at first)
local NAV_W, WIN_W, WIN_H = 170, 757, 656   -- (1.9.0-beta6, Shweep) 5% taller (was 560): the Global sub-pages; (2.0.0-beta1) 656 (was 612): the grouped list
local FOOT_H = 34   -- (2.0.0-beta1, Shweep: "instead of in header what about a fixed footer?") the bar along the bottom: version, What's New, About & Support
local SEARCH_W = 200   -- NAV_W fits the longest page name (1.9.0-beta22: "Automations & Actions" is "Automations")
Panel.NAV_W, Panel.WIN_W, Panel.WIN_H, Panel.FOOT_H = NAV_W, WIN_W, WIN_H, FOOT_H   -- (2.0.0-beta9) Quick Setup lays itself out in this window; (beta10) and gives it back its size
-- A third field names the page an entry sits under: it's listed (indented)
-- only while that page or one of its sub-pages is open.
local Mark = ns.Mark
local PAGES = {
	-- (2.0.0-beta1, the Settings redesign Shweep settled on 26 Nov) in the order of the list's four groups (GROUPS,
	-- below): Look, Organize, Helpers, System. Loot Helper and Disenchant Helper are pages of their own now (they were
	-- listed under Automations while it was open).
	-- (2.0.0-beta3, Shweep on beta2: "General under System.. I feel like that belongs at the top above Look as a
	-- dedicated spot") General leads the list, above the Look heading, with no heading of its own. It was the first
	-- page under System.
	{ "general", Mark"General" },
	-- (2.3.0-beta4, Shweep: "Item Icons needs to become multiple sections w/ some goals"; "to clarify I was speaking of
	-- sub-seting areas under Itrem Icons"; "the two sub sections tho, we need to make sure NEW can fit after them and they
	-- will need icons before them") two sub-pages, named short enough that a NEW tag fits after them in the list
	{ "look", Mark"Style" }, { "icons", Mark"Item Icons" }, { "iconcorners", Mark"Corners & Marks", "icons" }, { "specialbags", Mark"Special Bags", "icons" }, { "window", Mark"Windows" },
	{ "sections", Mark"Sections" }, { "dynamic", Mark"Dynamic Sections", "sections" }, { "custom", Mark"Custom Sections", "sections" }, { "globalsections", Mark"Global Inv Sections", "sections" },
	{ "columns", Mark"Columns" }, { "bagcols", Mark"Bag Columns", "columns" }, { "bankcols", Mark"Bank Columns", "columns" }, { "globalcols", Mark"Global Inv Columns", "columns" },
	-- (2.0.0-beta10, Shweep: "change all language to simply Tabs as it is more universally understood") these four
	-- pages were Sheets, Bag Sheets, Bank Sheets and Global Inv Sheets; their ids and what they save are unchanged
	{ "sheets", Mark"Tabs" }, { "bagsheets", Mark"Bag Tabs", "sheets" }, { "banksheets", Mark"Bank Tabs", "sheets" }, { "globalsheets", Mark"Global Inv Tabs", "sheets" },
	{ "sorting", Mark"Sorting & Filters" },
	{ "automation", Mark"Automations" }, { "loothelper", Mark"Loot Helper" }, { "dehelper", Mark"Disenchant Helper" },
	-- (1.10.0-beta9, Shweep: "own page") the page for what BagSmith does with other addons
	-- (1.10.0-beta10, Shweep: "can we call it Addon Sources"; "let's move plugins above advanced")
	{ "keys", Mark"Keybindings" }, { "addons", Mark"Addon Sources" }, { "profile", Mark"Profile" }, { "plugins", Mark"Plugins" }, { "advanced", Mark"Advanced" },
}
-- (2.8.0-beta1) the names in the language in use; en is the English one, which links are written with
for _, p in ipairs(PAGES) do p.en = p[2]; p[2] = L[p.en] end
-- (2.0.0-beta1) The list's groups: a plain heading above the first page of each. Names and what goes where are the
-- mockup's, which Shweep took as the start (26 Nov: "This looks great!").
-- (2.0.0-beta3) System starts at Keybindings now that General sits at the top of the list, above every heading.
local GROUPS = { { L["Look"], "look" }, { L["Organize"], "sections" }, { L["Helpers"], "automation" }, { L["System"], "keys" } }
local GROUP_AT = {}
for _, g in ipairs(GROUPS) do GROUP_AT[g[2]] = g[1] end
Panel.GROUPS = GROUPS
-- (1.9.0-beta8, Shweep: "in each's header in settings and in the settings left hand can each also get their icon") the
-- sub-pages' icons, one color like the text, before the name in the list and in the page's heading
local MEDIA_PATH = "Interface\\AddOns\\BagSmith\\Media\\"
Panel.PAGE_ICON = {
	dynamic = MEDIA_PATH .. "ui-dynamic.tga", custom = MEDIA_PATH .. "ui-sliders.tga", globalsections = MEDIA_PATH .. "ui-globe.tga",
	bagcols = MEDIA_PATH .. "mark.tga", bankcols = MEDIA_PATH .. "ui-bank.tga", globalcols = MEDIA_PATH .. "ui-globe.tga",
	bagsheets = MEDIA_PATH .. "mark.tga", banksheets = MEDIA_PATH .. "ui-bank.tga", globalsheets = MEDIA_PATH .. "ui-globe.tga",
	loothelper = MEDIA_PATH .. "ui-pouch.tga", dehelper = MEDIA_PATH .. "ui-disenchant.tga",
	iconcorners = MEDIA_PATH .. "ui-set-corners.tga", specialbags = MEDIA_PATH .. "ui-set-specialbag.tga",   -- (2.3.0-beta4)
	-- (1.9.0-beta10, Shweep's concepts) the main pages
	general = MEDIA_PATH .. "ui-set-general.tga", look = MEDIA_PATH .. "ui-set-style.tga", icons = MEDIA_PATH .. "ui-set-icons.tga",
	window = MEDIA_PATH .. "ui-set-windows.tga", sections = MEDIA_PATH .. "ui-set-sections.tga", columns = MEDIA_PATH .. "ui-set-columns.tga",
	sheets = MEDIA_PATH .. "ui-set-sheets.tga", sorting = MEDIA_PATH .. "ui-set-filter.tga", automation = MEDIA_PATH .. "ui-set-auto.tga",
	keys = MEDIA_PATH .. "ui-set-keys.tga", plugins = MEDIA_PATH .. "ui-set-plugins.tga", profile = MEDIA_PATH .. "ui-set-profile.tga",
	addons = MEDIA_PATH .. "ui-set-addons.tga",   -- (1.10.0-beta9, Shweep: "go w/ first icon") three blocks and a fourth set apart
	advanced = MEDIA_PATH .. "ui-set-advanced.tga",
}
-- (1.9.0-beta10, Shweep: "all these icons in settings should use the accent color - but dimmed") the accent, dimmed;
-- the open page's in the list at full strength
Panel.ICON_DIM = 0.65
function Panel.IconColor(tex, full)
	local r, g, b = Skins:Accent()
	tex:SetVertexColor(r, g, b, full and 1 or Panel.ICON_DIM)
end
-- (beta9, Shweep: "BagSmith icon is not centered vertically well") the mark's art sits a touch high in its square
Panel.ICON_NUDGE = { [MEDIA_PATH .. "mark.tga"] = -1 }
-- a page's first heading, with its icon
function Panel:PageHead(text, page)
	local icon = Panel.PAGE_ICON[page]
	return self:Head(text, icon and { headIcon = icon, noIcon = true } or nil)
end
-- (1.8.0-beta18) What's New's "Settings > ..." links find their page by its name here (About & Support too).
function Panel:PageLabels()
	if not self.labels then
		self.labels = {}
		-- (2.0.0-beta1) Loot Helper and Disenchant Helper are pages of their own now, but older What's New notes say
		-- "Settings > Automations > Loot Helper": here they are still named under Automations, so those links open them
		local WAS_UNDER = { loothelper = "automation", dehelper = "automation" }
		-- (2.8.0-beta1) in English, as the notes are
		for _, p in ipairs(PAGES) do self.labels[#self.labels + 1] = { p[1], p.en, WAS_UNDER[p[1]] or p[3] } end
		self.labels[#self.labels + 1] = { "about", "About & Support" }
		-- (2.0.0-beta10) and the four pages named for sheets until then: older notes that say "Settings > Sheets > Bag
		-- Sheets" still open them
		for _, old in ipairs({ { "sheets", "Sheets" }, { "bagsheets", "Bag Sheets", "sheets" }, { "banksheets", "Bank Sheets", "sheets" }, { "globalsheets", "Global Inv Sheets", "sheets" } }) do
			self.labels[#self.labels + 1] = old
		end
	end
	return self.labels
end
-- (1.8.0-beta18, Shweep, after FlareUI) A small soft-blue "NEW" beside what this release added: its pages in the list on
-- the left, and the headings and settings on them. A page's tags go once it has been opened, from the next time
-- Settings opens (so they don't vanish while you look). Kept per account (BagSmithDB.newSeen), per release; a release
-- other than NEW.release shows none, so the list is replaced each release. heads and keys name the page they're on.
-- (1.9.0-beta1) 1.9's list (1.8's: Style, Item Icons and Profile; Special Bag Slot Indicators, Shared Between Characters;
-- Text Size, Font, Gold Frame for Quest Items).
-- (1.9.1-beta3, Shweep: "point releases getting new tags would be good going forward as well") A point release adds its
-- own entries under added["x.y.z"]; the lists above are the release's own (x.y.0). A page remembers the version it was
-- last opened at (newSeen[release][page] = "1.9.1"; an older save's true reads as x.y.0), and it and its entries show
-- NEW while it holds anything added after that: a 1.9.1 setting on a page opened in 1.9.0 is NEW, the rest there isn't.
-- Someone coming straight from an older release sees all of them.
-- (1.10.0-beta12) 1.10's list, with its What's New card. Other Addons' page (Addon Sources) and each of its switches;
-- Custom Sections (the rule editor, the examples) and its last card; Sections, for All Items in its list.
-- (1.11.0-beta4) 1.11's list, with its What's New card (1.10's: Addon Sources and its switches, Custom Sections' rule
-- editor and New Section..., Sections for All Items; 1.10.1's Auto-Close Bags I Opened, which 1.11 moved). The
-- Auto-Open and Auto-Close card and its When I Leave choice on Automations; the Special Bag list on Item Icons;
-- Sections on a Sheet... on Custom Sections. No page is new.
-- (2.0.0-beta11) 2.0's list, with its What's New card (1.11's: the Auto-Open and Auto-Close card and its When I Leave
-- choice, the Special Bag list, Sections on a Sheet...). Icons on the tabs: Tab Type, Tab Position and Along the
-- Bottom on Style, and the folded card that holds them, named by its key (the page, a slash, its title), so Style
-- wears a tag in the list and the card on its line. And Quick Setup, the button above the list: it is no page, so its
-- tag is kept under a name of its own ("quicksetup") and goes once Quick Setup has been opened (Shweep, asked how it
-- would fit: "yes centered is fine": the tag inside the button at its right end, the words staying centered).
Panel.NEW = {
	-- (2.1.0-beta1) 2.1's: Hide the Clean Up Button, on Style. (2.0's list, for the record: the Tabs page's three tab rows and
	-- its folded Placement, Collapsing & Hiding card, and Quick Setup's button.)
	-- (2.2.0-beta1) 2.2's: the Gear Upgrades card on Addon Sources and its Upgrade Source; Hide the Free Slot Counts and
	-- Hide the Bag Bar Button on Style. (2.1's: Hide the Clean Up Button.) (2.2.0-beta4) and Brighten on Mouseover, inside
	-- the folded Opacity, Fading & Combat card on Windows (the card's line wears the tag while it's folded).
	-- (2.3.0-beta1) 2.3's: Dim Junk Look inside the folded Icon Size & Dimming card on Item Icons; Show Empty Pinned
	-- Sections inside the folded Pinned Sections card on Sections. (2.2's: the Gear Upgrades card and Upgrade Source,
	-- Hide the Free Slot Counts, Hide the Bag Bar Button, Brighten on Mouseover and its Opacity, Fading & Combat card.)
	-- (2.3.0-beta2) Dim Junk's four cards (their key, __dimJunk) in place of Dim Junk Look, in the same card.
	-- (2.3.0-beta2) and Auto Width, Icons Across and Auto Height inside the folded Width & Height card on Windows
	-- (2.3.0-beta3) Dim Junk's card is Junk & Unusable Items now (Icon Size & Dimming became two cards); (2.3.0-beta4) and
	-- Item Icons' At a Glance now, open on the page, so the row carries the tag; Item Icons' two sub-pages are new
	-- (2.4.0-beta1) 2.4's: Keys in Recent Items, inside the folded Recent Items Options card on Dynamic Sections. (2.3's:
	-- Item Icons' two sub-pages; the Pinned Sections and Width & Height cards; Dim Junk's cards, Show Empty Pinned
	-- Sections, Auto Width, Auto Height, Icons Across.)
	-- (2.5.0-beta18) 2.5's: All Tab Shows Combined on Sections and Recent Tab on Dynamic Sections, Teozard's
	-- (Shweep8/bagsmith#39 and #40). (2.4's: Keys in Recent Items and its Recent Items Options card.)
	-- (2.5.0-beta32, Shweep: "why doesn't Gamepad in Windows get a new tag for primary and secondary settings section?")
	-- and the Gamepad card on Windows (its line wears the tag while it's folded, and Windows' in the page list), Wrap
	-- Around at the Edges and Wrap Around To inside it, and the Move & Size Your Bags button (with the Controller UI on)
	-- (2.7.1-beta2, Shweep: "we had no new tags for 2.7 so should fix that", "this is second time that got missed") 2.6
	-- and 2.7.0 shipped with this list still naming 2.5, so nothing they added wore a tag. 2.7's: Hide the Blizzard's
	-- Bags Button, inside the folded Blizzard's Interface card on General (2.7.0); and from 2.7.1, View Button Opens
	-- Search inside the folded Gamepad card on Windows. (2.6 added no setting; 2.5's: All Tab Shows Combined, Recent Tab,
	-- the Gamepad card with Wrap Around at the Edges and Wrap Around To, and the Move & Size Your Bags button.) The 2.7.1-beta2
	-- test set now holds this list to the version in the TOC, and to what Settings draws.
	-- (2.8.0-beta1) 2.8's: Language, first on General. (2.7's: Hide the Blizzard's Bags Button and its card, Blizzard's
	-- Interface, on General; from 2.7.1, View Button Opens Search and its Gamepad card on Windows.)
	release = "2.8",
	pages = {},
	heads = {},
	keys = { language = "general" },
	buttons = {},
	added = {},
}
-- (2.5.0-beta4) Settings > Windows > Controller
Panel.CONTROLLER_COLOR = { 0.70, 0.57, 0.94 }   -- #b392f0, the controller notes' soft lavender (the plan, decision 6)
Panel.CONTROLLER_ON = L["Controller UI is on"]
Panel.CONTROLLER_OFF = L["Controller UI is off"]
Panel.CONTROLLER_INTRO = L["BagSmith works with the game's Controller UI, which you turn on in the game's Options. Your gamepad then moves through your bags and bank, and the prompts under the window show which button does what."]
Panel.CONTROLLER_BUTTONS = {
	{ L["Select"], L["Picks an item up or puts it down, and opens or closes a section."] },
	{ L["Use"], L["Uses the item: eats or drinks it, equips gear, sells at a vendor, moves it to or from the bank."] },
	{ L["More Actions"], L["Opens the item's menu: split it, disenchant it, move it to a section, favorite it, share it in chat and more. On the toolbar, the window's own menu: clean up, sort each bag, move and size it, or lock your windows. On a bag slot, take the bag out or open its window."] },   -- (2.5.0-beta15)
	{ L["Shoulders"], L["Jump to the previous or next section."] },
	{ L["Triggers"], L["Move between your bags, your bank and the game's other open windows."] },
	{ L["Back"], L["Cancels a spell waiting for an item, puts back what you're holding, folds the Settings card or the characters in Global Inventory you're in, or closes the window."] },   -- (2.5.0-beta14)
	-- (2.7.1-beta2, Shweep: "add a View line to the Gamepad card") what View does, either way the switch above it stands
	{ L["View"], L["Moves your gamepad between the interface and your character, as it does everywhere in the game. With 'View Button Opens Search' on, it opens the search of the window you're in instead."] },
}
-- (2.7.1-beta2) View Button Opens Search (Panel.ROWS ctlViewSearch)
Panel.VIEW_SEARCH_HELP = L["Off, the View button is the game's: it moves your gamepad between the interface and your character. On, it opens the search of the BagSmith window you're in. Either way, picking a search box opens the keyboard."]
-- (2.5.0-beta5) The controller's fight rule as a lavender note wherever combat is set (Settings' In Combat group, Quick
-- Setup's Combat step): only while the Controller UI is on, and not while searching (as every callout).
function Panel.ControllerCombatNote(P)
	local ctl = ns.Controller
	if P.filter or not (ctl and ctl.On and ctl:On()) then return end
	P:MiniNote(L["With a Gamepad"], ctl.COMBAT_NOTE or "", { color = Panel.CONTROLLER_COLOR, icon = "ui-controller.tga" })
end
-- (2.5.0-beta12, Shweep: Move & Size, "can we make sure this is handled in Quick Setup too for Controller players") With
-- the Controller UI on, Settings > Windows has a button that moves and sizes the bags right on the screen (the controller
-- stays on Settings; A or B brings it back here), with a lavender note saying where else it starts. Not while searching.
Panel.MOVE_SIZE_TITLE = L["With a Gamepad"]
Panel.MOVE_SIZE_TEXT = L["Move and size your bags right on your screen with the D-pad. You can also start it from More Actions on the bags' toolbar."]
Panel.MOVE_SIZE_BUTTON = L["Move & Size Your Bags"]
-- (2.5.0-beta28) Wrap Around at the Edges and Wrap Around To (Panel.ROWS ctlWrap, ctlWrapTo)
Panel.WRAP_HELP = L["At the far end of a row or column, with nothing more that way, your gamepad goes round to the other end. Off, it stops at the edge."]
Panel.WRAP_TO_HELP = L["With your tabs at the side, going round can stay in your bags, back to the start of the line, or go out to the tab on that line."]
Panel.WRAP_OFF_WHY = L["Turn on Wrap Around at the Edges to choose this."]
Panel.WRAP_SIDE_WHY = L["This applies when your tabs are at the side."]
function Panel.WrapToWhy(db)
	db = db or {}
	if db.ctlWrap == false then return Panel.WRAP_OFF_WHY end
	if db.tabsHidden == true or not (db.tabPosition == "left" or db.tabPosition == "right") then return Panel.WRAP_SIDE_WHY end
	return nil
end
-- (2.5.0-beta32, Shweep: "add in Quick Setup on the dedicated Gamepad page and same in settings a Callout that if you
-- are using Controller - we highly suggest having 'Show Input Legend' enabled to fully realize all input functions
-- available to you at any given time") The game's input legend is what draws the prompts under BagSmith's windows; with
-- it off, nothing says what each button does. A lavender note in the Gamepad card and Quick Setup's Gamepad Setup (as
-- every callout: not while searching).
Panel.LEGEND_TITLE = L["Show Input Legend"]
Panel.LEGEND_TEXT = L["If you use a gamepad, we highly suggest turning on 'Show Input Legend' in the game's controller settings. It shows what every button does, wherever you are, so you can see everything you can do at any moment."]
function Panel.ControllerLegendNote(P)
	if P.filter then return end
	P:MiniNote(Panel.LEGEND_TITLE, Panel.LEGEND_TEXT, { color = Panel.CONTROLLER_COLOR, icon = "ui-controller.tga" })
end
function Panel.ControllerMoveSize(P)
	local ctl = ns.Controller
	if P.filter or not (ctl and ctl.On and ctl:On()) then return end
	P:MiniNote(Panel.MOVE_SIZE_TITLE, Panel.MOVE_SIZE_TEXT, { color = Panel.CONTROLLER_COLOR, icon = "ui-controller.tga" })
	P:Button(Panel.MOVE_SIZE_BUTTON, function()
		ctl:MoveSizeStart(ns.Window and ns.Window.main, { fromSetup = true, onEnd = function()
			if P.frame and P.frame:IsShown() and P.Refresh then P:Refresh() end
		end })
	end)
end
Panel.NEW_QUICK = "quicksetup"   -- what Quick Setup's tag is remembered under (not a page of Settings)
local NEW_KINDS = { "heads", "keys", "buttons" }   -- what a page holds besides itself
Panel.NEW_COLOR = { 0.55, 0.78, 1 }   -- the soft blue of What's New's links
-- (2.0.0-beta2, Shweep on beta1: "Can we give these maybe a Silver color or something to help them standout a little?")
-- the list's four headings, in both looks (they were the muted color)
Panel.GROUP_COLOR = { 0.78, 0.80, 0.84, 1 }
-- (2.0.0-beta2) a contributor's name on About: the soft blue of BagSmith's links (Shweep: "perfect I like that color choice")
Panel.NAME_COLOR = "|cff8cc8ff"
-- (2.0.0-beta1) what the Quick Setup button says while the setup is not built yet
Panel.QUICK_SOON = "Quick Setup is coming in a later 2.0 beta."
local function release() return tostring(ns.version or ""):match("^(%d+%.%d+)") end
-- The point version running ("1.9.1" in 1.9.1-beta3), and a version's patch number (true, from an older save: 0).
local function point() return tostring(ns.version or ""):match("^(%d+%.%d+%.%d+)") end
local function patchOf(v)
	if v == true then return 0 end
	return tonumber(type(v) == "string" and v:match("^%d+%.%d+%.(%d+)") or nil) or 0
end
Panel.NewPatchOf = patchOf
-- Every entry on a page, as { kind, id, patch } (pages: the page itself), up to the version running.
local function entriesOn(N, page)
	local out, cur = {}, patchOf(point())
	local function scan(list, patch)
		if patch > cur then return end
		if list.pages and list.pages[page] then out[#out + 1] = { "pages", page, patch } end
		for _, kind in ipairs(NEW_KINDS) do
			for id, pg in pairs(list[kind] or {}) do if pg == page then out[#out + 1] = { kind, id, patch } end end
		end
	end
	scan(N, 0)
	for ver, list in pairs(N.added or {}) do scan(list, patchOf(ver)) end
	return out
end
-- (2.8.0-beta1) The page an entry of one list is on. A heading or a button is asked for by the name it is drawn with,
-- in the language in use; the lists above name them in English ("general/Blizzard's Interface": the page, its card).
local function pageIn(list, kind, id)
	if not list then return nil end
	if list[id] or (kind ~= "heads" and kind ~= "buttons") then return list[id] end
	for en, page in pairs(list) do
		local at, title = en:match("^(%l+/)(.+)$")
		if (at or "") .. L[title or en] == id then return page end
	end
end
-- An entry's page and the patch that added it, or nil.
local function entryOf(N, kind, id)
	if id == nil then return nil end
	if kind == "pages" then if N.pages and N.pages[id] then return id, 0 end
	elseif pageIn(N[kind], kind, id) then return pageIn(N[kind], kind, id), 0 end
	local cur = patchOf(point())
	for ver, list in pairs(N.added or {}) do
		local pg = kind == "pages" and (list.pages and list.pages[id] and id) or (kind ~= "pages" and pageIn(list[kind], kind, id)) or nil
		if pg and patchOf(ver) <= cur then return pg, patchOf(ver) end
	end
end
-- The patch a page was last opened at, while Settings is open (nil: never).
function Panel:SeenPatch(page)
	local v = self.seenAtOpen and self.seenAtOpen[page]
	if v == nil then return nil end
	return patchOf(v)
end
function Panel:NewPage(page)
	local N = self.NEW
	if not (N and page and release() == N.release) then return false end
	local seen = self:SeenPatch(page)
	for _, e in ipairs(entriesOn(N, page)) do if seen == nil or e[3] > seen then return true end end
	return false
end
function Panel:IsNew(kind, id)
	local N = self.NEW
	if not (N and release() == N.release) then return false end
	local page, patch = entryOf(N, kind, id)
	if not page then return false end
	local seen = self:SeenPatch(page)
	return seen == nil or patch > seen
end
-- Listed for this release, seen or not (searching "new" finds these all release long).
function Panel:InRelease(kind, id)
	local N = self.NEW
	return (N and release() == N.release and entryOf(N, kind, id) ~= nil) and true or false
end
-- (1.8.0-beta19, after FlareUI) A first install: nothing is new to this player.
function Panel:MarkAllNewSeen()
	local N = self.NEW
	local pages = {}
	for page in pairs(N and N.pages or {}) do pages[page] = true end
	for _, list in pairs(N and N.added or {}) do
		for page in pairs(list.pages or {}) do pages[page] = true end
		for _, kind in ipairs(NEW_KINDS) do for _, pg in pairs(list[kind] or {}) do pages[pg] = true end end
	end
	for _, kind in ipairs(NEW_KINDS) do for _, pg in pairs(N and N[kind] or {}) do pages[pg] = true end end
	for page in pairs(pages) do self:MarkPageSeen(page) end
end
-- (1.8.0-beta20) /bs new reset: this release's tags show again, as just after an update (at once, if Settings is open).
function Panel:ResetNewForTesting()
	local N = self.NEW
	if N and type(BagSmithDB) == "table" and type(BagSmithDB.newSeen) == "table" then BagSmithDB.newSeen[N.release] = nil end
	if self.frame and self.frame:IsShown() then self:SnapshotNew(); self:SyncNav(); self:Refresh() end
end
-- The tags showing while Settings is open: what was seen when it opened.
function Panel:SnapshotNew()
	local N, t = self.NEW, {}
	local seen = N and type(BagSmithDB) == "table" and type(BagSmithDB.newSeen) == "table" and BagSmithDB.newSeen[N.release]
	if type(seen) == "table" then for k, v in pairs(seen) do t[k] = v end end
	self.seenAtOpen = t
end
function Panel:MarkPageSeen(page)
	local N = self.NEW
	if not (N and page and release() == N.release and type(BagSmithDB) == "table") then return end
	if #entriesOn(N, page) == 0 then return end   -- (nothing listed there: nothing to remember)
	if type(BagSmithDB.newSeen) ~= "table" then BagSmithDB.newSeen = {} end
	local t = BagSmithDB.newSeen[N.release]
	if type(t) ~= "table" then t = {}; BagSmithDB.newSeen[N.release] = t end
	t[page] = point() or true   -- (1.9.1-beta3) the version it was opened at
end
-- The tag itself, on owner, just right of anchor (x on screen, from its left). Blizzard's NEW label (the game's own soft
-- blue with its glow, as FlareUI shows it), smaller and with its text at the left; a plain soft-blue NEW where the
-- game has no such template.
local NEW_SCALE = 0.65
local function makeTag(owner)
	local ok, b = pcall(CreateFrame, "Frame", nil, owner, "NewFeatureLabelNoAnimateTemplate")
	if ok and b and b.Label then
		b:SetScale(NEW_SCALE)
		b.Label:ClearAllPoints(); b.Label:SetPoint("LEFT")
		if b.BGLabel then b.BGLabel:ClearAllPoints(); b.BGLabel:SetPoint("LEFT", 0.5, -0.5) end
		if b.Glow then b.Glow:ClearAllPoints(); b.Glow:SetPoint("TOPLEFT", b.Label, -6, 4); b.Glow:SetPoint("BOTTOMRIGHT", b.Label, 6, -4) end
		b.scaled = true
		return b
	end
	if ok and b and b.Hide then b:Hide() end
	local t = owner:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	t:SetText(L["NEW"]); t:SetTextColor(unpack(Panel.NEW_COLOR))
	return t
end
local function tagWidth(t)
	if t.scaled then return math.ceil((t.Label:GetStringWidth() or 16) * NEW_SCALE) end
	return t:GetStringWidth() or 24
end
local function newTag(owner, show, anchor, x)
	if not show then if owner.newTag then owner.newTag:Hide() end return end
	local t = owner.newTag
	if not t then t = makeTag(owner); owner.newTag = t end
	t:ClearAllPoints(); t:SetPoint("LEFT", anchor, "LEFT", t.scaled and x / NEW_SCALE or x, 0)
	t:Show()
end
Panel.NewTag = newTag
Panel.NewTagWidth = tagWidth   -- (1.9.8-beta3) What's New wraps its update buttons by their real widths

-- (2.0.0-beta10, Shweep on Quick Setup's first page: "maybe should just be bold blue/silver color links?") A plain
-- link: words in the soft blue of BagSmith's links, brighter and underlined under the pointer. The same in both
-- skins. Its go is what a click does, its tip what it says when pointed at. (2.0.0-beta11) Made here, where Settings'
-- rows can use it too: inside Quick Setup, Reload Interface beside the Skin choice is one, and so are Back and Skip
-- Step.
function Panel.Link(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(18)
	b.label = fs(b, "GameFontNormal", "CENTER"); b.label:SetPoint("CENTER")
	b.line = b:CreateTexture(nil, "ARTWORK"); b.line:SetTexture("Interface\\Buttons\\WHITE8X8"); b.line:SetHeight(1)
	b.line:SetPoint("TOPLEFT", b.label, "BOTTOMLEFT", 0, -1); b.line:SetPoint("TOPRIGHT", b.label, "BOTTOMRIGHT", 0, -1)
	b.isLink = true
	function b:Paint(hot)
		local c = Panel.NEW_COLOR
		if hot then self.label:SetTextColor(0.82, 0.92, 1) else self.label:SetTextColor(c[1], c[2], c[3]) end
		self.line:SetVertexColor(0.82, 0.92, 1, 1); self.line:SetShown(hot and true or false)
	end
	b:SetScript("OnEnter", function(self)
		self:Paint(true)
		if self.tip and ns.HelpTipsOK and ns.HelpTipsOK() then
			GameTooltip:SetOwner(self, "ANCHOR_TOP"); ns.TipText(GameTooltip, self.tip); GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function(self) self:Paint(false); GameTooltip:Hide() end)
	b:SetScript("OnClick", function(self) if self.go then self.go(self) end end)
	b:Paint(false)
	return b
end

local PARENT, HAS_SUBS = {}, {}
for _, p in ipairs(PAGES) do if p[3] then PARENT[p[1]] = p[3]; HAS_SUBS[p[3]] = true end end
-- (2.0.0-beta1) 22 (was 28): four group headings join the list, and at 22 it still keeps its full spacing with a
-- page's three sub-pages open, in both looks, which is what the window's height has been chosen for since 1.9.0-beta6
local NAV_STEP = 22
-- (1.5.4) The side menu's room runs from its top to just above About & Support (those two buttons, their margins and a
-- gap). If its entries ever don't fit there (pages added later), the spacing tightens, down to NAV_MIN_STEP, and past
-- that the list scrolls with the mouse wheel, small arrows showing there's more. Today everything fits at full spacing.
-- (2.0.0-beta1) The list now ends above the footer (NAV_RESERVE: the footer and a gap; it was the two stacked buttons),
-- and starts under the Quick Setup button (NAV_TOP).
local NAV_BTN_H, NAV_MIN_STEP, NAV_RESERVE = 22, 20, FOOT_H + 12
local NAV_TOP = 36   -- (2.0.0-beta2) 36 (was 32): 4 px above Quick Setup

function Panel:Create()
	if self.frame then return end
	local f = CreateFrame("Frame", "BagSmithSettings", UIParent, "BackdropTemplate")
	-- (2.5.0-beta14, Shweep: "in global settings is there a way to open and close the accordion?") With a controller, B
	-- inside an open folded card folds it, the choice going back to its line; B anywhere else closes Settings as before
	f.ctlBack = function() if Panel:FoldFromInside() then return true end f:Hide(); return true end
	-- (2.5.0-beta19) the strip under it says which: Fold inside an open card, else Close
	f.ctlBackWord = function() return Panel:FoldFromInside(true) and ns.Controller and ns.Controller.FOLD_WORD or nil end
	-- (2.7.1-beta2, Shweep: "it's difficult to scroll thru a settings page without being forced right to footer buttons")
	-- its page is rows from top to bottom: Up and Down go through them all, in view or not, before the footer
	f.ctlPage = true
	if ns.Controller and ns.Controller.WatchWindow then ns.Controller:WatchWindow(f) end   -- (2.5.0-beta5) with a controller
	f:SetSize(WIN_W, WIN_H)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	self.frame = f

	-- Title bar
	local drag = CreateFrame("Frame", nil, f)
	drag:SetPoint("TOPLEFT", 0, 0); drag:SetPoint("TOPRIGHT", 0, 0); drag:SetHeight(46)
	drag:EnableMouse(true); drag:RegisterForDrag("LeftButton")
	local title = CreateFrame("Frame", nil, f)
	title:SetPoint("TOPLEFT", 12, -10); title:SetPoint("TOPRIGHT", -12, -10); title:SetHeight(28)
	title:SetFrameLevel(drag:GetFrameLevel() + 2)
	drag:SetScript("OnDragStart", function() f:StartMoving() end)
	drag:SetScript("OnDragStop", function()
		f:StopMovingOrSizing()
		local point, _, rel, x, y = f:GetPoint(1)
		if point then ns:Set("settingsPoint", { point, "UIParent", rel, math.floor(x + 0.5), math.floor(y + 0.5) }, true) end
	end)
	title.band = f:CreateTexture(nil, "BACKGROUND")
	title.band:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -4); title.band:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
	title.band:SetPoint("BOTTOM", title, "BOTTOM", 0, -11)   -- (1.9.0-beta20) down to the header's line (was -8: a gap)
	title.band:SetTexture("Interface\\Buttons\\WHITE8X8"); title.band:SetVertexColor(1, 1, 1, 0.045)
	local mark = title:CreateTexture(nil, "ARTWORK"); mark:SetSize(16, 16); mark:SetPoint("LEFT", 2, 0)
	mark:SetTexture("Interface\\AddOns\\BagSmith\\Media\\mark.tga"); self.mark = mark
	f.title = fs(title, "GameFontNormal"); f.title:SetPoint("LEFT", mark, "RIGHT", 8, 0); f.title:SetText(L["BagSmith Settings"])
	f.sub = fs(title); f.sub:SetPoint("LEFT", f.title, "RIGHT", 10, 0)
	local close = ns.IconButton(title, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Close"], function() Panel:Hide() end)
	ns.WindowCloseIcon(close)   -- (2.0.0-beta19) the larger X every window's close button wears
	close:SetPoint("RIGHT", 4, 0)
	-- Search every page, to the right of the profile line (both skins).
	local search = CreateFrame("EditBox", "BagSmithSettingsSearch", title, "SearchBoxTemplate")
	search:SetSize(SEARCH_W, 20); search:SetPoint("RIGHT", title, "RIGHT", -30, 0); search:SetAutoFocus(false)
	search:SetScript("OnTextChanged", function(box)
		if SearchBoxTemplate_OnTextChanged then SearchBoxTemplate_OnTextChanged(box) end
		Panel:SetQuery(box:GetText())
	end)
	search:SetScript("OnEscapePressed", function(box) box:SetText(""); box:ClearFocus() end)
	-- (2.5.0-beta12) the controller keyboard: its title strip, and suggestions from the pages' and settings' names
	search.bsSearch, search.bsTitle = true, L["Search Settings"]
	search.bsSuggest = function() return { names = Panel.SearchNames() } end
	f.search = search
	f.sub:SetPoint("RIGHT", search, "LEFT", -12, 0)   -- a long profile name shortens instead of running under it

	-- Category list on the left
	local nav = CreateFrame("Frame", nil, f)
	nav:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
	nav:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 12, FOOT_H + 12)   -- (2.0.0-beta1) above the footer (was 14 from the bottom)
	nav:SetWidth(NAV_W)
	nav.line = nav:CreateTexture(nil, "ARTWORK"); nav.line:SetPoint("TOPRIGHT", 0, 0); nav.line:SetPoint("BOTTOMRIGHT", 0, 0); nav.line:SetWidth(1)
	-- (1.5.4) scrolling, for when the entries don't fit (see NAV_RESERVE); the arrows show only then
	nav:EnableMouseWheel(true)
	nav:SetScript("OnMouseWheel", function(_, delta)
		Panel.navOffset = (Panel.navOffset or 0) - delta
		Panel.navFollowPage = Panel.page   -- the reader is scrolling: don't snap back to the open page
		Panel:SyncNav()
	end)
	nav.moreUp = nav:CreateTexture(nil, "OVERLAY"); nav.moreUp:SetSize(10, 10)
	nav.moreUp:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-chev-down.tga"); nav.moreUp:SetTexCoord(0, 1, 1, 0); nav.moreUp:Hide()
	nav.moreDown = nav:CreateTexture(nil, "OVERLAY"); nav.moreDown:SetSize(10, 10)
	nav.moreDown:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-chev-down.tga"); nav.moreDown:Hide()
	-- navButtons: the pages' buttons, in the list's order. (2.0.0-beta1) navRows: every row of the list, the groups'
	-- headings among them (a heading is a row, not a button).
	self.nav, self.navButtons, self.navRows = nav, {}, {}
	-- (2.0.0-beta1) Quick Setup, above the list. The setup itself came last in 2.0's betas (Shweep, 29 Nov: "the setup
	-- button can be there and do nothing"), so until 2.0.0-beta9 it was dimmed, did nothing, and said so when pointed
	-- at. (2.0.0-beta9) Frames/QuickSetup.lua is the setup: the button opens it. Should that file ever fail to load,
	-- the button is dimmed as before.
	f.quick = ns.TextButton(nav, L["Quick Setup"], NAV_W - 10, function() if Panel.QuickSetup then Panel:QuickSetup() end end)
	f.quick:SetHeight(22); f.quick:SetPoint("TOPLEFT", 0, -4)   -- (2.0.0-beta2, Shweep on beta1: "some space above it, maybe 3-5px")
	f.quick.ready = Panel.QuickSetup ~= nil
	f.quick.tip = f.quick.ready and L["Set up the basics in a few quick picks"] or Panel.QUICK_SOON
	if not f.quick.ready then f.quick:SetAlpha(0.5) end
	for _, page in ipairs(PAGES) do
		-- a group's heading: a row of the list like any other, but only words (not a button to press)
		if GROUP_AT[page[1]] then
			local g = CreateFrame("Frame", nil, nav)
			g:SetHeight(NAV_BTN_H)
			g.text = fs(g, "GameFontNormalSmall"); g.text:SetPoint("BOTTOMLEFT", 8, 4); g.text:SetText(GROUP_AT[page[1]])
			g.group = GROUP_AT[page[1]]
			self.navRows[#self.navRows + 1] = g
		end
		local b = CreateFrame("Button", nil, nav)
		b:SetHeight(26)   -- (placed by SyncNav: sub-pages show only under the open page)
		b.text = fs(b); b.text:SetText(page[2])
		local icon = Panel.PAGE_ICON[page[1]]
		if icon then
			b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(14, 14); b.icon:SetTexture(icon)
			-- (beta9) a little less indent, so the longer names leave room for a NEW tag
			b.icon:SetPoint("LEFT", page[3] and 18 or 8, Panel.ICON_NUDGE[icon] or 0)
			b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, -(Panel.ICON_NUDGE[icon] or 0))
		else
			b.text:SetPoint("LEFT", page[3] and 24 or 10, 0)
		end
		b.parent = page[3]
		if HAS_SUBS[page[1]] then
			-- A page with sub-pages: a small arrow, right when folded, down when open. (1.9.0-beta22, Shweep: "pull in the
			-- carrots closer to the words so the new fits better beside them") just after the page's name, not at the
			-- row's right, so every NEW tag lines up at the right edge.
			b.arrow = b:CreateTexture(nil, "ARTWORK"); b.arrow:SetSize(10, 10); b.arrow:SetPoint("LEFT", b.text, "RIGHT", Panel.NAV_ARROW_GAP, 0)
		end
		b.bar = b:CreateTexture(nil, "ARTWORK"); b.bar:SetPoint("TOPLEFT", 0, -4); b.bar:SetPoint("BOTTOMLEFT", 0, 4); b.bar:SetWidth(3)
		b.bar:SetTexture("Interface\\Buttons\\WHITE8X8")
		b:SetHighlightTexture("Interface\\Buttons\\WHITE8X8"); b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.05)
		ns.HoverWash(b, 0.05)   -- Modern: a clearer hover
		b.page = page[1]
		b:SetScript("OnClick", function(btn) Panel:ShowPage(btn.page) end)
		self.navButtons[#self.navButtons + 1] = b
		self.navRows[#self.navRows + 1] = b
	end

	-- (2.0.0-beta1, Shweep, 26 Nov: "Header is fine for 1.11, footer in 2.0") A fixed footer across the bottom: the
	-- version at its left, What's New and About & Support at its right. They were two buttons stacked under the page
	-- list, and the version sat in the header beside the profile. The same in both looks.
	local foot = CreateFrame("Frame", nil, f)
	foot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 12, 8); foot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 8)
	foot:SetHeight(FOOT_H - 4)
	foot.line = foot:CreateTexture(nil, "ARTWORK"); foot.line:SetPoint("TOPLEFT", 0, 0); foot.line:SetPoint("TOPRIGHT", 0, 0); foot.line:SetHeight(1)
	f.foot = foot
	f.version = fs(foot); f.version:SetPoint("LEFT", 2, -1)
	-- About & Support at the right end; What's New before it.
	f.about = ns.TextButton(foot, L["About & Support"], 120, function() Panel:ShowPage("about") end)
	f.about:SetHeight(22)
	f.about:SetWidth(math.max(60, math.ceil(f.about.label:GetStringWidth() or 0) + 20))
	f.about:SetPoint("RIGHT", foot, "RIGHT", 0, -1)
	f.about.tip = L["Version, Discord and support links"]
	-- (1.9.2-beta1, Shweep) NEW while an update has notes you haven't opened, until you click it
	f.whatsNew = ns.TextButton(foot, L["What's New"], 90, function()
		if ns.WhatsNew.MarkButtonSeen then ns.WhatsNew:MarkButtonSeen() end
		Panel:SyncWhatsNewTag()
		ns.WhatsNew:ShowLatest()
	end)
	f.whatsNew:SetHeight(22)
	f.whatsNew.baseW = math.max(60, math.ceil(f.whatsNew.label:GetStringWidth() or 0) + 20)
	f.whatsNew:SetWidth(f.whatsNew.baseW)
	f.whatsNew:SetPoint("RIGHT", f.about, "LEFT", -6, 0)
	f.whatsNew.tip = L["What's new in this version of BagSmith"]

	-- Page content on the right, scrolling if needed
	local scroll = CreateFrame("ScrollFrame", "BagSmithSettingsScroll", f, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", nav, "TOPRIGHT", 16, 0)
	scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -34, FOOT_H + 12)   -- (2.0.0-beta1) above the footer
	local sb = scroll.ScrollBar
	if sb then
		for _, key in ipairs({ L["Back"], L["Forward"], "ScrollUpButton", "ScrollDownButton" }) do
			local btn = sb[key] or _G[(sb:GetName() or "") .. key]
			if btn then btn:SetAlpha(0); btn:EnableMouse(false) end
		end
	end
	-- The mouse wheel moves a couple of rows at a time (the template moves
	-- half a page, which skipped whole sections).
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(s, delta)
		local range = s.GetVerticalScrollRange and s:GetVerticalScrollRange() or 0
		local new = math.max(0, math.min(range, (s:GetVerticalScroll() or 0) - delta * WHEEL_STEP))
		if s.ScrollBar and s.ScrollBar.SetValue then s.ScrollBar:SetValue(new) end
		s:SetVerticalScroll(new)
		Panel:SyncHeadShade()
	end)
	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(1, 1)
	scroll:SetScrollChild(child)
	f.child, self.scroll = child, scroll
	-- (1.9.0-beta20, Shweep: "when you scroll in settings things scroll under the header... a soft shadow or line there
	-- would help give the header some indication of existing") A line in the skin's line color under the header, across
	-- the window, where the page is cut off (Modern's title band reaches down to it); and under it, over the page, a soft
	-- shadow that shows once the page is scrolled, fading in over its first pixels. Above the page's own rows.
	local shade = CreateFrame("Frame", nil, f)
	shade:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 1)
	shade:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 22, 1)
	shade:SetHeight(Panel.HEAD_SHADE_H + 1)
	shade:SetFrameLevel(scroll:GetFrameLevel() + 50)
	shade.line = shade:CreateTexture(nil, "ARTWORK")
	shade.line:SetPoint("TOPLEFT", 0, 0); shade.line:SetPoint("TOPRIGHT", 0, 0); shade.line:SetHeight(1)
	shade.fade = shade:CreateTexture(nil, "ARTWORK")
	shade.fade:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-shade.tga")
	shade.fade:SetPoint("TOPLEFT", nav, "TOPRIGHT", 1, 0); shade.fade:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, 0)
	shade.fade:SetHeight(Panel.HEAD_SHADE_H)
	shade.fade:SetVertexColor(0, 0, 0, 0.55)
	shade.fade:SetAlpha(0)
	f.headShade = shade
	scroll:HookScript("OnVerticalScroll", function() Panel:SyncHeadShade() end)
	self.pools = { note = {}, notebox = {}, steps = {}, toggles = {}, more = {}, pick = {}, caption = {}, cornerCards = {}, head = {}, check = {}, seg = {}, step = {}, dropdown = {}, list = {}, text = {}, edit = {}, btn = {}, color = {}, profiles = {}, cmd = {}, bind = {}, about = {}, csec = {}, csechead = {}, moved = {}, gset = {}, ptitle = {}, pagetitle = {}, listhead = {}, card = {}, sep = {}, plug = {}, pnotice = {}, feat = {}, sub = {}, fold = {}, foldbox = {}, vrule = {}, mininote = {}, kicker = {} }   -- (1.6.0) sub: sub-headings inside a card; (2.0.0-beta32) fold, foldbox: a folded card inside a card, and its box; (beta33) vrule: the rule between two rows side by side; (2.3.0-beta3) mininote: a small callout inside a card (Panel:MiniNote)
	-- (2.0.0-beta1) the first page of the list: Style then. (2.0.0-beta3, Shweep: "yes open on General") General leads
	-- the list again, so a Settings with no page opened before opens on General.
	self.page = self.page or "general"
	table.insert(UISpecialFrames, "BagSmithSettings")
	ns:CombatWindow(f)   -- (1.5.6) fades in combat like the bags window
	-- The Settings icon follows the window itself, however it opens or closes
	-- (Esc closes it directly, without going through Panel:Hide).
	local function syncIcon() local m = ns.Window.main; if m and m.btnSettings then m.btnSettings:SetActive(f:IsVisible() and true or false) end end
	f:HookScript("OnShow", syncIcon); f:HookScript("OnHide", syncIcon)
	-- Closing Settings stops a waiting "Press a key..." (nothing is bound).
	f:HookScript("OnHide", function() if ns.KeyBinds then ns.KeyBinds:CancelCapture() end end)
	-- (2.0.0-beta9) and ends Quick Setup, however the window closed (Esc closes it directly): the next time it opens,
	-- it is Settings
	f:HookScript("OnHide", function() if Panel.wizard then Panel.wizard:Leave() end end)
	local function modernLook(fr)
		Skins:ApplyBackdrop(fr)
		local s = Skins:Current()
		fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)   -- fully opaque: nothing should show through Settings
	end
	-- Classic: Blizzard's window frame with the BagSmith portrait; the title
	-- moves into the strip, the profile line sits below it, the category
	-- list starts under the portrait.
	self.classicSpec = {
		portrait = function() return "Interface\\AddOns\\BagSmith\\Media\\icon.tga" end,
		title = function() return Panel.wizard and Panel.wizard.TITLE or L["BagSmith Settings"] end,   -- (2.0.0-beta9) Quick Setup's while it runs
		close = function() Panel:Hide() end,
		hide = { mark, f.title, close, title.band },
		moves = {
			{ title, function() title:ClearAllPoints(); title:SetPoint("TOPLEFT", f, "TOPLEFT", 66, -26); title:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -26) end },
			{ f.sub, function() f.sub:ClearAllPoints(); f.sub:SetPoint("LEFT", title, "LEFT", 0, 0); f.sub:SetPoint("RIGHT", f.search, "LEFT", -12, 0) end },
			{ nav, function() nav:ClearAllPoints(); nav:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -66); nav:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 12, FOOT_H + 12) end },
		},
		restore = function() modernLook(f) end,
	}
	Skins:Register(f, function(fr)
		modernLook(fr)
		Panel:ApplySkin()
		if ns.Classic then ns.Classic:Dress(fr, Panel.classicSpec, ns.Classic.IsOn()); ns.Classic:DressScrollBar(Panel.scroll, ns.Classic.IsOn()) end
	end)
	self:ApplyPosition()
end

-- (1.9.0-beta22) the gap between a page's name and its arrow in the side list
Panel.NAV_ARROW_GAP = 4
-- (1.9.0-beta20) the header's shadow: clear at the top of a page, full once scrolled HEAD_SHADE_RAMP px
Panel.HEAD_SHADE_H, Panel.HEAD_SHADE_RAMP = 10, 12
function Panel:SyncHeadShade()
	local shade = self.frame and self.frame.headShade
	if not (shade and self.scroll) then return end
	local y = tonumber(self.scroll:GetVerticalScroll()) or 0
	shade.fade:SetAlpha(math.max(0, math.min(1, y / Panel.HEAD_SHADE_RAMP)))
end

function Panel:ApplySkin()
	local s = Skins:Current()
	self.mark:SetVertexColor(unpack(s.heading))
	self.frame.title:SetTextColor(unpack(s.heading))
	self.frame.sub:SetTextColor(unpack(s.muted))
	self.nav.line:SetColorTexture(unpack(s.line))
	if self.frame.foot then self.frame.foot.line:SetColorTexture(unpack(s.line)); self.frame.version:SetTextColor(unpack(s.muted)) end   -- (2.0.0-beta1)
	if self.frame.headShade then self.frame.headShade.line:SetColorTexture(unpack(s.line)) end   -- (1.9.0-beta20)
	self:SyncNav()
end

-- (1.5.4) The height the side menu's entries can use: (2.0.0-beta1) from under Quick Setup down to just above the footer.
function Panel:NavRoom()
	local f, nav = self.frame, self.nav
	local _, rel, _, _, y = nav:GetPoint(1)
	local top = (rel == f) and -(y or 0) or (10 + 28 - (y or 0))   -- Classic anchors it to the window, Modern under the title
	return (f:GetHeight() or WIN_H) - top - NAV_RESERVE - NAV_TOP   -- (2.0.0-beta1) under Quick Setup, above the footer
end

-- (1.9.2-beta1, Shweep: "show a new by it's button in settings if there are new patches until you click that button")
function Panel:SyncWhatsNewTag()
	local b = self.frame and self.frame.whatsNew
	if not b then return end
	local show = ns.WhatsNew and ns.WhatsNew.ButtonNew and ns.WhatsNew:ButtonNew() or false
	newTag(b, show, b, 0)
	-- (2.0.0-beta1) in the footer the button is as wide as its words, and widens to hold the tag after them
	local base = b.baseW or b:GetWidth()
	if b.newTag and b.newTag:IsShown() then
		local tw = tagWidth(b.newTag)
		b:SetWidth(base + tw + 4)
		newTag(b, true, b, base - 6)
		if b.label then b.label:ClearAllPoints(); b.label:SetPoint("LEFT", b, "LEFT", 10, 0) end
	else
		b:SetWidth(base)
		if b.label then b.label:ClearAllPoints(); b.label:SetPoint("CENTER", b, "CENTER", 0, 0) end
	end
end
-- (2.0.0-beta11) NEW on the Quick Setup button while this release's Quick Setup has not been opened: inside the
-- button, 6 from its right edge, the words staying in its middle.
function Panel:SyncQuickTag()
	local b = self.frame and self.frame.quick
	if not b then return end
	newTag(b, b.ready and self:IsNew("buttons", "Quick Setup") or false, b, 0)
	if b.newTag and b.newTag:IsShown() then newTag(b, true, b, (b:GetWidth() or (NAV_W - 10)) - tagWidth(b.newTag) - 6) end
end
function Panel:SyncNav()
	self:SyncWhatsNewTag()
	self:SyncQuickTag()
	local s = Skins:Current()
	-- Sub-pages show under their page while it or one of them is open (not while searching).
	local open = not self.query and (PARENT[self.page] or (HAS_SUBS[self.page] and self.page)) or nil
	local list, cur = {}, nil
	for _, b in ipairs(self.navRows) do
	if b.group then
		-- (2.0.0-beta1) a group's heading: always in the list, quiet
		list[#list + 1] = b
		b.text:SetTextColor(unpack(Panel.GROUP_COLOR))
	else
		if not b.parent or b.parent == open then
			list[#list + 1] = b
			if b.page == self.page then cur = #list end
		else
			b:Hide()
		end
		if b.arrow then
			b.arrow:SetTexture("Interface\\AddOns\\BagSmith\\Media\\" .. (b.page == open and "ui-chev-down.tga" or "ui-chev-right.tga"))
			b.arrow:SetVertexColor(unpack(s.muted))
		end
		local on = b.page == self.page and not self.query   -- (no page is current while searching)
		b.text:SetTextColor(unpack(on and s.heading or s.muted))
		if b.icon then Panel.IconColor(b.icon, on) end
		-- (beta18) at the right of the page's row, as FlareUI has it
		newTag(b, self:NewPage(b.page), b, 0)
		if b.newTag and b.newTag:IsShown() then
			-- (beta9, Shweep: "pull them left a hair") at the row's right edge; (beta22) every row's at the same edge, the
			-- arrow now beside the page's name
			local x = (NAV_W - 10) - tagWidth(b.newTag)
			-- (1.9.0-beta8) a sub-page whose name reaches the tag shows none here: its page above and its heading say NEW
			local textEnd = (b.icon and ((b.parent and 18 or 8) + 14 + 4) or (b.parent and 24 or 10)) + (b.text:GetStringWidth() or 0)
				+ (b.arrow and (Panel.NAV_ARROW_GAP + 10) or 0)
			if b.parent and textEnd + 6 > x then newTag(b, false) else newTag(b, true, b, x) end
		end
		if on then b.bar:SetVertexColor(Skins:Accent()); b.bar:Show() else b.bar:Hide() end
	end
	end
	-- (1.5.4) Place them: full spacing when they fit above About & Support, tighter when not, and when even the tight
	-- spacing can't fit them all, a window of them that scrolls, keeping the open page in view when the page changes.
	local count, room = #list, self:NavRoom()
	local step, h, fit = NAV_STEP, NAV_BTN_H, count
	if count > 1 and (count - 1) * step + h > room then
		step = math.max(NAV_MIN_STEP, math.floor((room - h) / (count - 1)))
		h = math.min(NAV_BTN_H, step)
		fit = math.max(1, math.min(count, math.floor((room - h) / step) + 1))
	end
	local maxOff = count - fit
	local off = math.min(math.max(self.navOffset or 0, 0), maxOff)
	if cur and (self.navFollowPage ~= self.page or self.navLastFit ~= fit) then
		if cur - 1 < off then off = cur - 1 elseif cur > off + fit then off = cur - fit end
	end
	self.navOffset, self.navFollowPage, self.navLastFit = off, self.page, fit
	for idx, b in ipairs(list) do
		local k = idx - 1 - off
		if k >= 0 and k < fit then
			b:ClearAllPoints(); b:SetPoint("TOPLEFT", 0, -(NAV_TOP + k * step)); b:SetPoint("TOPRIGHT", -10, -(NAV_TOP + k * step))
			b:SetHeight(h); b:Show()
		else
			b:Hide()
		end
	end
	local nav = self.nav
	if nav and nav.moreUp then
		nav.moreUp:ClearAllPoints(); nav.moreUp:SetPoint("TOPRIGHT", nav, "TOPRIGHT", -14, -NAV_TOP + 8)
		nav.moreDown:ClearAllPoints(); nav.moreDown:SetPoint("TOPRIGHT", nav, "TOPRIGHT", -14, -(NAV_TOP + fit * step) + 2)
		nav.moreUp:SetVertexColor(unpack(s.muted)); nav.moreDown:SetVertexColor(unpack(s.muted))
		nav.moreUp:SetShown(off > 0); nav.moreDown:SetShown(off < maxOff)
	end
	if self.frame and self.frame.about then self.frame.about:SetActive(self.page == "about" and not self.query) end
end

function Panel:ApplyPosition()
	local f, p = self.frame, ns.db.settingsPoint
	f:ClearAllPoints(); f:SetPoint(p[1], UIParent, p[3], p[4], p[5])
	-- (1.8.0-beta6, Shweep) Settings keeps its own size: BagSmith's Scale shrinks the bags, bank and helpers, never the
	-- window you change it in (it stays clamped to the screen)
	f:SetScale(1)
end

function Panel:ShowPage(page)
	if self.wizard then self.wizard:Leave() end   -- (2.0.0-beta9) a page of Settings asked for: Quick Setup steps aside
	if page ~= self.page and ns.KeyBinds then ns.KeyBinds:CancelCapture() end   -- leaving a waiting "Press a key..."
	-- Opening a page ends a search.
	if self.query then self.query = nil; if self.frame and self.frame.search then self.frame.search:SetText("") end end
	self.page = page
	self:MarkPageSeen(page)   -- (beta18) its NEW tags go from the next time Settings opens
	self.scroll:SetVerticalScroll(0)
	self:SyncHeadShade()   -- (1.9.0-beta20)
	self:SyncNav()
	self:Refresh()
end

local ROW_W = WIN_W - 12 - NAV_W - 16 - 34 - 12   -- content width inside the page
-- Rows that belong to the setting above them (Recent Items' options) sit
-- slightly indented; rowW is the width the current row may use.
local INDENT = 18
local LIST_STRIPE, LIST_HOVER = 0.035, 0.07   -- reorder list rows: every other row, and the hovered row
local rowW, rowX = ROW_W, 0
-- (2.0.0-beta7, Shweep: "fix those two search oddities in this beta too") How far the rows being added are indented
-- under the setting they belong to (Panel:Indented), kept apart from where their card's rows start. rowX and rowW
-- always include it. It used to live only in rowX, which a heading sets outright: in search results a page's name
-- and a card's heading are drawn late, just before the first row that matches, and when that row was an indented one
-- they were drawn indented, the row itself lost its indent, the setting it belongs to was drawn outside the card, and
-- the card's later rows too. inset() is how a card says where its rows start; the indent in force is added to it.
local indent = 0
local function inset(x, w) rowX, rowW = x + indent, w - indent end
-- Every sub-section (each heading) sits on a card: the rows under a heading
-- are inset by CARD_PAD on a faint panel with a 1 px border, closed at the
-- next heading or the end of the page, with a small gap (CARD_GAP) before
-- the next heading. Inside a card, a hairline between one row and the next.
local CARD_PAD, CARD_GAP = 10, 8

local function hairline(self)
	local pool = self.pools.sep
	self.counts.sep = (self.counts.sep or 0) + 1
	local t = pool[self.counts.sep]
	if not t then t = self.frame.child:CreateTexture(nil, "BACKGROUND", nil, 2); t:SetHeight(1); t:SetTexture("Interface\\Buttons\\WHITE8X8"); pool[self.counts.sep] = t end
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", self.frame.child, "TOPLEFT", rowX + 4, -(self.y - 1))
	t:SetWidth(rowW - 8)
	local r, g, b = Skins:Color("line")
	t:SetVertexColor(r, g, b, 0.45)
	t:Show()
end

-- (2.3.0-beta2, the maintainer's pick of two drawings for Width & Height: "#2") A card whose rows fall into groups: no
-- hairline between rows (Panel:Groups, before its first row), and between the groups a stronger line, with a little
-- room either side (Panel:GroupLine). While searching neither does anything (rows are found one by one).
Panel.GROUP_LINE = { alpha = 0.9, above = 4, below = 6 }
function Panel:Groups()
	if self.card and not self.filter then self.card.groups = true end
end
function Panel:GroupLine()
	local c = self.card
	if self.filter or not c then return end
	c.groups = true
	local pool = self.pools.groupline
	if not pool then pool = {}; self.pools.groupline = pool end
	self.counts.groupline = (self.counts.groupline or 0) + 1
	local t = pool[self.counts.groupline]
	if not t then t = self.frame.child:CreateTexture(nil, "BACKGROUND", nil, 3); t:SetHeight(1); t:SetTexture("Interface\\Buttons\\WHITE8X8"); pool[self.counts.groupline] = t end
	local G = Panel.GROUP_LINE
	self.y = self.y + G.above
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", self.frame.child, "TOPLEFT", rowX + 4, -self.y)
	t:SetWidth(rowW - 8)
	local r, g, b = Skins:Color("line")
	t:SetVertexColor(r, g, b, G.alpha)
	t:Show()
	self.y = self.y + 1 + G.below
	c.rows = 0
end

local function acquire(self, kind, make)
	local pool = self.pools[kind]
	self.counts[kind] = (self.counts[kind] or 0) + 1
	local i = self.counts[kind]
	local w = pool[i]
	if not w then w = make(self.frame.child); pool[i] = w end
	-- Inside a card: a hairline above every row but the first. (2.3.0-beta2) A card in groups (Panel:GroupLine) has a
	-- stronger line between its groups instead, and none between their rows.
	if self.card and kind ~= "head" then
		if self.card.rows > 0 and not self.card.groups then hairline(self) end
		self.card.rows = self.card.rows + 1
	end
	w:ClearAllPoints()
	w:SetPoint("TOPLEFT", self.frame.child, "TOPLEFT", rowX, -self.y)
	w.rowX, w.rowY = rowX, self.y   -- (2.3.0-beta2) where it was put (Panel:RowBeside moves the number rows it places)
	if kind ~= "list" and kind ~= "profiles" then w:SetWidth(rowW) end
	w:Show()
	return w
end

-- The card behind the rows of the sub-section that just ended.
function Panel:CloseCard()
	local c = self.card
	if not c then return end
	self.card = nil
	inset(0, ROW_W)
	if c.rows == 0 then return end
	-- (2.0.0-beta8) a callout's box is a kind of its own (Panel:Note): the cards of a page are still its cards
	local kind = c.note and "notebox" or "card"
	local pool = self.pools[kind]
	self.counts[kind] = (self.counts[kind] or 0) + 1
	local f = pool[self.counts[kind]]
	if not f then
		f = CreateFrame("Frame", nil, self.frame.child, "BackdropTemplate")
		f:SetFrameLevel(self.frame.child:GetFrameLevel())   -- under the rows
		f.fill = f:CreateTexture(nil, "BACKGROUND"); f.fill:SetAllPoints(); f.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
		f.edge = {}
		for i = 1, 4 do local e = f:CreateTexture(nil, "BORDER"); e:SetTexture("Interface\\Buttons\\WHITE8X8"); f.edge[i] = e end
		f.edge[1]:SetPoint("TOPLEFT"); f.edge[1]:SetPoint("TOPRIGHT"); f.edge[1]:SetHeight(1)
		f.edge[2]:SetPoint("BOTTOMLEFT"); f.edge[2]:SetPoint("BOTTOMRIGHT"); f.edge[2]:SetHeight(1)
		f.edge[3]:SetPoint("TOPLEFT"); f.edge[3]:SetPoint("BOTTOMLEFT"); f.edge[3]:SetWidth(1)
		f.edge[4]:SetPoint("TOPRIGHT"); f.edge[4]:SetPoint("BOTTOMRIGHT"); f.edge[4]:SetWidth(1)
		if c.note then
			-- the accent bar down the left edge, and a faint wash of the accent over the card's own fill
			f.bar = f:CreateTexture(nil, "ARTWORK"); f.bar:SetTexture("Interface\\Buttons\\WHITE8X8")
			f.bar:SetPoint("TOPLEFT"); f.bar:SetPoint("BOTTOMLEFT"); f.bar:SetWidth(Panel.NOTE_BAR)
			f.wash = f:CreateTexture(nil, "BACKGROUND", nil, 1); f.wash:SetAllPoints(); f.wash:SetTexture("Interface\\Buttons\\WHITE8X8")
		end
		pool[self.counts[kind]] = f
	end
	local top, bottom = c.top, self.y + CARD_PAD - 4
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", self.frame.child, "TOPLEFT", 0, -top)
	f:SetSize(ROW_W, bottom - top)
	local classic = ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()
	if classic then f.fill:SetVertexColor(0, 0, 0, 0.18) else f.fill:SetVertexColor(1, 1, 1, 0.025) end
	local r, g, b = Skins:Color("line")
	for i = 1, 4 do f.edge[i]:SetVertexColor(r, g, b, 0.7) end
	if c.note then
		local ar, ag, ab = Skins:Accent()
		f.bar:SetVertexColor(ar, ag, ab, 0.9); f.wash:SetVertexColor(ar, ag, ab, Panel.NOTE_WASH)
	end
	f:Show()
	self.y = bottom + CARD_GAP
end

-- Rows added inside fn are indented under the setting they belong to.
function Panel:Indented(fn)
	-- Searching: the setting these belong to, if it didn't match itself.
	local f = self.filter
	if f then f.indentParent, f.lastSkipped = f.lastSkipped, nil end
	-- (2.0.0-beta7) a step in and, after, the same step out: not back to where the rows stood before, which is wrong
	-- once a heading has been drawn inside (search results), since the rows after it belong to that heading's card
	indent = indent + INDENT
	rowX, rowW = rowX + INDENT, rowW - INDENT
	local ok, err = pcall(fn)
	indent = indent - INDENT
	rowX, rowW = rowX - INDENT, rowW + INDENT
	if f then f.indentParent = nil end
	if not ok then error(err, 0) end
end
local FONT_H = 14

-- (2.0.0-beta11, Shweep, of Window Size's help with "size." alone on its second line: "when a line break is
-- unappealing such as the word "size" here being orphaned, instead start second sentence on a new line") A line that
-- runs past its width breaks between its sentences, when that takes no more lines than plain wrapping would: each
-- sentence starts a line of its own, sentences sharing a line while they fit. Left as it is: text that fits on one
-- line, a single sentence, text with a line break of its own, and text with a sentence too long for one line or that
-- would stand taller broken this way. measure(s): how wide s is drawn on one line.
function Panel.SentenceBreaks(text, width, measure)
	if type(text) ~= "string" or text:find("\n", 1, true) or text:find("|n", 1, true) then return text end
	-- a sentence ends at a full stop, question mark or exclamation mark followed by a space and a capital, a figure or
	-- an opening quote (so "e.g. this" and "il>20, boe" hold together)
	local parts, from, at = {}, 1, 1
	while true do
		local a, b = text:find("[%.%?!]%s+", at)
		if not a then break end
		local nextChar = text:match("^[%z\1-\127\194-\244][\128-\191]*", b + 1) or ""   -- (2.8.0-beta1: É and П too)
		if nextChar:find("^[%u%d\"'(]") or ns.Lower(nextChar) ~= nextChar then parts[#parts + 1] = text:sub(from, a); from = b + 1 end
		at = b + 1
	end
	parts[#parts + 1] = text:sub(from)
	if #parts < 2 then return text end
	local total = measure(text)
	-- (a text that fits comes out of this as its one line, unchanged; so does one given no width at all, since no
	-- sentence fits in nothing)
	local lines, cur = {}, nil
	for _, p in ipairs(parts) do
		if measure(p) > width then return text end
		if cur and measure(cur .. " " .. p) <= width then cur = cur .. " " .. p
		else
			if cur then lines[#lines + 1] = cur end
			cur = p
		end
	end
	lines[#lines + 1] = cur
	if #lines > math.ceil(total / width) then return text end
	return table.concat(lines, "\n")
end
-- How wide a text draws on one line, in fs's own font (fs is left holding s; the caller sets its text after).
local function unwrapped(fs, s)
	fs:SetText(s)
	if fs.GetUnboundedStringWidth then return fs:GetUnboundedStringWidth() or 0 end
	fs:SetWidth(0)
	return fs:GetStringWidth() or 0
end
local function wrapText(fs, width)
	-- (2.0.0-beta11) between sentences first; a text this already broke is measured again from its own words (a row
	-- can be laid out twice, at two widths)
	local text = fs:GetText()
	if text ~= nil and text == fs.bsBroken then text = fs.bsPlain end
	if type(text) == "string" and text ~= "" then
		local broken = Panel.SentenceBreaks(text, width, function(s) return unwrapped(fs, s) end)
		fs:SetText(broken)
		fs.bsPlain, fs.bsBroken = text, broken ~= text and broken or nil
	end
	fs:SetWidth(width)
	fs:SetWordWrap(true)
	fs:SetNonSpaceWrap(false)
	return math.max(FONT_H, fs:GetStringHeight() or FONT_H)
end
Panel.WrapText = wrapText   -- (2.0.0-beta11) Quick Setup's centered lines wrap by the same rule

-- info (1.5.0-beta3): an optional { title, lines, keywords } for an info icon beside the heading; its words are
-- searchable.
-- info.state (1.10.0-beta9): a few quiet words at the right end of the heading's line (an addon's state on the Other
-- Addons page: "Installed"); info.stateOn draws them in the text color, otherwise muted.
-- (2.8.0-beta1) Whether a heading is the one a link asked for (Panel:Open). Links are written in English, and so are the
-- names of cards that are gone; a heading that is drawn is in the language in use.
function Panel:Seeks(name)
	if not (self.seek and name) then return false end
	name = ns.Lower(tostring(name))
	return name == self.seek or name == self.seekIn
end
-- (2.3.0-beta4) a heading a link may also find by the names of the cards it took over (as Panel:More's also)
function Panel:HeadAlso(text, info, also)
	self:CloseCard()   -- (2.3.0-beta4) first, so the place a link lands is the heading's own, below the card above it
	if self.seek and not self.seekY and not self.filter then
		for _, a in ipairs(also or {}) do if self:Seeks(a) then self.seekY = self.y end end
	end
	return self:Head(text, info)
end
function Panel:Head(text, info)
	self:CloseCard()
	if self.seek and not self.seekY and not self.filter and self:Seeks(text) then self.seekY = self.y end   -- (beta18) Open's heading
	local h = acquire(self, "head", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, 30)
		w.text = fs(w, "GameFontNormal"); w.text:SetPoint("BOTTOMLEFT", 2, 6)
		w.line = w:CreateTexture(nil, "ARTWORK"); w.line:SetPoint("BOTTOMLEFT"); w.line:SetPoint("BOTTOMRIGHT"); w.line:SetHeight(1)
		return w
	end)
	h.text:SetText(text); h.text:SetTextColor(Skins:Color("heading")); h.line:SetColorTexture(Skins:Color("line"))
	-- (1.9.0-beta8) a sub-page's icon before its first heading
	h.text:ClearAllPoints()
	if info and info.headIcon then
		if not h.icon then h.icon = h:CreateTexture(nil, "ARTWORK"); h.icon:SetSize(16, 16) end
		h.icon:SetTexture(info.headIcon); Panel.IconColor(h.icon, false)
		h.text:SetPoint("BOTTOMLEFT", 2 + 16 + 6, 6)
		-- (beta9) centered on the heading's line, not sat on its baseline
		h.icon:ClearAllPoints(); h.icon:SetPoint("RIGHT", h.text, "LEFT", -6, Panel.ICON_NUDGE[info.headIcon] or 0); h.icon:Show()
	else
		if h.icon then h.icon:Hide() end
		h.text:SetPoint("BOTTOMLEFT", 2, 6)
	end
	if info and not info.noIcon then
		if not h.info then h.info = ns.Why.InfoButton(h) end
		h.info.title, h.info.lines = info.title, info.lines
		h.info:ClearAllPoints(); h.info:SetPoint("LEFT", h.text, "LEFT", (h.text:GetStringWidth() or 0) + 6, 0)
		h.info:Show()
	elseif h.info then
		h.info:Hide()
	end
	if info and info.state then
		if not h.state then h.state = fs(h); h.state:SetPoint("BOTTOMRIGHT", -2, 7) end
		h.state:SetText(info.state); h.state:SetTextColor(Skins:Color(info.stateOn and "text" or "muted")); h.state:Show()
	elseif h.state then
		h.state:SetText(""); h.state:Hide()
	end
	local tagX = (h.text:GetStringWidth() or 0) + 6 + ((h.info and h.info:IsShown()) and 20 or 0)   -- (from the text)
	newTag(h, self:IsNew("heads", text), h.text, tagX)   -- (beta18)
	self.y = self.y + 40
	-- The card for this sub-section starts just under the heading's line.
	self.card = { top = self.y - 6, rows = 0 }
	inset(CARD_PAD, ROW_W - CARD_PAD * 2)
	self.y = self.y + 2
end

-- color (optional, 1.6.0): a skin colour name for a line that needs weight ("heading"); muted otherwise.
function Panel:Text(text, color)
	-- (1.9.0-beta3, Shweep: text pushed up to the line above) 6 px above and below, as a setting's label has
	local w = acquire(self, "text", function(p) local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, 20); w.text = fs(w); w.text:SetPoint("TOPLEFT", 2, -6); return w end)
	if w.info then w.info:Hide(); w.othersLine = nil end   -- (1.5.0-beta6) a reused row loses the Icon Corners line's info icon
	w.emphasis = color
	w.text:SetText(text); w.text:SetTextColor(Skins:Color(color or "muted"))
	local h = wrapText(w.text, rowW - 4)
	w:SetHeight(h + 12)
	self.y = self.y + h + 12
end

-- (1.6.0) A small sub-heading inside a card, in the heading colour (the Opacity card's Always, While Moving, In Combat).
-- Like explanatory text, it shows only with its whole card in search results.
function Panel:Sub(text)
	local w = acquire(self, "sub", function(p) local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, 20); w.text = fs(w); w.text:SetPoint("TOPLEFT", 2, -6); return w end)
	w.text:SetText(text); w.text:SetTextColor(Skins:Color("heading"))
	w.label = text
	w:SetHeight(22)
	self.y = self.y + 22
end

-- (2.3.0-beta3, Shweep: "we need some language in Width & Height and how the new auto settings translate to list view.
-- Possibly a mini callout?") A small callout inside a card: Panel:Note's look in little (the accent down its left edge
-- and faintly over its fill, an (i) and its title in the heading color), then its text. Explanation, not a setting: in
-- search results it shows only with its whole card, as Panel:Text does.
Panel.MINI_NOTE_TEXT_GAP = 4
-- (2.5.0-beta4) opts: color { r, g, b } for its bar, wash and title (a controller note's soft lavender), icon (a file in
-- BagSmith's Media folder) in place of the (i)
function Panel:MiniNote(title, text, opts)
	local w = acquire(self, "mininote", function(p)
		local f = CreateFrame("Frame", nil, p); f:SetSize(ROW_W, 40)
		f.wash = f:CreateTexture(nil, "BACKGROUND", nil, 2); f.wash:SetTexture("Interface\\Buttons\\WHITE8X8")
		f.bar = f:CreateTexture(nil, "ARTWORK"); f.bar:SetTexture("Interface\\Buttons\\WHITE8X8"); f.bar:SetWidth(Panel.NOTE_BAR)
		f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetSize(12, 12); f.icon:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-info.tga")
		f.title = fs(f, "GameFontNormal"); f.text = fs(f)
		return f
	end)
	local top, inner = 4, 10 + Panel.NOTE_BAR
	w.wash:ClearAllPoints(); w.wash:SetPoint("TOPLEFT", 2, -top); w.wash:SetPoint("BOTTOMRIGHT", -2, top)
	w.bar:ClearAllPoints(); w.bar:SetPoint("TOPLEFT", 2, -top); w.bar:SetPoint("BOTTOMLEFT", 2, top)
	w.icon:ClearAllPoints(); w.icon:SetPoint("TOPLEFT", inner, -(top + 8))
	w.title:ClearAllPoints(); w.title:SetPoint("LEFT", w.icon, "RIGHT", 6, 0)
	w.text:ClearAllPoints(); w.text:SetPoint("TOPLEFT", inner, -(top + 26))
	local ar, ag, ab = Skins:Accent()
	local c = opts and opts.color
	if c then ar, ag, ab = c[1], c[2], c[3] end
	w.bar:SetVertexColor(ar, ag, ab, 0.9); w.wash:SetVertexColor(ar, ag, ab, Panel.NOTE_WASH)
	w.icon:SetTexture("Interface\\AddOns\\BagSmith\\Media\\" .. ((opts and opts.icon) or "ui-info.tga"))
	if c then w.icon:SetVertexColor(c[1], c[2], c[3]) else Panel.IconColor(w.icon, true) end
	w.label = title
	w.title:SetText(title)
	if c then w.title:SetTextColor(c[1], c[2], c[3]) else w.title:SetTextColor(Skins:Color("heading")) end
	w.text:SetText(text); w.text:SetTextColor(Skins:Color("text"))
	local h = wrapText(w.text, rowW - inner - 10)
	local total = top + 26 + h + 10 + top
	w:SetHeight(total)
	self.y = self.y + total + Panel.MINI_NOTE_TEXT_GAP
end

-- A command list: each command in a fixed-width gold column, its description
-- beside it in the help color. A long description wraps in its own column;
-- a command never breaks across lines.
local CMD_W = 96
function Panel:Command(cmd, desc)
	local w = acquire(self, "cmd", function(p)
		local r = CreateFrame("Frame", nil, p); r:SetSize(ROW_W, 20)
		r.cmd = fs(r); r.cmd:SetPoint("TOPLEFT", 2, -2); r.cmd:SetWordWrap(false)
		r.desc = fs(r); r.desc:SetPoint("TOPLEFT", 2 + CMD_W, -2)
		return r
	end)
	w.cmd:SetText(cmd); w.cmd:SetWidth(CMD_W - 8); w.cmd:SetTextColor(Skins:Color("heading"))
	w.desc:SetText(desc); w.desc:SetTextColor(Skins:Color("muted"))
	local h = wrapText(w.desc, rowW - CMD_W - 4)
	w:SetHeight(h + 6)
	self.y = self.y + h + 8
end

-- Shared row layout: label at top-left, an optional help line under it
-- (word-wrapped), and a control that sits on the label line when it fits
-- or drops to its own line under the help when it does not.
local function layoutRow(w, label, help, controlW, controlH)
	w.text:ClearAllPoints(); w.text:SetPoint("TOPLEFT", 2, -6)
	w.text:SetText(label); w.text:SetTextColor(Skins:Color("text"))
	w.text:SetWordWrap(false); w.text:SetWidth(0)
	local labelW = w.text:GetStringWidth()
	newTag(w, Panel:IsNew("keys", w.key), w.text, labelW + 6)   -- (beta18) a new setting
	if w.newTag and w.newTag:IsShown() then labelW = labelW + 6 + tagWidth(w.newTag) end
	local fits = labelW + 16 + controlW <= rowW
	local y = 6 + FONT_H
	if not fits then w.text:SetWidth(rowW - 4) end
	local helpH = 0
	w.help:ClearAllPoints(); w.help:SetPoint("TOPLEFT", 2, -(y + 2))
	w.helpBelow = nil
	if help and help ~= "" then
		w.help:SetText(help); w.help:SetTextColor(Skins:Color("muted"))
		-- Keep the help clear of a control sitting on the label line.
		helpH = wrapText(w.help, fits and (rowW - controlW - 16) or (rowW - 4)) + 2
		-- (1.9.1-beta5, Shweep: "descriptions in settings like this one where the word wrap seems excessive") beside a
		-- wide control the help can wrap into a narrow column; it runs the full width under the control instead
		-- whenever that makes the row shorter
		if fits then
			local belowTop = 4 + (controlH or 22) + 4
			local belowH = wrapText(w.help, rowW - 4) + 2
			if belowTop + belowH < (y + 2) + helpH then
				w.help:ClearAllPoints(); w.help:SetPoint("TOPLEFT", 2, -belowTop)
				y, helpH, w.helpBelow = belowTop - 2, belowH, true
			else
				wrapText(w.help, rowW - controlW - 16)   -- (beside, as before)
			end
		end
		w.help:Show()
	else
		w.help:SetText(""); w.help:Hide()
	end
	y = y + helpH
	local controlY
	if fits then controlY = -4 else controlY = -(y + 4); y = y + controlH + 4 end
	w:SetHeight(y + 8)
	return controlY, fits
end

-- opts (1.5.1-beta2, optional): { disabled = true, checked = bool } shows the box greyed out and fixed, for a setting
-- that its parent overrides.
function Panel:Check(key, label, help, opts)
	local c = acquire(self, "check", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, LINE)
		w.text = fs(w); w.help = fs(w)
		w.box = CreateFrame("CheckButton", nil, w, "UICheckButtonTemplate"); w.box:SetSize(24, 24)
		w.box:SetScript("OnClick", function(b) if w.onSet then w.onSet(b:GetChecked() and true or false) else ns:Set(w.key, b:GetChecked() and true or false) end end)
		-- (2.0.0-beta28) a greyed box that was given a reason (opts.why) says it when pointed at, as a greyed card does
		w.box:SetScript("OnEnter", function(b)
			if not (w.why and ns.TooltipsOK()) then return end
			GameTooltip:SetOwner(b, "ANCHOR_TOP")
			ns.TipText(GameTooltip, w.text:GetText() or "")
			ns.TipLine(GameTooltip, w.why, 1, 0.82, 0, true)
			GameTooltip:Show()
		end)
		w.box:SetScript("OnLeave", function() GameTooltip:Hide() end)
		return w
	end)
	c.key = key; c.onSet = nil; c.why = nil
	-- (issue #35) opts.get / opts.set: a switch that stands for something other than one saved value (Recent Tab, a tab
	-- shown or hidden); key is then a name of its own, "__" first like Global Inventory's
	if opts and opts.set then c.onSet = function(v) opts.set(v); Panel:Refresh() end end
	c.box:Enable()   -- a pooled row: whatever its last use set (a plugin getter failure disables the box), a core setting is usable
	local cy = layoutRow(c, label, not (opts and opts.info) and help or nil, 24, 24)
	-- (2.0.0-beta1) opts.info: the help behind an (i); (2.1.0-beta1) opts.more: a note of its own there, the help in view
	Panel.RowInfo(c, label, (opts and opts.info and help) or (opts and opts.more) or nil)
	Panel.RowView(c, opts and opts.view)   -- (2.0.0-beta8) opts.view: "Icons view" or "List view", a tag after the name
	c.box:ClearAllPoints(); c.box:SetPoint("TOPRIGHT", 0, cy)
	if opts and opts.get then c.box:SetChecked(opts.get() and true or false) else c.box:SetChecked(ns.db[key] and true or false) end
	c.box:SetAlpha(1)
	if opts and opts.disabled then
		c.box:SetChecked(opts.checked and true or false); c.box:Disable(); c.box:SetAlpha(0.5)
		c.text:SetTextColor(Skins:Color("muted"))
		c.why = opts.why
	end
	self.y = self.y + c:GetHeight()
end

-- (2.0.0-beta5) Round toggles (Shweep on the mockup, 26 Nov: "Toggles look great"): switches that belong together, the
-- places BagSmith opens your bags at, as one row of pills instead of a line each. A pill is a dot and a short name.
-- On, its dot is filled and its edge is the accent; off, the dot is a hollow ring and the edge is quiet. Pills sit side
-- by side, PILL_GAP apart, and go on to a new line when the row is full. A help line may follow them.
-- items: { { key = the setting, label = the short name on the pill, tip = what pointing at it says (a title: the name
-- the setting had as a row of its own), tipHelp = a second tooltip line (optional), disabled = true, checked = what a
-- disabled pill shows } }. A click flips the setting through ns:Set. A disabled pill is faint and does nothing.
-- (2.0.0-beta7) A pill can also stand for something that is not a setting of its own, one type in a saved list of
-- types: value = whether it shows on, onSet = function(on) for a click. Its key then only names it.
-- A pill follows either look's colors. It is drawn from two shapes: a white disc for its two ends and its dot, and
-- plain rectangles between. An edge is a shape in the edge color with the same shape, a little smaller, over it in the
-- fill color. So every color here is solid: a see-through piece would let the one under it show.
-- (2.0.0-beta6, Shweep on beta5: "I do think the round toggles could look a tad crisper") Two things made them soft.
-- The discs were the game's round mask, whose rim fades over several pixels: they are BagSmith's own now, a disc that
-- fills its image with a rim one texel soft (tools/generate_discs.py), at two sizes, each near the size it is drawn
-- at. And every size was in UI units, which at most UI scales are not whole screen pixels, so the game rounded each
-- piece its own way and an edge came out thicker on one side than the other: every size and inset is now a whole
-- number of screen pixels (sizePill), the edge at least one.
Panel.PILL_H, Panel.PILL_GAP, Panel.PILL_PAD, Panel.PILL_DOT = 30, 8, 12, 12
Panel.PILL_EDGE, Panel.PILL_RING = 1, 2   -- how thick a pill's edge is, and the ring of a hollow dot
Panel.PILL_DISC, Panel.PILL_DISC_SMALL = "Interface\\AddOns\\BagSmith\\Media\\ui-disc.tga", "Interface\\AddOns\\BagSmith\\Media\\ui-disc-small.tga"
local PILL_FLAT = "Interface\\Buttons\\WHITE8X8"
local function blend(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
-- A pill's three colors: its edge (and dot), its fill, and its name.
function Panel.PillColors(on, disabled, hover)
	local s = Skins:Current()
	local classic = ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()
	-- the card a pill sits on, as one solid color: the window's background under the card's own wash (CloseCard)
	local card = classic and blend(s.bg, { 0, 0, 0 }, 0.18) or blend(s.bg, { 1, 1, 1 }, 0.025)
	local edge = on and { Skins:Accent() } or blend(card, { Skins:Color("muted") }, 0.65)
	local fill = on and blend(card, { 1, 1, 1 }, 0.08) or card   -- on: a touch lighter than the card
	if hover then fill = blend(fill, { 1, 1, 1 }, 0.05) end
	local ink = { Skins:Color(on and "heading" or "muted") }
	-- faint: each color most of the way back to the card's, and still solid
	if disabled then edge, fill, ink = blend(edge, card, 0.6), blend(fill, card, 0.6), blend(ink, card, 0.5) end
	return edge, fill, ink
end
local function paintPill(b)
	-- the pointer on a pill lightens it in Modern, as it washes the other buttons (the Classic look leaves hover alone)
	local hover = b.hover and not b.disabled and not (ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn())
	local edge, fill, ink = Panel.PillColors(b.on, b.disabled, hover)
	for _, t in ipairs(b.edge) do t:SetVertexColor(edge[1], edge[2], edge[3], 1) end
	for _, t in ipairs(b.fill) do t:SetVertexColor(fill[1], fill[2], fill[3], 1) end
	b.dot:SetVertexColor(edge[1], edge[2], edge[3], 1)
	b.dotHole:SetVertexColor(fill[1], fill[2], fill[3], 1)
	b.dotHole:SetShown(not b.on)   -- on: the dot is whole; off: its middle is the pill's fill, which leaves a ring
	b.label:SetTextColor(ink[1], ink[2], ink[3])
end
-- (2.0.0-beta6) A pill's sizes as whole screen pixels at the scale it is shown at, in UI units: its height, its
-- edge, its dot and the dot's ring. An edge or a ring is never less than one pixel.
function Panel.PillPixels(b)
	local px = ns.Buttons and ns.Buttons.PixelSize and ns.Buttons.PixelSize(b) or 1   -- (never nothing: a scale it cannot read is taken for one)
	local function whole(v, least) return math.max(least or 0, math.floor(v / px + 0.5)) * px end
	return { px = px, whole = whole, H = whole(Panel.PILL_H, 1), E = whole(Panel.PILL_EDGE, 1), D = whole(Panel.PILL_DOT, 1), R = whole(Panel.PILL_RING, 1) }
end
-- Sizes and places a pill's pieces. Every piece hangs from the pill's top edge and has its own whole-pixel height, so
-- the discs and the bars between them start and end on the same rows of pixels: none is stretched between two edges
-- that the game would round separately. Done each time the row is laid out, since the scale may have changed.
local function sizePill(b)
	local P = Panel.PillPixels(b)
	local H, E, D, R = P.H, P.E, P.D, P.R
	b.pixels = P
	b:SetHeight(H)
	-- the edge: a disc at each end, and a bar from the middle of one to the middle of the other
	b.edge[1]:ClearAllPoints(); b.edge[1]:SetSize(H, H); b.edge[1]:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.edge[2]:ClearAllPoints(); b.edge[2]:SetSize(H, H); b.edge[2]:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
	b.edge[3]:ClearAllPoints(); b.edge[3]:SetPoint("TOPLEFT", b, "TOPLEFT", H / 2, 0); b.edge[3]:SetPoint("TOPRIGHT", b, "TOPRIGHT", -H / 2, 0); b.edge[3]:SetHeight(H)
	-- the fill: the same three pieces, smaller by the edge all round, a layer up
	local h = H - 2 * E
	b.fill[1]:ClearAllPoints(); b.fill[1]:SetSize(h, h); b.fill[1]:SetPoint("TOPLEFT", b, "TOPLEFT", E, -E)
	b.fill[2]:ClearAllPoints(); b.fill[2]:SetSize(h, h); b.fill[2]:SetPoint("TOPRIGHT", b, "TOPRIGHT", -E, -E)
	b.fill[3]:ClearAllPoints(); b.fill[3]:SetPoint("TOPLEFT", b, "TOPLEFT", H / 2, -E); b.fill[3]:SetPoint("TOPRIGHT", b, "TOPRIGHT", -H / 2, -E); b.fill[3]:SetHeight(h)
	-- the dot, and the hole that makes it a ring: the ring the same all round
	b.dot:ClearAllPoints(); b.dot:SetSize(D, D); b.dot:SetPoint("LEFT", b, "LEFT", P.whole(Panel.PILL_PAD), 0)
	local hole = math.max(P.px, D - 2 * R)
	b.dotHole:ClearAllPoints(); b.dotHole:SetSize(hole, hole); b.dotHole:SetPoint("CENTER", b.dot, "CENTER", 0, 0)
end
local function makePill(row)
	local b = CreateFrame("Button", nil, row)
	-- round: a pill's end (the larger disc) or its dot (the smaller)
	local function piece(layer, level, round)
		local t = b:CreateTexture(nil, layer, nil, level)
		t:SetTexture(round or PILL_FLAT)
		return t
	end
	b.edge = { piece("BACKGROUND", 0, Panel.PILL_DISC), piece("BACKGROUND", 0, Panel.PILL_DISC), piece("BACKGROUND", 0) }
	b.fill = { piece("BORDER", 0, Panel.PILL_DISC), piece("BORDER", 0, Panel.PILL_DISC), piece("BORDER", 0) }
	b.dot = piece("ARTWORK", 0, Panel.PILL_DISC_SMALL)
	b.dotHole = piece("ARTWORK", 1, Panel.PILL_DISC_SMALL)
	sizePill(b)
	b.label = fs(b); b.label:SetPoint("LEFT", b.dot, "RIGHT", 8, 0)
	b:SetScript("OnClick", function(btn)
		if btn.disabled then return end
		-- (2.0.0-beta7) a pill that is not a setting of its own (one type in a saved list of types) is told how to set it
		if btn.onSet then btn.onSet(not btn.on) else ns:Set(btn.key, not ns.db[btn.key]) end
	end)
	-- pointing at a pill says its full name and, where it has one, its help. Settings' own help, like an (i): it shows
	-- with Show Help Tooltips off too.
	b:SetScript("OnEnter", function(btn)
		if not (btn.tip and ns.TooltipsOK()) then return end
		GameTooltip:SetOwner(btn, "ANCHOR_TOP")
		ns.TipText(GameTooltip, btn.tip)
		if btn.tipHelp then ns.TipLine(GameTooltip, btn.tipHelp, 0.8, 0.8, 0.8, true) end
		if btn.disabled and btn.why then ns.TipLine(GameTooltip, btn.why, 1, 0.82, 0, true) end   -- (2.0.0-beta28)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	if ns.Hover then ns.Hover(b, paintPill) end
	return b
end
function Panel:Toggles(label, items, help)
	local s = acquire(self, "toggles", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, LINE)
		w.text = fs(w); w.help = fs(w); w.pills = {}
		return w
	end)
	s.label = label
	s.text:ClearAllPoints(); s.text:SetPoint("TOPLEFT", 2, -6)
	s.text:SetText(label); s.text:SetTextColor(Skins:Color("text"))
	local H, GAP = Panel.PILL_H, Panel.PILL_GAP
	local top = 6 + FONT_H + 6
	local x, line, n = 0, 0, 0
	for i, it in ipairs(items or {}) do
		n = i
		local b = s.pills[i]
		if not b then b = makePill(s); s.pills[i] = b end
		b.key, b.tip, b.tipHelp = it.key, it.tip, it.tipHelp
		b.why = it.disabled and it.why or nil   -- (2.0.0-beta28) why a greyed pill can't be switched
		b.onSet = it.onSet   -- (2.0.0-beta7) optional: what a click does, in place of flipping the setting named by key
		b.disabled = it.disabled and true or nil
		-- a disabled pill shows what it was given (the saved value of a switch that is overridden), not the setting;
		-- (2.0.0-beta7) and so does a pill given a value of its own
		if b.disabled then b.on = it.checked and true or false
		elseif it.value ~= nil then b.on = it.value and true or false
		else b.on = ns.db[it.key] and true or false end
		b.label:SetText(it.label)
		sizePill(b)   -- (2.0.0-beta6) whole screen pixels at the scale it is shown at now
		local w = b.pixels.whole(Panel.PILL_PAD + Panel.PILL_DOT + 8 + math.ceil(b.label:GetStringWidth() or 0) + Panel.PILL_PAD)
		b:SetWidth(w)
		-- the next line, when this pill would run past the row's end (a pill alone on its line stays, however long)
		if x > 0 and x + w > rowW then x, line = 0, line + 1 end
		b:ClearAllPoints(); b:SetPoint("TOPLEFT", s, "TOPLEFT", x, -(top + line * (H + GAP)))
		x = x + w + GAP
		paintPill(b)
		b:Show()
	end
	for j = n + 1, #s.pills do s.pills[j]:Hide() end   -- a reused row: the pills it no longer needs
	local y = top + (n > 0 and ((line + 1) * H + line * GAP) or 0)
	if help and help ~= "" then
		s.help:ClearAllPoints(); s.help:SetPoint("TOPLEFT", 2, -(y + 6))
		s.help:SetText(help); s.help:SetTextColor(Skins:Color("muted"))
		y = y + 6 + wrapText(s.help, rowW - 4)
		s.help:Show()
	else
		s.help:SetText(""); s.help:Hide()
	end
	s:SetHeight(y + 10)
	self.y = self.y + s:GetHeight()
end

-- (1.9.0-beta5) Icon Layout's one choice from its two stored switches; Compact wins if an old profile has both
function Panel.IconLayout()
	return ns.db.compactCategories and "compact" or (ns.db.splitView and "split" or "full")
end

-- below: the options go on their own line under the label and help, left
-- to right, wrapping only if they don't fit (for long option labels).
-- extra (optional): { label = ..., onClick = fn }, a small button under the
-- choices on the right, beside the help line (the Skin row's Reload Interface).
function Panel:Seg(key, label, options, help, below, extra)
	local s = acquire(self, "seg", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, LINE)
		w.text = fs(w); w.help = fs(w); w.btns = {}
		return w
	end)
	s.key = key
	-- Size buttons first so the row knows how wide the control is.
	local total = 0
	for i, opt in ipairs(options) do
		local b = s.btns[i]
		if not b then
			b = ns.TextButton(s, "", 60, function(btn) ns:Set(btn.parentKey, btn.value) end)
			b:SetHeight(22)
			s.btns[i] = b
		end
		b.parentKey, b.value = key, opt[1]
		b.label:SetText(opt[2])
		b.w = math.max(44, b.label:GetStringWidth() + 16)
		b:SetWidth(b.w)
		local current
		if key == "__openWindows" then current = ns.db.bagWindows and "all" or (ns.db.reagentWindow and "reagent" or "main")
		elseif key == "iconLayout" then current = Panel.IconLayout()
		elseif key == "__globalGrp" then current = ns.Inventory and ns.Inventory:Settings().grp or "type"
		else current = ns.db[key] end
		b:SetActive(current == opt[1])
		b:Show()
		total = total + b.w + 2
	end
	for j = #options + 1, #s.btns do s.btns[j]:Hide() end
	local cy, fits = layoutRow(s, label, help, below and rowW + 1 or total, 22)
	if fits then
		local x = 0
		for i = #options, 1, -1 do
			local b = s.btns[i]
			b:ClearAllPoints(); b:SetPoint("TOPRIGHT", s, "TOPRIGHT", -x, cy)
			x = x + b.w + 2
		end
	else
		-- Own line(s), flowing left to right and wrapping if needed.
		local x, line = 0, 0
		for i = 1, #options do
			local b = s.btns[i]
			if x + b.w > rowW then x = 0; line = line + 1 end
			b:ClearAllPoints(); b:SetPoint("TOPLEFT", s, "TOPLEFT", x, cy - line * 24)
			x = x + b.w + 2
		end
		if line > 0 then s:SetHeight(s:GetHeight() + line * 24) end
	end
	if extra then
		if not s.extraBtn then
			s.extraBtn = ns.TextButton(s, "", 60, function(btn) if btn.onExtra then btn.onExtra(btn) end end)
			s.extraBtn:SetHeight(22)
		end
		local e = s.extraBtn
		e.onExtra = extra.onClick
		e.label:SetText(extra.label)
		e:SetWidth(math.max(44, e.label:GetStringWidth() + 16))
		e:ClearAllPoints()
		if fits then
			-- Under the choices, on the right, beside the help line.
			e:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, cy - 26)
			s:SetHeight(math.max(s:GetHeight(), -cy + 26 + 22 + 8))
		else
			e:SetPoint("TOPLEFT", s, "TOPLEFT", 0, -(s:GetHeight() - 4))
			s:SetHeight(s:GetHeight() + 26)
		end
		e:Show()
	elseif s.extraBtn then
		s.extraBtn:Hide()
	end
	self.y = self.y + s:GetHeight()
end

------------------------------------------------------------------------
-- (2.0.0-beta1) The Settings redesign's pieces (Shweep's pattern, settled 26 Nov with the mockup): a help line behind
-- an (i); a card with no heading for a page's essentials; picture cards for a choice whose options look different on
-- screen; and folded "More" cards for the rest, each saying in a line what it holds.
------------------------------------------------------------------------
-- A setting's help behind a small (i) after its name, instead of a line under it. The words are still searched (the
-- row is searched by what it was called with). help nil: no (i).
-- (2.0.0-beta8) A row's view tag, after its name and whatever already follows the name (a NEW tag, an (i)).
function Panel.RowView(w, view)
	if not view then return Panel.ViewTag(w, nil) end
	local x = (w.text:GetStringWidth() or 0) + 8
	if w.newTag and w.newTag:IsShown() then x = x + tagWidth(w.newTag) + 6 end
	if w.info and w.info:IsShown() then x = x + 20 end
	return Panel.ViewTag(w, view, w.text, x)
end
function Panel.RowInfo(w, label, help)
	if not help or help == "" then if w.info then w.info:Hide() end return end
	if not w.info then w.info = ns.Why.InfoButton(w) end
	w.info.title, w.info.lines = label, { help }
	local x = (w.text:GetStringWidth() or 0) + 6
	if w.newTag and w.newTag:IsShown() then x = x + tagWidth(w.newTag) + 6 end
	w.info:ClearAllPoints(); w.info:SetPoint("LEFT", w.text, "LEFT", x, 0)
	w.info:Show()
end

-- A link that opens Settings at a heading (Panel:Open; What's New's "Settings > Style > Size") still has to land
-- somewhere once that heading is gone: a card answers to its own name and to the headings whose settings it took over.
local function sought(self, name, also)
	if not self.seek or self.seekY then return false end
	if self:Seeks(name) then return true end
	for _, a in ipairs(also or {}) do if self:Seeks(a) then return true end end
	return false
end
-- A card with no heading: the page's essentials, straight under its title. name: what the card is called where a
-- heading is needed after all, in search results and for a link that opens Settings at it (the heading it replaced).
-- also: other headings it took over.
function Panel:Card(name, also)
	if self.filter then return self:Head(name) end
	self:CloseCard()
	if sought(self, name, also) then self.seekY = self.y end
	self.card = { top = self.y, rows = 0 }
	inset(CARD_PAD, ROW_W - CARD_PAD * 2)
	self.y = self.y + 6
end

-- A quiet word above a run of cards ("More").
function Panel:Caption(text)
	if self.filter then return end
	self:CloseCard()
	local w = acquire(self, "caption", function(p) local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, 20); w.text = fs(w, "GameFontNormalSmall"); w.text:SetPoint("BOTTOMLEFT", 2, 5); return w end)
	w.text:SetText(text); w.text:SetTextColor(Skins:Color("muted"))
	w.label = text
	self.y = self.y + 22
end

-- (2.0.0-beta8, Shweep on beta7, of a folded card that held only a sentence: "can we style them differently, maybe
-- more styled like a callout box"; of three sketches, "Callout A") A callout: explanation that is not a setting. It is
-- a box of its own look, always showing: the accent down its left edge and faintly over its fill, an (i) and its
-- title in the heading color, then what fn draws (texts, a row of steps). It stands at the foot of a page, under the
-- folded cards. While searching it is a heading named for its title, like any card, and head gives that heading its
-- search keywords; a link that names the title, or one of the headings it took over (also), lands on it.
Panel.NOTE_BAR, Panel.NOTE_WASH, Panel.NOTE_H = 3, 0.05, 30
function Panel:Note(title, fn, also, head)
	if self.filter then
		self:Head(title, head)
		return fn()
	end
	self:CloseCard()
	if sought(self, title, also) then self.seekY = self.y end
	local top = self.y
	local w = acquire(self, "note", function(p)
		local f = CreateFrame("Frame", nil, p); f:SetSize(ROW_W, Panel.NOTE_H)
		f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetSize(14, 14); f.icon:SetPoint("LEFT", CARD_PAD + Panel.NOTE_BAR, -1)
		f.icon:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-info.tga")
		f.text = fs(f, "GameFontNormal"); f.text:SetPoint("LEFT", f.icon, "RIGHT", 7, 0)
		return f
	end)
	w.title = title
	w.text:SetText(title); w.text:SetTextColor(Skins:Color("heading"))
	Panel.IconColor(w.icon, true)
	self.y = self.y + Panel.NOTE_H - 4
	-- its rows sit on a box that starts at the title's top: a card of the callout kind (CloseCard draws its bar)
	self.card = { top = top, rows = 0, note = true }
	inset(CARD_PAD + Panel.NOTE_BAR, ROW_W - CARD_PAD * 2 - Panel.NOTE_BAR)
	fn()
	self:CloseCard()
end

-- (2.0.0-beta8) A row of steps for a callout: each a small outlined chip with its name, an arrow between one and the
-- next, in the order given, going on to a new line when the row is full. Not a control: nothing can be clicked. Like
-- a text, it shows in search results only with its whole card.
-- (2.0.0-beta10, Shweep: "if we get rid of both "it's" will it fit one line?") With a gear set's step there are six.
-- Measured on his screenshot of beta8 (Friz Quadrata at the game's small size: the six names come to about 43, 22, 45,
-- 77, 66 and 75 wide), six steps need the padding at 7 (was 8) and the gap at 12 (was 18) to end near 474 of the 488
-- a callout's row has; at 8 and 14 they still ran about 8 past it.
Panel.STEP_H, Panel.STEP_PAD, Panel.STEP_GAP = 22, 7, 12
function Panel:Steps(list)
	local w = acquire(self, "steps", function(p) local f = CreateFrame("Frame", nil, p); f:SetSize(ROW_W, Panel.STEP_H); f.chips, f.arrows = {}, {}; return f end)
	w.steps = list
	local lr, lg, lb = Skins:Color("line")
	local tr, tg, tb = Skins:Color("text")
	local x, line = 2, 0
	for i, name in ipairs(list) do
		local c = w.chips[i]
		if not c then
			c = CreateFrame("Frame", nil, w); c:SetHeight(Panel.STEP_H)
			c.fill = c:CreateTexture(nil, "BACKGROUND"); c.fill:SetAllPoints(); c.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
			c.edge = {}
			for e = 1, 4 do c.edge[e] = c:CreateTexture(nil, "BORDER"); c.edge[e]:SetTexture("Interface\\Buttons\\WHITE8X8") end
			c.edge[1]:SetPoint("TOPLEFT"); c.edge[1]:SetPoint("TOPRIGHT"); c.edge[1]:SetHeight(1)
			c.edge[2]:SetPoint("BOTTOMLEFT"); c.edge[2]:SetPoint("BOTTOMRIGHT"); c.edge[2]:SetHeight(1)
			c.edge[3]:SetPoint("TOPLEFT"); c.edge[3]:SetPoint("BOTTOMLEFT"); c.edge[3]:SetWidth(1)
			c.edge[4]:SetPoint("TOPRIGHT"); c.edge[4]:SetPoint("BOTTOMRIGHT"); c.edge[4]:SetWidth(1)
			c.label = fs(c, nil, "CENTER"); c.label:SetPoint("CENTER", 0, 0)
			w.chips[i] = c
		end
		c.label:SetText(name); c.label:SetTextColor(tr, tg, tb)
		c.name = name
		local cw = math.ceil(c.label:GetStringWidth() or 0) + Panel.STEP_PAD * 2
		-- the next line, when this step would run past the row's end (a step alone on its line stays, however long)
		if x > 2 and x + cw > rowW - 2 then x, line = 2, line + 1 end
		c:SetWidth(cw)
		c:ClearAllPoints(); c:SetPoint("TOPLEFT", w, "TOPLEFT", x, -(4 + line * (Panel.STEP_H + 6)))
		c.fill:SetVertexColor(tr, tg, tb, 0.07)
		for e = 1, 4 do c.edge[e]:SetVertexColor(lr, lg, lb, 0.9) end
		c:Show()
		x = x + cw
		-- the arrow after it, when another step follows: in the gap, on this step's line
		local a = w.arrows[i]
		if i < #list then
			if not a then
				a = w:CreateTexture(nil, "ARTWORK"); a:SetSize(9, 9)
				a:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-chev-right.tga")
				w.arrows[i] = a
			end
			a:ClearAllPoints(); a:SetPoint("LEFT", c, "RIGHT", (Panel.STEP_GAP - 9) / 2, 0)
			a:SetVertexColor(Skins:Color("muted"))
			a:Show()
			x = x + Panel.STEP_GAP
		elseif a then
			a:Hide()
		end
	end
	for j = #list + 1, #w.chips do w.chips[j]:Hide() end
	for j = #list + 1, #w.arrows do w.arrows[j]:Hide() end
	local h = 4 + (line + 1) * Panel.STEP_H + line * 6 + 4
	w:SetHeight(h)
	self.y = self.y + h
end

-- (2.0.0-beta8, Shweep: "List View tag is great and be good to include that and Icons View tag when applicable, but
-- not egregiously") A small quiet tag, "List view" or "Icons view", after a page's title or a setting's name, for
-- what applies to that view only and does not already say so in its name. Where it goes: the four Columns pages'
-- titles (Panel.PAGE_VIEW) and two rows of Item Icons (the view option of Panel:Check and Panel:Step).
Panel.PAGE_VIEW = { columns = L["List view"], bagcols = L["List view"], bankcols = L["List view"], globalcols = L["List view"] }
Panel.VIEW_TAG_H, Panel.VIEW_TAG_PAD = 16, 6
function Panel.ViewTag(owner, text, anchor, x)
	local t = owner.viewTag
	if not text then if t then t:Hide(); t.view = nil end return 0 end
	if not t then
		t = CreateFrame("Frame", nil, owner); t:SetHeight(Panel.VIEW_TAG_H)
		t.edge = {}
		for e = 1, 4 do t.edge[e] = t:CreateTexture(nil, "BORDER"); t.edge[e]:SetTexture("Interface\\Buttons\\WHITE8X8") end
		t.edge[1]:SetPoint("TOPLEFT"); t.edge[1]:SetPoint("TOPRIGHT"); t.edge[1]:SetHeight(1)
		t.edge[2]:SetPoint("BOTTOMLEFT"); t.edge[2]:SetPoint("BOTTOMRIGHT"); t.edge[2]:SetHeight(1)
		t.edge[3]:SetPoint("TOPLEFT"); t.edge[3]:SetPoint("BOTTOMLEFT"); t.edge[3]:SetWidth(1)
		t.edge[4]:SetPoint("TOPRIGHT"); t.edge[4]:SetPoint("BOTTOMRIGHT"); t.edge[4]:SetWidth(1)
		t.label = fs(t, "GameFontNormalSmall", "CENTER"); t.label:SetPoint("CENTER", 0, 0)
		owner.viewTag = t
	end
	t.view = text
	t.label:SetText(text)
	local mr, mg, mb = Skins:Color("muted")
	t.label:SetTextColor(mr, mg, mb)
	for e = 1, 4 do t.edge[e]:SetVertexColor(mr, mg, mb, 0.8) end
	local tw = math.ceil(t.label:GetStringWidth() or 0) + Panel.VIEW_TAG_PAD * 2
	t:SetWidth(tw)
	t:ClearAllPoints(); t:SetPoint("LEFT", anchor, "LEFT", x, 0)
	t:Show()
	return tw
end

-- Picture cards. Each option is a small card with a drawing of what it looks like, made of plain rectangles (no image
-- files), its name under it, and the accent around the one in use. Same key, options and searched words as the
-- written buttons it replaces (Panel:Seg), so nothing saved changes.
-- A drawing is a list of { x, y, w, h, tone } on a 120 by 56 field, the card's own shape; a sixth value, true, makes
-- the piece round (a disc of the game's round mask). (2.0.0-beta2, Shweep on beta1: "The skeleton for Classic needs
-- some TLC - especially the oval in the top left") The field was 100 wide and stretched to the card each way by
-- itself, which is what made the round mark an oval: now one scale serves both ways, so every drawing keeps its
-- proportions, and the Classic one is redone to the sketch he chose (the second: a gold frame, a round portrait ring
-- over its corner, a title strip, a close box, rows on a darker inset, and tabs hanging below).
-- (2.0.0-beta3) That sketch keeps its shape and loses its gold: it is drawn in the tones every other drawing uses.
local PIC_W, PIC_H = 120, 56
local function grid(out, x0, y0, cols, rows, size, gap, tone)
	for r = 0, rows - 1 do for c = 0, cols - 1 do out[#out + 1] = { x0 + c * (size + gap), y0 + r * (size + gap), size, size, tone or "block" } end end
	return out
end
local function listRows(out, x0, y0, w, n, step, block, bar, dim)
	for i = 0, n - 1 do
		local y = y0 + i * step
		out[#out + 1] = { x0, y, 5, 5, block or "block" }
		out[#out + 1] = { x0 + 9, y + 1, w * 0.40, 3, bar or "bar" }
		out[#out + 1] = { x0 + w - 30, y + 1, 12, 3, dim or "dim" }
		out[#out + 1] = { x0 + w - 14, y + 1, 14, 3, dim or "dim" }
	end
	return out
end
local function frameOf(out, x, y, w, h, tone, t)
	t = t or 1
	out[#out + 1] = { x, y, w, t, tone }; out[#out + 1] = { x, y + h - t, w, t, tone }
	out[#out + 1] = { x, y, t, h, tone }; out[#out + 1] = { x + w - t, y, t, h, tone }
	return out
end
local function windowOf() local o = { { 2, 2, 116, 52, "panel" } }; return frameOf(o, 2, 2, 116, 52, "edge") end
local PICTURES = {
	skin = {
		modern = function() local o = windowOf(); o[#o + 1] = { 8, 7, 30, 4, "bar" }; o[#o + 1] = { 74, 7, 38, 4, "dim" }; return listRows(o, 8, 17, 104, 4, 9) end,
		-- (2.0.0-beta3, Shweep on beta2: "I think classic skeleton needs to be toned down to fit better alongside the
		-- skeletons") The quiet version he chose: the same tones as every other drawing, no gold and no dark fill of its
		-- own. What says Classic is its shape: the portrait ring over the corner, the title strip, the tabs hanging below.
		classic = function()
			-- (a seventh value: how far up a piece is drawn, where pieces overlap)
			local function up(o, from, level) for i = from, #o do o[i][7] = level end end
			local o = { { 8, 5, 110, 44, "panel" } }
			-- the window's frame, two pixels thick, and its title strip
			frameOf(o, 8, 5, 110, 44, "edge", 2); o[#o + 1] = { 10, 7, 106, 9, "faint" }
			-- the tabs hanging below: the open one an outline, the other two quiet blocks
			frameOf(o, 14, 48, 22, 7, "edge"); o[#o + 1] = { 38, 49, 22, 5, "dim" }; o[#o + 1] = { 62, 49, 22, 5, "dim" }
			up(o, 2, 1)
			local n = #o + 1
			-- the title's bar, the close box, and three rows as any other drawing has them
			o[#o + 1] = { 30, 10, 46, 3, "bar" }; o[#o + 1] = { 107, 9, 6, 5, "dim" }
			listRows(o, 16, 22, 94, 3, 7)
			up(o, n, 2)
			-- the round portrait over the top left corner: a solid ring (the first is "circle"), its middle, a dot
			o[#o + 1] = { 1, 0, 22, 22, "circle", true, 4 }; o[#o + 1] = { 4, 3, 16, 16, "hole", true, 5 }; o[#o + 1] = { 8, 7, 8, 8, "bar", true, 6 }
			return o
		end,
	},
	view = {
		list = function() return listRows(windowOf(), 8, 8, 104, 5, 9) end,
		icons = function() return grid(windowOf(), 7, 8, 10, 4, 8, 3) end,
	},
	iconLayout = {
		full = function() local o = windowOf(); o[#o + 1] = { 8, 7, 26, 3, "bar" }; o[#o + 1] = { 8, 30, 26, 3, "bar" }; grid(o, 8, 13, 11, 1, 7, 3); return grid(o, 8, 36, 7, 1, 7, 3) end,
		split = function() local o = windowOf(); o[#o + 1] = { 8, 7, 20, 3, "bar" }; o[#o + 1] = { 64, 7, 20, 3, "bar" }; grid(o, 8, 13, 5, 2, 7, 3); return grid(o, 64, 13, 5, 2, 7, 3) end,
		compact = function() local o = windowOf()
			o[#o + 1] = { 8, 7, 16, 3, "bar" }; o[#o + 1] = { 48, 7, 16, 3, "bar" }; o[#o + 1] = { 88, 7, 16, 3, "bar" }; o[#o + 1] = { 8, 30, 16, 3, "bar" }; o[#o + 1] = { 58, 30, 16, 3, "bar" }
			grid(o, 8, 13, 3, 1, 7, 3); grid(o, 48, 13, 3, 1, 7, 3); grid(o, 88, 13, 2, 1, 7, 3); grid(o, 8, 36, 4, 1, 7, 3); return grid(o, 58, 36, 5, 1, 7, 3) end,
	},
	sizeMode = {
		auto = function() local o = { { 27, 12, 66, 32, "panel" } }; frameOf(o, 27, 12, 66, 32, "edge"); return grid(o, 33, 18, 6, 2, 7, 3) end,
		fixed = function() local o = windowOf(); grid(o, 8, 8, 6, 2, 7, 3); o[#o + 1] = { 110, 46, 4, 4, "accent" }; o[#o + 1] = { 104, 46, 4, 4, "accent" }; o[#o + 1] = { 110, 40, 4, 4, "accent" }; return o end,
	},
	side = {
		left = function() local o = { { 40, 4, 76, 48, "panel" }, { 8, 12, 28, 32, "accentfill" } }; frameOf(o, 8, 12, 28, 32, "accent"); o[#o + 1] = { 13, 18, 18, 3, "bar" }; o[#o + 1] = { 13, 25, 18, 3, "bar" }; return grid(o, 46, 10, 6, 3, 7, 3) end,
		right = function() local o = { { 4, 4, 76, 48, "panel" }, { 84, 12, 28, 32, "accentfill" } }; frameOf(o, 84, 12, 28, 32, "accent"); o[#o + 1] = { 89, 18, 18, 3, "bar" }; o[#o + 1] = { 89, 25, 18, 3, "bar" }; return grid(o, 10, 10, 6, 3, 7, 3) end,
	},
	-- (2.0.0-beta2) what a tab shows: a window's bottom edge with its tabs, as names or as icons
	tabStyle = {
		text = function() local o = { { 2, 2, 116, 34, "panel" } }; frameOf(o, 2, 2, 116, 34, "edge"); grid(o, 8, 8, 9, 2, 7, 3)
			o[#o + 1] = { 8, 38, 30, 10, "accentfill" }; frameOf(o, 8, 38, 30, 10, "accent"); o[#o + 1] = { 13, 42, 20, 3, "bar" }
			frameOf(o, 41, 38, 34, 10, "edge"); o[#o + 1] = { 46, 42, 24, 3, "dim" }; frameOf(o, 78, 38, 26, 10, "edge"); o[#o + 1] = { 83, 42, 16, 3, "dim" }
			return o end,
		-- (2.0.0-beta26) Icons and Names: each tab its small icon, then its name
		-- (2.0.0-beta28, Shweep: "can we slightly lift those grey rectangles so they appear better vertically center on the
		-- grey squares") each name's line one unit higher, level with its icon's middle (it was at 43)
		both = function() local o = { { 2, 2, 116, 34, "panel" } }; frameOf(o, 2, 2, 116, 34, "edge"); grid(o, 8, 8, 9, 2, 7, 3)
			o[#o + 1] = { 8, 38, 34, 12, "accentfill" }; frameOf(o, 8, 38, 34, 12, "accent"); o[#o + 1] = { 11, 41, 6, 6, "bar" }; o[#o + 1] = { 20, 42, 18, 3, "bar" }
			for _, x in ipairs({ 45, 78 }) do frameOf(o, x, 38, 30, 12, "edge"); o[#o + 1] = { x + 3, 41, 6, 6, "block" }; o[#o + 1] = { x + 12, 42, 14, 3, "dim" } end
			return o end,
		icons = function() local o = { { 2, 2, 116, 34, "panel" } }; frameOf(o, 2, 2, 116, 34, "edge"); grid(o, 8, 8, 9, 2, 7, 3)
			o[#o + 1] = { 8, 38, 14, 12, "accentfill" }; frameOf(o, 8, 38, 14, 12, "accent"); o[#o + 1] = { 12, 41, 6, 6, "bar" }
			for i = 1, 5 do local x = 8 + i * 17; frameOf(o, x, 38, 14, 12, "edge"); o[#o + 1] = { x + 4, 41, 6, 6, "block" } end
			return o end,
		-- (2.0.0-beta16) No Tabs: the same window, a row of items more where the tabs were, and nothing under it
		none = function() local o = { { 2, 2, 116, 48, "panel" } }; frameOf(o, 2, 2, 116, 48, "edge"); grid(o, 8, 8, 9, 3, 7, 3)
			return o end,
	},
	-- (2.0.0-beta3) where the tabs stand: a window with its tabs along the bottom, or down its left or right edge
	-- (2.0.0-beta26) drawn as the tabs are now (Panel.TabsPicture): names, icons, or both; outside or inside
	tabPosition = {
		bottom = function(db) return Panel.TabsPicture(db, "bottom") end,
		left = function(db) return Panel.TabsPicture(db, "left") end,
		right = function(db) return Panel.TabsPicture(db, "right") end,
	},
	-- (2.0.0-beta4) along the bottom: the tabs hanging below the window, or inside it above the footer's line
	-- (2.0.0-beta26) Tab Placement: for the side the tabs are on, outside the window or inside it
	tabBottom = {
		below = function(db) return Panel.TabsPicture(db, nil, "outside") end,
		inside = function(db) return Panel.TabsPicture(db, nil, "inside") end,
	},
	-- (2.0.0-beta28) Collapsible Tabs: the tabs outside the window where they are, without the handle and with it in the
	-- seam (drawn outside even while greyed, so the card shows what it needs)
	tabsCollapsible = {
		[false] = function(db) return Panel.TabsPicture(db, nil, "outside") end,
		[true] = function(db) return Panel.TabsPicture(db, nil, "outside", true) end,
	},
	-- (2.0.0-beta31) Hide Tabs in Travel Mode: the window in Travel Mode, its signpost lit; Off, the tabs beside it, On,
	-- gone. The handle only while Collapsible Tabs is on (his "we will only show the collapse version for travel mode if
	-- that is also on?": yes)
	tabsTravelHide = {
		[false] = function(db) return Panel.TravelPicture(db, false) end,
		[true] = function(db) return Panel.TravelPicture(db, true) end,
	},
}
-- (2.0.0-beta26) The tabs as Tab Type, Tab Position and Tab Placement set them, for the drawings of the last two (and,
-- with handle, of Collapsible Tabs). On the right the layout is the left's mirrored, but never a tab's own contents: the
-- icon is always before the name (Shweep: "okay about icon always before name").
do
	local function tabAt(o, x, y, w, h, sel, kind)
		if sel then o[#o + 1] = { x, y, w, h, "accentfill" }; frameOf(o, x, y, w, h, "accent") else frameOf(o, x, y, w, h, "edge") end
		local mid = y + math.floor(h / 2)
		if kind == "icons" then o[#o + 1] = { x + math.floor((w - 6) / 2), y + math.floor((h - 6) / 2), 6, 6, sel and "bar" or "block" }
		elseif kind == "both" then
			-- (2.0.0-beta28, Shweep: "slightly lift those grey rectangles") the name's line level with the icon's middle:
			-- one unit higher than beta26 drew it
			o[#o + 1] = { x + 3, y + math.floor((h - 5) / 2), 5, 5, sel and "bar" or "block" }
			o[#o + 1] = { x + 10, mid - 2, w - 14, 3, sel and "bar" or "dim" }
		else o[#o + 1] = { x + 4, mid - 1, w - 8, 3, sel and "bar" or "dim" } end
		return o
	end
	local ACROSS, ALONG = { text = 24, both = 28, icons = 12 }, { text = 18, both = 22, icons = 12 }
	local function windowAt(o, x, y, w, h, cols, rows)
		o[#o + 1] = { x, y, w, h, "panel" }; frameOf(o, x, y, w, h, "edge"); return grid(o, x + 6, y + 6, cols, rows, 7, 3)
	end
	-- (2.0.0-beta30, Shweep: "can we also fix the skeleton for the collapsible tabs so the handle looks better and more
	-- like a pointy thing or something") The handle as the real one: the window's edge bending into a small six-sided tab,
	-- an arrow in it pointing out at the tabs. One small file in the accent (tools/generate_tab_handle.py), its edge one
	-- unit in from its outside end; along a side, turned, and on the right turned over. (beta28 drew a box with a bar.)
	local function handleAt(o, x, y, w, h, along, flip)
		o[#o + 1] = { x, y, w, h, "accent", file = Panel.HANDLE_CARD .. along .. ".tga", flip = flip }
		return o
	end
	-- pos: "bottom", "left" or "right" (nil: where the tabs are); place: "outside" or "inside" (nil: as set)
	function Panel.TabsPicture(db, pos, place, handle)
		db = db or ns.db or {}
		local kind = (db.tabStyle == "icons" or db.tabStyle == "both") and db.tabStyle or "text"
		pos = pos or ((db.tabPosition == "left" or db.tabPosition == "right") and db.tabPosition or "bottom")
		if not place then
			local v = db.tabBottom
			if pos == "bottom" then place = (v == "below" or (v ~= "inside" and ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn())) and "outside" or "inside"
			else place = (v == "inside") and "inside" or "outside" end
		end
		local o = {}
		if pos == "bottom" then
			local tw = ALONG[kind]
			if place == "inside" then
				windowAt(o, 22, 2, 76, 52, 6, 2)
				local x = 26
				for i = 1, 6 do if x + tw > 94 then break end tabAt(o, x, 32, tw, 10, i == 1, kind); x = x + tw + 2 end
				o[#o + 1] = { 26, 45, 68, 1, "edge" }; o[#o + 1] = { 26, 48, 22, 3, "dim" }
			else
				windowAt(o, 22, 2, 76, 36, 6, 2)
				local x = 24
				for i = 1, 6 do if x + tw > 100 then break end tabAt(o, x, 40, tw, 10, i == 1, kind); x = x + tw + 2 end
				if handle then handleAt(o, 52, 30.5, 16, 8, "h") end   -- (its edge on the window's foot, 37.5)
			end
			return o
		end
		local tw = ACROSS[kind]
		local flip = pos == "right"
		local function X(x, w) if flip then return 120 - x - w end return x end
		if place == "inside" then
			windowAt(o, 2, 2, 116, 52, 0, 0)
			for i = 0, 3 do tabAt(o, X(6, tw), 6 + i * 12, tw, 10, i == 0, kind) end
			o[#o + 1] = { X(6 + tw + 3, 1), 6, 1, 44, "edge" }
			local gx = 6 + tw + 7
			for _, r in ipairs(grid({}, gx, 6, math.floor((114 - gx) / 10), 3, 7, 3)) do r[1] = X(r[1], r[3]); o[#o + 1] = r end
		else
			local x0 = math.floor((120 - (tw + 2 + 76)) / 2)
			for i = 0, 3 do tabAt(o, X(x0, tw), 6 + i * 12, tw, 10, i == 0, kind) end
			for _, r in ipairs(windowAt({}, x0 + tw + 2, 2, 76, 52, 6, 3)) do r[1] = X(r[1], r[3]); o[#o + 1] = r end
			-- (its edge on the window's edge, the column at x0 + tw + 2)
			if handle then handleAt(o, X(x0 + tw + 2 - 0.5, 8), 20, 8, 16, "v", flip) end
		end
		return o
	end
	-- (2.0.0-beta31) The window in Travel Mode, for Hide Tabs in Travel Mode's cards: the tabs where Tab Position puts
	-- them, outside (hide: gone); the title strip with the Travel Mode signpost lit at its right end, as on the toolbar
	-- (the card teaches the icon); the handle while Collapsible Tabs is on.
	function Panel.TravelPicture(db, hide)
		db = db or ns.db or {}
		local kind = (db.tabStyle == "icons" or db.tabStyle == "both") and db.tabStyle or "text"
		local pos = (db.tabPosition == "left" or db.tabPosition == "right") and db.tabPosition or "bottom"
		local handle = db.tabsCollapsible and true or false
		local o = {}
		local wx, wy, ww, wh
		if pos == "bottom" then
			wx, wy, ww, wh = 22, 2, 76, 36
			o[#o + 1] = { wx, wy, ww, wh, "panel" }; frameOf(o, wx, wy, ww, wh, "edge")
			if not hide then
				local tw, x = ALONG[kind], 24
				for i = 1, 6 do if x + tw > 100 then break end tabAt(o, x, 40, tw, 10, i == 1, kind); x = x + tw + 2 end
			end
			if handle then handleAt(o, 52, 30.5, 16, 8, "h") end
		else
			local tw = ACROSS[kind]
			local flip = pos == "right"
			local function X(x, w) if flip then return 120 - x - w end return x end
			local x0 = math.floor((120 - (tw + 2 + 76)) / 2)
			if not hide then for i = 0, 3 do tabAt(o, X(x0, tw), 6 + i * 12, tw, 10, i == 0, kind) end end
			wx, wy, ww, wh = X(x0 + tw + 2, 76), 2, 76, 52
			o[#o + 1] = { wx, wy, ww, wh, "panel" }; frameOf(o, wx, wy, ww, wh, "edge")
			if handle then handleAt(o, X(x0 + tw + 2 - 0.5, 8), 20, 8, 16, "v", flip) end
		end
		-- the title strip, the signpost lit at its right end beside the close button
		o[#o + 1] = { wx + 1, wy + 11, ww - 2, 1, "edge" }
		o[#o + 1] = { wx + ww - 21, wy + 2, 10, 8, "accentfill" }
		o[#o + 1] = { wx + ww - 20, wy + 2, 8, 8, "accent", file = Panel.SIGNPOST }
		o[#o + 1] = { wx + ww - 8, wy + 3.5, 5, 5, "dim" }
		-- a compact window's items: two rows
		grid(o, wx + 6, wy + 16, 6, 2, 7, 3)
		return o
	end
end
Panel.PICTURES = PICTURES
-- (2.3.0-beta2, the maintainer's drawings for Quick Setup's Auto Size step, settled 5 Dec: "perfect") Auto Height: Off,
-- a window that stops at a size, the next row cut off and a scrollbar; On, a taller window with an arrow up over it.
-- Auto Width: the same window both ways, a line over it; Off, an arrowhead at each end (a width you set); On, end caps
-- (as wide as its icons). His "auto width off vs on need small tweak to their graphic as they almost look same".
do
	local function up(o, cx, y)   -- an arrowhead and a short shaft, pointing up, its tip at y
		o[#o + 1] = { cx - 1, y, 2, 1, "accent" }; o[#o + 1] = { cx - 2, y + 1, 4, 1, "accent" }
		o[#o + 1] = { cx - 3, y + 2, 6, 1, "accent" }; o[#o + 1] = { cx - 1, y + 3, 2, 3, "accent" }
		return o
	end
	local function widthWindow()
		local o = { { 26, 16, 68, 32, "panel" } }; frameOf(o, 26, 16, 68, 32, "edge"); return grid(o, 32, 22, 6, 2, 7, 3)
	end
	PICTURES.autoHeight = {
		[false] = function()
			local o = { { 27, 8, 66, 40, "panel" } }; frameOf(o, 27, 8, 66, 40, "edge"); grid(o, 33, 14, 5, 3, 7, 3)
			for c = 0, 4 do o[#o + 1] = { 33 + c * 10, 44, 7, 3, "block" } end   -- the next row, cut off
			o[#o + 1] = { 85, 11, 3, 34, "dim" }; o[#o + 1] = { 85, 11, 3, 14, "accent" }   -- the scrollbar: its track and thumb
			return o
		end,
		[true] = function()
			local o = { { 36, 9, 48, 46, "panel" } }; frameOf(o, 36, 9, 48, 46, "edge"); grid(o, 42, 14, 4, 4, 7, 3)
			return up(o, 60, 1)
		end,
	}
	PICTURES.autoWidth = {
		[false] = function()
			local o = widthWindow()
			o[#o + 1] = { 30, 10, 60, 1.2, "accent" }
			for i, hh in ipairs({ 1.2, 3, 5, 7 }) do   -- stepped arrowheads, their tips at 24 and 96
				local y = 10.6 - hh / 2
				o[#o + 1] = { 24 + (i - 1) * 1.6, y, 1.6, hh, "accent" }; o[#o + 1] = { 94.4 - (i - 1) * 1.6, y, 1.6, hh, "accent" }
			end
			return o
		end,
		[true] = function()
			local o = widthWindow()
			o[#o + 1] = { 26, 10, 68, 1, "accent" }; o[#o + 1] = { 26, 7, 1, 7, "accent" }; o[#o + 1] = { 93, 7, 1, 7, "accent" }
			return o
		end,
	}
end
-- (2.5.0-beta28, Shweep: "can we make wraparound a setting", "a setting about if wraparound escapes to tabs or stays
-- within the grid?", "ideally this is quick setup if using a controller") Wrap Around at the Edges and Wrap Around To: a
-- window with two rows of icons, the second row's last one chosen. On, an arrow out past it, under the rows and up into
-- the row's first icon; Off, a short one stopping at a bar. Your Bags and Your Tabs: the same with the tabs at the side
-- (on the right, mirrored), the arrow up into the row's first icon, or on out to the tab on its line, lit.
do
	local function wrapPicture(mode, db)
		db = db or ns.db or {}
		local withTabs = mode == "bags" or mode == "tabs"
		local flip = withTabs and db.tabPosition == "right"
		local wx = withTabs and 34 or 20
		local o = {}
		local function R(x, y, w, h, tone) o[#o + 1] = { flip and (120 - x - w) or x, y, w, h, tone } end
		R(wx, 8, 80, 40, "panel")
		R(wx, 8, 80, 1, "edge"); R(wx, 47, 80, 1, "edge"); R(wx, 8, 1, 40, "edge"); R(wx + 79, 8, 1, 40, "edge")
		for r = 0, 1 do for c = 0, 5 do R(wx + 7 + c * 10, 14 + r * 10, 7, 7, (r == 1 and c == 5) and "accent" or "block") end end
		local ex, my = wx + 64, 27   -- the chosen icon's right edge, its middle
		if mode == "off" then
			R(ex, my, 6, 1.2, "accent"); R(ex + 6, 22, 2, 11, "accent")
			return o
		end
		if withTabs then
			for i, ty in ipairs({ 10, 22, 34 }) do
				local sel = mode == "tabs" and i == 2
				local tone = sel and "accent" or "edge"
				if sel then R(8, ty, 20, 10, "accentfill") end
				R(8, ty, 20, 1, tone); R(8, ty + 9, 20, 1, tone); R(8, ty, 1, 10, tone); R(27, ty, 1, 10, tone)
				R(12, ty + 4, 12, 2, sel and "bar" or "dim")
			end
		end
		local toX = (mode == "tabs") and 17.4 or (wx + 10)
		local tipY = (mode == "tabs") and 33 or 32
		R(ex, my, 5, 1.2, "accent"); R(ex + 5, my, 1.2, 14, "accent")
		R(toX, 39.8, ex + 6.2 - toX, 1.2, "accent")
		R(toX, tipY + 3, 1.2, 41 - (tipY + 3), "accent")
		R(toX - 0.4, tipY, 2, 1, "accent"); R(toX - 1.4, tipY + 1, 4, 1, "accent"); R(toX - 2.4, tipY + 2, 6, 1, "accent")
		return o
	end
	PICTURES.ctlWrap = {
		[true] = function(db) return wrapPicture("on", db) end,
		[false] = function(db) return wrapPicture("off", db) end,
	}
	PICTURES.ctlWrapTo = {
		bags = function(db) return wrapPicture("bags", db) end,
		tabs = function(db) return wrapPicture("tabs", db) end,
	}
	Panel.WrapPicture = wrapPicture
end
Panel.HANDLE_CARD = "Interface\\AddOns\\BagSmith\\Media\\ui-tabhandle-card-"   -- (2.0.0-beta30) the card's handle
-- (2.0.0-beta5) Item Icons' drawings. They show item icons and one bag slot, not a window, so they have two pieces of
-- their own. The borders are in the game's rarity colors (the tones "q0", Poor's grey, to "q4", Epic's purple): what
-- Rarity Borders changes is which icons wear their color, and the look's own quiet tones could not say that.
do
	-- An item icon: its picture, and around it a border t thick in tone. No tone: no border, the picture fills the icon.
	local function iconOf(out, x, y, size, tone, t)
		t = tone and (t or 1) or 0
		out[#out + 1] = { x + t, y + t, size - 2 * t, size - 2 * t, "block" }
		if tone then frameOf(out, x, y, size, size, tone, t) end
		return out
	end
	-- Rarity Borders: five icons, Poor to Epic, bordered from one rarity up (0: all of them; 2: green and up; 5: none)
	local function rarityRow(from)
		local o = {}
		for q = 0, 4 do iconOf(o, 8 + q * 22, 20, 16, q >= from and ("q" .. q) or nil, 2) end
		return o
	end
	PICTURES.border = {
		all = function() return rarityRow(0) end,
		unc = function() return rarityRow(2) end,
		off = function() return rarityRow(5) end,
	}
	-- Icon Border Weight: three icons, green, blue and purple, with a thin border or a heavy one
	local function weightRow(t)
		local o = {}
		for i = 0, 2 do iconOf(o, 12 + i * 36, 16, 24, "q" .. (i + 2), t) end
		return o
	end
	PICTURES.borderWeight = {
		normal = function() return weightRow(1) end,
		bold = function() return weightRow(3) end,
	}
	-- (2.0.0-beta6, Shweep on beta5: "can quest items also be a skeleton under rarity borders?") Gold Frame for Quest
	-- Items: the same five icons as the row above it, bare, and the one in the middle, the quest item, in its gold
	-- frame or without it. Its two choices are the setting's own true and false.
	local function questRow(framed)
		local o = {}
		for i = 0, 4 do iconOf(o, 8 + i * 22, 20, 16, framed and i == 2 and "quest" or nil, 2) end
		return o
	end
	PICTURES.questFrame = {
		[true] = function() return questRow(true) end,
		[false] = function() return questRow(false) end,
	}
	-- (2.3.0-beta4) Unusable Items: one green item, larger, with the red overlay over it or without
	local function unusableItem(red)
		local o = {}
		local size = 36
		local x, y = (PIC_W - size) / 2, (PIC_H - size) / 2
		iconOf(o, x, y, size, "q2", 2)
		if red then o[#o + 1] = { x + 2, y + 2, size - 4, size - 4, "unusable", nil, 1 } end
		return o
	end
	PICTURES.unusableOverlay = {
		[true] = function() return unusableItem(true) end,
		[false] = function() return unusableItem(false) end,
	}
	-- (2.3.0-beta2, Shweep on beta1's three drawings: "new junk image cards are rather confusing to understand what the
	-- focus of the decision is"; of two ways shown him, "option B and instead of the checkbox just have 4 side by side.
	-- also maybe this is one time we use a sample Junk item ID: 134321") Dim Junk: one junk item, larger, as the bags
	-- show it, on a junk item's icon (Panel.DimJunkIcon), greyed, tinted and faded with the bags' own calls and the
	-- look's own numbers (Core/Junk.lua J.LOOKS, as J:Decorate uses them), so each card is the real effect; Off shows it
	-- in its own colors. On its top left corner, the junk coin as the bags draw it: their art (J:SetCoin), J.COIN_SCALE
	-- of the icon's width, one in from its corner. Two pieces that are pictures of their own (drawPicture's art), named
	-- by their tones, the coin drawn over the item.
	-- The icon (Shweep, 5 Dec, on whether 134321 was an item or an icon: "just pick any colorful icon that looks like
	-- junk"): a red creature organ, the kind of grey loot players sell, colorful so each look's change shows. The first of
	-- these the game has (GetFileIDFromPath, as BagBar's key ring art asks); if it has none of them, or can't say, a plain
	-- piece of gear, Icon Corners' sample item's (Core/Corners.lua C.SAMPLE), an icon BagSmith already shows.
	Panel.DIM_JUNK_ICONS = { "Interface\\Icons\\INV_Misc_Organ_03", "Interface\\Icons\\INV_Misc_Eye_01", "Interface\\Icons\\INV_Misc_MonsterClaw_04" }
	Panel.DIM_JUNK_STOCK = "Interface\\Icons\\INV_Chest_Cloth_17"
	function Panel.DimJunkIcon()
		if type(GetFileIDFromPath) == "function" then
			for _, path in ipairs(Panel.DIM_JUNK_ICONS) do
				local ok, id = pcall(GetFileIDFromPath, path)
				if ok and type(id) == "number" and id > 0 then return path end
			end
		end
		return Panel.DIM_JUNK_STOCK
	end
	-- the item on its texture, its edge trimmed as the bags trim an icon's
	-- (2.3.0-beta3) cropped as the bags crop an icon in the skin shown (ns.Buttons.PoorFrame)
	function Panel.DimJunkArt(t)
		local c = ns.Buttons.PoorFrame(ns.db).crop
		t:SetTexture(Panel.DimJunkIcon()); t:SetTexCoord(c, 1 - c, c, 1 - c)
	end
	local WHITE = "Interface\\Buttons\\WHITE8X8"
	-- (2.3.0-beta3, Shweep: "Dim Junk should have had the appropriate junk color bag frame around it based on the style
	-- viewed in") the item in the frame the bags give a grey item in the skin shown (ns.Buttons.PoorFrame): Modern's drawn
	-- border as four edges; Classic's frame art over the item, the item masked to its shape. Dimming touches the item only
	-- (Core/Junk.lua J:Decorate), so the frame is the same on all four cards. Item, frame, then the coin on top.
	local function junkItem(look)
		local lk = look and ns.Junk.LOOKS[look]
		local size = 48
		local x, y = (PIC_W - size) / 2, (PIC_H - size) / 2
		local coin = math.floor(size * ns.Junk.COIN_SCALE + 0.5)
		local pf = ns.Buttons.PoorFrame(ns.db)
		local o = {
			{ x, y, size, size, "item", nil, 0, art = Panel.DimJunkArt, desat = lk and true or nil, tint = lk and lk.tint, alpha = lk and lk.alpha, mask = pf.mask },
		}
		local function edge(ex, ey, ew, eh) o[#o + 1] = { ex, ey, ew, eh, "frame", nil, 1, art = function(t) t:SetTexture(WHITE) end, tint = pf.color, alpha = pf.alpha } end
		if pf.classic then
			o[#o + 1] = { x, y, size, size, "frame", nil, 1, art = function(t) t:SetTexture(pf.file) end, tint = pf.color, alpha = pf.alpha }
		else
			local th = pf.thick
			edge(x, y, size, th); edge(x, y + size - th, size, th)
			edge(x, y + th, th, size - 2 * th); edge(x + size - th, y + th, th, size - 2 * th)
		end
		o[#o + 1] = { x + 1, y + 1, coin, coin, "coin", nil, 2, art = function(t) ns.Junk:SetCoin(t) end }
		return o
	end
	PICTURES.__dimJunk = {
		off = function() return junkItem(nil) end,
		sepia = function() return junkItem("sepia") end,
		gray = function() return junkItem("gray") end,
		bw = function() return junkItem("bw") end,
	}
	-- A special bag's slot, empty or with an item in it, as its indicator draws it: a soft glow inside the slot
	-- (strongest at the edge, fading toward the middle), the slot's frame in color, or plain. These settings are made
	-- per kind of bag ("glowEmpty_herb"), so a picture row finds them by the key's stem (Panel:Pick). The pieces
	-- overlap, so each says how far up it is drawn: the slot, the item, the glow, the frame.
	local function slotOf(filled, style)
		local o = { { 41, 9, 38, 38, filled and "block" or "panel", nil, 0 } }
		if filled then o[#o + 1] = { 52, 20, 16, 16, "bar", nil, 1 } end
		if style == "glow" then
			-- three rings, each weaker than the one outside it. Their sides stop short of the corners: these tones are
			-- see-through, and two pieces over one another there would show as a brighter square.
			local function ring(x, y, w, h, tone, t)
				o[#o + 1] = { x, y, w, t, tone, nil, 2 }; o[#o + 1] = { x, y + h - t, w, t, tone, nil, 2 }
				o[#o + 1] = { x, y + t, t, h - 2 * t, tone, nil, 2 }; o[#o + 1] = { x + w - t, y + t, t, h - 2 * t, tone, nil, 2 }
			end
			ring(41, 9, 38, 38, "glow1", 2); ring(43, 11, 34, 34, "glow2", 2); ring(45, 13, 30, 30, "accentfill", 3)
		end
		local n = #o + 1
		if style == "frame" then frameOf(o, 40, 8, 40, 40, "accent", 2) else frameOf(o, 40, 8, 40, 40, "edge", 1) end
		for i = n, #o do o[i][7] = 3 end
		return o
	end
	PICTURES.glowEmpty = {
		glow = function() return slotOf(false, "glow") end,
		frame = function() return slotOf(false, "frame") end,
		off = function() return slotOf(false, "off") end,
	}
	PICTURES.glowFilled = {
		glow = function() return slotOf(true, "glow") end,
		frame = function() return slotOf(true, "frame") end,
		off = function() return slotOf(true, "off") end,
	}
end
Panel.TONE_SOFT = { text = 0.25, back = 0.2 }   -- (2.0.0-beta6) how far a rarity color goes toward the text's, then the window's
-- (2.0.0-beta7) The Organize pages' drawings. Open with Sections: a window of items all together, in sections, or in
-- sections that are your bags (a bag's icon before each heading, as By Bag's headings have had since 1.12). Reagent
-- Bag: its items, in the accent, among the others or in a section of their own.
do
	-- a window whose items are in sections: a heading over one row of icons for each count; bags: a bag before each heading
	local function sectioned(counts, bags)
		local o = windowOf()
		for i, n in ipairs(counts) do
			local y = 7 + (i - 1) * 16
			if bags then o[#o + 1] = { 8, y - 1, 5, 5, "accent" } end
			o[#o + 1] = { bags and 16 or 8, y, 26, 3, "bar" }
			grid(o, 8, y + 6, n, 1, 7, 3)
		end
		return o
	end
	PICTURES.grp = {
		none = function() local o = windowOf(); grid(o, 8, 8, 11, 3, 7, 3); return grid(o, 8, 38, 6, 1, 7, 3) end,
		type = function() return sectioned({ 11, 7, 9 }) end,
		bag = function() return sectioned({ 11, 8, 5 }, true) end,
	}
	-- Global Inventory's own choice has the first two (its key is not a setting's: pickCurrent)
	PICTURES.__globalGrp = { none = PICTURES.grp.none, type = PICTURES.grp.type }
	local REAGENT = { [2] = true, [5] = true, [9] = true, [14] = true, [18] = true }   -- which of the mixed icons are reagents
	PICTURES.reagent = {
		inline = function()
			local o = windowOf(); o[#o + 1] = { 8, 7, 26, 3, "bar" }
			for i = 0, 21 do o[#o + 1] = { 8 + (i % 11) * 10, 13 + math.floor(i / 11) * 10, 7, 7, REAGENT[i] and "accent" or "block" } end
			return o
		end,
		lane = function()
			local o = windowOf(); o[#o + 1] = { 8, 7, 26, 3, "bar" }
			grid(o, 8, 13, 11, 1, 7, 3); grid(o, 8, 23, 6, 1, 7, 3)
			o[#o + 1] = { 8, 37, 26, 3, "accent" }
			return grid(o, 8, 43, 5, 1, 7, 3, "accent")
		end,
	}
end
-- (2.0.0-beta8, Shweep on beta7: "highlight pinned sections seems a bit buried and could be another skeleton to help
-- understand what it does") Highlight Pinned Sections: a window of three sections whose first is pinned (the accent
-- mark before its name), with the light accent band behind it or without. Its two choices are the setting's own true
-- and false. The band is drawn first, under the section's name and icons.
do
	local function pinned(band)
		local o = windowOf()
		if band then o[#o + 1] = { 5, 4, 110, 18, "accentfill" } end
		for i, n in ipairs({ 7, 11, 9 }) do
			local y = 7 + (i - 1) * 16
			if i == 1 then o[#o + 1] = { 8, y - 1, 5, 5, "accent" } end
			o[#o + 1] = { i == 1 and 16 or 8, y, 26, 3, "bar" }
			grid(o, 8, y + 6, n, 1, 7, 3)
		end
		return o
	end
	PICTURES.pinnedHighlight = {
		[true] = function() return pinned(true) end,
		[false] = function() return pinned(false) end,
	}
end
local function toneColor(tone)
	if tone == "accent" then local r, g, b = Skins:Accent(); return r, g, b, 0.9 end
	if tone == "accentfill" then local r, g, b = Skins:Accent(); return r, g, b, 0.14 end
	if tone == "edge" then local r, g, b = Skins:Color("line"); return r, g, b, 0.9 end
	-- (2.0.0-beta3) the Classic drawing's portrait, in the look's own colors (its gold tones are gone). The ring is the
	-- line color and its middle the window's background, both solid, so the frame under them does not show through.
	if tone == "circle" then local r, g, b = Skins:Color("line"); return r, g, b, 1 end
	if tone == "hole" then local c = Skins:Current().bg; return c[1], c[2], c[3], 1 end
	-- (2.0.0-beta5) Item Icons' drawings. A special bag's inner glow: the accent, strong at the slot's edge ("glow1")
	-- and weaker further in ("glow2"; its last, faintest ring is "accentfill").
	if tone == "glow1" then local r, g, b = Skins:Accent(); return r, g, b, 0.55 end
	if tone == "glow2" then local r, g, b = Skins:Accent(); return r, g, b, 0.3 end
	-- An item's border in its rarity's color: "q0" is Poor, "q4" Epic. "quest" is the gold of a quest item's frame
	-- (Buttons.lua's). (2.0.0-beta6, Shweep on beta5: "I do think slightly toned down color-wise") Not the game's full
	-- colors as the bags draw them, which shouted beside the other drawings: each is still plainly its own color, a
	-- quarter of the way to the drawings' text color and a fifth of the way back to the window's (Panel.TONE_SOFT).
	-- Solid, like the full colors were: a frame's sides overlap at its corners, and a see-through one would show them.
	local q = tonumber(tostring(tone):match("^q(%d)$"))
	if q or tone == "quest" then
		local r, g, b = 1, 0.82, 0
		if q then r, g, b = C_Item.GetItemQualityColor(q); r, g, b = r or 1, g or 1, b or 1 end
		local tr, tg, tb = Skins:Color("text")
		local bg = Skins:Current().bg
		local m, d = Panel.TONE_SOFT.text, Panel.TONE_SOFT.back
		r, g, b = r + (tr - r) * m, g + (tg - g) * m, b + (tb - b) * m
		return r + (bg[1] - r) * d, g + (bg[2] - g) * d, b + (bg[3] - b) * d, 1
	end
	if tone == "panel" then return 1, 1, 1, 0.045 end
	-- (2.3.0-beta4) the Unusable Item Overlay's red, as Core/Usability.lua washes an item (at its default strength)
	if tone == "unusable" then return 0.85, 0.1, 0.1, 0.35 end
	local r, g, b = Skins:Color("text")
	return r, g, b, (tone == "bar" and 0.38) or (tone == "dim" and 0.16) or (tone == "faint" and 0.09) or 0.24   -- (block: 0.24)
end
Panel.ToneColor = toneColor   -- (2.0.0-beta3, for the tests: the color a drawing's tone is given)
Panel.PICK_CANVAS_H, Panel.PICK_MAX_W = 62, 132
local ART_PLAIN = { 1, 1, 1 }   -- (2.3.0-beta2) a picture piece in its own colors
local function drawPicture(card, spec, w, h)
	card.px = card.px or {}
	-- one scale for both directions, and the drawing in the middle of whatever room is left over
	local k = math.min(w / PIC_W, h / PIC_H)
	local ox, oy = (w - PIC_W * k) / 2, (h - PIC_H * k) / 2
	local n = 0
	for _, r in ipairs(spec or {}) do
		n = n + 1
		local t = card.px[n]
		if not t then t = card.canvas:CreateTexture(nil, "ARTWORK"); card.px[n] = t end
		if r.art then
			-- (2.3.0-beta2) a piece that is a picture of its own (Dim Junk's item and its coin): r.art puts it on, as the bags
			-- put theirs on their textures; then, as the bags do, it is greyed (r.desat), tinted (r.tint) and faded (r.alpha),
			-- or left in its own colors
			if t.SetTexCoord then t:SetTexCoord(0, 1, 0, 1) end
			r.art(t)
			-- (2.3.0-beta3) masked to a shape (Classic's item, as the bags mask an icon), else no mask left from before
			if r.mask and t.AddMaskTexture and card.canvas.CreateMaskTexture then
				local m = t.pxMask or card.canvas:CreateMaskTexture()
				t.pxMask = m
				m:SetTexture(r.mask); m:ClearAllPoints(); m:SetAllPoints(t)
				if not t.masked then t:AddMaskTexture(m); t.masked = true end
			elseif t.masked then if t.RemoveMaskTexture then t:RemoveMaskTexture(t.pxMask) end t.masked = nil end
			t:SetDesaturated(r.desat and true or false)
			local c = r.tint or ART_PLAIN
			t:SetVertexColor(c[1], c[2], c[3], 1)
			t:SetAlpha(r.alpha or 1)
			t.file, t.art = nil, true
		else
			-- (2.3.0-beta2) a texture that held such a picture is plain again
			if t.art then t:SetDesaturated(false); t:SetAlpha(1); t.art = nil end
			if t.masked then if t.RemoveMaskTexture then t:RemoveMaskTexture(t.pxMask) end t.masked = nil end   -- (2.3.0-beta3)
			-- a round piece (the Classic look's portrait): the game's round mask as a filled disc; (2.0.0-beta30) a piece that
			-- names a file draws it, in its tone (a client not restarted since the file came draws the plain piece instead)
			local drawn = r.file and t:SetTexture(r.file)
			if not r.file or drawn == false then
				t:SetTexture(r[6] and "Interface\\CharacterFrame\\TempPortraitAlphaMask" or "Interface\\Buttons\\WHITE8X8")
			end
			if t.SetTexCoord then t:SetTexCoord(r.flip and 1 or 0, r.flip and 0 or 1, 0, 1) end
			t.file = (r.file and drawn ~= false) and r.file or nil
			t:SetVertexColor(toneColor(r[5]))
		end
		if t.SetDrawLayer then t:SetDrawLayer("ARTWORK", r[7] or 0) end   -- where pieces overlap, the higher one is on top
		t:ClearAllPoints(); t:SetPoint("TOPLEFT", card.canvas, "TOPLEFT", ox + r[1] * k, -(oy + r[2] * k))
		t:SetSize(math.max(1, r[3] * k), math.max(1, r[4] * k))
		t.tone, t.round = r[5], r[6] and true or nil
		t:Show()
	end
	for i = n + 1, #card.px do card.px[i]:Hide() end
	card.drawn = n
end
Panel.DrawPicture = drawPicture   -- (for the tests: a drawing on a card of any shape)
-- (2.3.0-beta3) the Icon Size and Junk & Unusable Items cards' lines, as the settings stand
function Panel.IconSizeLine(db)
	return L["%d, in Icons view"]:format(math.floor((tonumber(db.iconSize) or 0) + 0.5))
end
Panel.JUNK_LOOK_NAMES = { sepia = L["Sepia"], gray = L["Grayscale"], bw = L["Black and White"] }
function Panel.JunkLine(db)
	local look = Panel.DimJunkChoice(db)
	local junk = look == "off" and L["Junk not dimmed"] or L["Junk in %s"]:format(Panel.JUNK_LOOK_NAMES[look] or look)
	return ns.Facts(junk, db.unusableOverlay and L["unusable items in red"] or L["no red on unusable items"])
end
-- (2.3.0-beta2) Dim Junk's one choice, from its two stored settings: Off while Dim Junk is off, whatever look is kept;
-- otherwise the look it dims with (ns:Set below stores a choice back as the two)
function Panel.DimJunkChoice(db)
	db = db or ns.db
	if not db.dimJunk then return "off" end
	return (ns.Junk and ns.Junk.LOOKS[db.dimJunkLook]) and db.dimJunkLook or "sepia"
end
local function pickCurrent(key)
	if key == "__openWindows" then return ns.db.bagWindows and "all" or (ns.db.reagentWindow and "reagent" or "main") end
	if key == "__dimJunk" then return Panel.DimJunkChoice(ns.db) end   -- (2.3.0-beta2)
	if key == "iconLayout" then return Panel.IconLayout() end
	if key == "__globalGrp" then return ns.Inventory and ns.Inventory:Settings().grp or "type" end
	if key == "questFrame" then return ns.db.questFrame ~= false end   -- (2.0.0-beta6) on unless turned off, as the bags read it
	if key == "pinnedHighlight" then return ns.db.pinnedHighlight and true or false end   -- (2.0.0-beta8) a switch shown as two picture cards
	if key == "tabStyle" and ns.db.tabsHidden then return "none" end   -- (2.0.0-beta16) No Tabs, a switch of its own behind Tab Type
	-- (2.0.0-beta4) along the bottom, below or inside: the one in force ("auto" is the look's own way)
	if key == "tabBottom" then
		local v = ns.db.tabBottom
		-- (2.0.0-beta26) on a side: outside unless Inside was picked (beta28; beta26 and beta27 had outside only)
		if ns.db.tabPosition == "left" or ns.db.tabPosition == "right" then return v == "inside" and "inside" or "below" end
		if v == "below" or v == "inside" then return v end
		return (ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()) and "below" or "inside"
	end
	return ns.db[key]
end
-- extra (optional, 2.0.0-beta2): { label, onClick }, a small button at the right end of the help line (Shweep on
-- beta1: Reload Interface "just after the instructions explaining to use it - but aligned right").
function Panel:Pick(key, label, options, help, extra)
	local s = acquire(self, "pick", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, LINE)
		w.text = fs(w); w.help = fs(w); w.cards = {}
		w.btns = w.cards   -- a card answers as a written button did: its value, label, whether it is the one in use, its click
		return w
	end)
	s.key = key
	s.text:ClearAllPoints(); s.text:SetPoint("TOPLEFT", 2, -6)
	s.text:SetText(label); s.text:SetTextColor(Skins:Color("text"))
	newTag(s, Panel:IsNew("keys", key), s.text, (s.text:GetStringWidth() or 0) + 6)
	-- (2.0.0-beta32, Shweep on beta31, of Settings > Tabs: "tons of skeleton graphics"; his pick, Option A) In Settings a
	-- row none of whose choices can be made right now is one line: its name, quiet, and under it the reason its greyed
	-- cards gave when pointed at (Tab Position with No Tabs, Collapsible Tabs with the tabs inside), with no drawings.
	-- Quick Setup keeps the greyed cards (a step shows what it holds: his "still think a player should be aware").
	local allOff = #options > 0
	for _, o in ipairs(options) do if not o.off then allOff = false end end
	s.compact = (allOff and not self.wizard) and true or nil
	if s.compact then
		for j = 1, #s.cards do s.cards[j]:Hide() end
		if s.extraBtn then s.extraBtn:Hide() end
		if s.extraLink then s.extraLink:Hide() end
		s.text:SetTextColor(Skins:Color("muted"))
		local why = options[1].why or help
		local y = 6 + FONT_H
		if why and why ~= "" then
			s.help:ClearAllPoints(); s.help:SetPoint("TOPLEFT", 2, -(y + 2))
			s.help:SetText(why); s.help:SetTextColor(Skins:Color("muted"))
			y = y + 2 + wrapText(s.help, rowW - 4)
			s.help:Show()
		else
			s.help:SetText(""); s.help:Hide()
		end
		s:SetHeight(y + 8)
		self.y = self.y + s:GetHeight()
		return
	end
	local n = #options
	local gap = 8
	-- (2.3.0-beta2) narrower cards with number rows beside them (Panel:RowBeside)
	local cw = math.min(self.pickMaxW or Panel.PICK_MAX_W, math.floor((rowW - (n - 1) * gap) / n))
	local ch = Panel.PICK_CANVAS_H + 24
	local top = 6 + FONT_H + 6
	s.cardsTop, s.cardsH, s.cardsW = top, ch, n * cw + (n - 1) * gap
	local current = pickCurrent(key)
	local lr, lg, lb = Skins:Color("line")
	for i, opt in ipairs(options) do
		local c = s.cards[i]
		if not c then
			c = CreateFrame("Button", nil, s)
			c.fill = c:CreateTexture(nil, "BACKGROUND"); c.fill:SetAllPoints(); c.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
			c.edge = {}
			for e = 1, 4 do c.edge[e] = c:CreateTexture(nil, "BORDER"); c.edge[e]:SetTexture("Interface\\Buttons\\WHITE8X8") end
			c.canvas = CreateFrame("Frame", nil, c)
			c.label = fs(c, nil, "CENTER")
			-- (2.0.0-beta4) a card that cannot be chosen right now (opt.off) is greyed and does nothing
			-- (2.0.0-beta26) a card that stands for the only way there is right now (opt.still) is shown chosen and a
			-- click leaves the saved value as it is
			c:SetScript("OnClick", function(btn) if btn.off or btn.still then return end ns:Set(btn.parentKey, btn.value) end)
			-- (2.0.0-beta28, Shweep on beta24: "we need to make sure there is a tooltip or something to explain the options
			-- that get disabled") a greyed card says why, and what to change: its name, then the reason. Information, not
			-- help, so it shows with Show Help Tooltips off too. A greyed card gets no hover wash (View's hoverWash).
			c:SetScript("OnEnter", function(btn)
				if not (btn.off and btn.why and ns.TooltipsOK()) then return end
				GameTooltip:SetOwner(btn, "ANCHOR_TOP")
				ns.TipText(GameTooltip, btn.label:GetText() or "")
				ns.TipLine(GameTooltip, btn.why, 1, 0.82, 0, true)
				GameTooltip:Show()
			end)
			c:SetScript("OnLeave", function() GameTooltip:Hide() end)
			ns.HoverWash(c, 0.05)
			s.cards[i] = c
		end
		c.parentKey, c.value = key, opt[1]
		c.off = opt.off and true or nil
		c.why = c.off and opt.why or nil
		c.still = opt.still and true or nil
		c:SetAlpha(c.off and 0.35 or 1)
		c:SetSize(cw, ch)
		c:ClearAllPoints(); c:SetPoint("TOPLEFT", s, "TOPLEFT", (i - 1) * (cw + gap), -top)
		c.canvas:ClearAllPoints(); c.canvas:SetPoint("TOPLEFT", 6, -6); c.canvas:SetSize(cw - 12, Panel.PICK_CANVAS_H - 6)
		-- (2.0.0-beta5) a setting made once per kind of special bag ("glowEmpty_herb") has no drawings under its own
		-- key: every kind shares the ones under the key's stem ("glowEmpty")
		local pics = PICTURES[key] or PICTURES[tostring(key):match("^(glow%a+)_")]
		drawPicture(c, pics and pics[opt[1]] and pics[opt[1]](ns.db) or nil, cw - 12, Panel.PICK_CANVAS_H - 6)
		c.label:ClearAllPoints(); c.label:SetPoint("BOTTOM", c, "BOTTOM", 0, 7); c.label:SetText(opt[2])
		-- the one in use: the accent around it, two pixels; the others a quiet line
		c.active = current == opt[1] and not c.off
		local t = c.active and 2 or 1
		c.edge[1]:ClearAllPoints(); c.edge[1]:SetPoint("TOPLEFT"); c.edge[1]:SetPoint("TOPRIGHT"); c.edge[1]:SetHeight(t)
		c.edge[2]:ClearAllPoints(); c.edge[2]:SetPoint("BOTTOMLEFT"); c.edge[2]:SetPoint("BOTTOMRIGHT"); c.edge[2]:SetHeight(t)
		c.edge[3]:ClearAllPoints(); c.edge[3]:SetPoint("TOPLEFT"); c.edge[3]:SetPoint("BOTTOMLEFT"); c.edge[3]:SetWidth(t)
		c.edge[4]:ClearAllPoints(); c.edge[4]:SetPoint("TOPRIGHT"); c.edge[4]:SetPoint("BOTTOMRIGHT"); c.edge[4]:SetWidth(t)
		for e = 1, 4 do
			if c.active then local r, g, b = Skins:Accent(); c.edge[e]:SetVertexColor(r, g, b, 1) else c.edge[e]:SetVertexColor(lr, lg, lb, 0.7) end
		end
		c.fill:SetVertexColor(1, 1, 1, c.active and 0.06 or 0.02)
		c.label:SetTextColor(Skins:Color(c.active and "heading" or "muted"))
		c:Show()
	end
	for j = n + 1, #s.cards do s.cards[j]:Hide() end
	local y = top + ch
	local extraW = 0
	if extra then
		if not s.extraBtn then
			s.extraBtn = ns.TextButton(s, "", 60, function(btn) if btn.onExtra then btn.onExtra(btn) end end)
			s.extraBtn:SetHeight(22)
		end
		local e = s.extraBtn
		-- (2.0.0-beta11, Shweep: "reload interface should be a blue/silver link inside setup") inside Quick Setup it
		-- is a link, as that window's other lesser things to press are; in Settings it is the button it was
		if self.wizard then
			e:Hide()
			if not s.extraLink then s.extraLink = Panel.Link(s) end
			e = s.extraLink
			e.go = extra.onClick
			e.label:SetText(extra.label)
			e:SetWidth(math.ceil(e.label:GetStringWidth() or 0) + 4)
			e:SetHeight(22)
			e:Paint(false)
		else
			if s.extraLink then s.extraLink:Hide() end
			e.onExtra = extra.onClick
			e.label:SetText(extra.label)
			e:SetWidth(math.max(44, math.ceil(e.label:GetStringWidth() or 0) + 16))
		end
		e:ClearAllPoints(); e:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, -(y + 4))
		e:Show()
		extraW = e:GetWidth() + 10
	else
		if s.extraBtn then s.extraBtn:Hide() end
		if s.extraLink then s.extraLink:Hide() end
	end
	if help and help ~= "" then
		s.help:ClearAllPoints(); s.help:SetPoint("TOPLEFT", 2, -(y + 6 + (extra and 3 or 0)))
		s.help:SetText(help); s.help:SetTextColor(Skins:Color("muted"))
		y = y + 6 + math.max(wrapText(s.help, rowW - 4 - extraW) + (extra and 3 or 0), extra and 22 or 0)
		s.help:Show()
	else
		s.help:SetText(""); s.help:Hide()
		if extra then y = y + 6 + 22 end
	end
	s:SetHeight(y + 10)
	self.y = self.y + s:GetHeight()
end

-- A folded card. Closed, it is one line: its name and, in the quiet color, what it holds right now. Clicked, it opens
-- to its settings, and stays as left until the interface is reloaded (nothing is saved). While searching the fold
-- does not count: its settings are found like any other card's, under its name. A link that opens Settings at its
-- name (Panel:Open) opens it.
-- (2.0.0-beta2, Shweep on beta1: "when you open something under the 'More areas' can it collapse anything you had
-- opened previously?") One open at a time on a page: opening one folds the other.
Panel.moreOpen = {}
Panel.MORE_H = 30
-- (2.5.0-beta14) B with a controller inside the open folded card (More or Fold): folds it, and the choice goes back to
-- its line. True when it did (false: the choice isn't inside one, and B does what it always did).
function Panel:FoldLine(key)
	for _, kind in ipairs({ "more", "fold" }) do
		for _, w in ipairs(self.pools and self.pools[kind] or {}) do
			if w.key == key and w:IsShown() then return w end
		end
	end
	return nil
end
-- dry: only whether B would fold (the strip's word), changing nothing
function Panel:FoldFromInside(dry)
	local span, f = self.openSpan, self.frame
	local C = ns.Controller
	if not (span and f and f:IsShown() and C and self.moreOpen[span.key]) then return false end
	local line = self:FoldLine(span.key)
	local SN = SmartNavigation
	local cur = SN and type(SN.GetCurrentButton) == "function" and SN:GetCurrentButton() or nil
	if not (line and cur and cur ~= line and cur.GetCenter and line.GetBottom) then return false end
	local _, y = cur:GetCenter()
	local bottom = line:GetBottom()
	if not (y and bottom and y < bottom and y > bottom - span.h) then return false end
	if dry then return true end
	self:OpenMore(span.key, false)
	self:Refresh()
	local back = self:FoldLine(span.key)
	if back and C.TargetIn then C:TargetIn(f, back) end
	return true
end
function Panel:OpenMore(key, on)
	local page = tostring(key):match("^(.-/)") or ""
	for k in pairs(self.moreOpen) do if k:sub(1, #page) == page then self.moreOpen[k] = nil end end
	if on then self.moreOpen[key] = true end
end
-- head (optional, 2.0.0-beta7): the heading's own extras where the card is a heading, in search results: { noIcon =
-- true, keywords = "..." }, as Panel:Head takes them (the card a More replaced may have been found by such words).
-- (2.0.0-beta31) icon: a picture before the card's name, in the accent (Auto Travel Mode's signpost); the name itself
-- stays plain, as search and the links that land on the card know it
function Panel:More(title, summary, fn, also, head, icon)
	if self.filter then
		self:Head(title, head)
		return fn()
	end
	self:CloseCard()
	local key = tostring(self.page) .. "/" .. title
	if sought(self, title, also) then self:OpenMore(key, true); self.seekY = self.y; self.moreSought = true end
	local open = self.moreOpen[key] and true or false
	local m = acquire(self, "more", function(p)
		local w = CreateFrame("Button", nil, p); w:SetSize(ROW_W, Panel.MORE_H)
		w.fill = w:CreateTexture(nil, "BACKGROUND"); w.fill:SetAllPoints(); w.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
		w.edge = {}
		for i = 1, 4 do w.edge[i] = w:CreateTexture(nil, "BORDER"); w.edge[i]:SetTexture("Interface\\Buttons\\WHITE8X8") end
		w.edge[1]:SetPoint("TOPLEFT"); w.edge[1]:SetPoint("TOPRIGHT"); w.edge[1]:SetHeight(1)
		w.edge[2]:SetPoint("BOTTOMLEFT"); w.edge[2]:SetPoint("BOTTOMRIGHT"); w.edge[2]:SetHeight(1)
		w.edge[3]:SetPoint("TOPLEFT"); w.edge[3]:SetPoint("BOTTOMLEFT"); w.edge[3]:SetWidth(1)
		w.edge[4]:SetPoint("TOPRIGHT"); w.edge[4]:SetPoint("BOTTOMRIGHT"); w.edge[4]:SetWidth(1)
		w.arrow = w:CreateTexture(nil, "ARTWORK"); w.arrow:SetSize(10, 10); w.arrow:SetPoint("LEFT", 10, 0)
		w.text = fs(w, "GameFontNormal"); w.text:SetPoint("LEFT", w.arrow, "RIGHT", 8, 0)
		w.sum = fs(w, nil, "RIGHT"); w.sum:SetPoint("RIGHT", -10, 0)
		ns.HoverWash(w, 0.04)
		w:SetScript("OnClick", function(btn) Panel:OpenMore(btn.key, not Panel.moreOpen[btn.key]); Panel:Refresh() end)
		return w
	end)
	m:SetWidth(ROW_W)
	m.key, m.title, m.summary, m.open = key, title, summary, open
	m.text:SetText(icon and (Panel.IconText(icon, 16) .. " " .. title) or title); m.text:SetTextColor(Skins:Color("heading"))
	-- (2.0.0-beta11) NEW after a folded card's name while it holds something new this release (Panel.NEW.heads names
	-- the card by its key): folded, its settings' own tags are out of sight
	newTag(m, self:IsNew("heads", key), m.text, (m.text:GetStringWidth() or 0) + 6)
	local tagW = (m.newTag and m.newTag:IsShown()) and (tagWidth(m.newTag) + 6) or 0
	m.sum:SetText(summary or ""); m.sum:SetTextColor(Skins:Color("muted"))
	m.sum:SetWidth(math.max(40, ROW_W - 10 - 10 - 8 - (m.text:GetStringWidth() or 0) - tagW - 24))
	m.arrow:SetTexture("Interface\\AddOns\\BagSmith\\Media\\" .. (open and "ui-chev-down.tga" or "ui-chev-right.tga"))
	m.arrow:SetVertexColor(Skins:Color("muted"))
	local classic = ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()
	if classic then m.fill:SetVertexColor(0, 0, 0, 0.18) else m.fill:SetVertexColor(1, 1, 1, 0.025) end
	local r, g, b = Skins:Color("line")
	for i = 1, 4 do m.edge[i]:SetVertexColor(r, g, b, 0.7) end
	self.y = self.y + Panel.MORE_H
	if open then
		-- its settings on a card that hangs from the line: the card's top edge is the line's bottom edge
		local y0 = self.y
		self.card = { top = self.y - 1, rows = 0 }
		inset(CARD_PAD, ROW_W - CARD_PAD * 2)
		self.y = self.y + 6
		fn()
		self:CloseCard()
		self.openSpan = { key = key, h = self.y - y0 }   -- (2.5.0-beta14) where its settings are (Panel:FoldFromInside)
	else
		self.y = self.y + 6
	end
end

-- (2.0.0-beta32, Shweep on beta31: "Tabs in settings is feeling overwhelming, tons of skeleton graphics and lots of
-- scrolling. I want these choices displayed like this but not to overwhelm"; of the ways put to him, "Option A") A
-- folded card inside a card: a row of the card, at the indent in force, drawn as a folded More card's line (its name,
-- and in the quiet color how its settings stand), its settings on a small box that hangs from it, still inside the
-- card; the card's rows go on under it. No hairline above or below it: its own edge sets it apart. It shares the More
-- cards' open state (Panel.moreOpen: one open at a time on a page, kept until a reload) and answers a link as they do,
-- to its name and to the names in also (the settings it holds). While searching the fold does not count: its settings
-- are found like the card's others, and its name finds all of them (the search's wrapper, below).
Panel.FOLD_H = 30
function Panel:Fold(title, summary, fn, also)
	local key = tostring(self.page) .. "/" .. title
	if sought(self, title, also) then self:OpenMore(key, true); self.seekY = self.y + 4; self.moreSought = true end
	local open = self.moreOpen[key] and true or false
	local outer = self.card
	if outer then outer.rows = 0 end   -- no hairline above it
	self.y = self.y + 4
	local m = acquire(self, "fold", function(p)
		local w = CreateFrame("Button", nil, p); w:SetSize(ROW_W, Panel.FOLD_H)
		w.fill = w:CreateTexture(nil, "BACKGROUND"); w.fill:SetAllPoints(); w.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
		w.edge = {}
		for i = 1, 4 do w.edge[i] = w:CreateTexture(nil, "BORDER"); w.edge[i]:SetTexture("Interface\\Buttons\\WHITE8X8") end
		w.edge[1]:SetPoint("TOPLEFT"); w.edge[1]:SetPoint("TOPRIGHT"); w.edge[1]:SetHeight(1)
		w.edge[2]:SetPoint("BOTTOMLEFT"); w.edge[2]:SetPoint("BOTTOMRIGHT"); w.edge[2]:SetHeight(1)
		w.edge[3]:SetPoint("TOPLEFT"); w.edge[3]:SetPoint("BOTTOMLEFT"); w.edge[3]:SetWidth(1)
		w.edge[4]:SetPoint("TOPRIGHT"); w.edge[4]:SetPoint("BOTTOMRIGHT"); w.edge[4]:SetWidth(1)
		w.arrow = w:CreateTexture(nil, "ARTWORK"); w.arrow:SetSize(10, 10); w.arrow:SetPoint("LEFT", 10, 0)
		w.text = fs(w, "GameFontNormal"); w.text:SetPoint("LEFT", w.arrow, "RIGHT", 8, 0)
		w.sum = fs(w, nil, "RIGHT"); w.sum:SetPoint("RIGHT", -10, 0)
		ns.HoverWash(w, 0.04)
		w:SetScript("OnClick", function(btn) Panel:OpenMore(btn.key, not Panel.moreOpen[btn.key]); Panel:Refresh() end)
		return w
	end)
	m:SetHeight(Panel.FOLD_H)
	m.key, m.title, m.summary, m.open = key, title, summary, open
	m.text:SetText(title); m.text:SetTextColor(Skins:Color("heading"))
	newTag(m, self:IsNew("heads", key), m.text, (m.text:GetStringWidth() or 0) + 6)
	local tagW = (m.newTag and m.newTag:IsShown()) and (tagWidth(m.newTag) + 6) or 0
	m.sum:SetText(summary or ""); m.sum:SetTextColor(Skins:Color("muted"))
	m.sum:SetWidth(math.max(40, rowW - 10 - 10 - 8 - (m.text:GetStringWidth() or 0) - tagW - 24))
	m.arrow:SetTexture("Interface\\AddOns\\BagSmith\\Media\\" .. (open and "ui-chev-down.tga" or "ui-chev-right.tga"))
	m.arrow:SetVertexColor(Skins:Color("muted"))
	local classic = ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()
	if classic then m.fill:SetVertexColor(0, 0, 0, 0.18) else m.fill:SetVertexColor(1, 1, 1, 0.025) end
	local r, g, b = Skins:Color("line")
	for i = 1, 4 do m.edge[i]:SetVertexColor(r, g, b, 0.7) end
	local x0, w0 = rowX, rowW
	self.y = self.y + Panel.FOLD_H
	if open then
		-- its settings on a box that hangs from the line (the box's top edge is the line's bottom edge), set in by a card's
		-- own padding; hairlines between them as on any card
		local top = self.y - 1
		self.card = { top = top, rows = 0, fold = true }
		rowX, rowW = x0 + CARD_PAD, w0 - CARD_PAD * 2
		self.y = self.y + 4
		local ok, err = pcall(fn)
		rowX, rowW = x0, w0
		self.card = nil   -- (the box is no row: no hairline for it)
		if not ok then self.card = outer; error(err, 0) end
		local bottom = self.y + 6
		self.openSpan = { key = key, h = bottom - top }   -- (2.5.0-beta14) where its settings are (Panel:FoldFromInside)
		local f = acquire(self, "foldbox", function(p)
			local box = CreateFrame("Frame", nil, p)
			box:SetFrameLevel(p:GetFrameLevel())   -- under the rows
			box.fill = box:CreateTexture(nil, "BACKGROUND"); box.fill:SetAllPoints(); box.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
			box.edge = {}
			for i = 1, 4 do box.edge[i] = box:CreateTexture(nil, "BORDER"); box.edge[i]:SetTexture("Interface\\Buttons\\WHITE8X8") end
			box.edge[1]:SetPoint("TOPLEFT"); box.edge[1]:SetPoint("TOPRIGHT"); box.edge[1]:SetHeight(1)
			box.edge[2]:SetPoint("BOTTOMLEFT"); box.edge[2]:SetPoint("BOTTOMRIGHT"); box.edge[2]:SetHeight(1)
			box.edge[3]:SetPoint("TOPLEFT"); box.edge[3]:SetPoint("BOTTOMLEFT"); box.edge[3]:SetWidth(1)
			box.edge[4]:SetPoint("TOPRIGHT"); box.edge[4]:SetPoint("BOTTOMRIGHT"); box.edge[4]:SetWidth(1)
			return box
		end)
		f:ClearAllPoints(); f:SetPoint("TOPLEFT", self.frame.child, "TOPLEFT", x0, -top)
		f:SetSize(w0, bottom - top)
		if classic then f.fill:SetVertexColor(0, 0, 0, 0.12) else f.fill:SetVertexColor(1, 1, 1, 0.02) end
		for i = 1, 4 do f.edge[i]:SetVertexColor(r, g, b, 0.7) end
		self.card = outer
		self.y = bottom
	end
	self.y = self.y + 8
	if outer then outer.rows = 0 end   -- and none under it
end
-- (2.0.0-beta32) Two rows side by side, each half the width (Collapsible Tabs and Hide Tabs in Travel Mode, two Off and
-- On choices): one hairline above the pair, none between them; the row under them starts under the taller. While
-- searching they are drawn one under the other.
Panel.BESIDE_GAP = 16
function Panel:Beside(a, b)
	if self.filter then a(); b(); return end
	local c = self.card
	if c and c.rows > 0 then hairline(self) end
	local x0, w0, y0 = rowX, rowW, self.y
	local half = math.floor((w0 - Panel.BESIDE_GAP) / 2)
	local rows = c and c.rows or 0
	local function one(fn, x)
		rowX, rowW, self.y = x, half, y0
		if c then c.rows = 0 end
		local ok, err = pcall(fn)
		rowX, rowW = x0, w0
		if not ok then error(err, 0) end
		return self.y
	end
	local ya = one(a, x0)
	local yb = one(b, x0 + half + Panel.BESIDE_GAP)
	if c then c.rows = rows + 2 end
	self.y = math.max(ya, yb)
	-- (2.0.0-beta33, Shweep: "can we also add a thin vertical rule between Collapsible Tabs and Hide Tabs in Travel Mode
	-- for settings") a thin rule down the middle of the gap between the two, in the hairlines' color, 6 in from the top
	-- and the foot of the taller
	local pool = self.pools.vrule
	self.counts.vrule = (self.counts.vrule or 0) + 1
	local t = pool[self.counts.vrule]
	if not t then t = self.frame.child:CreateTexture(nil, "BACKGROUND", nil, 2); t:SetTexture("Interface\\Buttons\\WHITE8X8"); pool[self.counts.vrule] = t end
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", self.frame.child, "TOPLEFT", x0 + half + math.floor(Panel.BESIDE_GAP / 2), -(y0 + 6))
	t:SetSize(1, math.max(1, self.y - y0 - 12))
	local r, g, b = Skins:Color("line")
	t:SetVertexColor(r, g, b, 0.45)
	t:Show()
end

-- Number rows: minus, a box you can type into, plus. Whole numbers only;
-- percentages are typed as whole percents (85 for 85%). Out-of-range
-- values snap to the nearest limit.
-- (1.9.0-beta14) a number row's value: a setting, or Global Inventory's window size (saved apart from profiles)
local GLOBAL_STEP = { __globalW = { "w", 440, 1400 }, __globalH = { "h", 300, 1200 } }
function Panel.StepValue(key)
	local g = GLOBAL_STEP[key]
	if g then
		local V = ns.View
		local G = ns.Inventory and ns.Inventory:Settings() or {}
		return G[g[1]] or (g[1] == "w" and (V and V.GLOBAL_W or 750) or (V and V.GLOBAL_H or 620))
	end
	if key == "iconsAcross" and ns.View and ns.View.IconsAcross then return ns.View.IconsAcross() end   -- (2.3.1) the number in use
	return ns.db[key]
end
local function stepShow(w)
	local v = Panel.StepValue(w.key) or 0
	w.value:SetText(tostring(w.percent and math.floor(v * 100 + 0.5) or math.floor(v + 0.5)))
end
local function stepCommit(box)
	local w = box:GetParent()
	local txt = box:GetText() or ""
	local n = txt:match("^%d+$") and tonumber(txt) or nil
	if n then ns:Set(w.key, w.percent and n / 100 or n) end
	stepShow(w)
	box:ClearFocus()
end
-- info (1.4.2): an optional { title, lines, keywords } for a small info icon beside the label, with its own tooltip
-- (the same icon BagSmith uses for its held-back explanations); its words are searchable too.
-- opts (1.9.0-beta14, optional): { disabled = true } greys the row out, its value shown but fixed (a sub-setting whose
-- switch is off).
function Panel:Step(key, label, step, fmt, help, info, opts)
	local s = acquire(self, "step", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, LINE)
		w.text = fs(w); w.help = fs(w)
		w.value = CreateFrame("EditBox", nil, w, "InputBoxTemplate")
		w.value:SetSize(48, 22); w.value:SetAutoFocus(false); w.value:SetMaxLetters(4)
		if w.value.SetNumeric then w.value:SetNumeric(true) end   -- digits only: no decimals, no minus sign
		w.value.bsNumeric = true   -- (2.5.0-beta10) the controller's number pad
		w.value:SetJustifyH("CENTER")
		w.value:SetScript("OnEnterPressed", stepCommit)
		w.value:SetScript("OnEscapePressed", function(box) stepShow(box:GetParent()); box:ClearFocus() end)
		w.value:SetScript("OnEditFocusLost", function(box) stepShow(box:GetParent()) end)
		-- A fixed "%" inside the box for percentages; part of the frame, not the text.
		w.unit = w.value:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		w.unit:SetPoint("RIGHT", w.value, "RIGHT", -6, 0)
		w.unit:SetText("%")
		w.minus = ns.IconButton(w, "Interface\\AddOns\\BagSmith\\Media\\ui-minus.tga", L["Decrease"], function(b) local pr = b:GetParent(); ns:Set(pr.key, Panel.StepValue(pr.key) - pr.step) end); w.minus:SetSize(22, 22)
		w.plus = ns.IconButton(w, "Interface\\AddOns\\BagSmith\\Media\\ui-plus.tga", L["Increase"], function(b) local pr = b:GetParent(); ns:Set(pr.key, Panel.StepValue(pr.key) + pr.step) end); w.plus:SetSize(22, 22)
		return w
	end)
	s.key, s.step = key, step
	s.value.bsStep = step   -- (2.5.0-beta10) the controller's shoulders step the number pad's number by the row's own step
	s.value.bsTitle = label   -- (2.5.0-beta12) the keyboard's title strip (Classic)
	s.percent = fmt:find("%%%%") ~= nil
	local cy = layoutRow(s, label, help, 24 + 56 + 24 + 12, 22)
	s.plus:ClearAllPoints(); s.plus:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, cy)
	s.value:SetSize(56, 22)
	s.value:ClearAllPoints(); s.value:SetPoint("RIGHT", s.plus, "LEFT", -6, 0)
	s.minus:ClearAllPoints(); s.minus:SetPoint("RIGHT", s.value, "LEFT", -6, 0)
	s.unit:SetShown(s.percent); s.unit:SetTextColor(Skins:Color("muted"))
	-- Every box reserves the same space on both sides, so numbers sit in the
	-- same spot whether or not the % is shown in the right-hand space.
	if s.value.SetTextInsets then s.value:SetTextInsets(12, 12, 0, 0) end
	stepShow(s)
	local off = opts and opts.disabled and true or false
	for _, b in ipairs({ s.minus, s.plus, s.value }) do
		if off then if b.Disable then b:Disable() end else if b.Enable then b:Enable() end end
		if b.EnableMouse then b:EnableMouse(not off) end
		b:SetAlpha(off and 0.5 or 1)
	end
	-- (2.3.1) opts.least: the fewest this row can be set to now (Icons Across, by Icon Size); there the minus greys out
	s.least = opts and opts.least or nil
	if not off and s.least and (Panel.StepValue(key) or 0) <= s.least then
		if s.minus.Disable then s.minus:Disable() end
		if s.minus.EnableMouse then s.minus:EnableMouse(false) end
		s.minus:SetAlpha(0.5)
	end
	if off then s.text:SetTextColor(Skins:Color("muted")) end
	-- (2.0.0-beta28) greyed, with a reason (opts.why): a cover over its minus, number and plus says it when pointed at
	local why = off and opts.why or nil
	if why and not s.offCover then
		local cv = CreateFrame("Frame", nil, s)
		cv:EnableMouse(true)
		cv:SetScript("OnEnter", function(f)
			if not (f.why and ns.TooltipsOK()) then return end
			GameTooltip:SetOwner(f, "ANCHOR_TOP")
			ns.TipText(GameTooltip, s.text:GetText() or "")
			ns.TipLine(GameTooltip, f.why, 1, 0.82, 0, true)
			GameTooltip:Show()
		end)
		cv:SetScript("OnLeave", function() GameTooltip:Hide() end)
		s.offCover = cv
	end
	if s.offCover then
		s.offCover.why = why
		if why then
			s.offCover:ClearAllPoints()
			s.offCover:SetPoint("TOPLEFT", s.minus, "TOPLEFT", 0, 0); s.offCover:SetPoint("BOTTOMRIGHT", s.plus, "BOTTOMRIGHT", 0, 0)
			if s.offCover.SetFrameLevel and s.GetFrameLevel then s.offCover:SetFrameLevel((s:GetFrameLevel() or 0) + 5) end
			s.offCover:Show()
		else s.offCover:Hide() end
	end
	if info then
		if not s.info then s.info = ns.Why.InfoButton(s) end
		s.info.title, s.info.lines = info.title, info.lines
		s.info:ClearAllPoints(); s.info:SetPoint("LEFT", s.text, "LEFT", (s.text:GetStringWidth() or 0) + 6, 0)
		s.info:Show()
		if s.newTag and s.newTag:IsShown() then newTag(s, true, s.info, 20) end   -- (beta18) the tag after the (i)
	elseif s.info then
		s.info:Hide()
	end
	Panel.RowView(s, opts and opts.view)   -- (2.0.0-beta8) opts.view: a view's tag after the name
	self.y = self.y + s:GetHeight()
end

-- (1.8.0-beta2, Shweep: "Font selection needs to be a dropdown") A choice from a list too long for segments: a button
-- showing the current choice with a down chevron; it opens BagSmith's menu (ns.ShowMenu) under it, the current choice
-- ticked; a pick applies at once. choices: { { key = , label = , path = } }; a path shows that name in its own face.
function Panel:Dropdown(key, label, choices, help, binding)
	local DROP_W = 180
	local s = acquire(self, "dropdown", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, LINE)
		w.text = fs(w); w.help = fs(w)
		w.btn = ns.TextButton(w, "", DROP_W, function(btn)
			local pr = btn:GetParent()
			local items = {}
			-- A search refresh can reuse this row while its menu is still open.
			local settingKey, binding = pr.key, pr.binding
			local value = binding and binding.get() or ns.db[settingKey]
			-- (1.8.0-beta2, Shweep) a group: a long list scrolls inside the menu, the current one in view
			for _, c in ipairs(pr.choices or {}) do
				-- (1.10.0-beta9) c.disabled: listed, but it can't be picked (a price addon you don't have)
				items[#items + 1] = { text = c.label, checked = c.key == value, font = c.path, group = true, radio = true, disabled = c.disabled or nil, onClick = function() if binding then binding.set(c.key) else ns:Set(settingKey, c.key) end end }
			end
			items.listRows = 20   -- (1.8.0-beta22, after FlareUI) twenty at a time before it scrolls
			ns.ShowMenu(items, btn)
		end)
		w.btn:SetHeight(22)
		w.btn.label:ClearAllPoints(); w.btn.label:SetPoint("LEFT", 8, 0); w.btn.label:SetPoint("RIGHT", -24, 0)
		w.btn.label:SetJustifyH("LEFT"); w.btn.label:SetWordWrap(false)
		-- (1.8.0-beta2, Shweep: "like our alt selector") the character picker's look: Modern, the chevron as the picker
		-- has it; Classic, the game's dropdown art behind it (Classic.DropdownArt) instead of a red button
		w.btn.chev = w.btn:CreateTexture(nil, "OVERLAY")
		w.btn.chev:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-chev-down.tga")
		w.btn.chev:SetSize(11, 11); w.btn.chev:SetPoint("RIGHT", -6, 0); w.btn.chev:SetVertexColor(0.62, 0.6, 0.55)
		local baseActive = w.btn.SetActive
		function w.btn:SetActive(on)
			if self.ddOn then
				self.active = on
				self:SetBackdropColor(0, 0, 0, 0); self:SetBackdropBorderColor(0, 0, 0, 0)
				self.label:SetTextColor(1, 1, 1)
				return
			end
			baseActive(self, on)
		end
		function w.btn:SetClassic(on)
			-- (a red button made before this took over: put away, the label back on the button)
			if self.classic then self.classic:Hide(); self.classicOn = false; self.label:SetParent(self) end
			if on and self.ddArt == nil then self.ddArt = ns.Classic and ns.Classic.DropdownArt and ns.Classic.DropdownArt(self) or false end
			self.ddOn = (on and self.ddArt) and true or false
			if self.ddArt then self.ddArt:SetShown(self.ddOn) end
			self.chev:SetShown(not self.ddOn)
			self:SetActive(self.active)
		end
		w.btn:SetClassic(ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn() or false)
		return w
	end)
	s.key, s.choices, s.binding = key, choices, binding
	local cur
	local value = binding and binding.get() or ns.db[key]
	for _, c in ipairs(choices) do if c.key == value then cur = c end end
	cur = cur or choices[1]
	local cy = layoutRow(s, label, help, DROP_W, 22)
	s.btn:ClearAllPoints(); s.btn:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, cy)
	s.btn:SetActive(false)
	s.btn.label:SetText(cur and cur.label or "")
	s.btn.chev:SetVertexColor(Skins:Color("text"))
	ns.MenuFace(s.btn.label, cur and cur.path, "GameFontHighlightSmall")   -- (Default Font: the button's own face again)
	self.y = self.y + s:GetHeight()
end

-- (1.11.0-beta3) The kind of special bag Settings > Item Icons is showing: the one picked from its list; before any
-- pick, the first kind whose indicator is on, else a kind this character has in a bag slot, else the first in the
-- list. Remembered while the game runs (not saved), so turning a kind's indicator off doesn't move the page to another.
function Panel:PickedBagKind(kinds, db)
	for _, k in ipairs(kinds) do if k.key == self.bagKind then return k.key end end
	local pick
	for _, k in ipairs(kinds) do if not pick and db["glow_" .. k.key] then pick = k.key end end
	if not pick then
		local worn = {}
		-- (a slot with a bag in it: the reagent slot is always a reagent bag's, filled or not)
		for _, bag in ipairs(ns.BAGS or {}) do
			local kind = ns:BagKind(bag)
			local ok, size = pcall(C_Container.GetContainerNumSlots, bag)
			if kind and ok and (tonumber(size) or 0) > 0 then worn[kind] = true end
		end
		for _, k in ipairs(kinds) do if not pick and worn[k.key] then pick = k.key end end
	end
	pick = pick or (kinds[1] and kinds[1].key)
	self.bagKind = pick
	return pick
end

-- (1.7.3-beta6) Shows a number in a shown stepper's box without saving it (the bags window's size while its outline is
-- dragged). A box being typed in is left alone.
function Panel:ShowStepValue(key, value)
	for _, w in ipairs(self.pools and self.pools.step or {}) do
		if w:IsShown() and w.key == key and not (w.value.HasFocus and w.value:HasFocus()) then
			w.value:SetText(tostring(value))
		end
	end
end

-- A color setting: swatch opens the game's color picker; hex box for exact values. Any six-hex-digit
-- setting (the accent, the item-level color) uses the same row.
local function applyColor(key, hex)
	if ns:Set(key, hex) then return true end
	ns:Print(L["Enter a color as six hex digits, for example fac775."])
	return false
end
local function applyAccent(hex) return applyColor("accent", hex) end
local function openPicker(key, current)
	if not ColorPickerFrame then return end
	local r, g, b = Skins.hexToRGB(current)
	-- The picker stays open on its own; it only changes the profile it was
	-- opened for (a profile switch in the meantime makes it do nothing).
	local owner = ns.db
	local function commit()
		if ns.db ~= owner then return end
		local nr, ng, nb
		if ColorPickerFrame.GetColorRGB then nr, ng, nb = ColorPickerFrame:GetColorRGB() else nr, ng, nb = r, g, b end
		applyColor(key, ("%02x%02x%02x"):format(math.floor(nr * 255 + 0.5), math.floor(ng * 255 + 0.5), math.floor(nb * 255 + 0.5)))
	end
	local function cancel() if ns.db == owner then applyColor(key, current) end end
	if ColorPickerFrame.SetupColorPickerAndShow then
		ColorPickerFrame:SetupColorPickerAndShow({ r = r, g = g, b = b, hasOpacity = false, swatchFunc = commit, cancelFunc = cancel })
	else
		ColorPickerFrame.hasOpacity = false
		ColorPickerFrame.func, ColorPickerFrame.cancelFunc = commit, cancel
		ColorPickerFrame:SetColorRGB(r, g, b)
		ColorPickerFrame:Show()
	end
end
function Panel:Color(key, label, help, opts)
	local c = acquire(self, "color", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, LINE)
		w.text = fs(w); w.help = fs(w)
		w.swatch = CreateFrame("Button", nil, w, "BackdropTemplate"); w.swatch:SetSize(26, 22)
		w.swatch:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
		w.swatch:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
		w.swatch:SetScript("OnClick", function(b) local row = b:GetParent(); openPicker(row.key, ns.db[row.key]) end)
		w.swatch:SetScript("OnEnter", function(b) GameTooltip:SetOwner(b, "ANCHOR_TOP"); ns.TipText(GameTooltip, L["Pick a color"]); GameTooltip:Show() end)
		w.swatch:SetScript("OnLeave", function() GameTooltip:Hide() end)
		ns.HoverWash(w.swatch, 0)
		w.box = CreateFrame("EditBox", nil, w, "InputBoxTemplate"); w.box:SetSize(72, 22); w.box:SetAutoFocus(false); w.box:SetMaxLetters(7)
		w.box:SetScript("OnEnterPressed", function(box) if applyColor(box:GetParent().key, box:GetText()) then box:ClearFocus() end end)
		w.box:SetScript("OnEscapePressed", function(box) box:SetText(ns.db[box:GetParent().key]); box:ClearFocus() end)
		w.reset = ns.TextButton(w, L["Reset"], 52, function(b) local row = b:GetParent(); applyColor(row.key, ns.DEFAULTS and ns.DEFAULTS[row.key] or Skins.DEFAULT_ACCENT) end); w.reset:SetHeight(22)
		return w
	end)
	c.key = key
	local cy = layoutRow(c, label, not (opts and opts.info) and help or nil, 26 + 4 + 72 + 4 + 52 + 8, 22)
	Panel.RowInfo(c, label, opts and opts.info and help or nil)   -- (2.0.0-beta1)
	c.reset:ClearAllPoints(); c.reset:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, cy)
	c.box:ClearAllPoints(); c.box:SetPoint("RIGHT", c.reset, "LEFT", -6, 0)
	c.swatch:ClearAllPoints(); c.swatch:SetPoint("RIGHT", c.box, "LEFT", -8, 0)
	c.swatch:SetBackdropColor(Skins.hexToRGB(ns.db[key]))
	c.box:SetText(ns.db[key])
	self.y = self.y + c:GetHeight()
end

-- Profile rows: name, Use, Copy into current, Delete (Default cannot be deleted).
function Panel:Profiles()
	local names = ns.Profiles:List()
	local l = acquire(self, "profiles", function(p) local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, 1); w.rows = {}; return w end)
	l:SetWidth(rowW)
	for i, name in ipairs(names) do
		local r = l.rows[i]
		if not r or not r.isProfile then
			r = CreateFrame("Frame", nil, l); r:SetSize(rowW, 30); r.isProfile = true
			r.text = fs(r); r.text:SetPoint("LEFT", 4, 0); r.text:SetPoint("RIGHT", -190, 0); r.text:SetWordWrap(false)
			r.use = ns.TextButton(r, L["Assign"], 60, function(b) local row = b:GetParent(); local ok, err = ns.Profiles:Use(row.name); if not ok then ns:Print(err) end end)
			r.use:SetHeight(22); r.use:SetPoint("RIGHT", -110, 0)
			r.use.tip = L["Assign this profile to this character"]
			r.copy = ns.TextButton(r, L["Copy"], 52, function(b) local row = b:GetParent(); local ok, err = ns.Profiles:CopyFrom(row.name); ns:Print(ok and L["Copied %s into %s."]:format(row.name, ns.profileName) or err) end)
			r.copy:SetHeight(22); r.copy:SetPoint("RIGHT", -54, 0)
			r.copy.tip = L["Copy this profile's settings into the profile you are using"]
			r.del = ns.IconButton(r, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Delete this profile"], function(b)
				-- The name is captured now: the row can be reused before Yes is clicked.
				local target = b:GetParent().name
				ns.Confirm(b, L["Delete the profile \"%s\"?\nCharacters using it go back to Default."]:format(target), function()
					local ok, err = ns.Profiles:Delete(target)
					if not ok then ns:Print(err) end
				end)
			end)
			r.del:SetSize(22, 22); r.del:SetPoint("RIGHT", -20, 0)
			l.rows[i] = r
		end
		r.name = name
		local active = name == ns.profileName
		r.text:SetText(active and L["%s  (this character)"]:format(name) or name); r.text:SetTextColor(Skins:Color(active and "heading" or "text"))
		r.use:SetActive(active); r.use:SetShown(not active)
		r.copy:SetShown(not active)
		r.del:SetShown(name ~= "Default")
		r:ClearAllPoints(); r:SetPoint("TOPLEFT", l, "TOPLEFT", 0, -(i - 1) * 30); r:SetWidth(rowW); r:Show()
	end
	for j = #names + 1, #l.rows do l.rows[j]:Hide() end
	l:SetHeight(math.max(1, #names * 30))
	self.y = self.y + #names * 30 + 10
end

-- Ordered list with optional checkbox per row and up/down arrows.
-- items: { { id=, label=, checked=bool|nil } }; onCheck(id, on); onMove(id, delta)
-- cols (1.7.0-beta4, Shweep: one table instead of three lists): optional checkbox columns on every row, left of the
-- arrows: { key, tip, get = function(id) -> true/false, or nil for no box on that row, set = function(id, on),
-- keywords (searched) }. Panel:ListHeader(cols) puts their headings over them.
-- (2.0.0-beta3) an item can also carry a small picture, shown before its label (a tab's icon on the Sheets pages):
-- icon (the game's file number or a path), onIcon(id) for a click on it, iconTip for what pointing at it says. A list
-- whose items carry none is drawn exactly as before.
local LIST_COL_W = 52
local LIST_ICON, LIST_ICON_GAP = 18, 6
Panel.LIST_ICON = LIST_ICON
local function listIcon(row)
	local b = CreateFrame("Button", nil, row); b:SetSize(LIST_ICON, LIST_ICON)
	b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetAllPoints()
	b.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)   -- (the game's icons carry their own thin border, as on the tabs)
	b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")   -- (it lights up under the pointer: it can be clicked)
	b:SetScript("OnClick", function(btn) local r = btn:GetParent(); if r.onIcon then r.onIcon(r.id) end end)
	b:SetScript("OnEnter", function(btn)
		btn:GetParent().hover:Show()   -- (the icon counts as its row, like the tick and the arrows)
		if btn.tip and ns.TooltipsOK() then GameTooltip:SetOwner(btn, "ANCHOR_RIGHT"); ns.TipText(GameTooltip, btn.tip, 1, 1, 1, 1, true); GameTooltip:Show() end
	end)
	b:SetScript("OnLeave", function(btn) local r = btn:GetParent(); r.hover:SetShown(r:IsMouseOver() and true or false); GameTooltip:Hide() end)
	return b
end
function Panel:List(items, onCheck, onMove, cols)
	local l = acquire(self, "list", function(p) local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, 1); w.rows = {}; return w end)
	l:SetWidth(rowW)
	local ncols = cols and #cols or 0
	-- (2.0.0-beta3) the icons stand in one column: clear of the ticks when any row of the list has one
	local iconX = 4
	for _, it in ipairs(items) do if it.checked ~= nil then iconX = 24 end end
	for i, it in ipairs(items) do
		local r = l.rows[i]
		if not r then
			r = CreateFrame("Frame", nil, l); r:SetSize(rowW, 26)
			r.box = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate"); r.box:SetSize(20, 20); r.box:SetPoint("LEFT", 0, 0)
			r.text = fs(r); r.text:SetPoint("LEFT", 24, 0); r.text:SetPoint("RIGHT", -54, 0); r.text:SetWordWrap(false)
			r.up = ns.IconButton(r, "Interface\\AddOns\\BagSmith\\Media\\ui-chev-up.tga", L["Move Up"], function(b) local row = b:GetParent(); row.onMove(row.id, -1) end); r.up:SetSize(22, 22); r.up:SetPoint("RIGHT", -24, 0)
			r.down = ns.IconButton(r, "Interface\\AddOns\\BagSmith\\Media\\ui-chev-down.tga", L["Move Down"], function(b) local row = b:GetParent(); row.onMove(row.id, 1) end); r.down:SetSize(22, 22); r.down:SetPoint("RIGHT", 0, 0)
			r.box:SetScript("OnClick", function(b) local row = b:GetParent(); row.onCheck(row.id, b:GetChecked() and true or false) end)
			-- A row can explain itself (for example why it can't be ticked).
			local function tipOn(f)
				local row = f.tipRow or f
				if row.tip and ns.TooltipsOK() then GameTooltip:SetOwner(f, "ANCHOR_RIGHT"); ns.TipText(GameTooltip, row.tip, 1, 1, 1, 1, true); GameTooltip:Show() end
			end
			r.box.tipRow = r
			r.box:SetScript("OnEnter", tipOn); r.box:SetScript("OnLeave", function() GameTooltip:Hide() end)
			r:SetScript("OnEnter", tipOn); r:SetScript("OnLeave", function() GameTooltip:Hide() end)
			-- Zebra stripes, and a highlight on the row under the pointer (its
			-- checkbox, label and arrows count as the row), so each row's
			-- arrows clearly belong to it.
			r.stripe = r:CreateTexture(nil, "BACKGROUND")
			r.stripe:SetAllPoints(); r.stripe:SetColorTexture(1, 1, 1, LIST_STRIPE)
			r.hover = r:CreateTexture(nil, "BACKGROUND", nil, 1)
			r.hover:SetAllPoints(); r.hover:SetColorTexture(1, 1, 1, LIST_HOVER); r.hover:Hide()
			local function sync(part) local row = part.rowOf or part; row.hover:SetShown(row:IsMouseOver() and true or false) end
			r:EnableMouse(true)
			r:HookScript("OnEnter", sync); r:HookScript("OnLeave", sync)
			for _, part in ipairs({ r.box, r.up, r.down }) do
				part.rowOf = r
				part:HookScript("OnEnter", sync); part:HookScript("OnLeave", sync)
			end
			r:HookScript("OnHide", function(row) row.hover:Hide() end)
			l.rows[i] = r
		end
		r.id, r.onCheck, r.onMove = it.id, onCheck, onMove
		r.tip = it.tip
		-- (1.7.0-beta4) the checkbox columns, made on first use, kept by key
		r.cols = r.cols or {}
		for key, b in pairs(r.cols) do b:Hide(); b.active = nil end
		for ci, col in ipairs(cols or {}) do
			local b = r.cols[col.key]
			if not b then
				b = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate"); b:SetSize(22, 22)
				b:SetScript("OnClick", function(btn) if btn.col and btn.col.set then btn.col.set(btn:GetParent().id, btn:GetChecked() and true or false) end end)
				b:SetScript("OnEnter", function(btn)
					btn:GetParent().hover:Show()
					if btn.col and btn.col.tip and ns.TooltipsOK() then GameTooltip:SetOwner(btn, "ANCHOR_RIGHT"); ns.TipText(GameTooltip, btn.col.tip, 1, 1, 1, 1, true); GameTooltip:Show() end
				end)
				b:SetScript("OnLeave", function(btn) local row = btn:GetParent(); row.hover:SetShown(row:IsMouseOver() and true or false); GameTooltip:Hide() end)
				r.cols[col.key] = b
			end
			b.col = col
			local v = col.get and col.get(it.id)
			b:ClearAllPoints(); b:SetPoint("CENTER", r, "RIGHT", -54 - (ncols - ci) * LIST_COL_W - LIST_COL_W / 2, 0)
			b:SetShown(v ~= nil); b.active = v ~= nil or nil   -- (a row with nothing to set here shows no box)
			if v ~= nil then b:SetChecked(v and true or false) end
		end
		r.stripe:SetShown(i % 2 == 0)   -- the first row of every list is plain
		r.text:SetText(it.label); r.text:SetTextColor(Skins:Color((it.disabled or it.dim) and "muted" or "text"))
		r.box:SetShown(it.checked ~= nil)
		r.box:SetChecked(it.checked and true or false)
		-- Greyed out: shown, can't be ticked.
		if it.disabled then r.box:Disable(); r.box:SetAlpha(0.5) else r.box:Enable(); r.box:SetAlpha(1) end
		local textX = it.checked ~= nil and 24 or 4
		-- (2.0.0-beta3) its icon, when it has one; a row used again for an item without one puts its icon away
		if it.icon then
			local b = r.iconBtn
			if not b then b = listIcon(r); r.iconBtn = b end
			b.icon, b.tip, r.onIcon = it.icon, it.iconTip, it.onIcon
			b.tex:SetTexture(it.icon)
			b:EnableMouse(it.onIcon ~= nil or it.iconTip ~= nil)
			b:ClearAllPoints(); b:SetPoint("LEFT", iconX, 0)
			b:Show()
			textX = iconX + LIST_ICON + LIST_ICON_GAP
		elseif r.iconBtn then
			r.iconBtn:Hide()
			r.iconBtn.icon, r.iconBtn.tip, r.onIcon = nil, nil, nil
		end
		r.text:ClearAllPoints(); r.text:SetPoint("LEFT", textX, 0); r.text:SetPoint("RIGHT", -54 - ncols * LIST_COL_W, 0)
		r.up:SetShown(i > 1 and not it.noUp); r.down:SetShown(i < #items and not it.noDown)   -- (1.6.0-beta6) a row can keep its place
		r:ClearAllPoints(); r:SetPoint("TOPLEFT", l, "TOPLEFT", 0, -(i - 1) * 26); r:SetWidth(rowW); r:Show()
	end
	for j = #items + 1, #l.rows do l.rows[j]:Hide() end
	l:SetHeight(math.max(1, #items * 26))
	self.y = self.y + #items * 26 + 10
end

-- (1.7.0-beta4) The headings over a list's checkbox columns, each centered over its column.
function Panel:ListHeader(cols)
	local w = acquire(self, "listhead", function(p) local w = CreateFrame("Frame", nil, p); w:SetHeight(18); w.labels = {}; return w end)
	local ncols = #cols
	for _, t in pairs(w.labels) do t:Hide() end
	for ci, col in ipairs(cols) do
		local t = w.labels[ci]
		if not t then t = fs(w); t:SetJustifyH("CENTER"); w.labels[ci] = t end
		t:SetText(col.head); t:SetTextColor(Skins:Color("muted"))
		t:ClearAllPoints(); t:SetPoint("CENTER", w, "RIGHT", -54 - (ncols - ci) * LIST_COL_W - LIST_COL_W / 2, 0)
		t:Show()
	end
	self.y = self.y + 20
end

-- Icon Corners (1.5.0-beta10): dropdowns. At the top, two small previews side by side (your real icon at your Icon
-- Size, and a List view row's icon, each magnified as a whole so text marks keep their proportions). Below, a group
-- per corner: a dropdown for the mark that shows, then optional "then" backups (+ adds one, x removes it) for items
-- the first doesn't apply to. A mark used in another corner is listed "(in Top Right)" and moves here when chosen;
-- None empties a corner. The stack count is locked first in its corner. Marks in no corner are listed as not shown,
-- other addons' new ones flagged. (Beta2 to beta9 tried cards, lists and a drag-and-drop editor.)
local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local SAMPLE_PX, ROW_SAMPLE_SCALE, PREVIEW_H = 56, 1.25, 84
local GROUP_HEAD, DROP_H, DROP_GAP, GROUP_GAP, THEN_W = 18, 24, 4, 5, 34
local function makeDrop(parent)
	local d = CreateFrame("Button", nil, parent, "BackdropTemplate")
	d:SetHeight(DROP_H)
	if d.SetBackdrop then d:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 }) end
	d.label = fs(d); d.label:SetPoint("LEFT", d, "LEFT", 8, 0); d.label:SetPoint("RIGHT", d, "RIGHT", -22, 0)
	if d.label.SetJustifyH then d.label:SetJustifyH("LEFT") end
	if d.label.SetWordWrap then d.label:SetWordWrap(false) end
	d.chev = d:CreateTexture(nil, "ARTWORK"); d.chev:SetSize(10, 10); d.chev:SetPoint("RIGHT", d, "RIGHT", -8, 0); d.chev:SetTexture(MEDIA .. "ui-chev-down.tga")
	d:RegisterForClicks("LeftButtonUp")
	d:SetScript("OnClick", function(self) if self.onPick then self.onPick(self) end end)
	d:SetScript("OnEnter", function(self)
		if self.tip and ns.TooltipsOK() then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); ns.TipText(GameTooltip, self.full or "", 1, 1, 1); ns.TipLine(GameTooltip, self.tip, nil, nil, nil, true); GameTooltip:Show() end
	end)
	d:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return d
end
local function styleDrop(d, locked)
	if not d.SetBackdropColor then return end
	local r, g, bb = Skins:Color("text"); d:SetBackdropColor(r, g, bb, locked and 0.03 or 0.07)
	local lr, lg, lb = Skins:Color("line"); d:SetBackdropBorderColor(lr, lg, lb, 1)
end
local function makeGroupRow(group)
	local r = CreateFrame("Frame", nil, group); r:SetHeight(DROP_H)
	r.thenLabel = fs(r); r.thenLabel:SetPoint("RIGHT", r, "LEFT", THEN_W - 6, 0); r.thenLabel:SetText(L["then"])
	r.drop = makeDrop(r)
	r.remove = ns.IconButton(r, MEDIA .. "ui-close.tga", L["Remove This Backup"], function(b) local row = b:GetParent(); if row.onRemove then row.onRemove() end end); r.remove:SetSize(16, 16)
	r.add = ns.IconButton(r, MEDIA .. "ui-plus.tga", L["Add a Backup"], function(b) local row = b:GetParent(); if row.onAdd then row.onAdd(b) end end); r.add:SetSize(16, 16)
	r.lock = r:CreateTexture(nil, "ARTWORK"); r.lock:SetSize(12, 12); r.lock:SetTexture(MEDIA .. "ui-lock.tga")
	r.add:SetPoint("RIGHT", r, "RIGHT", -4, 0)
	r.remove:SetPoint("RIGHT", r, "RIGHT", -26, 0)
	r.lock:SetPoint("CENTER", r.remove, "CENTER", 0, 0)
	r.drop:SetPoint("LEFT", r, "LEFT", THEN_W, 0); r.drop:SetPoint("RIGHT", r, "RIGHT", -48, 0)
	return r
end
function Panel:CornerCards()
	local C = ns.Corners
	local w = acquire(self, "cornerCards", function(p)
		local f = CreateFrame("Frame", nil, p); f:SetSize(ROW_W, 10)
		f.preview = ns.Buttons:GetCached(f, 1)
		f.previewList = ns.Buttons:GetCached(f, 2)
		for _, b in ipairs({ f.preview, f.previewList }) do
			b.bsPreview, b.bsDisplayOnly = true, true
			if b.EnableMouse then b:EnableMouse(false) end
		end
		f.iconsLabel = fs(f); f.iconsLabel:SetText(L["Icons view"])
		f.listLabel = fs(f); f.listLabel:SetText(L["List view"])
		f.listQty = fs(f); if f.listQty.SetJustifyH then f.listQty:SetJustifyH("RIGHT") end
		f.listName = fs(f); f.listName:SetText(L["Sample"])
		-- a corner of the sample lights up while its group is hovered
		f.hi = {}
		for _, corner in ipairs({ "top_left", "top_right", "bottom_left", "bottom_right" }) do
			local h = CreateFrame("Frame", nil, f.preview, "BackdropTemplate")
			if h.SetBackdrop then h:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 }) end
			h:Hide(); f.hi[corner] = h
		end
		f.groups = {}
		for _, corner in ipairs({ "top_left", "top_right", "bottom_left", "bottom_right" }) do
			local g = CreateFrame("Frame", nil, f, "BackdropTemplate"); g.corner = corner
			if g.SetBackdrop then g:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 }) end
			g.glyph = CreateFrame("Frame", nil, g, "BackdropTemplate"); g.glyph:SetSize(9, 9); g.glyph:SetPoint("TOPLEFT", g, "TOPLEFT", 8, -5)
			if g.glyph.SetBackdrop then g.glyph:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 }) end
			g.dot = g.glyph:CreateTexture(nil, "ARTWORK"); g.dot:SetSize(3, 3)
			g.dot:SetPoint(corner:upper():gsub("_", ""), g.glyph, corner:upper():gsub("_", ""), corner:find("left") and 1 or -1, corner:find("top") and -1 or 1)
			g.title = fs(g); g.title:SetPoint("LEFT", g.glyph, "RIGHT", 6, 0)
			g.rows = {}
			g:EnableMouse(true)
			g:SetScript("OnEnter", function(self) f.hi[self.corner]:Show() end)
			g:SetScript("OnLeave", function(self) if not self:IsMouseOver() then f.hi[self.corner]:Hide() end end)
			f.groups[corner] = g
		end
		f.unused = fs(f); if f.unused.SetJustifyH then f.unused:SetJustifyH("LEFT") end
		return f
	end)
	Panel.cornerEditor = w
	w:SetWidth(rowW)
	local refresh = function() Panel:Refresh() end

	-- the previews: real size, magnified
	local half = math.floor(rowW / 2)
	local cell = math.max(16, ns.db.iconSize or 37)
	local scale = SAMPLE_PX / cell
	local b = w.preview
	ns.Buttons:SetMode(b, "cell"); b:ClearAllPoints(); b:SetSize(cell, cell)
	if b.SetScale then b:SetScale(scale) end
	b:SetPoint("TOP", w, "TOPLEFT", (half / 2) / scale, -2 / scale)   -- (a scaled frame's offsets are in its own units)
	ns.Buttons:Fill(b, C.SAMPLE); C:DrawPreview(b, "cell", cell - 4); b:Show()
	for corner, h in pairs(w.hi) do
		h:ClearAllPoints(); h:SetSize(math.floor(cell * 0.45 + 0.5), math.floor(cell * 0.45 + 0.5))
		h:SetPoint(corner:upper():gsub("_", ""), b, corner:upper():gsub("_", ""), 0, 0)
		if h.SetBackdropBorderColor then local r, g, bb = Skins:Color("accent"); h:SetBackdropBorderColor(r, g, bb, 1) end
	end
	w.iconsLabel:ClearAllPoints(); w.iconsLabel:SetPoint("TOP", w, "TOPLEFT", half / 2, -(2 + SAMPLE_PX + 4)); w.iconsLabel:SetTextColor(Skins:Color("muted"))
	local lb = w.previewList
	ns.Buttons:SetMode(lb, "cell"); lb:ClearAllPoints(); lb:SetSize(24, 24)
	if lb.SetScale then lb:SetScale(ROW_SAMPLE_SCALE) end
	lb:SetPoint("CENTER", w, "TOPLEFT", (half + half / 2) / ROW_SAMPLE_SCALE, -(2 + SAMPLE_PX / 2) / ROW_SAMPLE_SCALE)
	ns.Buttons:Fill(lb, C.SAMPLE); C:DrawPreview(lb, "row", 20); lb:Show()
	w.listQty:ClearAllPoints(); w.listQty:SetPoint("RIGHT", w, "TOPLEFT", half + half / 2 - 24 * ROW_SAMPLE_SCALE / 2 - 6, -(2 + SAMPLE_PX / 2))
	w.listQty:SetText(C:RowCountOnIcon() and "" or tostring(C.SAMPLE.count)); w.listQty:SetTextColor(Skins:Color("text"))
	w.listName:ClearAllPoints(); w.listName:SetPoint("LEFT", w, "TOPLEFT", half + half / 2 + 24 * ROW_SAMPLE_SCALE / 2 + 6, -(2 + SAMPLE_PX / 2)); w.listName:SetTextColor(Skins:Color("text"))
	w.listLabel:ClearAllPoints(); w.listLabel:SetPoint("TOP", w, "TOPLEFT", half + half / 2, -(2 + SAMPLE_PX + 4)); w.listLabel:SetTextColor(Skins:Color("muted"))

	-- what a dropdown lists
	local function label(id) local wd = C.widgets[id]; return wd and wd.label or L["%s (not loaded)"]:format(id) end
	local function noteFor(id)
		local wd = C.widgets[id]
		if not wd then return L["This mark's addon isn't loaded. Its place is kept for when it is."] end
		if id == "quest_start" then return L["The quest mark always shows on an item that begins a quest you haven't accepted, first in its corner. You can move it to another corner, but not hide it."] end
		if id == C.PROTECTED then return L["The stack count always shows when an item has a stack, first in its corner. Choose it in another corner's first dropdown to move it there."] end
		local t = (wd.builtin and C:BuiltinNote(id)) or L["The first mark in a corner that applies to an item is the one shown."]
		if C.COLUMN_NOTE[id] then t = t .. " " .. C.COLUMN_NOTE[id] end
		if not wd.builtin and not wd.rows then t = t .. " " .. L["Icons view only: its addon hasn't added List view support."] end
		return t
	end
	local function choices(corner, index, cur, forAdd)
		local items, here = {}, ns.db.iconCorners[corner] or {}
		if not forAdd and index == 1 and not C:IsLocked(cur) then
			-- (1.5.0-beta11, audit F2) None empties the whole corner, backups included
			items[#items + 1] = { text = L["None"], onClick = function() C:ClearCorner(corner); refresh() end }
		end
		for _, id in ipairs(C.order) do
			local inHere = ns.IndexOf(here, id) ~= nil
			local ok = not inHere and not (C:IsLocked(id) and (forAdd or index > 1))
			if ok then
				local from = C:CornerOf(id)
				local text = label(id)
				if from then text = L["%s (in %s)"]:format(text, C.LABEL[from]) elseif C:IsNew(id) then text = L["%s (new)"]:format(text) end
				items[#items + 1] = { text = text, onClick = function()
					if forAdd then C:PlaceAt(id, corner) else C:SetSlot(corner, index, id) end
					refresh()
				end }
			end
		end
		if #items == 0 then items[1] = { text = L["No other marks"], color = { Skins:Color("muted") }, onClick = function() end } end
		items[#items].gap = true
		items[#items + 1] = { text = L["Cancel"], color = { Skins:Color("muted") }, onClick = function() end }
		return items
	end
	Panel.CornerChoices = choices

	-- the groups
	local y = PREVIEW_H
	for _, corner in ipairs(C.CORNERS) do
		local g = w.groups[corner]
		g.title:SetText(C.LABEL[corner]); g.title:SetTextColor(Skins:Color("muted"))
		if g.glyph.SetBackdropBorderColor then local r, gg, bb = Skins:Color("text"); g.glyph:SetBackdropBorderColor(r, gg, bb, 0.6) end
		g.dot:SetColorTexture(Skins:Color("accent"))
		local ids = ns.db.iconCorners[corner] or {}
		local n = math.max(1, #ids)
		for i = 1, n do
			local r = g.rows[i]
			if not r then r = makeGroupRow(g); g.rows[i] = r end
			local id = ids[i]
			local locked = C:IsLocked(id)
			r.id, r.index = id, i
			r.thenLabel:SetShown(i > 1); r.thenLabel:SetTextColor(Skins:Color("muted"))
			local d = r.drop
			d.full = id and label(id) or L["None"]
			d.label:SetText(id and label(id) or L["None"])
			d.label:SetTextColor(Skins:Color((id and not (C.widgets[id] and C.widgets[id].builtin and C:BuiltinNote(id))) and C.widgets[id] and "text" or "muted"))
			d.tip = id and noteFor(id) or L["Nothing shows in this corner. Choose a mark."]
			d.chev:SetShown(not locked)
			d.locked = locked
			d.onPick = (not locked) and function(anchor) ns.ShowMenu(choices(corner, i, id, false), anchor) end or nil
			styleDrop(d, locked)
			r.lock:SetShown(locked)
			r.remove:SetShown(i > 1 and not locked)
			r.onRemove = function() C:SetSlot(corner, i, nil); refresh() end
			r.add:SetShown(i == n and #ids > 0)
			r.onAdd = function(anchor) ns.ShowMenu(choices(corner, #ids + 1, nil, true), anchor) end
			r:ClearAllPoints(); r:SetPoint("TOPLEFT", g, "TOPLEFT", 0, -(GROUP_HEAD + (i - 1) * (DROP_H + DROP_GAP))); r:SetPoint("RIGHT", g, "RIGHT", -4, 0); r:Show()
		end
		for j = n + 1, #g.rows do g.rows[j]:Hide() end
		local h = GROUP_HEAD + n * (DROP_H + DROP_GAP) + 3
		g:ClearAllPoints(); g:SetPoint("TOPLEFT", w, "TOPLEFT", 0, -y); g:SetSize(rowW, h); g:Show()
		if g.SetBackdropColor then local r, gg, bb = Skins:Color("text"); g:SetBackdropColor(r, gg, bb, 0.03); local lr, lg, lb2 = Skins:Color("line"); g:SetBackdropBorderColor(lr, lg, lb2, 1) end
		y = y + h + GROUP_GAP
	end
	-- what isn't shown anywhere
	local unused = {}
	for _, id in ipairs(C.order) do
		if not C:CornerOf(id) then unused[#unused + 1] = C:IsNew(id) and L["%s (new)"]:format(label(id)) or label(id) end
	end
	w.unused:ClearAllPoints(); w.unused:SetPoint("TOPLEFT", w, "TOPLEFT", 2, -(y + 2)); w.unused:SetWidth(rowW - 4)
	w.unused:SetText(#unused > 0 and L["Not shown: %s"]:format(table.concat(unused, ", ")) or L["Every mark is in a corner."])
	w.unused:SetTextColor(Skins:Color("muted"))
	local uh = (w.unused.GetStringHeight and w.unused:GetStringHeight() or 14)
	local total = y + 4 + uh
	w:SetHeight(total)
	self.y = self.y + total + 10
end
-- inCard (2.0.0-beta5): Item Icons draws this inside its folded Icon Corners card, whose title is the heading, so no
-- heading of its own. (While searching the page calls it plain, and its heading is found as before.)
function Panel:IconCorners(inCard)
	local C = ns.Corners
	if not C then return end
	-- (1.5.0-beta6) the info about other addons' marks sits at the end of the line about them, below the cards;
	-- the heading stays plain (its search words still find the section)
	local othersInfo = {
		title = L["Marks from other addons"],
		lines = {
			L["When an addon supports BagSmith, its marks show up here in the corner it suggests. You can move, reorder or hide them like BagSmith's own."],
			-- (2.3.0-beta1, the plain-words pass, batch 4 #4 and audit #24)
			L["Other addons draw their own marks instead. Those aren't in the corners above, and they can cover yours. You change them in each addon's own settings."],
			L["|cff999999Addon authors: see BagSmith's API notes.|r"],
		},
		keywords = "addon addons marks mark other",
	}
	local names = {}
	for _, id in ipairs(C.order) do local wd = C.widgets[id]; if wd then names[#names + 1] = wd.label end end
	if not inCard then self:Head(L["Icon Corners"], { noIcon = true, lines = othersInfo.lines, keywords = othersInfo.keywords .. " " .. table.concat(names, " ") }) end
	-- (2.3.0-beta1, the plain-words pass, batch 4 #3)
	self:Text(L["Choose what shows in each corner of your item icons, plus a second choice for items the first one doesn't apply to. In List view, item level and stack count have their own columns."])
	self:CornerCards()
	local others = false
	for _, id in ipairs(C.order) do local wd = C.widgets[id]; if wd and not wd.builtin then others = true end end
	self:Text(others and L["Marks from other addons that support BagSmith are listed above."] or L["Other addons' marks show up here when they support BagSmith."])
	local line = self.pools.text[self.counts.text]
	if line and not self.filter then
		if not line.info then line.info = ns.Why.InfoButton(line) end
		line.info.title, line.info.lines = othersInfo.title, othersInfo.lines
		line.info:ClearAllPoints(); line.info:SetPoint("LEFT", line.text, "LEFT", (line.text:GetStringWidth() or 0) + 6, 0)
		line.info:Show()
		line.othersLine = true
	end
	-- (1.6.0) with weight, on its own line (Shweep): marks some addons draw themselves aren't BagSmith's to order
	-- (2.3.0-beta1, the plain-words pass, batch 4 #4 and audit #24)
	self:Text(L["Some addons draw their own marks on your icons. Those aren't in the corners above, and they can cover yours. You change them in each addon's own settings."], "heading")
	self:Button(L["Reset Icon Corners"], function() C:Reset(); Panel:Refresh() end)
end

-- A key binding row: name, current key, Set Key and Clear.
function Panel:Binding(action, label)
	local w = acquire(self, "bind", function(p)
		local r = CreateFrame("Frame", nil, p); r:SetSize(ROW_W, LINE + 6)
		r.text = fs(r); r.text:SetPoint("LEFT", 0, 0)
		r.key = fs(r); r.key:SetPoint("LEFT", 190, 0)
		r.clear = ns.TextButton(r, L["Clear"], 64, function(b)
			local row = b:GetParent()
			local msg = ns.KeyBinds:Clear(row.action)
			if msg then ns:Print(msg) end
			Panel:Refresh()
		end)
		r.clear:SetHeight(22); r.clear:SetPoint("RIGHT", 0, 0)
		r.set = ns.TextButton(r, L["Set Key"], 80, function(b)
			local row = b:GetParent()
			row.key:SetText(L["Press a key..."])
			ns.KeyBinds:Capture(row.action, function(msg)
				if type(msg) == "string" then ns:Print(msg) end
				Panel:Refresh()
			end)
		end)
		r.set:SetHeight(22); r.set:SetPoint("RIGHT", r.clear, "LEFT", -6, 0)
		return r
	end)
	local s = Skins:Current()
	w.action = action
	w.text:SetText(label); w.text:SetTextColor(unpack(s.text))
	local key = ns.KeyBinds:Key(action)
	w.key:SetText(key or L["Not Set"]); w.key:SetTextColor(unpack(key and s.heading or s.muted))
	w.set:SetActive(false); w.clear:SetActive(false)
	if w.clear.SetEnabled then w.clear:SetEnabled(key ~= nil) end
	w.clear:SetAlpha(key and 1 or 0.45)
	self.y = self.y + LINE + 10
end

-- A custom section: its name and item count, with Rename and Delete.
-- The heading over the custom sections' Show When Empty checkboxes.
function Panel:CustomSectionHeader()
	local w = acquire(self, "csechead", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetHeight(18)
		w.text = fs(w); w.text:SetPoint("RIGHT", -62, 0); w.text:SetJustifyH("RIGHT"); w.text:SetText(L["Show When Empty"])
		return w
	end)
	w.text:SetTextColor(Skins:Color("muted"))
	self.y = self.y + 20
end
-- A custom section: its name and item count, Show When Empty (a checkbox),
-- then a pencil (Rename) and an x (Delete).
function Panel:CustomSectionRow(c)
	local w = acquire(self, "csec", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetHeight(26)
		-- (1.10.0-beta1) its place in the list is its priority: the higher section gets an item first
		w.up = ns.IconButton(w, "Interface\\AddOns\\BagSmith\\Media\\ui-chev-up.tga", L["Move this section up. When an item fits more than one section, the higher one gets it."], function(b) if ns.Sections:Reorder(b:GetParent().id, -1) then Panel:Refresh() end end)
		w.up:SetSize(12, 12); w.up:SetPoint("LEFT", 4, 6)
		w.down = ns.IconButton(w, "Interface\\AddOns\\BagSmith\\Media\\ui-chev-down.tga", L["Move this section down."], function(b) if ns.Sections:Reorder(b:GetParent().id, 1) then Panel:Refresh() end end)
		w.down:SetSize(12, 12); w.down:SetPoint("LEFT", 4, -6)
		w.text = fs(w); w.text:SetPoint("LEFT", 22, 0)
		-- its rules, in words, on a line of their own under the name
		w.sub = fs(w); w.sub:SetPoint("TOPLEFT", w, "BOTTOMLEFT", 22, 4); w.sub:SetPoint("RIGHT", -8, 0)
		w.del = ns.IconButton(w, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Delete this section"], function(b) ns.Sections:ConfirmDelete(b:GetParent().id, b) end)
		w.del:SetSize(18, 18); w.del:SetPoint("RIGHT", -4, 0)
		-- (1.10.0-beta3) the pencil opens the editor: the section's name and its rules
		w.ren = ns.IconButton(w, "Interface\\AddOns\\BagSmith\\Media\\ui-pencil.tga", L["Edit this section: its name and its rules"], function(b) ns.Sections:EditSection(b:GetParent().id) end)
		w.ren:SetSize(18, 18); w.ren:SetPoint("RIGHT", w.del, "LEFT", -8, 0)
		w.empty = CreateFrame("CheckButton", nil, w, "UICheckButtonTemplate"); w.empty:SetSize(24, 24)
		w.empty:SetPoint("RIGHT", -62, 0)
		w.empty:SetScript("OnClick", function(b) ns.Sections:SetShowEmpty(w.id, b:GetChecked() and true or false); Panel:Refresh() end)
		return w
	end)
	w.id = c.id
	-- (1.10.0-beta1) the items you put in it and the ones its rules bring in (each once)
	local n = ns.Sections.SectionCount and ns.Sections:SectionCount(c.id) or ns.Sections:ItemCount(c.id)
	w.text:SetText(("%s  |cff9a9a9a(%s)|r"):format(c.name, ns.LN("%d item", "%d items", n):format(n)))
	w.text:SetTextColor(Skins:Color("text"))
	w.empty:SetChecked(c.showEmpty ~= false)
	w.empty:SetAlpha(ns.db.showEmptySections and 1 or 0.5)
	local at, count = ns.Sections:Priority(c.id) or 1, #ns.Sections:Customs()
	w.up:SetAlpha(at > 1 and 1 or 0.3); w.down:SetAlpha(at < count and 1 or 0.3)
	local summary = (c.rules and ns.Rules) and ns.Rules:Summary(c.rules) or ""
	-- (1.10.0-beta5) and where it shows, when that isn't every sheet
	if c.sheets and ns.Sections.SheetsText then
		local where = ns.Sections:SheetsText(c.sheets)
		if where ~= "" then summary = summary ~= "" and L["%s (only on %s)"]:format(summary, where) or L["Only on %s"]:format(where) end
	end
	w.sub:SetText(summary); w.sub:SetTextColor(Skins:Color("muted")); w.sub:SetShown(summary ~= "")
	self.y = self.y + 28 + (summary ~= "" and 14 or 0)
end
-- A gear set: its icon (click or drag it to put the set on an action bar),
-- its name and how many items it holds, then a pencil (Rename) and an x (Delete).
function Panel:GearSetRow(set)
	local w = acquire(self, "gset", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetHeight(28)
		w.pick = CreateFrame("Button", nil, w); w.pick:SetSize(22, 22); w.pick:SetPoint("LEFT", 6, 0)
		w.pick.icon = w.pick:CreateTexture(nil, "ARTWORK"); w.pick.icon:SetAllPoints(); w.pick.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		w.pick:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
		w.pick:RegisterForDrag("LeftButton")
		local function pick(b) ns.GearSets:PickUp(b:GetParent().name) end
		w.pick:SetScript("OnClick", pick); w.pick:SetScript("OnDragStart", pick)
		w.pick:SetScript("OnEnter", function(b)
			if not ns.TooltipsOK() then return end
			GameTooltip:SetOwner(b, "ANCHOR_TOP"); ns.TipText(GameTooltip, L["Put on Action Bar"])
			ns.TipLine(GameTooltip, L["Click or drag it, then click an action bar slot to place the set there."], nil, nil, nil, true)
			GameTooltip:Show()
		end)
		w.pick:SetScript("OnLeave", function() GameTooltip:Hide() end)
		w.text = fs(w); w.text:SetPoint("LEFT", w.pick, "RIGHT", 8, 0)
		w.del = ns.IconButton(w, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Delete this gear set"], function(b) ns.GearSets:ConfirmDelete(b:GetParent().name, b) end)
		w.del:SetSize(18, 18); w.del:SetPoint("RIGHT", -4, 0)
		w.ren = ns.IconButton(w, "Interface\\AddOns\\BagSmith\\Media\\ui-pencil.tga", L["Rename this gear set"], function(b) ns.GearSets:PromptRename(b:GetParent().name) end)
		w.ren:SetSize(18, 18); w.ren:SetPoint("RIGHT", w.del, "LEFT", -8, 0)
		return w
	end)
	w.name = set.name
	w.pick.icon:SetTexture(set.icon or 134400)
	w.text:SetText(("%s  |cff9a9a9a(%s)|r"):format(set.name, ns.GearSets:Summary(set)))
	w.text:SetTextColor(Skins:Color("text"))
	self.y = self.y + 30
end
-- The moved items: the count, with Manage... and Reset All on the same line.
function Panel:MovedRow()
	local w = acquire(self, "moved", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetHeight(26)
		w.text = fs(w); w.text:SetPoint("LEFT", 6, 0); w.text:SetPoint("RIGHT", -180, 0); w.text:SetJustifyH("LEFT")
		w.reset = ns.TextButton(w, L["Reset All"], 80, function(b)
			local moved = ns.Sections:MoveCount()
			ns.Confirm(b, L["Send all %d moved items back to their own sections?"]:format(moved), function() ns.Sections:ClearAll(); Panel:Refresh() end)
		end)
		w.reset:SetHeight(22); w.reset:SetPoint("RIGHT", 0, 0)
		w.manage = ns.TextButton(w, L["Manage..."], 84, function() ns.Sections:ManageMoves() end)
		w.manage:SetHeight(22); w.manage:SetPoint("RIGHT", w.reset, "LEFT", -6, 0)
		return w
	end)
	local moved = ns.Sections:MoveCount()
	if moved > 0 then
		w.text:SetText(ns.LN("You've moved %d item to other sections.", "You've moved %d items to other sections.", moved):format(moved))
		w.text:SetTextColor(Skins:Color("text"))
		w.manage:Show(); w.reset:Show()
	else
		w.text:SetText(L["No items moved yet. Drag an item onto a section title, or Alt+Left-click it."])
		w.text:SetTextColor(Skins:Color("muted"))
		w.manage:Hide(); w.reset:Hide()
	end
	w.manage:SetActive(false); w.reset:SetActive(false)
	self.y = self.y + 28
end
function Panel:Button(label, onClick, width)
	local b = acquire(self, "btn", function(p) local w = ns.TextButton(p, "", 100, function(btn) btn.onClick(btn) end); w:SetHeight(22); return w end)
	b.label:SetText(label); b.onClick = onClick
	b:SetWidth(width or math.max(80, b.label:GetStringWidth() + 20))
	b:SetActive(false)
	-- (1.9.0-beta3, Shweep) clear of the line above: 4 px above and below
	b:ClearAllPoints(); b:SetPoint("TOPLEFT", self.frame.child, "TOPLEFT", rowX, -(self.y + 4))
	-- (1.10.0-beta15) a button can wear the NEW tag, to its right (a button from the pool may have worn one before)
	newTag(b, self:IsNew("buttons", label), b, b:GetWidth() + 6)
	self.y = self.y + 30
end
-- Several buttons on one row (1.2.0): { { label, onClick }, ... }, laid out left to right.
function Panel:Buttons(list)
	local x, rowY = 0, self.y
	for _, spec in ipairs(list) do
		local b = acquire(self, "btn", function(p) local w = ns.TextButton(p, "", 100, function(btn) btn.onClick(btn) end); w:SetHeight(22); return w end)
		b.label:SetText(spec[1]); b.onClick = spec[2]
		b:SetWidth(spec[3] or math.max(80, b.label:GetStringWidth() + 20))
		b:SetActive(false)
		b:ClearAllPoints(); b:SetPoint("TOPLEFT", self.frame.child, "TOPLEFT", rowX + x, -(rowY + 4))   -- (1.9.0-beta3) 4 px clear
		if b.newTag then b.newTag:Hide() end   -- (1.10.0-beta15) a button from the pool may have worn the NEW tag
		x = x + b:GetWidth() + 6
	end
	self.y = rowY + 30
end

function Panel:Edit(placeholder, onEnter)
	local e = acquire(self, "edit", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, LINE + 4)
		w.box = CreateFrame("EditBox", nil, w, "InputBoxTemplate"); w.box:SetPoint("LEFT", 6, 0); w.box:SetSize(150, 22); w.box:SetAutoFocus(false)
		w.go = ns.TextButton(w, "", 90, function(b) local p = b:GetParent(); p.onEnter(p.box:GetText()); p.box:SetText("") end); w.go:SetHeight(22); w.go:SetPoint("LEFT", w.box, "RIGHT", 6, 0)
		w.box:SetScript("OnEnterPressed", function(box) local p = box:GetParent(); p.onEnter(box:GetText()); box:SetText(""); box:ClearFocus() end)
		return w
	end)
	e.onEnter = onEnter
	e.go.label:SetText(placeholder)
	self.y = self.y + LINE + 6
end

------------------------------------------------------------------------
-- Content
------------------------------------------------------------------------
local function orderedList(orderKey, allowedKey, labelOf, hideIds)
	local items = {}
	for _, id in ipairs(ns.db[orderKey]) do
		if not hideIds or not hideIds[id] then
			local checked
			if allowedKey then checked = ns.IndexOf(ns.db[allowedKey], id) ~= nil end
			items[#items + 1] = { id = id, label = labelOf(id), checked = checked }
		end
	end
	return items
end

-- (2.0.0-beta9, Shweep on Quick Setup: "All the words used need to be player friendly ... and match what's in
-- settings always now and in future") The rows that Quick Setup shows too. Each is written once, here, and drawn by
-- Panel:Row from the page it lives on and from Quick Setup alike, so its name, its choices, its help line and its
-- drawing cannot differ between the two. page: the page it lives on (Quick Setup says where to find it later).
-- options and help may be functions of the profile, for a row whose choices or help depend on other settings.
local function reloadInterface()
	if InCombatLockdown() then ns:Print(L["You can reload the interface once combat ends."]) return end
	-- (2.8.0-beta3) A reload that works ends this timer with everything else. Still here: the game didn't take it from an
	-- addon (it takes one from a mouse click, checked in game on 1.8.0-beta19), so BagSmith says what does it.
	C_Timer.After(1, function() ns:Print(L["The interface didn't reload. Type /reload in chat to reload it."]) end)
	ReloadUI()
end
-- (1.9.0-beta5, Jeor's compact layout; Shweep: "a 3-way button with Full Width, Split View and Compact View")
-- (2.0.0-beta18, Shweep: "when we say things like \"By Section\" at end of a sentence it's hard to know it is speaking
-- of a function") a help line that names one of the Sections switch's choices names the switch too
local LAYOUT_HELP = { full = L["Each section spans the full width of the window."],
	split = L["Sections side by side in two columns. Works when Sections is set to By Section or By Bag and the window is wide enough."],
	compact = L["Sections share rows, each as wide as its items need. Works when Sections is set to By Section."] }
-- icons on the tabs, and the side they stand on when they do (nil: along the bottom)
-- (2.0.0-beta16) and whether the tabs are hidden altogether (Tab Type: No Tabs), which greys the other two rows
-- (2.0.0-beta26) names stand on a side too: the side is the tabs' whatever they show
local function tabsNow(db)
	local icons = Panel.IconTabsOn()
	return icons, (db.tabPosition == "left" or db.tabPosition == "right") and db.tabPosition or nil, db.tabsHidden == true
end
-- (2.0.0-beta18) the switch is on the Tabs page now; it was in Style > Tabs
Panel.TABS_HIDDEN = L["Your tabs are hidden. Turn them on in Settings > Tabs."]   -- (Shweep: "yes, it's fine but only when it makes sense to show")
Panel.TABS_HIDDEN_ROW = L["This applies when your tabs are shown."]
-- (2.0.0-beta28) what greyed pills and steppers say when pointed at
Panel.OPEN_AT_WHY = L["Turn on Open with the Bag Keybind in Settings > General to use this."]
Panel.GLOBAL_SIZE_WHY = L["Turn on Custom Window Size for Global Inventory, just above, to set this."]
-- (2.0.0-beta28) what a greyed tab card says when pointed at (beta26's "Inside comes in the next beta" line is gone: it has)
Panel.TABS_OFF_WHY = L["Your tabs are turned off. Set Tab Type to Names, Icons and Names, or Icons to use this."]
-- (2.0.0-beta31, Shweep: "no asking about term collapsible") "collapse" wherever players read "fold" for this feature
Panel.COLLAPSE_WHY = L["Only tabs outside the window can collapse. Set Tab Placement to %s to use this."]
Panel.COLLAPSE_HELP = L["Adds a handle where your tabs meet the window. Click it to collapse the tabs, and again to bring them back."]
-- (2.3.0-beta2) Auto Width and Auto Height: what their rows say, in Settings and in Quick Setup's Auto Size step
-- (2.3.1-beta3, Shweep: "Fit to Items maybe gold on that screen for both disclaimers so more obvious why they are not
-- usable on that screen?") the setting's name in BagSmith's gold, both skins
-- (his look at the mockup: "all good but use \"set to\" not \"on\" befoire fit to items, sounds more natural")
Panel.AUTO_SIZE_WHY = L["Works only with Window Size set to |cfffac775Fit to Items|r."]
Panel.AUTO = {
	-- (2.3.0-beta3, Shweep: "maybe we refrmae some of the language for auto width and height to it smartly changing those
	-- things based on xyz etc"; the drafts, his "go") what each adjusts the size from
	widthOn = L["Adjusts the width for you: to your Icons Across in Icons view, or to your columns and longest item name in List view."],
	widthOff = L["You set the width with Max Width."],
	heightOn = L["Adjusts the height for you: to the items on your first tab. It grows upward, then downward once it reaches the top of your screen."],
	heightOff = L["You set the height with Max Height. Longer lists scroll."],
	-- (2.3.1-beta3, Shweep: "add a warning that auto height will cause some window to change size under your mouse when
	-- swapping in and out of travel mode (icon) - guess it also does it when openning bag bar in bags.. basiaclly just
	-- explain that that behavior comes with the benefits of it.. a pro and con kinda thing"; his pick of three, with
	-- "tradeoff"; in the Tabs page's reminder red, in Settings and Quick Setup alike: Panel.HeightHelp)
	-- (2.3.1-beta3, Shweep: "the red text should only show when auto height or width is selected so it is more clear it is
	-- tied to them") only while Auto Height is on: it is the one that changes the height
	heightTradeoff = L["Your bags change height when you switch Travel Mode %s or open the bag bar, so buttons can shift under your pointer. That's the tradeoff for always fitting your items."],   -- (his "can we just make the message a tad shorter?"; "that line needs to speak to heigh as width doesn't do this right?")
	acrossOff = L["Works only while Auto Width is on."],
	maxWOff = L["Not used while Auto Width is on."],
	maxHOff = L["Not used while Auto Height is on."],
	-- (2.3.0-beta3) Window Size's small callout, while Fit to Items is picked (Panel:MiniNote)
	tabsTitle = L["Fit to Items and your tabs"],
	tabsText = L["Your bags fit the items on your first tab when they open. Other tabs, searches and filters keep that size and scroll if they need more room, so the window doesn't jump around."],
	-- (2.3.0-beta3) Width & Height's small callout (Panel:MiniNote)
	listTitle = L["In List view"],
	listText = L["Icons Across isn't used. Auto Height works the same in both views."],
	-- (2.3.1-beta3, Shweep: "for scalable maybe a little message by width and height saying change these anytime by
	-- changing window size from bottom right bagsmith corner - basically that these inputs are here but really just use
	-- the bottom right corner") under Scalable's Width and Height
	scaleTitle = L["Drag the corner"],
	scaleText = L["The easiest way to size your bags: drag their bottom-right corner, anytime. These numbers follow."],   -- (2.3.0-beta3: Auto Width's own help says how it sizes List view now)
}
-- (2.3.1, his pick "limit the setting"; his "let's make sure the clarifier is written well and easy to understand") Icons
-- Across can't go below what the window's least width holds at this Icon Size (View.FewestAcross). The fewest it can be
-- set to now (never under the setting's own 8); whether it's there; and the line under it that says why the minus stops.
function Panel.AcrossLeast()
	local V = ns.View
	return math.max(8, V and V.FewestAcross and V.FewestAcross() or 8)
end
function Panel.AcrossAtLeast()
	return (Panel.StepValue("iconsAcross") or 0) <= Panel.AcrossLeast() and Panel.AcrossLeast() > 8
end
Panel.ACROSS_FLOOR = L["Your bags are always at least %d icons wide at Icon Size %d, so %d is the lowest you can set. For fewer icons across, raise Icon Size."]
-- Quick Setup's number column is narrow, and the Auto Size step has to fit its page: the same fact, shorter
Panel.ACROSS_FLOOR_SHORT = L["The lowest at Icon Size %d."]
function Panel.AcrossFloorText()
	local n = Panel.AcrossLeast()
	if Panel.wizard then return Panel.ACROSS_FLOOR_SHORT:format(tonumber(ns.db.iconSize) or 37) end
	return Panel.ACROSS_FLOOR:format(n, tonumber(ns.db.iconSize) or 37, n)
end
-- (2.3.1-beta3) Auto Height's help, with its tradeoff under it in the reminder red (Panel.REMINDER_COLOR, the Tabs page's)
function Panel.RedText(text)
	local c = Panel.REMINDER_COLOR or { 0.91, 0.36, 0.31 }
	return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) .. text .. "|r"
end
-- (Shweep: "just like tabs reminder warning the icon should be there") the Travel Mode signpost after its name, in the
-- same red, as the Tabs page's reminder has it
function Panel.HeightHelp(text)
	local c = Panel.REMINDER_COLOR or { 0.91, 0.36, 0.31 }
	local icon = ("|T%s:14:14:0:0:64:64:0:64:0:64:%d:%d:%d|t"):format(Panel.SIGNPOST, math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5))
	return text .. "\n" .. Panel.RedText(Panel.AUTO.heightTradeoff:format(icon))
end
-- (2.3.0-beta2) Width & Height's line, as the switches stand: "14 icons across, as tall as needed", "Up to 680 wide and
-- 720 tall" (as before), and the two ways between
function Panel.SizeSummary(db)
	local function n(v) return tonumber(v) or 0 end
	if db.sizeMode ~= "auto" then return L["%d wide and %d tall"]:format(n(db.fixW), n(db.fixH)) end
	local across = n(Panel.StepValue("iconsAcross"))   -- (2.3.1) the number in use
	if db.autoWidth and db.autoHeight then return L["%d icons across, as tall as needed"]:format(across) end
	if db.autoWidth then return L["%d icons across, up to %d tall"]:format(across, n(db.maxH)) end
	if db.autoHeight then return L["Up to %d wide, as tall as needed"]:format(n(db.maxW)) end
	return L["Up to %d wide and %d tall"]:format(n(db.maxW), n(db.maxH))
end
-- (2.0.0-beta32, his Option A) the Tabs page's folded card: Tab Placement, Collapsible Tabs and Hide Tabs in Travel Mode.
-- Its line says how they stand, in Quick Setup's short words for where the tabs sit (Outside, Below, Inside), then
-- "collapsible" and "hidden in Travel" while those are on; with No Tabs, that the tabs are off. (2.0.0-beta40)
-- "collapsed in Travel" where Hide Tabs in Travel Mode collapses them to the handle (Panel.TravelCollapses).
-- (2.0.0-beta39, Shweep: "update Placement and Collapsing to Placement, Collapsing & Hiding") it holds Hide Tabs in Travel
-- Mode too; its old name still finds it (a link that names it, or a search for it)
Panel.PLACEMENT_FOLD = L["Placement, Collapsing & Hiding"]
Panel.PLACEMENT_FOLD_WAS = "Placement and Collapsing"
-- a fold's former names, found by a search as its name is (Panel.Fold's search below)
Panel.FOLD_WAS = { [Panel.PLACEMENT_FOLD] = { Panel.PLACEMENT_FOLD_WAS } }
Panel.TABS_OFF_SUMMARY = L["Your tabs are off"]
function Panel.PlacementSummary(db)
	local _, side, hidden = tabsNow(db)
	if hidden then return Panel.TABS_OFF_SUMMARY end
	local inside = Panel.TabsInsideNow(db)
	local t = { inside and L["Inside"] or (side and L["Outside"] or L["Below"]) }
	if db.tabsCollapsible and not inside then t[#t + 1] = "collapsible" end
	if db.tabsTravelHide then t[#t + 1] = Panel.TravelCollapses(db) and L["collapsed in Travel"] or L["hidden in Travel"] end   -- (beta40)
	return table.concat(t, ", ")
end
-- (2.0.0-beta40, Shweep: "possibly should say hide/collapse if applicable") whether Hide Tabs in Travel Mode collapses
-- the tabs to the handle (Collapsible Tabs on, the tabs outside the window) rather than hiding them: the words follow it
function Panel.TravelCollapses(db)
	return (db and db.tabsCollapsible and not Panel.TabsInsideNow(db)) and true or false
end
-- (2.0.0-beta31, Shweep: "be sure to show the icon clearly with that setting in onboarding and in settings so players
-- learn the connection") the help names the signpost too, and the row's name and its drawings show it
Panel.TRAVEL_HIDE_HELP = L["Hides your tabs in Travel Mode (the signpost by the close button), for more room. With Collapsible Tabs on, the handle brings them back."]
Panel.SIGNPOST = "Interface\\AddOns\\BagSmith\\Media\\ui-signpost.tga"
-- An icon in a line of text, in the look's accent: the Travel Mode signpost before its settings' names (2.0.0-beta31)
function Panel.IconText(path, size)
	local r, g, b = Skins:Accent()
	size = size or 16
	return ("|T%s:%d:%d:0:0:64:64:0:64:0:64:%d:%d:%d|t"):format(path, size, size, math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end
-- whether the tabs stand inside the window now (a sidebar on a side, or above the footer along the bottom)
function Panel.TabsInsideNow(db)
	local _, side = tabsNow(db)
	if side then return db.tabBottom == "inside" end
	if db.tabBottom == "inside" then return true elseif db.tabBottom == "below" then return false end
	return not (ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn())
end
-- (2.5.0-beta12) The names Settings' search can find, for the controller keyboard's suggestions: every page's, and the
-- settings written once in Panel.ROWS
function Panel.SearchNames()
	local out = {}
	for _, p in ipairs(PAGES) do if type(p[2]) == "string" then out[#out + 1] = p[2] end end
	for _, r in pairs(Panel.ROWS or {}) do if type(r) == "table" and type(r.label) == "string" then out[#out + 1] = r.label end end
	return out
end
Panel.ROWS = {
	-- General
	-- (2.0.1-beta1, Shweep: "we should update Quick Setup w/ Combat Fading and Clicks in Combat so players are not surprised
	-- if they don't want either of those") Settings' own two rows, word for word, written once here: Quick Setup's Combat step
	-- shows them too. (2.4.1, Shweep: "Can't they work independently from each other?") The click lock works on its own,
	-- faded or not (Window.lua: lock = inCombat and db.combatLock), so it is never greyed now; before, it worked only while
	-- faded and sat greyed, its box ticked as saved, while Fade in Combat was off ("it gets locked into place and
	-- disabled"). (2.4.1, Shweep: "can we also add a mouseover for the combat as a new setting", "and that should be in
	-- Quick Setup") Brighten on Mouseover for combat, a third row: it only brightens a faded window, so it is greyed while
	-- Fade in Combat is off.
	combatFade = { page = "window", kind = "Check", key = "combatFade", label = L["Fade in Combat"], help = L["Dims every BagSmith window during combat, including the helpers."] },
	combatLock = { page = "window", kind = "Check", key = "combatLock", label = L["Prevent Accidental Clicks in Combat"],
		-- (2.3.0-beta1, the plain-words pass, batch 3 #11)
		-- (2.3.0-beta5, Shweep: "keep people with the settings they have and inform that those with it turned off have more
		-- they can do in combat now") the bags work fully in combat with it off
		help = L["In combat, clicks on your windows go to the game instead, so you can't use an item by accident. Turn it off to use your bags fully in combat."] },
	combatHover = { page = "window", kind = "Check", key = "combatHover", label = L["Brighten on Mouseover"],
		help = L["In combat, pointing at a window brings it back to normal until you move the pointer away."],
		opts = function(db) if not db.combatFade then return { disabled = true, checked = db.combatHover, why = L["Works only while Fade in Combat is on."] } end end },
	-- (2.5.0-beta28, Shweep: "can we make wraparound a setting", then "Yes to all above (not the alternative)") with a
	-- gamepad: Wrap Around at the Edges, and under it Wrap Around To (greyed, saying why, while the first is off or the
	-- tabs aren't at a side). Settings > Windows > Gamepad, and Quick Setup's Gamepad Setup. Found by "controller" too.
	ctlWrap = { page = "window", kind = "Pick", key = "ctlWrap", label = L["Wrap Around at the Edges"],
		options = function(db) return { { true, L["On"] }, { false, L["Off"] }, keywords = "wrap wraparound wrap around edges edge loop round gamepad controller" } end,
		help = function(db) return Panel.WRAP_HELP end },
	ctlWrapTo = { page = "window", kind = "Pick", key = "ctlWrapTo", label = L["Wrap Around To"],
		options = function(db)
			local why = Panel.WrapToWhy(db)
			local off = why ~= nil
			return { { "bags", L["Your Bags"], off = off, why = why }, { "tabs", L["Your Tabs"], off = off, why = why }, keywords = "wrap wraparound wrap around tabs grid bags gamepad controller" }
		end,
		help = function(db) return Panel.WrapToWhy(db) or Panel.WRAP_TO_HELP end },
	-- (2.7.1-beta2, Shweep: "build the setting", "let's default it off") with a gamepad: whether View opens the window's
	-- search (Core/Controller.lua, C:ViewSearches). Settings > Windows > Gamepad. Found by "controller" and "keyboard" too.
	ctlViewSearch = { page = "window", kind = "Check", key = "ctlViewSearch", label = L["View Button Opens Search"],
		help = function(db) return Panel.VIEW_SEARCH_HELP end,
		opts = { keywords = "view back select button search keyboard focus gamepad controller" } },
	minimap = { page = "general", kind = "Check", key = "minimap", label = L["Show Minimap Button"],
		help = L["With it off, you can still open BagSmith with /bs or from the game's addon list."], opts = { info = true } },
	-- Style
	-- Switching skins is live (no reload needed); Reload Interface is only a safety valve.
	-- (2.0.0-beta2, Shweep on beta1) Reload Interface at the right end of that line; it had a row of its own under it
	skin = { page = "look", kind = "Pick", key = "skin", label = L["Skin"], options = { { "modern", L["Modern"] }, { "classic", L["Classic"] } },
		help = L["If anything looks off after switching skins, reload the interface."], extra = { label = L["Reload Interface"], onClick = reloadInterface } },
	-- (2.0.0-beta2, Shweep on beta1: "Icon Layout should be renamed ... (does not impact list view)") Icons View Layout,
	-- as the view is called everywhere else; the key is unchanged
	iconLayout = { page = "look", kind = "Pick", key = "iconLayout", label = L["Icons View Layout"],
		options = { { "full", L["Full Width"] }, { "split", L["Split View"] }, { "compact", L["Compact View"] } },
		help = function() return LAYOUT_HELP[Panel.IconLayout()] end },
	-- (2.0.0-beta4) The row is Tab Type (Shweep: "rename Tabs Show to Tab Type"). Names are only shown along the
	-- bottom, so with Names the Left and Right cards are greyed and a line says how to get them; and a third row, for
	-- tabs along the bottom: below the window or inside it, greyed while they stand on a side.
	-- (2.0.0-beta16, Shweep, of a player's ask for "an option to have no tabs (hide tabs)": "yes a third skeleton") A
	-- third choice, No Tabs. It is a switch of its own behind this row (tabsHidden; ns.Set and pickCurrent below), so
	-- Names or Icons and the tabs' place are still there when they are shown again. While it is chosen the two rows
	-- under this one are greyed (his: "tab position should be disabled when set to no tabs").
	-- (2.0.0-beta26, Shweep: "I guess now we need to specify names, names + icons, icons only, and no tabs?") A fourth
	-- choice, Icons and Names: each tab its icon, then its name.
	tabStyle = { page = "sheets", kind = "Pick", key = "tabStyle", label = L["Tab Type"], options = { { "text", L["Names"] }, { "both", L["Icons and Names"] }, { "icons", L["Icons"] }, { "none", L["No Tabs"] } },
		-- (2.0.0-beta15, Shweep: "and not point at it, but name shows in a tooltip on mouseover")
		-- (2.0.0-beta26) said for four choices; it was "With icons, a tab's name shows in a tooltip on mouseover. Right-click
		-- any tab to choose its icon."
		help = function(db)
			if db.tabsHidden then return L["Your bags, bank and Global Inventory show no tabs. The Gear Sets and Bank buttons at the top of your bags still open those."] end
			return L["Right-click any tab to choose its icon. With Icons alone, its name shows in a tooltip on mouseover."]
		end },
	tabPosition = { page = "sheets", kind = "Pick", key = "tabPosition", label = L["Tab Position"],
		-- (2.0.0-beta26) Left and Right for names too; until then greyed with names, "To put your tabs on the left or
		-- right, set Tab Type to Icons."
		options = function(db)
			local _, _, hidden = tabsNow(db)
			local why = hidden and Panel.TABS_OFF_WHY or nil   -- (2.0.0-beta28)
			return { { "bottom", L["Bottom"], off = hidden, why = why }, { "left", L["Left"], off = hidden, why = why }, { "right", L["Right"], off = hidden, why = why } }
		end,
		help = function(db)
			local _, _, hidden = tabsNow(db)
			if hidden then return Panel.TABS_HIDDEN_ROW end
			return nil
		end },
	-- (2.0.0-beta16, Shweep: "also can we rename \"Along the bottom\""; of the three names offered, "#1") Bottom Tab
	-- Placement. It was Along the Bottom, and a search for that still finds it (keywords, read by the search).
	-- (2.0.0-beta26) Tab Placement, for every side: along the bottom Below the Window or Inside the Window, as before; on a
	-- side Outside the Window or Inside the Window. One key for all (tabBottom: "below" is outside). On a side the tabs
	-- stand outside the window for now: inside on a side comes with the next beta.
	tabBottom = { page = "sheets", kind = "Pick", key = "tabBottom", label = L["Tab Placement"],
		-- (2.0.0-beta28, Shweep: "I like the one setting idea") one Tab Placement for every edge: on a side Outside saves
		-- "below" and Inside "inside", as along the bottom. In beta26 and beta27 Inside was greyed on a side, and Outside
		-- there was shown chosen and saved nothing.
		options = function(db)
			local _, side, hidden = tabsNow(db)
			local why = hidden and Panel.TABS_OFF_WHY or nil
			if side then
				return { { "below", L["Outside the Window"], off = hidden, why = why }, { "inside", L["Inside the Window"], off = hidden, why = why }, keywords = "along the bottom bottom tab placement outside inside sidebar" }
			end
			return { { "below", L["Below the Window"], off = hidden, why = why }, { "inside", L["Inside the Window"], off = hidden, why = why }, keywords = "along the bottom bottom tab placement outside inside sidebar" }
		end,
		help = function(db)
			local _, _, hidden = tabsNow(db)
			if hidden then return Panel.TABS_HIDDEN_ROW end
			return nil
		end },
	-- (2.0.0-beta28, Shweep: "another new setting that is optional to allow for tabs to be collapsible"; "we only need
	-- collapse if they are outside the window") Collapsible Tabs, Off or On; greyed while the tabs are inside the window
	-- or turned off, saying why. Turning it on turns on Hide Tabs in Travel Mode (his "yes" to that).
	tabsCollapsible = { page = "sheets", kind = "Pick", key = "tabsCollapsible", label = L["Collapsible Tabs"],
		options = function(db)
			local _, side, hidden = tabsNow(db)
			local inside = Panel.TabsInsideNow(db)
			local off = (hidden or inside) and true or false
			local why = (hidden and Panel.TABS_OFF_WHY) or (inside and Panel.COLLAPSE_WHY:format(side and L["Outside the Window"] or L["Below the Window"])) or nil
			return { { false, L["Off"], off = off, why = why }, { true, L["On"], off = off, why = why }, keywords = "collapse collapsible fold handle hide tabs" }
		end,
		-- (2.0.0-beta31, Shweep: "still think a player should be aware") while the tabs are inside, the reason is the row's
		-- line, in view under the cards (it was only on pointing at a card), in Settings and in Quick Setup alike
		help = function(db)
			local _, side, hidden = tabsNow(db)
			if hidden then return Panel.TABS_HIDDEN_ROW end
			if Panel.TabsInsideNow(db) then return Panel.COLLAPSE_WHY:format(side and L["Outside the Window"] or L["Below the Window"]) end
			return Panel.COLLAPSE_HELP
		end },
	-- (2.0.0-beta31, Shweep: "we need to update quick setup w/ collapsable tabs + travel mode setting (be sure to show the
	-- icon clearly with that setting in onboarding and in settings so players learn the connection") Hide Tabs in Travel
	-- Mode, Off or On, as picture cards (it was a check box): the Travel Mode signpost before its name, lit in each card's
	-- drawing; greyed with No Tabs, saying why. Off unless a player turns it on (his "we should not set hide tabs in
	-- travel mode as a default").
	tabsTravelHide = { page = "sheets", kind = "Pick", key = "tabsTravelHide", label = L["Hide Tabs in Travel Mode"], icon = Panel.SIGNPOST,
		options = function(db)
			local _, _, hidden = tabsNow(db)
			local why = hidden and Panel.TABS_OFF_WHY or nil
			return { { false, L["Off"], off = hidden, why = why }, { true, L["On"], off = hidden, why = why }, keywords = "travel mode hide tabs signpost compact" }
		end,
		help = function(db)
			local _, _, hidden = tabsNow(db)
			if hidden then return Panel.TABS_HIDDEN_ROW end
			return Panel.TRAVEL_HIDE_HELP
		end },
	-- Item Icons
	-- (2.0.0-beta12) no line under it. beta11 gave it a hint at Icon Frame Weight on his ask; seen in the game, Shweep:
	-- "talking about the Frame weight here was a bad choice, it's really confusing. go back to what it was before".
	border = { page = "icons", kind = "Pick", key = "border", label = L["Rarity Frames"], options = { { "all", L["All"] }, { "unc", L["Green and Up"] }, { "off", L["Off"] } } },
	-- (2.0.0-beta7, Shweep on "Quest items get a gold frame, whatever Rarity Borders is set to.": "the second half of
	-- that is so confusing"; of three offered: "Go with 2")
	-- (2.3.0-beta4, Shweep: "Gold Frame for Quest Items (btw think that is backwards for ease of skimming)") its subject
	-- first; a search for the old words still finds it
	questFrame = { page = "icons", kind = "Pick", key = "questFrame", label = L["Quest Item Frame"], options = { { true, L["Gold Frame"] }, { false, L["Off"] }, keywords = "gold frame for quest items" },
		help = L["Shows a gold frame on quest items."] },   -- (1.8.0-beta11)
	-- (2.3.0-beta4, Shweep's Item Icons page: "Rarity, Gold Frame for Quest Items ..., Junk Dimming and Unsable Items all
	-- kinda go together") Unusable Items as picture cards like the rows around it, its strength beside them
	-- (Panel:RowBeside); stored as before (unusableOverlay, unusableOverlayOpacity)
	unusableOverlay = { page = "icons", kind = "Pick", key = "unusableOverlay", label = L["Unusable Items"],
		options = { { true, L["Red Overlay"] }, { false, L["Off"] }, keywords = "unusable item overlay red requirements can't use" },
		help = L["Puts a see-through red overlay on gear, recipes and consumables whose requirements this character doesn't meet."] },
	unusableOverlayOpacity = { page = "icons", kind = "Step", key = "unusableOverlayOpacity", label = L["Opacity"], step = 0.05, fmt = "%d%%",
		help = function(db) if not db.unusableOverlay then return L["Works only while the overlay is on."] end end,
		-- (2.3.0-beta4) searched by its old name and help too: it was Unusable Item Opacity, "How strong the red tint is
		-- on unusable items."
		opts = function(db)
			local o = { keywords = "unusable item opacity how strong the red tint is on unusable items" }
			if not db.unusableOverlay then o.disabled, o.why = true, L["Works only while the overlay is on."] end
			return o
		end },
	-- (2.3.0-beta6, Shweep: "what if Frame Weight and Iconsize was the Item Icons step") Icon Size, written once here so
	-- Quick Setup's Item Icons step shows Settings' own row. (2.0.0-beta8) the view is a tag after its name; it was in
	-- the name, "Icon Size (Icons View)", which a search still finds (the keywords).
	iconSize = { page = "icons", kind = "Step", key = "iconSize", label = L["Icon Size"], step = 2, fmt = "%d",
		info = {
			title = L["Smaller icons"],
			lines = {
				-- (2.3.0-beta1, the plain-words pass, batch 4 #2)
				L["Cooldown numbers show on an icon only when they fit. At smaller sizes, the dark sweep still shows the cooldown. List rows work the same way."],
				L["|cff999999Cooldown times follow the game's own option for cooldown numbers.|r"],
			},
			keywords = "cooldown cooldowns timer timers countdown (icons view)",
		},
		opts = { view = L["Icons view"] } },
	borderWeight = { page = "icons", kind = "Pick", key = "borderWeight", label = L["Icon Frame Weight"], options = { { "normal", L["Normal"] }, { "bold", L["Bold"] } },
		help = L["Bold makes frames brighter in the Classic skin and thicker in the Modern skin."] },
	-- (2.3.0-beta1) Dim Junk Look, a row of three cards under the Dim Junk switch, greyed while it was off.
	-- (2.3.0-beta2, Shweep: "option B and instead of the checkbox just have 4 side by side") Dim Junk is one row of four
	-- picture cards, Off and the three looks, in place of its switch and the Dim Junk Look row under it. It is stored as
	-- it was (dimJunk, dimJunkLook: ns:Set's __dimJunk), so no one's choice changes on update. Each card's help is the
	-- look's own, as Dim Junk Look's was.
	dimJunk = { page = "icons", kind = "Pick", key = "__dimJunk", label = L["Dim Junk"],
		options = { { "off", L["Off"] }, { "sepia", L["Sepia"] }, { "gray", L["Grayscale"] }, { "bw", L["Black and White"] },
			keywords = "dim junk look color colour sepia grayscale greyscale gray grey black white" },
		help = function(db)
			return ({ off = L["Junk looks like the rest of your items."],
				sepia = L["Junk turns grey with a warm brown tint, the way BagSmith has always dimmed it."],
				gray = L["Junk turns a plain grey, as dark as Sepia without the brown."],
				bw = L["Junk loses its color but keeps its brightness."] })[Panel.DimJunkChoice(db)]
		end },
	-- Windows
	-- (2.0.1-beta1, a player's report on 2.0.0, "the bank seems to ignore display settings"; Shweep's pick A) settingsHelp:
	-- said in Settings only, where this row sets the bags alone. Quick Setup draws the same row and sets the bank too
	-- (ns:Set, QS_BANK), so there it says nothing of the bank: its step's line does.
	view = { page = "window", kind = "Pick", key = "view", label = L["Start In"], options = { { "list", L["List"] }, { "icons", L["Icons"] } },
		settingsHelp = L["Just for your bags. Your bank remembers its own view. Change it with the view button at the top right of the bank window."] },
	sizeMode = { page = "window", kind = "Pick", key = "sizeMode", label = L["Window Size"], options = { { "auto", L["Fit to Items"] }, { "fixed", L["Scalable"] } },
		-- (2.3.0-beta2) with Auto Width or Auto Height on there is no one max size: the line says where the size is set
		help = function(db)
			if db.sizeMode ~= "auto" then return L["Stays the size you set. Drag the corner to resize it."] end
			if db.autoWidth or db.autoHeight then return L["Fits your items, as set under Width & Height."] end
			return L["Shrinks to fit your items, up to the max size under Width & Height. Dragging the corner sets the max size."]
		end },
	-- (2.3.0-beta2, the maintainer's design for Quick Setup's Auto Size step, settled 5 Dec) Auto Height and Auto Width as
	-- Off and On picture cards, the way Collapsible Tabs is (Settings shows the same two switches as check boxes under
	-- Width & Height); the help line follows the card; greyed with Window Size on Scalable, saying why. Their numbers
	-- (Max Height; Icons Across and Max Width) are Settings' own rows below, beside the cards (Panel:RowBeside).
	autoHeight = { page = "window", kind = "Pick", key = "autoHeight", label = L["Auto Height"],
		options = function(db)
			local off = db.sizeMode ~= "auto"
			local why = off and Panel.AUTO_SIZE_WHY or nil
			return { { false, L["Off"], off = off, why = why }, { true, L["On"], off = off, why = why }, keywords = "auto height grow taller tall scroll fit to items" }
		end,
		help = function(db)
			if db.sizeMode ~= "auto" then return Panel.AUTO_SIZE_WHY end
			if db.autoHeight then return Panel.HeightHelp(Panel.AUTO.heightOn) end
			return Panel.AUTO.heightOff
		end },
	autoWidth = { page = "window", kind = "Pick", key = "autoWidth", label = L["Auto Width"],
		options = function(db)
			local off = db.sizeMode ~= "auto"
			local why = off and Panel.AUTO_SIZE_WHY or nil
			return { { false, L["Off"], off = off, why = why }, { true, L["On"], off = off, why = why }, keywords = "auto width icons across wide fit to items" }
		end,
		help = function(db)
			if db.sizeMode ~= "auto" then return Panel.AUTO_SIZE_WHY end
			return db.autoWidth and Panel.AUTO.widthOn or Panel.AUTO.widthOff
		end },
	-- (2.3.0-beta2) Fit to Items' numbers, written once here: Settings' Width & Height card and Quick Setup's Auto Size step
	-- show them. Max Width and Max Height are greyed while the switch above them is on, Icons Across while Auto Width is
	-- off, each saying why (in Quick Setup, with Window Size on Scalable, all three, the reason in their tooltip: the
	-- cards' line says it). Icons Across is marked for Icons view in Settings (Quick Setup's help line says List view's way).
	iconsAcross = { page = "window", kind = "Step", key = "iconsAcross", label = L["Icons Across"], step = 1, fmt = "%d",
		help = function(db)
			if db.sizeMode == "auto" and not db.autoWidth then return Panel.AUTO.acrossOff end
			-- (2.3.1) at the fewest the window can show, why the minus stops
			if db.sizeMode == "auto" and Panel.AcrossAtLeast() then return Panel.AcrossFloorText() end
		end,
		opts = function(db)
			-- (2.3.1-beta3, Shweep: "icons view is not fitting well here") no tag beside the cards (Settings' Width & Height
			-- since beta3, as in Quick Setup): the List view note under them says it; a search shows the row whole, with it
			local view = (not Panel.wizard and not Panel.beside) and L["Icons view"] or nil
			if db.sizeMode ~= "auto" then return { disabled = true, why = Panel.AUTO_SIZE_WHY, view = view } end
			if not db.autoWidth then return { disabled = true, why = Panel.AUTO.acrossOff, view = view } end
			return { view = view, least = Panel.AcrossLeast() }
		end },
	maxW = { page = "window", kind = "Step", key = "maxW", label = L["Max Width"], step = 20, fmt = "%d",
		help = function(db) if db.sizeMode == "auto" and db.autoWidth then return Panel.AUTO.maxWOff end end,
		opts = function(db)
			if db.sizeMode ~= "auto" then return { disabled = true, why = Panel.AUTO_SIZE_WHY } end
			if db.autoWidth then return { disabled = true, why = Panel.AUTO.maxWOff } end
		end },
	maxH = { page = "window", kind = "Step", key = "maxH", label = L["Max Height"], step = 20, fmt = "%d",
		help = function(db) if db.sizeMode == "auto" and db.autoHeight then return Panel.AUTO.maxHOff end end,
		opts = function(db)
			if db.sizeMode ~= "auto" then return { disabled = true, why = Panel.AUTO_SIZE_WHY } end
			if db.autoHeight then return { disabled = true, why = Panel.AUTO.maxHOff } end
		end },
	-- (2.0.0-beta11) "Currency Drawer Opens to the" ("Opens to the" until then): in Quick Setup no card above it says
	-- what opens (asked whether it should name the drawer, Shweep: "Yes")
	side = { page = "window", kind = "Pick", key = "side", label = L["Currency Drawer Opens to the"], options = { { "left", L["Left"] }, { "right", L["Right"] } },
		help = L["Switches sides when there isn't room."] },
	-- Sections
	-- (2.0.0-beta18, Shweep: "wonder if All was ever the best name?"; of the names offered, "Combined") the choice that
	-- shows everything in one list is Combined, here, on the window's switch and in Global Inventory. It said None
	-- here and All there, beside the All tab. The saved value is still "none".
	grp = { page = "sections", kind = "Pick", key = "grp", label = L["Open with Sections"], options = { { "none", L["Combined"] }, { "type", L["By Section"] }, { "bag", L["By Bag"] }, keywords = "all none" },
		settingsHelp = L["Just for your bags. Your bank remembers its own sections. Change them with the Sections switch at the top of the bank window."] },   -- (2.0.1-beta1, as Start In's)
	-- (2.0.0-beta10, Shweep: "we should refer to it as Reagent Bag Slot, since you can put other things like Soul Bag
	-- in it")
	reagent = { page = "sections", kind = "Pick", key = "reagent", label = L["Reagent Bag Slot (Sections: Combined)"], options = { { "inline", L["Mixed In"] }, { "lane", L["Own Section"] } },
		help = L["When Sections is set to By Section, this slot's items are sorted by type. By Bag shows each bag as a section."] },
	-- (1.7.0-beta2, Shweep) the pins' highlight
	pinnedHighlight = { page = "sections", kind = "Pick", key = "pinnedHighlight", label = L["Highlight Pinned Sections"], options = { { true, L["Highlighted"] }, { false, L["Off"] } },
		-- (2.0.0-beta11, Shweep: "we should explain how to pin a section when you see that in setup, since a new player
		-- will not understand how that works") his sentence; the menu's item is Pin Section
		help = L["A light background in your accent color behind each pinned section. Pin a section by right-clicking it and selecting Pin Section."] },
	-- Sorting & Filters
	sort = { page = "sorting", kind = "Seg", key = "sort", label = L["Open Sorted By"],
		options = { { "quality", L["Rarity"] }, { "name", L["A-Z"] }, { "ilvl", L["iLvl"] }, { "newest", L["New"] }, { "oldest", L["Old"] }, { "off", L["Off"] } },
		help = L["Off keeps items in bag order, where they sit in your bags."] },
	-- Automations
	autoSellJunk = { page = "automation", kind = "Check", key = "autoSellJunk", label = L["Sell Junk Automatically at Vendors"],
		help = L["Sells your grey and junk-marked items whenever you visit a vendor, grey favorites included. You can buy back the last 12."] },
	-- (2.0.0-beta5) The six switches are six pills on one row. A pill's tooltip says the name its row had.
	openAt = { page = "automation", kind = "Toggles", label = L["Open My Bags At"],
		options = function(db)
			local off = not db.replaceBlizzardBags
			local function place(key, label, tip)
				-- (2.0.0-beta28) a greyed pill says why: BagSmith opens at these only when it opens with your bag key
				local grey = (off and key ~= "autoOpenBank") or nil
				return { key = key, label = label, tip = tip, disabled = grey, checked = db[key] and true or false, why = grey and Panel.OPEN_AT_WHY or nil }
			end
			return {
				place("autoOpenVendor", L["Vendors"], L["Auto-Open at Vendors"]),
				place("autoOpenMail", L["Mailbox"], L["Auto-Open at the Mailbox"]),
				place("autoOpenTrade", L["Trading"], L["Auto-Open When Trading"]),
				place("autoOpenAH", L["Auction House"], L["Auto-Open at the Auction House"]),
				place("autoOpenBank", L["Bank"], L["Auto-Open at the Bank"]),
				place("autoOpenGuildBank", L["Guild Bank"], L["Auto-Open at the Guild Bank"]),
			}
		end,
		help = L["BagSmith opens your bags when you visit these, and closes them when you leave."] },
	-- (2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup (Skip DE Helper in quick setup if you don't
	-- have enchanting)"; and Soul Shards to Keep for a warlock) Quick Setup's Helpers step shows these three, so they are
	-- written once here, with the names and help they had. (What each helper does is the step's own line, as the pages'
	-- opening lines say it in Settings: a row reads the same in both, as the brief for Quick Setup asks.)
	makeRoom = { page = "loothelper", kind = "Check", key = "makeRoom", label = L["Show Loot Helper When Loot Won't Fit"] },
	deEnabled = { page = "dehelper", kind = "Check", key = "deEnabled", label = L["Disenchant Helper"],
		help = L["Adds the Disenchant Helper button by the Gear Sets shield. /bs de and its keybinding open it too."] },
	shardKeep = { page = "automation", kind = "Step", key = "shardKeep", label = L["Soul Shards to Keep"], step = 1, fmt = "%d",
		help = L["|cff8788eeWarlocks|r only."],
		info = { title = L["Soul Shards to Keep"],
			lines = { L["Soul Shards are only cleared when you click Clear Shards (on their section in your bags) or use the Loot Helper, and you always keep this many. Shards in your soul bag count toward it and are never cleared."] } } },
}
local function rowParts(r, db)
	local options, help = r.options, r.help
	if type(options) == "function" then options = options(db) end
	if type(help) == "function" then help = help(db) end
	return options, help
end
function Panel:Row(id)
	local r = Panel.ROWS[id]
	local options, help = rowParts(r, ns.db)
	if r.settingsHelp and not self.wizard then help = r.settingsHelp end   -- (2.0.1-beta1) Settings' own line (Start In, Open with Sections)
	-- (2.0.0-beta31) a row with an icon of its own: the icon before its name (Hide Tabs in Travel Mode's signpost)
	local label = r.icon and (Panel.IconText(r.icon, 16) .. " " .. r.label) or r.label
	if r.kind == "Pick" then return self:Pick(r.key, label, options, help, r.extra) end
	if r.kind == "Seg" then return self:Seg(r.key, r.label, options, help) end
	local opts = r.opts
	if type(opts) == "function" then opts = opts(ns.db) end   -- (2.0.1-beta1) as the settings stand (Prevent Accidental Clicks)
	if r.kind == "Check" then return self:Check(r.key, r.label, help, opts) end
	if r.kind == "Toggles" then return self:Toggles(r.label, options, help) end
	if r.kind == "Step" then return self:Step(r.key, r.label, r.step, r.fmt, help, r.info, opts) end   -- (2.0.0-beta35; 2.3.0-beta2: opts as the settings stand)
end
-- (2.3.0-beta2, the maintainer's design for Quick Setup's Auto Size step, settled 5 Dec: "perfect") A row of picture
-- cards with number rows beside them: the cards at the left, narrower (Panel.BESIDE_CARD_W), a soft vertical rule as
-- Panel:Beside draws, then Settings' own number rows (Panel.ROWS, kind Step) in the room to the cards' right, centered on
-- their height, with no hairlines between them; the row's help line runs under it all. While searching, one under the
-- other.
Panel.BESIDE_CARD_W = 120
function Panel:RowBeside(id, side)
	if self.filter then self:Row(id); for _, sid in ipairs(side) do self:Row(sid) end return end
	local c = self.card
	local x0, w0, y0 = rowX, rowW, self.y
	self.pickMaxW = Panel.BESIDE_CARD_W
	local ok, err = pcall(self.Row, self, id)
	self.pickMaxW = nil
	if not ok then error(err, 0) end
	local pick = self.pools.pick[self.counts.pick]
	local rows = c and c.rows or 0
	if not (pick and pick.cardsW) or pick.compact then
		for _, sid in ipairs(side) do self:Row(sid) end
		return
	end
	local top, ch = pick.cardsTop, pick.cardsH
	local gap = Panel.BESIDE_GAP
	local from = self.counts.step or 0
	local yEnd = self.y
	rowX, rowW = x0 + pick.cardsW + gap, w0 - pick.cardsW - gap
	self.y = y0 + top
	-- (2.3.1-beta3) Panel.beside while the numbers are drawn beside cards: a row there leaves off what has no room
	-- (Icons Across's "Icons view" tag: his "icons view is not fitting well here")
	Panel.beside = true
	local ok2, err2 = pcall(function() for _, sid in ipairs(side) do if c then c.rows = 0 end; self:Row(sid) end end)
	Panel.beside = nil
	local h = self.y - (y0 + top)
	rowX, rowW = x0, w0
	if not ok2 then error(err2, 0) end
	-- centered on the cards (each number row is moved down to it)
	local off = math.max(0, math.floor((ch - h) / 2))
	for i = from + 1, self.counts.step or 0 do
		local w = self.pools.step[i]
		w:ClearAllPoints(); w:SetPoint("TOPLEFT", self.frame.child, "TOPLEFT", w.rowX, -(w.rowY + off))
		w.rowY = w.rowY + off
	end
	-- taller than the cards: the help line goes down under them
	local over = math.max(0, (off + h) - ch)
	if over > 0 then
		if pick.help:IsShown() then pick.help:ClearAllPoints(); pick.help:SetPoint("TOPLEFT", 2, -(top + ch + 6 + over)) end   -- (as Panel:Pick places it)
		pick:SetHeight(pick:GetHeight() + over)
	end
	self.y = yEnd + over
	if c then c.rows = rows + #side end
	-- the rule, down the middle of the gap, 6 in from the top and the foot of the cards
	local pool = self.pools.vrule
	self.counts.vrule = (self.counts.vrule or 0) + 1
	local t = pool[self.counts.vrule]
	if not t then t = self.frame.child:CreateTexture(nil, "BACKGROUND", nil, 2); t:SetTexture("Interface\\Buttons\\WHITE8X8"); pool[self.counts.vrule] = t end
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", self.frame.child, "TOPLEFT", x0 + pick.cardsW + math.floor(gap / 2), -(y0 + top + 6))
	t:SetSize(1, math.max(1, math.max(ch, off + h) - 12))
	local r, g, b = Skins:Color("line")
	t:SetVertexColor(r, g, b, 0.45)
	t:Show()
end
-- What a row is set to right now, in the words of its own choices: "Modern", "By Section". (Quick Setup's Your Setup
-- column.) nil for a row that is not a choice among named options.
function Panel.RowValue(id)
	local r = Panel.ROWS[id]
	if not (r and (r.kind == "Pick" or r.kind == "Seg")) then return nil end
	local options = rowParts(r, ns.db)
	local current = pickCurrent(r.key)
	-- (2.0.0-beta16) a choice that is greyed out right now is not said: Tab Position while the tabs are hidden
	for _, o in ipairs(options) do if o[1] == current then return (not o.off) and o[2] or nil end end
	return nil
end
-- The page a row lives on, by its name in the list ("Style").
function Panel.RowPage(id)
	local r = Panel.ROWS[id]
	for _, pg in ipairs(PAGES) do if r and pg[1] == r.page then return pg[2] end end
	return nil
end
-- Reset to Defaults, with its question: Settings > Advanced and Quick Setup's first page ask it in the same words.
function Panel.ResetToDefaults(btn)
	-- Reset exactly the profile named in the question, whatever is active by then.
	local target = ns.profileName
	ns.Confirm(btn, L["Reset the \"%s\" profile to defaults?\nThis cannot be undone."]:format(target), function()
		local ok, err = ns.Profiles:Reset(target)
		if ok == false then ns:Print(err) end
	end)
end

local pages = {}

-- (2.0.0-beta8) Redone to the settled pattern: which profile this character uses, making one, and the list of them
-- all on a plain card (beta7 feedback of 1.8, Shweep: choosing and managing profiles is what this page is for); what
-- characters share, and profile codes, in folded cards. (It had four headed cards: Profile: <name>, All Profiles,
-- Shared Between Characters, Profile Codes.)
pages.profile = function(self, db)
	self:Text(L["A profile is a saved set of settings. Every character uses Default unless you pick another."])
	self:Card(L["Profile: %s"]:format(ns.profileName), { "Profile", "All Profiles" })   -- (the headings it took over: links to them land here)
	self:Text(L["This character uses: %s"]:format(ns.profileName))
	self:Edit(L["Create Profile"], function(name) local ok, err = ns.Profiles:Use(name); if not ok then ns:Print(err) end end)
	-- While searching, a card is a heading: the list keeps the heading it had
	if self.filter then self:Head(L["All Profiles"]) end
	self:Text(L["Assign gives this character that profile's settings. Copy brings another profile's settings into the one this character uses. Deleting a profile moves anyone using it back to Default."])
	self:Profiles()
	self:Caption(L["More"])
	-- (1.8.0-beta7, Shweep) what every character using this profile shares; unchecked, each keeps its own
	local shared, parts = 0, #ns.PROFILE_PARTS
	for _, part in ipairs(ns.PROFILE_PARTS) do if db["share" .. part.key] then shared = shared + 1 end end
	self:More(L["Shared Between Characters"], (shared == parts and L["Everything shared"]) or (shared == 0 and L["Nothing shared"]) or L["%d of %d shared"]:format(shared, parts), function()   -- (beta7 feedback, Shweep: plainer)
		self:Text(L["Characters on this profile share everything checked below. Uncheck something to let each character keep its own."])
		for _, part in ipairs(ns.PROFILE_PARTS) do self:Check("share" .. part.key, part.label, part.help) end
	end)
	self:More(L["Profile Codes"], L["Share yours, or import one"], function()   -- (1.8.0-beta8, Shweep) was "Share", too close to "Shared Between Characters"
		self:Text(L["A profile code holds all of a profile's settings, including saved tabs. Share yours, or import one to add it as a new profile."])
		self:Button(L["Share This Profile"], function() ns.ShareWindow("share") end, 160)
		self:Button(L["Import Profile"], function() ns.ShareWindow("import") end, 160)
	end)
end

-- Addon Sources (1.10.0-beta9; Shweep: "this needs more consistency and a scalable plan"). What BagSmith does with
-- other addons, in cards that are all built the same way:
--   * an ADDON card for an addon that knows something only it knows (ItemTree): the heading is its name, with its
--     state at the right end of the heading's line; one sentence on what it knows; then one row per thing BagSmith
--     does with it. A row is named by the job, in the same words on every card, and switches one thing only.
--   * a JOB card where several addons can supply the same thing (Auction Prices; Gear Upgrades, 2.2.0-beta1): the heading is the job, the state
--     says which addon is in use, the choice is a list (it stays one row however many there are), and a "Works with"
--     line names them all from AH.SOURCES. A new price addon needs no change here.
-- An addon you don't have shows its heading, state and sentence only. Cards are in A to Z order by heading.
-- A new row never changes what a player already has.
pages.addons = function(self, db)
	self:Text(L["BagSmith works with these addons when you have them. None are required."])   -- (beta10, Shweep's words)
	-- Auction Prices: a job card
	do
		local AH = ns.AH
		local using = AH:SourceName()
		local names, choices = {}, { { key = "auto", label = L["Automatic"] } }
		for _, k in ipairs(AH.ORDER) do
			local has = AH:Installed(k)
			local src = AH.SOURCES[k]
			-- (2.0.0-beta31) a source another addon added is listed while it answers; "Works with" names BagSmith's own
			if not src.addon then names[#names + 1] = ("%s (%s)"):format(src.name, has and L["installed"] or L["not installed"]) end
			if not src.addon or has then
				choices[#choices + 1] = { key = k, label = has and src.name or L["%s (not installed)"]:format(src.name), disabled = not has or nil }
			end
		end
		-- (2.0.0-beta8) each card is a folded card whose line is the state its heading carried; while searching it is
		-- that heading again, state and all
		local state = using and L["Using %s"]:format(using) or L["No price addon installed"]
		self:More(L["Auction Prices"], state, function()
			-- (2.3.0-beta1, the plain-words pass, batch 7 #1 and audit #21)
			self:Text(L["Used for the AH Price column, section headers, item tooltips and both helpers."])
			if using then
				local help = L["Automatic uses the first one you have, in the order listed."]
				local picked = db.priceSource ~= "auto" and AH.SOURCES[db.priceSource]
				if picked and not AH:Installed(db.priceSource) then help = help .. " " .. L["%s isn't installed, so BagSmith uses %s."]:format(picked.name, using) end
				self:Dropdown("priceSource", L["Auction Price Source"], choices, help)
				-- (2.0.0-beta31, Shweep: "let them pick as a secondary choice if TSM is selected or the default - preselect
				-- Market Value by default") while TradeSkillMaster is the source in use, picked or by Automatic
				if AH:Source() == "tsm" then
					local tsm = {}
					for _, o in ipairs(AH.TSM_PRICES) do tsm[#tsm + 1] = { key = o.key, label = o.label } end
					self:Dropdown("tsmPrice", L["TSM Price"], tsm, L["Which of TradeSkillMaster's prices BagSmith uses."])
				end
			end
			self:Text(L["Works with: %s"]:format(table.concat(names, ", ")))
		end, nil, { noIcon = true, state = state, stateOn = using and true or false })
	end
	-- Gear Upgrades: a job card (2.2.0-beta1, Shweep: "let's expand this to be same as AH prices where we ask which is
	-- your main one - so need to reuse the same interface there with dropdown etc. follow the same logical pattern").
	-- It was Pawn's addon card; Pawn is now one of the upgrade addons listed here, from ns.Pawn.SOURCES (Core/Pawn.lua),
	-- and the hold-back switches keep their keys and what each player set.
	do
		local P = ns.Pawn
		local using = P:SourceName()
		local active = P:Active()
		local names, choices = {}, { { key = "auto", label = L["Automatic"] } }
		for _, k in ipairs(P.ORDER) do
			local has = P:Installed(k)
			local src = P.SOURCES[k]
			-- one another addon added is listed while it answers; "Works with" names BagSmith's own
			if not src.addon then names[#names + 1] = ("%s (%s)"):format(src.name, has and L["installed"] or L["not installed"]) end
			if not src.addon or has then
				choices[#choices + 1] = { key = k, label = has and src.name or L["%s (not installed)"]:format(src.name), disabled = not has or nil }
			end
		end
		local state = (not using and L["No upgrade addon installed"]) or (active and L["Using %s"]:format(using)) or L["Using %s, arrows off"]:format(using)
		self:More(L["Gear Upgrades"], state, function()
			-- (2.3.0-beta1, the plain-words pass, audit #21)
			self:Text(L["Used for the upgrade arrow on your icons, the Upgrade column in List view and both helpers."])
			if using then
				local help = L["Automatic uses the first one you have with its bag arrows on, in the order listed."]
				local picked = db.upgradeSource ~= "auto" and P.SOURCES[db.upgradeSource]
				if picked and not P:Installed(db.upgradeSource) then help = help .. " " .. L["%s isn't installed, so BagSmith uses %s."]:format(picked.name, using) end
				self:Dropdown("upgradeSource", L["Upgrade Source"], choices, help)
				if not active then self:Text(P.SOURCES[P:Source()].offText) end
				-- (2.3.0-beta1, the plain-words pass, audit #20)
				self:Check("makeRoomHoldPawn", L["Hold Back in the Loot Helper"], L["Won't suggest an item any of your upgrade addons says is an upgrade."])
				-- (2.3.0-beta1, the plain-words pass, audit #20)
				self:Check("deHoldPawn", L["Hold Back in the Disenchant Helper"], L["Holds back gear any of your upgrade addons says is an upgrade."])
			end
			self:Text(L["Works with: %s"]:format(table.concat(names, ", ")))
		end, { "Pawn" }, { noIcon = true, state = state, stateOn = active and true or false })   -- (a link to "Pawn" opens it)
	end
	-- ItemTree: an addon card
	do
		local IT = ns.ItemTree
		local installed = IT and IT:Installed()
		local state = installed and L["Installed"] or L["Not installed"]
		self:More("ItemTree", state, function()
			self:Text(L["Knows what your items are for on this character."])
			if installed then
				self:Check("useItemTree", L["Section and Filter Rules"], L["Adds rules such as Used by My Professions and Needed for a Quest."])
				-- (1.10.0-beta14, the re-audit's R5 and R6; Shweep: "both are fine") what "hold back" covers, said where the
				-- switches are: items ItemTree hasn't answered about, the two exceptions, and Clear Soul Shards, which is the
				-- player's own action with its own count to keep and doesn't ask ItemTree
				-- (2.3.0-beta1, the plain-words pass, audit #20)
				self:Check("makeRoomHoldItemTree", L["Hold Back in the Loot Helper"], L["Won't suggest an item ItemTree says to keep, or one BagSmith hasn't heard back about yet. Your junk can still be suggested, and Clear Soul Shards doesn't ask ItemTree."])
				-- (2.3.0-beta1, the plain-words pass, audit #20)
				self:Check("deHoldItemTree", L["Hold Back in the Disenchant Helper"], L["Holds back gear ItemTree says to keep, or gear BagSmith hasn't heard back about yet. Gear it keeps for its dust can still be disenchanted."])
			end
		end, nil, { noIcon = true, state = state, stateOn = installed and true or false })
	end

end

-- General: how BagSmith opens, which of Blizzard's windows it stands in for, and its notices.
-- (2.0.0-beta8) Redone to the settled pattern: how BagSmith opens on a plain card, and its other three cards folded,
-- each under the name it had. Every setting keeps its key, name and help. (It had four headed cards: Opening
-- BagSmith, Tooltips, Blizzard's Interface, Notices.)
-- (2.8.0-beta1) The language BagSmith's own words are in (Core/Locale.lua), one choice for every character. There
-- while there is more than English to choose from. First on the page, so that someone who can't read the rest finds it.
-- It takes a reload, which a prompt offers as soon as a choice is made (Panel:AskLanguageReload), and after "Later" the
-- callout under it.
function Panel:LanguageRow()
	local Lo = ns.Locale
	local list = Lo and Lo:Choices() or {}
	if #list == 0 then return end
	local choices = {}
	for i, c in ipairs(list) do choices[i] = { key = c[1], label = c[2] } end
	local help = L["Item names and the game's own words stay in the game's language."]
	local own = Lo.byCode[Lo.game] or Lo.byCode[Lo.BORROWS[Lo.game] or ""]
	if own and own.draft then
		help = help .. " " .. L["There's a draft in your game's language. Nobody who speaks it has read it through yet, so BagSmith only uses it if you pick it."]
	elseif not own and Lo.game ~= "enUS" and Lo.game ~= "enGB" then
		help = help .. " " .. L["BagSmith isn't in your game's language yet, so it's in English."]
	end
	self:Card(L["Language"])
	self:Dropdown("language", L["Language"], choices, help, { get = function() return Lo:Chosen() or "" end,
		set = function(code) if Lo:Choose(code) then self:Refresh(); self:AskLanguageReload() end end })
	if Lo:NeedsReload() and not self.filter then
		self:MiniNote(L["Reload to change the language"], L["BagSmith reads its words as it loads, so your choice shows after a reload."])
		self:Button(L["Reload Interface"], reloadInterface)
	end
end
-- (2.8.0-beta3, Shweep: "I like a reload prompt showing up") Asked right after a language is picked. Back to the one in
-- use, there is nothing to ask, and a question still open goes. In a fight the choice is kept and chat says when.
function Panel:AskLanguageReload()
	local open = ns.Popups.confirm
	if open and open.language and open:IsShown() then open:Hide() end
	if not ns.Locale:NeedsReload() then return end
	if InCombatLockdown() then ns:Print(L["You can reload the interface once combat ends."]) return end
	ns.Confirm(self.frame, L["Reload the interface now to change BagSmith's language?"], reloadInterface, nil,
		{ yes = L["Reload Now"], no = L["Later"], startYes = true, over = true })
	ns.Popups.confirm.language = true
end
pages.general = function(self, db)
	self:Text(L["How BagSmith opens, what it adds to tooltips, and what it tells you."])
	self:LanguageRow()
	self:Card(L["Opening BagSmith"])
	-- (1.10.1-beta1, Shweep) the name and its help say the player's own bag key, not always B (KeyBinds.lua)
	local bagLabel, bagHelp = ns.KeyBinds:BagKeyWords()
	self:Check("replaceBlizzardBags", bagLabel, bagHelp)
	-- (1.11.0-beta2) 1.10.1's Auto-Close Bags I Opened moved to Automations, as the When I Leave choice of the
	-- Auto-Open and Auto-Close card
	self:Row("minimap")   -- (2.0.0-beta9) written once, in Panel.ROWS: Quick Setup shows it too
	self:Check("minimapFade", L["Fade Minimap Button"], L["The button only appears when you point at the minimap."], { info = true })
	self:Caption(L["More"])
	-- (1.10.0-beta9) auction prices, ItemTree and Pawn have a page of their own: Addon Sources (pages.addons)
	-- (1.6.0) tips on BagSmith's own controls
	local tips = (db.tipInventory and 1 or 0) + (db.tipAHPrice and 1 or 0) + (db.helpTips and 1 or 0)
	self:More(L["Tooltips"], (tips == 3 and L["All three on"]) or (tips == 0 and L["All off"]) or L["%d of 3 on"]:format(tips), function()   -- (1.9.0-beta2, Shweep) was "Tips"
		-- (1.9.0-beta1, Shweep)
		self:Check("tipInventory", L["Show Inventory in Item Tooltips"], L["Any item's tooltip lists how many your characters on this realm have, in their bags, bank and gear, with the total."])
		-- (1.9.0-beta2, Shweep)
		-- (2.3.0-beta1, the plain-words pass, batch 7 #2)
		self:Check("tipAHPrice", L["Show AH Price in Item Tooltips"], L["Your items' tooltips show what one sells for at the auction house, and how old that price is. Needs Auctionator, Blackthornes Tradeskills or TradeSkillMaster."])
		-- (1.9.0-beta2, Shweep) "Show Help Tooltips" (was "Show Help Tips"), last in its card
		self:Check("helpTips", L["Show Help Tooltips"], L["Explains BagSmith's buttons, columns and marks when you point at them. Item tooltips always show."])
	end)
	local canBank = ns.Bank and ns.Bank.supported
	local bar = db.hideBlizzBagBar and L["bag bar hidden"] or L["bag bar shown"]
	self:More(L["Blizzard's Interface"], canBank and ns.Facts(db.replaceBank and L["Bank window replaced"] or L["Blizzard's bank window"], bar) or ns.Capital(bar), function()
		if canBank then
			self:Check("replaceBank", L["Replace the Bank Window"], L["Opens your bank in a BagSmith window instead of Blizzard's."])
		else
			self:Text(L["This game version can't replace the bank window. Your bank opens in Blizzard's window, and you can still see it on BagSmith's Bank tab."])
		end
		-- (2.3.0-beta1, the plain-words pass, batch 7 #3)
		self:Check("hideBlizzBagBar", L["Hide Blizzard's Bag Bar"], L["Hides the game's row of bag buttons. BagSmith's own bag bar, from the button at the bottom right of your bags, does the same job."])
		-- (2.6.1-beta1, Shweep: "Rather be up there for everyone all the time, but a setting is fine") the title row's
		-- button for Blizzard's bags: there unless this is on. (2.6.1-beta2, Shweep: "the setting description is hard to
		-- understand for this") Its help names the button and where it is, and leaves what it does to the button's own tip.
		self:Check("hideBlizzBagsBtn", L["Hide the Blizzard's Bags Button"], L["Hides the 'Blizzard's Bags' button at the top right of your bags."])
	end)
	self:More(L["Notices"], ns.Facts(db.quiet and L["Login message off"] or L["Login message on"], db.whatsNew and L["What's New on"] or L["What's New off"]), function()
		self:Check("quiet", L["Hide the Login Message"], L["Stops BagSmith's hello in chat when you log in."])
		self:Check("whatsNew", L["Show What's New After Updates"], L["After a big update, shows what's new the first time you open your bags. The What's New button shows it anytime."])
	end)
end

-- (2.0.0-beta1) Style, redone to the settled pattern: the two choices that change the whole look as picture cards on a
-- plain card, the accent's help behind an (i), and the rest in three folded cards. Every setting keeps its key, name
-- and help; only where it sits changes. (It had four headed cards: Skin, Colors, Size, Layout.)
local function fontLabel(db)
	local choices = ns.Fonts and ns.Fonts:Choices() or {}
	for _, c in ipairs(choices) do if c.key == (db.fontName or "") then return c.label end end
	return L["Default Font"]
end
local function pct(v) return math.floor((tonumber(v) or 1) * 100 + 0.5) end
pages.look = function(self, db)
	self:Text(L["The look of your bags, bank and helpers."])
	self:Card(L["Skin"], { "Colors", "Layout" })   -- (the headings it took over: links to them land here)
	self:Row("skin")   -- (2.0.0-beta9) this page's rows that Quick Setup shows too are written once, in Panel.ROWS
	-- (2.3.0-beta1, the plain-words pass, batch 3 #1)
	self:Color("accent", L["Accent Color"], L["Used for highlights, selected buttons and section titles."], { info = true })
	-- two stored switches (splitView, compactCategories) behind one choice, like When the Main Window Opens
	local layout = Panel.IconLayout()
	self:Row("iconLayout")
	-- (2.0.0-beta18, Shweep: "Not sure where Show Empty Slots could go") under the layout: both are how Icons view lays out
	-- your bags. It was on Icons View Extras with Full-Width Recent and Full-Width Pinned, which went to the sections
	-- they act on (Dynamic Sections and Sections), so that card is gone.
	self:Check("emptySlots", L["Show Empty Slots"], L["Shows your free bag spaces as empty squares in Icons view, when Sections is set to Combined or By Bag."], { view = L["Icons view"] })
	-- (2.1.0-beta1, a player's suggestion on Discord; Shweep: "the top left icon doing cleanup should become built in no
	-- setting and hiding the cleanup icon should be a setting - default false", here on Style, "style works"; its help
	-- leads with the right-click, his "you can always right click the..." "I was saying to prepend with that")
	self:Check("hideCleanBtn", L["Hide the Clean Up Button"], L["You can always right-click the bag icon at the top left to clean up. Hiding the button gives the search box more room."],
		-- (2.3.0-beta1, the plain-words pass, batch 3 #2 and audit #17)
		{ more = L["The button's right-click menu goes too. Each bag's own options are still on that bag's window and its By Bag heading."] })
	-- (2.2.0-beta1, a player on Reddit asking to hide the three buttons at the bottom right; Shweep: "just bags overall and
	-- bag bar button as another setting") beside Hide the Clean Up Button, in its words
	-- (2.3.0-beta1, the plain-words pass, batch 3 #3 and audit #6)
	self:Check("hideSlotCounts", L["Hide the Free Slot Counts"], L["Hides the free slot counts at the bottom right of your bags and bank, the reagent bag slot's too. Those counts also open each bag in its own window, which you can still do from the bag bar."])
	self:Check("hideBagBarBtn", L["Hide the Bag Bar Button"], L["Hides the button at the bottom right that shows your bags, and closes the bag bar with it."])
	self:Caption(L["More"])
	-- (2.0.0-beta18, Shweep: "moving the new settings for Tabs ... to the primary setting page for Tabs and put it at top of
	-- that page as the primary settings") The Tabs card is gone from here: Tab Type, Tab Position and Bottom Tab
	-- Placement lead Settings > Tabs (pages.sheets). Since No Tabs, Tab Type decides whether the tabs exist at all.
	-- (2.0.0-beta18, Shweep: "Size and Text, could we improve that name?"; of three offered, "#3 and can use an ampersand")
	self:More(L["Scale, Text Size & Font"], L["Scale %d%%, text %d%%, %s"]:format(pct(db.scale), pct(db.textScale), fontLabel(db)), function()
		self:Step("scale", L["Scale"], 0.05, "%d%%", L["The size of your bags, bank and helpers. Settings keeps its own size."])
		-- (1.8.0, Shweep's plan of 10 Nov) the item windows' text: bags, bank, bag windows, the Loot and Disenchant Helpers
		-- (1.9.0-beta9, Shweep: "just want it to be clear what each is for") Item Text Size (was Text Size)
		-- (2.3.0-beta1, the plain-words pass, batch 3 #4)
		self:Step("textScale", L["Item Text Size"], 0.1, "%d%%", L["The size of item names, columns and headings in your bags, bank, bag windows and both helpers."])
		-- (1.9.0-beta8, Shweep) the footer on its own: gold, pinned currencies and the bag counts
		-- (2.3.0-beta1, the plain-words pass, batch 3 #5)
		self:Step("footerTextScale", L["Footer Text Size"], 0.1, "%d%%", L["The size of the text along the bottom of your bags and bank: your gold, pinned currencies and free slots."])
		local choices = ns.Fonts and ns.Fonts:Choices() or { { key = "", label = L["Default Font"] } }
		for _, c in ipairs(choices) do c.path = ns.Fonts and ns.Fonts:PathOf(c.key) end
		-- (1.9.0-beta19) the buttons along the top, the tabs and the character picker too, at their own size
		-- (2.3.0-beta1, the plain-words pass, batch 3 #6)
		self:Dropdown("fontName", L["Font"], choices, L["The font for your item text and the buttons along the top of your bags. Pick BagSmith's own, the game's, or one shared by another addon."])
	end, { "Size and Text", "Size" }, { noIcon = true, keywords = "size and text" })
	-- (2.0.0-beta18, Shweep) List View Rows went to Settings > Columns ("I think we could move this to Settings >
	-- Columns"), the List view page
end

-- Item Icons (1.5.0): everything about an item's picture, in either view, and what's drawn on it (marks).
-- (2.0.0-beta5) Redone to the settled pattern, as Style and Windows were in beta1: the two choices most players change,
-- Rarity Borders and Icon Border Weight, as picture cards on a plain card, and the rest in four folded cards that each
-- say in a line what they hold. Every setting keeps its key, name and help; only where it sits changes. (It had four
-- headed cards: Appearance, Marks, Special Bag Slot Indicators, Icon Corners.)
-- (2.0.0-beta6, Shweep on beta5: "can quest items also be a skeleton under rarity borders?") Gold Frame for Quest
-- Items, which beta5 had moved into Marks as a switch, is back on the plain card it came from, right under Rarity
-- Borders, as picture cards: the same key, true or false as before.
pages.icons = function(self, db)
	-- (2.0.0-beta7, Shweep: "we use the term borders and frames interchangeably - let's use the word frame") The edge
	-- around an item icon is a frame wherever a player reads: this line, the two rows' names, and their help. The saved
	-- keys stay border and borderWeight, so nothing saved changes. A search for border still finds them (matches).
	-- (2.3.0-beta4, Shweep: "Item Icons needs to become multiple sections w/ some goals. Icon Size is important to stand
	-- out as it's the primary setting. Rarity, Gold Frame for Quest Items ..., Junk Dimming and Unsable Items all kinda go
	-- together and even would be awesome above the fold.. Frame Weight is kinda secondary to them, but important all the
	-- same.. Ilvl kinda goes w/ corners... Special Bag Indicators dedicatea"; "to clarify I was speaking of sub-seting
	-- areas under Itrem Icons"; of the drawing, "what you shared originally was fine I guess for the entire page even tho
	-- it breaks rule and goes below fold"; "not sure about icon size preview tho, just a picker is fine I think") Item
	-- Icons: Icon Size first, on a card of its own; At a Glance, what tells items apart, open; Icon Frame Weight after a
	-- line. Corners & Marks and Special Bags are its sub-pages (PAGES). Links and searches that name the cards that were
	-- here land where they went: At a Glance takes Frames, Appearance, Junk & Unusable Items and Icon Size & Dimming
	-- (headAlso); Panel.MOVED sends Marks, Icon Corners and Special Bag Slot Indicators to the sub-pages.
	self:Text(L["How your item icons look, and what they tell you."])
	self:Card(L["Icon Size"])   -- (its old card's names, Size and Dimming and Icon Size & Dimming, land on At a Glance, as since 2.3.0-beta3 they land where the junk and unusable rows are)
	self:Row("iconSize")   -- (2.3.0-beta6) written once in Panel.ROWS: Quick Setup's Item Icons step shows it too
	-- At a Glance: rarity, quest items, junk and unusable items; Icon Frame Weight after a line
	-- (2.3.0-beta4) Its search words are only the old headings' names that no row of it carries: a search that matches a
	-- heading shows every row under it, so "dim junk" or "unusable" shows just that row, and "appearance" or "size and
	-- dimming", the names these rows had, shows them all.
	self:HeadAlso(L["At a Glance"], { noIcon = true, keywords = "appearance size and dimming" },
		{ "Frames", "Appearance", "Junk & Unusable Items", "Icon Size & Dimming", "Size and Dimming" })
	self:Groups()
	self:Row("border")       -- (2.0.0-beta9) written once, in Panel.ROWS: Quick Setup shows these too
	self:Row("questFrame")
	self:Row("dimJunk")      -- (2.3.0-beta2) four cards, Off and the three looks
	self:RowBeside("unusableOverlay", { "unusableOverlayOpacity" })
	self:GroupLine()
	self:Row("borderWeight")
end
-- (2.3.0-beta4) Item Icons' sub-page: what shows on an icon's corners, and the marks that go there (Item Level, the green
-- dot). Icon Corners keeps its own heading; Marks keeps its name, so a link to either lands here (Panel.MOVED).
pages.iconcorners = function(self, db)
	self:Text(L["What shows on your icons' corners, and the marks that go there."])
	self:IconCorners()
	self:Head(L["Marks"], { noIcon = true, keywords = "item level ilvl green dot new" })
	self:Check("newdot", L["Green Dot on New Items"], L["Marks new items with a green dot until you point at them."])
	if db.newdot then
		self:Indented(function()
			self:Check("newdotClearRecent", L["Clear Recent Also Clears Green Dots"], L["Clearing your Recent Items also removes the green dots."])
		end)
	end
	self:Check("iconItemLevel", L["Item Level (ilvl)"], L["Shows the item level on weapons and armor in Icons view. Choose its corner under Icon Corners."], { view = L["Icons view"] })
	-- (2.3.0-beta1, the plain-words pass, batch 4 #7)
	self:Indented(function() self:Color("iconItemLevelColor", L["Item Level Color"], L["The color of the item level."]) end)
end
-- (2.3.0-beta4) Item Icons' sub-page: special bags' slot indicators, one kind at a time
pages.specialbags = function(self, db)
	self:Text(L["Tell your special bags' slots apart: an inner glow, or the slot's frame in a color of your choice."])
	-- (1.8.0-beta5) Special bags: an inner glow per kind of bag, each off until turned on, in a color of your choice
	-- (beta7 feedback, Shweep) "Special Bag Slot Indicators"; it was "Special Bags"
	-- (beta5 feedback, Shweep) each kind's options sit under it and name it: its items too (on by default), its color
	local kinds = ns:BagKindsSorted()   -- (beta7 feedback, Shweep) alphabetical
	local function kindRows(k)
		local name = ns:BagKindName(k.key)
		local lower = ns.Small(name)
		-- (beta9, Shweep) an indicator, as a soft inner glow or as the slot's frame color; "indicator", not "mark" (Marks
		-- is the green dot and item level, and Mark as Junk)
		self:Check("glow_" .. k.key, L["%s Indicator"]:format(name), L["Shows which slots are in your %s, so you can tell them apart at a glance."]:format(lower))
		if db["glow_" .. k.key] then
			self:Indented(function()
				-- (beta10 feedback, Shweep) empty and filled slots each choose
				-- (2.0.0-beta5) as picture cards: a slot with a soft glow inside it, with its frame in color, or plain
				local CHOICES = { { "glow", L["Inner Glow"] }, { "frame", L["Frame Color"] }, { "off", L["Off"] } }
				self:Pick("glowEmpty_" .. k.key, L["Empty %s Slots"]:format(name), CHOICES)
				self:Pick("glowFilled_" .. k.key, L["Filled %s Slots"]:format(name), CHOICES, L["Frame Color shows this color instead of the item's rarity color."])
				-- (2.3.0-beta1, the plain-words pass, batch 4 #7)
				self:Color("glowColor_" .. k.key, L["%s Indicator Color"]:format(name), L["The indicator's color in your %s."]:format(lower))
				self:Step("glowAlpha_" .. k.key, L["%s Indicator Opacity"]:format(name), 0.05, "%d%%", L["How strong the indicator is in your %s."]:format(lower))
			end)
		end
	end
	self:Card(L["Special Bag Slot Indicators"], { "Special Bags" })
	-- (1.11.0-beta3, Shweep: "where you select which Special Bag to edit first (dropdown maybe?) and then the settings
	-- show up for it") One kind at a time: a Special Bag list, each kind marked when its indicator is on, and under it
	-- that kind's own settings. Twelve switches in a column became one list. A search still looks through every kind.
	if self.filter then
		for _, k in ipairs(kinds) do kindRows(k) end
	else
		local picked = self:PickedBagKind(kinds, db)
		local choices = {}
		for _, k in ipairs(kinds) do
			choices[#choices + 1] = { key = k.key, label = db["glow_" .. k.key] and L["%s (On)"]:format(ns:BagKindName(k.key)) or ns:BagKindName(k.key) }
		end
		self:Dropdown("bagKindPick", L["Special Bag"], choices, L["Choose a kind of bag, then set up its indicator below."],
			{ get = function() return picked end, set = function(v) self.bagKind = v; self:Refresh() end })
		for _, k in ipairs(kinds) do if k.key == picked then kindRows(k) end end
	end
end

-- (2.0.0-beta5) Automations, redone to the settled pattern (Shweep on the mockup, 26 Nov: "Toggles look great"): what
-- most players set on a plain card, with the six places BagSmith opens the bags at as a row of round toggles, and the
-- rest in folded cards. Every setting keeps its key and what it saves, and every help text is still there:
-- showing, behind an (i), or in a pill's tooltip. (It had six headed cards: Bag Cleanup, Vendors, Clear Soul Shards,
-- Auto-Open and Auto-Close, Auto Travel Mode, Prompts. That order was 1.9.1-beta4's, Shweep: "move BagScleanup, Vendors
-- and Warlock to be first 3 followed by Travel Mode and then prompts". The first two still lead the page.)
-- (2.0.0-beta6, Shweep on beta5: "move soul shards back up again"; "third row on top card") The Warlock setting, which
-- beta5 had put last in a folded card of its own as the mockup had it, is the plain card's third row: his 1.9.1 order
-- again. Its long help is behind an (i), every word of it; the row itself says who it is for.
pages.automation = function(self, db)
	self:Text(L["Things BagSmith does for you automatically."])
	-- (2.0.0-beta18, Shweep: "Agreed") two plain cards: what tidies your bags and sells junk, then where they open and
	-- close by themselves. It was one card, Bag Cleanup; its name and the headings it took over still find them (also).
	-- While searching it is the heading its rows are found under, and its old name finds them too.
	if self.filter then self:Head(L["Cleanup & Junk"], { noIcon = true, keywords = "bag cleanup" })
	else self:Card(L["Cleanup & Junk"], { "Bag Cleanup", "Vendors", "Clear Soul Shards" }) end
	-- (1.9.1-beta5, Shweep: "can we cleanup these descriptions") the help lines, shorter
	self:Check("cleanOnOpen", L["Clean Up Bags When Opened"], L["Tidies your bags each time you open them, except in combat, at the bank or at a vendor."], { info = true })
	if self.filter then self:Head(L["Vendors"]) end   -- (while searching it keeps the heading it had, as the two rows below do)
	self:Row("autoSellJunk")   -- (2.0.0-beta9) written once, in Panel.ROWS: Quick Setup shows it too
	-- (Shweep: "clear shards button where? that needs context. Also does it auto destroy any that exceed that count?")
	if self.filter then self:Head(L["Clear Soul Shards"]) end   -- (the heading it had until 2.0)
	self:Row("shardKeep")   -- (2.0.0-beta35) written once, in Panel.ROWS: Quick Setup shows it to a warlock
	-- While searching, a card is a heading, found by its own name only. These two rows were found by theirs, and
	-- "auto-close" is in neither row's own words, so in search results they keep the heading they had.
	-- (2.0.0-beta18) the second card, Opening & Closing: its name is the heading they are found under while searching, and
	-- the heading they had, Auto-Open and Auto-Close, still finds them ("auto-close" is still in neither row's words)
	if self.filter then self:Head(L["Opening & Closing"], { noIcon = true, keywords = "auto-open and auto-close" })
	else self:Card(L["Opening & Closing"], { "Auto-Open and Auto-Close" }) end
	-- (1.11.0-beta2, Shweep: "something more like auto open with, and then list out all the places that BagSmith auto
	-- opens when you go to and default them all to true"; "The lighter version is good"; "Yeah automations is fine for
	-- that") A switch for each place, and one choice for leaving. Greyed while Blizzard's bags are on the bag key,
	-- when BagSmith opens for none of them; the bank's switch stays, since the bank opens BagSmith's bags either way.
	-- (2.0.0-beta5) The six switches are six pills on one row. (2.0.0-beta9) The row is written once, in Panel.ROWS.
	do
		self:Row("openAt")
		self:Seg("closeOnLeave", L["When I Leave"], { { "always", L["Always Close"] }, { "auto", L["Close If Auto-Opened"] }, { "never", L["Never Close"] } },
			L["Always Close closes your bags when you leave, even if you already had them open. Close If Auto-Opened leaves bags you already had open. Never Close leaves them all open."], true)
	end
	self:Caption(L["More"])
	-- Auto Travel Mode: its six places as pills too. Its line counts the places Travel Mode steps aside at.
	local TRAVEL = {
		{ key = "travelLeaveBank", label = L["Bank"], tip = L["Leave Travel Mode at the Bank"], tipHelp = L["Turns it back on when you close the bank."] },
		{ key = "travelLeaveGuildBank", label = L["Guild Bank"], tip = L["Leave Travel Mode at the Guild Bank"], tipHelp = L["Turns it back on when you close the guild bank."] },   -- (1.8.0-beta23)
		{ key = "travelLeaveAH", label = L["Auction House"], tip = L["Leave Travel Mode at the Auction House"], tipHelp = L["Turns it back on when you close the auction house."] },
		{ key = "travelLeaveVendor", label = L["Vendors"], tip = L["Leave Travel Mode at Vendors"], tipHelp = L["Turns it back on when you close the vendor."] },
		{ key = "travelLeaveTaxi", label = L["Flight Paths"], tip = L["Leave Travel Mode During Flight Paths"], tipHelp = L["Turns it back on when you land."] },
		{ key = "travelLeaveTrade", label = L["Trading"], tip = L["Leave Travel Mode When Trading"], tipHelp = L["Turns it back on when the trade is finished or canceled."] },
	}
	local leaves = 0
	for _, t in ipairs(TRAVEL) do if db[t.key] then leaves = leaves + 1 end end
	local travelLine = (leaves == #TRAVEL and L["Full bags at all six places"]) or (leaves == 0 and L["Travel Mode stays on everywhere"]) or L["Full bags at %d of six places"]:format(leaves)
	-- (2.0.0-beta31, Shweep: "can we also include the sign post under automations for travel mode header?") the signpost
	-- before the card's name, and in its first line where it names it
	self:More(L["Auto Travel Mode"], travelLine, function()
		self:Text(L["Travel Mode is a compact view for adventuring. The signpost %s by the close button turns it on and off. It steps aside at these places, and comes back when you leave."]:format(Panel.IconText(Panel.SIGNPOST, 14)))
		self:Toggles(L["Step Aside At"], TRAVEL)
	end, nil, nil, Panel.SIGNPOST)
	self:More(L["Prompts"], db.autoConfirm and L["BagSmith answers some for you"] or L["BagSmith answers none for you"], function()
		-- (2.3.0-beta1, the plain-words pass, batch 6 #1)
		self:Text(L["Some actions ask yes or no first, like equipping gear that binds or replacing an enchant. BagSmith can answer Yes for you on the kinds you choose. With Confirm set to Always, hold Shift to answer yourself."])
		self:Check("autoConfirm", L["Auto-Confirm Prompts From BagSmith Actions"], L["Answers Yes only right after you do one of these in BagSmith. Each one is noted in chat."])
		self:Indented(function()
			for _, src in ipairs(ns.Prompts and ns.Prompts.SOURCES or {}) do self:Check(src.key, src.label) end
			local keys = {}
			for _, k in ipairs(ns.Prompts and ns.Prompts.KEYS or {}) do
				if k[1] == "custom" then
					local bound = ns.Prompts:CustomKey()
					keys[#keys + 1] = { "custom", L["Custom: %s"]:format(bound and ns.KeyBinds:Pretty(bound) or L["no key set"]) }
				else keys[#keys + 1] = { k[1], k[2] } end
			end
			self:Seg("autoConfirmKey", L["Confirm"], keys, L["Choose when BagSmith answers: always, or only while you hold Shift, Ctrl or a key you pick."])
			if db.autoConfirmKey == "custom" then self:Indented(function() self:Binding("BAGSMITH_CONFIRMKEY", L["Custom Confirm Key"]) end) end
			self:Check("autoConfirmEverywhere", L["Also Outside BagSmith"], L["Answers the same questions when they come from outside BagSmith too."])
			self:Indented(function()
				for _, g in ipairs(ns.Prompts and ns.Prompts.GROUPS or {}) do self:Check(g.key, g.label) end
			end)
		end)
	end)
end

-- (2.0.0-beta8) The two Helpers' pages, redone to the settled pattern. Loot Helper: its switch and its two choices
-- on a plain card, its two lists folded, and how it decides, which was a long text in the middle of the page, as a
-- callout at the foot. (It had three headed cards: Loot Helper, Loot Exclusion List, Protected Items.)
local function items(n) return ns.LN("%d item", "%d items", n):format(n) end
pages.loothelper = function(self, db)
	self:Text(L["When your bags are too full for your loot, the Loot Helper shows ways to make room, then picks up the rest."])
	self:Card(L["Loot Helper"])
	self:Row("makeRoom")   -- (2.0.0-beta35) written once, in Panel.ROWS: Quick Setup shows it too
	self:Seg("makeRoomValue", L["Rank Suggestions By"], { { "ah", L["AH Price"] }, { "vendor", L["Vendor Price"] } },
		L["The prices it goes by. Where there's no AH price, it uses the vendor's."])
	-- (1.5.1-beta2) whether destroying asks first
	-- (1.6.0-beta4) the plainer help lines no longer say "confirm": search still finds these by it
	self:Check("makeRoomAsk", L["Ask Before Destroying"], L["Asks before destroying anything. Junk always goes in one click."], { keywords = "confirm confirmation" })
	self:Indented(function()
		self:Check("makeRoomAskRare", L["Always Ask for Rare or Better"], L["Blue and purple items always ask first, as they do in the game."],
			{ disabled = db.makeRoomAsk and true or nil, checked = db.makeRoomAsk and true or nil, keywords = "destroy destroyed destroying confirm confirmation" })
	end)
	self:Caption(L["More"])
	-- The Loot Exclusion List: one line here, the list in its own window.
	local never = ns.MakeRoom and ns.MakeRoom:NeverList() or {}
	self:More(L["Loot Exclusion List"], #never > 0 and items(#never) or L["Empty"], function()
		self:Text(L["Items the Loot Helper won't make room for. This list only affects the Loot Helper."])
		self:Text(L["The helpers never destroy or disenchant favorites, but junk selling still sells grey favorites."])
		if #never > 0 then
			self:Text(L["Loot Exclusion List: %s"]:format(items(#never)))
			self:Buttons({
				{ L["Manage..."], function() ns.MakeRoom:ManageNever() end },
				{ L["Clear All"], function(btn) ns.Confirm(btn, L["Ask about all %d items again?"]:format(#never), function() ns.MakeRoom:ClearNever(); self:Refresh() end) end },
			})
		else
			self:Text(L["Your Loot Exclusion List is empty. Use Exclude in the Loot Helper to add items."])
		end
	end)
	-- (1.7.0-beta1, Shweep) Protected Items: bag items the helper won't suggest destroying (the Protect button; beside Destroy
	-- since 1.7.0-beta10)
	local prot = ns.MakeRoom and ns.MakeRoom:ProtectedList() or {}
	self:More(L["Protected Items"], #prot > 0 and items(#prot) or L["None yet"], function()
		-- (2.3.0-beta1, the plain-words pass, batch 6 #2)
		self:Text(L["Items in your bags the Loot Helper won't suggest destroying. Unlike favorites, they're treated normally everywhere else."])
		if #prot > 0 then
			self:Text(L["Protected Items: %s"]:format(items(#prot)))
			self:Buttons({
				{ L["Manage..."], function() ns.MakeRoom:ManageProtected() end },
				{ L["Clear All"], function(btn) ns.Confirm(btn, L["Let the Loot Helper suggest all %d items again?"]:format(#prot), function() ns.MakeRoom:ClearProtected(); self:Refresh() end) end },
			})
		else
			self:Text(L["Nothing is protected yet. Use Protect in the Loot Helper to add items."])
		end
	end)
	-- (1.7.0-beta4, Shweep) how the list decides, in the words its (i) uses
	self:Note(L["What Shows Up First"], function()
		self:Text(L["It makes room for the most valuable item waiting, or the one you click. Free ways come first, then what you'd miss least. Mostly it goes by price, cheapest first. Things you craft with stay further down, and if you have two stacks of something, the smaller one goes first. It learns what you craft with when you open your profession window."])
		self:Text(L["Junk always shows up, even when it's worth more than what you're looting. Anything you still need for a quest is never on the list, unless its heading is collapsed in your quest log."])
		-- (1.10.0-beta9) Pawn upgrades left this sentence: holding them back is a switch now, with ItemTree's, in Addon Sources
		-- (2.2.0-beta1) "your upgrade addons": Pawn, Sharpie's Gear Judge, Forever Leveling BiS (Gear Upgrades)
		self:Text(L["Favorites, gear-set items, quest items and items you protect are never suggested for destroying. Settings > Addon Sources sets what your upgrade addons and ItemTree hold back."])
	end)
end

-- (2.0.0-beta8) Disenchant Helper: its switch and the button that opens it on a plain card; what it suggests, its
-- exclusion list, its learned results and the opt-in in folded cards. (It had two headed cards, Disenchant Helper
-- and Opt-in, the first with everything indented under its switch.)
pages.dehelper = function(self, db)
	-- (2.3.0-beta1, the plain-words pass, batch 6 #3)
	self:Text(L["Lists the gear in your bags you could disenchant, with what each is worth, and takes you through it one click at a time. It never disenchants on its own."])
	self:Card(L["Disenchant Helper"])
	self:Row("deEnabled")   -- (2.0.0-beta35) written once, in Panel.ROWS: Quick Setup shows it to a character with Enchanting
	self:Button(L["Open Disenchant Helper"], function() if ns.Disenchant then ns.Disenchant:Show() end end)
	self:Caption(L["More"])
	self:More(L["What It Suggests"], L["Disenchanting must beat selling by %d%%"]:format(pct(db.deMargin or 0)), function()
		self:Step("deMargin", L["Disenchant Must Beat Selling By"], 0.05, "%d%%", L["Disenchanting is only recommended when the materials, after the auction house's 5% cut, are worth this much more than selling."])
		-- (1.6.0-beta8, Shweep) the AH has to earn it; and leveling Enchanting
		self:Step("deAhMargin", L["Selling at the AH Must Beat the Vendor By"], 0.05, "%d%%", L["Selling at the AH is only recommended when, after the auction house's 5% cut, it pays this much more than the vendor."])
		-- (2.0.0-beta8, Shweep: "yes update DE helper lang too") "is suggested"; it said "disenchanting wins even when"
		self:Seg("deLeveling", L["Leveling Enchanting"], { { "auto", L["Automatic"] }, { "always", L["Always"] }, { "never", L["Never"] } },
			L["While you're leveling, materials count at full value and disenchanting is suggested even when it's worth up to 10% less than selling. Automatic does this until your Enchanting reaches its current cap."])
		self:Check("deIncludeEpics", L["Include Epics"], L["Lets the helper list epic items too."])
		self:Check("deSkipRefundable", L["Skip Refundable and Tradeable Items"], L["Leaves out items you could still return or trade to your group."])
	end)
	local never = ns.Disenchant and ns.Disenchant:NeverList() or {}
	self:More(L["DE Exclusion List"], #never > 0 and items(#never) or L["Empty"], function()
		self:Text(L["Favorites and gear-set items are always left out. The DE Exclusion List only affects this helper."])
		if #never > 0 then
			self:Text(L["DE Exclusion List: %s"]:format(items(#never)))
			self:Buttons({
				{ L["Manage..."], function() ns.Disenchant:ManageNever() end },
				{ L["Clear All"], function(btn) ns.Confirm(btn, L["Consider all %d items again?"]:format(#never), function() ns.Disenchant:ClearNever(); self:Refresh() end) end },
			})
		else
			self:Text(L["Your DE Exclusion List is empty. Use Exclude in the helper to add items."])
		end
	end)
	local learned = ns.Disenchant and ns.Disenchant:LearnedCount() or 0
	self:More(L["Learned Results"], learned > 0 and ns.LN("%d disenchant on record", "%d disenchants on record", learned):format(learned) or L["None yet"], function()
		-- (1.9.0-beta3, Shweep) shared by your characters since beta1
		self:Text(L["Estimates start from typical disenchant results. After 20 disenchants of the same kind of item, BagSmith uses your own results instead. Your characters share them, so a disenchant on any of them counts for all."])
		if learned > 0 then
			self:Text(L["Disenchants on record, shared by all your characters: %d."]:format(learned))   -- (1.9.0-beta1)
			self:Button(L["Forget Learned Results"], function(btn)
				ns.Confirm(btn, L["Forget all %d recorded disenchants? Estimates go back to the typical results."]:format(learned), function() ns.Disenchant:ResetLearned(); self:Refresh() end)
			end)
		end
	end)
	-- (2.0.0-beta18, Shweep: "I've also thought we could improve that opt-in one to make more sense.. especially once an
	-- opt-in has occured"; the title his, "Helper Opt-In") The card shows only while it has something to say: the offer
	-- still to come on a character with Enchanting, or Don't Ask Again chosen on this character. It said "This character
	-- has opted in" whenever the helper was on, but that switch is the profile's: a character never asked, or without
	-- Enchanting, or one that turned it on by hand, was told it had opted in. It was named Opt-in (also).
	local declined = ns.cdb and ns.cdb.deOfferDeclined
	-- (2.0.0-beta35) or the switch left off in Quick Setup's Helpers step, which answers the offer on this character
	local inSetup = not declined and ns.cdb and ns.cdb.deOfferSetup
	local DE = ns.Disenchant
	local enchanter = DE and DE.Known and DE:Known() and true or false
	if not db.deEnabled and (declined or inSetup or enchanter) then
		local later = not declined and not inSetup and DE and DE.offeredThisSession   -- offered this session and put off (Ask Later)
		local line = (declined and L["You chose Don't Ask Again"]) or (inSetup and L["Left off in Quick Setup"]) or (later and L["Offered at your next login"]) or L["Offered when you open your bags"]
		self:More(L["Helper Opt-In"], line, function()
			if declined or inSetup then
				self:Text(declined and L["This character chose Don't Ask Again when BagSmith offered the helper. Ask Again brings the offer back the next time you open your bags, or turn it on above."]
					or L["This character left the helper off in Quick Setup, so BagSmith doesn't offer it. Ask Again brings the offer back the next time you open your bags, or turn it on above."])
				self:Button(L["Ask Again"], function() if ns.Disenchant then ns.Disenchant:AskAgain() end; self:Refresh() end)
			elseif later then
				self:Text(L["This character has Enchanting, so BagSmith offers the helper again the next time you log in. Or turn it on above."])
			else
				self:Text(L["This character has Enchanting, so BagSmith offers the helper the next time you open your bags. Or turn it on above."])
			end
		end, { "Opt-in" }, { noIcon = true, keywords = "opt-in" })
	end
end

-- (2.0.0-beta8) Redone to the settled pattern: how to set a key as the opening line, the keys on a plain card, and
-- what Alt+Left-click does, which is not a setting, as a callout. (It had two headed cards: Keybindings, Item Menu.)
pages.keys = function(self, db)
	-- (while searching, the how-to is the card's first line: a search shows no text that stands before a card, and a
	-- search for "keybind" showed this line with the keys before the page was redone)
	local how = L["Click Set Key and press a key. Shift, Ctrl and Alt combinations work, and Esc cancels. These are also in the game's Keybindings under BagSmith."]
	if self.filter then self:Card(L["Keybindings"]); self:Text(how) else self:Text(how); self:Card(L["Keybindings"]) end
	for _, b in ipairs(ns.KeyBinds and ns.KeyBinds.LIST or {}) do self:Binding(b[1], b[2]) end
	self:Note(L["Item Menu"], function()
		-- (2.3.0-beta1, the plain-words pass, batch 8 #1)
		self:Text(L["Alt+Left-click an item for BagSmith's item menu: move it to a section, favorite it, mark it as junk or track it as a currency."])
		-- The game's own item modifiers: if one is on Alt, it happens too.
		-- (2.3.0-beta1, the plain-words pass, batch 8 #2 and audit #18) what each click does, not the game's name for it
		local MODS = { { "CHATLINK", L["Link to Chat"], L["links the item in chat"] }, { "DRESSUP", L["Dress Up"], L["tries the item on"] }, { "SPLITSTACK", L["Split Stack"], L["splits the stack"] },
			{ "EXPANDITEM", L["Expand Item"], L["expands the item"] }, { "SOCKETITEM", L["Socket Item"], L["opens the item's sockets"] } }
		for _, m in ipairs(MODS) do
			local mod = GetModifiedClick and GetModifiedClick(m[1])
			if mod == "ALT" then
				self:Text(L["In your game, Alt+Left-click also %s, so that click does that too."]:format(m[3]))
			end
		end
	end)
end

-- (2.0.0-beta1) Windows, redone to the settled pattern: how the bags open and how big they are as picture cards on a
-- plain card with Lock Windows, and the rest in five folded cards. Every setting keeps its key, name and help. (It had
-- five headed cards: Main Window, Opacity, Combat, Individual Bag Windows, Currency Drawer.)
local OPEN_WINDOWS = { main = L["Open Main Window Only"], all = L["Auto-Open All Bags"], reagent = L["Auto-Open Reagent Bag Slot"] }
pages.window = function(self, db)
	self:Text(L["How your bags open and sit on your screen."])
	self:Card(L["Main Window"])   -- (1.8.0-beta5, Shweep) its name where one is needed: search results, and links to it
	self:Row("view")       -- (2.0.0-beta9) these two are written once, in Panel.ROWS: Quick Setup shows them too
	self:Row("sizeMode")
	-- (2.3.0-beta3, Shweep: "we need to add a callout and clear messaging that Fit to items is for the first tab only when
	-- bags load and all tab changes keep to that same size even if that means some scrolling.. otherwise the window jumps
	-- all around and/or tabs disappear on selecting a new one if nothing ore listtle is inside it") under Window Size,
	-- while Fit to Items is picked
	if db.sizeMode == "auto" and not self.filter then self:MiniNote(Panel.AUTO.tabsTitle, Panel.AUTO.tabsText) end
	-- (1.7.0-beta2, Shweep)
	-- (2.3.0-beta1, the plain-words pass, batch 3 #7)
	self:Check("lockWindows", L["Lock Windows"], L["Stops your bags, bank, bag windows and both helpers from being moved or resized."], { info = true })
	Panel.ControllerMoveSize(self)   -- (2.5.0-beta12) with the Controller UI on: Move & Size
	self:Caption(L["More"])
	local auto = db.sizeMode == "auto"
	-- (2.0.0-beta18) Width & Height: it also holds the fixed width and height, and Global Inventory's own size. It was
	-- Size Limits (also)
	-- (2.3.0-beta2, the maintainer's design, settled 5 Dec: his pick "#2" of the drawings) In Fit to Items: Auto Width, with
	-- Icons Across under it, and Max Width; Auto Height and Max Height; Global Inventory's size: three groups, a stronger
	-- line between them and no hairlines (Panel:GroupLine). The line follows the switches (Panel.SizeSummary).
	self:More(L["Width & Height"], Panel.SizeSummary(db), function()
		if auto then
			-- (2.3.1-beta3, Shweep: "we really need to bring over what we have in quick setup to settings for this Autho width
			-- and auto height") Quick Setup's Auto Size step, the same rows: Auto Height's picture cards with Max Height beside
			-- them, then Auto Width's with Icons Across and Max Width (Panel:RowBeside); each card's help follows the card. It
			-- was two checkboxes, Auto Width first, each with its numbers under it.
			self:Groups()
			self:RowBeside("autoHeight", { "maxH" })
			self:GroupLine()
			self:RowBeside("autoWidth", { "iconsAcross", "maxW" })
			-- (2.3.0-beta3) how the two switches read in List view, closing their group
			if not self.filter then self:MiniNote(Panel.AUTO.listTitle, Panel.AUTO.listText) end
			self:GroupLine()
		else
			-- (2.3.1-beta3, Shweep: "if scalable is set the hr between reg width and height and that for global needs more of a
			-- diffeentiator to show they are seperate from ewach other") two groups, as Fit to Items has: the window's size,
			-- the stronger line, then Global Inventory's (it was hairlines throughout)
			self:Groups()
			self:Step("fixW", L["Width"], 20, "%d"); self:Step("fixH", L["Height"], 20, "%d")
			if not self.filter then self:MiniNote(Panel.AUTO.scaleTitle, Panel.AUTO.scaleText) end
			self:GroupLine()
		end
		-- (1.9.0-beta13, Shweep: "this can be a setting (Windows) default true"; beta14: his name and words, and "preset width
		-- and height as sub-settings if checked but let players change it")
		-- (2.0.0-beta18, Shweep: "a better pattern here is Scale of Individual Bag Windows - etc.") the setting first, then
		-- what it edits; it was "Global Inventory: Custom Window Size"
		self:Check("globalResize", L["Custom Window Size for Global Inventory"], L["Opens Global Inventory in a custom window size, then puts your bags back to their previous size when you leave Global Inventory."])
		self:Indented(function()
			local off = not db.globalResize and { disabled = true, why = Panel.GLOBAL_SIZE_WHY } or nil
			self:Step("__globalW", L["Width"], 20, "%d", nil, nil, off)
			self:Step("__globalH", L["Height"], 20, "%d", nil, nil, off)
		end)
	end, { "Size Limits" }, { noIcon = true, keywords = "size limits" })
	-- (1.6.0) one Opacity card, in three parts (Shweep): what's always see-through, what dims while moving, what dims in
	-- combat. Background Opacity alone touches only the frame; moving and combat fade whole windows.
	local solid = (tonumber(db.bgOpacity) or 1) >= 0.995
	local fades = (db.fadeMoving and db.combatFade and L["fades while moving and in combat"]) or (db.fadeMoving and L["fades while moving"]) or (db.combatFade and L["fades in combat"]) or nil
	local look = solid and L["Solid"] or L["Background %d%%"]:format(pct(db.bgOpacity))
	-- (2.0.0-beta18) Opacity, Fading & Combat: Prevent Accidental Clicks in Combat is here too. It was Opacity and Fading
	self:More(L["Opacity, Fading & Combat"], (solid and not fades) and L["Solid, and no fading"] or (look .. ", " .. (fades or L["no fading"])), function()
		self:Sub(L["Always"])
		self:Step("bgOpacity", L["Background Opacity"], 0.05, "%d%%", L["How see-through the frame and background of your bags, bank and individual bag windows are. Your items and text stay solid."])
		self:Indented(function()
			-- (2.3.0-beta1, the plain-words pass, batch 3 #8)
			self:Check("bgWhole", L["Whole Window"], L["Fades your items, text and buttons too. Moving and combat can only make the window less opaque than this, never more."])
		end)
		self:Sub(L["While Moving"])
		self:Check("fadeMoving", L["Fade While Moving"], L["Dims your bags, bank and individual bag windows while your character is moving."])
		self:Indented(function()
			self:Step("movingAlpha", L["Opacity While Moving"], 0.05, "%d%%")
			-- (2.2.0-beta4, Shweep) back to normal while pointed at (Window.lua: ns:ApplyCombatFade); greyed without the fade
			self:Check("movingHover", L["Brighten on Mouseover"], L["While you're moving, pointing at a window brings it back to normal until you move the pointer away."],
				not db.fadeMoving and { disabled = true, checked = db.movingHover, why = L["Works only while Fade While Moving is on."] } or nil)
		end)
		self:Sub(L["In Combat"])
		self:Row("combatFade")   -- (2.0.1-beta1) these two are written once, in Panel.ROWS: Quick Setup shows them too
		self:Indented(function()
			self:Step("combatAlpha", L["Opacity in Combat"], 0.05, "%d%%")
			self:Row("combatHover")   -- (2.4.1) under the fade it goes with, as Fade While Moving's
		end)
		-- (1.8.0-beta5, Shweep) a plainer name (was "Ignore Clicks While Faded"); it still works with the combat fade
		-- (Window.lua: ApplyCombatFade), as before. (2.0.0-beta1) here, beside the fade it goes with; it had a card of its own
		self:Row("combatLock")
		-- (2.5.0-beta5, the plan's decisions 2 and 6) with the Controller UI on, the controller's fight rule here too
		Panel.ControllerCombatNote(self)
	end, { "Opacity and Fading", "Opacity", "Combat" }, { noIcon = true, keywords = "opacity and fading" })
	-- (2.5.0-beta4, the plan's decisions 2 and 6) Controller: always here (the one place a mouse player learns BagSmith
	-- works with one), no switches (controller mode follows the game's Controller UI), its line says whether that's on;
	-- what the buttons do in your bags, and the fight rule in a soft lavender note with a controller picture.
	-- (2.5.0-beta28, Shweep: "we should change it all to Gamepad but let you search controller anytime for these") the card
	-- is Gamepad now, found by "controller" too; and its first switches, Wrap Around at the Edges with Wrap Around To under
	-- it (his "Yes to all above"), shown whether or not the Controller UI is on
	local ctl = ns.Controller
	self:More(L["Gamepad"], (ctl and ctl.On and ctl:On()) and Panel.CONTROLLER_ON or Panel.CONTROLLER_OFF, function()
		self:Text(Panel.CONTROLLER_INTRO)
		Panel.ControllerLegendNote(self)   -- (2.5.0-beta32) Show Input Legend
		self:Row("ctlWrap")
		self:Indented(function() self:Row("ctlWrapTo") end)
		self:Row("ctlViewSearch")   -- (2.7.1-beta2)
		for _, row in ipairs(Panel.CONTROLLER_BUTTONS) do self:Command(row[1], row[2]) end
		-- (as every callout: not while searching)
		if not self.filter then self:MiniNote(L["In Combat"], (ctl and ctl.COMBAT_NOTE) or "", { color = Panel.CONTROLLER_COLOR, icon = "ui-controller.tga" }) end
	end, { "Gamepad", "Controller" }, { noIcon = true, keywords = "gamepad controller wrap wraparound input legend prompts" })
	-- (1.8.0-beta5, Shweep) was "Bag Windows": each bag in its own small window
	self:More(L["Individual Bag Windows"], OPEN_WINDOWS[db.bagWindows and "all" or (db.reagentWindow and "reagent" or "main")], function()
		self:Seg("__openWindows", L["When the Main Window Opens"],
			{ { "main", L["Open Main Window Only"] }, { "all", L["Auto-Open All Bags"] }, { "reagent", L["Auto-Open Reagent Bag Slot"] } },
			-- (2.3.0-beta1, the plain-words pass, batch 3 #9 and audit #21)
			L["The free slot counts at the bottom right open or close each bag's own window anytime."], true)
		self:Step("bagCols", L["Icons per Row in Individual Bag Windows"], 1, "%d")
		-- (2.0.0-beta18, Shweep: "Scale of Individual Bag Windows - etc. - this is beter for skimming but still helps with
		-- understanding what is being edited") the setting first, then what it edits
		-- (2.3.0-beta1, the plain-words pass, batch 3 #10)
		self:Step("bagScale", L["Scale of Individual Bag Windows"], 0.05, "%d%%", L["Applied on top of Scale in Style. At 100%, they match the main window."])
		self:Step("bagMaxH", L["Max Height of Individual Bag Windows"], 20, "%d", L["Taller bags scroll."])
	end)
	self:More(L["Currency Drawer"], db.side == "left" and L["Opens to the left"] or L["Opens to the right"], function()
		self:Row("side")
	end)
	-- (1.9.0-beta1, Shweep) 1.8's count left special bags out; players choose
	self:More(L["Free Slot Count"], db.bagSlotCount == "all" and L["All Free Slots"] or L["Exclude Special Bags"], function()
		self:Seg("bagSlotCount", L["Bag Slot Count"], { { "exclude", L["Exclude Special Bags"] }, { "all", L["All Free Slots"] } },
			-- (2.3.0-beta1, the plain-words pass, batch 3 #12 and audit #7)
			L["The free-slot count in the corner of your bags. Exclude Special Bags counts only slots any item fits in, so not a quiver's or a herb bag's. Hover over the count to see the free space in each kind of bag either way."])
	end)
end

-- (2.0.0-beta7) Sections, redone to the settled pattern, as the Look pages and Automations were: what most players
-- set on a plain card (how the bags open, as picture cards, and two switches), and each of the other cards the page
-- had as a folded card of the same name that says in a line what it holds. Every setting keeps its key and what it
-- saves. (It had six headed cards: Sections, Which Section an Item Goes To, Keys & Reagent Bag, Consumables, Gear,
-- Move, Pin and Hide Sections.) The types Split Consumables and Split Gear split out are round toggles, a pill each
-- where they were a line each.
-- A split's types as pills: on unless its type is marked false in the saved table (missing means split).
local function splitPills(self, db, kinds, labels, tableKey, helps)
	local items = {}
	for _, k in ipairs(kinds) do
		-- (pointing at a pill says something only where its type has a word of help: its name is on the pill already)
		items[#items + 1] = { key = tableKey .. ":" .. k, label = labels[k], tip = helps and helps[k] and labels[k] or nil, tipHelp = helps and helps[k] or nil,
			value = (db[tableKey] or {})[k] ~= false,
			onSet = function(on)
				local t = {}
				for kk, v in pairs(db[tableKey] or {}) do t[kk] = v end
				if on then t[k] = nil else t[k] = false end   -- (missing means split)
				ns:Set(tableKey, t)
			end }
	end
	self:Indented(function() self:Toggles(L["Split Out"], items) end)
end
local function splitCount(db, kinds, tableKey)
	local n = 0
	for _, k in ipairs(kinds) do if (db[tableKey] or {})[k] ~= false then n = n + 1 end end
	return n
end
-- (2.0.0-beta8, Shweep on beta7: "Callout A (it's default section - not usual) also don't like speaking of it as a
-- win"; "should we explain that the Recent (if used) is the one exception?") How an item finds its section, as a
-- callout at the foot of Sections and of Custom Sections: the order as steps, as it is on this character (a gear set
-- and Favorites only while they show as sections), and one line. It replaces a folded card on each page that held
-- only words: Sections' Which Section an Item Goes To and Custom Sections' How an Item Finds Its Section.
function Panel:SectionOrderNote(db)
	self:Note(L["How an Item Finds Its Section"], function()
		local steps = {}
		local GS = ns.GearSets
		if GS and GS:Available() and GS:Showing() then steps[#steps + 1] = L["Gear set"] end
		steps[#steps + 1] = L["Junk"]
		if db.favSection then steps[#steps + 1] = L["Favorites"] end
		steps[#steps + 1] = L["Moved by hand"]
		steps[#steps + 1] = L["Your sections"]
		-- (2.0.0-beta10, Shweep: "if we get rid of both "it's" will it fit one line?") "Gear set" and "Default section";
		-- with the gap between steps at 14 they fit one line in his game (measured on his screenshot)
		steps[#steps + 1] = L["Default section"]
		self:Steps(steps)
		-- (2.3.0-beta1, the plain-words pass, batch 5 #7)
		self:Text(L["An item goes to the first one that fits, so it's only ever in one section."]
			.. (db.recentSection and " " .. L["Recent Items is the one exception: it lists what you just picked up as well."] or ""))
	-- (its search words hold the whole name of the card it replaced on Sections: a heading's own words and its
	-- keywords are graded apart, so the old name is only found when the keywords hold all of it)
	end, { "Which Section an Item Goes To" }, { noIcon = true, keywords = "which section an item goes to default priority order first wins rules junk favorites moved by hand" })
end
pages.sections = function(self, db)
	self:Text(L["Group your items into sections. Click a header to collapse it, and drag headers to reorder them."])
	self:Card(L["Sections"])   -- (the heading these sat under: a search or a link that names it still lands here)
	self:Row("grp")   -- (2.0.0-beta9) written once, in Panel.ROWS: Quick Setup shows it too
	-- (issue #35) All Tab Shows Combined: right under the choice it changes, so it reads as a part of it. It only means
	-- something while that choice is By Section, so it's greyed otherwise and says why.
	local bySection = db.grp == "type"
	self:Check("allCombined", L["All Tab Shows Combined"], L["Your All tab shows every item in one grid, and your other tabs keep their sections."],
		not bySection and { disabled = true, checked = db.allCombined, why = L["Works when Open with Sections is By Section."] } or nil)
	self:Check("remember", L["Remember Which Sections Are Collapsed"])
	-- (1.9.4-beta2, Shweep: "let's make that a setting to turn showing V and AH in section headers")
	-- (1.9.4, Shweep: "add one sentence to end ... At smaller widths this is displayed as a coin (show coin icon)") the
	-- coin drawn inline, the header coin's own texture at the text's height
	-- (2.3.0-beta1, the plain-words pass, batch 5 #1)
	-- (2.7.2-beta2, Shweep: "the info tooltip prob needs to help players understand they only get a coin in compact view
	-- (icons view)", and of the words put to him, "help text is good") the coin is Compact View's now; elsewhere the
	-- values get a line of their own before they shrink to it
	self:Check("sectionValues", L["Show Section Values"], L["Each section's header shows what its items are worth: V for vendor, and AH when you have a price addon like Auctionator. In 'Compact View' the header shows a coin %s instead: hover or click it for the values. Turn it off for cleaner headers. You can still hover a section's name to see the values."]:format("|TInterface\\MoneyFrame\\UI-GoldIcon:0|t"), { info = true })
	self:Caption(L["More"])
	-- (2.0.0-beta10, Shweep: "pinned sections and move, pin and hide sections should be at top of "More" under
	-- Sections"; of which first: "Sure change it") The two cards about order and pins lead, Move, Pin and Hide Sections
	-- first; these three, about what gets a section of its own, follow them. They are drawn by this function, below.
	local function splitCards()
		-- (2.0.0-beta8) Which Section an Item Goes To, a folded card that held one sentence, is the callout at the page's foot
		self:More(L["Keys & Reagent Bag Slot"], ns.Facts(db.keys and L["Keys on their own"] or L["Keys mixed in"], db.reagent == "lane" and L["reagent bag slot on its own"] or L["reagent bag slot mixed in"]), function()
			-- (2.0.0-beta18) the switch named; the name was "Keys in Their Own Section (All and By Bag)"
			-- (2.3.0-beta1, the plain-words pass, batch 5 #2)
			self:Check("keys", L["Keys in Their Own Section"], L["Applies when Sections is set to Combined or By Bag. By Section always gives keys their own section."])
			self:Row("reagent")
		end, { "Keys & Reagent Bag" })   -- (2.0.0-beta10) the name it had: a link that says it still lands here
		-- (1.5.0-beta9) Split Consumables
		local consN = db.splitCons and splitCount(db, ns.CONS_KINDS, "splitConsTypes") or 0
		self:More(L["Consumables"], consN == 0 and L["Not split"] or ns.LN("Split into %d type", "Split into %d types", consN):format(consN), function()
			self:Check("splitCons", L["Split Consumables by Type"], L["Splits Consumables into Food, Drink, Potions and more. Turn a type off to keep it in Consumables."])
			if db.splitCons then splitPills(self, db, ns.CONS_KINDS, ns.CONS_LABEL, "splitConsTypes", { Food = L["Includes items that are both food and drink."] }) end
		end)
		-- (1.7.0-beta6, Shweep) Split Gear by Binding
		local gearN = db.splitGear and splitCount(db, ns.GEAR_KINDS, "splitGearTypes") or 0
		self:More(L["Gear"], gearN == 0 and L["Not split"] or L["Split by binding"], function()
			self:Check("splitGear", L["Split Gear by Binding"], L["Splits Gear into Gear: Soulbound and Gear: BoE. Gear that binds when used, or doesn't bind, stays in Gear: Other, and so does a kind you turn off."],
				{ keywords = "bind binding bound soulbound boe bop bou equip pickup" })
			if db.splitGear then
				splitPills(self, db, ns.GEAR_KINDS, ns.GEAR_LABEL, "splitGearTypes",
					{ Soulbound = L["Bind on pickup, and bind on equip once it's bound to you."], BoE = L["Bind on equip, not yet bound: you can still trade it or sell it on the AH."] })
			end
		end)
	end
	-- (1.7.0-beta4, Shweep: "extremely long scrollable lists") one table: each section once, in Section Order, with its
	-- pin and its vendor and auction house hiding on the same row (before: three lists of every section)
	-- (1.7.0-beta5, Shweep) named for what the card does: "Section Order" before
	-- Recent Items, Keys and Reagent Bag stay listed (so their place can be set
	-- in advance) but are dimmed with "(off)" when inactive, and say how to turn
	-- them on.
	-- (1.5.0-beta9) Split Consumables' sections are listed only while in use
	local hideSplit = {}
	for _, k in ipairs(ns.CONS_KINDS) do local id = ns.CONS_ID[k]; if not (ns.Sections and ns.Sections:ConsSplitActive(id)) then hideSplit[id] = true end end
	for _, k in ipairs(ns.GEAR_KINDS) do local id = ns.GEAR_ID[k]; if not (ns.Sections and ns.Sections:ConsSplitActive(id)) then hideSplit[id] = true end end   -- (1.7.0-beta6)
	local orderItems = orderedList("laneOrder", nil, function(id) return id == "~recent" and L["Recent Items"] or (ns.Sections and ns.Sections:Label(id)) or ns.CAT_LABEL[id] or id end, hideSplit)
	for _, it in ipairs(orderItems) do
		local off
		if it.id == "~recent" and not db.recentSection then
			-- (2.3.0-beta1, the plain-words pass, batch 5 #8)
			off = L["Recent Items is off. Turn it on in Settings > Dynamic Sections."]
		elseif it.id == "~fav" and not db.favSection then
			-- (2.3.0-beta1, the plain-words pass, batch 5 #8)
			off = L["Favorites is off. Turn it on in Settings > Dynamic Sections."]
		elseif it.id == "~gs" and not (ns.GearSets and ns.GearSets:Available()) then
			-- (2.3.0-beta1, the plain-words pass, batch 5 #5)
			off = L["This version of the game doesn't have equipment sets."]
		elseif it.id == "~gs" and not db.gearSetSections then
			-- (2.3.0-beta1, the plain-words pass, batch 5 #8)
			off = L["Gear Sets is off. Turn on Show Gear Sets as Sections in Settings > Dynamic Sections."]
		elseif it.id == "~rb" and db.reagent ~= "lane" then
			off = L["Your reagent bag slot's items are mixed in with your other items. Set Reagent Bag Slot to Own Section, under Keys & Reagent Bag Slot."]
		end
		if off then it.label, it.dim, it.tip = L["%s (off)"]:format(it.label), true, off end
		-- (1.10.0-beta10) All Items: its place matters in Sections: All only
		-- (2.3.0-beta1, the plain-words pass, batch 5 #3)
		if it.id == "~all" then it.tip = L["When Sections is set to Combined, the sections above this one in the list show above All Items, and the ones below it show below. With the other two choices, its place doesn't matter."] end
	end
	-- Junk, if it isn't in the order, still gets its pin and hiding (last, where it can't be moved)
	if not ns.IndexOf(db.laneOrder, "Junk") then orderItems[#orderItems + 1] = { id = "Junk", label = ns.Sections:Label("Junk") or L["Junk"], noUp = true, noDown = true } end
	local GS = ns.GearSets
	local function custom(id) return id:match("^c%d+$") ~= nil end
	local function hides(id)
		if id == "~recent" or id == "~ky" or id == "~rb" or id == "~all" then return false end   -- (All Items: 1.10.0-beta10)
		if id == "~gs" then return GS and GS:Available() and GS:Showing() and true or false end   -- one row for every gear set
		return not custom(id) or ns.Sections:IsCustom(id)
	end
	local cols = {
		{ key = "pin", head = L["Pin"], tip = L["Pinned: shown ahead of your other sections, just under Recent. When Sections is set to Combined, it sits above or below All Items by its place here."], keywords = "pin pinned top",
			get = function(id) if ns.Sections:Pinnable(id) and (not custom(id) or ns.Sections:IsCustom(id)) then return ns.Sections:Pinned(id) end end,
			set = function(id, on) ns.Sections:SetPinned(id, on); Panel:Refresh() end },
		-- (2.3.0-beta1, the plain-words pass, batch 5 #8)
		{ key = "vendor", head = L["Vendor"], tip = L["Shown at vendors. Uncheck to hide it while a vendor is open."], keywords = "show hide vendor vendors",
			get = function(id) if hides(id) then return ns.Sections:Shown(id, "vendor") end end,
			set = function(id, on) ns.Sections:SetShown(id, "vendor", on); Panel:Refresh() end },
		-- (2.3.0-beta1, the plain-words pass, batch 5 #8)
		{ key = "ah", head = L["AH"], tip = L["Shown at the auction house. Uncheck to hide it while the auction house is open."], keywords = "show hide auction house ah",
			get = function(id) if hides(id) then return ns.Sections:Shown(id, "ah") end end,
			set = function(id, on) ns.Sections:SetShown(id, "ah", on); Panel:Refresh() end },
	}
	-- (2.0.0-beta7) the card's line: how many are pinned, and how many are hidden at a vendor or the auction house
	local pinned, hidden = 0, 0
	for _, it in ipairs(orderItems) do
		if cols[1].get(it.id) then pinned = pinned + 1 end
		if cols[2].get(it.id) == false or cols[3].get(it.id) == false then hidden = hidden + 1 end
	end
	local orderLine = (pinned > 0 and hidden > 0 and L["%d pinned, %d hidden at a vendor or the AH"]:format(pinned, hidden)) or (pinned > 0 and L["%d pinned"]:format(pinned))
		or (hidden > 0 and L["%d hidden at a vendor or the AH"]:format(hidden)) or L["None pinned or hidden"]
	self:More(L["Move, Pin and Hide Sections"], orderLine, function()
		self:Text(L["Your sections show in this order, dynamic and custom ones included. Use the arrows to move one."])
		-- (1.10.0-beta10) pins and All Items: "at the top" no longer says it
		self:Text(L["Pin shows a section ahead of your other sections, just under Recent. You can also pin one by right-clicking its title. Pins don't apply when Sections is set to By Bag."])
		self:Text(L["All Items is the list you see when Sections is set to Combined. There, a pinned or dynamic section shows above it or below it by its place in this list."])
		-- (2.3.0-beta1, the plain-words pass, batch 5 #8)
		self:Text(L["Uncheck Vendor or AH to hide a section while you're at a vendor or the auction house. It comes back when you leave. Hiding doesn't stop Blizzard's Sell All Junk button from selling them."])
		self:ListHeader(cols)
		self:List(orderItems,
			nil, function(id, delta) local i = ns.IndexOf(db.laneOrder, id); if ns.Move(db.laneOrder, i, i + delta) then ns:Fire("SETTINGS_CHANGED", "laneOrder") end end, cols)
	end, nil, { noIcon = true, keywords = "order section order sort arrange pin pinned top hide hidden show vendor vendors auction house ah" })
	-- (2.0.0-beta8, Shweep on beta7: "highlight pinned sections seems a bit buried and could be another skeleton";
	-- "Pinned highlight: its own folded card") It sat last in the card below, under the whole list of sections.
	-- (2.0.0-beta18, Shweep: "Should full width pinned go into Sections > Pinned Sections?") Full-Width Pinned is here, beside
	-- the pins' other setting; it was on Style's Icons View Extras. Greyed, as there, while Icons View Layout is Full
	-- Width (every section has a row of its own then). The card's line says it while it can apply.
	local layout = Panel.IconLayout()
	local pinLine = db.pinnedHighlight and L["Highlighted"] or L["Not highlighted"]
	if db.showEmptyPinned == false then pinLine = ns.Facts(pinLine, L["hidden while empty"]) end   -- (2.3.0-beta1)
	if layout ~= "full" then pinLine = ns.Facts(pinLine, db.splitViewPinnedWide and L["full width"] or L["sharing rows"]) end
	self:More(L["Pinned Sections"], pinLine, function()
		self:Row("pinnedHighlight")
		if db.pinnedHighlight then
			self:Indented(function() self:Step("pinnedHighlightAlpha", L["Highlight Opacity"], 0.05, "%d%%") end)
		end
		-- (2.3.0-beta1) whether they keep their place while empty, and where the other sections' switch is
		self:Check("showEmptyPinned", L["Show Empty Pinned Sections"], L["Keeps your pinned sections in place even when they're empty, so you can drag items onto them. Your other sections follow Show Empty Custom Sections, in Settings > Custom Sections."])
		-- (2.3.0-beta1, the plain-words pass, batch 5 #4)
		self:Check("splitViewPinnedWide", L["Full-Width Pinned"], L["Gives each pinned section its own full-width row instead of sharing space with other sections. Works with Split View and Compact View, under Icons View Layout in Settings > Style."],
			layout == "full" and { disabled = true, checked = db.splitViewPinnedWide, view = L["Icons view"] } or { view = L["Icons view"] })
	end)
	splitCards()
	self:SectionOrderNote(db)
end


-- Sections that fill themselves: Recent Items, Favorites and your gear sets.
-- (2.0.0-beta7) Redone to the settled pattern: the two sections you switch on and off on a plain card, their help
-- behind an (i); Recent Items' two choices in a folded card that is there while Recent Items is on, as its rows were;
-- Gear Sets in a folded card.
local RECENT_FROM = { session = L["Since login"], ["1h"] = L["Last hour"], ["15m"] = L["Last 15 min"] }
pages.dynamic = function(self, db)
	self:Text(L["Sections that fill themselves: what you just picked up, what you starred, and your gear sets."])
	self:Card(L["Dynamic Sections"])
	self:Check("recentSection", L["Recent Items"], L["What you've picked up since logging in, newest first. The items stay in their default sections too, and Clear Recent empties the list."], { info = true })
	-- (issue #35) Recent Tab: the same list as a tab of its own, right under the section it mirrors so the two read as one
	-- choice: a section on every tab, a tab, or both. It shows or hides the Recent tab, as its box in Bag Tabs does.
	self:Check("__recentTab", L["Recent Tab"], L["The same items on a tab of their own, right after All, in your sections. Right-click the tab to clear it. With the tab on, you can turn Recent Items off to keep your other tabs tidy."],
		{ info = true, get = function() return ns:RecentTabShown() end, set = function(v) ns:SetRecentTab(v) end })
	self:Check("favSection", L["Favorites"], L["Starred items get their own section at the top. Grey favorites can still be sold as junk."], { info = true })
	self:Caption(L["More"])
	if db.recentSection or ns:RecentTabShown() then   -- (issue #35) its choices apply to the Recent tab too
		local shown = tonumber(db.recentMax) or 0
		-- (2.0.0-beta18, Shweep: "Should Full Width Recent go into Dynamic Sections > Recent Item Options?") Full-Width Recent
		-- is here, with Recent Items' other choices; it was on Style's Icons View Extras. Greyed, as there, while Icons View
		-- Layout is Full Width. The card's line says it while it can apply.
		local layout = Panel.IconLayout()
		local recentLine = ns.Facts(RECENT_FROM[db.recentWindow] or L["Since login"], shown > 0 and L["up to %d shown"]:format(shown) or L["all shown"])
		if layout ~= "full" and db.splitViewRecentWide then recentLine = ns.Facts(recentLine, L["full width"]) end
		self:More(L["Recent Items Options"], recentLine, function()
			self:Seg("recentWindow", L["Recent Items From"], { { "session", L["Since Login"] }, { "1h", L["Last Hour"] }, { "15m", L["Last 15 Min"] } },
				L["Since Login: everything you've picked up since you logged in on this character. A /reload doesn't reset it. Use Clear Recent in the section's header to start it over."])
			self:Seg("recentMax", L["Recent Items Shown"], { { 0, L["All"] }, { 8, "8" }, { 16, "16" }, { 32, "32" } })
			-- (2.4.0-beta1, a player's report: keys kept showing in Recent) only on a client with a keyring
			if ns.KEYRING then
				self:Check("recentKeys", L["Keys in Recent Items"], L["Shows a key in Recent Items when you get one. Turn it off to keep your keyring out of Recent Items."])
			end
			-- (2.3.0-beta1, the plain-words pass, batch 5 #4)
			self:Check("splitViewRecentWide", L["Full-Width Recent"], L["Gives Recent Items its own full-width row instead of sharing space with other sections. Works with Split View and Compact View, under Icons View Layout in Settings > Style."],
				layout == "full" and { disabled = true, checked = db.splitViewRecentWide, view = L["Icons view"] } or { view = L["Icons view"] })
		end)
	end
	-- The game's own equipment sets, shown as sections.
	local GS = ns.GearSets
	local have = GS and GS:Available()
	local sets = have and GS:Rebuild() or {}
	-- (2.3.0-beta1, the plain-words pass, batch 5 #5)
	local setsLine = not have and L["Not in this version of the game"]
		or ns.Facts(db.gearSetSections and L["Shown as sections"] or L["Not shown as sections"], #sets == 0 and L["no sets yet"] or ns.LN("%d set", "%d sets", #sets):format(#sets))
	self:More(L["Gear Sets"], setsLine, function()
		if not have then
			-- (2.3.0-beta1, the plain-words pass, batch 5 #5)
			self:Text(L["This version of the game doesn't have equipment sets."])
		else
			self:Text(L["Each of your equipment sets gets its own section, with an Equip button. Items in a set can't be marked as junk and are never suggested for selling or destroying."])
			self:Check("gearSetSections", L["Show Gear Sets as Sections"], L["When off, set items stay in their default sections and are still kept safe."])
			self:Button(L["New Gear Set..."], function() GS:PromptNew() end)
			if #sets == 0 then
				-- (2.3.0-beta1, the plain-words pass, batch 5 #6)
				self:Text(L["No gear sets yet. New Gear Set... saves what you're wearing now, except your shirt and tabard."])
			else
				for _, set in ipairs(sets) do self:GearSetRow(set) end
				self:Text(L["Gear Sets are managed in Blizzard's Equipment Manager."])
			end
		end
	end)
end

-- Your own sections, and moving items between sections.
-- (2.0.0-beta7) Redone to the settled pattern: making and ordering your sections on a plain card; the two ways a
-- section can fill itself, and how an item finds its section, in folded cards.
pages.custom = function(self, db)
	self:Text(L["Make your own sections. Drag an item onto a section's title, or Alt+Left-click it, to move it there. Every copy of the item moves with it."])
	self:Card(L["Custom Sections"])
	-- (1.10.0-beta3) New Section... opens the editor: a name, and rules if you want them
	self:Button(L["New Section..."], function() ns.Sections:EditSection() end)
	-- (1.11.0-beta2) several sections to a sheet at once
	self:Button(L["Sections on a Tab..."], function() ns.Sections:OpenSheetSections() end)
	-- (2.3.0-beta1) and the pinned ones' own switch, said here
	self:Check("showEmptySections", L["Show Empty Custom Sections"], L["Shows your sections even when they're empty, so you can drag items onto them. Pinned sections have their own switch, in Settings > Sections > Pinned Sections."])
	local customs = ns.Sections:Customs()
	if #customs == 0 then
		self:Text(L["No sections yet. New Section... makes one."])
	else
		if #customs > 1 then self:Text(L["If an item fits more than one of your sections, the higher one gets it. Use the arrows to change their order."]) end
		self:CustomSectionHeader()
		for _, c in ipairs(customs) do self:CustomSectionRow(c) end
	end
	self:MovedRow()
	self:Caption(L["More"])
	-- (1.10.0-beta1) sections that fill themselves
	local examples = ns.Sections.EXAMPLES or {}
	self:More(L["Sections That Fill Themselves"], ns.LN("Rules, and %d example to start from", "Rules, and %d examples to start from", #examples):format(#examples), function()
		self:Text(L["A section can also fill itself. Give it rules with the pencil beside it, or Alt+Left-click an item and pick New Section From This Item."])
		-- (1.10.0-beta11, the mockup's "or start from an example") each opens the editor filled in, to look over and create
		self:Text(L["Or start from an example. It opens filled in for you to look over, and nothing is made until you create it:"])
		local list = {}
		for _, ex in ipairs(examples) do
			list[#list + 1] = { ex.name, function() ns.Sections:EditSection(nil, { name = ex.name, rules = ex.rules }) end }
		end
		self:Buttons(list)
	end)
	-- (1.10.0-beta11, the mockup's "How an item finds its section") the order an item is looked at
	-- (2.0.0-beta8) a callout now, the one Sections has: it was a folded card of that name
	self:SectionOrderNote(db)
end

-- (2.0.0-beta7) The Columns pages, redone to the settled pattern: a line saying what the page is for, then its card.
pages.columns = function(self, db)
	-- (2.0.0-beta8, Shweep: "we don't do a good job of explaining all these settings pages really only applies to List
	-- View") the four Columns pages wear a List view tag on their title, and their opening lines name the view
	-- (2.0.0-beta18, Shweep: "List View Rows, I think we could move this to Settings > Columns") List view's rows lead this
	-- page, on a plain card of their own; they were Style's List View Rows card. Row Height lost "(List View)", which
	-- this page's tag says (a search for it still finds the row: its words are in it).
	self:Text(L["How List view looks: its rows and its columns. Choose and order each window's columns in Bag Columns and Bank Columns."])
	if self.filter then self:Head(L["Rows"], { noIcon = true, keywords = "list view rows" })   -- (while searching, its old name finds it)
	else self:Card(L["Rows"], { "List View Rows" }) end
	self:Step("rowHeight", L["Row Height"], 2, "%d")
	self:Check("dense", L["Compact Rows"], L["Shorter rows in List view"])
	self:Check("rtext", L["Color Item Names by Rarity"])
	self:Card(L["Columns"])
	self:Check("itemMenuButton", L["Item Menu Button"], L["Adds three dots to each List view row that open the item menu, like Alt+Left-click."])
end
-- Each window's columns: one list, ticked to show, arrows to reorder.
local function columnsPage(self, db, bank)
	-- (2.0.0-beta7) the list of columns on a plain card under one line; how to resize them, with the button that puts
	-- their widths back, in a folded card; Narrow Windows in another
	-- (2.3.0-beta1, the plain-words pass, batch 7 #4 and #5)
	self:Text((bank and L["Your bank window's columns in List view."] or L["Your bags window's columns in List view. Its Bank tab uses them too."])
		.. " " .. L["Check a column to show it. Item is always shown, but you can move it."])
	self:Card(bank and L["Bank Columns"] or L["Bag Columns"])
	local colsKey, orderKey, widthsKey = bank and "bankCols" or "cols", bank and "bankColOrder" or "colOrder", bank and "bankColWidths" or "colWidths"
	local cols, order = db[colsKey], db[orderKey]
	local colItems = {}
	for _, id in ipairs(order) do
		if id == "n" then colItems[#colItems + 1] = { id = "n", label = L["Item"], checked = true, disabled = true, tip = L["Item is always shown. You can still move it, like the other columns."] }
		elseif id == "ah" then
			-- AH Price: always listed, greyed out until a price addon is installed (1.6.0: Auctionator or Blackthornes Tradeskills).
			local ok = ns.AH:Available()
			colItems[#colItems + 1] = { id = id, label = ns.COL_LABEL[id], checked = ns.IndexOf(cols, id) ~= nil, disabled = not ok,
				tip = ok and (ns.AH:ColumnText() .. " " .. L["Shows the stack's value, or \"-\" when an item hasn't been scanned. Auction Price Source is in Settings > Addon Sources."]) or ns.AH.INSTALL_HINT }
		elseif ns.Columns:Get(id) then
			-- (1.12.0-beta1) a column that shows another addon's answer (Pawn's): always listed, greyed while it has
			-- nothing to show, saying why; its tick is kept either way
			local ok, why = ns.Columns:Available(id)
			colItems[#colItems + 1] = { id = id, label = ns.COL_LABEL[id], checked = ns.IndexOf(cols, id) ~= nil, disabled = not ok,
				tip = ok and ns.Columns:Get(id).tip or why }
		elseif ns.COL_LABEL[id] then colItems[#colItems + 1] = { id = id, label = ns.COL_LABEL[id], checked = ns.IndexOf(cols, id) ~= nil } end
	end
	self:List(colItems,
		function(id, on)
			local i = ns.IndexOf(cols, id)
			if on and not i then table.insert(cols, id) elseif not on and i then table.remove(cols, i) end
			ns:Fire("SETTINGS_CHANGED", colsKey)
		end,
		function(id, delta) local i = ns.IndexOf(order, id); if ns.Move(order, i, i + delta) then ns:Fire("SETTINGS_CHANGED", orderKey) end end)
	self:Caption(L["More"])
	self:More(L["Column Widths"], next(db[widthsKey] or {}) ~= nil and L["Changed by you"] or L["Usual widths"], function()
		self:Text(L["To resize columns, drag the line between two headers: the two columns beside it trade width, and Item fills the rest of the row. Double-click a line to reset both."])
		self:Button(bank and L["Reset Bank Column Widths"] or L["Reset Bags Column Widths"], function() db[widthsKey] = {}; ns:Fire("SETTINGS_CHANGED", widthsKey) end)
	end)
	-- (1.6.0-beta6, Shweep) Narrow Windows: which shown columns a narrow window may set aside, and which goes first. The
	-- ticked ones, in their order, come first; the rest (never set aside: they shrink) follow in the columns' order.
	local asideKey = bank and "bankColAside" or "colAside"
	local aside = db[asideKey]
	local shown = {}
	for _, id in ipairs(order) do if id ~= "n" and id ~= "c" and ns.IndexOf(cols, id) and ns.COL_LABEL[id] and ns.Columns:Usable(id) then shown[#shown + 1] = id end end
	local ticked = {}
	for _, id in ipairs(aside) do if ns.IndexOf(shown, id) then ticked[#ticked + 1] = id end end
	local asideItems = {}
	for i, id in ipairs(ticked) do asideItems[#asideItems + 1] = { id = id, label = ns.COL_LABEL[id], checked = true, noUp = i == 1, noDown = i == #ticked } end
	for _, id in ipairs(shown) do
		if not ns.IndexOf(ticked, id) then asideItems[#asideItems + 1] = { id = id, label = ns.COL_LABEL[id], checked = false, noUp = true, noDown = true } end
	end
	self:More(L["Narrow Windows"], #ticked == 0 and L["Every column shrinks to fit"] or ns.LN("%d column set aside first", "%d columns set aside first", #ticked):format(#ticked), function()
		-- (2.3.0-beta1, the plain-words pass, batch 7 #6)
		self:Text(L["When the window is too narrow for every column, the checked ones are set aside first, top to bottom. The rest shrink to fit."])
		self:Text(L["Item and Qty are always shown."])   -- (1.6.0-beta8, Shweep)
		-- (1.6.0-beta7, the beta6 audit's R3; Shweep's wording) when the kept columns make the window's narrowest width wider
		local need, base = ns.View.MinWidthFor(bank)
		if need > base then self:Text((bank and L["With these columns kept, the bank window can't be narrower than %d pixels."] or L["With these columns kept, the bags window can't be narrower than %d pixels."]):format(need)) end
		if #asideItems > 0 then
			self:List(asideItems,
				function(id, on)
					local i = ns.IndexOf(aside, id)
					if on and not i then table.insert(aside, id) elseif not on and i then table.remove(aside, i) end
					ns:Fire("SETTINGS_CHANGED", asideKey)
				end,
				function(id, delta)
					-- among the ticked columns shown here (the list may also hold columns that are turned off above)
					local vis = {}
					for _, x in ipairs(aside) do if ns.IndexOf(shown, x) then vis[#vis + 1] = x end end
					local i = ns.IndexOf(vis, id); local j = i and i + delta
					if not (j and vis[j]) then return end
					local a, b = ns.IndexOf(aside, vis[i]), ns.IndexOf(aside, vis[j])
					aside[a], aside[b] = aside[b], aside[a]
					ns:Fire("SETTINGS_CHANGED", asideKey)
				end)
		end
	end)
end
pages.bagcols = function(self, db) columnsPage(self, db, false) end
pages.bankcols = function(self, db) columnsPage(self, db, true) end


-- (2.0.0-beta3) whether the windows' tabs show icons right now (Core/TabIcons.lua answers when it can)
local function iconTabsOn()
	local T = ns.TabIcons
	if not T then return false end
	if T.On then return T:On() and true or false end
	return ns.db.tabStyle == "icons" or ns.db.tabStyle == "both"
end
Panel.IconTabsOn = iconTabsOn   -- (2.0.0-beta3, for the tests)

-- (2.0.0-beta7) The Sheets pages, redone to the settled pattern: a line saying what the page is for, then its card.
-- (2.0.0-beta18) The switch is on the Tabs page itself now, so that page has no notice; Bag Tabs, Bank Tabs and Global
-- Inv Tabs keep it, and its button goes to the Tabs page (it went to Style > Tabs).
-- (2.0.0-beta16, Shweep, of No Tabs: "we'll want to make sure there is a disclaimer in the tabs part of settings that
-- they are hidden in Style > Tabs and need to be turned on - if a player goes into any area of Tabs (or its sub
-- settings) under Organize"; of the words, "yes, it's fine but only when it makes sense to show") While the tabs are
-- hidden, each of the four Tabs pages opens with that line and a button that goes there. Global Inv Tabs too: Global
-- Inventory hides its tabs with the rest. Not while the tabs are shown, and not among search results.
local function tabsHiddenNotice(self)
	if not ns.db.tabsHidden or self.filter then return false end
	self:Text(Panel.TABS_HIDDEN, "heading")
	self:Button(L["Open Tabs"], function() Panel:Open("sheets") end)
	return true
end
pages.sheets = function(self, db)
	-- (2.0.0-beta18, Shweep: "moving the new settings for Tabs ... to the primary setting page for Tabs and put it at top of
	-- that page as the primary settings") Tab Type, Tab Position and Tab Placement (beta26; Bottom Tab Placement) lead the page; Tabs Remember
	-- Their View follows, greyed while the tabs are hidden. No notice here: the switch that hides them is right above.
	local hidden = db.tabsHidden == true
	self:Text(L["How your tabs look and where they sit. Choose and order each window's tabs in Bag Tabs and Bank Tabs."])
	self:Card(L["Tabs"], { "Sheets", "Sheet Tabs" })   -- (2.0.0-beta10) "Sheets" until then; "Sheet Tabs", Style's card: links that name them land here
	self:Row("tabStyle")
	self:Indented(function()
		self:Row("tabPosition")
		-- (2.0.0-beta28) Collapsible Tabs and Hide Tabs in Travel Mode, under where the tabs stand
		-- (2.0.0-beta31, Shweep: "wonder if we should show the two secondary tab steps in onboarding slightly indented under
		-- the first"; "and setings?") under Tab Type, one step in, as Quick Setup has them under Tabs: where the tabs stand,
		-- and collapsing them. Hide Tabs in Travel Mode is picture cards now, beside Collapsible Tabs (it works without the
		-- handle, so it is not under it).
		-- (2.0.0-beta32, Shweep on beta31: "Tabs in settings is feeling overwhelming, tons of skeleton graphics and lots of
		-- scrolling"; his pick, "Option A") Tab Type and Tab Position stay on the page; Tab Placement, Collapsible Tabs and
		-- Hide Tabs in Travel Mode fold into Placement and Collapsing, one step in under Tab Type, its line saying how they
		-- stand. Open, Tab Placement's cards, then the two Off and On choices side by side. A link that names any of the
		-- three opens it.
		self:Fold(Panel.PLACEMENT_FOLD, Panel.PlacementSummary(db), function()
			self:Row("tabBottom")
			self:Beside(function() self:Row("tabsCollapsible") end, function() self:Row("tabsTravelHide") end)
		end, { "Tab Placement", "Collapsible Tabs", "Hide Tabs in Travel Mode", Panel.PLACEMENT_FOLD_WAS })
	end)
	-- (2.0.0-beta28, Shweep: "should the header of this maybe changed to \"setup\" since view is just one aspect of it?")
	-- Tabs Remember Their Setup: each keeps its view, sort and sections. It was Tabs Remember Their View.
	self:Check("sheetViews", L["Tabs Remember Their Setup"], hidden and Panel.TABS_HIDDEN_ROW or L["Each tab keeps its own view, sort and sections. The All tab uses the window's."],
		hidden and { disabled = true, checked = db.sheetViews } or nil)
	-- (2.0.0-beta3) icons on tabs, said where the tabs are set up: how to change one when they show
	-- (2.0.0-beta19, Shweep: "shouldn't that part at bottom of tabs be a callout?") a callout at the foot of the page: it
	-- explains, it isn't a setting. It was the card's last line, "Your tabs show icons. To change one, click its icon in
	-- Bag Tabs or Bank Tabs, or right-click the tab itself." (Tab Type, just above, says the tabs show icons.)
	if not hidden and iconTabsOn() then
		self:Note(L["Changing a Tab's Icon"], function()
			self:Text(L["Click a tab's icon in Bag Tabs or Bank Tabs, or right-click the tab itself."])
		end)
	end
end
-- Each window's tabs and saved sheets: one list, like Columns.
-- (2.0.0-beta3) While the tabs show icons, each row of the list shows its tab's icon before its name, and a click on
-- the icon opens the chooser for that tab, as right-clicking the tab does. With names on the tabs the page is as it was.
local function sheetsPage(self, db, bank)
	local icons = iconTabsOn()
	tabsHiddenNotice(self)
	-- (2.3.0-beta1, the plain-words pass, batch 5 #8 and audit #14)
	self:Text((bank and L["Your bank window's tabs."] or L["Your bags window's tabs."]) .. " " .. L["Check a tab to show it. All is always shown, but you can move it. Save tabs of your own from the Filter panel."]
		.. (icons and " " .. L["Click a tab's icon to change it."] or ""))
	self:Card(bank and L["Bank Tabs"] or L["Bag Tabs"], { bank and "Bank Sheets" or "Bag Sheets" })   -- (2.0.0-beta10) the names they had: links still land
	local orderKey, hiddenKey = bank and "bankTabOrder" or "tabOrder", bank and "bankHiddenTabs" or "hiddenTabs"
	local order, hiddenList = db[orderKey], db[hiddenKey]
	local ui = bank and ns.uiBank or ns.ui
	local hidden = {}
	for _, t in ipairs(hiddenList) do hidden[t] = true end
	-- the window whose tabs these are (a sheet of the bank's and a sheet of the bags' with one name are two sheets);
	-- should it not be there, a stand-in that says which of the two it is
	local view
	if bank then view = ns.Window and ns.Window.bank else view = ns.Window and ns.Window.main end
	view = view or { isBank = bank }
	local function chooseIcon(id) if ns.IconPicker then ns.IconPicker:Open(id, view) end end
	local items = {}
	for _, id in ipairs(order) do
		local checked
		if id ~= "All" then checked = not hidden[id] end
		local it = { id = id, label = ns.TAB_LABEL[id] or id, checked = checked }
		if icons then it.icon, it.onIcon, it.iconTip = ns.TabIcons:For(id, view), chooseIcon, L["Choose this tab's icon"] end
		items[#items + 1] = it
	end
	self:List(items,
		function(id, on)
			if id == "All" then return end
			local list = db[hiddenKey]   -- read now, in case the profile's table was replaced
			local i = ns.IndexOf(list, id)
			if on and i then table.remove(list, i) elseif not on and not i then table.insert(list, id) end
			if not on and ui and ui.sheet == id then ui.sheet = "All" end
			ns:Fire("SETTINGS_CHANGED", hiddenKey)
		end,
		function(id, delta) local o = db[orderKey]; local i = ns.IndexOf(o, id); if ns.Move(o, i, i + delta) then ns:Fire("SETTINGS_CHANGED", orderKey) end end)
end
pages.bagsheets = function(self, db) sheetsPage(self, db, false) end

-- (1.9.0-beta6, Shweep: "adding a page to each for Global ... only add what we absolutely must ... each needs a header
-- (with the global icon to make it stand out) explaining that these setting live outside the profile and are
-- universal") Global Inventory's own settings, saved for the account (BagSmithDB.globalInv).
-- (2.0.0-beta7) redone to the settled pattern: that explanation is the page's opening line, and its settings sit on a
-- plain card named for the page (its name is the page's title now, as on every page)
-- While searching, the explanation is the first line of the card, as it was when these pages led with a heading: a
-- search for the page's name shows the card whole, and that these settings live outside your profiles is the first
-- thing it says (1.9.0-beta6, Shweep: "each needs a header ... explaining that these setting live outside the profile").
-- An opening line stands before any card, and a search shows no text that is not part of a card.
-- (2.3.0-beta1, the plain-words pass, batch 4 #6)
local GLOBAL_LINE = L["These apply to Global Inventory, the globe button, on every character. They aren't part of any profile, so switching profile or character doesn't change them."]
-- also (2.0.0-beta10): a name the card had, so a link that says it still lands here
function Panel:GlobalHead(title, _, also)
	if self.filter then self:Card(title); self:Text(GLOBAL_LINE); return end
	self:Text(GLOBAL_LINE)
	self:Card(title, also)
end
local function globalRefresh() ns:Fire("SETTINGS_CHANGED", "globalInv"); ns:RefreshViews(true) end
pages.globalsections = function(self, db)
	self:GlobalHead(L["Global Inv Sections"], "globalsections")
	self:Pick("__globalGrp", L["Open with Sections"], { { "none", L["Combined"] }, { "type", L["By Section"] }, keywords = "all none" })   -- (2.0.0-beta7) picture cards; it was written buttons
	self:Text(L["Global Inventory always uses BagSmith's standard sections in their standard order. Consumables and Gear aren't split, and custom sections, moved items, pinned sections, Favorites, Recent and gear sets don't appear there. Your own section settings apply to your bags and bank."])
end
pages.globalcols = function(self, db)
	self:GlobalHead(L["Global Inv Columns"], "globalcols")
	local G = ns.Inventory:Settings()
	-- (2.3.0-beta1, the plain-words pass, batch 7 #5)
	self:Text(L["Item, Who, Where and Vendor always show, in that order. Check other columns to show them after. The arrows reorder them."])
	-- (1.9.0-beta7, Shweep) AH Price as in Bag Columns: tick it on or off; greyed, saying why, without a price addon
	local function item(id, checked)
		if id == "ah" then
			local ok = ns.AH:Available()
			return { id = id, label = ns.COL_LABEL[id], checked = checked, disabled = not ok,
				tip = ok and (ns.AH:ColumnText() .. " " .. L["Shows the stack's value, or \"-\" when an item hasn't been scanned. Auction Price Source is in Settings > Addon Sources."]) or ns.AH.INSTALL_HINT }
		end
		return { id = id, label = ns.COL_LABEL[id], checked = checked }
	end
	local items = {}
	for _, id in ipairs(G.colOrder) do
		if ns.IndexOf(ns.GLOBAL_COLS, id) then items[#items + 1] = item(id, ns.IndexOf(G.cols, id) ~= nil) end
	end
	for _, id in ipairs(ns.GLOBAL_COLS) do
		if not ns.IndexOf(G.colOrder, id) then table.insert(G.colOrder, id); items[#items + 1] = item(id, false) end
	end
	self:List(items,
		function(id, on)
			local i = ns.IndexOf(G.cols, id)
			if on and not i then table.insert(G.cols, id) elseif not on and i then table.remove(G.cols, i) end
			globalRefresh()
		end,
		function(id, delta)
			-- among the columns listed here (the order also holds the fixed ones and any it doesn't offer)
			local vis = {}
			for _, it in ipairs(items) do vis[#vis + 1] = it.id end
			local i = ns.IndexOf(vis, id); local j = i and i + delta
			if not (j and vis[j]) then return end
			local a, b = ns.IndexOf(G.colOrder, vis[i]), ns.IndexOf(G.colOrder, vis[j])
			G.colOrder[a], G.colOrder[b] = G.colOrder[b], G.colOrder[a]
			globalRefresh()
		end)
	self:Button(L["Reset Global Column Widths"], function() G.colWidths = {}; globalRefresh() end)
end
pages.globalsheets = function(self, db)
	tabsHiddenNotice(self)
	self:GlobalHead(L["Global Inv Tabs"], "globalsheets", { "Global Inv Sheets" })   -- (2.0.0-beta10) the name it had: links still land
	-- (2.3.0-beta1, the plain-words pass, batch 4 #5 and audit #12)
	self:Text(L["Check a tab to show it in Global Inventory. All is always shown, but you can move it. Only the built-in tabs show there, since tabs you make belong to your profile. Bank shows what's in your characters' banks."])
	-- (2.0.0-beta3) its tabs have no icons of their own to choose: they show the ones chosen for the bags' tabs
	if iconTabsOn() then self:Text(L["Global Inventory's tabs wear the same icons as your bags' tabs."]) end
	local G = ns.Inventory:Settings()
	local hidden = {}
	for _, t in ipairs(G.hiddenTabs) do hidden[t] = true end
	local items = {}
	for _, id in ipairs(G.tabOrder) do
		-- (1.12.3, a player's report passed on by Shweep: "When you uncheck these, the check box disappears... It
		-- doesn't on the Bank / Bag ones above it.") A row's tick: nil for All, which is always shown and has no
		-- checkbox; true or false for every other tab. It was written (id ~= "All") and not hidden[id] or nil, which
		-- is nil for a hidden tab as well, so an unticked tab lost its checkbox and could not be ticked again.
		local checked
		if id ~= "All" then checked = not hidden[id] end
		items[#items + 1] = { id = id, label = ns.TAB_LABEL[id] or id, checked = checked }
	end
	self:List(items,
		function(id, on)
			if id == "All" then return end
			local i = ns.IndexOf(G.hiddenTabs, id)
			if on and i then table.remove(G.hiddenTabs, i) elseif not on and not i then table.insert(G.hiddenTabs, id) end
			local V = ns.Window and ns.Window.main
			if not on and V and ns.ui.global and V.st and V.st.sheet == id then V.st.sheet = "All" end
			globalRefresh()
		end,
		function(id, delta) local i = ns.IndexOf(G.tabOrder, id); if ns.Move(G.tabOrder, i, i + delta) then globalRefresh() end end)
end
pages.banksheets = function(self, db) sheetsPage(self, db, true) end

-- (2.0.0-beta7) Redone to the settled pattern: a line saying what the page is for, and its two short cards as one
-- plain card. While searching, a card is a heading: the Filters rows keep the heading they had.
pages.sorting = function(self, db)
	self:Text(L["How your items are sorted and filtered."])
	self:Card(L["Sorting"], { "Filters" })   -- (the headings it took over: links to them land here)
	self:Row("sort")   -- (2.0.0-beta9) written once, in Panel.ROWS: Quick Setup shows it too
	self:Text(L["Click a column header to sort by it. Click again to reverse the order."])
	if self.filter then self:Head(L["Filters"]) end
	self:Check("mergeStacks", L["Merge Stacks"], L["Shows each item once, with its total count"])
	self:Check("hideJunk", L["Hide Junk on the All Tab"], L["Junk stays on its own tab"])
	-- (2.0.0-beta19, Shweep: "yes to both") a callout at the foot of the page, as Tabs' is: it was the card's last line,
	-- "Search shortcuts: boe, bop, new, q:rare, t:herb, il>20."
	self:Note(L["Search Shortcuts"], function()
		self:Text(L["Type one in the search box: boe, bop, new, q:rare, t:herb, il>20."])
	end)
end

-- (2.0.0-beta8) Redone to the settled pattern: a line, its switch on a plain card, and its other two cards folded
-- under the names they had. (It had three headed cards: Advanced, Troubleshooting Commands, Reset.)
pages.advanced = function(self, db)
	self:Text(L["For when something looks wrong, or you want to start over."])
	self:Card(L["Advanced"])
	self:Check("debug", L["Debug Messages in Chat"])
	-- (Hide the Login Message and Show What's New After Updates are on the General page.)
	self:Caption(L["More"])
	self:More(L["Troubleshooting Commands"], "/bs check, /bs errors, /bs dump", function()
		self:Command("/bs check", L["Shows what loaded and what didn't"])
		self:Command("/bs errors", L["Lists errors from this session"])
		self:Command("/bs dump", L["Lists every item with its category"])
	end)
	self:More(L["Reset"], L["Puts this profile back the way BagSmith came"], function()
		-- (2.3.0-beta1, the plain-words pass, batch 8 #3)
		self:Text(L["Puts every setting in this profile back the way BagSmith came, including columns, tabs and colors."])
		self:Button(L["Reset to Defaults"], Panel.ResetToDefaults)   -- (2.0.0-beta9) Quick Setup's first page has it too
	end)
end

------------------------------------------------------------------------
-- About: the icon, the version and release date (read from the TOC), the
-- author's note, and links (shown ready to copy; addons can't open pages).
------------------------------------------------------------------------
local ABOUT_ICON = "Interface\\AddOns\\BagSmith\\Media\\about-icon.tga"
local LINKS = {
	curseforge = { label = "CurseForge", url = "https://www.curseforge.com/wow/addons/bagsmith", icon = "ui-curseforge.tga", tint = { 0.945, 0.392, 0.212 } },
	coffee = { label = L["Buy Me a Coffee"], url = "https://buymeacoffee.com/shweepy", icon = "ui-coffee.tga", tint = { 1, 0.867, 0 } },
	discord = { label = "Discord", url = "https://discord.gg/uYfcHPkcar", icon = "ui-discord.tga" },
	gamepad = { label = "CurseForge", url = "https://www.curseforge.com/wow/addons/bagsmith-gamepad-support", icon = "ui-curseforge.tga", tint = { 0.945, 0.392, 0.212 } },
}
Panel.LINKS = LINKS
Panel.ABOUT_ME = {
	L["I'm Shweep. I've been playing WoW on and off since December 2005, so Azeroth has been part of my life for a pretty ridiculous amount of time at this point. I know plenty of you can say the same."],
	L["I spend my days building software and my evenings tinkering with side projects, playing board games, and getting lost in the occasional RPG."],
	L["I started building BagSmith because not many bag addons make it easy to look past the icons. I figured if it solved a problem for me, it might help someone else too."],
	L["If it saves you some frustration and you feel like buying me a coffee, it helps fuel more updates and fixes. If you can't, no worries at all. Bug reports, feature ideas, and kind words are just as appreciated."],
}
-- (2.0.0-beta1, Shweep, 29 Nov: "want 2.0.0 to add to about a Contrib ty to Jeor - can be a small bullet point kinda
-- line") One line each, under their own small heading at the end of the page.
-- (2.0.0-beta2, Shweep on beta1: "Jeor's name should have a distinct color and the hyphen before it looks oddd") each a
-- name and a sentence; the name in Panel.NAME_COLOR, nothing before it.
Panel.CONTRIBUTORS = {
	-- (2.0.0-beta3, Shweep: "can we shorten the contrib line for Jeor and keep it simple")
	{ "Jeor", L["thank you for the code you've contributed."] },
	-- (2.5.0-beta18, Shweep: "Let's add Teozard to the Contributor section after Jeor") All Tab Shows Combined and the
	-- Recent tab (Shweep8/bagsmith#39 and #40)
	{ "Teozard", L["thank you for the code you've contributed."] },
}
-- (2.5.0-beta22, Shweep: "a credit is added as a new part of about under contribs that is general credits "Special
-- Thanks" for final version for legendiguess and how much help they were with testing gamepad") Its own small heading
-- after Contributors: a name in Panel.NAME_COLOR, then what for. (Shweep on the first wording: "Can be more simple name
-- followed by - GamePad Testing")
Panel.SPECIAL_THANKS = {
	{ "legendiguess", L["Gamepad Testing"] },   -- (2.5.0-beta23, Shweep: "Gamepad with a lowercase p next time")
}
local MONTHS = { L["January"], L["February"], L["March"], L["April"], L["May"], L["June"], L["July"], L["August"], L["September"], L["October"], L["November"], L["December"] }
-- "Version 0.13.2, released October 14, 2026" (the date is set in the TOC at each release).
function Panel:VersionLine()
	local version = tostring(ns.version or "?")
	local raw = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "X-Date")
	local y, m, d = tostring(raw or ""):match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	if y and MONTHS[tonumber(m)] then return L["Version %s, released %s %d, %s"]:format(version, MONTHS[tonumber(m)], tonumber(d), y) end
	return L["Version %s"]:format(version)
end
local function linkButton(parent, key)
	local link = LINKS[key]
	local b = ns.TextButton(parent, link.label, 120, function() ns.ShowLink(link.label, link.url) end)
	b:SetHeight(24)
	b.icon = b:CreateTexture(nil, "OVERLAY")
	b.icon:SetSize(16, 16); b.icon:SetPoint("LEFT", b, "LEFT", 8, 0)
	b.icon:SetTexture("Interface\\AddOns\\BagSmith\\Media\\" .. link.icon)
	if link.tint then b.icon:SetVertexColor(link.tint[1], link.tint[2], link.tint[3]) end
	b.label:ClearAllPoints(); b.label:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
	b:SetWidth(8 + 16 + 6 + math.ceil(b.label:GetStringWidth()) + 12)
	b.riders = { b.icon }
	b.tip = link.url
	b.linkKey = key
	return b
end
function Panel:About()
	local w = acquire(self, "about", function(p)
		local w = CreateFrame("Frame", nil, p)
		-- The icon, framed like the bags. The texture is the backpack lifted
		-- from the art onto an even dark background (no trace of the art's own
		-- silver border), evenly padded. Modern: the bags' shaded frame.
		-- Classic: the frame of Blizzard's bag slots (the same art as the Bag
		-- Bar), which is drawn for slots this size; the item frame drawn for
		-- small icons looked uneven when enlarged.
		w.icon = w:CreateTexture(nil, "ARTWORK"); w.icon:SetSize(52, 52); w.icon:SetPoint("TOPRIGHT", -6, -6)
		w.icon:SetTexture(ABOUT_ICON); w.icon:SetTexCoord(0, 1, 0, 1)
		w.iconEdge = w:CreateTexture(nil, "BACKGROUND", nil, -1); w.iconEdge:SetTexture("Interface\\Buttons\\WHITE8X8")
		w.iconEdge:SetPoint("TOPLEFT", w.icon, "TOPLEFT", -2, 2); w.iconEdge:SetPoint("BOTTOMRIGHT", w.icon, "BOTTOMRIGHT", 2, -2)
		w.iconBG = w:CreateTexture(nil, "BACKGROUND", nil, 0); w.iconBG:SetTexture("Interface\\Buttons\\WHITE8X8")
		w.iconBG:SetPoint("TOPLEFT", w.icon, "TOPLEFT", -1, 1); w.iconBG:SetPoint("BOTTOMRIGHT", w.icon, "BOTTOMRIGHT", 1, -1)
		w.iconFrame = w:CreateTexture(nil, "OVERLAY", nil, 2)
		w.iconFrame:SetPoint("CENTER", w.icon, "CENTER")
		w.title = w:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); w.title:SetPoint("TOPLEFT", 2, -6)
		w.version = fs(w)
		w.curseforge = linkButton(w, "curseforge")
		w.meHead = fs(w); w.supportHead = fs(w)
		w.paras = {}
		for i = 1, #Panel.ABOUT_ME do w.paras[i] = fs(w); w.paras[i]:SetJustifyH("LEFT") end
		w.supportText = fs(w); w.supportText:SetJustifyH("LEFT")
		w.coffee = linkButton(w, "coffee")
		w.discord = linkButton(w, "discord")
		w.contribHead = fs(w); w.contribs = {}
		for i = 1, #Panel.CONTRIBUTORS do w.contribs[i] = fs(w); w.contribs[i]:SetJustifyH("LEFT") end
		w.thanksHead = fs(w); w.thanks = {}   -- (2.5.0-beta22) Special Thanks
		for i = 1, #Panel.SPECIAL_THANKS do w.thanks[i] = fs(w); w.thanks[i]:SetJustifyH("LEFT") end
		return w
	end)
	local s = Skins:Current()
	local classic = ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()
	if classic and not w.iconFrameSet and ns.BagBar then
		local art = ns.BagBar:SlotFrameArt()
		if art.atlas then w.iconFrame:SetAtlas(art.atlas) else w.iconFrame:SetTexture(art.file) end
		w.iconFrameSet = true
	end
	-- Classic: the icon sits inside the bag-slot frame's opening (the frame's
	-- cut corners and gold rim drawn over its edges), like an item in a bag
	-- slot; Modern: the icon at full size in the shaded frame.
	if classic then
		w.iconFrame:SetSize(58, 58)
		w.icon:SetSize(48, 48); w.icon:ClearAllPoints(); w.icon:SetPoint("TOPRIGHT", -7, -7)
	else
		w.icon:SetSize(52, 52); w.icon:ClearAllPoints(); w.icon:SetPoint("TOPRIGHT", -6, -6)
	end
	w.iconFrame:SetShown(classic and true or false)
	w.iconEdge:SetShown(not classic); w.iconBG:SetShown(not classic)
	w.iconEdge:SetVertexColor(1, 1, 1, 0.14); w.iconBG:SetVertexColor(0, 0, 0, 0.6)
	w.title:SetText(L["About BagSmith"]); w.title:SetTextColor(unpack(s.heading))
	w.version:ClearAllPoints(); w.version:SetPoint("TOPLEFT", w.title, "BOTTOMLEFT", 0, -6)
	w.version:SetText(self:VersionLine()); w.version:SetTextColor(Skins:Color("muted"))
	w.curseforge:ClearAllPoints(); w.curseforge:SetPoint("TOPLEFT", w.version, "BOTTOMLEFT", -2, -8)
	local y = 6 + 22 + 6 + FONT_H + 8 + 24 + 22
	y = math.max(y, 2 + 56 + 12)
	local textW = rowW - 4
	-- About Me
	w.meHead:ClearAllPoints(); w.meHead:SetPoint("TOPLEFT", 2, -y)
	w.meHead:SetText(L["About Me"]); w.meHead:SetTextColor(Skins:Accent())
	y = y + FONT_H + 8
	for i, para in ipairs(w.paras) do
		para:ClearAllPoints(); para:SetPoint("TOPLEFT", 2, -y)
		para:SetText(Panel.ABOUT_ME[i]); para:SetTextColor(Skins:Color("text"))
		y = y + wrapText(para, textW) + 10
	end
	-- Support & Community
	y = y + 10
	w.supportHead:ClearAllPoints(); w.supportHead:SetPoint("TOPLEFT", 2, -y)
	w.supportHead:SetText(L["Support & Community"]); w.supportHead:SetTextColor(Skins:Accent())
	y = y + FONT_H + 8
	w.supportText:ClearAllPoints(); w.supportText:SetPoint("TOPLEFT", 2, -y)
	w.supportText:SetText(L["Join the Discord to talk about BagSmith, share feedback, report bugs and suggest features."])
	w.supportText:SetTextColor(Skins:Color("muted"))
	y = y + wrapText(w.supportText, textW) + 10
	w.coffee:ClearAllPoints(); w.coffee:SetPoint("TOPLEFT", 0, -y)
	w.discord:ClearAllPoints(); w.discord:SetPoint("LEFT", w.coffee, "RIGHT", 8, 0)
	y = y + 24 + 10
	-- Contributors (2.0.0-beta1)
	y = y + 10
	w.contribHead:ClearAllPoints(); w.contribHead:SetPoint("TOPLEFT", 2, -y)
	w.contribHead:SetText(L["Contributors"]); w.contribHead:SetTextColor(Skins:Accent())
	y = y + FONT_H + 8
	for i, line in ipairs(w.contribs) do
		line:ClearAllPoints(); line:SetPoint("TOPLEFT", 2, -y)
		line:SetText(Panel.NAME_COLOR .. Panel.CONTRIBUTORS[i][1] .. "|r: " .. Panel.CONTRIBUTORS[i][2]); line:SetTextColor(Skins:Color("text"))
		y = y + wrapText(line, textW) + 6
	end
	-- Special Thanks (2.5.0-beta22)
	y = y + 4 + 10
	w.thanksHead:ClearAllPoints(); w.thanksHead:SetPoint("TOPLEFT", 2, -y)
	w.thanksHead:SetText(L["Special Thanks"]); w.thanksHead:SetTextColor(Skins:Accent())
	y = y + FONT_H + 8
	for i, line in ipairs(w.thanks) do
		line:ClearAllPoints(); line:SetPoint("TOPLEFT", 2, -y)
		line:SetText(Panel.NAME_COLOR .. Panel.SPECIAL_THANKS[i][1] .. "|r - " .. Panel.SPECIAL_THANKS[i][2]); line:SetTextColor(Skins:Color("text"))
		y = y + wrapText(line, textW) + 6
	end
	y = y + 4
	w:SetHeight(y)
	self.y = self.y + y
end
------------------------------------------------------------------------
-- Plugins: separate optional addons that use BagSmith.API. Discovery and
-- status come from the API's cached model (refreshed when Settings opens
-- and after a toggle here), never from rendering. Enable/disable is the
-- game's addon state for this character and takes effect after a reload
-- the user asks for; nothing is hot-unloaded and nothing reloads by itself.
------------------------------------------------------------------------
local function pluginAPI() return ns.API end
-- One compact row per discovered plugin: name, version, author (with the curated Official badge), description,
-- status in plain words, an enable/disable box, and Options only when an active plugin registered one.
function Panel:PluginRow(item)
	local e, st = item.entry, item.status
	local w = acquire(self, "plug", function(p)
		local r = CreateFrame("Frame", nil, p); r:SetSize(ROW_W, LINE)
		r.text = fs(r); r.text:SetPoint("TOPLEFT", 2, -6)
		r.meta = fs(r); r.meta:SetPoint("TOPLEFT", 2, -(6 + FONT_H + 2))
		r.help = fs(r)
		r.status = fs(r)
		r.box = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate"); r.box:SetSize(24, 24)
		r.box:SetScript("OnClick", function(b)
			local row = b:GetParent()
			local ok, codeOrState, msg = pluginAPI():SetPluginEnabled(row.addon, b:GetChecked() and true or false)   -- by the addon folder: the row's canonical identity
			if not ok then ns:Print(L["Plugins: %s"], tostring(msg)); pluginAPI():RefreshPlugins() end
			Panel:Refresh()
		end)
		r.options = ns.TextButton(r, L["Options"], 80, function(b) local row = b:GetParent(); Panel:ShowPluginOptions(row.pluginId, row.addon) end)
		r.options:SetHeight(22)
		return r
	end)
	local skin = Skins:Current()
	-- recycled rows start clean
	w.pluginId, w.addon = e.id, e.addon
	w.text:SetWordWrap(false); w.meta:SetWordWrap(false)
	-- the title and meta lines stop short of every control shown on the right (checkbox and, when offered, Options)
	local controlsW = 40 + (st.options and 90 or 0)
	w.text:SetText(e.title ~= "" and e.title or e.addon); w.text:SetTextColor(Skins:Color("text")); w.text:SetWidth(rowW - controlsW)
	local meta = {}
	if e.version ~= "" then meta[#meta + 1] = "v" .. e.version end
	if e.author ~= "" then meta[#meta + 1] = L["by %s"]:format(e.author) end
	if e.official then meta[#meta + 1] = L["Official"] end
	w.meta:SetText(table.concat(meta, "  |  ")); w.meta:SetTextColor(unpack(e.official and skin.heading or skin.muted)); w.meta:SetWidth(rowW - controlsW)
	local y = math.max(6 + FONT_H + 2 + FONT_H + 4, 4 + 24 + 8)   -- below the title and meta lines, and below the controls
	w.help:ClearAllPoints(); w.help:SetPoint("TOPLEFT", 2, -y)
	if e.notes ~= "" then w.help:SetText(e.notes); w.help:SetTextColor(Skins:Color("muted")); y = y + wrapText(w.help, rowW - 4) + 2; w.help:Show() else w.help:SetText(""); w.help:Hide() end
	w.status:ClearAllPoints(); w.status:SetPoint("TOPLEFT", 2, -y)
	local label = (st.pending and L["Status: %s  (reload required)"] or L["Status: %s"]):format(tostring(st.text))
	w.status:SetText(label)
	w.status:SetTextColor(unpack((st.state == "failed" or st.problem) and (skin.warning or skin.heading) or skin.text))
	y = y + wrapText(w.status, rowW - 4) + 4
	w.box:ClearAllPoints(); w.box:SetPoint("TOPRIGHT", 0, -4)
	w.box:SetChecked(st.enabled == "enabled")
	local canToggle = (st.enabled == "enabled" and st.canDisable) or (st.enabled ~= "enabled" and st.canEnable)
	if canToggle then w.box:Enable(); w.box:Show() else w.box:Disable(); if st.manageElsewhere or st.enabled == nil then w.box:Hide() else w.box:Show() end end
	w.options:ClearAllPoints(); w.options:SetPoint("TOPRIGHT", -30, -4)
	if st.options then w.options:Show(); w.options:SetActive(false) else w.options:Hide() end
	w:SetHeight(y + 4)
	self.y = self.y + w:GetHeight()
end
-- The one pending notice and its reload control.
function Panel:PluginNotice(count)
	local w = acquire(self, "pnotice", function(p)
		local r = CreateFrame("Frame", nil, p); r:SetSize(ROW_W, LINE)
		r.text = fs(r); r.text:SetPoint("TOPLEFT", 2, -6)
		r.btn = ns.TextButton(r, L["Reload UI"], 100, function()
			local ok, _, msg = pluginAPI():RequestReload()
			if not ok then ns:Print(L["Plugins: %s"], tostring(msg)) end
		end)
		r.btn:SetHeight(22); r.btn:SetPoint("TOPRIGHT", 0, -4)
		return r
	end)
	local char = (ns.API and ns.API:CharacterName()) or L["this character"]
	w.text:SetText(ns.LN("%d change to plugin addons for %s takes effect after you reload the interface. Nothing has stopped or started yet.", "%d changes to plugin addons for %s take effect after you reload the interface. Nothing has stopped or started yet.", count):format(count, char))
	w.text:SetTextColor(Skins:Color("text"))
	local h = wrapText(w.text, rowW - 120)
	w.btn:SetActive(false)
	w:SetHeight(math.max(h + 12, 30))
	self.y = self.y + w:GetHeight()
end
-- A curated featured entry (a display convention: known IDs from core, not self-declared metadata).
-- The project link sits top right in the About page's style; the Discord link (the same button About uses)
-- bottom right; the description runs between them, never under either.
function Panel:FeaturedCard(info)
	local w = acquire(self, "feat", function(p)
		local r = CreateFrame("Frame", nil, p); r:SetSize(ROW_W, LINE)
		r.text = fs(r); r.text:SetPoint("TOPLEFT", 2, -6)
		r.help = fs(r)
		r.link = linkButton(r, "gamepad"); r.link:SetPoint("TOPRIGHT", 0, -4)
		r.discord = linkButton(r, "discord"); r.discord:SetPoint("BOTTOMRIGHT", 0, 6)
		return r
	end)
	local linkW = w.link:GetWidth()
	w.text:SetWordWrap(false); w.text:SetText(info.title); w.text:SetTextColor(Skins:Color("text")); w.text:SetWidth(rowW - linkW - 12)
	local top = math.max(6 + FONT_H + 4, 4 + 24 + 6)
	w.help:ClearAllPoints(); w.help:SetPoint("TOPLEFT", 2, -top)
	w.help:SetText(info.text); w.help:SetTextColor(Skins:Color("muted"))
	local h = wrapText(w.help, rowW - 4)
	w.helpTop = top
	w.link:SetActive(false); w.discord:SetActive(false)
	w:SetHeight(top + h + 8 + 24 + 6)   -- room for the Discord button under the description
	self.y = self.y + w:GetHeight()
end
pages.plugins = function(self, db)
	local api = pluginAPI()
	local list = api and api:PluginList() or {}
	local char = (api and api:CharacterName()) or L["this character"]
	-- (2.0.0-beta8) redone to the settled pattern: a line, the installed plugins on a plain card, the featured one on a
	-- card of its own under a quiet caption, and how to build one, which is not a setting, as a callout
	self:Text(L["Optional add-ons that build on BagSmith."])
	self:Card(L["Installed plugins"])
	local pending = 0
	for _, item in ipairs(list) do if item.status.pending then pending = pending + 1 end end
	if #list == 0 then
		-- (2.0.0-beta8) shorter: the page's opening line now says what plugins are
		self:Text(L["No plugins installed yet."])
	else
		-- (2.3.0-beta1, the plain-words pass, audit #20, as batch 5 #5)
		if api and not api:CanToggle() then self:Text(L["This version of the game offers no addon enable controls here: use the game's AddOns screen to enable or disable plugins. Their status is shown below."])
		else self:Text(L["Enabling or disabling a plugin here applies to %s only and takes effect after you reload the interface."]:format(char)) end
		if pending > 0 then self:PluginNotice(pending) end
		for _, item in ipairs(list) do self:PluginRow(item) end
	end
	-- (2.5.0-beta1, Shweep: "in beta 1 also remove info about gamepad plug within plugin area") No featured plugin: the
	-- Gamepad companion is retired, controller support is built into BagSmith itself (Core/Controller.lua).
	-- (2.0.0-beta31, the 2.1.0 list, Shweep: "can we make sure the plugin page also has a brief outline of what can done
	-- w/ plugins") what a plugin can do, as a callout: it explains, it isn't a setting. Nothing is said about what one
	-- can't do: the API gives no item actions, but a plugin is an addon and can call the game itself.
	self:Note(L["What plugins can do"], function()
		self:Text(L["Add marks to your item icons, like an upgrade arrow or a badge."])
		self:Text(L["Add a column of their own to List view."])
		self:Text(L["Bring auction prices from another addon."])
		self:Text(L["Add their own options on this page, and their own /bs commands."])
	end)
	-- (2.0.0-beta31) where the guide is: the public source's docs folder ("docs/plugins" is a folder of the private
	-- repository, not of the source players can see)
	self:Note(L["Build a plugin"], function()
		self:Text(L["Want to build on BagSmith? The guide and a starter plugin are in the docs folder on GitHub."])
	end)
end
-- A plugin's options page, drawn by the plugin's registered render function through a small bridge of core
-- rows. Never rendered by search (it is not a sidebar page), so options callbacks never run from enumeration.
function Panel:ShowPluginOptions(id, addon)
	self.pluginPage, self.pluginPageAddon = id, addon
	self:ShowPage("pluginoptions")
end
pages.pluginoptions = function(self, db)
	local api = pluginAPI()
	local p = api and api:Plugin(self.pluginPage or "")
	if p and self.pluginPageAddon and p.addon ~= self.pluginPageAddon then p = nil end   -- the registration must be this row's addon
	self:Button(L["Back to Plugins"], function() Panel:ShowPage("plugins") end)
	if not (p and p.state == "active" and p.options) then self:Head(L["Plugin options"]); self:Text(L["This plugin has no options, or is not active."]); return end
	self:Head(p.options.title)
	local panel = self
	local id = p.id
	-- Every plugin callback a widget holds runs through the API's guarded dispatch: the plugin must still be
	-- active at the click (not merely when the page was drawn), and an error fails the plugin through its one
	-- terminal path, after which the page is redrawn and these widgets are gone.
	local function guarded(what, fn, ...)
		local ok, code, err = api:Invoke(id, "options " .. what, fn, ...)
		if not ok then ns:NextFrame("settings:plugin-failed", function() Panel:Refresh() end) end
		return ok, code, err
	end
	local ui = {}
	function ui:Head(text) panel:Head(tostring(text)) end
	function ui:Text(text) panel:Text(tostring(text)) end
	function ui:Check(label, help, get, set)
		local c = acquire(panel, "check", function(pp)
			local w = CreateFrame("Frame", nil, pp); w:SetSize(ROW_W, LINE)
			w.text = fs(w); w.help = fs(w)
			w.box = CreateFrame("CheckButton", nil, w, "UICheckButtonTemplate"); w.box:SetSize(24, 24)
			w.box:SetScript("OnClick", function(b) local row = b:GetParent(); if row.onSet then row.onSet(b:GetChecked() and true or false) else ns:Set(row.key, b:GetChecked() and true or false) end end)
			return w
		end)
		c.key = nil
		c.onSet = function(v) local ok = guarded("setter", set, v); if ok then Panel:Refresh() end end
		local cy = layoutRow(c, tostring(label), help and tostring(help) or nil, 24, 24)
		c.box:ClearAllPoints(); c.box:SetPoint("TOPRIGHT", 0, cy)
		local okG, v = guarded("getter", get)   -- Invoke returns (true, value) on success and (false, code, message) on failure
		if okG then c.box:SetChecked(v and true or false); c.box:Enable()
		else c.box:SetChecked(false); c.box:Disable(); c.help:SetText(L["This option could not be read; the plugin has been stopped."]); c.help:Show() end
		panel.y = panel.y + c:GetHeight()
	end
	function ui:Button(label, onClick) panel:Button(tostring(label), function() guarded("button", onClick) end) end
	local okR = guarded("render", p.options.render, ui)
	if not okR then self:Text(L["This plugin's options failed to draw; the plugin has been stopped."]) end
end
-- A plugin failing while its options page is open: the page is redrawn so its widgets no longer carry plugin code.
ns:OnSignal("PLUGIN_STATE_CHANGED", function(id)
	if Panel.frame and Panel.frame:IsShown() then Panel:Refresh() end
end)
-- Core check rows made by ns:Set keep that path; a plugin check row has onSet instead (the shared pool).
pages.about = function(self) self:About() end

function Panel:Refresh()
	if not self.frame or not self.frame:IsShown() then return end
	self.counts, self.y = {}, 4
	self.card, rowX, rowW, indent = nil, 0, ROW_W, 0
	self.openSpan = nil   -- (2.5.0-beta14) drawn again with the page
	for _, pool in pairs(self.pools) do for _, w in ipairs(pool) do w:Hide() end end
	-- (1.11.0-beta4, Shweep: "should we always show the full version number in top left?", "Header is fine for 1.11")
	-- the version as the TOC has it, a beta's suffix included, in the muted line beside the title, before the profile:
	-- a screenshot of Settings then says which build it is. (In the Classic look that line sits under the title strip.)
	-- (2.0.0-beta1, Shweep: "footer in 2.0") the version moves to the footer; the header keeps the profile
	self.frame.sub:SetText(L["Profile: %s"]:format(ns.profileName))
	if self.frame.version then self.frame.version:SetText("BagSmith " .. tostring(ns.version or "?")) end
	local fn = pages[self.page] or pages.profile
	-- (2.0.0-beta9) Quick Setup draws its step in this window, with these same rows
	if self.wizard then self.wizard:Draw(self, ns.db)
	elseif self.query then self:RefreshSearch(ns.db) else self:MainPageTitle(self.page); fn(self, ns.db) end
	self:CloseCard()
	self.frame.child:SetHeight(self.y + 10)
	self.frame.child:SetWidth(ROW_W)
	-- The scrollbar only when the page is taller than the window.
	local sb, h = self.scroll and self.scroll.ScrollBar, self.scroll and self.scroll:GetHeight()
	if sb and h and h > 0 then
		local need = self.y + 10 > h + 1
		sb:SetShown(need)
		if not need then self.scroll:SetVerticalScroll(0) end
		self:SyncHeadShade()   -- (1.9.0-beta20)
	end
	if ns.Classic then ns.Classic:DressButtons(self.frame) end   -- new rows match the current skin
end

-- (1.9.0-beta10, Shweep: "Each primary area now also gets a primary header with icon beside it at top, don't add too
-- much wasted space below") A main page's name and icon above its first section, snug against it. Pages under another
-- already lead with theirs on their first heading.
function Panel:MainPageTitle(page)   -- (not PageTitle: search results' page labels, below)
	local icon = Panel.PAGE_ICON[page]
	local label
	-- (2.0.0-beta7) the pages under Sections, Columns and Sheets too: redone, they no longer lead with a heading of
	-- their own that carried their name and icon, so they take the title every other page has
	for _, p in ipairs(PAGES) do if p[1] == page then label = p[2] end end
	-- (2.0.0-beta8) the two Helpers' pages are redone and take the title every page has; they led with a heading that
	-- carried their name and icon, and had no title, until then
	if not (icon and label) then return end
	local t = acquire(self, "pagetitle", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, 24)
		w.icon = w:CreateTexture(nil, "ARTWORK"); w.icon:SetSize(18, 18)
		w.text = fs(w, "GameFontNormalLarge")   -- (the icon and the name are placed below, each time: one page's icon is nudged)
		return w
	end)
	t.page = page
	t.icon:SetTexture(icon); Panel.IconColor(t.icon, true)
	t.text:SetText(label); t.text:SetTextColor(Skins:Color("heading"))
	-- (2.0.0-beta7) Bag Columns and Bag Sheets wear the BagSmith mark, whose art sits a touch high in its square
	-- (1.9.0-beta9, Shweep: "BagSmith icon is not centered vertically well"): a pixel lower here, as on the headings
	-- those pages led with and as in the list, the name staying on the row's middle line
	local nudge = Panel.ICON_NUDGE[icon] or 0
	t.icon:ClearAllPoints(); t.icon:SetPoint("LEFT", 2, nudge)
	t.text:ClearAllPoints(); t.text:SetPoint("LEFT", t.icon, "RIGHT", 7, 0 - nudge)
	-- (2.0.0-beta8) the Columns pages say which view they are for
	Panel.ViewTag(t, Panel.PAGE_VIEW[page], t.text, (t.text:GetStringWidth() or 0) + 10)
	Panel.PageNote(t, page)   -- (2.0.0-beta39)
	self.y = self.y + 18
end
-- (2.0.0-beta39, Shweep: "a small red "Reminder: Tabs are currently set to hide in Travel Mode (icon)" when applicable as I
-- fear a player forgetting and thinking there is a bug when they can't make them show up w/out leaving travel mode"; his
-- pick, at the right of the title's line; "also from that setting page them finding where to undo it") A page's reminder,
-- at the right end of its title's line: words in a soft red and an icon, a link to the setting it is about. PAGE_NOTE[page]
-- says it, or nil when there is nothing to remind.
Panel.REMINDER_COLOR, Panel.REMINDER_HOT = { 0.91, 0.36, 0.31 }, { 1, 0.52, 0.46 }
Panel.TRAVEL_REMINDER = L["Reminder: Tabs are currently set to hide in Travel Mode"]
Panel.TRAVEL_REMINDER_FOLD = L["Reminder: Tabs are currently set to collapse in Travel Mode"]   -- (beta40: with the handle)
Panel.TRAVEL_REMINDER_TIP = L["Click to show the setting."]
Panel.PAGE_NOTE = {
	-- Hide Tabs in Travel Mode on, and the tabs not off (No Tabs): the link opens Placement, Collapsing & Hiding at it
	sheets = function(db)
		if not (db and db.tabsTravelHide and not db.tabsHidden) then return nil end
		local text = Panel.TravelCollapses(db) and Panel.TRAVEL_REMINDER_FOLD or Panel.TRAVEL_REMINDER
		return { text = text, icon = Panel.SIGNPOST, tip = Panel.TRAVEL_REMINDER_TIP,
			go = function() Panel:Open("sheets", "Hide Tabs in Travel Mode") end }
	end,
}
function Panel.PageNote(t, page)
	local fn = Panel.PAGE_NOTE[page]
	local note = fn and fn(ns.db)
	if not note then if t.note then t.note:Hide() end return end
	local b = t.note
	if not b then
		b = CreateFrame("Button", nil, t); b:SetHeight(18)
		b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(14, 14); b.icon:SetPoint("RIGHT", 0, 0)
		b.label = fs(b, "GameFontHighlightSmall", "RIGHT"); b.label:SetPoint("RIGHT", b.icon, "LEFT", -5, 0)
		b.line = b:CreateTexture(nil, "ARTWORK"); b.line:SetTexture("Interface\\Buttons\\WHITE8X8"); b.line:SetHeight(1)
		b.line:SetPoint("TOPLEFT", b.label, "BOTTOMLEFT", 0, -1); b.line:SetPoint("TOPRIGHT", b.label, "BOTTOMRIGHT", 0, -1)
		b.isLink = true
		function b:Paint(hot)
			local c = hot and Panel.REMINDER_HOT or Panel.REMINDER_COLOR
			self.label:SetTextColor(c[1], c[2], c[3]); self.icon:SetVertexColor(c[1], c[2], c[3], 1)
			self.line:SetVertexColor(c[1], c[2], c[3], 1); self.line:SetShown(hot and true or false)
		end
		b:SetScript("OnEnter", function(self)
			self:Paint(true)
			if self.tip and ns.HelpTipsOK and ns.HelpTipsOK() then
				GameTooltip:SetOwner(self, "ANCHOR_TOP"); ns.TipText(GameTooltip, self.tip); GameTooltip:Show()
			end
		end)
		b:SetScript("OnLeave", function(self) self:Paint(false); GameTooltip:Hide() end)
		b:SetScript("OnClick", function(self) if self.go then self.go(self) end end)
		t.note = b
	end
	b.label:SetText(note.text); b.icon:SetTexture(note.icon); b.tip, b.go = note.tip, note.go
	b:SetWidth(math.ceil(b.label:GetStringWidth() or 0) + 5 + 14)
	b:ClearAllPoints(); b:SetPoint("RIGHT", t, "RIGHT", -2, 0)
	b:Paint(false); b:Show()
end

-- (1.8.0-beta18) Open Settings on a page, scrolled to a heading on it when one is named (What's New's links). A heading
-- the page doesn't have leaves it at the top.
-- (2.0.0-beta18) Headings that left a page for another, so a link written for the old place lands on the new one:
-- Style's Tabs card (once Sheet Tabs) is the Tabs page's card, and its List View Rows is Columns' Rows card.
Panel.MOVED = { look = { ["tabs"] = "sheets", ["sheet tabs"] = "sheets", ["list view rows"] = "columns" },
	-- (2.3.0-beta4) Item Icons' cards that went to its sub-pages
	icons = { ["special bag slot indicators"] = "specialbags", ["special bags"] = "specialbags", ["marks"] = "iconcorners", ["icon corners"] = "iconcorners" } }
function Panel:Open(page, heading)
	local moved = heading and Panel.MOVED[page] and Panel.MOVED[page][heading:lower()]
	if moved then page = moved end
	if not pages[page] then return false end
	if not (self.frame and self.frame:IsShown()) then self:Show() end
	if self.frame.Raise then self.frame:Raise() end
	self.seek, self.seekIn, self.seekY = heading and ns.Lower(heading) or nil, heading and ns.Lower(L[heading]) or nil, nil
	self.moreSought = nil
	self:ShowPage(page)
	-- (2.0.0-beta2) the heading was a folded More card: opening it folded the card that was open, which this pass had
	-- already drawn open above it. Drawn once more, so the page and the place scrolled to are as they now stand.
	if self.moreSought then self.moreSought = nil; self.seekY = nil; self:Refresh() end
	local y = self.seekY
	self.seek, self.seekIn, self.seekY = nil, nil, nil
	if y and self.scroll then
		local room = math.max(0, (self.frame.child:GetHeight() or 0) - (self.scroll:GetHeight() or 0))
		self.scroll:SetVerticalScroll(math.max(0, math.min(room, y - 4)))
		self:SyncHeadShade()   -- (1.9.0-beta20)
	end
	return true, y
end

-- The profile segment writes a fake key; intercept it.
local origSet = ns.Set
-- (2.0.1-beta1, a player's report on 2.0.0: "the bank seems to ignore display settings (comes up as a list when item
-- icons and categories are selected)"; Shweep's pick, A) Quick Setup's View and Sections answers are how you want to see
-- your items, so there they set the bank window's own as well. Picked in Settings, the same rows set the bags only, and
-- say so (their settingsHelp). The bank window's own buttons still change the bank alone.
local QS_BANK = { view = "bankView", grp = "bankGrp" }
Panel.QS_BANK = QS_BANK
function ns:Set(key, value, silent)
	if key == "__profile" then local ok, err = ns.Profiles:Use(value); if not ok then ns:Print(err) end return ok end
	-- When the Main Window Opens: two stored switches behind one choice.
	-- (1.9.0-beta14) Global Inventory's window size, from Settings > Windows
	local g = GLOBAL_STEP[key]
	if g then
		local v = tonumber(value)
		if not v or not ns.Inventory then return false end
		v = math.max(g[2], math.min(g[3], math.floor(v + 0.5)))
		ns.Inventory:Settings()[g[1]] = v
		local V = ns.Window and ns.Window.main
		if V and ns.ui.global then ns:SafelyIf(V:CombatLocked(), "globalsize:" .. V.name, function() V:ApplySize() end) end   -- (2.3.0-beta5)
		ns:Fire("SETTINGS_CHANGED", "globalInv")
		return true
	end
	-- (1.9.0-beta6) Global Sections' Open with Sections: Global Inventory's own, outside every profile
	if key == "__globalGrp" then
		if not (value == "none" or value == "type") or not ns.Inventory then return false end
		ns.Inventory:Settings().grp = value
		ns:Fire("SETTINGS_CHANGED", "globalInv"); ns:RefreshViews(true)
		return true
	end
	-- (1.9.0-beta5) so is Icon Layout: Full Width, Split View or Compact View
	if key == "iconLayout" then
		origSet(self, "splitView", value == "split", true)
		return origSet(self, "compactCategories", value == "compact", silent)
	end
	if key == "__openWindows" then
		origSet(self, "bagWindows", value == "all", true)
		return origSet(self, "reagentWindow", value == "all" or value == "reagent", silent)
	end
	-- (2.3.0-beta2) Dim Junk's four cards: Off turns the switch off and keeps the look; a look turns it on with that look
	if key == "__dimJunk" then
		if value == "off" then return origSet(self, "dimJunk", false, silent) end
		if not (ns.Junk and ns.Junk.LOOKS[value]) then return false end
		origSet(self, "dimJunkLook", value, true)
		return origSet(self, "dimJunk", true, silent)
	end
	-- (2.0.0-beta16) Tab Type's third choice: No Tabs sets the switch and leaves the type as it was; Names or Icons
	-- clears the switch first (quietly: setting the type, changed or not, has everything drawn once)
	if key == "tabStyle" then
		if value == "none" then return origSet(self, "tabsHidden", true, silent) end
		if ns.db.tabsHidden then origSet(self, "tabsHidden", false, true) end
	end
	-- (quietly: the bags' own, set last, has everything drawn once; a value the bank's check refuses changes nothing there)
	if Panel.wizard and QS_BANK[key] then origSet(self, QS_BANK[key], value, true) end
	return origSet(self, key, value, silent)
end

function Panel:Show()
	if ns.API then ns.API:RefreshPlugins() end
	self:Create()
	if self.wizard then self.wizard:Leave() end   -- (2.0.0-beta9) Settings asked for: Quick Setup steps aside
	self:ApplyPosition()
	if not self.frame:IsShown() then self:SnapshotNew(); self:MarkPageSeen(self.page or "profile") end   -- (beta18)
	self.frame:Show()
	self:SyncNav()
	self:Refresh()
	if ns.Window.main and ns.Window.main.btnSettings then ns.Window.main.btnSettings:SetActive(true) end
end
function Panel:Hide()
	if self.frame then self.frame:Hide() end
	if ns.Window.main and ns.Window.main.btnSettings then ns.Window.main.btnSettings:SetActive(false) end
end
function Panel:Toggle() if self.frame and self.frame:IsShown() then self:Hide() else self:Show() end end

ns:OnSignal("SETTINGS_CHANGED", function(key)
	if Panel.frame and Panel.frame:IsShown() then
		if key == nil or key == "scale" then Panel:ApplyPosition() end
		Panel:Refresh()
	end
end)
-- (1.10.1-beta1) the General page names the player's bag key: a key changed while that page (or a search) is open
-- shows at once
ns:On("UPDATE_BINDINGS", function()
	if Panel.frame and Panel.frame:IsShown() and (Panel.page == "general" or Panel.query) then Panel:Refresh() end
end)

------------------------------------------------------------------------
-- Search: every page at once, like the game's own Options search. The
-- results list each page that has a match under its name, then only the
-- cards and rows that match, as the real controls. A card whose heading
-- matches shows whole. Every word typed must match a row's label, help or
-- option names. Opening a page or clearing the box ends the search.
------------------------------------------------------------------------
local SEARCH_MIN = 2   -- letters before a search starts
-- A row's words as a search reads them: lower case, without color codes, and (2.0.0-beta7) without a picture drawn in
-- the text, whose file name is not something the player reads (Show Section Values' coin is "...MoneyFrame...GoldIcon",
-- which a search for "frame" or "gold" used to find).
local function plain(s) return ns.Lower((tostring(s or ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))) end
-- (2.0.0-beta7, Shweep: "allow search to interchange frame and border always") Since 2.0 BagSmith says "frame" for the
-- edge around an item icon, where it used to say "border" as well (Rarity Borders is Rarity Frames now). In a search
-- the two are one word, everywhere: a typed "border" also finds what says "frame", and the other way round. A plural
-- stays a plural, and the first four letters are enough ("bord" is already looking for frames), so the results do not
-- come and go while the word is being typed.
Panel.SEARCH_SAME = { { "border", "frame" }, { "sheet", "tab" } }   -- (2.0.0-beta10) sheets are called tabs everywhere
function Panel.SearchAlike(word)
	for _, pair in ipairs(Panel.SEARCH_SAME) do
		for i = 1, 2 do
			local a, b = pair[i], pair[3 - i]
			if word == a .. "s" then return b .. "s" end
			if #word >= 4 and a:sub(1, #word) == word then return b end
		end
	end
end
local function matches(words, ...)
	local parts = {}
	for i = 1, select("#", ...) do local v = select(i, ...); if v ~= nil then parts[#parts + 1] = plain(v) end end
	local hay = table.concat(parts, " ")
	for _, w in ipairs(words) do
		if not hay:find(w, 1, true) then
			local alike = Panel.SearchAlike(w)
			if not (alike and hay:find(alike, 1, true)) then return false end
		end
	end
	return true
end
-- whether a name starts with what was typed, in either of the words that are one (the best rank a match can have)
local function startsWith(name, f)
	if name:sub(1, #f.phrase) == f.phrase then return true end
	return f.phraseAlike ~= nil and name:sub(1, #f.phraseAlike) == f.phraseAlike
end
function Panel:SetQuery(text)
	text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local q = (#text >= SEARCH_MIN) and text or nil
	if q == self.query then return end
	if q and ns.KeyBinds then ns.KeyBinds:CancelCapture() end
	self.query = q
	if self.scroll then self.scroll:SetVerticalScroll(0) end
	self:SyncHeadShade()   -- (1.9.0-beta20)
	self:SyncNav()
	self:Refresh()
end
function Panel:Searching() return self.query ~= nil end
-- A page's name as a big title (the results list).
-- (2.5.0-beta12) A small word in capitals over a page's title, in a color of its own (Quick Setup's Place Your Bags:
-- "WITH A CONTROLLER", in the controller notes' lavender)
function Panel:Kicker(text, color, indent)
	local w = acquire(self, "kicker", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, 16)
		w.text = fs(w, "GameFontNormalSmall"); w.text:SetPoint("BOTTOMLEFT", 2, 0)
		return w
	end)
	w.text:ClearAllPoints(); w.text:SetPoint("BOTTOMLEFT", 2 + (indent or 0), 0)
	w.text:SetText(text)
	local c = color or { Skins:Color("muted") }
	w.text:SetTextColor(c[1], c[2], c[3])
	self.y = self.y + 16
end
function Panel:PageTitle(text, indent)
	local w = acquire(self, "ptitle", function(p)
		local w = CreateFrame("Frame", nil, p); w:SetSize(ROW_W, 30)
		w.text = fs(w, "GameFontNormalLarge"); w.text:SetPoint("BOTTOMLEFT", 2, 4)
		return w
	end)
	-- (2.3.0-beta5) indent: further in (Quick Setup's question past the Classic portrait)
	w.text:ClearAllPoints(); w.text:SetPoint("BOTTOMLEFT", 2 + (indent or 0), 4)
	w.text:SetText(text); w.text:SetTextColor(Skins:Color("heading"))
	self.y = self.y + 34
end
-- What each kind of row is searched by.
local SEARCHED = {
	Text = function() return nil end,   -- explanations show only with their whole card
	Steps = function() return nil end,  -- (2.0.0-beta8) a callout's row of steps likewise
	Sub = function() return nil end,    -- (1.6.0) sub-headings likewise
	CornerCards = function() return nil end,
	Command = function(cmd, desc) return cmd, desc end,
	-- (1.6.0) opts.keywords: searched, not shown; (2.0.0-beta8) opts.view: its tag's words are part of the row
	Check = function(_, label, help, opts) return label, help, type(opts) == "table" and ((opts.keywords or "") .. " " .. (opts.view or "")) or nil end,
	-- (2.0.0-beta5) round toggles: the row's name and help, and every pill's short name, full name and help. The full
	-- name is what the setting was called as a row of its own, so a search for that still finds it.
	Toggles = function(label, items, help)
		local t = {}
		for _, it in ipairs(type(items) == "table" and items or {}) do
			t[#t + 1] = tostring(it.label or "") .. " " .. tostring(it.tip or "") .. " " .. tostring(it.tipHelp or "")
		end
		return label, help, table.concat(t, " ")
	end,
	Seg = function(_, label, options, help)
		local t = {}
		for _, o in ipairs(type(options) == "table" and options or {}) do t[#t + 1] = o[2] end
		return label, help, table.concat(t, " ")
	end,
	Pick = function(_, label, options, help, extra)   -- (2.0.0-beta1) as Seg; (beta2) and its small button's name
		local t = {}
		for _, o in ipairs(type(options) == "table" and options or {}) do t[#t + 1] = o[2] end
		if type(options) == "table" and options.keywords then t[#t + 1] = options.keywords end   -- (2.0.0-beta16) a name the row had
		return label, help, table.concat(t, " ") .. (type(extra) == "table" and (" " .. tostring(extra.label)) or "")
	end,
	Step = function(_, label, _, _, help, info, opts)
		local extra = help or ""
		if info then extra = extra .. " " .. table.concat(info.lines or {}, " ") .. " " .. (info.keywords or "") end
		if type(opts) == "table" and opts.view then extra = extra .. " " .. opts.view end   -- (2.0.0-beta8) its view tag's words
		if type(opts) == "table" and opts.keywords then extra = extra .. " " .. opts.keywords end   -- (2.3.0-beta4) searched, not shown, as a switch's are
		return label, extra
	end,
	Color = function(_, label, help) return label, help end,
	Dropdown = function(_, label, choices, help)   -- (1.8.0)
		local t = {}
		for _, c in ipairs(type(choices) == "table" and choices or {}) do t[#t + 1] = c.label end
		return label, (help or "") .. " " .. table.concat(t, " ") .. " typeface text size"
	end,
	Profiles = function() return "profile profiles new copy rename delete reset share import export " .. tostring(ns.profileName or "") end,
	List = function(items, _, _, cols)
		local t = {}
		for _, it in ipairs(type(items) == "table" and items or {}) do t[#t + 1] = it.label end
		local k = {}
		for _, c in ipairs(type(cols) == "table" and cols or {}) do k[#k + 1] = (c.head or "") .. " " .. (c.keywords or "") end   -- (1.7.0-beta4) its columns
		return table.concat(t, " "), table.concat(k, " ")
	end,
	Binding = function(_, label) return label, "keybinding key bind" end,
	CustomSectionRow = function(c) return c and c.name, "custom section" end,
	GearSetRow = function(set) return set and set.name, "gear set" end,
	MovedRow = function() return "moved items manage reset all" end,
	Button = function(label) return label end,
	-- (2.0.0-beta7, Shweep: "fix those two search oddities in this beta too") A row of several buttons (Custom
	-- Sections' examples) was not among the searched rows, so it was drawn whatever was searched for, whenever its page
	-- had a match, and above the page's name when it came first. It is searched by its buttons' names, as one button is.
	Buttons = function(list)
		local t = {}
		for _, spec in ipairs(type(list) == "table" and list or {}) do t[#t + 1] = tostring(spec[1] or "") end
		return table.concat(t, " ")
	end,
	Edit = function(placeholder) return placeholder end,
	About = function() return "about support version discord curseforge buy me a coffee bagsmith contributors thanks special thanks jeor teozard legendiguess" end,
	PluginRow = function(item) local e, st = item.entry, item.status; return (e.title or "") .. " " .. (e.author or "") .. " " .. (e.notes or "") .. " " .. tostring(st.text), "plugin plugins addon controller gamepad" end,
	PluginNotice = function() return "plugins reload required pending change" end,
	FeaturedCard = function(info) return (info.title or "") .. " " .. (info.text or ""), "plugin plugins featured official controller gamepad curseforge discord" end,
}
-- (1.5.6) Ranking (Shweep: searching "Recent" put its own setting near the bottom). A measuring pass grades each page by
-- its best match, without drawing: 1, a setting's or card's own name starts with what was typed; 2, a name contains it
-- further in, a row only names it (section lists, visibility, pins, custom sections, gear sets, plugins), or the page's
-- name matches; 3, only a help line, an option or a keyword mentions it. Pages are then drawn best tier first, in menu
-- order within a tier, each with its rows in their usual order.
local NAMED = { Check = true, Seg = true, Pick = true, Step = true, Color = true, Binding = true, Button = true, Command = true, Edit = true,
	Toggles = true }   -- (2.0.0-beta5) a row of round toggles is found by its name as other rows are
local NAMES = { List = true, CustomSectionRow = true, GearSetRow = true, PluginRow = true, FeaturedCard = true,
	Buttons = true }   -- (2.0.0-beta7) a row of buttons names what its buttons are called
local function searchTier(kind, f, ...)
	if not matches(f.words, ...) then return nil end
	local name = (...)
	name = name ~= nil and plain(name) or ""
	if NAMED[kind] and startsWith(name, f) then return 1 end
	if (NAMED[kind] or NAMES[kind]) and matches(f.words, name) then return 2 end
	return 3
end
-- The page name, then the card's heading (and a pending sub-heading), are
-- drawn just before the first row that passes.
function Panel:EmitPending()
	local f = self.filter
	-- (2.0.0-beta7) This may run from inside an indented block, when an indented setting is the first on its page or
	-- its card to match. What is drawn here is not indented: the page's name and the card's heading stand at the left
	-- edge, and the setting the match belongs to one step out from it. So the indent is set aside while they are
	-- drawn, and put back for the row that follows, on top of wherever the heading says its card's rows start.
	local held = indent
	if held > 0 then indent = 0; rowX, rowW = rowX - held, rowW + held end
	if not f.pageShown then
		f.pageShown = true
		self:CloseCard()
		self:PageTitle(f.pageLabel)
	end
	if f.pendingHead then
		local text = f.pendingHead
		f.pendingHead = nil
		f.origHead(self, text, f.pendingHeadInfo)
	end
	if f.pendingSub then local fn = f.pendingSub; f.pendingSub = nil; fn() end
	-- An indented setting brings the setting it belongs to, one step out from it.
	local p = f.indentParent
	if p then
		f.indentParent = nil
		local out = math.max(0, held - INDENT)
		indent = out; rowX, rowW = rowX + out, rowW - out
		p.orig(self, unpack(p.args, 1, p.n))
		indent = 0; rowX, rowW = rowX - out, rowW + out
	end
	if held > 0 then indent = held; rowX, rowW = rowX + held, rowW - held end
end
-- (1.8.0-beta19, after FlareUI) Searching "new" finds what this release added: its settings, and its headings' cards.
for _, name in ipairs({ "Check", "Seg", "Pick", "Step", "Color", "Dropdown" }) do
	local textOf = SEARCHED[name]
	SEARCHED[name] = function(key, ...)
		local a, b, c = textOf(key, ...)
		if Panel:InRelease("keys", key) then b = (b or "") .. " new" end
		return a, b, c
	end
end
for name, textOf in pairs(SEARCHED) do
	local orig = Panel[name]
	Panel[name] = function(self, ...)
		local f = self.filter
		if f then
			if f.measure then   -- (1.5.6) grading only: nothing is drawn
				local tier = searchTier(name, f, textOf(...))
				if tier and tier < f.best then f.best = tier end
				return
			end
			if not (f.cardAll or matches(f.words, textOf(...))) then
				-- Remembered, in case a setting indented under it matches.
				f.lastSkipped = { orig = orig, args = { ... }, n = select("#", ...) }
				return
			end
			f.lastSkipped = nil
			-- (1.7.0-beta5, the beta4 audit's F3) a column heading waiting for its rows: shown with them, dropped when
			-- something else on the card is the first to show (its rows were filtered out)
			local cols = f.pendingCols
			if cols and cols.owner ~= name then f.pendingCols, cols = nil, nil end
			self:EmitPending()
			if cols then f.pendingCols = nil; cols.fn() end
		end
		return orig(self, ...)
	end
end
-- (an assignment, not a second "function Panel:Head": the original stays the one definition)
local origHead = Panel.Head
Panel.Head = function(self, text, info)
	local f = self.filter
	if not f then return origHead(self, text, info) end
	if f.measure then   -- (1.5.6) grading only
		local plainText = plain(text)
		local tier
		if startsWith(plainText, f) then tier = 1
		elseif matches(f.words, text, self:InRelease("heads", text) and "new" or nil) then tier = 2
		elseif info and matches(f.words, table.concat(info.lines or {}, " "), info.keywords) then tier = 3 end
		if tier and tier < f.best then f.best = tier end
		return
	end
	self:CloseCard()
	f.pendingHead, f.pendingSub, f.lastSkipped, f.pendingCols = text, nil, nil, nil
	f.pendingHeadInfo = info
	local words = text
	if self:InRelease("heads", text) then words = words .. " new" end   -- (beta19)
	if info then words = words .. " " .. table.concat(info.lines or {}, " ") .. " " .. (info.keywords or "") end
	f.cardAll = f.pageAll or matches(f.words, words)
	if f.cardAll then self:EmitPending() end
end
-- (2.0.0-beta32) A fold inside a card (Panel:Fold) while searching: its settings are the card's, found as its others are,
-- and its own name finds all of them. Its name is graded as a heading's is.
local origFold = Panel.Fold
Panel.Fold = function(self, title, summary, fn, also)
	local f = self.filter
	if not f then return origFold(self, title, summary, fn, also) end
	-- (2.0.0-beta39) its former names too (Panel.FOLD_WAS: Placement and Collapsing)
	local names = { title }
	for _, was in ipairs(Panel.FOLD_WAS[title] or {}) do names[#names + 1] = was end
	if f.measure then
		local tier
		for _, name in ipairs(names) do
			if startsWith(plain(name), f) then tier = 1 elseif not tier and matches(f.words, name) then tier = 2 end
		end
		if tier and tier < f.best then f.best = tier end
		return fn()
	end
	local all = f.cardAll
	if not all then for _, name in ipairs(names) do if matches(f.words, name) then f.cardAll = true end end end
	local ok, err = pcall(fn)
	f.cardAll = all
	if not ok then error(err, 0) end
end
-- Column headings over a set of rows show only with a row under them: (1.7.0-beta5, F3) their own rows, the kind they
-- head (they used to wait as the card's next pending line, which any later match drew).
local HEADS_ROWS = { ListHeader = "List", CustomSectionHeader = "CustomSectionRow" }
for name, owner in pairs(HEADS_ROWS) do
	local orig = Panel[name]
	Panel[name] = function(self, ...)
		local f = self.filter
		if not f or f.cardAll then return orig(self, ...) end
		if f.measure then return end
		local args = { ... }
		f.pendingCols = { owner = owner, fn = function() orig(self, unpack(args)) end }
	end
end
local origText = Panel.Text
function Panel:RefreshSearch(db)
	local words = {}
	for w in ns.Lower(self.query):gmatch("%S+") do words[#words + 1] = w end
	local phrase = table.concat(words, " ")
	-- (2.0.0-beta7) the same words with border and frame changed for one another, where any is one of them
	local phraseAlike
	do
		local t, any = {}, false
		for i, w in ipairs(words) do local a = Panel.SearchAlike(w); t[i] = a or w; any = any or a ~= nil end
		if any then phraseAlike = table.concat(t, " ") end
	end
	-- (1.5.6) The measuring pass: each page's best tier, nothing drawn. Anything a page draws outside the searched rows
	-- is wiped by the same reset Refresh does, before the results are drawn.
	local y0 = self.y
	local graded = {}
	for i, p in ipairs(PAGES) do   -- (About & Support has its own button: never searched)
		self.filter = { words = words, phrase = phrase, phraseAlike = phraseAlike, measure = true, best = math.huge }
		local ok = pcall(pages[p[1]], self, db)
		local best = self.filter.best
		self.filter = nil
		if matches(words, p[2]) and best > 2 then best = 2 end   -- the page's own name
		if ok and best < math.huge then graded[#graded + 1] = { page = p, best = best, order = i } end
	end
	self.card, rowX, rowW, indent = nil, 0, ROW_W, 0
	self.counts, self.y = {}, y0
	for _, pool in pairs(self.pools) do for _, w in ipairs(pool) do w:Hide() end end
	table.sort(graded, function(a, b) if a.best ~= b.best then return a.best < b.best end return a.order < b.order end)
	self:PageTitle(L["Results:"])
	local list = {}
	for _, g in ipairs(graded) do list[#list + 1] = g.page end
	local any = false
	for _, p in ipairs(list) do
		self.filter = { words = words, pageLabel = p[2], origHead = origHead, pageAll = matches(words, p[2]) }
		local ok, err = pcall(pages[p[1]], self, db)
		self:CloseCard()
		local shown = self.filter.pageShown
		self.filter = nil
		if not ok then error(err, 0) end
		if shown then any = true; self.y = self.y + 6 end
	end
	if not any then origText(self, L["No results found. Try different words."]) end
end
