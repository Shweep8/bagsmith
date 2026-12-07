-- ======== 2.4.0-beta1: the bag bar's free slots, by kind of bag ========
-- A player's report (Discord): the bag bar said "6 of 90 slots free", but all six were in the Reagent Bag: "so for
-- actual bag space, you have 0 slots and 6 reagent slots". Shweep: drop the word "Bags" for two lines, like the
-- tooltip; and "I do wish we could be more verbose about the special bags for the player" (his mockup choice, "love
-- this!", docs/mockups/2.4/bagbar-special-bags.png in the private repo):
--  - only ordinary bags: "Bags" and their free slots, as before;
--  - with a special bag: line one your ordinary bags' free slots, line two the special bags' in their colors (one kind:
--    its free slots and what it holds, or its name; more: each name and free slots); too wide: a shorter form;
--  - each bag's own free slots on its picture (white, or the special bag's color);
--  - hovering the words: every kind, its free slots, what it holds, and that other loot needs your ordinary bags;
--  - hovering a special bag: what it holds. Forever's own Reagent, Cooking and Trinket Bags: name and slots only
--    (Shweep: "name and slots is perfectly fine").

local TYPES = { ["Herb Pouch"] = { 1, 2 }, ["Light Quiver"] = { 11, 2 }, ["Linen Bag"] = { 1, 0 } }
local function boot(o)
	package.loaded.mock = nil
	local M = require("mock")
	for b, size in pairs(o.sizes or {}) do M.sizes[b] = size end
	for b, name in pairs(o.names or {}) do M.bagNames[b] = name end
	for _, it in ipairs(o.items or {}) do M.put(it[1], it[2], it[3]) end
	local realInstant = C_Item.GetItemInfoInstant
	C_Item.GetItemInfoInstant = function(item)
		local name = type(item) == "string" and item:match("%[(.-)%]")
		local t = name and TYPES[name]
		if t then return 1, "Container", "", "INVTYPE_BAG", 1, t[1], t[2] end
		return realInstant(item)
	end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", bagBar = true } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local V = n.Window.main
	V.frame:Show(); n:RefreshViews(true); M.runTimers()
	return n, M, V.bagBar
end
local function fill(M, bag, size, from)
	for s = from or 1, size do M.put(bag, s, { id = 4000 + bag * 100 + s, name = "Thing " .. bag .. "." .. s, q = 1, class = 15, subclass = 0, price = 1 }) end
end
local function slotFor(bar, bag) for _, b in ipairs(bar.slots or {}) do if b:IsShown() and b.bag == bag then return b end end end
local function tipLines() return table.concat(GameTooltip.lines or {}, "|") end
local function plain(s) return (s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end

------------------------------------------------------------------------
-- Only ordinary bags: as before
------------------------------------------------------------------------
local n, M, bar = boot({ sizes = { [0] = 16, [1] = 6, [2] = 6, [3] = 6, [4] = 0, [5] = 0 }, items = { { 0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 } } } })
check(bar and bar.label:IsShown() and bar.label.text == "Bags" and bar.hint.text == "33 of 34 slots free" and not bar.line1:IsShown(),
	"only ordinary bags: \"Bags\" and their free slots, as before (" .. tostring(bar and bar.hint.text) .. ")")
local bp = slotFor(bar, 0)
check(bp and bp.freeCount and bp.freeCount:IsShown() and bp.freeCount.text == "15", "each bag's own free slots on its picture: the backpack's 15")
local c = bp.freeCount.textColor or {}
check(c[1] == 1 and c[2] == 1 and c[3] == 1, "in white, for an ordinary bag")
bar.freeHover:GetScript("OnEnter")(bar.freeHover)
check(tipLines():find("Bags 33 / 34", 1, true) and not tipLines():find("Loot that isn't", 1, true), "hovering the words: the free slots, nothing about special bags")
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- The player's case: ordinary bags full, the Reagent Bag not
------------------------------------------------------------------------
local o = { sizes = { [0] = 16, [1] = 6, [2] = 6, [3] = 6, [4] = 0, [5] = 6 } }
n, M, bar = boot(o)
fill(M, 0, 16); fill(M, 1, 6); fill(M, 2, 6); fill(M, 3, 6); n:Scan(); n:RefreshViews(true); M.runTimers()
check(not bar.label:IsShown() and bar.line1:IsShown() and bar.line1.text == "0 of 34 slots free", "line one: your ordinary bags, 0 of 34 free (" .. tostring(bar.line1.text) .. ")")
local hex = n.BagBar.HexOf("reagent")
check(bar.hint.text == hex .. "6 of 6 free in Reagent Bag|r", "line two: the Reagent Bag in its color, by name, since what it holds isn't described (" .. tostring(bar.hint.text) .. ")")
local rb = slotFor(bar, 5)
local r, g, b = n:BagKindColor("reagent")
local rc = rb and rb.freeCount.textColor or {}
check(rb and rb.freeCount.text == "6" and rc[1] == r and rc[2] == g and rc[3] == b, "the Reagent Bag's picture: 6, in its color")
check(slotFor(bar, 1).freeCount.text == "0", "a full bag's picture: 0")
bar.freeHover:GetScript("OnEnter")(bar.freeHover)
local lines = tipLines()
check(lines:find("Bags (anything fits) 0 / 34", 1, true) and lines:find("Reagent Bag 6 / 6", 1, true), "hovering the words: each kind's free slots (" .. lines .. ")")
check(lines:find("Loot that isn't one of these needs a free slot in your ordinary bags.", 1, true), "and that other loot needs your ordinary bags")
check(not lines:find("Holds", 1, true), "the Reagent Bag: name and slots only")

