-- ======== 2.5.0-beta14: the standing navigation sweep, every other window ========
-- (See core_2_5_0_beta14_nav_bags_tests.lua.) Every window and pop-up BagSmith shows a controller: the keyboard with
-- its suggestions and the number pad, the menus, the yes/no question, the name prompt, Filters, every Settings page,
-- every Quick Setup step, Moved Items, Sections on a Tab, What's New, the icon picker, the Loot Helper and the Disenchant
-- Helper with something in them, their three lists, and the windows the controller was never handed before (sharing a
-- profile, the link to copy, the section editor, New Section From This Item, the Disenchant Helper's offer, the key
-- capture). Each is handed over (the controller is on it), every stop is reached, every press goes along its row or
-- column, and B closes it, back to the window it came from. Looks sampled: each window in one, the busiest in both.

local S = dofile("tests/navsweep.lua")
local settle = S.settle

------------------------------------------------------------------------
-- The keyboard, the menus and the small pop-ups
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, pad, N = S.boot({ skin = skin })
	local C, V = n.Controller, n.Window.main
	local L = " (" .. skin .. ")"
	pad.select(V.frame, V.search); pad.click(V.search); settle(M)
	S.check("keyboard, no suggestions" .. L, N, C.kb, C.kb.chosen)
	for _, t in ipairs(skin == "modern" and { "l", "linen ", "co" } or { "li" }) do
		C:KeySet(t); settle(M)
		S.check(("keyboard, '%s'"):format(t) .. L, N, C.kb, C.kb.letters["5"])
	end
	pad.back(C.kb); settle(M)
	if skin == "classic" then
		local host = CreateFrame("Frame", nil, UIParent); host:Show()
		local box = CreateFrame("EditBox", nil, host, "InputBoxTemplate"); box:SetNumeric(true); box:Show()
		C:TypingBox(box); pad.click(box); settle(M)
		S.check("number pad" .. L, N, C.kb, C.kb.chosen)
		pad.back(C.kb); settle(M)
	end
	C:Link(V, true); settle(M)
	pad.select(V.frame, C:FirstItem(V)); C:CursorChanged(); C:MoreActions(); settle(M)
	S.check("item menu" .. L, N, n.menuFrame, pad.current)
	n.menuFrame:Hide(); settle(M)
	n.Confirm(V.frame, "Delete the tab \"Gear\"?", function() end); settle(M)
	S.check("yes/no question" .. L, N, _G.BagSmithConfirm, pad.current)
	_G.BagSmithConfirm:Hide(); settle(M)
	n.Prompt("New Section", "", function() return true end); settle(M)
	if C.kb and C.kb:IsShown() then pad.back(C.kb); settle(M) end
	S.check("name prompt" .. L, N, n.promptFrame, n.promptFrame.edit)
	n.promptFrame:Hide(); settle(M)
	n.Popups:OpenFilters(V, "browse"); settle(M)
	S.check("Filters" .. L, N, n.Popups.filter, pad.current)
	n.Popups.filter:Hide(); settle(M)
end

------------------------------------------------------------------------
-- Settings, every page (Modern); Quick Setup, every step (Classic)
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local P = n.SettingsPanel
	local block = dofile("tests/plainwords.lua")(io.open("BagSmith/Frames/SettingsPanel.lua"):read("*a")):match("local PAGES = (%b{})")
	local pages = 0
	for id, name in block:gmatch('{ "([%w_]+)", "([^"]+)"') do
		P:Open(id); settle(M)
		pages = pages + 1
		S.check("Settings > " .. name, N, P.frame, nil)
	end
	check(pages >= 20, "every Settings page swept (" .. pages .. ")")
	P:Hide(); settle(M)
end
do
	local n, M, pad, N = S.boot({ skin = "classic" })
	local QS, P = n.QuickSetup, n.SettingsPanel
	QS:Open(false); settle(M)
	S.check("Quick Setup's welcome", N, P.frame, nil)
	for i, st in ipairs(QS.STEPS) do
		QS:Go(i); settle(M)
		S.check(("Quick Setup step %d, %s"):format(i, st.name), N, P.frame, nil)
	end
	P:Hide(); settle(M)
end

------------------------------------------------------------------------
-- The other windows, and those the controller was never handed (B closes each, back to the bags)
------------------------------------------------------------------------
local function handed(label, n, M, pad, N, open, get)
	open(); settle(M)
	local f = get()
	check(f and f:IsShown() and pad.focused == f, label .. ": handed to the controller (it has the focus)")
	if not (f and f:IsShown()) then return end
	S.check(label, N, f, nil)
	pad.back(f); settle(M)
	check(not f:IsShown() and pad.focused == n.Window.main.frame, label .. ": B closes it, the controller back on the bags")
