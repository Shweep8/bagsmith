-- ======== 2.6.1-beta1: the Blizzard's Bags button ========
-- Shweep: "players have no way to easily open up Blizzard's bags if they ever need to in a sticky situation ... So I'm
-- thinking we add a like Blizzard Wow button next to the global travel mode and close ... a W with an infinity over it";
-- "I just want to give the players a way to get to the bags easily without having to change the setting about how they
-- get opened"; "Rather be up there for everyone all the time, but a setting is fine, just default true that it's up
-- there"; one press ("I want you to build it the way I asked"); and a What's New card that prints the button's art,
-- with a subtext "like an italicized font".
--   1. The button: in the bags window's title row, left of Global Inventory, in both looks; its words; its picture.
--   2. 'Hide the Blizzard's Bags Button' in Settings > General.
--   3. A visit: one press closes BagSmith's bags and opens Blizzard's; closing them brings BagSmith back to the bag key.
--   4. What a visit never does: save anything, run in combat, leave BagSmith aside when Blizzard's bags don't open.
--   5. BagSmith's bags opened during a visit end it.
--   6. With a gamepad.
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
	check(View.BLIZZARD_BAGS_SUB == "Opens Blizzard's own bags this once, for the few things only they can do. BagSmith is back when you close them, and 'Open with the Bag Keybind' stays as it is."
		and b.tipSub == View.BLIZZARD_BAGS_SUB, "and its tooltip says what it does, in Settings' words")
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
	local src = readAll("BagSmith/Frames/SettingsPanel.lua")
	check(src:find([[self:Check("hideBlizzBagsBtn", "Hide the Blizzard's Bags Button", "Hides the button in the top right of your bags that opens Blizzard's own bags this once.")]], 1, true),
		"its label and help, in Settings' words")
	if c then
		c.box:SetChecked(true); click(c.box); settle2()
		check(n2.db.hideBlizzBagsBtn == true and not n2.Window.main.btnBlizzard:IsShown(), "ticked in Settings: the button goes at once")
		c = row("hideBlizzBagsBtn"); if c then c.box:SetChecked(false); click(c.box); settle2() end
		check(n2.db.hideBlizzBagsBtn == false and n2.Window.main.btnBlizzard:IsShown(), "unticked: it is back at once")
	end
	check((n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. A visit
------------------------------------------------------------------------
do
	local n, M, V, settle = boot({})
	local H, b = n.Hooks, V.btnBlizzard
	check(H.visiting == false and not H:BlizzardBagsShown(), "(control) no visit, none of Blizzard's bags on the screen")
	check(ContainerFrameCombinedBags:GetParent() == H.parked and ContainerFrame3:GetParent() == H.parked, "(control) Blizzard's closed bag frames wait parked")
	local saved = n.db.replaceBlizzardBags
	check(saved == true, "(control) 'Open with the Bag Keybind' is on")
	local at = #M.log + 1
	click(b)
	check(not n.Window:IsShown(), "one press: BagSmith's bags close")
	check(M.blizzard.opened == 1 and ContainerFrameCombinedBags:IsVisible() and H:BlizzardBagsShown(), "and Blizzard's bags open, in the same press")
	check(H.visiting == true, "a visit is on")
	check(ContainerFrameCombinedBags:GetParent() == ContainerFrameContainer and ContainerFrame3:GetParent() ~= H.parked, "Blizzard's bag frames are back in their own place")
	check(n.db.replaceBlizzardBags == saved and BagSmithDB.profiles.Default.replaceBlizzardBags ~= false, "'Open with the Bag Keybind' is as it was: nothing is saved")
	check(said(M, at) == "", "and nothing is said in chat")
	settle()
	check(H.visiting == true and H:BlizzardBagsShown() and not n.Window:IsShown(), "a moment later: still Blizzard's bags, BagSmith aside")
	-- the bag key during a visit is Blizzard's
	ToggleAllBags(); settle()
	check(not n.Window:IsShown(), "the bag key during a visit doesn't open BagSmith")
	check(not H:BlizzardBagsShown() and H.visiting == false, "it closed Blizzard's bags, and the visit is over a moment later")
	check(ContainerFrameCombinedBags:GetParent() == H.parked and ContainerFrame3:GetParent() == H.parked, "their closed frames wait parked again")
	check(not n.Window:IsShown(), "the press that closed them didn't open BagSmith as well")
	-- and BagSmith is back on the bag key
	M.blizOpen = false
	ToggleAllBags(); settle()
	check(n.Window:IsShown() and not ContainerFrameCombinedBags:IsVisible(), "the next press of the bag key opens BagSmith's bags")
	check(H.visiting == false, "no visit")
	-- a second visit works the same; Escape (the game hides its frames itself) ends it too
	local opened = M.blizzard.opened
	click(b); settle()
	check(H.visiting and M.blizzard.opened == opened + 1 and H:BlizzardBagsShown() and not n.Window:IsShown(), "a second visit: the same")
	ContainerFrameCombinedBags:Hide(); settle()
	check(H.visiting == false and ContainerFrameCombinedBags:GetParent() == H.parked, "closed with Escape or their X: over, the frames parked")
	check(not n.Window:IsShown(), "and BagSmith stays shut until asked for")
	-- at a vendor during a visit: BagSmith doesn't open over Blizzard's bags
	click(b); settle()
	n.Window:Hide(); settle()
	M.fire("MERCHANT_SHOW"); settle()
	check(H.visiting and not n.Window:IsShown(), "a vendor during a visit: BagSmith's bags don't open over Blizzard's")
	M.fire("MERCHANT_CLOSED"); settle()
	ContainerFrameCombinedBags:Hide(); settle()
	check(H.visiting == false, "(the visit ended)")
	-- with several of Blizzard's bags open, the visit lasts until the last one closes
	click(b); settle()
	ContainerFrame2:SetParent(ContainerFrameContainer); ContainerFrame2:Show(); H:WatchVisit()
	ContainerFrameCombinedBags:Hide(); settle()
	check(H.visiting == true, "one of Blizzard's bags still open: still a visit")
	ContainerFrame2:Hide(); settle()
	check(H.visiting == false and ContainerFrame2:GetParent() == H.parked, "the last one closed: over")
	check((n.errors or 0) == 0, "no errors")
end
-- BagSmith's bags shut when the button... can't be: it is on the bags. But the visit can start with Blizzard's frames
-- counted open (the game opened them unseen, under BagSmith's hidden frame, as it does on each press of the bag key)
do
	local n, M, V, settle = boot({})
	local H = n.Hooks
	ContainerFrame1:Show()   -- parked and shown: open to the game, never seen
	check(ContainerFrame1:IsShown() and not ContainerFrame1:IsVisible(), "(control) a frame the game counts open, unseen")
	check(not H:BlizzardBagsShown(), "which is not one of Blizzard's bags on the screen")
	click(V.btnBlizzard); settle()
	check(H.visiting and H:BlizzardBagsShown() and ContainerFrame1:GetParent() ~= H.parked, "a visit starts all the same, that frame back in its own place")
	CloseAllBags(); ContainerFrame1:Hide(); settle()
	check(H.visiting == false and not n.Window:IsShown(), "and ends when they close")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. What a visit never does
------------------------------------------------------------------------
do
	-- in combat: refused, with its words
	local n, M, V, settle = boot({})
	local H = n.Hooks
	check(H.VISIT_COMBAT == "Blizzard's bags can't open in combat. Try again once combat ends." and n.CLEAN_IN_COMBAT == "Clean Up can't run in combat. Try again once combat ends.",
		"what it says in combat, as Clean Up says it")
	check(H.VISIT_FAILED == "Blizzard's bags can't open right now, so BagSmith is back.", "what it says when Blizzard's bags don't open")
	M.combat = true
	local at = #M.log + 1
	click(V.btnBlizzard); settle()
	check(H.visiting == false and M.blizzard.opened == 0 and n.Window:IsShown(), "in combat: nothing happens, BagSmith's bags stay open")
	check(said(M, at):find(H.VISIT_COMBAT, 1, true) ~= nil, "and it says to try again once combat ends")
	check(ContainerFrameCombinedBags:GetParent() == H.parked, "Blizzard's frames stay parked")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	check(H.visiting == false and n.Window:IsShown() and M.blizzard.opened == 0, "after combat: nothing was left waiting")
	-- Blizzard's bags don't open: BagSmith is back at once
	M.blizzard.opens = false
	at = #M.log + 1
	click(V.btnBlizzard)
	check(H.visiting == true and not n.Window:IsShown(), "(the game opens nothing: for one frame BagSmith is aside)")
	settle()
	check(H.visiting == false and n.Window:IsShown(), "a frame later: no visit, BagSmith's bags open again")
	check(said(M, at):find(H.VISIT_FAILED, 1, true) ~= nil, "and it says so")
	check(ContainerFrameCombinedBags:GetParent() == H.parked, "the frames parked again")
	-- the game's own function raises an error: the same
	M.blizzard.opens, M.blizzard.fails = true, true
	at = #M.log + 1
	click(V.btnBlizzard); settle()
	check(H.visiting == false and n.Window:IsShown() and said(M, at):find(H.VISIT_FAILED, 1, true) ~= nil, "the game's own function fails: BagSmith is back, and says so")
	M.blizzard.fails = nil
	-- no such function on this client
	local keep = OpenAllBags
	_G.OpenAllBags = nil
	at = #M.log + 1
	click(V.btnBlizzard)
	check(H.visiting == false and n.Window:IsShown() and ContainerFrameCombinedBags:GetParent() == H.parked, "a client with no such function: BagSmith never steps aside, not for a frame")
	settle()
	check(H.visiting == false and n.Window:IsShown() and said(M, at):find(H.VISIT_FAILED, 1, true) ~= nil, "it stays, and says so")
	local _, times = said(M, at):gsub(H.VISIT_FAILED:gsub("%p", "%%%0"), "")
	check(times == 1, "once")
	_G.OpenAllBags = keep
	check((n.errors or 0) == 0, "no errors")
end
do
	-- combat starts during a visit: it ends once combat does
	local n, M, V, settle = boot({})
	local H = n.Hooks
	click(V.btnBlizzard); settle()
	M.combat = true
	ContainerFrameCombinedBags:Hide(); M.blizOpen = false; settle()
	check(H.visiting == true and ContainerFrameCombinedBags:GetParent() ~= H.parked, "Blizzard's bags closed in combat: still a visit (their frames can't be parked in combat)")
	ToggleAllBags(); settle()
	check(not n.Window:IsShown() and H:BlizzardBagsShown(), "the bag key in that combat still opens Blizzard's bags")
	ContainerFrameCombinedBags:Hide(); M.blizOpen = false; settle()
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	check(H.visiting == false and ContainerFrameCombinedBags:GetParent() == H.parked, "combat over: the visit is over, the frames parked")
	ToggleAllBags(); settle()
	check(n.Window:IsShown(), "and the bag key opens BagSmith again")
	-- a reload always comes back to BagSmith: nothing about a visit is saved
	check(BagSmithDB.profiles.Default.visiting == nil and BagSmithDB.visiting == nil, "nothing about a visit is saved")
	local saw = false
	local function walk(t, d) if d > 6 then return end for k, v in pairs(t) do if tostring(k):lower():find("visit") then saw = true end if type(v) == "table" then walk(v, d + 1) end end end
	walk(BagSmithDB, 0); walk(BagSmithCharDB, 0)
	check(not saw, "anywhere in the saved data")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. BagSmith's bags opened during a visit end it
------------------------------------------------------------------------
do
	for _, how in ipairs({ "toggle", "show", "direct", "bank" }) do
		local n, M, V, settle = boot({})
		local H = n.Hooks
		click(V.btnBlizzard); settle()
		check(H.visiting and H:BlizzardBagsShown() and not n.Window:IsShown(), how .. ": (control) a visit, Blizzard's bags open")
		local closed = M.blizzard.closed
		if how == "toggle" then n.Window:Toggle()
		elseif how == "show" then n.Window:Show()
		elseif how == "direct" then V:Show()
		else M.fire("BANKFRAME_OPENED") end
		check(n.Window:IsShown() and H.visiting == false, how .. ": BagSmith's bags are open, and the visit is over at once (the bag key is BagSmith's again in that same frame)")
		settle()
		check(n.Window:IsShown(), how .. ": BagSmith's bags are open")
		check(H.visiting == false, how .. ": and the visit is over")
		check(M.blizzard.closed > closed and not H:BlizzardBagsShown(), how .. ": Blizzard's bags closed")
		check(ContainerFrameCombinedBags:GetParent() == H.parked, how .. ": their frames parked")
		M.blizOpen = false
		ToggleAllBags(); settle()
		check(not n.Window:IsShown() and not H:BlizzardBagsShown(), how .. ": the bag key closes BagSmith's bags, as ever")
		check((n.errors or 0) == 0, how .. ": no errors")
	end
	-- in combat: BagSmith opens, and the visit ends with combat
	local n, M, V, settle = boot({})
	local H = n.Hooks
	click(V.btnBlizzard); settle()
	M.combat = true
	n.Window:Show(); settle()
	check(n.Window:IsShown() and H.visiting == true and H:BlizzardBagsShown(), "in combat: BagSmith opens; Blizzard's bags can't be put away yet")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	check(H.visiting == false and not H:BlizzardBagsShown() and ContainerFrameCombinedBags:GetParent() == H.parked, "combat over: the visit is over, Blizzard's bags closed and parked")
	check(n.Window:IsShown(), "BagSmith's bags still open")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. With a gamepad
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot({ pad = true, layout = true })
	local C, H = n.Controller, n.Hooks
	local found = false
	for _, row in ipairs(C:TopRows(V)) do for _, e in ipairs(row) do if (e.b or e) == V.btnBlizzard then found = true end end end
	check(found, "the gamepad reaches the button with the title row's others")
	click(V.btnBlizzard); settle()
	check(H.visiting and H:BlizzardBagsShown() and not n.Window:IsShown(), "pressed with a gamepad: a visit, the same")
	ContainerFrameCombinedBags:Hide(); settle()
	check(H.visiting == false, "and it ends the same")
	M.blizOpen = false
	ToggleAllBags(); settle()
	check(n.Window:IsShown(), "BagSmith's bags open on the bag key again")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- Blizzard's bag window keeps the gamepad during a visit, whichever of BagSmith's other windows opens beside it
	-- (outside a visit BagSmith takes the game's unseen bag window off the gamepad's list, C:HideGameFrames)
	local n, M, V, settle, pad = boot({ pad = true, layout = true, prof = { autoOpenBank = false, replaceBank = true } })
	local H, FCM = n.Hooks, GamepadMode.FrameControlsManager
	local function listed() for _, f in ipairs(pad.shown) do if f == ContainerFrameCombinedBags then return true end end return false end
	click(V.btnBlizzard); settle()
	FCM:FrameShown(ContainerFrameCombinedBags)   -- as the game does for its own bag window
	check(H.visiting and listed(), "(control) a visit, Blizzard's bag window on the gamepad's list")
	M.fire("BANKFRAME_OPENED"); settle()
	check(H.visiting and n.Window.bank:IsShown() and not n.Window:IsShown(), "the bank with Auto-Open at the Bank off: BagSmith's bank window opens, the visit goes on")
	check(listed(), "and Blizzard's bag window keeps the gamepad")
	M.fire("BANKFRAME_CLOSED"); settle()
	ContainerFrameCombinedBags:Hide(); M.blizOpen = false; settle()
	check(H.visiting == false, "(the visit over)")
	if not listed() then FCM:FrameShown(ContainerFrameCombinedBags, false, false) end
	n.Window:Show(); settle()
	check(not listed(), "outside a visit, as before: BagSmith's bags open and the game's unseen bag window is off the gamepad's list")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. What's New
------------------------------------------------------------------------
do
	local n, M, V, settle = boot({ seen = "2.6.0", shut = true })
	local WN, View = n.WhatsNew, n.View
	local e = WN.ENTRIES[1]
	check(e.v == "2.6.1" and e.heading == "BagSmith 2.6.1", "2.6.1's card is the newest entry")
	check(e.opens == true, "it opens the card by itself, once")
	check(#e.items == 3, "three items")
	check(e.art and e.art.file == View.BLIZZARD_ICON_LARGE and e.art.file == MEDIA .. "ui-blizzard-bags-large.tga", "it prints the button's art")
	check(e.art.caption == "Look for this button at the top right of your bags, beside 'Global Inventory'.", "and says where the button is")
	check(e.items[1]:find("|cfffac775A Button for Blizzard's Bags:|r", 1, true) and e.items[1]:find("'Open with the Bag Keybind'", 1, true), "the first item names the button and the setting it leaves alone")
	check(e.items[3]:find("'Hide the Blizzard's Bags Button'", 1, true) and e.items[3]:find("Settings > General", 1, true), "the last says how to hide it")
	check(WN.Linkify(e.items[3]):find(WN.LINK_COLOR, 1, true) ~= nil, "and its Settings > General is a link that opens Settings there")
	check(e.note and e.note:find("Blizzard blocks addons", 1, true) and e.note:find("convenience", 1, true), "the note says why: Blizzard blocks addons from starting certain actions, so this is a convenience")
	check(e.note:find("holiday gift", 1, true) and e.note:find("final patch before the holiday break", 1, true), "and that it is a holiday gift, the final patch before the holiday break")
	local all = table.concat(e.items, " ") .. " " .. e.note .. " " .. e.art.caption .. " " .. e.remind.text
	check(not all:find("\226\128\148", 1, true) and not all:find("\226\128\147", 1, true), "no dashes between sentences")
	check(not all:find("add%-on") and not all:find("in a fight", 1, true) and not all:find("Gamepad", 1, true) and not all:find("game's bags", 1, true), "addon, gamepad, Blizzard's bags: the words players know")
	-- an update: it opens by itself with the bags, on its own notes
	check(WN:Pending() and WN:UnseenOpener() == e and #WN:UnseenReleases() == 0, "coming from 2.6.0: the update's card is waiting")
	n.Window:Show(); settle()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and f.sub == 1 and f.entries[f.sel].v == "2.6.0", "it opens with the bags, under 2.6's tab, on 2.6.1's notes")
	check(f.art and f.art.tex:IsShown() and f.art.tex.texture == e.art.file, "the button's art shows")
	local c = f.art.tex.color
	check(c and math.abs(c[1] - 0.98) < 0.01 and math.abs(c[2] - 0.78) < 0.01 and math.abs(c[3] - 0.46) < 0.01, "in gold, as the items' titles are")
	check(f.art.tex:GetWidth() == 32 and f.art.plate:GetWidth() == 40 and f.art.plate:IsShown(), "32 px, on a faint plate")
	check(f.art.caption:IsShown() and f.art.caption.text == e.art.caption, "with where to find it beside it")
	check(f.note:IsShown() and f.note.text == e.note, "the note shows under the items")
	check(f.noteItalic == true and f.note.font and f.note.font[1] == "Interface\\AddOns\\BagSmith\\Media\\Fonts\\Inter-Italic.ttf" and WN.NOTE_FONT == f.note.font[1], "in italics")
	local shownItems = 0
	for _, s in ipairs(f.lines) do if s:IsShown() then shownItems = shownItems + 1 end end
	check(shownItems == 1 + 3, "the heading and three items: nobody who saw 2.6's card is sent back to it")
	check(BagSmithDB.whatsNewPatchSeen and BagSmithDB.whatsNewPatchSeen["2.6.1"] == true and not WN:UnseenOpener(), "opening it counts as seen")
	-- the 2.6 tab's own notes have no art
	WN:Select(f.sel); settle()
	check(f.sub == nil and not f.art.tex:IsShown() and not f.art.plate:IsShown() and not f.art.caption:IsShown() and not f.note:IsShown(), "2.6's own notes: no art, no note")
	WN:SelectPatch(1); settle()
	check(f.sub == 1 and f.art.tex:IsShown() and f.art.plate:IsShown() and f.art.caption:IsShown() and f.note:IsShown(), "back on 2.6.1's notes: the art, its plate, its line and the note again")
	WN:Close(); settle()
	n.Window:Hide(); settle(); n.Window:Show(); settle()
	check(not f:IsShown() and not WN:Pending(), "closed: it doesn't open again")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- straight from 2.5: on 2.6.1's notes, with a pointer to 2.6's own card
	local n, M, V, settle = boot({ seen = "2.5.3", shut = true })
	local WN = n.WhatsNew
	local e = WN.ENTRIES[1]
	check(e.remind and e.remind.before == "2.6.0" and e.remind.text == "|cfffac775New to 2.6?|r Click the 2.6 tab above for everything else that's new, like seeing the bags your alts have equipped.",
		"2.6.1's card carries a pointer to 2.6's")
	n.Window:Show(); settle()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and f.sub == 1, "coming from 2.5: the card opens on 2.6.1's notes")
	local items = WN:Items(e)
	check(#items == 4 and items[4] == e.remind.text, "with one more item: click the 2.6 tab for everything else that's new")
	WN:Select(f.sel); settle()
	check(f.sub == nil and f.entries[f.sel].v == "2.6.0", "and the 2.6 tab shows 2.6's own card")
	WN:Close(); settle()
	check(not WN:Pending(), "closed: all seen")
	-- a first install sees nothing
	local n2, M2, V2, settle2 = boot({ shut = true, before = function() _G.BagSmithDB = nil end })   -- (no saved data at all)
	n2.Window:Show(); settle2()
	check(not (BagSmithWhatsNew and BagSmithWhatsNew:IsShown() and n2.WhatsNew:Pending()), "a first install: nothing waits")
	-- What's New turned off: nothing opens
	local n3, M3, V3, settle3 = boot({ seen = "2.6.0", shut = true, prof = { whatsNew = false } })
	n3.Window:Show(); settle3()
	check(not n3.WhatsNew:Pending(), "Show What's New After Updates off: nothing opens")
	-- a game that hasn't seen the new font file: the note in the game's own face
	local n4, M4, V4, settle4 = boot({ seen = "2.6.0", shut = true })
	local fs = UIParent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	local fo
	fs.SetFont = function() fo = nil; return false end   -- (a refused font can leave a text with no face at all)
	fs.SetFontObject = function(self, o) fo = o or "small" end
	check(n4.WhatsNew.Italic(fs) == false and fo ~= nil, "a font file the game hasn't seen yet: the note is put back in the game's own face")
	fs.SetFont = function() fo = nil end   -- (a client whose SetFont says nothing either way)
	check(n4.WhatsNew.Italic(fs) == false and fo ~= nil, "a client that doesn't say whether the font took: the game's own face, which always shows")
	fs.SetFont = function() return 1 end   -- (older clients answer 1)
	check(n4.WhatsNew.Italic(fs) == true, "a client that answers 1 for yes: italics")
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
	check(toc:find("## Version: 2%.6%.1") ~= nil, "the version is 2.6.1")
	local log = readAll("BagSmith/CHANGELOG.md")
	check(log:sub(1, 9) == "## 2.6.1\n", "the changelog opens with 2.6.1")
	local sec = log:sub(1, (log:find("\n## 2.6.0\n", 1, true)))
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("\nNew:\n- A button for Blizzard's bags, at the top right of your bags beside 'Global Inventory'.", 1, true) ~= nil, "New: the button, and where it is")
	check(flat:find("'Open with the Bag Keybind' stays just as you set it", 1, true) and flat:find("It can't be used in combat.", 1, true)
		and flat:find("'Hide the Blizzard's Bags Button' in Settings > General", 1, true), "what it leaves alone, when it can't be used, how to hide it")
	check(not sec:find("\226\128\148", 1, true) and not sec:find("add%-on") and not sec:find("in a fight", 1, true), "in the words players know")
	for line in sec:gmatch("[^\n]+") do if #line > 118 then check(false, "a changelog line too long: " .. line) end end
	local hooks = readAll("BagSmith/Core/Hooks.lua")
	local _, calls = hooks:gsub("pcall%(OpenAllBags%)", "")
	check(calls == 1, "BagSmith calls Blizzard's OpenAllBags in one place only: the button's visit")
end
