-- ======== 2.6.1-beta1: the Blizzard's Bags button ========
-- Shweep: "players have no way to easily open up Blizzard's bags if they ever need to in a sticky situation ... So I'm
-- thinking we add a like Blizzard Wow button next to the global travel mode and close ... a W with an infinity over it";
-- "I just want to give the players a way to get to the bags easily without having to change the setting about how they
-- get opened"; "Rather be up there for everyone all the time, but a setting is fine, just default true that it's up
-- there"; one press ("I want you to build it the way I asked"); and a What's New card that prints the button's art,
-- with a subtext "like an italicized font".
--   1. The button: in the bags window's title row, left of Global Inventory, in both looks; its words; its picture.
--   2. 'Hide the Blizzard's Bags Button' in Settings > General.
--   3 to 6. The visit: moved to core_2_6_1_beta2_tests.lua (by design since 2.6.1-beta2, the other way).
--   7. What's New: 2.6.1's card opens once, with the button's art and an italic note.
--   8. The build: the files, the changelog, the version.

local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	if o.layout then dofile("tests/layout.lua").install(M) end   -- true places and sizes
	local pad = o.pad and dofile("tests/controller.lua")(M, { on = true }) or nil
	-- Blizzard's one-bag window, beside the mock's thirteen bag frames
	_G.ContainerFrameCombinedBags = CreateFrame("Frame", "ContainerFrameCombinedBags", ContainerFrameContainer)
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local prof = { skin = o.skin or "modern", view = "icons", grp = "type" }
	for k, v in pairs(o.prof or {}) do prof[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = prof }, whatsNewSeen = o.seen or "9.9.9", whatsNewPatchSeen = o.patchSeen, quickOffered = true }
	if o.before then o.before(M) end
	local n = M.loadAddon("BagSmith")
	n.version = o.version or "2.6.1-beta1"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	-- Blizzard's bags, as the game opens and closes them: its one-bag window shows and hides (M.blizzard.opens = false:
	-- the game opens nothing)
	M.blizzard = { opens = true, opened = 0, closed = 0 }
	local open0, close0 = OpenAllBags, CloseAllBags
	_G.OpenAllBags = function(...)
		M.blizzard.opened = M.blizzard.opened + 1
		if M.blizzard.fails then error("the game's bags are busy") end
		local r = open0(...)
		if M.blizzard.opens then ContainerFrameCombinedBags:Show(); M.blizOpen = true end   -- (the game counts its bags open)
		return r
	end
	_G.CloseAllBags = function(...)
		M.blizzard.closed = M.blizzard.closed + 1
		local r = close0(...)
		ContainerFrameCombinedBags:Hide()
		return r
	end
	M.faithfulVisibility = true
	UIParent:Show(); ContainerFrameContainer:Show()
	if not o.shut then n.Window:Show(); settle() end
	return n, M, n.Window.main, settle, pad