end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, pad, N = S.boot({ skin = skin })
	local V, L = n.Window.main, " (" .. skin .. ")"
	n.Controller:Link(V, true); settle(M)
	handed("Moved Items" .. L, n, M, pad, N, function() n.Sections:MovedWindow():Show() end, function() return n.Sections:MovedWindow() end)
	handed("Sections on a Tab" .. L, n, M, pad, N, function() n.Sections:SheetWindow():Show() end, function() return n.Sections:SheetWindow() end)
	handed("sharing a profile" .. L, n, M, pad, N, function() n.ShareWindow("export") end, function() return _G.BagSmithShare end)
	check(_G.BagSmithShare.box.smartNavigationIgnored == true, "its code box's frame is passed over (A did nothing there)" .. L)
	handed("the link to copy" .. L, n, M, pad, N, function() n.ShowLink("Wowhead Icons", "https://www.wowhead.com/icons") end, function() return _G.BagSmithLink end)
	handed("the section editor" .. L, n, M, pad, N, function() n.SectionEditor:Open(nil) end, function() return _G.BagSmithSectionEditor end)
	handed("New Section From This Item" .. L, n, M, pad, N, function()
		n.Sections:PromptFromItem({ itemID = 2589, name = "Linen Cloth", link = "|Hitem:2589|h[Linen Cloth]|h", classID = 7, subclassID = 5, quality = 1, bag = 0, slot = 1 })
	end, function() return _G.BagSmithSectionFromItem end)
	n.Disenchant.offeredThisSession = nil
	handed("the Disenchant Helper's offer" .. L, n, M, pad, N, function()
		local f = n.Disenchant:OfferFrame(); f:ClearAllPoints(); f:SetPoint("CENTER", UIParent, "CENTER", 0, 120); f:Show()
	end, function() return _G.BagSmithDisenchantOffer end)
	check(n.Disenchant.lastOfferAnswer == "later", "the offer: B is Ask Later, as Escape is" .. L)
	-- the key capture: no buttons; B stops waiting for a key, as Escape does
	local answered = "waiting"
	n.KeyBinds:Capture("BAGSMITH_TOGGLE", function(v) answered = v end); settle(M)
	local kc = _G.BagSmithKeyCapture
	check(kc and kc:IsShown() and pad.focused == kc, "the key capture is handed to the controller" .. L)
	pad.back(kc); settle(M)
	check(not kc:IsShown() and answered == nil and pad.focused == V.frame, "B stops waiting for a key, nothing bound, back on the bags" .. L)
end

