-- ======== 2.5.0-beta18: an item put on the ground with a controller; Teozard's two settings, adapted ========
-- Shweep: "merge both and add all to beta18 and build", after a tester's report on beta17 (Discord): "it's kind of
-- wacky to put campfire and sleepin bag. When you press it in the bag your bag closing and you see aure where to put
-- it. But pressing X do nothing, so you need to open bag again, use item again and then you character start to place
-- it", and Teozard's pull requests Shweep8/bagsmith#39 (All Tab Shows Combined) and #40 (Recent Tab), merged on dev.
-- Core/Controller.lua: C:NoteUse, C:SpellWaitChanged, C:PlaceWanted, C:StartPlace, C:EndPlace, C:ShowPlacePrompt
-- (Core/Buttons.lua: the right-click's note). Frames/View.lua: View:AllCombinedHere and View:SetPref's rule for the
-- toolbar's Sections switch on All. Core/Sections.lua: S:TabChoices without the Recent tab. Frames/SettingsPanel.lua:
-- 2.5's NEW list, Teozard among the Contributors.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end
local function logged(pad, s) for _, c in ipairs(pad.calls) do if c:find(s, 1, true) then return true end end return false end

------------------------------------------------------------------------
-- 1. An item put on the ground (a campfire, a sleeping bag), with a controller
------------------------------------------------------------------------
local function bootPad()
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	M.put(0, 1, { id = 3001, name = "Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 })
	M.put(0, 3, { id = 45001, name = "Sleeping Bag", q = 1, count = 1, stack = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 0 })
	M.put(0, 4, { id = 3829, name = "Frost Oil", q = 1, count = 1, stack = 1, class = 0, subclass = 0, type = "Consumable", sub = "Consumable", price = 100 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function find(V, id) for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == id then return b end end end

do
	local n, M, pad = bootPad()
	local C, V = n.Controller, n.Window.main
	local function bound(key) local b = pad.bindings[key]; return b and (b.name or b.cmd) or nil end
	local function placeStrip() for _, ft in ipairs(pad.footers) do if ft.name == "BagSmithPlacePrompts" then return ft end end end
	-- the player chooses the sleeping bag and presses Use; the game's circle waits for a place
	local function useAndWait(id, place)
		V.frame:Show(); settle(M)
		if not V.frame:IsShown() then ToggleAllBags(); settle(M) end
		pad.select(V.frame, find(V, id)); settle(M)
		pad.press("PAD3")
		pad.targeting, pad.place = true, place and true or nil
		M.fire("CURRENT_SPELL_CAST_CHANGED")
	end
	local function closeBags() ToggleAllBags(); settle(M) end
	local function spellDone() pad.targeting, pad.place = nil, nil; M.fire("CURRENT_SPELL_CAST_CHANGED"); settle(M) end

	pad.select(V.frame, find(V, 45001)); settle(M)
	check(bound("PAD3") == find(V, 45001):GetName(), "(setup) Use is the sleeping bag's own button")
	useAndWait(45001, true)
	check(bound("PAD2") == C.STOP_BUTTON, "the circle waits: Back is the game's stop, as before")
	closeBags()
	check(not V.frame:IsShown(), "(setup) the game closes the bags")
	-- before beta18, both went back to the game's own here: Use did nothing, Back didn't cancel
	-- (by design since 2.5.0-beta23, Shweep: "now no way to drop it onto the ground to use", and no macro or button puts
	-- it down on Forever since a game update: Use is the game's own again, and only Back is kept)
	check(bound("PAD3") == nil, "the bags closed, the circle still waiting: Use is the game's own (nothing can place it)")
	check(bound("PAD2") == C.STOP_BUTTON, "and Back is still the game's stop")
	local ft = placeStrip()
	check(ft and ft.shown, "a small prompt shows while it waits")
	local words = pad.prompts(ft)
	-- (by design since 2.5.0-beta23) Back: Cancel alone, and a line saying the mouse puts it down
	check(has(words, "PAD2 Cancel") and #words == 1, "it says Back: Cancel (" .. table.concat(words, ", ") .. ")")
	local note = C.placeNote
	check(note and note:IsShown() and note:GetText() == C.PLACE_NOTE, "and the mouse puts it down (" .. tostring(note and note:GetText()) .. ")")
	check(ft and ft.functionBindings == 0 and not ft.requiresBindingGroup, "the prompt binds no key of its own")
	local holder = _G.BagSmithPlacePromptHolder
	local pt = holder and holder.points and holder.points[1]
	check(pt and pt[1] == "BOTTOM" and pt[3] == "BOTTOM" and pt[5] == C.PLACE_PROMPT_Y, "near the bottom of the screen")
	-- (by design since 2.5.0-beta23) a click on the ground puts it down, and the spell no longer waits
	spellDone()
	check(bound("PAD3") == nil and bound("PAD2") == nil, "put down: Use and Back are the game's own again")
	check(not ft.shown and not C.placeNote:IsShown(), "and the prompt has gone, its line with it")

	-- Back while it waits: the game's stop, then the same
	useAndWait(45001, true); closeBags()
	check(bound("PAD2") == C.STOP_BUTTON, "(again) Back is the stop")
	spellDone()
	check(bound("PAD3") == nil and bound("PAD2") == nil and not placeStrip().shown, "cancelled: the same")

	-- a spell waiting for an item (Frost Oil on a weapon): the bags are its, nothing stays on Use once they close
	useAndWait(3829, false); closeBags()
	check(bound("PAD3") == nil and not placeStrip().shown, "a spell waiting for an item: nothing stays on Use when the bags close")
	spellDone()

	-- a spell that didn't come from Use (an action bar's): nothing either
	V.frame:Show(); settle(M); if not V.frame:IsShown() then ToggleAllBags(); settle(M) end
	pad.select(V.frame, find(V, 45001)); settle(M)
	pad.targeting, pad.place = true, true; M.fire("CURRENT_SPELL_CAST_CHANGED")
	closeBags()
	check(bound("PAD3") == nil, "a spell Use didn't start: Use isn't kept on the chosen item")
	spellDone()
	-- a use long before the spell: not that item's
	V.frame:Show(); settle(M); if not V.frame:IsShown() then ToggleAllBags(); settle(M) end
	pad.select(V.frame, find(V, 45001)); settle(M)
	pad.press("PAD3")
	M.gameTime = (M.gameTime or 0) + 5
	pad.targeting, pad.place = true, true; M.fire("CURRENT_SPELL_CAST_CHANGED")
	closeBags()
	check(bound("PAD3") == nil, "a use five seconds before the spell: not kept")
	spellDone()

	-- the bags opened again while it waits: theirs again
	useAndWait(45001, true); closeBags()
	check(bound("PAD2") == C.STOP_BUTTON and placeStrip().shown, "(again) kept")   -- (by design since 2.5.0-beta23: Back alone)
	ToggleAllBags(); settle(M)
	check(V.frame:IsShown() and bound("PAD3") ~= nil and bound("PAD2") == C.STOP_BUTTON and not placeStrip().shown, "the bags open again: Use is the window's, Back the stop, no prompt")
	spellDone()

	-- a fight while it waits: let go before the fight's lock
	useAndWait(45001, true); closeBags()
	local blocked = logged(pad, "BLOCKED")
	pad.fight(true)
	check(bound("PAD3") == nil and bound("PAD2") == nil and not placeStrip().shown, "a fight starts: let go")
	check(blocked or not logged(pad, "BLOCKED"), "and before the lock (nothing blocked)")
	pad.fight(false); spellDone()

	-- the Controller UI off while it waits
	useAndWait(45001, true); closeBags()
	check(bound("PAD2") == C.STOP_BUTTON and placeStrip().shown, "(again) kept")   -- (by design since 2.5.0-beta23: Back alone)
	pad.switch(false); C:Disable()
	check(bound("PAD3") == nil and bound("PAD2") == nil and not placeStrip().shown, "the Controller UI off: let go")
	pad.switch(true); C:Enable(); spellDone()

	-- the item gone from its slot by the time the bags close: nothing kept
	useAndWait(45001, true)
	M.bags[0][3] = nil
	closeBags()
	check(bound("PAD3") == nil, "the slot no longer holds it: nothing kept")
	spellDone()
	check((n.errors or 0) == 0, "placing: no errors")
end

------------------------------------------------------------------------
-- 2. All Tab Shows Combined and the toolbar's Sections switch (Shweep8/bagsmith#39)
------------------------------------------------------------------------
local ITEMS = {
	{ 0, 1, { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 2, type = "Armor", sub = "Leather", price = 452, ilvl = 23, equip = "INVTYPE_FEET" } },
	{ 0, 2, { id = 858, name = "Lesser Healing Potion", q = 1, count = 3, class = 0, subclass = 1, price = 5 } },
	{ 0, 3, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 1 } },
}
local function boot(profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 0, 0, 0, 0
	for b = 0, 4 do M.bags[b] = M.bags[b] or {} end
	for _, it in ipairs(ITEMS) do M.put(it[1], it[2], it[3]) end
	local p = { grp = "type", view = "icons", recentSection = false }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function frames(M, k) for _ = 1, k or 4 do M.tick(); M.runTimers() end end
local function segButton(V, value)
	for _, b in ipairs(V.segButtons or {}) do if b.value == value and V.grpSegBtns and has(V.grpSegBtns, b) then return b end end
end

do
	local n, M = boot({ allCombined = true })
	ToggleAllBags(); frames(M, 12)
	local V = n.Window.main
	check(V:IsShown() and V.st.sheet == "All", "(setup) the bags open on All")
	check(V:Pref("grp") == "none" and V:AllCombinedHere(), "(setup) All Tab Shows Combined lays All out as Combined")
	local byType, combined = segButton(V, "type"), segButton(V, "none")
	check(byType and combined, "(setup) the toolbar's Sections switch")
	check(combined.active and not byType.active, "the switch shows Combined on All")
	-- By Section picked there: the setting goes off, so the pick shows at once
	byType:GetScript("OnClick")(byType); frames(M, 6)
	check(n.db.allCombined == false and n.db.grp == "type", "By Section on All turns All Tab Shows Combined off (the window stays By Section)")
	check(V:Pref("grp") == "type" and byType.active, "and All is By Section, the switch showing it")
	-- Combined picked there: what All already shows, so nothing changes for the other tabs
	n:Set("allCombined", true); n:RefreshViews(true); frames(M, 6)
	combined:GetScript("OnClick")(combined); frames(M, 6)
	check(n.db.grp == "type" and n.db.allCombined == true, "Combined on All changes nothing: the window stays By Section, the setting on")
	V:SetSheet("TradeGoods"); frames(M, 6)
	check(V:Pref("grp") == "type" and not V:AllCombinedHere(), "the other tabs keep their sections")
	-- off All, the switch is the window's, as before
	combined:GetScript("OnClick")(combined); frames(M, 6)
	check(n.db.grp == "none", "Combined on another tab: the window's choice, as before")
	n:Set("grp", "type"); V:SetSheet("All"); frames(M, 6)
	-- By Bag from All: the window's, as before
	segButton(V, "bag"):GetScript("OnClick")(segButton(V, "bag")); frames(M, 6)
	check(n.db.grp == "bag" and V:Pref("grp") == "bag" and not V:AllCombinedHere(), "By Bag on All: the window's choice, as before")
	check((n.errors or 0) == 0, "the switch: no errors")
end

------------------------------------------------------------------------
-- 3. The Recent tab is never a tab a section is shown on (Shweep8/bagsmith#40)
------------------------------------------------------------------------
do
	local n, M = boot()
	ToggleAllBags(); frames(M, 8)
	local function ids() local t = {}; for _, c in ipairs(n.Sections:TabChoices()) do t[#t + 1] = c.id end; return t end
	n:SetRecentTab(true); frames(M, 4)
	check(n:RecentTabShown(), "(setup) the Recent tab on")
	check(not has(ids(), "Recent") and not n.Sections:IsTabChoice("Recent"), "the section editor doesn't offer it (" .. table.concat(ids(), ",") .. ")")
	check(has(ids(), "All") and has(ids(), "Gear"), "the rest as before")
	check((n.errors or 0) == 0, "the tab choices: no errors")
end

------------------------------------------------------------------------
-- 4. Settings: 2.5's NEW list, and Teozard among the Contributors
------------------------------------------------------------------------
do
	local n, M = boot()
	local P = n.SettingsPanel
	n.version = "2.5.0-beta18"   -- (the mock's TOC reads 0.1.0)
	-- (by design since 2.7.1-beta2: each release's NEW list replaces the last; 2.5's named these two, a later one does not)
	check(P.NEW.release ~= "2.5" and P.NEW.keys.allCombined == nil and P.NEW.keys.__recentTab == nil, "All Tab Shows Combined and Recent Tab were NEW in 2.5; a later release's list does not carry them")
	check(not P:InRelease("keys", "allCombined") and not P:InRelease("keys", "__recentTab"), "neither is this release's any more")
	check(P:InRelease("keys", "recentKeys") == false, "2.4's are not")
	local list = P.CONTRIBUTORS
	check(list[1] and list[1][1] == "Jeor" and list[2] and list[2][1] == "Teozard" and #list == 2, "Contributors: Jeor, then Teozard")
	check(list[2][2] == list[1][2], "with the same thanks")
	check((n.errors or 0) == 0, "settings: no errors")
end

------------------------------------------------------------------------
-- 5. The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	-- (by design since 2.5.0-beta22: at your feet; since 2.5.0-beta23: the mouse puts it down)
	check(RELEASED_25 or flat:find("campfire", 1, true) ~= nil and flat:find("the game only lets your mouse put it down", 1, true) ~= nil, "the notes: an item put on the ground")   -- (by design since 2.5.0: RELEASED_25)
	check(RELEASED_25 or flat:find("All Tab Shows Combined", 1, true) ~= nil and flat:find("Recent Tab, in Settings > Dynamic Sections", 1, true) ~= nil, "the notes: Teozard's two settings")   -- (by design since 2.5.0: RELEASED_25)
	local _, thanks = flat:gsub("Thanks to Teozard!", "")
	check(thanks == 2, "both credit Teozard")
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 18, "the version: 2.5.0-beta18 (or a later beta)")   -- (by design since 2.5.0: RELEASED_25)
end
