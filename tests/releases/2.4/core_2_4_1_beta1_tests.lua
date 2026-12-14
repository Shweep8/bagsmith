-- ======== 2.4.1-beta1: keys in Keys; Prevent Accidental Clicks on its own; Brighten on Mouseover in combat ========
-- Shweep, 7 Dec (US Eastern), for a 2.4.1 hotfix: "shadowforge key is showing under quests - not the keyring section and
-- you can swap keys into other sections which makes no sense"; "combat accidental can't be turned off if you turn off fade
-- in combat, it gets locked into place and disabled", then "Can't they work independently from each other?"; "can we also
-- add a mouseover for the combat as a new setting if you wish to have it?", "and that should be in Quick Setup".
-- Core/Classify.lua (ns:IsKey, Categorize), Core/Sections.lua (OwnCategory, Apply, CatOn), Frames/SectionsUI.lua (drops,
-- the item menu), Frames/ViewList.lua (Favorites), Frames/Window.lua (the shield, the hover), Core/Settings.lua (the
-- setting, the one-time migration), Frames/SettingsPanel.lua and Frames/QuickSetup.lua (the rows, Your Setup).

local function copy(t) local o = {}; for k, v in pairs(t) do o[k] = v end; return o end
local SHADOWFORGE = { id = 11000, name = "Shadowforge Key", q = 1, class = 13, subclass = 0, type = "Key", sub = "Key", quest = true }
local QUESTKEY = { id = 7146, name = "The Scarlet Key", q = 1, class = 12, subclass = 0, type = "Quest", sub = "Quest" }   -- the game calls it a quest item, but it's on the keyring
local CLOTH = { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 }
local JERKY = { id = 117, name = "Tough Jerky", q = 1, count = 4, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 }
local QUESTITEM = { id = 3317, name = "A Talking Head", q = 1, class = 12, subclass = 0, type = "Quest", sub = "Quest", quest = true }

local function boot(profile, opts)
	opts = opts or {}
	package.loaded.mock = nil
	local M = require("mock")
	_G.Enum.BagIndex.Keyring = -1
	M.sizes[-1] = 32
	M.bags[-1] = {}
	M.put(-1, 1, copy(QUESTKEY))
	M.put(0, 1, copy(CLOTH)); M.put(0, 2, copy(JERKY)); M.put(0, 3, copy(SHADOWFORGE)); M.put(0, 4, copy(QUESTITEM))
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = opts.skin or "modern", grp = "type" }
	if opts.raw then p = profile else for k, v in pairs(profile or {}) do p[k] = v end end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M
end
local function settle(M) for _ = 1, 6 do M.runTimers() end end
local function rec(n, id) for _, r in ipairs(n.items) do if r.itemID == id then return r end end end
local function laneOf(n, M, id)
	local V = n.Window.main
	n.Window:Show(); settle(M)
	for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and b.rec.itemID == id then return b.inLane end end
end
local function redraw(n, M) n:Scan(); n:RefreshViews(true); settle(M) end

------------------------------------------------------------------------
-- 1. Keys are Keys
------------------------------------------------------------------------
do
	local n, M = boot()
	check(n.KEYRING == -1, "(setup) a keyring, container -1, as on Forever")
	local sf, qk, cloth, head = rec(n, 11000), rec(n, 7146), rec(n, 2589), rec(n, 3317)
	check(sf and sf.isQuest == true and sf.classID == 13, "(setup) the Shadowforge Key: a key the game also calls a quest item")
	check(sf.ownCat == "Keys" and sf.cat == "Keys", "the Shadowforge Key is in Keys, not Quest (" .. tostring(sf.cat) .. ")")
	check(qk and qk.classID == 12 and qk.ownCat == "Keys" and qk.cat == "Keys", "anything on the keyring is a key, whatever the game calls it (" .. tostring(qk and qk.cat) .. ")")
	check(head.cat == "Quest" and cloth.cat == "TradeGoods", "a real quest item stays in Quest; cloth in Trade Goods")
	check(laneOf(n, M, 11000) == "~ky" and laneOf(n, M, 7146) == "~ky", "both drawn in the Keys section (By Section)")
	check(n.Sections:OwnCategory({ itemID = 11000, classID = 13, ownCat = "Quest", bag = 0 }) == "Keys", "another character's saved key, saved as Quest by 2.4.0, reads as Keys")
	check(n:IsKey({ empty = true, bag = -1 }) == false and n:IsKey({ itemID = 1, quality = 0, classID = 13, bag = 0, sellPrice = 5 }) == false,
		"an empty keyring slot is no key; a grey key stays junk, as before (Sell All Junk sells greys)")
	check(n:Categorize({ itemID = 99010, quality = 0, classID = 13, bag = 0, sellPrice = 5 }) == "Junk", "a grey key's section: Junk")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Keys stay in Keys: moves, section rules, Favorites
