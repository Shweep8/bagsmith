-- ======== 2.5.0-beta14: the standing navigation sweep, the bags and the bank ========
-- Shweep after a tester's report on beta13 ("Can't navigate to tabs section if they inside bag window"; "it's kind of
-- difficult to navigate if tabs in bottom"): "Can we look across the entire addon so we stop fixing this one at a time".
-- Every report had one cause: where BagSmith set no link the game guessed, and the sets never modelled the guess. This
-- set does (tests/smartnav.lua, tests/navsweep.lua): the bags and the bank in both looks, both views, the tabs in each
-- place, a search that finds nothing, a section closed, an empty bank and one with items, Global Inventory with its
-- rows open, the Currency Drawer and a bag's own window. Each must have every stop reachable and every press go along
-- its row or column (the list's wrap and the tabs' door are by design: tests/navsweep.lua). A sample of the
-- combinations, every value of each at least once (the whole product ran as the audit, docs only).

local S = dofile("tests/navsweep.lua")

local function bags(label, profile, prep)
	local n, M, pad, N = S.boot(profile)
	local V, C = n.Window.main, n.Controller
	if prep then V = prep(n, M, V, pad) or V end
	S.settle(M)
	C:Link(V, true); S.settle(M, 3)
	S.check(label, N, V.frame, C:FirstItem(V), V)
	return n, M, pad, N, V
end

-- every tab place in each look and each view, sampled across them (each place twice, once in each look)
local SAMPLE = {
	{ "modern", "icons", "left", "auto" }, { "modern", "icons", "right", "inside" }, { "modern", "icons", "bottom", "below" },
	{ "modern", "list", "left", "inside" }, { "modern", "list", "right", "auto" }, { "modern", "list", "bottom", "inside" },
	{ "classic", "icons", "left", "inside" }, { "classic", "icons", "right", "auto" }, { "classic", "icons", "bottom", "inside" },
	{ "classic", "list", "left", "auto" }, { "classic", "list", "right", "inside" }, { "classic", "list", "bottom", "below" },
}
for _, st in ipairs(SAMPLE) do
	bags(("bags, %s %s, tabs %s %s"):format(st[1], st[2], st[3], st[4]), { skin = st[1], view = st[2], tabPosition = st[3], tabBottom = st[4] })
end

-- a search that finds nothing: the tabs and footer below are reached (the tool row's Down went nowhere)
for _, skin in ipairs({ "modern", "classic" }) do
	bags("bags, " .. skin .. ", a search that finds nothing", { skin = skin, tabPosition = "bottom", tabBottom = "below" }, function(n, M, V) V.search:SetText("zzzz"); S.settle(M) end)
end
bags("bags, a section closed", { skin = "modern" }, function(n, M, V)
	local h = n.Controller:SectionHeads(V)[1]
	if h then local s = h.b:GetScript("OnClick"); if s then s(h.b, "LeftButton") end end
	S.settle(M)
end)

-- the bank: empty, and with items (its bag slot for sale: the purchase button over it is what's reached)
local function bank(label, skin, fill)
	bags(label, { skin = skin }, function(n, M, V)
		if fill then
			M.sizes[-1] = 24
			M.put(-1, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 20, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
			M.put(-1, 2, { id = 858, name = "Lesser Healing Potion", q = 1, count = 5, stack = 5, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 5 })
		end
		M.fire("BANKFRAME_OPENED"); S.settle(M, 8)
		return n.Window.bank
	end)
end
bank("bank, Modern, empty", "modern", false)
bank("bank, Classic, with items", "classic", true)

-- Global Inventory, its rows per character open (List and Icons, both looks across them)
local CACHE = { ["Brannoc - Forever"] = { name = "Brannoc", realm = "Forever", class = "PRIEST", level = 20,
	items = { { bag = 0, slot = 1, itemID = 2589, count = 3, name = "Linen Cloth", quality = 1, link = "|Hitem:2589|h[Linen Cloth]|h" },
		{ bag = 0, slot = 2, itemID = 858, count = 2, name = "Lesser Healing Potion", quality = 1, link = "|Hitem:858|h[Lesser Healing Potion]|h" } } } }
S.CACHE = CACHE
local function global(label, profile)
	local n, M, pad, N = S.boot(profile, nil, { cache = CACHE })
	local V, C = n.Window.main, n.Controller
	V.btnGlobal:GetScript("OnClick")(V.btnGlobal); S.settle(M)
	n.ui.globalOpen = { [2589] = true, [858] = true }; n:RefreshViews(true); S.settle(M)
	C:Link(V, true); S.settle(M, 3)
	S.check(label, N, V.frame, C:FirstItem(V), V)
end
global("Global Inventory, Modern list, rows open", { skin = "modern", view = "list" })
global("Global Inventory, Classic icons, rows open", { skin = "classic", view = "icons" })

-- the Currency Drawer beside the bags, the tabs on its side and along the bottom
for _, st in ipairs({ { "modern", "left" }, { "classic", "bottom" } }) do
	bags(("bags with the Currency Drawer open, %s, tabs %s"):format(st[1], st[2]), { skin = st[1], tabPosition = st[2], tabBottom = st[2] == "bottom" and "below" or "auto" }, function(n, M, V, pad)
		-- opened as a controller player does: A on the toolbar's Currencies button
		n.Controller:Link(V, true); S.settle(M, 3)
		pad.select(V.frame, V.btnCurrency); pad.click(V.btnCurrency); S.settle(M)
		check(n.Drawer.frame and n.Drawer.frame:IsShown(), "A on Currencies opens the drawer (" .. st[1] .. ")")
	end)
end

-- a bag's own window: announced to the game like the bags (it never was), and every item in it reached
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	n.ui.bagWindows = true; n:RefreshViews(true); S.settle(M)
	local v
	for _, w in pairs(n.Window.bagViews) do if w.frame:IsShown() then v = w; break end end
	check(v ~= nil and n.Controller.registered[v] == true, "a bag's own window is announced to the game's controller navigation")
	if v then
		n.Controller:Link(v, true); S.settle(M, 3)
		S.check("a bag's own window", N, v.frame, n.Controller:FirstItem(v), v)
		pad.fight(true)
		check(not v.frame:IsShown(), "and a fight closes it, as the bags (the game won't let it work with a controller then)")
		pad.fight(false)
		-- open with the Controller UI off, then turned on: announced then
		pad.switch(false); S.settle(M)
		n.Window:Show(); n.ui.bagWindows = true; n:RefreshViews(true); S.settle(M)
		v.frame:Show(); S.settle(M)
		pad.switch(true); S.settle(M)
		check(n.Controller.registered[v] == true, "a bag's own window open when the Controller UI is turned on: announced then")
	end
end
