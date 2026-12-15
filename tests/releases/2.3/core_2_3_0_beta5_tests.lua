-- ======== 2.3.0-beta5: the bags work in combat (Shweep, 6 Dec) ========
-- Two players on CurseForge: "the bag is unusable while in combat. I can't click through the tabs or anything in it...
-- sometimes I'll need a potion I just looted". BagSmith froze its window in combat, taking its item buttons
-- (ContainerFrameItemButtonTemplate) for protected. On Forever they aren't: Shweep, in game,
-- /run print(BagSmithItem0_1:IsProtected()) printed "false false". His reply to them: "BagSmith will properly work in
-- combat the way it does out of it for anyone that wants that... Prevent Accidental Clicks in Combat will work for
-- those like me that want that... Clean Up and sorting, will still wait until the fight ends, and I'll have messages
-- explaining that"; and of the settings, "keep people with the settings they have and inform that those with it turned
-- off have more they can do in combat now". So:
-- 1. BagSmith asks the game: its item buttons aren't protected, so a fight locks nothing (Buttons:Locked,
--    View:CombatLocked);
-- 2. in combat the bags window is laid out as out of it: a tab switches, a search hides what doesn't match, loot taken
--    mid-fight shows up at once, with no "Layout locked in combat";
-- 3. Prevent Accidental Clicks in Combat still keeps clicks off the faded window, as before, and nothing changes in
--    anyone's settings;
-- 4. on a client whose item buttons are protected, the old freeze stays (in place, then laid out when combat ends);
-- 5. the bank window, which holds a secure button of its own, waits for the end of a fight as before;
-- 6. Clean Up during a fight says why it doesn't run, in chat and under its button;
-- 7. the words: the guard's help, Quick Setup's Combat line, the 2.3 card.
-- Kept quick: one boot per case.

