-- ======== 2.7.1-beta2: View is the game's again unless a setting says otherwise; 2.7's NEW tags; Settings' page, row by row ========
-- (1) A player's report, through Shweep: with a gamepad, View opening BagSmith's keyboard goes against what that button
-- does everywhere else in the game. Shweep (17 Dec): "build the setting and add a View line to the Gamepad card - and
-- let's default it off so players gt back games default behavior", then "we can just leave the button change to a
-- changelog entry but a new tag in settings is a good idea". The game's own UI code, read first (Gethe/wow-ui-source,
-- branch forever): View is its hidden binding TOGGLEUIFOCUS, which turns the gamepad between the interface and the
-- character (the frame controls manager's ToggleUIFocus), and its legend calls it Focus UI.
-- Core/Settings.lua: ctlViewSearch (off). Core/Controller.lua: C:ViewSearches, the View rule in C:ShoulderUse.
-- Frames/SettingsPanel.lua: Panel.ROWS.ctlViewSearch in the Gamepad card, the View line in Panel.CONTROLLER_BUTTONS.
-- (2) Shweep (17 Dec): "also we had no new tags for 2.7 so should fix that", "and this is second time that got missed".
-- Frames/SettingsPanel.lua: Panel.NEW is 2.7's (it still named 2.5 through 2.6.0 and 2.7.0).
-- (3) Shweep (17 Dec): "in search using a controller it's difficult to scroll thru a settings page without being forced
-- right to footer buttons". Core/Controller.lua: C:PagePick, C:LineWant's page, f.ctlPage on Settings.
--   1. The setting: off for everyone, one rule, the keyboard still a choice away.
--   2. The setting in Settings, and the View line.
--   3. 2.7's NEW tags.
--   4. The page rule, on its own.
--   5. Settings' page with a gamepad: every row, down and back up, the footer only from the last.
--   6. The build.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local S = dofile("tests/navsweep.lua")
local settle = S.settle
local TOC = slurp("BagSmith/BagSmith.toc")
local VERSION = TOC:match("\n## Version: ([^\n\r]+)") or ""
local function tap(pad, key) local kept = pad.press(key); pad.release(key); return kept end
local function tagOn(b) return (b and b.newTag and b.newTag:IsShown()) and true or false end
local function navOf(P, page) for _, b in ipairs(P.navButtons or {}) do if b.page == page then return b end end end
local function card(P, title) for _, m in ipairs(P.pools.more or {}) do if m:IsShown() and m.title == title then return m end end end
local function row(P, key)
	for _, pool in ipairs({ "pick", "check", "seg", "step", "dropdown" }) do
		for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end
	end
end
local function command(P, name)
	for _, w in ipairs(P.pools.cmd or {}) do if w:IsShown() and w.cmd:GetText() == name then return w end end
end

------------------------------------------------------------------------
-- 1. The setting: off for everyone, one rule, the keyboard still a choice away
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local T = skin .. ": "
	local n, M, pad = S.boot({ skin = skin })
	local C, V = n.Controller, n.Window.main
	local cloth
	for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and b.rec.itemID == 2589 then cloth = b end end
	pad.select(V.frame, cloth); settle(M, 2)
	check(cloth ~= nil and C.boundView == V and C:SearchBox(V) ~= nil, T .. "(setup) the bags have the gamepad, and a search box")
	check(n.db.ctlViewSearch == false and C:ViewSearches() == false, T .. "View Button Opens Search is off unless a player turns it on")
	-- off: View is the game's
	check(C:ShoulderUse(C.KEY_SEARCH) == nil, T .. "off: BagSmith has no use for View")
	pad.kept = {}
	check(tap(pad, "PADBACK") == false and #pad.kept == 0, T .. "off: the press goes on to the game (not kept)")
	check(not (C.keyboard and C.keyboard.open) and not (C.kb and C.kb:IsShown()), T .. "off: no keyboard opens")
	-- what the game then does with the press (its frame controls manager's ToggleUIFocus): the window with the gamepad
	-- is told its focus ended and stays the one to return to; View again, and it is told its focus began
	local fcm = pad.fcm
	check(V.frame.EndFocus ~= nil and V.frame.StartFocus ~= nil, T .. "(the bags have the two functions the game calls)")
	fcm.isUIFocused = false; V.frame:EndFocus(); settle(M, 2)
	check(C.boundView == nil and not V.ctlPromptsShown, T .. "the gamepad goes to the character: the bags let go of their keys and their strip")
	check(C:ShoulderUse(C.KEY_SEARCH) == nil and C:ShoulderUse(C.KEY_NEXT) == nil, T .. "and BagSmith keeps no press meanwhile")
	fcm.isUIFocused = true; V.frame:StartFocus(); settle(M, 2)
	check(C.boundView == V and V.ctlPromptsShown, T .. "View again: the bags have the gamepad back, their keys and their strip with it")
	-- the keyboard is still one choice away: the search box, and A
	local box = C:SearchBox(V)
	pad.select(V.frame, box); settle(M, 2)
	check(pad.click(box) == true and C.keyboard and C.keyboard.open and C.keyboard.box == box, T .. "off: choosing the search box and pressing A opens the keyboard on it")
	C:KeyBack(); settle(M, 2)
	check(not C.keyboard.open, T .. "(the keyboard closed again)")
	-- the other buttons the catcher keeps are as they were
	pad.select(V.frame, cloth); settle(M, 2)
	local use, dir = C:ShoulderUse(C.KEY_NEXT)
	check(use == "jump" and dir == 1, T .. "off: the shoulders still jump sections")
	-- on: as 2.5 to 2.7.0
	n:Set("ctlViewSearch", true)
	check(C:ViewSearches() == true and C:ShoulderUse(C.KEY_SEARCH) == "search", T .. "on: View is BagSmith's search")
	pad.kept = {}
	check(tap(pad, "PADBACK") == true and pad.kept[1] == "down PADBACK", T .. "on: the press is kept from the game")
	check(C.keyboard.open and C.keyboard.box == box and C.kb:IsShown(), T .. "on: the keyboard opens on the bags' search")
	C:KeyBack(); settle(M, 2)
	-- on, and ItemTree's bridge still comes first
	local shown = true
	_G.ItemTreeAPI = { version = 1, GetWindow = function() return { IsShown = function() return shown end } end }
	_G.ItemTree = { UI = { Frame = { PadIsBag = function(f) return f == V.frame end } } }
	pad.select(V.frame, cloth); settle(M, 2)
	check(C:ShoulderUse(C.KEY_SEARCH) == nil, T .. "on, ItemTree's window open and counting ours as bags: View is ItemTree's, as before")
	shown = false
	check(C:ShoulderUse(C.KEY_SEARCH) == "search", T .. "on, its window closed: BagSmith's search again")
	_G.ItemTreeAPI, _G.ItemTree = nil, nil
	-- Move & Size keeps View to itself either way
	n:Set("ctlViewSearch", false)
	C.moveSize = { view = V }
	check(C:ShoulderUse(C.KEY_SEARCH) == "msnone", T .. "Move & Size: View does nothing there, whatever the setting")
	C.moveSize = nil
	-- off again, back to the game's
	check(C:ShoulderUse(C.KEY_SEARCH) == nil, T .. "turned off again: the game's again")
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end
do
	-- nothing saved, or something that isn't a yes: off
	local n, M, pad = S.boot({ skin = "modern", ctlViewSearch = "yes" })
	check(n.Controller:ViewSearches() == false, "only a saved true turns it on")
	-- the rule's own answer, whatever reaches it: nothing at all, or something that is not a yes
	local db = n.db
	for _, v in ipairs({ "yes", 1, "true" }) do
		rawset(db, "ctlViewSearch", v)
		check(n.Controller:ViewSearches() == false, "a value that is not true (" .. tostring(v) .. "): off")
	end
	rawset(db, "ctlViewSearch", nil)
	check(rawget(db, "ctlViewSearch") == nil and n.Controller:ViewSearches() == false, "nothing saved at all: off")
	rawset(db, "ctlViewSearch", true)
	check(n.Controller:ViewSearches() == true, "(and true: on)")
	_G.BagSmithDB = nil
	local src = slurp("BagSmith/Core/Controller.lua")
	local rule = src:match('if key == C%.KEY_SEARCH and[^\n]-return "search", 1 end') or ""
	check(rule:find("self:ViewSearches()", 1, true) and rule:find("self:ItemTreeTakesView", 1, true), "one rule: the setting, then ItemTree's bridge")
	local _, uses = src:gsub('return "search", 1 end', "")
	check(uses == 1, "View's search is answered in one place (" .. uses .. ")")
	check(slurp("BagSmith/Core/Settings.lua"):find("\n\tctlViewSearch = false,\n", 1, true), "the default is off")
end

------------------------------------------------------------------------
-- 2. The setting in Settings, and the View line
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local T = skin .. ": "
	local n, M, pad = S.boot({ skin = skin })
	local P = n.SettingsPanel
	P:Show(); settle(M)
	P:ShowPage("window"); settle(M)
	P:OpenMore("window/Gamepad", true); P:Refresh(); settle(M)
	local r = P.ROWS.ctlViewSearch
	check(r and r.page == "window" and r.kind == "Check" and r.key == "ctlViewSearch" and r.label == "View Button Opens Search", T .. "the row: a switch on Windows")
	local w = row(P, "ctlViewSearch")
	check(w ~= nil and w.text:GetText() == "View Button Opens Search", T .. "it shows in the Gamepad card")
	check(w and w.help:GetText() == P.VIEW_SEARCH_HELP and w.help:IsShown(), T .. "with its help under it")
	check(w and w.box:GetChecked() == false, T .. "unticked for someone updating")
	local wrapTo, view = row(P, "ctlWrapTo"), w
	check(wrapTo and view and select(2, view:GetRect()) < select(2, wrapTo:GetRect()), T .. "under the two wraparound rows")
	local buttons = P.CONTROLLER_BUTTONS
	check(#buttons == 7 and buttons[7][1] == "View" and buttons[6][1] == "Back", T .. "the card's list of buttons ends with View (" .. #buttons .. ")")
	local line = command(P, "View")
	check(line ~= nil and line.desc:GetText() == buttons[7][2], T .. "the View line shows in the card")
	check(line and view and select(2, line:GetRect()) < select(2, view:GetRect()), T .. "after the switch it speaks of")
	check(buttons[7][2]:find("'View Button Opens Search'", 1, true) ~= nil, T .. "naming the switch, in single quotes")
	-- ticking it turns View into the search, at once
	w.box:SetChecked(true); w.box:GetScript("OnClick")(w.box)
	check(n.db.ctlViewSearch == true and n.Controller:ViewSearches(), T .. "ticked: saved, and the rule follows")
	w.box:SetChecked(false); w.box:GetScript("OnClick")(w.box)
	check(n.db.ctlViewSearch == false and not n.Controller:ViewSearches(), T .. "unticked: off again")
	-- found by a search
	for _, q in ipairs({ "view button", "keyboard", "controller", "gamepad", "search" }) do
		P:SetQuery(q); settle(M)
		check(row(P, "ctlViewSearch") ~= nil, T .. "a search for \"" .. q .. "\" finds it")
	end
	-- "focus" is the game's own word for what View does, and on the row only as a hidden search word
	check(not P.VIEW_SEARCH_HELP:lower():find("focus", 1, true) and not P.ROWS.ctlViewSearch.label:lower():find("focus", 1, true), T .. "(\"focus\" is in neither its name nor its help)")
	P:SetQuery("focus"); settle(M)
	check(row(P, "ctlViewSearch") ~= nil, T .. "a search for \"focus\" finds it, by its hidden search words")
	P:SetQuery("view"); settle(M)
	check(command(P, "View") ~= nil, T .. "and \"view\" finds the View line")
	P:SetQuery(""); settle(M)
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end
do
	local n = S.boot({ skin = "modern" })
	local P = n.SettingsPanel
	for _, text in ipairs({ P.VIEW_SEARCH_HELP, P.CONTROLLER_BUTTONS[7][2], P.ROWS.ctlViewSearch.label }) do
		check(not text:find("\226\128\148", 1, true) and not text:find("\226\128\147", 1, true), "no dash in: " .. text:sub(1, 40))
		check(not text:find("[Cc]ontroller") and not text:find("Gamepad"), "it says gamepad, small: " .. text:sub(1, 40))
	end
	check(P.VIEW_SEARCH_HELP:find("^Off, ") and P.VIEW_SEARCH_HELP:find(" On, ", 1, true), "the help says what Off does, then On")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 3. 2.7's NEW tags
------------------------------------------------------------------------
-- (by design since 2.8.0-beta1: Settings' own list is a later release's now; what it did for 2.7 is checked with 2.7's list,
-- as it was, put in its place)
local LIST27 = { release = "2.7", pages = {}, heads = { ["general/Blizzard's Interface"] = "general" }, keys = { hideBlizzBagsBtn = "general" }, buttons = {},
	added = { ["2.7.1"] = { heads = { ["window/Gamepad"] = "window" }, keys = { ctlViewSearch = "window" } } } }
local function bootNew(skin, version, extra, own)
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern" } }, whatsNewSeen = "2.7.0", quickOffered = true }
	for k, v in pairs(extra or {}) do _G.BagSmithDB[k] = v end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = version
	if not own then n.SettingsPanel.NEW = LIST27 end
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel, pad
end
do
	-- the list names the release this build is of: the check that was missing through 2.6.0 and 2.7.0
	local n, M, P = bootNew("modern", VERSION, nil, true)
	local xy = VERSION:match("^(%d+%.%d+)")
	check(xy ~= nil and P.NEW.release == xy, "Settings' NEW list names this release (" .. tostring(P.NEW.release) .. " for " .. VERSION .. ")")
	local N = P.NEW
	check(N.keys.ctlWrap == nil and N.keys.allCombined == nil and N.heads["window/Gamepad"] == nil and next(N.buttons) == nil, "2.5's entries are gone from the release's own lists")
	-- every key it lists is a setting Settings draws, every card one it draws
	local src = dofile("tests/plainwords.lua")(slurp("BagSmith/Frames/SettingsPanel.lua"))
	local function each(list, fn) for id, page in pairs(list or {}) do fn(id, page) end end
	local function keyDrawn(id) return src:find('"' .. id .. '"', 1, true) ~= nil end
	local function cardDrawn(id) local title = id:match("/(.+)$"); return title ~= nil and src:find('self:More("' .. title .. '"', 1, true) ~= nil end
	each(N.keys, function(id) check(keyDrawn(id), "listed and drawn: " .. id) end)
	each(N.heads, function(id) check(cardDrawn(id), "listed and drawn: " .. id) end)
	for ver, list in pairs(N.added) do
		check(ver:match("^(%d+%.%d+)%.%d+$") == N.release, "a patch's entries are this release's (" .. ver .. ")")
		each(list.keys, function(id) check(keyDrawn(id), "listed and drawn: " .. id) end)
		each(list.heads, function(id) check(cardDrawn(id), "listed and drawn: " .. id) end)
	end
	local _, _, P7 = bootNew("modern", "2.7.1")
	check(P7:InRelease("keys", "hideBlizzBagsBtn") and P7:InRelease("keys", "ctlViewSearch") and not P7:InRelease("keys", "ctlWrap"), "a search for \"new\" finds 2.7's two, not 2.5's")
	_G.BagSmithDB = nil
end
for _, skin in ipairs({ "modern", "classic" }) do
	-- someone updating from 2.7.0, where nothing wore a tag and so nothing was remembered as seen
	local T = skin .. ": "
	local n, M, P = bootNew(skin, "2.7.1-beta2")
	P:Show(); settle(M)
	check(tagOn(navOf(P, "general")) and tagOn(navOf(P, "window")), T .. "General and Windows wear NEW in the page list")
	for _, page in ipairs({ "style", "sections", "dynamic", "icons", "tabs" }) do
		check(not P:NewPage(page), T .. "nothing new on " .. page)
	end
	P:ShowPage("general"); settle(M)
	local g = card(P, "Blizzard's Interface")
	check(g ~= nil and tagOn(g), T .. "General: the Blizzard's Interface card's line wears NEW while it's folded")
	check(not tagOn(card(P, "Tooltips")) and not tagOn(card(P, "Notices")), T .. "its neighbors don't")
	P:OpenMore("general/Blizzard's Interface", true); P:Refresh(); settle(M)
	check(tagOn(row(P, "hideBlizzBagsBtn")), T .. "Hide the Blizzard's Bags Button wears NEW")
	check(not tagOn(row(P, "hideBlizzBagBar")), T .. "Hide Blizzard's Bag Bar, an older setting beside it, doesn't")
	P:ShowPage("window"); settle(M)
	local gp = card(P, "Gamepad")
	check(gp ~= nil and tagOn(gp), T .. "Windows: the Gamepad card's line wears NEW while it's folded")
	P:OpenMore("window/Gamepad", true); P:Refresh(); settle(M)
	check(tagOn(row(P, "ctlViewSearch")), T .. "View Button Opens Search wears NEW")
	check(not tagOn(row(P, "ctlWrap")) and not tagOn(row(P, "ctlWrapTo")), T .. "the wraparound rows, 2.5's, no longer do")
	-- seen: closed and opened again, the tags gone
	P:Hide(); settle(M); P:Show(); settle(M)
	check(not tagOn(navOf(P, "general")) and not tagOn(navOf(P, "window")), T .. "seen once, the pages no longer wear it")
	check(P:InRelease("keys", "ctlViewSearch"), T .. "(still this release's for a search)")
	check(_G.BagSmithDB.newSeen["2.7"].general == "2.7.1" and _G.BagSmithDB.newSeen["2.7"].window == "2.7.1", T .. "remembered for 2.7, at 2.7.1")
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end
do
	-- someone who had opened both pages in a 2.7.0 that remembered: only 2.7.1's is new
	local n, M, P = bootNew("modern", "2.7.1", { newSeen = { ["2.7"] = { general = "2.7.0", window = "2.7.0" } } })
	P:Show(); settle(M)
	check(not P:NewPage("general") and not P:IsNew("keys", "hideBlizzBagsBtn"), "seen at 2.7.0: General and 2.7.0's setting are not new")
	check(P:NewPage("window") and P:IsNew("keys", "ctlViewSearch") and P:IsNew("heads", "window/Gamepad"), "but Windows is, for 2.7.1's setting and its card")
	_G.BagSmithDB = nil
	-- 2.7.0 itself: its own entries, not the patch's
	local n0, M0, P0 = bootNew("modern", "2.7.0")
	P0:Show(); settle(M0)
	check(P0:NewPage("general") and P0:IsNew("keys", "hideBlizzBagsBtn") and not P0:NewPage("window") and not P0:IsNew("keys", "ctlViewSearch"), "at 2.7.0 the patch's entries wait for the patch")
	_G.BagSmithDB = nil
	-- a later release shows none of them (its own list replaces this one)
	local n8, M8, P8 = bootNew("modern", "2.8.0")
	P8:Show(); settle(M8)
	check(not P8:NewPage("general") and not P8:NewPage("window") and not P8:IsNew("keys", "ctlViewSearch"), "a release other than the list's shows no tag")
	_G.BagSmithDB = nil
	-- a first install: nothing is new
	local n1, M1, P1 = bootNew("modern", "2.7.1", { whatsNewSeen = false })
	P1:MarkAllNewSeen()
	P1:Show(); settle(M1)
	check(not P1:NewPage("general") and not P1:NewPage("window") and not tagOn(navOf(P1, "window")), "a first install: no page wears NEW, the patch's page included")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 4. The page rule, on its own
------------------------------------------------------------------------
do
	local n = S.boot({ skin = "modern" })
	local C = n.Controller
	local page, other = { name = "page" }, { name = "another scroll area" }
	local function stop(name, x, y, w, h, sf, inView)
		return { b = { name = name }, x = x - w / 2, y = y - h / 2, w = w, h = h, mx = x, my = y, sf = sf, inView = inView ~= false }
	end
	-- a page 300 to 700 high on the screen, a footer under it at 274; rows go on behind the footer
	local r1 = stop("row 1's switch", 1270, 650, 24, 24, page)
	local i2 = stop("row 2's (i)", 900, 600, 14, 14, page)
	local r2 = stop("row 2's switch", 1270, 598, 24, 24, page)
	local m3 = stop("row 3's minus", 1181, 350, 22, 22, page)
	local e3 = stop("row 3's number", 1226, 350, 56, 22, page)
	local p3 = stop("row 3's plus", 1271, 350, 22, 22, page)
	local r4 = stop("row 4's switch", 1270, 292, 24, 24, page, false)       -- (just under the page's edge: out of view)
	local c5 = stop("row 5's card", 1036, 240, 513, 30, page, false)
	local l6 = stop("row 6, at the left", 860, 190, 142, 22, page, false)
	local foot1 = stop("the footer's first", 1170, 274, 80, 22, nil)
	local foot2 = stop("the footer's second", 1271, 274, 110, 22, nil)
	local search = stop("the search box", 1196, 868, 200, 20, nil)
	local side = stop("a row of another scroll area", 700, 320, 24, 24, other)
	local below = stop("another scroll area's next row", 700, 200, 24, 24, other, false)
	local stops = { r1, i2, r2, m3, e3, p3, r4, c5, l6, foot1, foot2, search, side, below }
	local function pick(s, dir) local t = C:PagePick(s, dir, stops); return t and t.b.name or nil end
	check(pick(p3, "DOWN") == "row 4's switch", "Down from the last row in view: the next row of the page, though it is out of view")
	check(C:LinePick(p3, "DOWN", stops).b.name == "the footer's second", "(the line rule alone finds the footer there: in view, and in line)")
	check(pick(m3, "DOWN") == "row 4's switch" and pick(e3, "DOWN") == "row 4's switch", "from any stop of that row")
	check(pick(r4, "DOWN") == "row 5's card" and pick(c5, "DOWN") == "row 6, at the left", "and on down the rows out of view, one at a time")
	check(pick(l6, "DOWN") == nil, "from the page's last row: nothing (the press leaves the page as before)")
	check(pick(l6, "UP") == "row 5's card" and pick(c5, "UP") == "row 4's switch", "Up the same way")
	check(pick(r4, "UP") == "row 3's plus", "onto the stop nearest across (the plus, over the switch)")
	check(pick(c5, "UP") == "row 4's switch" and pick(r2, "UP") == "row 1's switch", "a row at a time")
	check(pick(r1, "UP") == nil, "from the page's first row: nothing (the search box is the line rule's)")
	check(pick(i2, "DOWN") == "row 3's minus", "from a row's (i): the next row, its nearest stop; never the switch beside it")
	check(pick(r2, "DOWN") == "row 3's plus" and pick(i2, "UP") == "row 1's switch", "the stop beside it is on its own row, not the next")
	check(pick(r1, "LEFT") == nil and pick(r1, "RIGHT") == nil, "sideways is never the page rule's")
	check(pick(foot1, "UP") == nil and pick(search, "DOWN") == nil, "nor a stop outside every scroll area")
	check(pick(side, "DOWN") == "another scroll area's next row" and pick(side, "UP") == nil, "another scroll area keeps to its own rows: this page's are not its")
	for _, s in ipairs({ r1, r2, m3, p3, r4, c5 }) do
		local t = C:PagePick(s, "DOWN", stops)
		check(t and t.sf == page, "never out of the page while it has a row that way (" .. s.b.name .. ")")
	end
	-- two in the same place: the one on top, as the line rule
	local under = stop("under", 1270, 240, 24, 24, page, false); under.b.GetFrameLevel = function() return 3 end
	local over = stop("over", 1270, 240, 24, 24, page, false); over.b.GetFrameLevel = function() return 9 end
	check(C:PagePick(r4, "DOWN", { r4, under, over }).b.name == "over" and C:PagePick(r4, "DOWN", { r4, over, under }).b.name == "over", "two in one place: the one on top, in either order")
	-- LineWant: only for a window that asks, and only where the line rule left the page
	local function want(pageOn) return C:LineWant(stops, nil, nil, pageOn) end
	local on, off = want(true), want(nil)
	check(off[p3.b].DOWN == foot2.b and off[m3.b].DOWN == foot1.b, "a window that doesn't ask: as before, the footer from the last row in view")
	check(on[p3.b].DOWN == r4.b and on[m3.b].DOWN == r4.b and on[e3.b].DOWN == r4.b, "Settings' way: the next row")
	check(on[r1.b].DOWN == r2.b and off[r1.b].DOWN == r2.b, "a row in view and in line is the line rule's either way")
	check(on[l6.b].DOWN == off[l6.b].DOWN, "from the last row, as before")
	check(on[r1.b].UP == search.b and off[r1.b].UP == search.b, "from the first row, Up to the search box, as before")
	check(on[foot2.b].UP == off[foot2.b].UP and on[foot2.b].UP == p3.b, "from the footer, Up into the page at the row showing, as before")
	check(on[r1.b].LEFT == off[r1.b].LEFT and on[p3.b].LEFT == e3.b and on[e3.b].LEFT == m3.b, "sideways as before")
	check(on[i2.b].DOWN == m3.b, "a stop with nothing in view in its column goes to the next row (it had no link, and fell to a guess)")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 5. Settings' page with a gamepad: every row, down and back up
------------------------------------------------------------------------
local function inPage(P, b)
	local f = b
	while f do
		if f == P.scroll then return true end
		f = f.GetParent and f:GetParent()
	end
	return false
end
-- one press after another from start; where it left the page, how many rows it passed, and what went wrong on the way
local function walk(P, M, pad, N, start, dir)
	local frame = P.frame
	local b, rows, seen, trouble = start, 1, { [start] = true }, nil
	-- how many of the page's stops lie on a row further that way than b's
	local function further(stops, b)
		local _, by = N.mid(b)
		local _, _, _, bh = b:GetRect()
		local k = 0
		for _, s in ipairs(stops) do
			if inPage(P, s.b) and s.b:IsVisible() and s.b ~= b then
				local _, y = N.mid(s.b)
				if y and ((dir == "down" and y < by - bh / 2 - 1) or (dir == "up" and y > by + bh / 2 + 1)) then k = k + 1 end
			end
		end
		return k
	end
	for _ = 1, 400 do
		pad.select(frame, b); settle(M, 2)
		local stops = N.stops(frame)
		for _, s in ipairs(stops) do if s.b == b and not N.valid(s) then trouble = trouble or ("chosen and left out of view: " .. N.name(b)) end end
		local to = N.move(stops, b, dir)
		if type(to) ~= "table" then return { rows = rows, last = b, left = to, further = further(stops, b), trouble = trouble } end
		if not inPage(P, to) then return { rows = rows, last = b, left = to, further = further(stops, b), trouble = trouble } end
		-- (round to a row already passed: Wrap Around at the Edges, from the page's end as from anywhere else)
		if seen[to] then return { rows = rows, last = b, left = to, wrapped = true, further = further(stops, b), trouble = trouble } end
		seen[to] = true; rows = rows + 1; b = to
	end
	return { rows = rows, last = b, left = "never", trouble = trouble }
end
local function topOf(P, N)
	local start, sy
	for _, s in ipairs(N.stops(P.frame)) do
		local ok, _, y = N.valid(s)
		if ok and inPage(P, s.b) and (not start or y > sy) then start, sy = s.b, y end
	end
	return start
end
for _, case in ipairs({ { "modern", "tab" }, { "classic", "sort" }, { "modern", "combat" }, { "classic", false } }) do
	local skin, query = case[1], case[2]
	local T = skin .. ", " .. (query and ("searching \"" .. query .. "\"") or "the General page") .. ": "
	local n, M, pad, N = S.boot({ skin = skin })
	local P = n.SettingsPanel
	P:Show(); settle(M)
	if query then P:SetQuery(query); settle(M) end
	N.callFunctions = true
	local frame = P.frame
	check(frame.ctlPage == true, T .. "Settings asks for the page rule")
	local total, showing, showed = 0, 0, {}
	for _, s in ipairs(N.stops(frame)) do
		if inPage(P, s.b) and s.b:IsVisible() then total = total + 1; if N.valid(s) then showing = showing + 1; showed[s.b] = true end end
	end
	local start = topOf(P, N)
	local down = walk(P, M, pad, N, start, "down")
	check(type(down.left) == "table" and not inPage(P, down.left), T .. "Down, press after press, ends by leaving the page (" .. tostring(type(down.left) == "table" and N.name(down.left) or down.left) .. ")")
	check(down.further == 0, T .. "and leaves it from its last row only: none of its " .. total .. " stops lies further down (" .. tostring(down.further) .. ")")
	check(down.trouble == nil, T .. "each row chosen is brought into view (" .. tostring(down.trouble) .. ")")
	if total > showing then
		check(not showed[down.last], T .. "it went on past what showed at first (" .. showing .. " of " .. total .. " stops), to a last row that was out of sight")
	else
		check(showed[down.last], T .. "(a page that fits: its last row showed from the start)")
	end
	local up = walk(P, M, pad, N, down.last, "up")
	check(type(up.left) == "table" and (up.wrapped or not inPage(P, up.left)) and up.further == 0,
		T .. "Up from there leaves the page, or goes round, from its first row only (" .. tostring(up.further) .. " further up" .. (up.wrapped and ", round" or "") .. ")")
	check(up.trouble == nil, T .. "each row chosen on the way up is in view too")
	check(down.rows >= 2 and up.rows >= 2, T .. "rows passed: " .. down.rows .. " down, " .. up.rows .. " up")
	-- the footer is still a press away from the last row, and the page a press away from the footer
	local foot = down.left
	pad.select(frame, foot); settle(M, 2)
	local back = N.move(N.stops(frame), foot, "up")
	check(type(back) == "table" and inPage(P, back), T .. "from the footer, Up goes back into the page")
	-- and the whole window by the sweep: every stop reached, every press along its row or column
	P:Hide(); settle(M); P:Show(); settle(M)
	if query then P:SetQuery(query); settle(M) end
	N.callFunctions = false
	S.check(T .. "the sweep", N, frame, nil, nil)
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end
do
	-- what the rule is for: the same walk with the rule off leaves the page early, rows still under it
	local n, M, pad, N = S.boot({ skin = "modern" })
	local P = n.SettingsPanel
	P:Show(); settle(M)
	P:SetQuery("tab"); settle(M)
	N.callFunctions = true
	P.frame.ctlPage = nil
	n.Controller:LinkLines(P.frame)
	local down = walk(P, M, pad, N, topOf(P, N), "down")
	check(type(down.left) ~= "table" or inPage(P, down.left) or (down.further or 0) > 0, "(control) without the rule the same walk leaves the page with rows still under it (" .. tostring(down.further) .. ")")
	_G.BagSmithDB = nil
	-- only Settings asks
	local n2, M2 = S.boot({ skin = "modern" })
	n2.SettingsPanel:Show(); settle(M2)
	local asking = 0
	for f in pairs(n2.Controller.windows or {}) do if f.ctlPage then asking = asking + 1 end end
	check(asking == 1 and n2.SettingsPanel.frame.ctlPage == true, "only Settings asks for the page rule (" .. asking .. ")")
	local src = slurp("BagSmith/Core/Controller.lua")
	check(src:find("local want = self:LineWant(stops, nil, f, f.ctlPage)", 1, true), "a window's links ask the rule only when the window does")
	check(src:find("local want = self:LineWant(pass.stops, from, view.frame)", 1, true), "the bags' own pieces are linked as before")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 6. The build
------------------------------------------------------------------------
do
	local major, minor, patch, beta = VERSION:match("^(%d+)%.(%d+)%.(%d+)%-?b?e?t?a?(%d*)$")
	major, minor, patch, beta = tonumber(major), tonumber(minor), tonumber(patch), tonumber(beta)
	local later = major and (major > 2 or (major == 2 and (minor > 7 or (minor == 7 and (patch > 1 or (patch == 1 and (beta == nil or beta >= 2)))))))
	check(later, "the version: 2.7.1-beta2 or later (" .. VERSION .. ")")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.7%.1\n(.-)\n## ") or ""
	check(sec ~= "", "the changelog has a 2.7.1 section")
	check(sec:find("'View Button Opens Search'", 1, true) and sec:find("Settings > Windows > Gamepad", 1, true), "it tells of View and where its switch is")
	local _, named = sec:gsub("View Button Opens Search", "")
	local _, quoted = sec:gsub("'View Button Opens Search'", "")
	check(named >= 1 and named == quoted, "each time it names the switch, in single quotes (" .. quoted .. " of " .. named .. ")")
	check(sec:find("footer", 1, true) ~= nil or sec:find("row", 1, true) ~= nil, "and of Settings' page with a gamepad")
	check(sec:find("on%-screen keyboard") ~= nil, "beta1's two are still there")
	check(not sec:find("\226\128\148", 1, true) and not sec:find("\226\128\147", 1, true), "no dash in it")
	check(not sec:find('"Settings >', 1, true) and not sec:find("'Settings >", 1, true), "a path to a setting is not quoted")
	local card = slurp("BagSmith/Frames/WhatsNew.lua")
	check(not card:find('v = "2.7.1"', 1, true), "no What's New entry for the patch (Shweep: \"just leave the button change to a changelog entry\")")
end