------------------------------------------------------------------------
do
	-- a move saved before 2.4.1, for a key and for cloth
	local n, M = boot({ sectionMoves = { [11000] = "Consumables", [7146] = "Consumables", [2589] = "Consumables" } })
	check(rec(n, 2589).cat == "Consumables", "(setup) the saved moves are read: cloth is in Consumables")
	check(n.Sections:MoveCount() == 1 and #n.Sections:MovedList() == 1 and n.Sections:MovedList()[1].id == 2589, "Moved Items lists and counts cloth's move only: a key's old move is passed by")
	check(rec(n, 11000).cat == "Keys" and rec(n, 7146).cat == "Keys", "a move saved for a key is passed by: it stays in Keys")
	check(laneOf(n, M, 11000) == "~ky", "and is drawn there")
	check(n.Sections:CatOn(rec(n, 11000), "All") == "Keys", "on any tab too")
	-- a section shown on one tab only, and a key moved into it there
	local tabOnly = n.Sections:CreateWithRules("Tab Only", { mode = "all", rows = { { k = "type", v = { "0:5" } } } })
	n.Sections:Custom(tabOnly).sheets = { "All" }
	n.db.sectionMoves[11000] = tabOnly
	redraw(n, M)
	check(n.Sections:AnyScoped() and n.Sections:CatOn(rec(n, 11000), "All") == "Keys", "a move into a section shown only on one tab: on that tab too, it stays in Keys")
	n.db.sectionMoves[11000] = "Consumables"
	n.Window:Hide(); settle(M)
	-- a custom section whose rules a key fits: the game's Key type
	local cid = n.Sections:CreateWithRules("My Keys", { mode = "all", rows = { { k = "type", v = { "13:0" } } } })
	redraw(n, M)
	local c = cid and n.Sections:Custom(cid)
	check(c and n.Rules:Fits(c.rules, rec(n, 11000)) == true, "(setup) a custom section, My Keys, whose rules the Shadowforge Key fits")
	check(rec(n, 11000).cat == "Keys", "a section whose rules a key fits doesn't take it: it stays in Keys (" .. tostring(rec(n, 11000).cat) .. ")")
	local cid2 = n.Sections:CreateWithRules("My Cloth", { mode = "all", rows = { { k = "type", v = { "7:5" } } } })
	n.Sections:Clear(2589)
	redraw(n, M)
	check(cid2 and rec(n, 2589).cat == cid2, "while cloth goes to a section whose rules it fits, as before")
	-- Favorites: a key can't be starred now; one starred under 2.4.0 still shows in Keys
	n.db.favSection = true
	n.Marks:ToggleFavorite(rec(n, 11000))
	check(not n.Marks:IsFavorite(11000), "starring a key does nothing")
	local st, why = n.Marks.KINDS.fv.state(rec(n, 11000))
	check(st == "blocked" and why == "Keys always stay in Keys.", "the Favorite column: a key's star is blocked, saying why")
	check(n.Marks.KINDS.fv.state(rec(n, 2589)) == "eligible", "cloth's can be starred as before")
	n.Marks:ToggleFavorite({ itemID = 7146 })
	check(not n.Marks:IsFavorite(7146), "nor by its item alone (the favorite key, a bare record)")
	table.insert(n.db.favItems, 11000)   -- as 2.4.0 left it
	n.Marks:ToggleFavorite(rec(n, 2589))
	redraw(n, M)
	check(n.Marks:IsFavorite(11000) and laneOf(n, M, 11000) == "~ky", "a key starred under 2.4.0 still shows in Keys")
	check(laneOf(n, M, 2589) == "~fav", "while cloth marked as a favorite shows in Favorites")
	check(n.Sections:EffectiveSection(rec(n, 11000)) == "Keys" and n.Sections:EffectiveSection(rec(n, 2589)) == "~fav", "hiding at a vendor goes by Keys for that key, not Favorites")
	-- the section editor's preview: a key isn't counted in
	local here, elsewhere = n.Sections:PreviewRules({ mode = "all", rows = { { k = "type", v = { "13:0" } } } })
	local inHere, why = false, nil
	for _, r in ipairs(here) do if r.itemID == 11000 then inHere = true end end
	for _, e in ipairs(elsewhere) do if e.rec.itemID == 11000 then why = e.why end end
	check(not inHere and why == "Keys always stay in Keys", "the section editor's preview: a key is listed as staying in Keys (" .. tostring(why) .. ")")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. No way to move a key: section titles, the item menu
------------------------------------------------------------------------
do
	local n, M = boot()
	local S = n.Sections
	-- a key on the cursor, over Consumables' title
	M.cursor = { "item", 11000, "|cffffffff|Hitem:11000|h[Shadowforge Key]|h|r" }
	_G.GetCursorInfo = function() if M.cursor then return unpack(M.cursor) end end
	local cleared = false
	local realClear = _G.ClearCursor
	_G.ClearCursor = function() cleared = true; M.cursor = nil end
	check(S:IsKeyItem(11000) and S:IsKeyItem(7146) and not S:IsKeyItem(2589), "a key is known as one (on the keyring or by its class), cloth is not")
	local realInstant = C_Item.GetItemInfoInstant
	C_Item.GetItemInfoInstant = function(id)
		if id == 99001 then return 99001, "Key", "Key", "", 1, 13, 0 end
		if id == 99002 then return 99002, "Trade Goods", "Cloth", "", 1, 7, 5 end
		return realInstant(id)
	end
	check(S:IsKeyItem(99001) and not S:IsKeyItem(99002), "an item not in your bags (from the bank's window, say): asked of the game's item class")
	C_Item.GetItemInfoInstant = realInstant
	check(S:DropHint("Consumables") == nil, "no drop hint over a section's title with a key in hand")
	check(S:DropOnSection("Consumables") == true and not cleared and M.cursor ~= nil, "dropping it on the title: nothing happens, the key stays in hand")
	check(S:MovedTo(11000) == nil, "and no move is saved")
	check(S:DropOnSection("~fav") == true and not n.Marks:IsFavorite(11000), "nor on Favorites' title")
	-- cloth still moves
	M.cursor = { "item", 2589, "[Linen Cloth]" }
	check(S:DropHint("Consumables") ~= nil and S:DropOnSection("Consumables") == true and S:MovedTo(2589) == "Consumables" and cleared, "cloth still drops into a section as before")
	_G.ClearCursor = realClear
	M.cursor = nil
	-- the right-click menu
	local shown
	local realShow = n.ShowMenu
	n.ShowMenu = function(items)
		-- (by design since 2.5.0-beta17: Move to Section is one row, its sections in a list beside the menu, it.sub)
		local all = {}
		for _, it in ipairs(items) do
			all[#all + 1] = it
			if it.sub then for _, x in ipairs(it.sub()) do all[#all + 1] = x end end
		end
		shown = all
	end
	S:ItemMenu(rec(n, 11000), n.Window.main.frame)
	local texts = {}
	for _, it in ipairs(shown or {}) do texts[#texts + 1] = it.text end
	local flat = table.concat(texts, " | ")
	local function has(t) for _, it in ipairs(shown or {}) do if it.text == t then return it end end end
	check(shown and shown[1].text == "Shadowforge Key" and shown[2].text == S.KEY_NOTE and shown[2].disabled, "a key's menu: its name, then \"Keys always stay in Keys.\" (" .. flat .. ")")
	check(not has("Move to Section") and not has("Move to Section:") and not has("New Section...") and not has("New Section From This Item...") and not has("Favorite"), "no section choices, no new sections, no star")   -- (by design since 2.5.0-beta17: the row is "Move to Section", its list beside the menu)
	check(has("Mark as Junk") and has("Track as Currency"), "its junk and currency marks, as for any item (a key with a vendor price can be sold)")
	check(S.KEY_NOTE == "Keys always stay in Keys.", "the line, word for word")
	table.insert(n.db.favItems, 11000)   -- starred under 2.4.0
	S:ItemMenu(rec(n, 11000), n.Window.main.frame)
	local rm = has("Remove from Favorites")
	check(rm ~= nil, "a key starred before 2.4.1: its star can still be taken off")
	if rm then rm.onClick() end
	check(not n.Marks:IsFavorite(11000), "and taking it off works")
	S:ItemMenu(rec(n, 2589), n.Window.main.frame)
	local hasMove = false
	for _, it in ipairs(shown or {}) do if it.text == "Move to Section" and it.sub then hasMove = true end end   -- (by design since 2.5.0-beta17: one row, its list beside the menu)
	check(hasMove, "cloth's menu still offers Move to Section")
	n.ShowMenu = realShow
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Prevent Accidental Clicks in Combat on its own
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(nil, { skin = skin })
	n.Window:Show(); settle(M)
	local f = n.Window.main.frame
	local S = skin .. ": "
	for _, case in ipairs({
		{ fade = true, lock = true, alpha = 0.15, shield = true },
		{ fade = true, lock = false, alpha = 0.15, shield = false },
		{ fade = false, lock = true, alpha = 1, shield = true },
		{ fade = false, lock = false, alpha = 1, shield = false },
	}) do
		n.db.combatFade, n.db.combatLock, n.db.combatAlpha = case.fade, case.lock, 0.15
		n:ApplyCombatFade(true)
		local tag = ("fade %s, clicks %s"):format(case.fade and "on" or "off", case.lock and "on" or "off")
		check(math.abs(f:GetAlpha() - case.alpha) < 1e-6 and (f.bsShield:IsShown() and true or false) == case.shield, S .. "in combat, " .. tag .. ": " .. (case.shield and "clicks blocked" or "clicks work") .. ", " .. (case.fade and "faded" or "solid"))
		n:ApplyCombatFade(false)
		check(math.abs(f:GetAlpha() - 1) < 1e-6 and not f.bsShield:IsShown(), S .. "out of combat, " .. tag .. ": solid, clicks work")
	end
	-- a tooltip of theirs goes when a fight starts and they stop taking the pointer
	n.db.combatFade, n.db.combatLock = false, true
	GameTooltip:SetOwner(n.Window.main.frame); GameTooltip:Show()
	n:Fire("COMBAT_STARTED"); settle(M)
	check(not GameTooltip:IsShown(), S .. "fade off, clicks blocked: a tooltip on the bags goes when the fight starts")
	n:Fire("COMBAT_ENDED"); settle(M)
	-- item tooltips in a fight: off while faded, unless Brighten on Mouseover brings the window back
	M.combat = true
	n.db.combatFade, n.db.combatHover = true, false
	check(n.TooltipsOK() == false, S .. "faded in a fight: no item tooltips, as before")
	n.db.combatHover = true
	check(n.TooltipsOK() == true, S .. "with Brighten on Mouseover: tooltips on the window under the pointer")
	n.db.combatHover = false; M.combat = false
	check((n.errors or 0) == 0, S .. "no errors")
end

------------------------------------------------------------------------
-- 5. Brought along once: a profile with the fade off keeps its bags working in a fight
------------------------------------------------------------------------
do
	local n = boot({ combatFade = false })
	check(n.db.combatLock == false and n.db.combatLockOwn == true, "fade off, clicks as they come (on): turned off once, so the bags work in a fight as before")
	n = boot({ combatFade = false, combatLock = true })
	check(n.db.combatLock == false, "fade off, clicks ticked: turned off too (it did nothing then)")
	n = boot({ combatFade = true, combatLock = true })
	check(n.db.combatLock == true and n.db.combatLockOwn == true, "fade on: left as it is")
	n = boot({ combatFade = true, combatLock = false })
	check(n.db.combatLock == false, "fade on, clicks off: left as it is")
	n = boot({ combatFade = false, combatLock = true, combatLockOwn = true })
	check(n.db.combatLock == true, "done once: ticked again since 2.4.1, fade off, it's kept")
	n = boot()
	check(n.db.combatLock == true and n.db.combatFade == true and n.db.combatHover == false and n.db.combatLockOwn == true, "someone new: as BagSmith comes (fade on, clicks blocked, no mouseover)")
	-- an old share code: imported the same way
	local name = n.Profiles:Import("Old Code", { skin = "modern", combatFade = false })
	check(BagSmithDB.profiles[name] and BagSmithDB.profiles[name].combatLock == false and BagSmithDB.profiles[name].combatLockOwn == true, "an old profile code with the fade off, imported: brought along the same way")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. Brighten on Mouseover in combat
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot({ combatFade = true, combatLock = true, combatAlpha = 0.15 }, { skin = skin })
	local S = skin .. ": "
	n.Window:Show(); settle(M)
	local f = n.Window.main.frame
	local over = false
	f.IsMouseOver = function() return over end
	local function steps(k) for _ = 1, (k or 8) do M.tick() end end
	-- off (as it comes): faded even when pointed at
	M.combat = true; n:Fire("COMBAT_STARTED"); over = true; steps()
	check(math.abs(f:GetAlpha() - 0.15) < 1e-6, S .. "off, as it comes: pointing at the bags leaves them faded")
	n:Fire("COMBAT_ENDED"); M.combat = false; over = false
	-- on
	n:Set("combatHover", true); settle(M)
	M.combat = true; n:Fire("COMBAT_STARTED"); settle(M)
	check(math.abs(f:GetAlpha() - 0.15) < 1e-6 and n:HoverFollowing(), S .. "on, in a fight: faded, and the pointer followed")
	over = true; steps()
	check(math.abs(f:GetAlpha() - 1) < 1e-6, S .. "pointing at the bags brings them back to normal")
	check(f.bsShield:IsShown(), S .. "clicks stay blocked while brightened (Prevent Accidental Clicks says so)")
	over = false; steps()
	check(math.abs(f:GetAlpha() - 0.15) < 1e-6, S .. "pointer away: faded again")
	-- another BagSmith window (a helper's) brightens too
	local d = CreateFrame("Frame", "BagSmithTestHelper", UIParent)
	n:CombatWindow(d); d:Show()
	local dOver = false; d.IsMouseOver = function() return dOver end
	n:ApplyCombatFade(true); steps()
	check(math.abs(d:GetAlpha() - 0.15) < 1e-6, S .. "(setup) a helper window, faded in the fight")
	dOver = true; steps()
	check(math.abs(d:GetAlpha() - 1) < 1e-6, S .. "another BagSmith window (a helper's) brightens the same way")
	dOver = false; steps()
	check(math.abs(d:GetAlpha() - 0.15) < 1e-6, S .. "and fades again")
	d:Hide()
	-- the fight over: the pointer no longer followed (unless moving)
	n:Fire("COMBAT_ENDED"); M.combat = false; settle(M)
	check(not n:HoverFollowing() and math.abs(f:GetAlpha() - 1) < 1e-6, S .. "the fight over: solid, the pointer not followed")
	-- the game sends the fight's start a moment before its lock: the pointer is followed from the start all the same
	over = false
	n:Fire("COMBAT_STARTED"); steps()
	M.combat = true
	over = true; steps()
	check(math.abs(f:GetAlpha() - 1) < 1e-6, S .. "the fight's start arriving before the game's lock: the mouseover still works")
	-- turned on in the middle of a fight, the pointer already over the bags: at once
	n:Set("combatHover", false); settle(M); steps()
	check(math.abs(f:GetAlpha() - 0.15) < 1e-6, S .. "turned off mid-fight: faded at once")
	n:Set("combatHover", true); settle(M)
	check(math.abs(f:GetAlpha() - 1) < 1e-6, S .. "turned on mid-fight with the pointer over the bags: normal at once")
	n:Fire("COMBAT_ENDED"); M.combat = false; settle(M); over = false
	-- after a fight, Brighten on Mouseover while moving works as before (not taken for a fight)
	n.db.fadeMoving, n.db.movingHover, n.db.movingAlpha = true, true, 0.4
	n.moving = true; n:ApplyCombatFade(false); steps()
	check(math.abs(f:GetAlpha() - 0.4) < 1e-6, S .. "after a fight, moving: faded for moving")
	over = true; steps()
	check(math.abs(f:GetAlpha() - 1) < 1e-6 and not f.bsShield:IsShown(), S .. "and pointing brings it back, as Fade While Moving's own mouseover does (no fight's click block)")
	over = false; steps()
	check(math.abs(f:GetAlpha() - 0.4) < 1e-6 and not f.bsShield:IsShown(), S .. "pointer away: back to the moving fade, not the fight's")
	n.moving = false; over = false; n.db.fadeMoving, n.db.movingHover = false, false; n:ApplyCombatFade(false); steps()
	-- the fade off: nothing to brighten
	n:Set("combatFade", false); settle(M)
	M.combat = true; n:Fire("COMBAT_STARTED"); over = true; steps()
	check(math.abs(f:GetAlpha() - 1) < 1e-6 and not n:HoverFollowing(), S .. "with the fade off: solid, nothing followed")
	n:Fire("COMBAT_ENDED"); M.combat = false
	check((n.errors or 0) == 0, S .. "no errors")
end

------------------------------------------------------------------------
-- 7. Settings and Quick Setup
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(nil, { skin = skin })
	local S = skin .. ": "
	local P = n.SettingsPanel
	local function row(key) for _, w in ipairs(P.pools.check or {}) do if w:IsShown() and w.key == key then return w end end end
	local function top(w) return w and w.points and w.points[1] and -(w.points[1][5] or 0) or nil end
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	P:Show(); settle(M); P:ShowPage("window"); settle(M)
	local fade, lock, hov = row("combatFade"), row("combatLock"), row("combatHover")
	check(hov and hov.text.text == "Brighten on Mouseover" and (hov.help.text or ""):gsub("\n", " ") == "In combat, pointing at a window brings it back to normal until you move the pointer away.", S .. "Settings: Brighten on Mouseover for combat, its line word for word")
	check(fade and lock and hov and top(fade) < top(hov) and top(hov) < top(lock) and (hov.points[1][4] or 0) > (fade.points[1][4] or 0), S .. "under Fade in Combat, indented, above Prevent Accidental Clicks")
	check(lock and (lock.help.text or ""):gsub("\n", " ") == "In combat, clicks on your windows go to the game instead, so you can't use an item by accident. Turn it off to use your bags fully in combat.", S .. "Prevent Accidental Clicks' line: in combat, faded or not")   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
	check(hov and hov.box:IsEnabled() and not hov.box:GetChecked() and lock.box:IsEnabled(), S .. "with the fade on: both live; the mouseover off, as it comes")
	fade.box:SetChecked(false); fade.box:GetScript("OnClick")(fade.box); settle(M)
	lock, hov = row("combatLock"), row("combatHover")
	check(lock and lock.box:IsEnabled() and lock.box:GetChecked(), S .. "with the fade off: Prevent Accidental Clicks stays live and ticked (Shweep's report: it was greyed, stuck on)")
	lock.box:SetChecked(false); lock.box:GetScript("OnClick")(lock.box); settle(M)
	check(n.db.combatLock == false, S .. "and can be turned off")
	hov = row("combatHover")
	check(hov and not hov.box:IsEnabled() and hov.why == "Works only while Fade in Combat is on.", S .. "Brighten on Mouseover greyed then, saying why")
	P:Hide(); settle(M)
	-- Quick Setup's Combat step
	local QS = n.QuickSetup
	local step
	for i, s in ipairs(QS.STEPS) do if s.key == "combat" then step = s end end
	check(step and table.concat(step.rows, ",") == "combatFade,combatLock,combatHover", S .. "Quick Setup's Combat step: three rows, the mouseover third")
	local T = QS.TELL
	for _, case in ipairs({
		{ false, false, false, "Stays solid" }, { false, true, false, "Solid, clicks go to the game" },
		{ false, true, true, "Solid, clicks go to the game" },
		{ true, false, false, "Fades" }, { true, true, false, "Fades, clicks go to the game" },
		{ true, false, true, "Fades, brightens on mouseover" }, { true, true, true, "Fades, brightens, no clicks" },
	}) do
		n.db.combatFade, n.db.combatLock, n.db.combatHover = case[1], case[2], case[3]
		check(step.tell() == case[4], S .. ("Your Setup, fade %s, clicks %s, mouseover %s: %s (%s)"):format(tostring(case[1]), tostring(case[2]), tostring(case[3]), case[4], tostring(step.tell())))
		-- the column beside the step's name has room for about as much as "Fades, clicks go to the game" (28), the
		-- longest before; a longer one is cut off with "..."
		check(#step.tell() <= 29, S .. "short enough for Your Setup's column: " .. step.tell())
	end
	check((n.errors or 0) == 0, S .. "no errors")
end

------------------------------------------------------------------------
-- 8. The build: version and changelog
------------------------------------------------------------------------
do
	local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	check(ver == "2.4.1-beta1" or ver:find("^2%.4%.1%-beta%d+$") or ver:find("^2%.4%.[1-9]%d*$") or ver:find("^2%.[5-9]"), "the version: 2.4.1-beta1 (or later): " .. ver)
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.4%.1\n(.-)\n## 2%.4%.0\n")
	check(sec ~= nil and (log:find("^## 2%.4%.1\n") or log:find("^## 2%.[5-9]%.%d+\n")) and not log:find("## 2%.4%.1%-beta"), "the changelog leads with one 2.4.1 section, right above 2.4.0 (or a later release leads)")   -- (by design since 2.4.1 came into dev: 2.5.0 leads)
	sec = "\n" .. (sec or "")
	local flat = sec:gsub("\n  ", " ")
	local nw, ch, fx = sec:find("\nNew:\n", 1, true), sec:find("\nChanged:\n", 1, true), sec:find("\nFixed:\n", 1, true)
	check(nw and ch and fx and nw < ch and ch < fx and not sec:find("Heads up", 1, true), "New, Changed, Fixed; no Heads up (nothing changes for someone who updates and changes nothing)")
	for _, s in ipairs({
		"\n- Brighten on Mouseover for combat, in Settings > Windows > Opacity, Fading & Combat and in Quick Setup. While your windows are faded in a fight, pointing at one brings it back to normal.",
		"\n- Prevent Accidental Clicks in Combat now works on its own, with or without Fade in Combat. If you had the fade off, it's turned off too, so your bags work just as before.",
		"\n- Some keys, like the Shadowforge Key, showed in Quest instead of Keys.",
		"\n- Keys could be moved into other sections. They now always stay in Keys.",
	}) do check(flat:find(s, 1, true) ~= nil, "the entry: " .. s:sub(4, 64)) end
	local long, dash = false, false
	for line in (sec .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no line over 116 characters, no em or en dashes")
end
