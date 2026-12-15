-- ======== 2.6.0-beta5: the layout kept when nothing moves, checked against a full layout (part 1 of 2) ========
-- Shweep: "yes add all three perf ideas to beta5 - but first check that nothing it changes was a fix for something that
-- broke before", then "Do one more audit of these ideas". The audit's own test (tests/refill.lua): under each of these
-- settings, a run of changes, and every refill in place compared, piece by piece of the whole window, with the full
-- layout the window did before. Its first run found the refill wrong with Merge Stacks on (a merged row's "+1" and its
-- stacks stale, rows left after a stack had gone); the refill now gives every row the record a full layout would.

local run = dofile("tests/refill.lua")
run(check, {
	{ "Modern, Icons, By Section", {} },
	{ "Classic, Icons, By Section", { skin = "classic" } },
	{ "Modern, List, By Section", { view = "list" } },
	{ "Merge Stacks on", { mergeStacks = true } },
	{ "Merge Stacks on, List", { mergeStacks = true, view = "list" } },
	{ "Recent Items off", { recentSection = false } },
	{ "Merge Stacks on, Recent Items off", { mergeStacks = true, recentSection = false } },
})