local function boot(profile, protected)
	package.loaded.mock = nil
	_G.MOCK_PROTECTED_ITEMS = protected or nil
	local M = require("mock")
	_G.MOCK_PROTECTED_ITEMS = nil
	M.put(0, 1, { id = 3001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 1, price = 50, ilvl = 20, equip = "INVTYPE_FEET" })
	M.put(0, 2, { id = 3002, name = "Leather Gloves", q = 2, count = 1, class = 4, subclass = 2, price = 40, ilvl = 18, equip = "INVTYPE_HAND" })
	M.put(0, 3, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	M.put(0, 4, { id = 4536, name = "Shiny Red Apple", q = 1, count = 4, class = 0, subclass = 5, price = 1 })
	local p = { skin = "modern", grp = "type", view = "icons" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	n.version = "2.3.0-beta5"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function frames(M, k) for _ = 1, k or 4 do if M.tick then M.tick() end M.runTimers() end end
local function open(n, M) ToggleAllBags(); frames(M); return n.Window.main end
-- what the window shows: the names of the items on its buttons that are shown
local function showing(V)
	local t = {}
	for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and b.rec.name and not b.rec.empty then t[#t + 1] = b.rec.name end end
	table.sort(t)
	return table.concat(t, "|")
end
local function fight(M) M.combat = true; M.fire("PLAYER_REGEN_DISABLED"); frames(M) end
local function peace(M) M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); frames(M) end
local function typed(box, text) box:SetText(text); box:GetScript("OnTextChanged")(box, true) end
local function said(M) return M.log[#M.log] or "" end

for _, skin in ipairs({ "modern", "classic" }) do
	------------------------------------------------------------------------
	-- 1 to 3. Forever: nothing locked in a fight
	------------------------------------------------------------------------
	local n, M = boot({ skin = skin, combatFade = true, combatLock = false })
	local V = open(n, M)
	local b = _G.BagSmithItem0_1
	check(b and b:IsProtected() == false and n.Buttons.protected == false, skin .. ": the item buttons aren't protected, and BagSmith knows it")
	fight(M)
	check(not n.Buttons:Locked() and not V:CombatLocked(), skin .. ": so a fight locks neither the buttons nor the bags window")
	local all = showing(V)
	check(all == "Leather Gloves|Linen Cloth|Shiny Red Apple|Sturdy Boots", skin .. ": (setup) every item shows (" .. all .. ")")
	-- a tab switches
	V:SetSheet("Gear"); frames(M)
	check(showing(V) == "Leather Gloves|Sturdy Boots" and (V.statusText.text or "") == "", skin .. ": in combat, the Gear tab shows the gear and nothing else, and no \"locked\" line (" .. showing(V) .. ")")
	V:SetSheet("All"); frames(M)
	check(showing(V) == all, skin .. ": and All shows everything again")
	-- a search hides what doesn't match
	typed(V.search, "apple"); frames(M)
	check(showing(V) == "Shiny Red Apple", skin .. ": a search in combat leaves the apple alone, the rest hidden (" .. showing(V) .. ")")
	typed(V.search, ""); frames(M)
	check(showing(V) == all, skin .. ": cleared, everything again")
	-- loot taken mid-fight shows up at once
	M.put(1, 1, { id = 118, name = "Minor Healing Potion", q = 1, count = 1, class = 0, subclass = 1, price = 5 })
	M.fire("BAG_UPDATE", 1); M.fire("BAG_UPDATE_DELAYED"); frames(M)
	check(showing(V):find("Minor Healing Potion", 1, true) ~= nil, skin .. ": a potion looted mid-fight shows up at once (" .. showing(V) .. ")")
	-- the guard: off here, so nothing covers the window; nothing in the settings changed
	check(not (V.frame.bsShield and V.frame.bsShield:IsShown()), skin .. ": Prevent Accidental Clicks in Combat off: nothing covers the window")
	check(n.db.combatFade == true and n.db.combatLock == false, skin .. ": the settings as they were")
	peace(M)
	check((n.errors or 0) == 0, skin .. ": no errors")

	-- Prevent Accidental Clicks in Combat on, as BagSmith comes: still the whole faded window, as before
	n, M = boot({ skin = skin })
	V = open(n, M)
	check(n.db.combatFade == true and n.db.combatLock == true, skin .. ": as BagSmith comes, both on, as before")
	fight(M)
	check(V.frame.bsShield and V.frame.bsShield:IsShown() and V.frame:GetAlpha() < 1, skin .. ": in a fight the window fades and the guard covers it whole")
	V:SetSheet("Gear"); frames(M)
	check(showing(V) == "Leather Gloves|Sturdy Boots", skin .. ": (behind the guard the window still lays out, ready for the end of the fight)")
	peace(M)
	check(not V.frame.bsShield:IsShown() and V.frame:GetAlpha() == 1, skin .. ": the fight over, the guard lifts")
	check((n.errors or 0) == 0, skin .. ": no errors")

	------------------------------------------------------------------------
	-- 4. A client that protects the item buttons: the old freeze
	------------------------------------------------------------------------
	n, M = boot({ skin = skin, combatLock = false }, true)
	V = open(n, M)
	check(n.Buttons.protected == true, skin .. ": protected buttons: BagSmith knows that too")
	fight(M)
	check(n.Buttons:Locked() and V:CombatLocked(), skin .. ": a fight locks them")
	local ok, err = pcall(function() V:SetSheet("Gear"); frames(M) end)
	check(ok and showing(V) == all and V.statusText.text == "Layout locked in combat", skin .. ": a tab in combat waits, the window as it was, and says so (" .. tostring(err or showing(V)) .. ")")
	peace(M)
	check(showing(V) == "Leather Gloves|Sturdy Boots", skin .. ": the fight over, the Gear tab is laid out")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. The bank window holds a secure button: it waits for the end of a fight
------------------------------------------------------------------------
do
	local n, M = boot({ combatLock = false })
	M.put(-1, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 20, class = 7, subclass = 5, price = 13 })
	M.fire("BANKFRAME_OPENED"); frames(M)
	local B = n.Window.bank
	local secure
	local function walk(f, d) if d > 8 or not f.GetChildren then return end for _, c in ipairs({ f:GetChildren() }) do if c.protected then secure = c end walk(c, d + 1) end end
	walk(B.frame, 0)
	fight(M)
	check(secure ~= nil and B.frame:IsProtected() and B:CombatLocked(), "the bank window holds a secure button, so in a fight its layout waits")
	check(not n.Window.main:CombatLocked(), "while the bags window's doesn't")
	peace(M)
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. Clean Up in a fight says why it doesn't run
------------------------------------------------------------------------
do
	local n, M = boot()
	local V = open(n, M)
	local sorted = 0
	C_Container.SortBags = function() sorted = sorted + 1 end
	fight(M)
	V:CleanUp(); frames(M)
	check(sorted == 0 and said(M):find("Clean Up can't run in combat. Try again once combat ends.", 1, true) ~= nil, "Clean Up in a fight: nothing sorted, and chat says why (" .. said(M) .. ")")   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
	n.MakeRoom:CleanUp(); frames(M)
	check(sorted == 0 and said(M):find("Clean Up can't run in combat.", 1, true) ~= nil, "the Loot Helper's Clean Up says the same")   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
	local tip = V.btnClean.tipSub
	check(type(tip) == "function" and tip() == "Can't run in combat", "and the broom's tooltip says so in a fight")   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
	peace(M)
	check(tip() ~= "Can't run in combat", "but not once it's over")   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
	V:CleanUp(); frames(M)
	check(sorted == 1, "and then it runs")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. The words
------------------------------------------------------------------------
do
	local n, M = boot()
	local P = n.SettingsPanel
	-- (by design since 2.4.1, Shweep: "Can't they work independently from each other?": it works faded or not, so its line
	-- no longer says "faded"; what turning it off gives is unchanged)
	check(P.ROWS.combatLock.help == "In combat, clicks on your windows go to the game instead, so you can't use an item by accident. Turn it off to use your bags fully in combat.",   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
		"Prevent Accidental Clicks in Combat's help says what turning it off gives")
	local step
	for _, s in ipairs(n.QuickSetup.STEPS or {}) do if s.key == "combat" then step = s end end
	check(step and step.line == "Your windows fade in combat, and clicks on them go to the game so you don't use an item by accident. Turn off Prevent Accidental Clicks in Combat to use your bags fully in combat.",   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
		"Quick Setup's Combat step says so too")
	local card
	for _, e in ipairs(n.WhatsNew.ENTRIES) do if e.v == "2.3.0" then card = e end end
	local first = card and card.items[1] or ""
	check(first:find("^|cfffac775More You Can Do in Combat:|r with Prevent Accidental Clicks in Combat turned off, your bags now work in combat") ~= nil   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
		and first:find("Settings > Windows > Opacity, Fading & Combat.", 1, true) ~= nil, "the 2.3 card leads with it, and says where the setting is")
	for _, s in ipairs({ P.ROWS.combatLock.help, step and step.line or "", first, n.CLEAN_IN_COMBAT }) do
		check(not s:find("\226\128\148") and not s:find("\226\128\147") and not s:find(";", 1, true) and not s:find("(", 1, true), "no dashes, semicolons or parentheses: " .. s:sub(1, 40))
	end
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 8. Quick Setup: Junk & Unusable, and Finishing Touches' two rows where they belong
------------------------------------------------------------------------
-- His words: "can we also ad a sub section for item icons in Quick Setup for unusable and Dim Junk ?"; "update finishing
-- touches too as it is kinda odd what it is called and where it is in the order of Quick Setup". So under Item Icons:
-- Frame Weight (Icon Frame Weight), then Junk & Unusable (Dim Junk, Unusable Items with Opacity beside it); under
-- Sections: Pinned Sections (Highlight Pinned Sections); no Finishing Touches. No step is taller than Classic's page.
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot({ skin = skin })
	local P, QS = n.SettingsPanel, n.QuickSetup
	local order = {}
	for _, st in ipairs(QS.STEPS) do order[#order + 1] = (st.sub and "> " or "") .. st.name end
	local o = table.concat(order, ", ")
	check(o == "Skin, View, Windows, > Auto Size, Sections, > Pinned Sections, Item Icons, > Frame Colors, > Junk & Unusable, Tabs, > Position, > Collapsible, Combat, Helpers, A Few More",
		skin .. ": the steps: Pinned Sections under Sections, Frame Colors and Junk & Unusable under Item Icons, no Finishing Touches (" .. o .. ")")
	P:Show(); M.runTimers()
	local q = P.frame.quick; q:GetScript("OnClick")(q); M.runTimers()
	local function at(key) for i, st in ipairs(QS.STEPS) do if st.key == key then return i, st end end end
	local function rows()
		local t = {}
		for _, pool in ipairs({ "check", "seg", "pick", "step", "color", "dropdown" }) do for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key then t[#t + 1] = w.key end end end
		table.sort(t)
		return table.concat(t, ",")
	end
	local i, st = at("junk")
	QS:Go(i); M.runTimers()
	local u, op = nil, nil
	for _, w in ipairs(P.pools.pick or {}) do if w:IsShown() and w.key == "unusableOverlay" then u = w end end
	for _, w in ipairs(P.pools.step or {}) do if w:IsShown() and w.key == "unusableOverlayOpacity" then op = w end end
	check(rows() == "__dimJunk,unusableOverlay,unusableOverlayOpacity" and st.ask == "Spot junk and what you can't use?", skin .. ": Junk & Unusable: Dim Junk, Unusable Items and its Opacity (" .. rows() .. ")")
	check(u and op and op.rowX > u.rowX + 200 and op.rowY >= u.rowY, skin .. ": Opacity beside Unusable Items' cards, as in Settings")
	check(QS.Says(st) == "Junk not dimmed, unusable items in red", skin .. ": Your Setup says what it's set to: " .. tostring(QS.Says(st)))
	n:Set("dimJunk", true); n:Set("dimJunkLook", "gray"); n:Set("unusableOverlay", false)
	check(QS.Says(st) == "Junk in Grayscale, no red on unusable items", skin .. ": and follows the settings: " .. tostring(QS.Says(st)))
	-- (by design since 2.3.0-beta6, Shweep: "what if Frame Weight and Iconsize was the Item Icons step and then Rarity and Quest was under it?"; "Frame Colors?"): Icon Frame Weight on Item Icons with Icon Size; Rarity Frames and Quest Item Frame under it, on Frame Colors
	i = at("icons"); QS:Go(i); M.runTimers()
	check(rows() == "borderWeight,iconSize", skin .. ": Item Icons: Icon Size and Icon Frame Weight")
	i = at("colors"); QS:Go(i); M.runTimers()
	check(rows() == "border,questFrame", skin .. ": Frame Colors: Rarity Frames and Quest Item Frame")
	i = at("pinned"); QS:Go(i); M.runTimers()
	check(rows() == "pinnedHighlight", skin .. ": Pinned Sections: Highlight Pinned Sections")
	check(at("touches") == nil, skin .. ": no Finishing Touches")
	-- every step fits Classic's page, the shorter of the two (408 tall)
	local tall = {}
	for k, s in ipairs(QS.STEPS) do
		QS:Go(k); M.runTimers()
		local bottom = 0
		for _, pool in pairs(P.pools) do for _, w in ipairs(pool) do if w:IsShown() and w.rowY then bottom = math.max(bottom, w.rowY + (w:GetHeight() or 0)) end end end
		if bottom > 408 then tall[#tall + 1] = s.name .. " " .. bottom end
	end
	check(#tall == 0, skin .. ": no step taller than the page (" .. table.concat(tall, ", ") .. ")")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
