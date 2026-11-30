-- ======== 2.0.0-beta3: the icon chooser (what Shweep found in the game on 2.0.0-beta2) ========
-- The chooser was new in beta2 and had only been driven by the mock. In the game he found five things, and this set
-- holds what he approved for each:
--   1. The kinds menu opened underneath the chooser: the chooser sat on the menu's own layer. It is on DIALOG now,
--      like Settings, with the menu's click-catcher and the menu on the two layers above it.
--   2. The line under the pages was cut off in the Classic look. Every page's line is one line of the window's full
--      inner width and 60 characters at most; the count keeps its own row, right-aligned, and says nothing on a Search
--      page with an empty box, where the line has the row to itself.
--   3. In Classic the window's own close button and the tab's name showed from under the game's title bar. Both are
--      put away there, and the bar reads "Choose an Icon: <tab>". Modern is unchanged.
--   4. 27,714 icons and a bar that could not be dragged. The bar has a thumb to drag and a track to click, and the
--      wheel moves a page with Shift held.
--   5. Search did not say where a link comes from. A link to an item's or a spell's page gives that item's or spell's
--      icon; an empty Search page says how; a Wowhead Icons button hands over the address to copy.
-- The mock draws no layers, measures no font and has no pointer: what is checked here is what BagSmith asks of the
-- game (which layer, which width, which text, which arithmetic), not how it looks or feels. The game's functions the
-- chooser reads (C_Spell, GetSpellTexture, C_Item.GetItemIconByID, GetItemInfoInstant, GetMacroIcons,
-- GetFileIDFromPath) are not in the mock: client() below says which of them a client has, and can be called again to
-- take one away or make it fail.

local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end

-- spells: id = { name, icon }; items the game knows that nobody carries: id = { type, subtype, icon, class, subclass }
local SPELLS = { [5] = { "Fireball", 135812 }, [9] = { "Frostbolt", 135846 }, [12] = { "Fire Blast", 135807 }, [31] = { "Frost Nova", 135848 }, [45] = { "Nameless Icon", "not an icon" } }
local ITEMS = { [3] = { "Weapon", "Dagger", 135641, 2, 15 }, [60] = { "Armor", "Cloth", 132900, 4, 1 }, [95] = { "Key", "Key", "x", 13, 0 } }
local CARRIED = { [25] = 132889, [40] = 132500, [77] = 132905, [50] = 134999 }   -- the icons of the four in the bags
-- Each of the game's ways to an icon answers with a number of its own, so a check can tell which one was asked:
--   C_Item.GetItemIconByID 500000 + the item, GetItemInfoInstant the item's own icon (above), the older global
--   GetItemInfoInstant 700000 + the item; C_Spell.GetSpellTexture the spell's own icon, the older global 600000 + it.
-- (by design since 2.0.0-beta4, Shweep on 2.0.0-beta3: "wowhead button at top is slightly confusing with instructions
-- further down": the words are shorter and the button stands under them; they began "Copy the page's address from your browser, click the box above and paste it")
local HOW = "Know its name? Type a spell, or an item you've had.\n\nFound it on Wowhead? Paste the page's address in the box above with Ctrl+V. An icon's number works too."
local LINES = {
	suggested = "This tab's items, your recent picks and BagSmith's own tabs.",
	kind = "Every item icon in the game, by kind of item.",
	search = "A spell or item name, an icon's number, or a Wowhead link.",
	all = "Every icon the macro window offers.",
}
local LAYERS = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }

local function client(M, o)
	o = o or {}
	_G.C_Spell = (not o.noSpells) and {
		GetSpellName = function(id) local s = SPELLS[id]; return s and s[1] end,
		GetSpellTexture = (not o.noSpellTexture) and function(id) if o.spellTextureError then error("no spell icons today") end local s = SPELLS[id]; return s and s[2] end or nil,
	} or nil
	_G.GetSpellTexture = o.oldSpellTexture and function(id)
		if o.oldSpellTexture == "error" then error("no old spell icons today") end
		if o.oldSpellTexture == "name" then return "Interface\\Icons\\some_spell_icon" end   -- (a file's name, not its number)
		return SPELLS[id] and (600000 + id) or nil
	end or nil
	_G.GetMacroIcons = (not o.noMacro) and function(t) for i = 1, 200 do t[#t + 1] = 130000 + i end end or nil
	_G.GetMacroItemIcons = (not o.noMacro) and function(t) for i = 1, 30 do t[#t + 1] = 140000 + i end end or nil
	_G.GetFileIDFromPath = (not o.noPath) and function(p)
		if o.pathError then error("no paths today") end
		if p:lower() == "interface\\icons\\inv_misc_questionmark" then return 134400 end
		return 0
	end or nil
	_G.IconDataProviderMixin, _G.CreateAndInitFromMixin, _G.IconDataProviderExtraType = nil, nil, nil
	-- the game's item table: what is carried, with its own icon, and the rest of ITEMS
	M.realInstant = M.realInstant or C_Item.GetItemInfoInstant
	local real = M.realInstant
	C_Item.GetItemInfoInstant = (not o.noInstant) and function(id)
		if o.instantError then error("no items today") end
		local a, b, c, d, e, f, g = real(id)
		if a then return a, b, c, d, CARRIED[id] or e, f, g end
		local x = ITEMS[id]
		if x then return id, x[1], x[2], "", x[3], x[4], x[5] end
	end or nil
	C_Item.GetItemIconByID = (not o.noItemIcon) and function(id)
		if o.itemIconError then error("no item icons today") end
		if o.itemIconJunk then return "inv_misc_bag_08" end
		return (ITEMS[id] or CARRIED[id]) and (500000 + id) or nil
	end or nil
	_G.GetItemInfoInstant = o.oldInstant and function(id)
		if o.oldInstant == "error" then error("no old items today") end
		local x = ITEMS[id]
		if x then return id, x[1], x[2], "", 700000 + id, x[4], x[5] end
	end or nil
end
local function boot(skin, profile, o)
	package.loaded.mock = nil
	local M = require("mock")
	-- The mock keeps no note of whether a text wraps (its SetWordWrap does nothing). This set's own smallest recording,
	-- on every text made from here on: the last thing the text was told.
	local makeText = M.fs
	M.fs = function() local s = makeText(); s.SetWordWrap = function(self, on) self.wraps = on and true or false end; return s end
	_G.IsShiftKeyDown = function() return false end
	client(M, o)
	M.put(0, 1, { id = 25, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13, type = "Trade Goods", sub = "Cloth" })
	M.put(0, 2, { id = 40, name = "Old Belt", q = 1, class = 4, subclass = 1, price = 5, equip = "INVTYPE_WAIST", type = "Armor", sub = "Cloth" })
	M.put(0, 3, { id = 77, name = "Silk Cloth", q = 1, count = 3, class = 7, subclass = 5, price = 40, type = "Trade Goods", sub = "Cloth" })
	M.put(0, 4, { id = 50, name = "Minor Potion", q = 1, count = 2, class = 0, subclass = 1, price = 20, type = "Consumable", sub = "Potion" })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.1" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	-- the game's tables here are small: a pass still takes several frames (the mock has no stopwatch: one slice a frame)
	n.TabIcons.SLICE, n.TabIcons.GAP, n.TabIcons.NO_CLOCK_SLICES = 20, 60, 1
	return n, M
end
local function open(n, M)
	ToggleAllBags(); M.runTimers(); M.runTimers()
	for _, r in ipairs(n.items) do if CARRIED[r.itemID] then r.icon = CARRIED[r.itemID] end end
	return n.Window.main
end
local function settle(M, times) for _ = 1, times or 3 do M.runTimers() end end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
local function icons(list) local t = {}; for _, e in ipairs(list or {}) do t[#t + 1] = tostring(e.icon) end; return table.concat(t, ",") end
local function menu(n) local t = {}; if not n.menuFrame or not n.menuFrame:IsShown() then return "(closed)" end; for _, r in ipairs(n.menuFrame.rows) do if r:IsShown() and r.text.text and r.text.text ~= "" then t[#t + 1] = r.text.text end end; return table.concat(t, " | ") end
local function near(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.001 end
local function page(K, name) for _, b in ipairs(K.frame.modes) do if b.mode == name then return b end end end
local SHEETS = { sheets = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } } }

------------------------------------------------------------------------
-- 1. The layer: the kinds menu opens over the chooser
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, SHEETS)
	local V = open(n, M)
	local K = n.IconPicker
	K:Open("Cloth", V)
	local f = K.frame
	check(f:GetFrameStrata() == "DIALOG", skin .. ": the chooser is on DIALOG: " .. tostring(f:GetFrameStrata()))
	n.SettingsPanel:Show(); M.runTimers()
	check(n.SettingsPanel.frame:GetFrameStrata() == f:GetFrameStrata(), skin .. ": the layer Settings is on, the other BagSmith window that opens menus")
	n.SettingsPanel.frame:Hide()
	-- By Kind, and its menu
	click(M, page(K, "kind")); settle(M, 40)
	click(M, f.kindBtn)
	local m = n.menuFrame
	check(m and m:IsShown() and menu(n):find("Weapon: Dagger (1)", 1, true) and m.owner == f.kindBtn, skin .. ": By Kind's button opens the menu of kinds: " .. menu(n))
	check(m:GetFrameStrata() == "FULLSCREEN_DIALOG" and m.catcher:GetFrameStrata() == "FULLSCREEN", skin .. ": the menu is on FULLSCREEN_DIALOG and its click-catcher on FULLSCREEN")
	check(LAYERS[m.catcher:GetFrameStrata()] == LAYERS[f:GetFrameStrata()] + 1 and LAYERS[m:GetFrameStrata()] == LAYERS[f:GetFrameStrata()] + 2,
		skin .. ": which are the two layers above the chooser's, in that order: the catcher over the chooser, the menu over both")
	check(f:GetFrameStrata() ~= m:GetFrameStrata(), skin .. ": the chooser no longer shares the menu's layer (it covered the menu there)")
	-- a click anywhere else lands on the catcher: the menu goes, the chooser stays
	m.catcher:GetScript("OnClick")(m.catcher)
	check(not m:IsShown() and f:IsShown() and K.mode == "kind", skin .. ": a click outside the menu closes the menu and leaves the chooser as it was")
	-- nothing moves it afterwards: opened again, another tab, the other look
	f:Hide(); K:Open("All", V)
	n:Set("skin", skin == "modern" and "classic" or "modern"); settle(M)
	check(f:GetFrameStrata() == "DIALOG", skin .. ": opened again and in the other look, still DIALOG")
	-- the box a link is copied from opens over the chooser
	click(M, page(K, "search")); click(M, f.wowhead)
	check(_G.BagSmithLink and _G.BagSmithLink:IsShown() and LAYERS[_G.BagSmithLink:GetFrameStrata()] > LAYERS[f:GetFrameStrata()], skin .. ": the copy-a-link box is on a layer above the chooser")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. The line under the pages, and the count
------------------------------------------------------------------------
do
	-- the words themselves, before any window
	local n = boot("modern")
	local K = n.IconPicker
	local count, long, same = 0, {}, true
	for key, text in pairs(K.HINT) do
		count = count + 1
		if #text > 60 then long[#long + 1] = key .. " (" .. #text .. ")" end
		if text ~= LINES[key] then same = false end
	end
	check(count == 4 and same, "the four lines, as he approved them: Suggested, By Kind (kept, not shown), Search, All Icons")
	check(#long == 0, "every line is 60 characters or fewer (the Classic look's font is the wider one): " .. table.concat(long, ", "))
	check(#K.HINT.suggested == 60 and #K.HINT.kind == 45 and #K.HINT.search == 58 and #K.HINT.all == 35, "their lengths: 60, 45, 58 and 35")
	local dash = false
	for _, text in pairs({ K.HINT.suggested, K.HINT.kind, K.HINT.search, K.HINT.all, K.SEARCH_HOW, K.WOWHEAD.label, K.WOWHEAD.tip }) do
		if text:find("\226\128\148", 1, true) or text:find("\226\128\147", 1, true) then dash = true end
	end
	check(not dash, "and no dash of either kind in any of the chooser's new words")
	check((n.errors or 0) == 0, "no errors")
end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, SHEETS)
	local V = open(n, M)
	local K = n.IconPicker
	K:Open("Cloth", V)
	local f = K.frame
	local inner = f:GetWidth() - 36
	check(f:GetWidth() == 428 and inner == 392, skin .. ": the window is 428 wide, 392 inside its two 18 px margins")
	local function type_(text) f.edit:SetText(text); K:Typing(text); settle(M, 40) end
	local function line() return tostring(f.hint.text) .. " @" .. tostring(f.hint.points[1][3]) .. " w" .. tostring(f.hint.width) .. " wraps=" .. tostring(f.hint.wraps) end
	-- Suggested: its line on its own row, the count on the row under it
	check(line() == LINES.suggested .. " @-74 w392 wraps=false", skin .. ": Suggested's line: full width, one line: " .. line())
	check(f.status.text == "12 icons" and f.status.points[1][1] == "TOPRIGHT" and f.status.points[1][2] == -18 and f.status.points[1][3] == -98 and f.status.justifyH == "RIGHT" and f.status.width == inner,
		skin .. ": the count keeps its own row, right-aligned: " .. tostring(f.status.text))
	check(f.hint.points[1][1] == "TOPLEFT" and f.hint.points[1][2] == 18 and #f.hint.points == 1, skin .. ": the line starts at the left margin")
	-- By Kind: its row holds the kinds button; the line is kept but not shown
	click(M, page(K, "kind")); settle(M, 40)
	check(f.hint.text == "" and f.hint.width == inner and f.hint.wraps == false and K.HINT.kind == LINES.kind and f.kindBtn:IsShown(), skin .. ": By Kind shows its button, not its line")
	check(f.status.text == "1 icon", skin .. ": and its count: " .. tostring(f.status.text))
	-- All Icons
	click(M, page(K, "all"))
	check(line() == LINES.all .. " @-74 w392 wraps=false" and f.status.text == "230 icons", skin .. ": All Icons' line: " .. line())
	-- Search with an empty box: the line has the count's row to itself
	click(M, page(K, "search"))
	check(line() == LINES.search .. " @-98 w392 wraps=false", skin .. ": Search's line sits under the box, full width, one line: " .. line())
	check(f.status.text == "", skin .. ": and with nothing typed there is no count at all: '" .. tostring(f.status.text) .. "'")
	-- something typed: the count is back and the line steps aside
	type_("fire")
	check(f.status.text == "2 icons" and f.hint.text == "" and f.hint.width == inner, skin .. ": something typed: the count is back, and the line has stepped aside: " .. tostring(f.status.text))
	type_("zzzz")
	check(f.status.text == "0 icons" and f.hint.text == "", skin .. ": nothing found is still counted: 0 icons")
	type_("   ")
	check(f.status.text == "" and f.hint.text == LINES.search, skin .. ": only spaces in the box is an empty box")
	type_("fire"); type_("")
	check(f.status.text == "" and f.hint.text == LINES.search, skin .. ": emptied again: the line back, the count gone")
	-- one of the two at a time, whatever page was left: Suggested shows both again, each on its own row
	click(M, page(K, "suggested"))
	check(f.status.text == "12 icons" and f.hint.text == LINES.suggested, skin .. ": back on Suggested: both, each on its own row")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- while the spells are still being read: typed, the row says how far; emptied, it says nothing (the reading's own
	-- progress line must not come back into an empty box's row)
	local n, M = boot("modern", SHEETS)
	local V = open(n, M)
	local T, K = n.TabIcons, n.IconPicker
	K:Open("All", V)
	local f = K.frame
	click(M, page(K, "search"))
	check(f.status.text == "" and T.onProgress ~= nil, "Search opened: no count")
	f.edit:SetText("fire"); K:Typing("fire"); M.runTimers()
	check(f.status.text:find("^Reading the game's spells%.%.%. %d+%%$") ~= nil and select(1, T:Spells()) == false, "typed while the spells are being read: the row says how far: " .. tostring(f.status.text))
	f.edit:SetText(""); K:Typing("")
	T.onProgress()
	check(f.status.text == "", "emptied while they are still being read: the reading's progress says nothing there: '" .. tostring(f.status.text) .. "'")
	M.runTimers(); M.runTimers()
	check(f.status.text == "" and f.hint.text == LINES.search and select(1, T:Spells()) == false, "and frames later, still reading, still nothing")
	settle(M, 40)
	check(select(1, T:Spells()) == true and f.status.text == "", "nor when the reading ends")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Classic: the game's title bar names the tab; the window's own close button and tab name step aside
------------------------------------------------------------------------
do
	local n = boot("modern")
	check(n.IconPicker:BarTitle() == "Choose an Icon", "before it has been opened for any tab, the bar's title is the window's alone")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- Modern: exactly as it was
	local n, M = boot("modern", SHEETS)
	local V = open(n, M)
	local K = n.IconPicker
	M.faithfulVisibility = true   -- the game's rule: showing a window that is already showing runs nothing
	K:Open("TradeGoods", V)
	local f = K.frame
	check(f.title.text == "Choose an Icon" and f.title:IsShown() and f.sub.text == "Trade Goods" and f.sub:IsShown() and f.close:IsShown(), "Modern: Choose an Icon, the tab's name beside it, and the window's own close button")
	check(f.sub.points[1][1] == "LEFT" and f.sub.points[1][2] == f.title and f.sub.points[1][3] == "RIGHT", "Modern: the name hangs from the title's right end, as before")
	check(f.classicState == nil, "Modern: nothing of the game's frame is made")
	f.close:GetScript("OnClick")(f.close)
	check(not f:IsShown(), "Modern: its close button closes it")
	-- switched to Classic while open
	K:Open("Cloth", V)
	n:Set("skin", "classic"); settle(M)
	local st = f.classicState
	check(st and st.on and st.title.text == "Choose an Icon: Cloth", "switched to Classic while open: the game's bar reads Choose an Icon: Cloth: " .. tostring(st and st.title.text))
	check(not f.title:IsShown() and not f.sub:IsShown() and not f.close:IsShown() and st.close and st.close:IsShown(), "and the window's own title, tab name and close button are put away for the game's")
	-- and back
	n:Set("skin", "modern"); settle(M)
	check(f.title:IsShown() and f.title.text == "Choose an Icon" and f.sub:IsShown() and f.sub.text == "Cloth" and f.close:IsShown() and not st.close:IsShown() and not st.chrome:IsShown() and not st.on,
		"back to Modern while open: its own three are back, and the game's frame and close button are put away")
	check((n.errors or 0) == 0, "no errors")
end
do
	local n, M = boot("classic", SHEETS)
	local V = open(n, M)
	local K = n.IconPicker
	M.faithfulVisibility = true
	K:Open("All", V)
	local f = K.frame
	local st = f.classicState
	check(st and st.on and st.chrome:IsShown() and st.title.text == "Choose an Icon: All", "Classic: the game's title bar reads Choose an Icon: All: " .. tostring(st and st.title and st.title.text))
	check(not f.close:IsShown() and not f.sub:IsShown() and not f.title:IsShown(), "Classic: the window's own close button, the tab's name and its title are put away (they showed from under the bar)")
	check(st.close and st.close:IsShown(), "Classic: the game's close button is the only one")
	check(f.sub.text == "All" and f.title.text == "Choose an Icon", "Classic: what Modern shows is still kept, for a change of look")
	-- opened for another tab while it is already showing: nothing shows anew, and the bar still follows
	local shows = 0
	f:HookScript("OnShow", function() shows = shows + 1 end)
	K:Open("TradeGoods", V)
	check(shows == 0 and f:IsShown(), "opened for another tab while already open: the window does not show anew")
	check(st.title.text == "Choose an Icon: Trade Goods", "and the bar still names the new tab, by its name as it reads on the tab: " .. tostring(st.title.text))
	check(not f.close:IsShown() and not f.sub:IsShown(), "with nothing brought back from under the bar")
	-- a sheet of the player's own, by its own name
	K:Open("Cloth", V)
	check(st.title.text == "Choose an Icon: Cloth", "a sheet of your own, by its name: " .. tostring(st.title.text))
	-- closed with the game's button, and opened again
	st.close:GetScript("OnClick")(st.close)
	check(not f:IsShown(), "the game's close button closes the chooser")
	K:Open("Gear", V)
	check(shows == 1 and st.title.text == "Choose an Icon: Gear" and not f.close:IsShown() and not f.sub:IsShown(), "closed and opened again for another tab: " .. tostring(st.title.text))
	local dash = st.title.text:find("\226\128\148", 1, true) or st.title.text:find("\226\128\147", 1, true)
	check(not dash, "no dash in the bar's title")
	-- every page drawn again leaves them put away
	for _, b in ipairs(f.modes) do click(M, b) end
	check(not f.close:IsShown() and not f.sub:IsShown() and not f.title:IsShown(), "and they stay put away on every page")
	-- switched to Modern while open, and back
	n:Set("skin", "modern"); settle(M)
	check(f.title:IsShown() and f.title.text == "Choose an Icon" and f.sub:IsShown() and f.sub.text == "Gear" and f.close:IsShown() and not st.close:IsShown() and not st.chrome:IsShown(),
		"switched to Modern while open: Choose an Icon, Gear beside it, its own close button, and no bar")
	K:Open("Junk", V)
	n:Set("skin", "classic"); settle(M)
	check(st.on and st.title.text == "Choose an Icon: Junk" and not f.title:IsShown() and not f.sub:IsShown() and not f.close:IsShown() and st.close:IsShown(), "and Classic again: the bar names the tab opened meanwhile: " .. tostring(st.title.text))
	-- the new button wears the look's buttons like the rest
	check(f.wowhead.classicOn == true and f.use.classicOn == true, "Classic: Wowhead Icons wears the game's button, as Use Icon does")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. The bar: a thumb to drag, a track to click, and Shift with the wheel
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, SHEETS)
	local V = open(n, M)
	local T, K = n.TabIcons, n.IconPicker
	K:Open("All", V)
	local f = K.frame
	local pointer = 500
	_G.GetCursorPosition = function() return 640, pointer end
	local function onThumb(script, ...) return f.thumb:GetScript(script)(f.thumb, ...) end
	local function first() return f.cells[1].entry and f.cells[1].entry.icon end
	local function thumbY() return -(f.thumb.points[1][5] or 0) end
	-- a page that fits has no bar
	check(not f.track:IsShown() and not f.bar:IsShown() and K:MaxOffset() == 0 and K:OffsetAt(100) == 0 and K:ThumbY() == 0, skin .. ": a page that fits has no bar, and nothing to scroll to")
	-- All Icons here: 230 icons, 26 rows, 7 in view
	click(M, page(K, "all"))
	local gh = f.grid:GetHeight()
	local h, travel = K:Thumb()
	check(gh == 304 and K:MaxOffset() == 19 and near(h, 304 * 7 / 26) and near(travel, 304 - 304 * 7 / 26), skin .. ": 26 rows, 7 in view: the thumb is that share of the track, " .. tostring(h))
	check(f.track:IsShown() and f.bar:IsShown() and f.track:GetHeight() == gh and f.track.points[1][1] == "TOPLEFT" and f.track.points[1][2] == f.grid and f.track.points[1][3] == "TOPRIGHT",
		skin .. ": the track is as tall as the grid, at its right edge")
	check(f.thumb:GetWidth() >= 12 and f.track:GetWidth() >= 12 and f.thumb.parent == f.track, skin .. ": the thumb is at least 12 px wide to take hold of: " .. tostring(f.thumb:GetWidth()))
	check(f.bar.parentFrame == f.thumb and f.bar.points[1][1] == "TOP" and f.bar.points[2][1] == "BOTTOM" and f.bar.points[1][2] == f.thumb, skin .. ": and the thin bar is drawn down its middle, as tall as the thumb")
	check(near(f.thumb:GetHeight(), h) and thumbY() == 0 and f.thumb.points[1][2] == f.track, skin .. ": at the top of the list the thumb is at the top of the track")
	-- the arithmetic, without a pointer
	local round = true
	for off = 0, 19 do if K:OffsetAt(K:ThumbY(off)) ~= off then round = false end end
	check(round and K:ThumbY(0) == 0 and near(K:ThumbY(19), travel) and near(K:ThumbY(10), travel * 10 / 19), skin .. ": every row has a place for the thumb, and that place gives the row back")
	check(K:OffsetAt(0) == 0 and K:OffsetAt(travel) == 19 and K:OffsetAt(travel / 2) == 10 and K:OffsetAt(100) == 9 and K:OffsetAt(50) == 4, skin .. ": a place between two rows gives the nearer one")
	check(K:OffsetAt(-80) == 0 and K:OffsetAt(travel + 500) == 19 and K:OffsetAt(nil) == 0 and K:OffsetAt(0 / 0) == 0 and K:ThumbY(-3) == 0 and near(K:ThumbY(99), travel), skin .. ": and never past either end")
	check(K:PageAt(0) == 0 and K:PageAt(h + 1) == 1 and K:PageAt(gh) == 1, skin .. ": at the top, the track below the thumb is a page down, and the thumb itself is neither")
	-- a drag: the grid follows the pointer
	onThumb("OnMouseDown", "LeftButton")
	check(K.drag ~= nil and type(f.thumb:GetScript("OnUpdate")) == "function" and K.offset == 0, skin .. ": taken hold of: nothing moves yet")
	pointer = 400; onThumb("OnUpdate", 0.016)
	check(K.offset == 9 and first() == 130001 + 9 * 9 and near(thumbY(), travel * 9 / 19), skin .. ": the pointer 100 px down: nine rows down, and the thumb with it: " .. tostring(K.offset))
	pointer = 450; M.tick()
	check(K.offset == 4 and first() == 130001 + 4 * 9, skin .. ": 50 px back up: back to the fourth row: " .. tostring(K.offset))
	pointer = 2000; M.tick()
	check(K.offset == 0 and first() == 130001, skin .. ": above the track: the top, and no further")
	pointer = -2000; M.tick()
	check(K.offset == 19 and first() == 130001 + 19 * 9 and f.cells[59]:IsShown() and not f.cells[60]:IsShown() and near(thumbY(), travel), skin .. ": below it: the end, with the last icons in view")
	onThumb("OnMouseUp", "LeftButton")
	check(K.drag == nil and f.thumb:GetScript("OnUpdate") == nil, skin .. ": let go: it stops following")
	pointer = 500; M.tick()
	check(K.offset == 19, skin .. ": and the pointer moving on moves nothing")
	-- taken hold of part of the way down: it does not jump, and moves from where it is
	K:Scroll(-100); K:Scroll(5)
	pointer = 333
	onThumb("OnMouseDown", "LeftButton"); M.tick()
	check(K.offset == 5 and first() == 130001 + 45, skin .. ": taken hold of five rows down: it stays there")
	pointer = 303; M.tick()
	check(K.offset == 8, skin .. ": 30 px down from there: eight rows down: " .. tostring(K.offset))
	-- any other button is not a drag
	onThumb("OnMouseUp", "LeftButton")
	onThumb("OnMouseDown", "RightButton")
	check(K.drag == nil and f.thumb:GetScript("OnUpdate") == nil, skin .. ": the right button takes hold of nothing")
	-- the window's own units: at twice the size, 100 px of screen is 50 of the window's
	K:Scroll(-100)
	f.track.GetEffectiveScale = function() return 2 end
	pointer = 1000
	onThumb("OnMouseDown", "LeftButton")
	pointer = 900; M.tick()
	check(K.offset == 4, skin .. ": at a scale of 2, the pointer 100 px of screen down is 50 px of track: " .. tostring(K.offset))
	onThumb("OnMouseUp", "LeftButton")
	f.track.GetEffectiveScale = function() return 1 end
	-- a drag ends with the window, or with the bar
	K:Scroll(-100)
	pointer = 500; onThumb("OnMouseDown", "LeftButton")
	f:Hide()
	check(K.drag == nil and f.thumb:GetScript("OnUpdate") == nil, skin .. ": the window closed mid-drag: the drag is over")
	K:Open("All", V); click(M, page(K, "all"))
	onThumb("OnMouseDown", "LeftButton")
	click(M, page(K, "suggested"))
	check(K.drag == nil and f.thumb:GetScript("OnUpdate") == nil and not f.track:IsShown(), skin .. ": a page with no bar opened mid-drag: the drag is over")
	-- a click in the track: a page (the mock's frames all have their top at 700)
	click(M, page(K, "all"))
	local function onTrack(y, button) pointer = 700 - y; f.track:GetScript("OnMouseDown")(f.track, button or "LeftButton") end
	onTrack(200)
	check(K.offset == 7 and first() == 130001 + 63, skin .. ": a click in the track below the thumb: a page down, 7 rows")
	onTrack(300)
	check(K.offset == 14, skin .. ": and again")
	onTrack(300)
	check(K.offset == 19, skin .. ": and again, as far as the end")
	check(K:PageAt(10) == -1 and K:PageAt(travel - 1) == -1 and K:PageAt(travel + 5) == 0 and K:PageAt(gh - 1) == 0, skin .. ": at the end, only the track above the thumb is a page")
	onTrack(10)
	check(K.offset == 12, skin .. ": a click above the thumb: a page up")
	onTrack(10, "RightButton")
	check(K.offset == 12, skin .. ": the right button moves nothing")
	onTrack(10); onTrack(10)
	check(K.offset == 0, skin .. ": up to the top, and no further")
	-- the wheel: a row, or a page with Shift
	local wheel = f.grid:GetScript("OnMouseWheel")
	wheel(f.grid, -1)
	check(K.offset == 1, skin .. ": the wheel moves a row")
	_G.IsShiftKeyDown = function() return true end
	wheel(f.grid, -1)
	check(K.offset == 8 and first() == 130001 + 72, skin .. ": with Shift held, a page: 7 rows")
	wheel(f.grid, -1); wheel(f.grid, -1)
	check(K.offset == 19, skin .. ": and no further than the end")
	wheel(f.grid, 1)
	check(K.offset == 12, skin .. ": a page back up")
	_G.IsShiftKeyDown = function() return false end
	wheel(f.grid, 1)
	check(K.offset == 11, skin .. ": Shift let go: a row again")
	f.track:GetScript("OnMouseWheel")(f.track, -1)
	check(K.offset == 12, skin .. ": the wheel over the bar does the same")
	-- his library: 27,714 icons
	local big = {}
	for i = 1, 27714 do big[i] = 1000000 + i end
	T.all = big
	click(M, page(K, "suggested")); click(M, page(K, "all"))
	h, travel = K:Thumb()
	check(#K.list == 27714 and f.status.text == "27714 icons" and K:MaxOffset() == 3073 and h == 18 and travel == 286, skin .. ": 27,714 icons: 3,080 rows, and a thumb no smaller than 18 px")
	check(K:OffsetAt(1) == 11 and K:OffsetAt(143) == 1537 and K:OffsetAt(286) == 3073, skin .. ": a pixel of the track is about eleven rows, and its whole length the whole list")
	pointer = 500; onThumb("OnMouseDown", "LeftButton")
	pointer = 500 - 143; M.tick()
	check(K.offset == 1537 and first() == 1000001 + 1537 * 9, skin .. ": dragged halfway: halfway down the list")
	pointer = 500 - 286; M.tick()
	check(K.offset == 3073 and f.cells[57]:IsShown() and f.cells[57].entry.icon == 1027714 and not f.cells[58]:IsShown(), skin .. ": dragged to the bottom: the last icon is in view")
	onThumb("OnMouseUp", "LeftButton")
	_G.IsShiftKeyDown = function() return true end
	wheel(f.grid, 1)
	_G.IsShiftKeyDown = function() return false end
	check(K.offset == 3066, skin .. ": and Shift with the wheel still moves one page")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- a client that cannot say where the pointer is, or whether Shift is held: nothing moves, and nothing errors
	local n, M = boot("modern")
	local V = open(n, M)
	local K = n.IconPicker
	K:Open("All", V)
	local f = K.frame
	click(M, page(K, "all"))
	_G.GetCursorPosition = nil
	f.thumb:GetScript("OnMouseDown")(f.thumb, "LeftButton")
	check(K.drag == nil and f.thumb:GetScript("OnUpdate") == nil and K.offset == 0, "no way to ask where the pointer is: the thumb is not taken hold of")
	f.track:GetScript("OnMouseDown")(f.track, "LeftButton")
	check(K.offset == 0, "and a click in the track moves nothing")
	_G.GetCursorPosition = function() return nil end
	f.thumb:GetScript("OnMouseDown")(f.thumb, "LeftButton")
	f.track:GetScript("OnMouseDown")(f.track, "LeftButton")
	check(K.drag == nil and K.offset == 0, "a pointer with no answer: the same")
	-- a track the game has not placed yet has no top
	_G.GetCursorPosition = function() return 640, 400 end
	f.track.GetTop = function() return nil end
	f.track:GetScript("OnMouseDown")(f.track, "LeftButton")
	check(K.offset == 0, "a track with no place on screen yet: a click moves nothing")
	_G.IsShiftKeyDown = nil
	f.grid:GetScript("OnMouseWheel")(f.grid, -1)
	check(K.offset == 1, "no way to ask about Shift: the wheel moves a row")
	_G.IsShiftKeyDown = function() return false end
	check((n.errors or 0) == 0, "and none of it errors")
end

------------------------------------------------------------------------
-- 5. Search: links to an item's page and a spell's, what an empty page says, and the Wowhead Icons button
------------------------------------------------------------------------
do
	-- what was typed or pasted, on a client with everything
	local n, M = boot("modern")
	local T = n.TabIcons
	check(T:Typed("https://www.wowhead.com/forever/item=3/worn-dagger") == 500003, "a link to an item's page: that item's icon, asked of C_Item.GetItemIconByID")
	check(T:Typed("https://www.wowhead.com/forever/spell=9/frostbolt") == 135846, "a link to a spell's page: that spell's icon, asked of C_Spell.GetSpellTexture")
	check(T:Typed("https://www.wowhead.com/forever/icon=132089/ability-ambush") == 132089, "a link to an icon's page: its number, as before")
	check(T:Typed("  https://www.wowhead.com/forever/item=25  ") == 500025 and T:Typed("wowhead.com/?item=60") == 500060 and T:Typed("item=77") == 500077 and T:Typed("spell=5") == 135812, "with or without the rest of the address")
	check(T:Typed("134400") == 134400 and T:Typed(" 12 ") == 12 and T:Typed("inv_misc_questionmark") == 134400, "a bare number and a file name, as before")
	check(T:Typed("https://www.wowhead.com/forever/item=999/nothing") == nil and T:Typed("spell=999") == nil, "an item or a spell the game does not know: nothing")
	check(T:Typed("spell=45") == nil, "a spell whose icon is no icon: nothing")
	check(T:Typed("item=") == nil and T:Typed("item=abc") == nil and T:Typed("spell=") == nil and T:Typed("https://www.wowhead.com/forever/npc=3/someone") == nil and T:Typed("item 3") == nil, "a link to nothing BagSmith can read: nothing")
	check(T:Typed("item=0") == nil and T:Typed("item=99999999999999999999") == nil and T:Typed("icon=0") == nil and T:Typed("icon=99999999999") == nil, "a number that is none: nothing")
	check(T:Typed("") == nil and T:Typed(nil) == nil and T:Typed("fire") == nil, "and words are words")
	check(T:Typed("https://www.wowhead.com/forever/icon=77/item=3") == 77 and T:Typed("icon=0&item=3") == nil and T:Typed("https://www.wowhead.com/forever/icon=0/spell=9") == nil,
		"a text with an icon's number in it is read as that icon's alone, as before: when it is no icon the text gives nothing, whatever else it names")

	-- item links, on clients that lack or fail a function
	client(M, { noItemIcon = true })
	check(T:Typed("item=3") == 135641 and T:Typed("item=25") == 132889, "no C_Item.GetItemIconByID: the fifth answer of GetItemInfoInstant")
	client(M, { itemIconError = true })
	check(T:Typed("item=3") == 135641, "C_Item.GetItemIconByID errors: the same")
	client(M, { itemIconJunk = true })
	check(T:Typed("item=3") == 135641 and T:Typed("item=95") == nil, "it answers with something that is no icon: the same, and nothing when that is none either")
	client(M, { noItemIcon = true, noInstant = true, oldInstant = true })
	check(T:Typed("item=3") == 700003, "an older client, with GetItemInfoInstant as a plain function: asked there")
	client(M, { noItemIcon = true, noInstant = true })
	check(T:Typed("item=3") == nil and T:Typed("https://www.wowhead.com/forever/item=25/linen-cloth") == nil, "neither function: nothing")
	client(M, { itemIconError = true, instantError = true })
	check(T:Typed("item=3") == nil, "both error: nothing")
	client(M, { noItemIcon = true, noInstant = true, oldInstant = "error" })
	check(T:Typed("item=3") == nil, "the older one errors: nothing")
	local whole = _G.C_Item
	_G.C_Item = nil
	check(T:Typed("item=3") == nil, "no C_Item at all: nothing")
	_G.C_Item = whole

	-- spell links, the same
	client(M, { noSpellTexture = true, oldSpellTexture = true })
	check(T:Typed("spell=9") == 600009, "no C_Spell.GetSpellTexture: GetSpellTexture")
	client(M, { noSpells = true, oldSpellTexture = true })
	check(T:Typed("https://www.wowhead.com/forever/spell=9/frostbolt") == 600009, "no C_Spell at all: GetSpellTexture")
	client(M, { spellTextureError = true, oldSpellTexture = true })
	check(T:Typed("spell=9") == 600009, "C_Spell.GetSpellTexture errors: GetSpellTexture")
	client(M, { oldSpellTexture = true })
	check(T:Typed("spell=45") == 600045 and T:Typed("spell=9") == 135846, "it answers with something that is no icon: GetSpellTexture; with an icon, it is the one believed")
	client(M, { noSpellTexture = true })
	check(T:Typed("spell=9") == nil, "neither function: nothing")
	client(M, { noSpells = true })
	check(T:Typed("spell=9") == nil, "no C_Spell and no GetSpellTexture: nothing")
	client(M, { spellTextureError = true, oldSpellTexture = "error" })
	check(T:Typed("spell=9") == nil, "both error: nothing")
	client(M, { noSpells = true, oldSpellTexture = "name" })
	check(T:Typed("spell=9") == nil, "GetSpellTexture answers with a file's name, not a number: nothing")

	-- icon links and file names need no such function, and a file name's own may be missing or fail
	client(M, { noItemIcon = true, noInstant = true, noSpells = true, noPath = true })
	check(T:Typed("https://www.wowhead.com/forever/icon=132089/ability-ambush") == 132089 and T:Typed("134400") == 134400, "an icon's link and a number ask the game nothing")
	check(T:Typed("inv_misc_questionmark") == nil, "no way to look a file name up: nothing")
	client(M, { pathError = true })
	check(T:Typed("inv_misc_questionmark") == nil and T:Typed("item=3") == 500003, "a file name's lookup errors: nothing, and links are still read")
	check((n.errors or 0) == 0, "and none of it errors")
end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, SHEETS)
	local V = open(n, M)
	local K = n.IconPicker
	K:Open("Cloth", V)
	local f = K.frame
	local function type_(text) f.edit:SetText(text); K:Typing(text); settle(M, 40) end
	-- the button is Search's alone, and the words in the grid too
	check(f.wowhead and not f.wowhead:IsShown() and not f.empty:IsShown(), skin .. ": Suggested: no Wowhead Icons button, no words in the grid")
	click(M, page(K, "kind")); settle(M, 40)
	check(not f.wowhead:IsShown() and not f.empty:IsShown(), skin .. ": By Kind: neither")
	click(M, page(K, "all"))
	check(not f.wowhead:IsShown() and not f.empty:IsShown(), skin .. ": All Icons: neither")
	click(M, page(K, "search"))
	-- an empty Search page: how to find an icon
	check(#K.list == 0 and f.empty:IsShown() and f.empty.text == HOW, skin .. ": an empty Search page says how to find an icon, a link's among them")
	local a, b = HOW:match("^(.-)\n\n(.+)$")
	check(a == "Know its name? Type a spell, or an item you've had." and b == "Found it on Wowhead? Paste the page's address in the box above with Ctrl+V. An icon's number works too." and not b:find("\n", 1, true),
		skin .. ": two paragraphs with a blank line between them")
	check(f.empty.justifyH == "CENTER" and f.empty.wraps == true and f.empty.width == f:GetWidth() - 80 and f.empty.points[1][1] == "CENTER" and f.empty.points[1][2] == f.grid, skin .. ": in the middle of the grid, centered, wrapping")
	-- (by design since 2.0.0-beta4, Shweep on this beta: "wowhead button at top is slightly confusing with instructions
	-- further down": the button stands under the words it belongs to, in the empty page, and the box has its row to
	-- itself again. It stood at the right end of the box's row, the box narrowed for it.)
	local w = f.wowhead
	check(w:IsShown() and w.label.text == "Wowhead Icons" and w.tip == "A link to copy into your browser", skin .. ": Search has a Wowhead Icons button, with its tooltip")
	check(w.points[1][1] == "TOP" and w.points[1][2] == f.empty and w.points[1][3] == "BOTTOM" and w:GetHeight() == 22 and f.edit.points[1][1] == "TOPLEFT" and f.edit.points[1][2] == 24 and f.edit.points[1][3] == -70,
		skin .. ": under the words about Wowhead, in the empty page")
	check(w:GetWidth() == 13 * 6 + 22 and f.edit:GetWidth() == f:GetWidth() - 48,
		skin .. ": the button is as wide as its words need, and the box is the full width of its row: " .. tostring(f.edit:GetWidth()))
	-- words that measure wider (the other look's font): the button grows with them
	local measure = w.label.GetStringWidth
	w.label.GetStringWidth = function() return 120.4 end
	K:Draw()
	check(w:GetWidth() == 143 and f.edit:GetWidth() == f:GetWidth() - 48, skin .. ": drawn again with wider words, the button is wider: " .. tostring(w:GetWidth()) .. ", " .. tostring(f.edit:GetWidth()))
	w.label.GetStringWidth = measure
	K:Draw()
	check(w:GetWidth() == 100 and f.edit:GetWidth() == 380, skin .. ": and back")
	-- its tooltip, on hover (the mock's tooltip keeps no text: this set's own note of it)
	local said
	GameTooltip.SetText = function(_, text) said = text end
	w:GetScript("OnEnter")(w)
	check(said == "A link to copy into your browser" and GameTooltip.owner == w and GameTooltip:IsShown(), skin .. ": pointing at it says what it gives: " .. tostring(said))
	w:GetScript("OnLeave")(w)
	-- what it opens
	local calls = {}
	local showLink = n.ShowLink
	n.ShowLink = function(title, url, ...) calls[#calls + 1] = tostring(title) .. " > " .. tostring(url); return showLink(title, url, ...) end
	click(M, w)
	check(#calls == 1 and calls[1] == "Wowhead Icons > https://www.wowhead.com/forever/icons", skin .. ": a click asks for the copy-a-link box, once: " .. table.concat(calls, "; "))
	local link = _G.BagSmithLink
	check(link and link:IsShown() and link.url == "https://www.wowhead.com/forever/icons" and link.title.text == "Wowhead Icons" and link.edit:GetText() == "https://www.wowhead.com/forever/icons", skin .. ": which shows the address of Wowhead's icons for Forever, ready to copy")
	check(f:IsShown() and K.mode == "search", skin .. ": and the chooser stays open behind it")
	link:Hide()
	n.ShowLink = showLink
	-- a link pasted into the box
	type_("https://www.wowhead.com/forever/item=3/worn-dagger")
	check(icons(K.list) == "500003" and f.cells[1]:IsShown() and f.cells[1].tex.texture == 500003 and not f.cells[2]:IsShown() and f.status.text == "1 icon" and not f.empty:IsShown(), skin .. ": a pasted link to an item's page: its icon in the grid: " .. icons(K.list))
	type_("https://www.wowhead.com/forever/spell=31/frost-nova")
	check(icons(K.list) == "135848" and f.status.text == "1 icon", skin .. ": to a spell's page: " .. icons(K.list))
	type_("https://www.wowhead.com/forever/icon=132089/ability-ambush")
	check(icons(K.list) == "132089", skin .. ": to an icon's page: " .. icons(K.list))
	click(M, f.cells[1]); click(M, f.use)
	check(n.db.sheets[1].i == 132089 and not f:IsShown(), skin .. ": and it can be picked and used like any other")
	-- the words in the grid are an empty box's only
	K:Open("Cloth", V); click(M, page(K, "search"))
	check(f.empty:IsShown() and f.empty.text == HOW, skin .. ": opened again on Search: the same words")
	type_("https://www.wowhead.com/forever/item=999/nothing")
	check(#K.list == 0 and f.empty:IsShown() and f.empty.text == "Nothing found. Try another word, or paste an icon's number.", skin .. ": a link to nothing the game knows: nothing found, said as before")
	type_("fire")
	check(#K.list == 2 and not f.empty:IsShown(), skin .. ": something found: no words in the grid")
	type_("")
	check(f.empty:IsShown() and f.empty.text == HOW and w:IsShown(), skin .. ": emptied: how to find an icon again")
	click(M, page(K, "suggested"))
	check(not f.empty:IsShown() and not w:IsShown() and not f.edit:IsShown(), skin .. ": and another page has neither the words nor the button")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- pages with nothing to show say nothing of Search's
	local n, M = boot("modern", nil, { noSpells = true, noMacro = true, noPath = true, noItemIcon = true })
	local V = open(n, M)
	local K = n.IconPicker
	client(M, { noSpells = true, noMacro = true, noPath = true, noItemIcon = true, noInstant = true })   -- (the bags are read by now)
	K:Open("All", V)
	local f = K.frame
	click(M, page(K, "kind"))
	check(#K.list == 0 and f.empty.text == "" and not f.wowhead:IsShown() and f.status.text == "0 icons", "By Kind with no items to read: an empty grid with no words of Search's")
	click(M, page(K, "all"))
	check(#K.list == 0 and f.empty.text == "" and f.status.text == "0 icons", "All Icons with no library: the same")
	click(M, page(K, "search"))
	check(f.empty.text == HOW and f.status.text == "" and f.wowhead:IsShown(), "Search on a client with none of the game's lookups: its words and its button all the same")
	f.edit:SetText("https://www.wowhead.com/forever/item=25/linen-cloth"); K:Typing("https://www.wowhead.com/forever/item=25/linen-cloth"); settle(M, 5)
	check(#K.list == 0 and f.empty.text == "Nothing found. Try another word, or paste an icon's number." and f.status.text == "0 icons", "a link it cannot look up finds nothing, and says so")
	f.edit:SetText("https://www.wowhead.com/forever/icon=132089/x"); K:Typing("https://www.wowhead.com/forever/icon=132089/x"); settle(M, 5)
	check(icons(K.list) == "132089", "a link to an icon still works there")
	check((n.errors or 0) == 0, "and none of it errors")
end

------------------------------------------------------------------------
-- 6. The two files: no dash of either kind
------------------------------------------------------------------------
do
	local src = slurp("BagSmith/Core/TabIcons.lua") .. slurp("BagSmith/Frames/IconPicker.lua")
	check(not src:find("\226\128\148", 1, true) and not src:find("\226\128\147", 1, true), "no em dash or en dash in the chooser's two files, comments included")
	local mine = slurp("tests/releases/2.0/core_2_0_0_beta3_chooser_tests.lua")
	check(not mine:find("\226\128\148", 1, true) and not mine:find("\226\128\147", 1, true), "nor in this set")
end