------------------------------------------------------------------------
-- A quiver: what it holds, on the strip and in the tooltips
------------------------------------------------------------------------
o = { sizes = { [0] = 16, [1] = 6, [2] = 6, [3] = 6, [4] = 4, [5] = 0 }, names = { [4] = "Light Quiver" } }
n, M, bar = boot(o)
check(n.bagInfo[4].kind == "quiver", "(setup) bag 4 is a quiver")
check(bar.hint.text == n.BagBar.HexOf("quiver") .. "4 of 4 free, arrows only|r", "one kind it can describe: its free slots and what it holds (" .. tostring(bar.hint.text) .. ")")
local qv = slotFor(bar, 4)
qv:GetScript("OnEnter")(qv)
check(tipLines():find("4 of 4 slots free", 1, true) and tipLines():find("Holds arrows only.", 1, true), "hovering the quiver: its free slots and what it holds")
bar.freeHover:GetScript("OnEnter")(bar.freeHover)
check(tipLines():find("Quiver 4 / 4|Holds arrows only.", 1, true), "hovering the words: the quiver, then what it holds")

------------------------------------------------------------------------
-- More than one kind: each name and free slots, in its color
------------------------------------------------------------------------
o = { sizes = { [0] = 16, [1] = 6, [2] = 6, [3] = 6, [4] = 4, [5] = 6 }, names = { [3] = "Herb Pouch", [4] = "Light Quiver" } }
n, M, bar = boot(o)
local want = n.BagBar.HexOf("reagent") .. "6 Reagent Bag|r, " .. n.BagBar.HexOf("herb") .. "6 Herb Bag|r, " .. n.BagBar.HexOf("quiver") .. "4 Quiver|r"
local got = bar.hint.text
local sameKinds = plain(got) == "6 Reagent Bag, 6 Herb Bag, 4 Quiver" or plain(got) == "16 free in special bags"
check(sameKinds, "three kinds: each name and free slots (or, too wide, the shorter form): " .. plain(got))
n.BagBar.TEXT_MAX = 400; n:RefreshViews(true); M.runTimers()
check(bar.hint.text == want, "with room: each in its color, the Reagent Bag first and the rest by name, as the footer's tooltip (" .. plain(bar.hint.text) .. ")")
check(bar.line1.text == "28 of 28 slots free", "line one counts only your ordinary bags (" .. tostring(bar.line1.text) .. ")")
n.BagBar.TEXT_MAX = 40; n:RefreshViews(true); M.runTimers()
check(bar.hint.text == "16 free in special bags", "too wide for the strip: the shorter form, the tooltip has the rest (" .. tostring(bar.hint.text) .. ")")
n.BagBar.TEXT_MAX = 170
local hb = slotFor(bar, 3)
hb:GetScript("OnEnter")(hb)
check(tipLines():find("Holds herbs only.", 1, true), "hovering the herb bag: herbs only")

------------------------------------------------------------------------
-- Words that track the bags: a status update, Classic, the strip hidden
------------------------------------------------------------------------
M.put(4, 1, { id = 2512, name = "Rough Arrow", q = 1, count = 200, class = 6, subclass = 2, price = 0 })
n:Scan(); n.BagBar:UpdateStatus(bar)
check(slotFor(bar, 4).freeCount.text == "3", "a status update moves each picture's count (the quiver: 3)")
n, M, bar = boot({ skin = "classic", sizes = { [0] = 16, [1] = 6, [2] = 6, [3] = 6, [4] = 0, [5] = 6 } })
check(bar.line1:IsShown() and bar.line1.text == "33 of 34 slots free" or bar.line1.text == "34 of 34 slots free", "Classic: the same two lines")
n.db.bagBar = false; n:RefreshViews(true); M.runTimers()
check(not bar.line1:IsShown() and not bar.hint:IsShown() and not bar.freeHover:IsShown(), "the strip closed: its words and their hover go with it")
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- What each kind holds: Forever's own three left undescribed
------------------------------------------------------------------------
local H = n.BagBar.HOLDS
check(H.quiver and H.ammo and H.soul and H.herb and H.enchanting and H.engineering and H.mining and H.leatherworking and H.fishing,
	"nine kinds are described")
check(H.reagent == nil and H.cooking == nil and H.trinket == nil, "the Reagent, Cooking and Trinket Bags aren't: their names and free slots only")
local long, dash = false, false
for _, v in pairs(H) do
	if #v[1] > 18 then long = true end
	if (v[1] .. v[2]):find("\226\128\148") or (v[1] .. v[2]):find("\226\128\147") then dash = true end
end
check(not long and not dash, "the strip's words stay short, with no em or en dashes")