------------------------------------------------------------------------
-- The icon picker (both looks), What's New
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, pad, N = S.boot({ skin = skin })
	local P = n.IconPicker
	local many = {}
	for i = 1, 500 do many[i] = 100000 + i end
	n.TabIcons.All = function() return many end
	P:Open("Gear", n.Window.main); settle(M)
	local f = P.frame
	for _, m in ipairs(P.MODES) do
		P:SetMode(m[1]); settle(M)
		local reached
		if P:MaxOffset() > 0 then
			-- a page longer than the grid: its buttons below are past the list's end, Down from the bottom row scrolling
			-- on to it (the picker's own set checks each step); here, that at the end it goes on to Use Icon
			local cell = f.cells[#f.cells - 4]
			local was = P.offset
			P.offset = P:MaxOffset(); P:Draw(); n.Controller:LinkLines(f)
			local down = pad.go(cell, "down")
			local to = type(down) == "function" and down() or down
			check(to == f.use, ("icon picker, %s (%s): Down from the bottom row at the list's end goes on to Use Icon"):format(m[2], skin))
			P.offset = was; P:Draw(); n.Controller:LinkLines(f)
			reached = { f.use, f.default, f.cancel }
		end
		S.check(("icon picker, %s (%s)"):format(m[2], skin), N, f, nil, nil, { reached = reached })
	end
end
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	n.WhatsNew:ShowLatest(); settle(M)
	S.check("What's New", N, _G.BagSmithWhatsNew or n.WhatsNew.frame, nil)
end

------------------------------------------------------------------------
-- The Loot Helper and the Disenchant Helper with something in them, and their three lists
------------------------------------------------------------------------
local NAMES = { [9710] = "Shiny Ring", [9701] = "Broken Fang", [9702] = "Linen Belt", [9703] = "Linen Cloth" }
local PRICES = { [9710] = 500, [9701] = 3, [9702] = 22, [9703] = 1 }
do
	local items = {
		{ id = 9701, name = "Broken Fang", q = 0, class = 15, subclass = 0, price = 3 },
		{ id = 9702, name = "Linen Belt", q = 1, class = 4, subclass = 1, price = 22, equip = "INVTYPE_WAIST" },
		{ id = 9703, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, price = 1 },
		{ id = 9703, name = "Linen Cloth", q = 1, count = 7, stack = 20, class = 7, subclass = 5, price = 1 },
	}
	local n, M, pad, N = S.boot({ skin = "modern", makeRoom = true, makeRoomValue = "vendor", makeRoomAsk = true }, items)
	M.sizes[0] = 4; for b = 1, 5 do M.sizes[b] = 0 end
	local realInfo = C_Item.GetItemInfo
	C_Item.GetItemInfo = function(id)
		local num = tonumber(tostring(id):match("item:(%d+)")) or id
		if NAMES[num] then return NAMES[num], nil, (num == 9710 and 2 or (num == 9701 and 0 or 1)), nil, nil, nil, nil, (num == 9703 and 20 or 1), nil, nil, PRICES[num] end
		return realInfo(id)
	end
	local loot = { { id = 9710 } }
	_G.GetNumLootItems = function() return #loot end
	_G.GetLootSlotType = function(i) return loot[i] and 1 or 0 end
	_G.GetLootSlotLink = function(i) return loot[i] and ("|Hitem:" .. loot[i].id .. ":0|h[" .. NAMES[loot[i].id] .. "]|h") end
	_G.GetLootSlotInfo = function(i) local l = loot[i]; if l then return "icon", NAMES[l.id], 1, nil, 2 end end
	_G.LootSlot = function() end
	n:Scan()
	M.fire("LOOT_OPENED"); settle(M)
	local f = n.MakeRoom.frame
	S.check("the Loot Helper, a ring in the loot", N, f, pad.current)
	local r1
	for _, r in ipairs(f and f.destroyRows or {}) do if r:IsShown() then r1 = r; break end end
	if r1 then
		r1:GetScript("OnClick")(r1); settle(M)
		S.check("the Loot Helper, a row picked (Destroy and Protect side by side)", N, f, r1)
	end
	f:Hide(); settle(M)
	for _, id in ipairs({ 9701, 9702, 9703 }) do n.MakeRoom:Never()[id] = true; n.MakeRoom:Protect(id) end
	for _, w in ipairs({ { "never", "Loot Exclusion List" }, { "protect", "Protected Items" } }) do
		local lw = w[1] == "never" and n.MakeRoom:NeverWindow() or n.MakeRoom:ProtectedWindow()
		lw:Show(); settle(M); n.MakeRoom:RefreshListWindow(w[1]); settle(M)
		check(pad.focused == lw, "the " .. w[2] .. " is handed to the controller (it never was)")
		S.check("the " .. w[2] .. ", three items", N, lw, nil)
		pad.back(lw); settle(M)
	end
	C_Item.GetItemInfo = realInfo
	_G.GetNumLootItems, _G.GetLootSlotType, _G.GetLootSlotLink, _G.GetLootSlotInfo, _G.LootSlot = nil, nil, nil, nil, nil
end
do
	_G.IsSpellKnown = function(id) return id == 13262 end
	_G.GetNumSkillLines = function() return 2 end
	_G.GetSkillLineInfo = function(i) if i == 1 then return "Professions", true end return "Enchanting", false, nil, 150 end
	_G.RegisterStateDriver = _G.RegisterStateDriver or function() end
	_G.UnregisterStateDriver = _G.UnregisterStateDriver or function() end
	local items = {
		{ id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 1, price = 500, ilvl = 23, equip = "INVTYPE_FEET" },
		{ id = 7002, name = "Sturdy Gloves", q = 2, count = 1, class = 4, subclass = 1, price = 400, ilvl = 21, equip = "INVTYPE_HAND" },
		{ id = 7003, name = "Fine Sword", q = 2, count = 1, class = 2, subclass = 7, price = 900, ilvl = 25, equip = "INVTYPE_WEAPON" },
	}
	local n, M, pad, N = S.boot({ skin = "classic", deEnabled = true }, items)
	n.Disenchant:Show(); settle(M)
	local df = n.Disenchant.frame
	S.check("the Disenchant Helper, three greens", N, df, pad.current)
	check(df.grip and df.grip.smartNavigationIgnored == true, "its resize grip is passed over (A did nothing there)")
	for _, id in ipairs({ 7001, 7002 }) do n.Disenchant:Never()[id] = true end
	local dn = n.Disenchant:NeverWindow(); dn:Show(); settle(M); n.Disenchant:RefreshNeverWindow(); settle(M)
	S.check("the DE Exclusion List, two items", N, dn, nil)
	pad.back(dn); settle(M)
	n.Disenchant:Show(); settle(M)
	n.Disenchant:ShowResults(true); settle(M)
	S.check("the Disenchant Helper's results", N, df, pad.current)
	_G.IsSpellKnown, _G.GetNumSkillLines, _G.GetSkillLineInfo = nil, nil, nil
end
