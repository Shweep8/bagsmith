-- ======== 2.0.0-beta2 (Shweep, 29 Nov: "build") ========
-- The second beta of 2.0.
--   Icons on tabs (his plan of 29 Nov): a choice in Settings > Style, names the default. A tab's icon is chosen by
--   right-clicking the tab, in BagSmith's own chooser: Suggested, By Kind, Search, All Icons. One of BagSmith's own
--   tabs keeps its icon in tabIcons; a sheet of the player's own keeps it on its record (i), so it follows a rename.
--   New saved data: tabStyle, tabIcons, and i on a sheet. That is what makes this beta high risk.
--   His eight points on beta1: the Classic drawing (one scale both ways, so the round piece is round), Reload
--   Interface on Skin's help line, "Icons View Layout", one More card open at a time, silver group headings, 4 px above
--   Quick Setup, and Jeor's name in a color of its own with nothing before it.
-- The game's functions the chooser reads (C_Spell, GetMacroIcons, GetFileIDFromPath, the icon provider) are not in the
-- mock; each boot below says which of them this client has.

local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end

-- spells: id = { name, icon }. Two share an icon under two names, two share an icon under one name.
local SPELLS = { [5] = { "Fireball", 135812 }, [9] = { "Frostbolt", 135846 }, [12] = { "Fire Blast", 135807 }, [14] = { "Fireball", 135812 },
	[20] = { "Pyroblast", 135812 }, [31] = { "Frost Nova", 135848 }, [44] = { "", 135999 }, [45] = { "Nameless Icon", "not an icon" } }
-- items the game knows that nobody carries: id = { type, subtype, icon, class, subclass }
local ITEMS = { [3] = { "Weapon", "Dagger", 135641, 2, 15 }, [8] = { "Weapon", "Dagger", 135642, 2, 15 }, [11] = { "Weapon", "Dagger", 135641, 2, 15 }, [70] = { "Weapon", "Dagger", 135643, 2, 15 },
	[60] = { "Armor", "Cloth", 132900, 4, 1 }, [90] = { "Consumable", "Potion", 134830, 0, 1 }, [95] = { "Key", "Key", "x", 13, 0 }, [96] = { "Quest", "Quest", 133333, 12, 0 } }
local CARRIED = { [25] = 132889, [40] = 132500, [77] = 132905, [50] = 134999 }   -- the icons of the four in the bags

