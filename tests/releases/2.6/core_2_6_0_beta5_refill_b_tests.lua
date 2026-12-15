-- ======== 2.6.0-beta5: the layout kept when nothing moves, checked against a full layout (part 2 of 2) ========
-- Shweep: "yes add all three perf ideas to beta5 - but first check that nothing it changes was a fix for something that
-- broke before", then "Do one more audit of these ideas". The audit's own test (tests/refill.lua): under each of these
-- settings, a run of changes, and every refill in place compared, piece by piece of the whole window, with the full
-- layout the window did before. Its first run found the refill wrong with Merge Stacks on (a merged row's "+1" and its
-- stacks stale, rows left after a stack had gone); the refill now gives every row the record a full layout would.

local run = dofile("tests/refill.lua")
run(check, {
	{ "By Bag, List, Sort: Off", { view = "list", grp = "bag", sort = "off" } },
	{ "By Bag, Icons, Merge Stacks on", { grp = "bag", mergeStacks = true } },
	{ "Combined, Icons", { grp = "none" } },
	{ "Combined, Icons, Sort: Off, Merge Stacks on", { grp = "none", sort = "off", mergeStacks = true } },
	{ "Sort: Newest", { sort = "newest" } },
	{ "Compact View", { compactCategories = true } },
	{ "Recent Items for 15 minutes, Merge Stacks on, List", { recentWindow = "15m", mergeStacks = true, view = "list" } },
	{ "With auction prices, List", { auctionPrices = true, view = "list" } },
	{ "With auction prices, Icons, Merge Stacks on", { auctionPrices = true, mergeStacks = true } },
	{ "The bank window, at the bank", { bankWindow = true } },
	{ "The bank window, List, Merge Stacks on", { bankWindow = true, bankView = "list", bankMerge = true } },
})