end
local function click(b) b:GetScript("OnClick")(b, "LeftButton") end
local function said(M, from) local t = {}; for i = from, #M.log do t[#t + 1] = tostring(M.log[i]) end return table.concat(t, " // ") end
local function anchor(w) local p = w.points and w.points[1]; if p then return p[1], p[2], p[3], p[4], p[5] end end
local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- 1. The button
------------------------------------------------------------------------
do
	local n, M, V, settle = boot({})
	local View, b = n.View, V.btnBlizzard
	check(b ~= nil and b:IsShown(), "Modern: the bags window has the button, shown for everyone")
	check(View.BLIZZARD_BAGS == "Blizzard's Bags" and b.tip == "Blizzard's Bags", "its name is Blizzard's Bags, as Settings says it")
	check(View.BLIZZARD_BAGS_SUB == "Click, then press your bag key to open Blizzard's bags. BagSmith is back when you close them."   -- (by design since 2.6.1-beta2: BagSmith steps aside and the bag key opens them)   -- (by design since 2.6.1-beta3: Shweep, "use the recommended tooltip"; the line is worked out when shown, a gamepad's reads differently)
		and type(b.tipSub) == "function" and b.tipSub() == View.BLIZZARD_BAGS_SUB_PAD and View.BLIZZARD_BAGS_SUB_PAD == "Opens Blizzard's bags. BagSmith is back when you close them.",   -- (by design since 2.7.0-beta1: one press again for mouse and keyboard, so the one line for everyone)
		"and its tooltip says what it does, plainly")
	check(n.KeyBinds == nil or n.KeyBinds.BAG_LABEL == nil or n.KeyBinds.BAG_LABEL:find("Open with the Bag Keybind", 1, true), "(the setting it names is still called that)")
	local pt, rel, relPt, x = anchor(b)
	check(pt == "RIGHT" and rel == V.btnGlobal and relPt == "LEFT" and x == 0, "it sits left of Global Inventory, touching it")
	pt, rel, relPt, x = anchor(V.titleDivider)
	check(pt == "RIGHT" and rel == b and relPt == "LEFT" and x == -4, "the divider moved to its left: it is one of the window's own controls")
	pt, rel = anchor(V.btnSettings)
	check(pt == "RIGHT" and rel == V.titleDivider, "and Settings' cog still follows the divider")
	check(b.tex.texture == MEDIA .. "ui-blizzard-bags.tga" and View.BLIZZARD_ICON == b.tex.texture, "its picture is the new icon")
	check(b:GetWidth() == V.btnGlobal:GetWidth() and b.tex:GetWidth() == V.btnGlobal.tex:GetWidth(), "the size of the icons beside it")
	check(n.Window.bank == nil or n.Window.bank.btnBlizzard == nil, "the bank window has none")
	for _, v in pairs(n.views or {}) do if v ~= V then check(v.btnBlizzard == nil, "nor any other window") end end
	-- a game that was running when the update came hasn't seen the new file: the bag bar's picture instead
	local set0 = b.tex.SetTexture
	b.tex.SetTexture = function(self, path) if path == View.BLIZZARD_ICON then return false end return set0(self, path) end
	n.SetIcon(b.tex, View.BLIZZARD_ICON, View.BLIZZARD_ICON_FALLBACK)
	check(b.tex.texture == MEDIA .. "ui-bagbar.tga", "a picture the game hasn't seen yet: the bag bar's shows, never a blank button")
	b.tex.SetTexture = set0
	-- and so from the start, in the window as it is built
	local ICON = View.BLIZZARD_ICON
	local n9, M9, V9 = boot({ before = function(M)
		local tex0 = M.tex
		M.tex = function(...)
			local t = tex0(...)
			local set = t.SetTexture
			t.SetTexture = function(self, path) if path == ICON then return false end return set(self, path) end
			return t
		end
	end })
	check(V9.btnBlizzard.tex.texture == MEDIA .. "ui-bagbar.tga", "built in a game that hasn't seen the file: the bag bar's picture from the start")
	-- Travel Mode keeps it, the divider still left of it
	V:ApplyTravel(true); settle()
	pt, rel = anchor(V.titleDivider)
	check(b:IsShown() and rel == b, "Travel Mode: still there, the divider left of it")
	V:ApplyTravel(false); settle()
	check((n.errors or 0) == 0, "no errors")
end
-- The title row at the narrowest window (440 px): the button takes its 24 px from what is left of the icons, and the
-- row still fits. With the Disenchant Helper's or Gear Sets' button there too and another character picked, the title's
-- words step aside (Modern), and with both the picker gives up a little more: nothing runs under the icons.
do
	local function deep(t) if type(t) ~= "table" then return t end local o = {}; for k, v in pairs(t) do o[k] = deep(v) end return o end
	local function at440(o)
		local n, M, V, settle = boot({ layout = true, skin = o.skin, prof = { hideBlizzBagsBtn = o.hide or false, deEnabled = o.de or false } })
		if o.sets then n.GearSets.Available = function() return true end end
		if o.alt then
			n:SaveCache()
			local mine = BagSmithDB.cache[n:CharKey()]
			local a = deep(mine); a.name, a.guid = "Wolfgangster Longname", "Player-1-ALT00001"
			BagSmithDB.cache["Wolfgangster Longname - " .. mine.realm] = a
			V:PickOwner("Wolfgangster Longname - " .. mine.realm); settle()
		end
		V:RefreshToolbar(); V:UpdateTitle(); settle()
		local inset = V.frame:GetWidth() - V.title:GetWidth()
		V.titleWidth0 = V.title.GetWidth
		V.title.GetWidth = function() return 440 - inset end
		V:LayoutTitleRow()
		local f = V.titleFit
		local text = V.titleText:GetText() or ""
		local tw = (text == "" and 0 or V.titleText:GetStringWidth()) + 8
		local reset = (V.charReset and V.charReset:IsShown()) and (2 + V.charReset:GetWidth()) or 0
		local need = (V.classicApplied and 2 or 22) + (V.classicApplied and 0 or tw) + 10 + f.picker + reset
		return n, V, f, text, need
	end
	local n, V, f, text, need = at440({})
	local FR = n.View.FromRight
	check(FR(V.btnSettings, V.title) - FR(V.btnGlobal, V.title) == 24 + 4 + 1 + 4 + 24, "the row counts the button: Settings' cog sits its width further left (" .. tostring(FR(V.btnSettings, V.title) - FR(V.btnGlobal, V.title)) .. ")")
	check(text == "Bags" and f.picker >= 110 and need <= f.room and not f.bare, "440 px: the title, and the picker above its narrowest (" .. f.picker .. " px)")
	n, V, f, text, need = at440({ alt = true })
	check(text == "Bags" and f.picker >= 110 and need <= f.room and V.charReset:IsShown(), "another character picked: the same, with its X (" .. f.picker .. " px)")
	n, V, f, text, need = at440({ alt = true, de = true })
	check(V.btnDisenchant:IsShown() and f.bare == true and text == "", "with the Disenchant Helper's button too: the title's words step aside")
	check(f.picker >= 110 and need <= f.room, "and the picker keeps its narrowest width or more, clear of the icons (" .. f.picker .. " px, " .. need .. " of " .. f.room .. ")")
	n, V, f, text, need = at440({ alt = true, de = true, sets = true })
	check(V.btnDisenchant:IsShown() and V.btnGearSets:IsShown() and f.bare == true and text == "", "with Gear Sets' as well: the same")
	check(f.picker >= n.View.TITLE_FIT.PICKER_FLOOR and f.picker < 110 and need <= f.room, "and the picker gives up a little more, still clear of the icons (" .. f.picker .. " px, " .. need .. " of " .. f.room .. ")")
	n, V, f, text, need = at440({ de = true })
	check(text == "Bags" and not f.bare and f.picker >= 110 and need <= f.room, "your own bags with one of them: the title stays (" .. f.picker .. " px)")
	n, V, f, text, need = at440({ de = true, sets = true })
	check(f.bare == true and text == "" and f.picker >= 110 and need <= f.room, "your own bags with both: the words step aside, the picker at its narrowest or more (" .. f.picker .. " px)")
	-- hidden, the row is as 2.6.0 had it
	n, V, f, text, need = at440({ alt = true, de = true, hide = true })
	check(text == "Bags" and not f.bare and f.picker >= 110 and need <= f.room, "the button hidden: the row as it was, title and all (" .. f.picker .. " px)")
	-- wide enough, nothing steps aside
	n, V, f, text = at440({ alt = true, de = true, sets = true })
	V.title.GetWidth = V.titleWidth0; V:LayoutTitleRow()
	check(V.titleText:GetText() == "Bags" and not V.titleFit.bare and V.titleFit.picker == 170, "at the usual width: the title and the full picker")
	-- Classic: the button is in the title strip, so the row under it has the room it had
	n, V, f, text, need = at440({ skin = "classic", alt = true, de = true, sets = true })
	check(not f.bare and f.picker >= 110, "Classic: the row keeps its room (" .. f.picker .. " px)")
	check((n.errors or 0) == 0, "no errors")
end
do
	local n, M, V, settle = boot({ skin = "classic" })
	local b = V.btnBlizzard
	check(b ~= nil and b:IsShown() and b.redArt ~= nil, "Classic: a red button, as Global Inventory and Travel Mode are")
	local pt, rel, relPt = anchor(b)
	check(pt == "RIGHT" and rel == V.btnGlobal and relPt == "LEFT", "Classic: left of Global Inventory, in the title strip")
	check(V.classicClose == nil or b:GetFrameLevel() == V.btnGlobal:GetFrameLevel(), "Classic: drawn above the strip's art, as the globe is")
	check(b:GetWidth() == V.btnGlobal:GetWidth() and b:GetHeight() == V.btnGlobal:GetHeight(), "Classic: the globe's size")
	check(V.titleDivider == nil or not V.titleDivider:IsShown(), "Classic: no divider, as before")
	n.db.skin = "modern"; n:Fire("SETTINGS_CHANGED", "skin"); settle()
	pt, rel = anchor(b)
	check(b:IsShown() and rel == V.btnGlobal, "back to Modern: still left of the globe")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Hide the Blizzard's Bags Button
------------------------------------------------------------------------
do
	for _, skin in ipairs({ "modern", "classic" }) do
		local n, M, V, settle = boot({ skin = skin })
		local b = V.btnBlizzard
		check(n.db.hideBlizzBagsBtn == false, skin .. ": off unless you turn it on: the button is there for everyone")
		n.db.hideBlizzBagsBtn = true; n:Fire("SETTINGS_CHANGED", "hideBlizzBagsBtn"); settle()
		check(not b:IsShown(), skin .. ": on, the button is gone")
		if skin == "modern" then
			local _, rel = anchor(V.titleDivider)
			check(rel == V.btnGlobal, "modern: and the divider is back left of the globe")
		end
		n.Window:Hide(); settle(); n.Window:Show(); settle()
		check(not b:IsShown(), skin .. ": it stays gone when the bags open again")
		V:ApplyTravel(true); settle(); V:ApplyTravel(false); settle()
		check(not b:IsShown(), skin .. ": and through Travel Mode")
		n.db.hideBlizzBagsBtn = false; n:Fire("SETTINGS_CHANGED", "hideBlizzBagsBtn"); settle()
		local _, rel = anchor(b)
		check(b:IsShown() and rel == V.btnGlobal, skin .. ": off again, it is back where it was")
		check((n.errors or 0) == 0, skin .. ": no errors")
	end
	-- saved on: hidden from the first open
	local n, M, V = boot({ prof = { hideBlizzBagsBtn = true } })
	check(not V.btnBlizzard:IsShown(), "saved on: hidden from the first open")
	local _, rel = anchor(V.titleDivider)
	check(rel == V.btnGlobal, "saved on: the divider left of the globe")
	-- its row in Settings > General, in the Blizzard's Interface card, after Hide Blizzard's Bag Bar
	local n2, M2, _, settle2 = boot({})
	local P = n2.SettingsPanel
	P:Show(); settle2(); P:ShowPage("general"); settle2()
	local function row(key) for _, w in ipairs(P.pools.check or {}) do if w:IsShown() and w.key == key then return w end end end
	local function more(title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
	local card = more("Blizzard's Interface")
	check(card ~= nil, "Settings > General has its Blizzard's Interface card")
	check(row("hideBlizzBagsBtn") == nil, "folded, as it was: its settings out of sight")
	P:OpenMore("general/Blizzard's Interface", true); P:Refresh(); settle2()
	local a, c = row("hideBlizzBagBar"), row("hideBlizzBagsBtn")
	check(a and c, "the card holds Hide the Blizzard's Bags Button, with Hide Blizzard's Bag Bar")
	check(a and c and -(a.points[1][5]) < -(c.points[1][5]), "after it")
	local src = dofile("tests/plainwords.lua")(readAll("BagSmith/Frames/SettingsPanel.lua"))
	check(src:find([[self:Check("hideBlizzBagsBtn", "Hide the Blizzard's Bags Button", "Hides the 'Blizzard's Bags' button at the top right of your bags.")]], 1, true),   -- (by design since 2.6.1-beta2: Shweep, "the setting description is hard to understand for this": it names the button and where it is)
		"its label and help, in Settings' words")
	if c then
		c.box:SetChecked(true); click(c.box); settle2()
		check(n2.db.hideBlizzBagsBtn == true and not n2.Window.main.btnBlizzard:IsShown(), "ticked in Settings: the button goes at once")
		c = row("hideBlizzBagsBtn"); if c then c.box:SetChecked(false); click(c.box); settle2() end
		check(n2.db.hideBlizzBagsBtn == false and n2.Window.main.btnBlizzard:IsShown(), "unticked: it is back at once")
	end
	check((n2.errors or 0) == 0, "no errors")
end

-- 3 to 6. (by design since 2.6.1-beta2) The visit itself, what it never does, BagSmith's bags opened during one, and the
-- gamepad were checked here against beta1's one press (BagSmith calling OpenAllBags). The game refused what Blizzard's
-- bags then did, so beta2 has BagSmith only step aside and the player's own bag key open them. Those checks, written
-- for that, are in core_2_6_1_beta2_tests.lua.

------------------------------------------------------------------------
-- 7. What's New
------------------------------------------------------------------------
-- (By design since 2.7.0-beta1: Shweep, "there will not be a 2.6.1 it will all be 2.7 now". The card these checks were
-- written for is 2.7's: a new release, so it opens by itself on its own tab; the button's art, the note in italics and
-- the pointer to 2.6's card are as they were; the words are his of 15 Dec, pinned in full in the 2.7 set.)
do
	local n, M, V, settle = boot({ seen = "2.6.0", shut = true, version = "2.7.0-beta1" })
	local WN, View = n.WhatsNew, n.View
	local e = (function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.0" then return x end end return { items = {} } end)(WN)   -- (by design since 2.7.2-beta3, Shweep: "let's have a card now for this in what's new w/ everything in this patch": 2.7.2's card is the first entry now, an update under 2.7's tab; 2.7's own is found by its version)
	check(e.v == "2.7.0" and e.heading == "A Holiday Gift - One More Update", "2.7's card is the newest entry, under Shweep's heading")
	check(e.opens == nil, "a new release: it opens by itself as every release does")
	check(#e.items == 6, "six items")   -- (by design since 2.7.0-beta8: Shweep, "yes can fold 4 into 3" and "keep the new ones": hiding the button is the button's own last sentence, and three items follow it; six in all)
	check(e.art and e.art.file == View.BLIZZARD_ICON_LARGE and e.art.file == MEDIA .. "ui-blizzard-bags-large.tga", "it prints the button's art")
	check(e.art.caption == "The new 'Blizzard's Bags' button, at the top right of your bags beside 'Global Inventory'.", "and says where the button is")
	check(e.items[3]:find("|cfffac775A Button for Blizzard's Bags:|r", 1, true) and e.items[3]:find("'Open with the Bag Keybind'", 1, true), "the button's item names it and the setting it leaves alone")
	check(e.items[3]:find("'Hide the Blizzard's Bags Button'", 1, true) and e.items[3]:find("Settings > General", 1, true), "and ends with how to hide it")   -- (by design since 2.7.0-beta8: Shweep, "yes can fold 4 into 3" and "keep the new ones": hiding the button is the button's own last sentence, and three items follow it; six in all)
	check(WN.Linkify(e.items[3]):find(WN.LINK_COLOR, 1, true) ~= nil, "and its Settings > General is a link that opens Settings there")
	check(e.note and e.note:find("Blizzard blocks addons", 1, true) and e.note:find("The button is there for those times", 1, true), "the note says why: Blizzard blocks addons from starting certain actions, so the button is there for those times")
	check(e.note:find("holiday gift", 1, true) and e.note:find("final update before the holiday break", 1, true), "and that it is a holiday gift, the final update before the holiday break")
	local all = table.concat(e.items, " ") .. " " .. e.note .. " " .. e.art.caption .. " " .. e.remind.text
	check(not all:find("\226\128\148", 1, true) and not all:find("\226\128\147", 1, true), "no dashes between sentences")
	check(not all:find("add%-on") and not all:find("in a fight", 1, true) and not all:find("Gamepad", 1, true) and not all:find("game's bags", 1, true), "addon, gamepad, Blizzard's bags: the words players know")
	-- an update: it opens by itself with the bags, on its own notes
	check(WN:Pending() and WN:UnseenOpener() == nil and #WN:UnseenReleases() == 1, "coming from 2.6.0: the new release's card is waiting")
	n.Window:Show(); settle()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and f.sub == nil and f.entries[f.sel].v == "2.7.0", "it opens with the bags, on 2.7's own tab")
	check(f.art and f.art.tex:IsShown() and f.art.tex.texture == e.art.file, "the button's art shows")
	local c = f.art.tex.color
	check(c and math.abs(c[1] - 0.98) < 0.01 and math.abs(c[2] - 0.78) < 0.01 and math.abs(c[3] - 0.46) < 0.01, "in gold, as the items' titles are")
	check(f.art.tex:GetWidth() == 32 and f.art.plate:GetWidth() == 40 and f.art.plate:IsShown(), "32 px, on a faint plate")
	check(f.art.caption:IsShown() and f.art.caption.text == e.art.caption, "with where to find it beside it")
	check(f.note:IsShown() and f.note.text == e.note, "the note shows under the items")
	-- (by design since 2.7.0-beta10: the note's italics come from a font object of its own, WN.NoteFont, not from the
	-- text's own SetFont, which Forever refuses for a file the game hasn't drawn yet. This stand-in has no font objects,
	-- so here the note is in the game's own face and no text is given the file. The italics themselves, in a stand-in of
	-- his client: tests/releases/2.7/core_2_7_0_beta10_tests.lua)
	check(f.noteItalic == false and f.note.font == nil and WN.NOTE_FONT == "Interface\\AddOns\\BagSmith\\Media\\Fonts\\Inter-Italic.ttf", "no font objects in this stand-in: the note in the game's own face, and no text given the italic file")
	local shownItems = 0
	for _, s in ipairs(f.lines) do if s:IsShown() then shownItems = shownItems + 1 end end
	check(shownItems == 1 + 6, "the heading and six items: nobody who saw 2.6's card is sent back to it")   -- (by design since 2.7.0-beta8: Shweep, "yes can fold 4 into 3" and "keep the new ones": hiding the button is the button's own last sentence, and three items follow it; six in all)
	-- the 2.6 tab's own notes have no art
	WN:Select(f.sel + 1); settle()
	check(f.entries[f.sel].v == "2.6.0" and f.sub == nil and not f.art.tex:IsShown() and not f.art.plate:IsShown() and not f.art.caption:IsShown() and not f.note:IsShown(), "2.6's own notes: no art, no note")
	WN:Select(f.sel - 1); settle()
	check(f.entries[f.sel].v == "2.7.0" and f.art.tex:IsShown() and f.art.plate:IsShown() and f.art.caption:IsShown() and f.note:IsShown(), "back on 2.7's notes: the art, its plate, its line and the note again")
	WN:Close(); settle()
	n.Window:Hide(); settle(); n.Window:Show(); settle()
	check(not f:IsShown() and not WN:Pending(), "closed: it doesn't open again")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- straight from 2.5: on 2.7's notes, with a pointer to 2.6's own card
	local n, M, V, settle = boot({ seen = "2.5.3", shut = true, version = "2.7.0-beta1" })
	local WN = n.WhatsNew
	local e = (function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.0" then return x end end return { items = {} } end)(WN)   -- (by design since 2.7.2-beta3, Shweep: "let's have a card now for this in what's new w/ everything in this patch": 2.7.2's card is the first entry now, an update under 2.7's tab; 2.7's own is found by its version)
	check(e.remind and e.remind.before == "2.6.0" and e.remind.text == "|cfffac775New to 2.6?|r Click the 2.6 tab above for everything else that's new, like seeing the bags your alts have equipped.",
		"2.7's card carries a pointer to 2.6's")
	n.Window:Show(); settle()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and f.entries[f.sel].v == "2.7.0", "coming from 2.5: the card opens on 2.7's notes")
	local items = WN:Items(e)
	check(#items == 7 and items[7] == e.remind.text, "with one more item: click the 2.6 tab for everything else that's new")   -- (by design since 2.7.0-beta8: the card has six items of its own now)
	WN:Select(f.sel + 1); settle()
	check(f.sub == nil and f.entries[f.sel].v == "2.6.0", "and the 2.6 tab shows 2.6's own card")
	WN:Close(); settle()
	check(not WN:Pending(), "closed: all seen")
	-- a first install sees nothing
	local n2, M2, V2, settle2 = boot({ shut = true, before = function() _G.BagSmithDB = nil end })   -- (no saved data at all)
	n2.Window:Show(); settle2()
	check(not (BagSmithWhatsNew and BagSmithWhatsNew:IsShown() and n2.WhatsNew:Pending()), "a first install: nothing waits")
	-- What's New turned off: nothing opens
	local n3, M3, V3, settle3 = boot({ seen = "2.6.0", shut = true, version = "2.7.0-beta1", prof = { whatsNew = false } })
	n3.Window:Show(); settle3()
	check(not n3.WhatsNew:Pending(), "Show What's New After Updates off: nothing opens")
	-- a game that hasn't seen the new font file: the note in the game's own face
	local n4, M4, V4, settle4 = boot({ seen = "2.6.0", shut = true, version = "2.7.0-beta1" })
	local fs = UIParent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	local fo
	fs.SetFont = function() fo = nil; return false end   -- (a refused font can leave a text with no face at all)
	fs.SetFontObject = function(self, o) fo = o or "small" end
	check(n4.WhatsNew.Italic(fs) == false and fo ~= nil, "a font file the game hasn't seen yet: the note is put back in the game's own face")
	fs.SetFont = function() fo = nil end   -- (a client whose SetFont says nothing either way)
	check(n4.WhatsNew.Italic(fs) == false and fo ~= nil, "a client that doesn't say whether the font took: the game's own face, which always shows")
	-- (by design since 2.7.0-beta10: the text's own SetFont is not asked at all any more; whatever it would answer, with
	-- no font objects the note is in the game's own face)
	local asked = 0
	fs.SetFont = function() asked = asked + 1; return 1 end   -- (older clients answer 1)
	check(n4.WhatsNew.Italic(fs) == false and asked == 0 and fo ~= nil, "a text's own SetFont is not asked, whatever it would answer: the game's own face here")
	fs.SetFont = function() fo = nil; error("no such font") end
	check(n4.WhatsNew.Italic(fs) == false and fo ~= nil, "nor does a client that raises an error there break the card")
	check((n.errors or 0) == 0 and (n3.errors or 0) == 0 and (n4.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 8. The build
------------------------------------------------------------------------
do
	local function tga(path)
		local d = readAll(path)
		local w, h = d:byte(13) + d:byte(14) * 256, d:byte(15) + d:byte(16) * 256
		return d:byte(3), w, h, d:byte(17), #d
	end
	local kind, w, h, bpp = tga("BagSmith/Media/ui-blizzard-bags.tga")
	check(kind == 10 and w == 32 and h == 32 and bpp == 32, "the button's icon: a 32 px TGA with alpha, as the other icons are packed")
	kind, w, h, bpp = tga("BagSmith/Media/ui-blizzard-bags-large.tga")
	check(kind == 10 and w == 64 and h == 64 and bpp == 32, "What's New's: 64 px")
	local font = readAll("BagSmith/Media/Fonts/Inter-Italic.ttf")
	check(#font > 30000 and #font < 80000 and font:sub(1, 4) == "\0\1\0\0", "Inter Italic ships, cut to size")
	check(readAll("BagSmith/Media/Fonts/OFL-Inter.txt"):find("SIL OPEN FONT LICENSE", 1, true) ~= nil, "under the license already shipped for Inter")
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("## Version: 2%.7%.%d") ~= nil or toc:find("## Version: 2%.[8-9]") ~= nil or toc:find("## Version: [3-9]%.") ~= nil, "the version is 2.7.0 or later")   -- (by design since 2.7.1-beta1: on to the patch)   -- (by design since 2.7.0-beta1: no 2.6.1, it is all 2.7)
	local log = readAll("BagSmith/CHANGELOG.md")
	check((log:sub(1, 9) == "## 2.7.0\n" or log:find("\n## 2.7.0\n", 1, true) ~= nil), "the changelog opens with 2.7.0")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
	local sec = log:sub((log:sub(1, 9) == "## 2.7.0\n" and 1) or ((log:find("\n## 2.7.0\n", 1, true) or 0) + 1), (log:find("\n## 2.6.0\n", 1, true)))   -- (by design since 2.7.1-beta2: 2.7.0's own section, from its heading; a patch's section now sits above it with headings and words of its own)
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("\nNew:\n", 1, true) and flat:find("\n- A button for Blizzard's bags, at the top right of your bags beside 'Global Inventory'.", 1, true) ~= nil, "New: the button, and where it is")   -- (by design since 2.7.0-beta1: the second line under New, after Bind to Action Bar)
	check(flat:find("'Open with the Bag Keybind' stays just as you set it", 1, true) and flat:find("It can't be used in combat.", 1, true)
		and flat:find("'Hide the Blizzard's Bags Button' in Settings > General", 1, true), "what it leaves alone, when it can't be used, how to hide it")
	check(not sec:find("\226\128\148", 1, true) and not sec:find("add%-on") and not sec:find("in a fight", 1, true), "in the words players know")
	for line in sec:gmatch("[^\n]+") do if #line > 118 then check(false, "a changelog line too long: " .. line) end end
	local hooks = readAll("BagSmith/Core/Hooks.lua")
	local _, calls = hooks:gsub("pcall%(OpenAllBags%)", "")
	check(calls == 0, "BagSmith calls Blizzard's OpenAllBags nowhere")   -- (by design since 2.6.1-beta2: nowhere, the game having refused what followed with a gamepad; since 2.7.0-beta1: one place again, Shweep's "bring back one press for mouse and keyboard"; since 2.7.3-beta1: nowhere again, that call's marks having reached every item right-click after a bank visit, the one press kept by a secure button on the game's own bag buttons)
end