local function game(o)
	o = o or {}
	_G.C_Spell = (not o.noSpells) and {
		GetSpellName = function(id) if o.spellError then error("no spells today") end local s = SPELLS[id]; return s and s[1] end,
		GetSpellTexture = function(id) local s = SPELLS[id]; return s and s[2] end,
	} or nil
	_G.GetMacroIcons = (not o.noMacro) and function(t) for i = 1, 200 do t[#t + 1] = 130000 + i end; t[#t + 1] = "QuestionMark" end or nil
	_G.GetMacroItemIcons = (not o.noMacro) and function(t) for i = 1, 30 do t[#t + 1] = 140000 + i end end or nil
	_G.GetFileIDFromPath = (not o.noPath) and function(p)
		if o.pathError then error("no paths today") end
		if p:lower() == "interface\\icons\\inv_misc_questionmark" then return 134400 end
		if p:lower() == "interface\\buttons\\white8x8" then return 130871 end
		return 0
	end or nil
	_G.IconDataProviderMixin, _G.CreateAndInitFromMixin, _G.IconDataProviderExtraType = nil, nil, nil
	if o.provider then
		_G.IconDataProviderExtraType = { None = 0 }
		_G.IconDataProviderMixin = { Init = function(self, extra) self.extra = extra end, GetNumIcons = function() return 50 end,
			GetIconByIndex = function(_, i) if o.provider == "broken" then error("no provider today") end return 150000 + i end, Release = function(self) _G.BS_providerReleased = true end }
		_G.CreateAndInitFromMixin = function(mixin, ...) local t = {}; for k, v in pairs(mixin) do t[k] = v end; t:Init(...); return t end
	end
end
local function boot(skin, profile, o, char)
	package.loaded.mock = nil
	local M = require("mock")
	game(o)
	M.put(0, 1, { id = 25, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13, type = "Trade Goods", sub = "Cloth" })
	M.put(0, 2, { id = 40, name = "Old Belt", q = 1, class = 4, subclass = 1, price = 5, equip = "INVTYPE_WAIST", type = "Armor", sub = "Cloth" })
	M.put(0, 3, { id = 77, name = "Silk Cloth", q = 1, count = 3, class = 7, subclass = 5, price = 40, type = "Trade Goods", sub = "Cloth" })
	M.put(0, 4, { id = 50, name = "Minor Potion", q = 1, count = 2, class = 0, subclass = 1, price = 20, type = "Consumable", sub = "Potion" })
	-- the game's item table: what is carried, with its own icon, and the rest of ITEMS
	local real = C_Item.GetItemInfoInstant
	C_Item.GetItemInfoInstant = function(id)
		if o and o.itemError then error("no items today") end
		local a, b, c, d, e, f, g = real(id)
		if a then return a, b, c, d, CARRIED[id] or e, f, g end
		local x = ITEMS[id]
		if x then return id, x[1], x[2], "", x[3], x[4], x[5] end
	end
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = char or { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.1" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.0.0-beta2"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	-- the game's tables here are small: a pass still takes several frames (the mock has no stopwatch: one slice a frame)
	n.TabIcons.SLICE, n.TabIcons.GAP, n.TabIcons.NO_CLOCK_SLICES = 20, 60, 1
	return n, M
end
local function open(n, M) ToggleAllBags(); M.runTimers(); M.runTimers(); return n.Window.main end
local function settle(M, times) for _ = 1, times or 3 do M.runTimers() end end
local function tabs(V)
	local t = {}
	for _, b in ipairs(V.tabButtons) do
		-- (an icon left showing with no number behind it reads "?")
		if b:IsShown() then t[#t + 1] = tostring(b.sheet) .. "=" .. tostring(b.label.text) .. "/" .. tostring(b.tabIcon and b.tabIcon:IsShown() and (b.tabIconID or "?") or "-") end
	end
	return table.concat(t, " ")
end
local function tab(V, id) for _, b in ipairs(V.tabButtons) do if b:IsShown() and b.sheet == id then return b end end end
local function menu(n) local t = {}; if not n.menuFrame or not n.menuFrame:IsShown() then return "(closed)" end; for _, r in ipairs(n.menuFrame.rows) do if r:IsShown() and r.text.text and r.text.text ~= "" then t[#t + 1] = r.text.text end end; return table.concat(t, " | ") end
local function menuClick(n, M, text) for _, r in ipairs(n.menuFrame.rows) do if r:IsShown() and r.text.text == text then r:GetScript("OnClick")(r); M.runTimers(); return true end end return false end
local function icons(list) local t = {}; for _, e in ipairs(list or {}) do t[#t + 1] = tostring(e.icon) end; return table.concat(t, ",") end
local function names(e) local t = {}; for k in pairs(e and e.names or {}) do t[#t + 1] = k end; table.sort(t); return table.concat(t, "+") end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function opened(P) local t = {}; for _, w in ipairs(shown(P, "more")) do if w.open then t[#t + 1] = w.title end end; return table.concat(t, "|") end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
local function card(P, key, value) local r = row(P, "pick", key); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end
local ALL_OPEN = function() return setmetatable({}, { __index = function() return true end }) end

------------------------------------------------------------------------
-- 1. What is saved: tabStyle, tabIcons, a sheet's icon
------------------------------------------------------------------------
do
	local n = boot("modern")
	check(n.db.tabStyle == "text" and type(n.db.tabIcons) == "table" and next(n.db.tabIcons) == nil, "a fresh profile: tabs show names, and no tab has an icon chosen")
	-- what counts as an icon: a whole number from 1 up to the largest file number
	local ok = n.IconOK(1) and n.IconOK(134400) and n.IconOK(4624660) and n.IconOK(2147483647)
	local bad = n.IconOK(0) or n.IconOK(-5) or n.IconOK(1.5) or n.IconOK(2147483648) or n.IconOK(1 / 0) or n.IconOK(0 / 0) or n.IconOK("134400") or n.IconOK(nil) or n.IconOK(true) or n.IconOK({})
	check(ok and not bad, "an icon is a whole number from 1 to 2147483647; nothing else is")
	local sheets
	for _, part in ipairs(n.PROFILE_PARTS) do if part.key == "Sheets" then sheets = table.concat(part.keys, ",") end end
	check(sheets and sheets:find("tabIcons", 1, true) and not sheets:find("tabStyle", 1, true), "the tabs' icons go with a profile's Custom Sheets part (a character keeping its own sheets keeps its own icons); names or icons is the profile's")
end
do
	-- saved by hand, or by a later version: only what this version understands is kept, and nothing errors
	local n, M = boot("modern", {
		tabStyle = "pictures",
		tabIcons = { All = 132089, Gear = "132686", Junk = -3, Quest = 1.5, Bank = 2147483648, Consumables = 0 / 0, Nope = 5, [1] = 7, TradeGoods = 133000 },
		sheets = { { n = "Cloth", f = { text = "cloth" }, i = 132889 }, { n = "Words", f = { text = "" }, i = "132889" }, { n = "Zero", f = { text = "" }, i = 0 },
			{ n = "Huge", f = { text = "" }, i = 1 / 0 }, { n = "Half", f = { text = "" }, i = 12.5 }, { n = "Plain", f = { text = "" } } },
		bankSheets = { { n = "Vault", f = { text = "" }, i = 135000 }, { n = "Odd", f = { text = "" }, i = {} } },
	})
	check(n.db.tabStyle == "text", "a tab style this version doesn't know: names")
	local kept = {}
	for k, v in pairs(n.db.tabIcons) do kept[#kept + 1] = tostring(k) .. "=" .. tostring(v) end
	table.sort(kept)
	check(table.concat(kept, ",") == "All=132089,TradeGoods=133000", "tabIcons keeps BagSmith's own tabs with a sound icon, and drops the rest: " .. table.concat(kept, ","))
	local s = {}
	for _, r in ipairs(n.db.sheets) do s[#s + 1] = r.n .. "=" .. tostring(r.i) end
	check(table.concat(s, ",") == "Cloth=132889,Words=nil,Zero=nil,Huge=nil,Half=nil,Plain=nil", "a sheet keeps a sound icon and loses any other; the sheet itself stays: " .. table.concat(s, ","))
	check(n.db.bankSheets[1].i == 135000 and n.db.bankSheets[2].n == "Odd" and n.db.bankSheets[2].i == nil, "the bank's sheets the same")
	check((n.errors or 0) == 0, "and nothing errored")
	-- a table that isn't one
	local n2 = boot("modern", { tabIcons = "All", tabStyle = 7 })
	check(type(n2.db.tabIcons) == "table" and next(n2.db.tabIcons) == nil and n2.db.tabStyle == "text" and (n2.errors or 0) == 0, "tabIcons saved as something else: empty again")
	-- loading twice changes nothing more (what was written is what is read)
	local n3 = boot("modern", { tabStyle = "icons", tabIcons = { All = 132089 }, sheets = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } } })
	check(n3.db.tabStyle == "icons" and n3.db.tabIcons.All == 132089 and n3.db.sheets[1].i == 132889 and n3.db.sheets[1].f.text == "cloth", "sound values load as saved")
end
do
	-- a character that keeps its own sheets keeps its own icons: read and checked the same way
	local char = { version = 1, firstSeen = {}, own = { ["p7.1"] = { tabIcons = { Gear = 135001, Junk = "no", Nope = 4 }, sheets = { { n = "Mine", f = { text = "" }, i = 135002 }, { n = "Bad", f = { text = "" }, i = -1 } } } } }
	local n = boot("modern", { profileId = "p7.1", shareSheets = false, tabIcons = { All = 132089 }, sheets = { { n = "Theirs", f = { text = "" }, i = 135003 } } }, nil, char)
	check(n.db.tabIcons.Gear == 135001 and n.db.tabIcons.Junk == nil and n.db.tabIcons.Nope == nil and n.db.tabIcons.All == nil, "its own tab icons stand in for the profile's, checked as the profile's are")
	check(n.db.sheets[1].n == "Mine" and n.db.sheets[1].i == 135002 and n.db.sheets[2].i == nil, "its own sheets keep their icons, checked the same")
	n.OwnParts:Restore()
	check(n.db.tabIcons.All == 132089 and n.db.sheets[1].n == "Theirs" and n.db.sheets[1].i == 135003, "and the profile's own are untouched underneath")
end

------------------------------------------------------------------------
-- 2. Which icon a tab has, and choosing one
------------------------------------------------------------------------
do
	local n, M = boot("modern", { sheets = { { n = "Cloth", f = { text = "cloth" }, i = 132889 }, { n = "Plain", f = { text = "" } } }, bankSheets = { { n = "Cloth", f = { text = "" }, i = 135000 } } })
	local V = open(n, M)
	local T = n.TabIcons
	-- Shweep's icons for BagSmith's own tabs (29 Nov), and the game's question mark for a sheet with none
	local d = {}
	for _, id in ipairs(n.BASE_TABS) do d[#d + 1] = id .. "=" .. tostring(T:For(id, V)) end
	check(table.concat(d, " ") == "All=133652 Gear=132686 Consumables=3615514 TradeGoods=4624660 Quest=134331 Junk=133788 GearSets=1398087 Bank=901746", "BagSmith's own tabs' icons: " .. table.concat(d, " "))
	check(T.FALLBACK == 134400 and T:For("Plain", V) == 134400 and T:Default("Plain") == 134400 and T:Chosen("Plain", V) == nil, "a sheet with no icon chosen shows the question mark, 134400")
	check(T:For("Cloth", V) == 132889 and T:Chosen("Cloth", V) == 132889 and T:Chosen("All", V) == nil, "a sheet with one shows it; All has none chosen")
	-- the bags' sheet and the bank's sheet of the same name are two sheets
	local bankView = { isBank = true }
	check(T:For("Cloth", bankView) == 135000 and T:For("Cloth", V) == 132889, "the bank's sheet of the same name has its own icon")
	-- choosing
	local fired = {}
	n:OnSignal("SETTINGS_CHANGED", function(key) fired[#fired + 1] = tostring(key) end)
	local ok, why = T:Set("All", 132089, V)
	check(ok == true and why == nil and n.db.tabIcons.All == 132089 and T:For("All", V) == 132089 and T:Chosen("All", V) == 132089, "an icon chosen for All is saved in tabIcons")
	check(table.concat(fired, ",") == "tabIcons", "and the change is announced once: " .. table.concat(fired, ","))
	ok = T:Set("Plain", 135005, V)
	check(ok and n.db.sheets[2].i == 135005 and n.db.tabIcons.Plain == nil and n.db.bankSheets[1].i == 135000, "an icon for a sheet of your own is saved on the sheet, not in tabIcons, and the bank's is left alone")
	ok = T:Set("Cloth", 135006, bankView)
	check(ok and n.db.bankSheets[1].i == 135006 and n.db.sheets[1].i == 132889, "the bank's sheet: on the bank's record")
	-- back to the default
	ok = T:Set("All", nil, V)
	check(ok and n.db.tabIcons.All == nil and T:For("All", V) == 133652, "nil puts All back to its own icon")
	ok = T:Set("Plain", nil, V)
	check(ok and n.db.sheets[2].i == nil and T:For("Plain", V) == 134400, "and a sheet back to the question mark")
	-- refusals change nothing
	local before = #fired
	local r1, w1 = T:Set("All", "132089", V)
	local r2, w2 = T:Set("All", 0, V)
	local r3, w3 = T:Set("Nowhere", 135000, V)
	local r4 = T:Set("Plain", 2.5, V)
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the reason reads "No tab named Nowhere.")
	check(r1 == false and w1 == "That isn't an icon." and r2 == false and r4 == false and r3 == false and w3 == "No tab named Nowhere." and n.db.tabIcons.All == nil and n.db.sheets[2].i == nil and #fired == before,
		"something that isn't an icon, or a tab that isn't there, is refused with a reason and changes nothing")
	-- the last ones chosen, newest first, each once, twelve at most
	check(table.concat(T.recent, ",") == "135006,135005,132089", "picked lately, newest first: " .. table.concat(T.recent, ","))
	T:Set("All", 135005, V)
	check(table.concat(T.recent, ",") == "135005,135006,132089", "one picked again moves to the front, once")
	for i = 1, 14 do T:Set("All", 136000 + i, V) end
	check(#T.recent == 12 and T.recent[1] == 136014 and T.recent[12] == 136003 and T.RECENT_MAX == 12, "twelve are remembered")
	-- a rename keeps the icon; a deleted sheet's icon goes with it
	T:Set("Plain", 135005, V)
	V:SetSheet("Plain"); M.runTimers()
	local renamed = n:UpdateSheet("Plain", "Fancy", V)
	check(renamed and n.db.sheets[2].n == "Fancy" and n.db.sheets[2].i == 135005 and T:For("Fancy", V) == 135005 and T:For("Plain", V) == 134400, "a renamed sheet keeps its icon")
	n:DeleteSheet("Fancy", V); M.runTimers()
	V.st.filters = n.UnfoldFilters and V.st.filters or V.st.filters
	local saved = n:SaveSheet("Fancy", V)
	check(saved and T:Chosen("Fancy", V) == nil, "a deleted sheet takes its icon with it: a new one of that name starts with none")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. The tabs: names as before, or icons
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = { { n = "Cloth", f = { text = "cloth" }, i = 132889 }, { n = "Plain", f = { text = "" } } } })
	local V = open(n, M)
	local T = n.TabIcons
	local asText = tabs(V)
	check(asText == "All=All/- Gear=Gear/- Consumables=Consumables/- TradeGoods=Trade Goods/- Quest=Quest/- Junk=Junk/- Bank=Bank/- Cloth=Cloth/- Plain=Plain/-", skin .. ": names on the tabs, and no icon: " .. asText)
	local w0, tip0 = {}, {}
	for _, b in ipairs(V.tabButtons) do if b:IsShown() then w0[b.sheet] = b:GetWidth(); tip0[b.sheet] = b.tip end end
	check(tip0.All == nil and tip0.Cloth == nil, skin .. ": a named tab has no tooltip of its own, as before")
	n:Set("tabStyle", "icons"); settle(M)
	check(tabs(V) == "All=/133652 Gear=/132686 Consumables=/3615514 TradeGoods=/4624660 Quest=/134331 Junk=/133788 Bank=/901746 Cloth=/132889 Plain=/134400", skin .. ": icons: each tab its icon, and no words: " .. tabs(V))
	-- (by design since 2.0.0-beta3, Shweep on this beta: "why don't our icon-based tabs look like the nice ones from
	-- profession window?", and for Modern "slightly wide": an icon tab has a shape of its own that the icon fills. It was
	-- 32 wide with a 16 px icon in its middle, on the tab made for a word. Modern: BagSmith's own tab, 44 by 36, the
	-- icon 2 px inside its edge. Classic: the game's Professions tab art, 44 by 44, the icon inside the art. The shapes
	-- themselves are tested in core_2_0_0_beta3_tests.lua. The comparison with a name's width is gone: an icon tab is
	-- meant to be as wide as a short name.)
	local same, tips, placed = true, true, true
	local first = tab(V, "All"):GetWidth()
	for _, b in ipairs(V.tabButtons) do
		if b:IsShown() then
			if b:GetWidth() ~= first then same = false end
			if b.tip ~= (n.TAB_LABEL[b.sheet] or b.sheet) or not b.tabIconTip then tips = false end
			local t = b.tabIcon
			if skin == "classic" then
				if not (t and t.texture == b.tabIconID and t == b.tabArt.icon and b.tabArt:IsShown() and not b.classicOn) then placed = false end
			else
				if not (t and t.texture == b.tabIconID and t == b.tabChip and t.points[1][2] == b and t.points[2][2] == b and t:IsShown()) then placed = false end
			end
		end
	end
	check(same and first == 44 and V.TAB_ICON_W == 44 and V.TAB_ICON_SIZE == 36, skin .. ": every icon tab is the same width, " .. tostring(first))
	check(tips, skin .. ": a tab's name is its tooltip (Trade Goods for Trade Goods, the sheet's own name for a sheet)")
	check(placed, skin .. ": the icon fills its tab" .. (skin == "classic" and ", inside the game's Professions tab art, the tab art made for a word put away" or ""))
	check(tab(V, "TradeGoods").tip == "Trade Goods" and tab(V, "Bank").tip == "Bank" and tab(V, "Cloth").tip == "Cloth", skin .. ": the names, as they read on a named tab")
	-- a tab still opens its sheet, and the open one is still marked
	click(M, tab(V, "Cloth"))
	check(V.st.sheet == "Cloth" and tab(V, "Cloth").active and not tab(V, "All").active, skin .. ": clicking an icon tab opens its sheet")
	click(M, tab(V, "All"))
	-- a new icon shows at once
	T:Set("Gear", 135009, V)
	check(tab(V, "Gear").tabIconID == 135009 and tab(V, "Gear").tabIcon.texture == 135009, skin .. ": an icon chosen shows on its tab at once, with nothing else to wait for")
	T:Set("Gear", nil, V)
	check(tab(V, "Gear").tabIconID == 132686, skin .. ": and its own again when the choice is undone")
	-- names again: exactly as they were
	n:Set("tabStyle", "text"); settle(M)
	local back, tipsGone = true, true
	for _, b in ipairs(V.tabButtons) do
		if b:IsShown() then
			if b:GetWidth() ~= w0[b.sheet] then back = false end
			if b.tip ~= nil or b.tabIconTip or b.tabIconID then tipsGone = false end
		end
	end
	check(tabs(V) == asText and back and tipsGone, skin .. ": back to names: the same words and widths as before, no icon and no tooltip left behind")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the look changed while icons are on: the icon moves to the look's own tab
	local n, M = boot("modern", { tabStyle = "icons" })
	local V = open(n, M)
	local b = tab(V, "All")
	local modernTex = b.tabIcon
	check(modernTex and modernTex:IsShown() and modernTex.points[1][2] == b, "Modern: the icon is on the tab itself")
	n:Set("skin", "classic"); settle(M)
	b = tab(V, "All")
	-- (by design since 2.0.0-beta3: in Classic the icon sits inside the Professions tab art, a frame of its own on the
	-- tab; it was drawn on the game's tab art for a word, which an icon tab no longer wears)
	check(not b.classicOn and b.tabIcon ~= modernTex and b.tabIcon == b.tabArt.icon and b.tabArt:IsShown() and b.tabIcon.points[1][2] == b.tabArt and not modernTex:IsShown() and b.tabIconID == 133652, "Classic: it is drawn inside the Professions tab art, and the Modern one is put away")
	n:Set("skin", "modern"); settle(M)
	b = tab(V, "All")
	check(b.tabIcon == modernTex and modernTex:IsShown() and tabs(V):find("All=/133652", 1, true), "Modern again: the first one is back, not a third")
	-- the bank and Global Inventory follow the same choice
	M.bags[-1] = {}; M.sizes[-1] = 28
	M.put(-1, 1, { id = 25, name = "Linen Cloth", q = 1, count = 9, class = 7, subclass = 5, price = 13, type = "Trade Goods", sub = "Cloth" })
	M.fire("BANKFRAME_OPENED"); settle(M)
	local B = n.Window.bank
	check(B and tab(B, "All") and tab(B, "All").tabIconID == 133652 and tab(B, "All").label.text == "" and tab(B, "All").tip == "All", "the bank's tabs show icons too: " .. tabs(B))
	V:SetGlobal(true); settle(M)
	check(tab(V, "All").tabIconID == 133652 and tab(V, "Bank") and tab(V, "Bank").tabIconID == 901746 and tab(V, "Bank").tip == "Bank", "and Global Inventory's, its Bank tab among them: " .. tabs(V))
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Right-click a tab
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = { { n = "Cloth", f = { text = "cloth" } } } })
	local V = open(n, M)
	local T, K = n.TabIcons, n.IconPicker
	local b = tab(V, "Gear")
	b:GetScript("OnMouseUp")(b, "LeftButton")
	check(menu(n) == "(closed)", skin .. ": a left click opens no menu")
	b:GetScript("OnMouseUp")(b, "RightButton")
	check(menu(n) == "Gear | Choose Icon...", skin .. ": right-click on one of BagSmith's tabs: " .. menu(n))
	check(V.st.sheet == "All", skin .. ": and the open sheet stays the open sheet")
	check(menuClick(n, M, "Choose Icon...") and K.frame and K.frame:IsShown() and K.id == "Gear" and K.view == V and K.frame.sub.text == "Gear", skin .. ": Choose Icon... opens the chooser for that tab")
	K.frame:Hide()
	T:Set("Gear", 135009, V); settle(M)
	b = tab(V, "Gear"); b:GetScript("OnMouseUp")(b, "RightButton")
	check(menu(n) == "Gear | Choose Icon... | Use Default Icon", skin .. ": with an icon chosen, the menu offers the default back: " .. menu(n))
	check(menuClick(n, M, "Use Default Icon") and n.db.tabIcons.Gear == nil, skin .. ": Use Default Icon undoes the choice")
	-- a sheet of your own: its editor too
	b = tab(V, "Cloth"); b:GetScript("OnMouseUp")(b, "RightButton")
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the menu's Edit Sheet... is Edit Tab..., in this check and the next)
	check(menu(n) == "Cloth | Choose Icon... | Edit Tab...", skin .. ": right-click on a tab of your own: " .. menu(n))
	check(menuClick(n, M, "Edit Tab...") and V.st.sheet == "Cloth" and n.Popups.filter and n.Popups.filter:IsShown() and n.Popups.editing == "Cloth", skin .. ": Edit Tab... opens that tab and its editor")   -- (by design since 2.0.0-beta10: sheets are called tabs)
	n.Popups.filter:Hide()
	-- right-click works with names on the tabs as with icons
	n:Set("tabStyle", "icons"); settle(M)
	b = tab(V, "Junk"); b:GetScript("OnMouseUp")(b, "RightButton")
	check(menu(n) == "Junk | Choose Icon...", skin .. ": the same menu on an icon tab")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. The chooser
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } } })
	local V = open(n, M)
	local T, K = n.TabIcons, n.IconPicker
	for _, r in ipairs(n.items) do if CARRIED[r.itemID] then r.icon = CARRIED[r.itemID] end end
	check(K:Open(nil, V) == false and not K.frame, skin .. ": opened for no tab: nothing")
	check(K:Open("Cloth", V) == true, skin .. ": the chooser opens for a tab")
	local f = K.frame
	check(f:IsShown() and f.title.text == "Choose an Icon" and f.sub.text == "Cloth" and K.mode == "suggested" and _G.BagSmithIconPicker == f, skin .. ": Choose an Icon, for Cloth, on Suggested")
	local labels = {}
	for _, b in ipairs(f.modes) do labels[#labels + 1] = b.label.text .. (b.active and "*" or "") end
	check(table.concat(labels, "|") == "Suggested*|By Kind|Search|All Icons", skin .. ": its four pages: " .. table.concat(labels, "|"))
	check(#f.cells == 63 and K.COLS == 9 and K.ROWS == 7, skin .. ": a grid of 9 by 7")
	check(f.use.label.text == "Use Icon" and f.default.label.text == "Default" and f.cancel.label.text == "Cancel" and f.default.tip == "Back to this tab's own icon", skin .. ": Use Icon, Default, Cancel")
	-- Suggested: the tab's own, the icons of what its sheet shows now (the sheet is a search for "cloth": both cloths,
	-- and the belt, whose kind is Cloth; not the potion), the ones picked lately, BagSmith's own tabs', the question mark
	check(icons(K.list) == "132889,132500,132905,133652,132686,3615514,4624660,134331,133788,1398087,901746,134400", skin .. ": Suggested: " .. icons(K.list))
	check(names(K.list[1]) == "Cloth+Linen Cloth" and names(K.list[2]) == "Old Belt" and names(K.list[3]) == "Silk Cloth" and names(K.list[4]) == "All", skin .. ": each with what it is: the sheet's name and the item sharing its icon, two items, a tab")
	-- (by design since 2.0.0-beta3, Shweep on 2.0.0-beta2: "text cut off in the Classic look": every page's line is
	-- reworded to fit one line of the window's full width, 60 characters at most; this one read "From the items on this
	-- sheet, your recent picks and BagSmith's own tabs.")
	check(f.hint.text == "This tab's items, your recent picks and BagSmith's own tabs." and f.status.text == "12 icons" and not f.kindBtn:IsShown() and not f.edit:IsShown() and not f.bar:IsShown() and not f.empty:IsShown(), skin .. ": its line, its count, and no control of another page")
	check(f.cells[1]:IsShown() and f.cells[1].entry == K.list[1] and f.cells[1].tex.texture == 132889 and f.cells[1].picked and not f.cells[2].picked and f.cells[12]:IsShown() and not f.cells[13]:IsShown(), skin .. ": twelve cells drawn, the tab's own marked as picked")
	check(f.pickTex.texture == 132889 and f.pickText.text == "Icon 132889", skin .. ": the one picked, with its number")
	T.recent = { 136001 }
	K:Refresh()
	check(icons(K.list):find("132905,136001,133652", 1, true), skin .. ": one picked lately sits after the sheet's own and before BagSmith's tabs")
	T.recent = {}
	-- pick, without saving
	click(M, f.cells[3])
	check(K.selected.icon == 132905 and f.cells[3].picked and not f.cells[1].picked and f.pickText.text == "Icon 132905" and n.db.sheets[1].i == 132889, skin .. ": a click picks; nothing is saved yet")
	click(M, f.cancel)
	check(not f:IsShown() and n.db.sheets[1].i == 132889, skin .. ": Cancel closes and saves nothing")
	-- Use Icon saves and closes
	K:Open("Cloth", V); click(M, f.cells[3]); click(M, f.use)
	check(not f:IsShown() and n.db.sheets[1].i == 132905 and T.recent[1] == 132905, skin .. ": Use Icon saves it on the sheet and closes")
	-- Default: the tab's own icon, saved as no choice
	K:Open("Cloth", V)
	check(f.pickText.text == "Icon 132905" and K.byDefault == false, skin .. ": opened again, it shows what was chosen")
	click(M, f.default)
	check(K.selected.icon == 134400 and K.byDefault == true and f.pickText.text == "Icon 134400 (default)" and n.db.sheets[1].i == 132905, skin .. ": Default picks the tab's own icon, and says so")
	click(M, f.use)
	check(n.db.sheets[1].i == nil and T:For("Cloth", V) == 134400, skin .. ": and Use Icon then saves no choice at all")
	K:Open("All", V)
	check(f.sub.text == "All" and f.pickText.text == "Icon 133652 (default)" and K.byDefault == true, skin .. ": a tab on its own icon says (default)")
	check(icons(K.list):find("^133652,132889,132500,132905,134999,132686,") ~= nil, skin .. ": All's suggestions are from everything in the bags, the potion too: " .. icons(K.list))
	-- a double click picks and takes
	local dbl = f.cells[4]
	local want = dbl.entry.icon
	dbl:GetScript("OnDoubleClick")(dbl); M.runTimers()
	check(not f:IsShown() and n.db.tabIcons.All == want, skin .. ": a double click picks and uses: " .. tostring(want))
	T:Set("All", nil, V)

	-- By Kind: the game's item table, read a slice a frame
	K:Open("Cloth", V)
	click(M, f.modes[2])
	check(K.mode == "kind" and f.kindBtn:IsShown() and not f.edit:IsShown() and f.status.text:find("^Reading the game's items%.%.%. %d+%%$"), skin .. ": By Kind starts reading, and says how far: " .. tostring(f.status.text))
	settle(M, 40)
	local kinds = {}
	for _, k in ipairs(T.kinds) do kinds[#kinds + 1] = k.label .. "(" .. table.concat(k.icons, ",") .. ")" end
	check(table.concat(kinds, " ") == "Consumable: Potion(134999,134830) Weapon: Dagger(135641,135642,135643) Armor: Cloth(132500,132900) Trade Goods: Cloth(132889,132905) Quest(133333)", skin .. ": every kind with its icons, each icon once, in the game's order; one whose two names are the same says it once; an item with no sound icon adds nothing: " .. table.concat(kinds, " "))
	-- the kind that was showing while the rest was read stays open (the first slice held only daggers), and the grid is
	-- drawn again when the reading ends: the third dagger's icon came in a later slice
	check(K.kind and K.kind.label == "Weapon: Dagger" and f.kindBtn.label.text == "Weapon: Dagger" and icons(K.list) == "135641,135642,135643" and f.cells[3]:IsShown() and f.status.text == "3 icons", skin .. ": the kind on screen stays on screen when the reading ends, with all of its icons: " .. tostring(f.status.text))
	click(M, f.kindBtn)
	check(menu(n) == "Consumable: Potion (2) | Weapon: Dagger (3) | Armor: Cloth (2) | Trade Goods: Cloth (2) | Quest (1)", skin .. ": the kinds, each with how many icons: " .. menu(n))
	check(n.menuFrame.items.listRows == 20 and n.menuFrame.items[1].group == true and n.menuFrame.items[2].checked == true and not n.menuFrame.items[1].checked, skin .. ": a long list of kinds scrolls inside the menu, the open one marked")
	menuClick(n, M, "Armor: Cloth (2)")
	check(K.kind.label == "Armor: Cloth" and icons(K.list) == "132500,132900" and f.status.text == "2 icons" and f.kindBtn.label.text == "Armor: Cloth", skin .. ": a kind picked: its icons")

	-- Search
	click(M, f.modes[3])
	-- (by design since 2.0.0-beta3, Shweep on 2.0.0-beta2: "text cut off in the Classic look", and "Search: say where a
	-- link comes from, and how": the line under the box is reworded to fit, it read "A spell, an item you've had, a
	-- number, or a pasted name or link."; and the empty grid, which said nothing, now says how to find an icon)
	-- (by design since 2.0.0-beta4, Shweep on 2.0.0-beta3: "wowhead button at top is slightly confusing with instructions
	-- further down": the words are shorter and the button stands under them; they began "Copy the page's address from your browser, click the box above and paste it")
	local HOW = "Know its name? Type a spell, or an item you've had.\n\nFound it on Wowhead? Paste the page's address in the box above with Ctrl+V. An icon's number works too."
	check(K.mode == "search" and f.edit:IsShown() and not f.kindBtn:IsShown() and #K.list == 0 and f.hint.text == "A spell or item name, an icon's number, or a Wowhead link." and f.empty.text == HOW, skin .. ": Search: a box, and what can be typed in it")
	local function type_(text) f.edit:SetText(text); K:Typing(text); settle(M, 40) end
	type_("fire")
	check(icons(K.list) == "135812,135807" and names(K.list[1]) == "fireball" and names(K.list[2]) == "fire blast" and f.status.text == "2 icons", skin .. ": a word finds the spells with it in their names: " .. icons(K.list))
	type_("FROST nova")
	check(icons(K.list) == "135848", skin .. ": every word has to be in the name, in any case: " .. icons(K.list))
	type_("pyro")
	check(icons(K.list) == "135812" and names(K.list[1]) == "pyroblast", skin .. ": an icon is found by any of its spells' names")
	check(T.spellNames[135812] == "fireball\npyroblast" and T.spellNames[135999] == nil, skin .. ": a spell's name is kept once for its icon; a spell with no name or no icon is not kept")
	type_("silk")
	check(icons(K.list) == "132905" and names(K.list[1]) == "Silk Cloth", skin .. ": an item you carry is found by its name")
	type_("134400")
	check(icons(K.list) == "134400", skin .. ": an icon's number")
	type_("  inv_misc_questionmark ")
	check(icons(K.list) == "134400", skin .. ": an icon's file name")
	type_("Interface/Buttons/WHITE8X8")
	check(icons(K.list) == "130871", skin .. ": a path with its folder is taken as it is")
	type_("https://www.wowhead.com/forever/icon=132089/ability-ambush")
	check(icons(K.list) == "132089", skin .. ": a Wowhead link to an icon")
	type_("zzzz")
	check(#K.list == 0 and f.empty:IsShown() and f.empty.text == "Nothing found. Try another word, or paste an icon's number." and f.status.text == "0 icons", skin .. ": nothing found says so")
	type_("0")
	check(#K.list == 0, skin .. ": a number that is no icon finds nothing")
	type_("")
	-- (by design since 2.0.0-beta3, Shweep on 2.0.0-beta2: "Search: say where a link comes from, and how": a box
	-- emptied again shows the same words as a box never typed in; it showed nothing. Still no complaint.)
	check(#K.list == 0 and f.empty.text == HOW and not f.empty.text:find("Nothing found", 1, true), skin .. ": an empty box: an empty grid, and no complaint")

	-- a long page scrolled down, then another page: that one starts at its top
	for i = 1, 100 do T.spellIcons[#T.spellIcons + 1] = 210000 + i; T.spellNames[210000 + i] = "zap " .. i end
	type_("zap")
	K:Scroll(3)
	check(#K.list == 100 and K:MaxOffset() == 5 and K.offset == 3 and f.cells[1].entry.icon == 210028, skin .. ": a hundred found, scrolled three rows down")
	-- All Icons: the macro window's library, scrolled a row at a time
	click(M, f.modes[4])
	check(K.mode == "all" and #K.list == 230 and K.list[1].icon == 130001 and K.list[201].icon == 140001 and f.status.text == "230 icons" and f.hint.text == "Every icon the macro window offers.", skin .. ": All Icons: the macro icons, then the item icons, and nothing that isn't a number: " .. #K.list)
	check(K:MaxOffset() == 19 and K.offset == 0 and f.bar:IsShown() and f.cells[63]:IsShown() and f.cells[1].entry.icon == 130001, skin .. ": 26 rows of them, 7 in view from the top, with a bar for how far down")
	local wheel = f.grid:GetScript("OnMouseWheel")
	wheel(f.grid, -1); wheel(f.grid, -1)
	check(K.offset == 2 and f.cells[1].entry.icon == 130019, skin .. ": the wheel moves it a row at a time")
	K:Scroll(100)
	check(K.offset == 19 and f.cells[1].entry.icon == 130172 and f.cells[59]:IsShown() and not f.cells[60]:IsShown(), skin .. ": to the end and no further")
	K:Scroll(-100)
	check(K.offset == 0, skin .. ": and back to the top")
	click(M, f.modes[1])
	check(K.mode == "suggested" and K.offset == 0 and not f.bar:IsShown(), skin .. ": another page starts at its top")
	-- closed on another page and well down it, with words in the box: opened again it starts over
	click(M, f.modes[3]); f.edit:SetText("fire"); K:Typing("fire"); settle(M, 5)
	click(M, f.modes[4]); K:Scroll(5)
	f:Hide()
	check(T.onProgress == nil, skin .. ": closed, it stops listening for the reading")
	K:Open("All", V)
	check(K.mode == "suggested" and K.offset == 0 and K.query == "" and f.edit:GetText() == "" and f.sub.text == "All", skin .. ": opened again, for another tab: Suggested, at its top, the search box empty")
	f:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the newer client's icon provider is used when it is there
	local n, M = boot("modern", nil, { provider = true })
	local T = n.TabIcons
	_G.BS_providerReleased = nil
	local all = T:All()
	check(#all == 50 and all[1] == 150001 and all[50] == 150050 and _G.BS_providerReleased == true and T:All() == all, "All Icons reads the game's icon provider when it has one, lets it go, and reads it once")
	-- one that errors falls back to the macro lists
	local n2 = boot("modern", nil, { provider = "broken" })
	check(#n2.TabIcons:All() == 230 and (n2.errors or 0) == 0, "a provider that errors: the macro lists instead")
	_G.BS_providerReleased = nil
end
do
	-- a client without these functions: every page opens, empty where it has nothing to read, with no error
	local n, M = boot("modern", nil, { noSpells = true, noMacro = true, noPath = true })
	local V = open(n, M)
	local T, K = n.TabIcons, n.IconPicker
	C_Item.GetItemInfoInstant = nil
	K:Open("All", V)
	local f = K.frame
	click(M, f.modes[2])
	check(#K.list == 0 and #T.kinds == 0 and f.kindBtn.label.text == "Kinds of item" and f.status.text == "0 icons", "no item table to read: By Kind is empty at once, with nothing said to be reading: " .. tostring(f.status.text))
	click(M, f.kindBtn)
	check(menu(n) == "(closed)", "and its button opens no empty menu")
	click(M, f.modes[3]); f.edit:SetText("fire"); K:Typing("fire"); settle(M, 2)
	check(#K.list == 0 and f.empty.text == "Nothing found. Try another word, or paste an icon's number." and f.status.text == "0 icons", "no spell names: Search finds none, and doesn't wait for a reading that can't happen")
	K:Typing("inv_misc_questionmark"); settle(M, 10)
	check(#K.list == 0, "no way to look a file name up: a name finds nothing")
	K:Typing("134400"); settle(M, 10)
	check(icons(K.list) == "134400", "a number still works")
	click(M, f.modes[4])
	check(#K.list == 0 and f.status.text == "0 icons", "no macro library: All Icons is empty")
	check((n.errors or 0) == 0, "and none of it errors")
	-- functions that are there and error
	local n2, M2 = boot("modern", nil, { spellError = true, pathError = true, itemError = true })
	local T2 = n2.TabIcons
	local done, _, failed = T2:Spells()
	settle(M2, 5)
	local kinds, kdone, _, kfailed = T2:Kinds()
	-- (by design since 2.0.0-beta24, the beta23 re-audit's BS20-05 residual: a reading the game stops with an error is
	-- not whole: it says it failed, and is tried again when the player asks; until then it counted as done)
	check(done == false and failed == true and kdone == false and kfailed == true and #T2.spellIcons == 0 and #kinds == 0 and T2:Typed("inv_misc_questionmark") == nil and #T2:Search("fire") == 0, "a game function that errors stops its reading there, empty, and says it failed")
	check((n2.errors or 0) == 0, "with no error of BagSmith's")
end
do
	-- the readings themselves
	local n, M = boot("modern")
	local T = n.TabIcons
	local calls = 0
	local done, at = T:Spells(function() calls = calls + 1 end)
	check(done == false and at > 0 and at < 1 and calls == 0, "the spells are read over several frames: not done after the first, " .. tostring(at))
	T:Spells(function() calls = calls + 1 end)
	settle(M, 40)
	done, at = T:Spells()
	check(done == true and at == 1 and calls == 2 and #T.spellIcons == 4, "then done, and everyone who asked is told once: " .. calls .. " calls, " .. #T.spellIcons .. " icons")
	local later = 0
	T:Spells(function() later = later + 1 end)
	check(later == 1, "asked again once read: answered at once, with no second reading")
	-- a long search stops at its limit
	T.spellIcons, T.spellNames = {}, {}
	for i = 1, 700 do T.spellIcons[i] = 200000 + i; T.spellNames[200000 + i] = "bolt " .. i end
	local list = T:Search("bolt")
	check(#list == 600 and T.SEARCH_MAX == 600, "a search shows the first 600 it finds")
	-- what was typed: numbers and links
	check(T:Typed("12") == 12 and T:Typed(" 134400 ") == 134400 and T:Typed("icon=77/x") == 77 and T:Typed("") == nil and T:Typed(nil) == nil and T:Typed("-4") == nil and T:Typed("1.5") == nil and T:Typed("two words") == nil, "a number, a link's number, or nothing")
	-- names kept for one icon stop at a size
	local long = string.rep("x", 100)
	T.spellNames, T.spellIcons = {}, {}
	SPELLS[900] = { long .. "a", 139000 }; SPELLS[901] = { long .. "b", 139000 }; SPELLS[902] = { long .. "c", 139000 }; SPELLS[903] = { long .. "d", 139000 }
	local n2, M2 = boot("modern")
	local T2 = n2.TabIcons
	T2.GAP = 1000
	T2:Spells(); settle(M2, 80)
	local kept = T2.spellNames[139000] or ""
	local count = select(2, kept:gsub("[^\n]+", ""))
	check(count == 3 and T2.SPELL_NAMES_MAX == 240, "an icon's names stop being added to once they pass 240 characters: " .. count .. " kept")
	SPELLS[900], SPELLS[901], SPELLS[902], SPELLS[903] = nil, nil, nil, nil
	-- a frame's share is measured where the game has a stopwatch: slices until 6 ms are spent
	local n3, M3 = boot("modern")
	local T3 = n3.TabIcons
	local now = 0
	_G.debugprofilestop = function() now = now + 2; return now end   -- every look at the stopwatch: 2 ms later
	local _, kdone, kat = T3:Kinds()
	_G.debugprofilestop = nil
	check(T3.BUDGET == 6 and kdone == false and math.abs(kat - 60 / (60 + 60)) < 0.001, "with the game's stopwatch, a frame reads slices until 6 ms are spent: three here, 60 numbers: " .. tostring(kat))
	settle(M3, 40)
	check(select(2, T3:Kinds()) == true and #T3.kinds == 5, "and the reading ends the same")
	-- a stopwatch that errors is not used
	local n4, M4 = boot("modern")
	_G.debugprofilestop = function() error("no stopwatch today") end
	local _, d4, a4 = n4.TabIcons:Kinds()
	_G.debugprofilestop = nil
	check(d4 == false and math.abs(a4 - 20 / (11 + 60)) < 0.001 and (n4.errors or 0) == 0, "a stopwatch that errors: a slice a frame, as without one: " .. tostring(a4))
end

------------------------------------------------------------------------
-- 6. Settings > Style > Tabs
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin)
	local V = open(n, M)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	-- (by design since 2.0.0-beta3, Shweep: "yes open on General": Settings opens on General, the first page of its
	-- list again, so this goes to Style itself; in this beta Settings opened there)
	-- (by design since 2.0.0-beta18, Shweep: "moving the new settings for Tabs ... to the primary setting page for Tabs and put
	-- it at top of that page as the primary settings") Style has no Tabs card: Tab Type leads Settings > Tabs, on its
	-- plain card. What follows reads the row there; its pictures, line and choices are as they were.
	P:ShowPage("look"); M.runTimers()
	local order = {}
	for _, w in ipairs(shown(P, "more")) do order[#order + 1] = w.title end
	check(more(P, "Tabs") == nil and not row(P, "pick", "tabStyle") and table.concat(order, "|") == "Scale, Text Size & Font", skin .. ": Style has no Tabs card (its one card: " .. table.concat(order, "|") .. ")")
	P:ShowPage("sheets"); M.runTimers()
	check(P.page == "sheets" and row(P, "pick", "tabStyle") ~= nil and #shown(P, "more") == 0, skin .. ": Tab Type is on Settings > Tabs, on its plain card")
	local r = row(P, "pick", "tabStyle")
	local cards = {}
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() then cards[#cards + 1] = c.label.text .. (c.active and "*" or "") .. ":" .. tostring(c.drawn and c.drawn > 5) end end
	-- (by design since 2.0.0-beta4, Shweep: "rename Tabs Show to Tab Type (no S)")
	-- (by design since 2.0.0-beta16, Shweep, of a player's ask to hide the tabs: "yes a third skeleton": Tab Type has a third picture, No Tabs)
	-- (by design since 2.0.0-beta26: a fourth, Icons and Names; and its line said for four choices)
	check(r and r.text.text == "Tab Type" and table.concat(cards, "|") == "Names*:true|Icons and Names:true|Icons:true|No Tabs:true", skin .. ": Tab Type, its picture cards (two then, three since beta16, four since beta26), each with a drawing: " .. table.concat(cards, "|"))
	-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences, so the row shows this help with
	-- a line break where the space between its two sentences was)
	-- (by design since 2.0.0-beta15, Shweep: "and not point at it, but name shows in a tooltip on mouseover")
	check(r.help.text == "Right-click any tab to choose its icon.\nWith Icons alone, its name shows in a tooltip on mouseover." and not (r.extraBtn and r.extraBtn:IsShown()), skin .. ": its help line, and no button of Skin's on it")
	click(M, card(P, "tabStyle", "icons"))
	check(n.db.tabStyle == "icons" and card(P, "tabStyle", "icons").active and tab(V, "All").tabIconID == 133652 and tab(V, "All").label.text == "", skin .. ": Icons: saved, the card says so, and the open window's tabs change at once")   -- (by design since 2.0.0-beta10: sheets are called tabs, so the card Sheet Tabs is named Tabs)
	click(M, card(P, "tabStyle", "text"))
	check(n.db.tabStyle == "text" and card(P, "tabStyle", "text").active and tab(V, "All").label.text == "All", skin .. ": Names: back again")   -- (by design since 2.0.0-beta10: sheets are called tabs, so the card Sheet Tabs is named Tabs)
	-- found by search, from any page
	P:ShowPage("general"); M.runTimers()
	P:SetQuery("tab type"); M.runTimers()   -- (by design since 2.0.0-beta4: its new name; it was searched as "tabs show")
	check(row(P, "pick", "tabStyle") ~= nil, skin .. ": search finds Tab Type")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 7. Shweep's eight points on 2.0.0-beta1
------------------------------------------------------------------------
do
	-- the drawings: one scale both ways, so nothing is stretched (the Classic drawing's round piece was an oval)
	local n, M = boot("modern")
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	-- (by design since 2.0.0-beta3, Shweep: "yes open on General": Settings opens on General now; the Skin cards
	-- this block reads are on Style, so it goes there itself)
	P:ShowPage("look"); M.runTimers()
	local pics = P.PICTURES
	local count, inside = 0, true
	for key, values in pairs(pics) do
		for value, fn in pairs(values) do
			count = count + 1
			for _, r in ipairs(fn()) do if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120 or r[2] + r[4] > 56 then inside = false end end
		end
	end
	-- (by design since 2.0.0-beta3: three more drawings, Tab Position's; it was thirteen)
	-- (by design since 2.0.0-beta4: two more drawings, for tabs below or inside the window; it was sixteen)
	-- (by design since 2.0.0-beta5: eleven more drawings, for the Item Icons page: Rarity Borders' three, Icon Border
	-- Weight's two, and a special bag's empty and filled slots, three each; it was eighteen)
	-- (by design since 2.0.0-beta6: two more drawings, Gold Frame for Quest Items' two; it was twenty-nine)
	-- (by design since 2.0.0-beta7: seven more drawings, for the Sections pages: Open with Sections' three, Global
	-- Inventory's two and Reagent Bag's two; it was thirty-one)
	-- (by design since 2.0.0-beta8: two more drawings, Highlight Pinned Sections' two; it was thirty-eight)
	-- (by design since 2.0.0-beta16: forty-one with Tab Type's third, No Tabs; it was forty)
	-- (by design since 2.0.0-beta26: forty-two with Tab Type's fourth, Icons and Names; it was forty-one)
	-- (by design since 2.0.0-beta28: forty-four with Collapsible Tabs' two, Off and On; it was forty-two)
	-- (by design since 2.0.0-beta31: forty-six with Hide Tabs in Travel Mode's two, Off and On; it was forty-four)
	check(count == 60 and inside and pics.tabStyle and pics.tabStyle.text and pics.tabStyle.icons and pics.tabStyle.both, "sixty drawings (the two for tabs were new in this beta), every piece inside the 120 by 56 field")   -- (by design since 2.3.0-beta1: forty-nine with Dim Junk Look's three, Sepia, Grayscale and Black and White; it was forty-six)   -- (by design since 2.3.0-beta2: Dim Junk as four cards: Dim Junk's Off, Sepia, Grayscale and Black and White in place of Dim Junk Look's three)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: fifty-four with their four, Off and On each, for Quick Setup's Auto Size step)   -- (by design since 2.3.0-beta4: fifty-six with Unusable Items' two, Red Overlay and Off)   -- (by design since 2.5.0-beta28: Wrap Around's four)
	local spec = pics.skin.classic()
	local rounds, square, circle = 0, true, false
	for _, r in ipairs(spec) do if r[6] then rounds = rounds + 1; if r[3] ~= r[4] then square = false end; if r[5] == "circle" then circle = true end end end
	check(rounds == 3 and square and circle, "the Classic drawing's portrait is three round pieces, each as wide as it is tall: a ring, its middle, a dot")
	local c = card(P, "skin", "classic")
	local onCard, ratio, layered = 0, true, true
	local k
	for i = 1, c.drawn do
		local t, r = c.px[i], spec[i]
		if t.round then
			onCard = onCard + 1
			if math.abs(t:GetWidth() - t:GetHeight()) > 0.001 or t.texture ~= "Interface\\CharacterFrame\\TempPortraitAlphaMask" then ratio = false end
		elseif t.texture ~= "Interface\\Buttons\\WHITE8X8" then ratio = false end
		local kx, ky = t:GetWidth() / r[3], t:GetHeight() / r[4]
		k = k or kx
		if math.abs(kx - k) > 0.001 or math.abs(ky - k) > 0.001 then ratio = false end
		if (t.sublayer or 0) ~= (r[7] or 0) then layered = false end
	end
	check(c.drawn == #spec and onCard == 3 and ratio, "on its card every piece is drawn at one scale both ways (" .. tostring(k) .. "), and the round ones are round")
	check(layered and spec[#spec][7] == 6 and spec[1][7] == nil, "pieces that overlap are drawn in order: the frame under its strip and rows, the portrait on top")
	check(c.canvas:GetWidth() == 120 and c.canvas:GetHeight() == 56, "a card's room for its drawing is the field's own size, 120 by 56")
	-- on a card of another shape the drawing keeps its shape, at the smaller of the two scales, in the middle
	for _, room in ipairs({ { 90, 56, 0.75, 0, 7 }, { 120, 28, 0.5, 30, 0 }, { 240, 112, 2, 0, 0 }, { 300, 56, 1, 90, 0 } }) do
		local w, h, kk, ox, oy = room[1], room[2], room[3], room[4], room[5]
		local fake = { canvas = CreateFrame("Frame") }
		P.DrawPicture(fake, spec, w, h)
		local good = fake.drawn == #spec
		-- (by design since 2.0.0-beta3, Shweep: "I think classic skeleton needs to be toned down to fit better alongside the
		-- skeletons": the toned-down drawing has lines one unit thick, the open tab's outline, where the gold one had
		-- none under two. No piece is ever drawn thinner than a pixel (so in every drawing since beta1), so below full
		-- size those four lines stay 1 px thick and every other measure scales as before.)
		local held = 0
		for i, r in ipairs(spec) do
			local t = fake.px[i]
			if r[3] * kk < 1 or r[4] * kk < 1 then held = held + 1 end
			if math.abs(t:GetWidth() - math.max(1, r[3] * kk)) > 0.001 or math.abs(t:GetHeight() - math.max(1, r[4] * kk)) > 0.001 then good = false end
			if math.abs(t.points[1][4] - (ox + r[1] * kk)) > 0.001 or math.abs(-t.points[1][5] - (oy + r[2] * kk)) > 0.001 then good = false end
			if t.round and math.abs(t:GetWidth() - t:GetHeight()) > 0.001 then good = false end
		end
		check(good and held == (kk < 1 and 4 or 0), ("in %d by %d of room: one scale, %s, both ways, the drawing in the middle, the round pieces round"):format(w, h, tostring(kk)))
	end
end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	-- (by design since 2.0.0-beta3, Shweep: "yes open on General": Settings opens on General now; these points are
	-- about Style, so this goes there itself)
	P:ShowPage("look"); M.runTimers()
	local f = P.frame
	-- Reload Interface: at the right end of Skin's help line
	local s = row(P, "pick", "skin")
	local e = s.extraBtn
	check(e and e:IsShown() and e.label.text == "Reload Interface" and e.points[1][1] == "TOPRIGHT" and e.points[1][2] == s and e.points[1][3] == "TOPRIGHT" and e.points[1][4] == 0, skin .. ": Reload Interface is at the right end of the Skin row")
	local helpTop = -(s.help.points[1][5] or s.help.points[1][3])
	check(math.abs(-e.points[1][5] - helpTop) <= 6 and s.help.text == "If anything looks off after switching skins, reload the interface.", skin .. ": on the line that says when to use it")
	local plainRow = row(P, "pick", "iconLayout")
	check(s.help.width == plainRow.help.width - e:GetWidth() - 10 and e:GetWidth() >= 44, skin .. ": and that line stops 10 px short of the button: " .. tostring(s.help.width) .. " wide, where a row without one has " .. tostring(plainRow.help.width))
	check(#shown(P, "btn") == 0, skin .. ": it has no row of its own any more")
	local reloaded = 0
	_G.ReloadUI = function() reloaded = reloaded + 1 end
	click(M, e)
	check(reloaded == 1, skin .. ": it reloads the interface")
	P:SetQuery("reload interface"); M.runTimers()
	check(row(P, "pick", "skin") ~= nil, skin .. ": search for it finds the Skin row")
	P:SetQuery(""); M.runTimers()
	-- Icons View Layout
	local l = row(P, "pick", "iconLayout")
	local cardsOf = {}
	for _, c in ipairs(l and l.cards or {}) do if c:IsShown() then cardsOf[#cardsOf + 1] = c.value .. "=" .. c.label.text .. (c.active and "*" or "") end end
	check(l and l.text.text == "Icons View Layout" and table.concat(cardsOf, "|") == "full=Full Width*|split=Split View|compact=Compact View", skin .. ": Icon Layout reads Icons View Layout; its three choices are as they were: " .. table.concat(cardsOf, "|"))
	P:SetQuery("icons view layout"); M.runTimers()
	check(row(P, "pick", "iconLayout") ~= nil, skin .. ": and search finds it by its name")
	P:SetQuery(""); M.runTimers()
	-- one More card open at a time
	-- (by design since 2.0.0-beta18: Style has one More card left, Scale, Text Size & Font (Shweep's notes of 1 Dec moved the
	-- others to the pages they belong to), so the cards are tried where several are: Windows' five, and Item Icons' for
	-- another page. What is tried is as it was.)
	check(opened(P) == "", skin .. ": Style opens with its More card folded")
	click(M, more(P, "Scale, Text Size & Font"))
	check(opened(P) == "Scale, Text Size & Font", skin .. ": opened")
	P:ShowPage("window"); M.runTimers()
	check(opened(P) == "", skin .. ": Windows opens with every More card folded")
	click(M, more(P, "Width & Height"))
	check(opened(P) == "Width & Height", skin .. ": one opened")
	click(M, more(P, "Opacity, Fading & Combat"))
	check(opened(P) == "Opacity, Fading & Combat" and not row(P, "step", "maxW") and row(P, "step", "bgOpacity") ~= nil, skin .. ": opening another folds the one open before it: " .. opened(P))
	click(M, more(P, "Currency Drawer"))
	check(opened(P) == "Currency Drawer", skin .. ": and again: " .. opened(P))
	click(M, more(P, "Currency Drawer"))
	check(opened(P) == "", skin .. ": a click on the open one folds it")
	-- a page's open card is its own: another page's stays as it was left
	click(M, more(P, "Individual Bag Windows"))
	-- (by design since 2.3.0-beta4: Item Icons folds nothing now, its cards having become two pages under it, so the
	-- other page tried is General, with three More cards)
	P:ShowPage("general"); M.runTimers()
	click(M, more(P, "Tooltips"))
	check(opened(P) == "Tooltips", skin .. ": General: one opened there")
	click(M, more(P, "Notices"))
	check(opened(P) == "Notices", skin .. ": and one at a time there too")
	P:ShowPage("window"); M.runTimers()
	check(opened(P) == "Individual Bag Windows", skin .. ": Windows' open card is still open on coming back")
	P:ShowPage("look"); M.runTimers()
	check(opened(P) == "Scale, Text Size & Font", skin .. ": and Style's")
	-- a link to a setting inside a folded card opens that card, and folds the other
	P:Open("window", "Currency Drawer"); M.runTimers()
	check(opened(P) == "Currency Drawer" and row(P, "pick", "side") ~= nil, skin .. ": going to a heading inside a folded card opens it and folds the one that was open: " .. opened(P))
	click(M, more(P, "Currency Drawer"))
	-- the list: silver headings, in both looks; 4 px above Quick Setup
	local heads, silver = 0, true
	for _, b in ipairs(P.navRows) do
		if b.group then
			heads = heads + 1
			local c = b.text.textColor
			if not (c and c[1] == 0.78 and c[2] == 0.80 and c[3] == 0.84 and c[4] == 1) then silver = false end
		end
	end
	check(heads == 4 and silver and P.GROUP_COLOR[1] == 0.78, skin .. ": Look, Organize, Helpers and System are silver")
	local pageColor = P.navButtons[2].text.textColor
	check(not (pageColor[1] == 0.78 and pageColor[2] == 0.80 and pageColor[3] == 0.84), skin .. ": which the pages under them are not")
	n:Set("skin", skin == "modern" and "classic" or "modern"); settle(M)
	silver = true
	for _, b in ipairs(P.navRows) do if b.group then local c = b.text.textColor; if not (c[1] == 0.78 and c[2] == 0.80 and c[3] == 0.84) then silver = false end end end
	check(silver, skin .. ": and stay silver when the look changes")
	n:Set("skin", skin); settle(M)
	local q = f.quick
	check(q.points[1][1] == "TOPLEFT" and (q.points[1][3] == -4 or q.points[1][5] == -4), skin .. ": Quick Setup has 4 px above it")
	local firstY
	for _, b in ipairs(P.navRows) do if b:IsShown() then local y = -(b.points[1][3] or b.points[1][5]); if not firstY or y < firstY then firstY = y end end end
	check(firstY == 36, skin .. ": and the list starts 36 down, as far under the button as before")
	-- Contributors: the name in a color of its own, nothing before it
	P:ShowPage("about"); M.runTimers()
	local a = P.pools.about and P.pools.about[1]
	local line = a and a.contribs[1] and a.contribs[1].text or ""
	-- (by design since 2.0.0-beta3, Shweep: "can we shorten the contrib line for Jeor and keep it simple")
	check(line == "|cff8cc8ffJeor|r: thank you for the code you've contributed." and P.NAME_COLOR == "|cff8cc8ff", skin .. ": Jeor's name in soft blue, and no hyphen before it")
	check(not line:find("^%-") and not line:find("\226\128\148", 1, true) and not line:find("\226\128\147", 1, true), skin .. ": no dash of any kind in it")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 8. The version, the file list, the changelog
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check(toc:find("\n## Version: 2%.0%.0") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%.")), "the TOC version is 2.0.0's (the exact one is pinned in tests/run.lua)")
	local corners, tabIcons, settings = toc:find("\nCore\\Corners.lua\n", 1, true), toc:find("\nCore\\TabIcons.lua\n", 1, true), toc:find("\nCore\\Settings.lua\n", 1, true)
	local popups, picker, view = toc:find("\nFrames\\Popups.lua\n", 1, true), toc:find("\nFrames\\IconPicker.lua\n", 1, true), toc:find("\nFrames\\View.lua\n", 1, true)
	check(tabIcons and picker and settings and settings < tabIcons and corners < tabIcons and tabIcons < picker and popups < picker, "the two new files are loaded, the icons before the window that chooses them")
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 1.12.3 was published, 30 Nov: its section follows 2.0.0's; this read up to 1.12.2's heading, and before that 1.12.1's)   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = top:gsub("\n  ", " ")
	-- (by design since 2.0.0-beta3: the card is named Sheet Tabs, an icon fills its tab and is no longer small, an icon
	-- can also be chosen from the Sheets pages, and the link the chooser reads is said to be a Wowhead link)
	-- (by design since 2.0.0-beta4: the row is named Tab Type, and the entry says "set Tab Type to Icons"; it said "choose Icons")
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the changelog's two entries say "Settings > Style >
	-- Tabs" and "Settings > Tabs > Bag Tabs or Bank Tabs"; they said "Settings > Style > Sheet Tabs" and "Settings >
	-- Sheets > Bag Sheets or Bank Sheets")
	-- (by design since 2.0.0-beta15, Shweep: "for new players, have icon tabs on left be the default", and of the
	-- name, "shows in a tooltip on mouseover": the entry says who starts with what; it said "Point at a tab to see its
	-- name. Tabs show names until you choose otherwise.")
-- (by design since 2.0.0-beta18: the tab rows are on Settings > Tabs, so the entry says "in Settings > Tabs"; it said
-- "in Settings > Style > Tabs")
-- (by design since 2.0.0-beta26: Tab Type has Icons and Names, and the entry says "Icons and Names shows both.")
	check(flat:find("\n- Icons on your tabs: in Settings > Tabs, set Tab Type to Icons and each tab shows an icon in place of its name, with its name in a tooltip on mouseover. Icons and Names shows both. A new install starts with icon tabs on the left. If you are updating, your tabs stay as they were until you choose otherwise.\n", 1, true), "New: icons on your tabs")
	check(flat:find("\n- Right-click any tab to choose its icon, or click its icon in Settings > Tabs > Bag Tabs or Bank Tabs. The chooser suggests icons from the items on that tab, lets you browse by kind of item, searches by the name of an item or spell, and lists every icon the game offers for macros. You can also type an icon's number or paste a Wowhead link.\n", 1, true), "New: the chooser")
	check(flat:find("\n- Icon Layout is named Icons View Layout, since it changes Icons view only.\n", 1, true) and flat:find("\n- Reload Interface sits beside the Skin choice it belongs to.\n", 1, true), "Changed: the new name, and Reload Interface's place")
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 120 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no long line and no dashes")
	-- nothing a player reads in the two new files has a dash either
	local src = slurp("BagSmith/Core/TabIcons.lua") .. slurp("BagSmith/Frames/IconPicker.lua")
	check(not src:find("\226\128\148") and not src:find("\226\128\147"), "and none in the two new files")
end
