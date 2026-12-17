-- ======== 2.1.0-beta1 (Shweep, 4 Dec) ========
-- Four things from players on 2.0.0 and his answers, one beta ("all in the first beta"; "this adds some new features
-- so is a 2.1"):
--   1. The bank and Quick Setup. A player on Discord: "the bank seems to ignore display settings (comes up as a list
--      when item icons and categories are selected)". The bank window keeps its own view, sections, sort and Merge
--      Stacks; Quick Setup's View and Sections picks and Settings' Start In and Open with Sections set the bags only,
--      and nothing said so. His pick, A: Quick Setup's two picks set the bank too; in Settings the same rows set the
--      bags alone, and say so ("A, but improve the wording").
--   2. Quick Setup's Combat step: "we should update Quick Setup w/ Combat Fading and Clicks in Combat so players are not
--      surprised if they don't want either of those". Settings' own two rows; Prevent Accidental Clicks greyed while
--      Fade in Combat is off (it works only while faded).
--   3. The Loot Helper's note. A player on r/WowUI: "How is a 5c ruined pelt worth less than anything I'd let go, yet
--      every item but 1 listed below is worth less than the pelt?" It said "<loot> is worth less than anything you'd
--      let go." with junk, listed whatever it's worth, cheaper than the loot right under it; another called it and the
--      heading "To make room for <loot>" "claude speak". Shweep: "Really need to make things always sound normal".
--   4. The bag icon. A player's suggestion, "Sort via this Icon per Left Click", and "The other Sorting button could be
--      hidden". Shweep: right-click "to stop accidental clicks", "a soft highlight on the ring on mouse over or the
--      icon in modern", "should become built in no setting and hiding the cleanup icon should be a setting - default
--      false", on Style ("style works"); hiding the broom takes its right-click list with it ("you just lose the
--      benefit of it's own right click").
--   5. The version, the changelog, What's New and Settings' NEW tags.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, profile, seen)
	package.loaded.mock = nil
	local M = require("mock")
	GameTooltip.SetText = function(self, t) self.title = t end   -- (the mock keeps no title)
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = seen or "2.1.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- every More card open
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M
end
local function settle(M) for _ = 1, 3 do M.runTimers() end end
local function click(M, b, mouse) b:GetScript("OnClick")(b, mouse or "LeftButton"); settle(M) end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function rowOf(P, key) for _, pool in ipairs({ "pick", "seg", "check" }) do for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end end
local function card(r, label) for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.label.text == label then return c end end end
local function stepOf(QS, name) for i, st in ipairs(QS.STEPS) do if st.name == name then return i, st end end end
local function watchSorts()
	local log = {}
	C_Container.SortBags = function() log[#log + 1] = "bags" end
	C_Container.SortBankBags = function() log[#log + 1] = "bank" end
	return log
end
local function atBank(M) M.fire("BANKFRAME_OPENED"); settle(M) end
local function leaveBank(M) M.fire("BANKFRAME_CLOSED"); settle(M) end
local function flat(t) return (tostring(t or ""):gsub("\n", " ")) end   -- (a help line wraps in the mock)
local function tipText() local t = { tostring(GameTooltip.title) }; for _, l in ipairs(GameTooltip.lines or {}) do t[#t + 1] = tostring(l) end; return table.concat(t, "|") end
local function pointTo(f, rel)
	for i = 1, #(f.points or {}) do if f.points[i][2] == rel then return f.points[i] end end
end

local START_IN = "Just for your bags. Your bank remembers its own view. Change it with the view button at the top right of the bank window."
local OPEN_WITH = "Just for your bags. Your bank remembers its own sections. Change them with the Sections switch at the top of the bank window."

------------------------------------------------------------------------
-- 1. The bank and Quick Setup
------------------------------------------------------------------------
do
	local n, M = boot("modern", nil, "2.1.0")
	local P, QS = n.SettingsPanel, n.QuickSetup
	check(n.db.view == "list" and n.db.bankView == "list" and n.db.grp == "type" and n.db.bankGrp == "type", "to start: both windows open as a list, By Section")
	P:Show(); settle(M); click(M, P.frame.quick)
	local iv, sv = stepOf(QS, "View")
	local is, ss = stepOf(QS, "Sections")
	check(sv.line == "Your bags and bank both open this way. You can switch either one anytime at the top of its window.", "the View step says it sets both: " .. tostring(sv.line))
	check(ss.line == "By type, by bag, or not at all. Your bags and bank both open this way.", "and so does the Sections step: " .. tostring(ss.line))
	QS:Go(iv); settle(M)
	local r = rowOf(P, "view")
	check(r ~= nil and flat(r.help.text) ~= START_IN, "in Quick Setup the Start In row says nothing of the bank: " .. tostring(r and r.help.text))
	click(M, card(r, "Icons"))
	check(n.db.view == "icons" and n.db.bankView == "icons", "Icons picked in Quick Setup: the bags and the bank both")
	QS:Go(is); settle(M)
	r = rowOf(P, "grp")
	check(r ~= nil and flat(r.help.text) ~= OPEN_WITH, "nor does Open with Sections there")
	click(M, card(r, "By Bag"))
	check(n.db.grp == "bag" and n.db.bankGrp == "bag", "By Bag picked in Quick Setup: the bags and the bank both")
	click(M, card(r, "Combined"))
	check(n.db.grp == "none" and n.db.bankGrp == "none", "and Combined, both")
	-- the bank window opens that way
	ToggleAllBags(); settle(M); atBank(M)
	local B = n.Window.bank
	check(B and B:Pref("view") == "icons" and B:Pref("grp") == "none", "the bank window opens in Icons, Combined")
	-- out of Quick Setup, in Settings: the bags only, and it says so
	P:Hide(); settle(M)
	check(P.wizard == nil, "Quick Setup has stepped aside")
	P:Show(); settle(M); P:ShowPage("window"); settle(M)
	r = rowOf(P, "view")
	check(r and flat(r.help.text) == START_IN, "Settings > Windows > Start In says it's for your bags: " .. tostring(r and r.help.text))
	click(M, card(r, "List"))
	check(n.db.view == "list" and n.db.bankView == "icons", "List picked in Settings: the bags only")
	P:ShowPage("sections"); settle(M)
	r = rowOf(P, "grp")
	check(r and flat(r.help.text) == OPEN_WITH, "Settings > Sections > Open with Sections says so too: " .. tostring(r and r.help.text))
	click(M, card(r, "By Section"))
	check(n.db.grp == "type" and n.db.bankGrp == "none", "By Section picked in Settings: the bags only")
	-- the bank window's own button still changes the bank alone
	B:ToggleListIcons(); settle(M)
	check(n.db.bankView == "list" and n.db.view == "list", "the bank's own view button: the bank alone")
	B:ToggleListIcons(); settle(M)
	check(n.db.bankView == "icons" and n.db.view == "list", "and back")
	-- a Quick Setup that is open but set aside (another Settings page shown) is not Quick Setup picking
	check(n.SettingsPanel.QS_BANK.view == "bankView" and n.SettingsPanel.QS_BANK.grp == "bankGrp" and n.SettingsPanel.QS_BANK.sort == nil, "only View and Sections carry to the bank")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Quick Setup's Combat step
------------------------------------------------------------------------
do
	local n, M = boot("classic", nil, "2.1.0")
	local P, QS = n.SettingsPanel, n.QuickSetup
	check(n.db.combatFade == true and n.db.combatLock == true, "to start, as ever: both on")
	-- (by design since 2.3.0-beta5: Finishing Touches is gone, its rows under Sections and Item Icons, so Combat follows
	-- the tab steps, Collapsible the last of them)
	local it = stepOf(QS, "Collapsible")
	local ic, sc = stepOf(QS, "Combat")
	check(ic == it + 1 and stepOf(QS, "Helpers") == ic + 1, "the Combat step comes after Collapsible, before Helpers")
	check(sc.ask == "What happens in combat?" and sc.line == "Your windows fade in combat, and clicks on them go to the game so you don't use an item by accident. Turn off Prevent Accidental Clicks in Combat to use your bags fully in combat.", "its question and its line")   -- (by design since 2.3.0-beta5, Shweep: "inform that those with it turned off have more they can do in combat now")   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
	check(#sc.rows == 3 and sc.rows[1] == "combatFade" and sc.rows[2] == "combatLock" and sc.rows[3] == "combatHover", "its rows: Fade in Combat, Prevent Accidental Clicks in Combat (by design since 2.4.1: and Brighten on Mouseover, Shweep: \"and that should be in Quick Setup\")")
	check(QS.Where(sc) == "Find these later in Settings > Windows.", "it says where they are in Settings: " .. tostring(QS.Where(sc)))
	P:Show(); settle(M); click(M, P.frame.quick)
	QS:Go(ic); settle(M)
	local fade, lock = rowOf(P, "combatFade"), rowOf(P, "combatLock")
	check(fade and fade.text.text == "Fade in Combat" and flat(fade.help.text) == "Dims every BagSmith window during combat, including the helpers.", "Fade in Combat, word for word as in Settings")
	check(lock and lock.text.text == "Prevent Accidental Clicks in Combat" and flat(lock.help.text):find("clicks on your windows go to the game instead", 1, true), "Prevent Accidental Clicks in Combat, word for word")   -- (by design since 2.4.1: it works on its own, faded or not, and its line no longer says "faded")
	check(fade.box:GetChecked() and lock.box:GetChecked() and lock.box:IsEnabled(), "both ticked, both live")
	local col = QS.col
	check(col.rows[ic].value.text == "Fades, clicks go to the game", "Your Setup: " .. tostring(col.rows[ic].value.text))
	-- the lock off
	lock.box:SetChecked(false); click(M, lock.box)
	check(n.db.combatLock == false and col.rows[ic].value.text == "Fades", "clicks off: Fades")
	lock = rowOf(P, "combatLock"); lock.box:SetChecked(true); click(M, lock.box)
	-- the fade off: (by design since 2.4.1, Shweep: "Can't they work independently from each other?") the lock stays live
	-- and ticked, working on its own; Brighten on Mouseover, which only brightens a faded window, is greyed with its reason
	fade = rowOf(P, "combatFade"); fade.box:SetChecked(false); click(M, fade.box)
	lock = rowOf(P, "combatLock")
	check(n.db.combatFade == false and n.db.combatLock == true, "fade off: the lock is kept as it was")
	local hov = rowOf(P, "combatHover")
	check(lock and lock.box:IsEnabled() and lock.box:GetChecked() and hov and not hov.box:IsEnabled() and hov.why == "Works only while Fade in Combat is on.", "and live, ticked, on its own; Brighten on Mouseover greyed, saying why")
	check(col.rows[ic].value.text == "Solid, clicks go to the game", "Your Setup: Solid, clicks go to the game")   -- (2.4.1-beta1: short enough for the column)
	fade = rowOf(P, "combatFade"); fade.box:SetChecked(true); click(M, fade.box)
	check(rowOf(P, "combatLock").box:IsEnabled() and rowOf(P, "combatHover").box:IsEnabled(), "fade on again: both live")
	-- Settings: the same rows, the same greying
	P:Hide(); settle(M); P:Show(); settle(M); P:ShowPage("window"); settle(M)
	check(rowOf(P, "combatFade") ~= nil and rowOf(P, "combatLock") ~= nil and rowOf(P, "combatLock").box:IsEnabled(), "Settings > Windows has both, the lock live")
	n:Set("combatFade", false); settle(M)
	lock = rowOf(P, "combatLock")
	local hov2 = rowOf(P, "combatHover")
	check(lock and lock.box:IsEnabled() and hov2 and not hov2.box:IsEnabled() and hov2.why == "Works only while Fade in Combat is on.", "Settings alike while the fade is off: the lock live, Brighten on Mouseover greyed (by design since 2.4.1)")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. The Loot Helper's note and heading
------------------------------------------------------------------------
do
	local n = select(1, boot("modern"))
	local W = n.MakeRoom.WorthNote
	check(W("Ruined Pelt", true, false) == "Only junk is listed. Everything else is worth more than Ruined Pelt.", "junk listed: " .. W("Ruined Pelt", true, false))
	check(W("Ruined Pelt", true, true) == "Only junk is listed. Everything else is worth more than Ruined Pelt, or protected.", "junk listed, protected counted: " .. W("Ruined Pelt", true, true))
	check(W("Ruined Pelt", false, false) == "Everything in your bags is worth more than Ruined Pelt.", "nothing listed: " .. W("Ruined Pelt", false, false))
	check(W("Ruined Pelt", false, true) == "Everything in your bags is worth more than Ruined Pelt, or protected.", "nothing listed, protected counted")
	local src = slurp("BagSmith/Core/MakeRoom.lua")
	check(not src:find("SetText((\"%s is worth less than anything", 1, true), "the old note is no longer drawn")
end
do
	local loot = {}
	_G.GetNumLootItems = function() return #loot end
	_G.GetLootSlotType = function(i) return loot[i] and 1 or 0 end
	_G.GetLootSlotLink = function(i) return loot[i] and ("|Hitem:" .. loot[i].id .. ":0|h[" .. loot[i].name .. "]|h") end
	_G.GetLootSlotInfo = function(i) local l = loot[i]; if l then return "icon", l.name, l.qty or 1, nil, l.q or 1 end end
	_G.LootSlot = function() end
	_G.DeleteCursorItem = function() end
	local INFO = { [9711] = { "Small Egg", 1, 1 }, [9702] = { "Linen Belt", 1, 22 }, [9703] = { "Linen Cloth", 1, 1 }, [9701] = { "Broken Fang", 0, 3 }, [9704] = { "Tough Jerky", 1, 1 }, [9720] = { "Gnoll Paw", 1, 4 } }
	local function lootBoot(stock)
		package.loaded.mock = nil
		local M = require("mock")
		_G.UnitClass = function() return "Warrior", "WARRIOR" end
		M.sizes[0] = 4
		for b = 1, 5 do M.sizes[b] = 0 end
		stock(M)
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, whatsNewSeen = "2.1.0", profiles = { Default = { skin = "modern", makeRoom = true, makeRoomValue = "vendor", makeRoomAsk = true } } }
		local n = M.loadAddon("BagSmith")
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
		local realInfo = C_Item.GetItemInfo
		C_Item.GetItemInfo = function(id)
			local num = tonumber(tostring(id):match("item:(%d+)")) or id
			local i = INFO[num]
			if i then return i[1], nil, i[2], nil, nil, nil, nil, 20, nil, nil, i[3] end
			return realInfo(id)
		end
		_G.LootFrame = CreateFrame("Frame", "LootFrame", UIParent); LootFrame.GetRight = function() return 500 end; LootFrame.GetTop = function() return 700 end; LootFrame:Show()
		return n, M
	end
	local function heads(f) local t = {}; for _, h in ipairs(f.heads) do if h:IsShown() then t[#t + 1] = h.text end end return table.concat(t, "|") end
	local function listed(f) local t = {}; for _, r in ipairs(f.destroyRows) do if r:IsShown() then t[#t + 1] = r.name.text end end return table.concat(t, ",") end
	-- (a) junk listed, everything else worth more: the player's case (junk cheaper than the loot listed under the note)
	local n, M = lootBoot(function(M)
		M.put(0, 1, { id = 9701, name = "Broken Fang", q = 0, class = 15, subclass = 0, price = 3 })
		M.put(0, 2, { id = 9702, name = "Linen Belt", q = 1, class = 4, subclass = 1, price = 22, equip = "INVTYPE_WAIST" })
		M.put(0, 3, { id = 9703, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, price = 1 })
		M.put(0, 4, { id = 9703, name = "Linen Cloth", q = 1, count = 7, stack = 20, class = 7, subclass = 5, price = 1 })
	end)
	loot = { { id = 9711, name = "Small Egg", q = 1 } }
	M.fire("LOOT_OPENED"); M.runTimers()
	local f = n.MakeRoom.frame
	check(f and f:IsShown() and heads(f) == "Waiting to loot|Make room for Small Egg", "the heading: Make room for Small Egg (" .. tostring(f and heads(f)) .. ")")
	check(listed(f) == "Broken Fang", "only the junk is listed: " .. listed(f))
	check(f.note:IsShown() and f.note.text == "Only junk is listed. Everything else is worth more than Small Egg.", "the note says so: " .. tostring(f.note.text))
	f:Hide()
	-- (b) a favorite cheaper than the loot: counted under the list, and the note says "or protected"
	n, M = lootBoot(function(M)
		M.put(0, 1, { id = 9701, name = "Broken Fang", q = 0, class = 15, subclass = 0, price = 3 })
		M.put(0, 2, { id = 9702, name = "Linen Belt", q = 1, class = 4, subclass = 1, price = 22, equip = "INVTYPE_WAIST" })
		M.put(0, 3, { id = 9703, name = "Linen Cloth", q = 1, count = 7, stack = 20, class = 7, subclass = 5, price = 1 })
		M.put(0, 4, { id = 9704, name = "Tough Jerky", q = 1, count = 1, stack = 20, class = 0, subclass = 5, price = 1 })
	end)
	n.Marks:ToggleFavorite((function() for _, r in ipairs(n.items) do if r.itemID == 9704 then return r end end end)())
	loot = { { id = 9720, name = "Gnoll Paw", q = 1 } }
	M.fire("LOOT_OPENED"); M.runTimers()
	f = n.MakeRoom.frame
	check(f and listed(f) == "Broken Fang" and f.held:IsShown() and f.note.text == "Only junk is listed. Everything else is worth more than Gnoll Paw, or protected.", "a protected item cheaper than the loot: or protected (" .. tostring(f and f.note.text) .. "; " .. tostring(f and f.held.text) .. ")")
	f:Hide()
	-- (c) nothing listed: no junk, every regular item worth more than the loot
	n, M = lootBoot(function(M)
		M.put(0, 1, { id = 9702, name = "Linen Belt", q = 1, class = 4, subclass = 1, price = 22, equip = "INVTYPE_WAIST" })
		M.put(0, 2, { id = 9703, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, price = 1 })
		M.put(0, 3, { id = 9703, name = "Linen Cloth", q = 1, count = 7, stack = 20, class = 7, subclass = 5, price = 1 })
		M.put(0, 4, { id = 9704, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, price = 1 })
	end)
	loot = { { id = 9711, name = "Small Egg", q = 1 } }
	M.fire("LOOT_OPENED"); M.runTimers()
	f = n.MakeRoom.frame
	check(f and f:IsShown() and listed(f) == "" and f.note:IsShown() and f.note.text == "Everything in your bags is worth more than Small Egg.", "nothing to drop: the note says everything is worth more (" .. tostring(f and f.note.text) .. ")")
	check(heads(f) == "Waiting to loot|Make room for Small Egg", "the free way (combining the cloth) is under the new heading: " .. heads(f))
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. The bag icon: a right-click cleans up
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin)
	local sorts = watchSorts()
	ToggleAllBags(); settle(M)
	local V = n.Window.main
	local b = V.cleanIcon
	check(b ~= nil and b:IsShown(), skin .. ": the bags window's icon is a button")
	if skin == "classic" then
		local p = b.points[1]
		check(p[1] == "TOPLEFT" and p[2] == V.classicPortrait and p[4] == 0 and p[5] == 0 and pointTo(b, V.classicPortrait) ~= nil, "classic: over the portrait, its size")   -- (by design since 2.1.0-beta3, Shweep on beta2: "the ring itself ... should have a soft glow - the texture itself", "in modern the icon itself should glow"; beta3's set checks them) (on the portrait itself, where the frame put it)
		check(b.fileOK and b.mode == "halo" and b.wash.texture == n.View.CLEAN_ICON_GLOW.art, "classic: its highlight is round, a ring on the portrait's (here beta2's halo: the mock's frame has no corner piece to light)")   -- (by design since 2.1.0-beta2, Shweep: "the ring around the top left bagsmith icon in classic has no soft glow on hover": a soft ring of light, gold in Classic, the accent in Modern; beta2's set checks it in full)   -- (by design since 2.1.0-beta3, Shweep on beta2: "the ring itself ... should have a soft glow - the texture itself", "in modern the icon itself should glow"; beta3's set checks them)
		check(b.wash.color[4] == n.View.CLEAN_ICON_GLOW.halo.alpha and b.wash.color[4] < 1, "classic: soft: " .. tostring(b.wash.color[4]))   -- (by design since 2.1.0-beta2, Shweep: "the ring around the top left bagsmith icon in classic has no soft glow on hover": a soft ring of light, gold in Classic, the accent in Modern; beta2's set checks it in full)   -- (by design since 2.1.0-beta3, Shweep on beta2: "the ring itself ... should have a soft glow - the texture itself", "in modern the icon itself should glow"; beta3's set checks them)
	else
		check(pointTo(b, V.mark) ~= nil and b.points[1][4] == -3 and b.points[1][5] == 3, "modern: over the title's icon, a little round it")
		check(b.mode == "icon" and b.wash.color[4] == 0 and n.View.CLEAN_ICON_GLOW.icon.alpha < 1, "modern: soft: the icon itself lights, its own copies, not a wash: " .. tostring(b.wash.color[4]))   -- (by design since 2.1.0-beta2, Shweep: "the ring around the top left bagsmith icon in classic has no soft glow on hover": a soft ring of light, gold in Classic, the accent in Modern; beta2's set checks it in full)   -- (by design since 2.1.0-beta3, Shweep on beta2: "the ring itself ... should have a soft glow - the texture itself", "in modern the icon itself should glow"; beta3's set checks them)
	end
	check(b.wash.layer == "HIGHLIGHT", skin .. ": lit only while pointed at")
	-- clicks
	click(M, b, "LeftButton")
	check(#sorts == 0, skin .. ": a left click does nothing")
	click(M, b, "RightButton")
	check(table.concat(sorts, ",") == "bags", skin .. ": a right-click cleans up your bags")
	-- tooltip
	b:GetScript("OnEnter")(b)
	check(tipText() == "Clean Up Bags|Right-click to clean up.", skin .. ": its tooltip: " .. tipText())
	b:GetScript("OnLeave")(b)
	-- dragging by it moves the window, as the band under it does
	local moved = 0; V.frame.StartMoving = function() moved = moved + 1 end
	b:GetScript("OnDragStart")(b)
	check(moved == 1 and V.dragMoving == true, skin .. ": a drag on it moves the window")
	b:GetScript("OnDragStop")(b)
	check(V.dragMoving == nil, skin .. ": and drops it")
	n:Set("lockWindows", true); settle(M)
	b:GetScript("OnDragStart")(b)
	check(moved == 1, skin .. ": Lock Windows holds it there too")
	n:Set("lockWindows", false); settle(M)
	-- the bank window's icon: at the bank, the bags then the bank; away, nothing, and it says why
	atBank(M)
	local B = n.Window.bank
	local bb = B.cleanIcon
	check(bb ~= nil and bb:IsShown(), skin .. ": the bank window's icon too")
	for k in pairs(sorts) do sorts[k] = nil end
	click(M, bb, "RightButton")
	check(table.concat(sorts, ",") == "bags,bank", skin .. ": at the bank its right-click cleans up the bags, then the bank: " .. table.concat(sorts, ","))
	bb:GetScript("OnEnter")(bb)
	check(tipText() == "Clean Up Bags and Bank|Right-click to clean up.", skin .. ": its tooltip: " .. tipText())
	b:GetScript("OnEnter")(b)
	check(tipText() == "Clean Up Bags and Bank|Right-click to clean up.", skin .. ": at the bank the bags window's icon says both, as its broom does")
	leaveBank(M)
	for k in pairs(sorts) do sorts[k] = nil end
	click(M, bb, "RightButton")
	check(#sorts == 0, skin .. ": away from the bank, nothing")
	bb:GetScript("OnEnter")(bb)
	check(tipText() == "Clean Up Bags and Bank|" .. n.View.CLEAN_BANK_AWAY, skin .. ": and it says why: " .. tipText())
	-- another character's bags, Global Inventory: not a button there
	n.ui.owner = "Someone-Else"; V:SyncTools()
	check(not b:IsShown(), skin .. ": over another character's bags it is just the icon")
	n.ui.owner = nil; V:SyncTools()
	check(b:IsShown(), skin .. ": back to your own: the button again")
	n.ui.global = true; V:SyncTools()
	check(not b:IsShown(), skin .. ": in Global Inventory too, just the icon")
	n.ui.global = nil; V:SyncTools()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
-- a skin change moves it
do
	local n, M = boot("modern")
	ToggleAllBags(); settle(M)
	local V = n.Window.main
	n:Set("skin", "classic"); settle(M)
	local b = V.cleanIcon
	check(pointTo(b, V.classicPortrait) ~= nil and b.wash.color[4] == n.View.CLEAN_ICON_GLOW.halo.alpha, "to Classic: over the portrait, its ring lit gold")   -- (by design since 2.1.0-beta2, Shweep: "the ring around the top left bagsmith icon in classic has no soft glow on hover": a soft ring of light, gold in Classic, the accent in Modern; beta2's set checks it in full)   -- (by design since 2.1.0-beta3, Shweep on beta2: "the ring itself ... should have a soft glow - the texture itself", "in modern the icon itself should glow"; beta3's set checks them)
	n:Set("skin", "modern"); settle(M)
	check(pointTo(b, V.mark) ~= nil and b.overPortrait == false, "back to Modern: over the title's icon")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4b. Hide the Clean Up Button
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin)
	local sorts = watchSorts()
	check(n.db.hideCleanBtn == false, skin .. ": off to start")
	ToggleAllBags(); settle(M); atBank(M)
	local V, B = n.Window.main, n.Window.bank
	local beside = V.cleanBeside
	check(V.btnClean:IsShown() and B.btnCleanBank:IsShown(), skin .. ": both brooms show")
	local sp0 = B.search.points[2] and B.search.points[2][4]
	-- Settings > Style
	local P = n.SettingsPanel
	P:Show(); settle(M); P:ShowPage("look"); settle(M)
	local r = rowOf(P, "hideCleanBtn")
	check(r and r.text.text == "Hide the Clean Up Button" and flat(r.help.text) == "You can always right-click the bag icon at the top left to clean up. Hiding the button gives the search box more room.", skin .. ": on Style, its name and help")
	check(r.info and r.info:IsShown() and r.info.lines[1] == "The button's right-click menu goes too. Each bag's own options are still on that bag's window and its By Bag heading.", skin .. ": and the note behind its (i)")   -- (by design since 2.3.0-beta1: the plain-words pass, batch 3 #2 and audit #17)
	r.box:SetChecked(true); click(M, r.box)
	check(n.db.hideCleanBtn == true and not V.btnClean:IsShown() and not B.btnCleanBank:IsShown(), skin .. ": ticked: both brooms go")
	-- the bags window: what stood beside the broom stands against what it sat against
	check(V:CleanEdge() == beside and beside ~= V.btnClean, skin .. ": the bags window's edge is what the broom sat against")
	local vt = V.btnViewTravel
	check(pointTo(vt, beside) ~= nil and pointTo(vt, beside)[4] == -2, skin .. ": Travel Mode's List / Icons button moves up to it")
	-- the bank window: the search box takes the room, Filter beside it again, ending with the toolbar
	local fp = B.btnFilter.points[1]
	check(fp[2] == B.noteSlot and fp[1] == "LEFT" and fp[4] == 6, skin .. ": the bank's Filter sits beside the search box, after the room it keeps for its note, 6 apart")   -- (by design since 2.3.0-beta1: the search row: Filter hangs after the room the box keeps for its note (noteSlot), not the box itself)
	local sp = B.search.points[2]
	check(sp and sp[4] == (B.toolsEnd or 400) - B.btnFilter:GetWidth() - 6 + (B.belowShift or 0) - (B.noteRoom or 0), skin .. ": the search box takes the broom's room: " .. tostring(sp and sp[4]) .. " (was " .. tostring(sp0) .. ")")   -- (by design since 2.3.0-beta1: the search row: the box ends earlier by the room it keeps for its note)
	check(sp[4] + (B.noteRoom or 0) + 6 + B.btnFilter:GetWidth() == (B.toolsEnd or 400) + (B.belowShift or 0), skin .. ": so Filter still ends with the toolbar")   -- (by design since 2.3.0-beta1: the search row: the note's room after the box, then Filter)
	-- the icon still cleans up
	click(M, V.cleanIcon, "RightButton")
	check(table.concat(sorts, ",") == "bags,bank", skin .. ": the icon's right-click still cleans up (at the bank: bags, then bank): " .. table.concat(sorts, ","))
	-- Travel Mode: the search box ends at the edge
	n:Set("travelMode", true); settle(M)
	if V:TravelOn() then
		local T, VV = V.btnLanesTravel, V.btnViewTravel
		local endAt = (T and T:IsShown()) and T or (VV and VV:IsShown()) and VV or beside
		check(pointTo(V.search, endAt) ~= nil, skin .. ": in Travel Mode the search box ends where it should, no gap for the broom")
	end
	n:Set("travelMode", false); settle(M)
	-- unticked: all as before
	r = rowOf(P, "hideCleanBtn"); r.box:SetChecked(false); click(M, r.box)
	check(V.btnClean:IsShown() and B.btnCleanBank:IsShown() and pointTo(V.btnViewTravel, V.btnClean) ~= nil, skin .. ": unticked: both brooms back, and what stood beside them")
	fp = B.btnFilter.points[1]
	check(fp[2] == B.btnCleanBank and fp[4] == 4 and B.search.points[2][4] == sp0, skin .. ": the bank's row as it was")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. The version, the changelog, What's New, NEW tags
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (the exact version is pinned in tests/run.lua; from here on: 2.1.0-beta1 or later)
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b2, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	local num = (tonumber(a) or 0) * 10000 + (tonumber(b2) or 0) * 100 + (tonumber(c) or 0)
	local beta = tonumber(ver:match("%-beta(%d+)$") or "") or math.huge
	check(num > 20100 or (num == 20100 and beta >= 1), "the TOC is at 2.1.0-beta1 or later: " .. ver)
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n(## 2%.1%.0\n.-)\n## 2%.0%.0\n")
	check(sec ~= nil, "the changelog has a 2.1.0 section, above 2.0.0's")   -- (by design since 2.2.0-beta1: the changelog opens with 2.2.0 now; 2.1.0's section comes after it)
	sec = sec or ""
	local hu, nw, ch, fx = sec:find("*Heads up:*", 1, true), sec:find("\nNew:\n", 1, true), sec:find("\nChanged:\n", 1, true), sec:find("\nFixed:\n", 1, true)
	check(hu and nw and ch and fx and hu < nw and nw < ch and ch < fx, "Heads up, then New, Changed, Fixed")
	check(sec:find("Right-click the bag icon at the top left of your bags or bank to clean up", 1, true) and sec:find("Hide the Clean Up Button, in Settings > Style", 1, true) and sec:find("Quick Setup asks what happens in combat", 1, true), "New: the icon, the setting, the Combat step")
	check(sec:find("Quick Setup's View and Sections choices now set your bank too", 1, true) and sec:find("Prevent Accidental Clicks in Combat is greyed out", 1, true), "Changed: the bank, the greyed lock")
	check(sec:find("the Loot Helper now says so plainly", 1, true) ~= nil, "Fixed: the Loot Helper's note")
	local long = 0
	for line in sec:gmatch("[^\n]+") do if #line > 116 then long = long + 1 end end
	check(long == 0 and not sec:find("\226\128\148", 1, true) and not sec:find(" %- ", 1, false), "no line over 116, no dashes")
	-- What's New: a 2.1 card, shown once to someone coming from 2.0
	local n = select(1, boot("modern", nil, "2.0.0"))
	n.version = ver   -- (the mock's own version is a stand-in; What's New and NEW go by the running one)
	local e = (function() for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "2.1.0" then return x end end return { items = {} } end)()   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.1 card found by its version, not its place)
	check(e.v == "2.1.0" and e.heading == "BagSmith 2.1" and #e.items == 3, "What's New: the 2.1 card, three bullets")
	check(n.WhatsNew:Pending(), "it is waiting for someone who saw 2.0's")
	local n2 = select(1, boot("modern", nil, "2.7.0"))   -- (by design since 2.7.0-beta1: and 2.7's; seen 2.7 here)   -- (by design since 2.3.0-beta1: under 2.3 someone who saw only 2.2's card has 2.3's waiting; seen 2.3 here)   -- (by design since 2.4.0-beta1: and 2.4's after it; seen 2.4 here)   -- (by design since 2.5.0-beta31: and 2.5's; seen 2.5 here)   -- (by design since 2.6.0-beta5: and 2.6's; seen 2.6 here)
	n2.version = ver
	BagSmithDB.whatsNewPatchSeen = { ["2.6.1"] = true }   -- (by design since 2.6.1-beta1: and 2.6.1's update, which opens the card by itself, read too)
	check(not n2.WhatsNew:Pending(), "and not for someone who has seen it")   -- (by design since 2.2.0-beta1: under 2.2 someone who saw only 2.1's card has 2.2's waiting; seen 2.2 here)
	-- Settings' NEW tags: 2.1's
	local P = n.SettingsPanel
	check(P.NEW.release ~= "2.1" and P.NEW.keys.hideCleanBtn == nil and P.NEW.buttons["Hide the Clean Up Button"] == nil, "Settings' NEW list is 2.4's now, which no longer names Hide the Clean Up Button")   -- (by design since 2.2.0-beta1: each release's NEW list replaces the last)   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.5.0-beta32: 2.5's list has a button of its own, Move & Size Your Bags; 2.1's is the one checked gone)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	check(P:InRelease("keys", "hideCleanBtn") == false and P:InRelease("keys", "tabStyle") == false, "2.0's and 2.1's tags are no longer new")   -- (by design since 2.2.0-beta1: each release's NEW list replaces the last)
end
