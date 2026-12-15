-- ======== 2.6.0-beta5: the layout kept when nothing moves, checked against a full layout (prices and the bank) ========
-- As parts 1 and 2 (tests/refill.lua): with a price addon's values on the sections and in the AH Price column, and in the
-- bank window at the bank.

local run = dofile("tests/refill.lua")
run(check, {
	{ "With auction prices, List", { auctionPrices = true, view = "list" } },
	{ "With auction prices, Icons, Merge Stacks on", { auctionPrices = true, mergeStacks = true } },
	{ "The bank window, at the bank", { bankWindow = true } },
	{ "The bank window, List, Merge Stacks on", { bankWindow = true, bankView = "list", bankMerge = true } },
})
