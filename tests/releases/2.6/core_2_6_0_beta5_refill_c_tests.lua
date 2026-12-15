-- ======== 2.6.0-beta5: the layout kept when nothing moves, checked against a full layout (more settings) ========
-- Shweep, after the audit: "Are you sure this time?". More of what a window can be showing when its items change
-- (tests/refill.lua, as parts 1 and 2): the bag bar, Favorites, Split View, a search, another tab, a section hidden at a
-- vendor, an item moved to another section, a gear set's section, Dim Junk Items.

local run = dofile("tests/refill.lua")
run(check, {
	{ "The bag bar shown", { bagBar = true } },
	{ "Favorites", { favItems = { 2589, 858 } } },
	{ "Split View, Merge Stacks on", { splitView = true, mergeStacks = true } },
	{ "A search in use", { after = function(n, M, V) V.st.filters.text = "cloth"; V:Refresh(true) end } },
	{ "The Consumables tab", { after = function(n, M, V) V:SetSheet("Consumables") end } },
	{ "Trade Goods hidden at vendors, at a vendor", { sectionHide = { TradeGoods = { vendor = true } }, after = function(n, M) M.fire("MERCHANT_SHOW") end } },
	{ "An item moved to another section, List", { sectionMoves = { [2592] = "Consumables" }, view = "list" } },
	{ "A gear set as a section", { gearSet = true } },
	{ "A gear set as a section, List, Merge Stacks on", { gearSet = true, view = "list", mergeStacks = true } },
	{ "Dim Junk Items, List, Merge Stacks on", { dimJunk = true, view = "list", mergeStacks = true } },
})
