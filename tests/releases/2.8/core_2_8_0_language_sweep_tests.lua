-- (2.8.0-beta1) The standing language sweep: BagSmith in the Test Language, every window, menu and Settings page opened
-- and pointed at, and no plain English left on the screen beyond names. A text that fails here can't be translated: it
-- needs L (Core/Locale.lua), or it is built from pieces. tests/langsweep.lua gathers the texts.
local S = dofile("tests/langsweep.lua")
local NAMES = {   -- never translated: names, codes, commands, and what the mock game itself says
	"BagSmith", "Default", "Test Language", "English", "Pawn", "Auctionator", "Blackthornes Tradeskills", "TradeSkillMaster", "ItemTree",
	"Sharpie's Gear Judge", "Forever Leveling BiS", "Discord", "CurseForge", "Buy Me a Coffee", "Wowhead", "Shweep",
	"Jeor", "Teozard", "legendiguess", "2.8.0-beta1", "/bs check", "/bs errors", "/bs dump", "/bs", "Aldren Thorne", "Ctrl",
	"Backpack", "Linen Bag", "Small Brown Pouch",   -- the game's own names for the bags
	"https://www.curseforge.com/wow/addons/bagsmith", "https://buymeacoffee.com/shweepy", "https://discord.gg/uYfcHPkcar",
}
local ITEMS = dofile("tests/navsweep.lua").ITEMS
-- one the game calls Miscellaneous, which the Type column shortens in BagSmith's own word; every column that has words
ITEMS[#ITEMS + 1] = { id = 5051, name = "Dig Rat", q = 1, count = 1, stack = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Miscellaneous", price = 6 }
local COLS = { "c", "il", "rq", "t", "sl", "bd", "v", "w", "age" }
local function settle(M, k) for _ = 1, k or 6 do M.runTimers() end end
local all = {}     -- every leftover, once
local function report(label, allow, items)
	local names = {}
	for _, w in ipairs(NAMES) do names[#names + 1] = w end
	for _, w in ipairs(allow or {}) do names[#names + 1] = w end
	for _, it in ipairs(items or ITEMS) do names[#names + 1] = it.name; names[#names + 1] = it.sub end   -- (an item's name and its type: the game's words)
	table.sort(names, function(a, b) return #a > #b end)
	local bad = S.english(names)
	for _, b in ipairs(bad) do
		if not all[b[1]] then all[b[1]] = true; print("  plain: " .. b[2] .. "  ::  " .. b[1]:sub(1, 160)) end
	end
	check(#bad == 0, ("%s: %d of %d texts can't be translated"):format(label, #bad, #S.order))
	return #S.order
end
local function try(label, f) local ok, err = pcall(f); check(ok, label .. " opens in another language (" .. tostring(err) .. ")") end
local function hover(M, root) S.errors = nil; S.hover(M, root); check(S.errors == nil, "pointing at everything in it gives no error (" .. tostring((S.errors or {})[1]) .. ")") end

------------------------------------------------------------------------
-- Settings, every page with every folded card open, both looks, and the bags behind it
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = S.boot({ language = "test" }, { skin = skin, view = skin == "modern" and "icons" or "list", makeRoom = true, deEnabled = true, cols = COLS }, ITEMS)
	check(n.Locale:Current() == "test" and n.L["Mark as Junk"]:find("^%[Márk") ~= nil, "the Test Language is in use (" .. skin .. ")")
	n.Window:Show(); settle(M, 8)
	local V, P = n.Window.main, n.SettingsPanel
	hover(M, V.frame)
	P:Show()
	setmetatable(P.moreOpen, { __index = function() return true end })
	for _, lab in ipairs(P:PageLabels()) do
		try("Settings > " .. lab[1], function() P:ShowPage(lab[1]); P:Refresh() end)
	end
	hover(M, P.frame)
	P:Hide(); settle(M)
	for _, view in ipairs({ "list", "icons" }) do for _, grp in ipairs({ "none", "type", "bag" }) do
		n.db.view, n.db.grp = view, grp; n:RefreshViews(true, "sweep"); settle(M, 2)
	end end
	local seen = {}
	for _, t in ipairs(S.order) do seen[type(t) == "table" and t[1] or t] = true end
	check(seen[n.L["Misc."]] and seen[n.L["now"]], "the Type and Age columns were among them (" .. skin .. ")")
	report("Settings and the bags, " .. skin)
end

------------------------------------------------------------------------
-- The menus and the small windows
------------------------------------------------------------------------
do
	local n, M = S.boot({ language = "test" }, { view = "list" })
	n.Window:Show(); settle(M, 8)
	local V, Sec = n.Window.main, n.Sections
	local mine = Sec:Create("Mine"); if type(mine) == "table" then mine = mine.id end
	n:RefreshViews(true, "sweep"); settle(M, 2)
	for _, r in ipairs(n.items or {}) do try("an item's menu", function() Sec:ItemMenu(r, V.frame); hover(M, _G.BagSmithMenu or V.frame) end) end
	for _, id in ipairs({ "TradeGoods", "Consumables", "~recent", "~all", "Junk", mine }) do
		if id then try("the menu of the section " .. tostring(id), function() Sec:SectionMenu(id, V.frame) end) end
	end
	for _, sheet in ipairs({ "All", "Gear", "Recent" }) do try("the menu of the tab " .. sheet, function() V:TabMenu({ sheet = sheet }) end) end
	try("the list of tabs", function() V:TabMoreMenu(V.frame) end)
	if n.BagSorting then try("the bags' sorting", function() n.BagSorting:ListMenu(V.frame); n.BagSorting:Menu(0, V.frame) end) end
	try("a question", function() Sec:ConfirmDelete(mine, V.frame) end)
	try("a name box", function() Sec:PromptNew(); Sec:PromptRename(mine) end)
	try("Moved Items", function() Sec:MovedWindow():Show(); Sec:RefreshMovedWindow() end)
	try("Sections on a Tab", function() Sec:OpenSheetSections("All") end); settle(M)
	for _, m in ipairs({ "export", "import" }) do try("sharing a profile", function() n.ShareWindow(m) end); settle(M) end
	try("the custom section window", function() n.SectionEditor:Open(nil); settle(M); n.SectionEditor:Open(mine) end); settle(M)
	local RL = n.RuleList
	if _G.BagSmithSectionEditor then hover(M, _G.BagSmithSectionEditor) end
	try("adding a rule", function() n.SectionEditor:AddMenu(_G.BagSmithSectionEditor) end)
	try("New Section From This Item", function()
		Sec:PromptFromItem({ itemID = 2589, name = "Linen Cloth", link = "|Hitem:2589|h[Linen Cloth]|h", classID = 7, subclassID = 5, quality = 1, bag = 0, slot = 1 })
	end); settle(M)
	try("the filters", function() n.Popups:OpenFilters(V) end); settle(M)
	try("waiting for a key", function() n.KeyBinds:Capture("BAGSMITH_TOGGLE", function() end) end); settle(M)
	n.TabIcons.All = function() return { 134400, 134401 } end
	try("the icon picker", function()
		n.IconPicker:Open("Gear", V); settle(M)
		for _, m in ipairs(n.IconPicker.MODES) do n.IconPicker:SetMode(m[1]); settle(M, 2) end
		hover(M, n.IconPicker.frame)
	end)
	try("Quick Setup", function()
		n.QuickSetup:Open(false); settle(M)
		for step = 1, 12 do pcall(n.QuickSetup.Go, n.QuickSetup, step); settle(M, 2) end
		hover(M, n.SettingsPanel.frame)
	end)
	report("the menus and small windows", { "Mine", "TradeGoods" })
end

------------------------------------------------------------------------
-- The bank, another character, and a gamepad
------------------------------------------------------------------------
do
	local alt = { name = "Bertha", realm = "Testrealm", gold = 12345, updated = time and time() - 90 or 1, items = {}, bank = {}, bags = {}, currencies = {} }
	local n, M = S.boot({ language = "test", cache = { ["Bertha-Testrealm"] = alt }, chars = {} }, { view = "list" }, nil, function(M2)
		dofile("tests/controller.lua")(M2, { on = true })
	end)
	n.Window:Show(); settle(M, 8)
	M.fire("BANKFRAME_OPENED"); settle(M)
	hover(M, n.Window.main.frame)
	if n.Window.bank then hover(M, n.Window.bank.frame) end
	pcall(function() n.Window.main:SetOwner("Bertha-Testrealm") end); settle(M)
	M.fire("BANKFRAME_CLOSED"); settle(M)
	report("the bank and a gamepad", { "Bertha", "Testrealm" })
end

------------------------------------------------------------------------
-- The helpers, with something in them
------------------------------------------------------------------------
do
	local items = {
		{ id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 1, price = 500, ilvl = 23, equip = "INVTYPE_FEET" },
		{ id = 7002, name = "Sturdy Gloves", q = 2, count = 1, class = 4, subclass = 1, price = 400, ilvl = 21, equip = "INVTYPE_HAND" },
		{ id = 7003, name = "Fine Sword", q = 2, count = 1, class = 2, subclass = 7, price = 900, ilvl = 25, equip = "INVTYPE_WEAPON" },
		{ id = 9701, name = "Broken Fang", q = 0, class = 15, subclass = 0, price = 3 },
	}
	_G.IsSpellKnown = function(id) return id == 13262 end
	_G.GetNumSkillLines = function() return 2 end
	_G.GetSkillLineInfo = function(i) if i == 1 then return "Professions", true end return "Enchanting", false, nil, 150 end
	_G.RegisterStateDriver = _G.RegisterStateDriver or function() end
	_G.UnregisterStateDriver = _G.UnregisterStateDriver or function() end
	local n, M = S.boot({ language = "test" }, { deEnabled = true, makeRoom = true, makeRoomValue = "vendor", makeRoomAsk = true, protectClicks = true }, items)
	n.Window:Show(); settle(M, 4)
	local DE, MR = n.Disenchant, n.MakeRoom
	try("the Disenchant Helper", function() DE:Show(); settle(M); hover(M, DE.frame) end)
	for _, r in ipairs(DE.frame.rows or {}) do if r:IsShown() and r:GetScript("OnClick") then pcall(r:GetScript("OnClick"), r, "LeftButton"); settle(M, 2) end end
	try("its results", function() DE:ShowResults(true); settle(M); hover(M, DE.frame) end)
	for _, id in ipairs({ 7001, 7002 }) do DE:Never()[id] = true end
	try("its DE Exclusion List", function() DE:NeverWindow():Show(); DE:RefreshNeverWindow(); hover(M, DE:NeverWindow()) end)
	try("its offer", function() local f = DE:OfferFrame(); f:Show(); hover(M, f) end)
	try("the Loot Helper", function() MR:Show(); settle(M); hover(M, MR.frame) end)
	MR:Never()[9701] = true; MR:Protect(7003)
	try("its lists", function()
		MR:NeverWindow():Show(); MR:RefreshListWindow("never"); hover(M, MR:NeverWindow())
		MR:ProtectedWindow():Show(); MR:RefreshListWindow("protect"); hover(M, MR:ProtectedWindow())
	end)
	for _, r in ipairs(n.items or {}) do if r.itemID == 7002 then n.Junk:Toggle(r) end end
	M.fire("MERCHANT_SHOW"); settle(M); M.fire("MERCHANT_CLOSED"); settle(M)
	report("the helpers", { "Enchanting", "item 10940", "item 10998", "item 10978", "item 10939" }, items)   -- (a material the game hasn't named yet; by design since 2.7.5, the sword's Greater Magic too)
	_G.IsSpellKnown, _G.GetNumSkillLines, _G.GetSkillLineInfo = nil, nil, nil
end
