-- ======== 2.6.0-beta5: the layout kept when nothing moves, checked against a full layout (prices, the bank, order by time) ========
-- As parts 1 and 2 (tests/refill.lua): with a price addon's values on the sections and in the AH Price column, and in the
-- bank window at the bank; and ordered by time with Recent Items off, where only the items' own times say the order.

local run = dofile("tests/refill.lua")
run(check, {
	{ "With auction prices, List", { auctionPrices = true, view = "list" } },
	{ "With auction prices, Icons, Merge Stacks on", { auctionPrices = true, mergeStacks = true } },
	{ "Sort: Newest, Recent Items off", { sort = "newest", recentSection = false } },
	{ "Sort: Oldest, Recent Items off, List", { sort = "oldest", recentSection = false, view = "list" } },
	{ "The bank window, at the bank", { bankWindow = true } },
	{ "The bank window, List, Merge Stacks on", { bankWindow = true, bankView = "list", bankMerge = true } },
})
