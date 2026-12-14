-- ======== 2.5.0-beta22: a Library Books section, and a Tooltip rule for custom sections ========
-- BearAE on Discord (7 Dec): "library collection books are "Reagents" and I'm not sure how I would fix that one".
-- Shweep's tooltips of three (Mummies: A Guide to the Unsavory Undead, Everyday Etiquette, Nar'thalas Almanac, Vol. 74;
-- BoP, Unique, no "Use:" line): each description ends "A fine addition to any library's collection." (one with two
-- spaces before "A fine"). His answers: a built-in "Library Books" section, "yes, and yes 2.5"; a "Tooltip contains"
-- rule for custom sections, "yes for 2.5". Then (12 Dec): "build beta22 with library books and tooltip contains".
-- Core/Usability.lua: U:TooltipText, U:TooltipHas, U.Words, U:TextWaiting (an item's tooltip as plain words, kept per
-- item; left alone after U.TEXT_TRIES unanswered reads until its data arrives). Core/Classify.lua: ns:IsLibraryBook,
-- read only for an item that would be in Reagents. Core/Settings.lua: ns.CATS, CAT_LABEL, the default section order
-- and a saved order's place for it (after Reagents). Core/Sections.lua: S.BUILTIN. Core/Rules.lua: R.KEYS.tip.
-- Frames/RuleList.lua: Tooltip on the Add a Rule list.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function pump(M) for _ = 1, 20 do M.runTimers() end end

-- the game's tooltips, by item: lines as C_TooltipInfo gives them (nil: not sent yet)
local TIPS, reads = {}, {}
local BOOK = { lines = { { leftText = "Everyday Etiquette" }, { leftText = "Binds when picked up" }, { leftText = "Unique" },
	{ leftText = "|cffffd100\"Manners maketh the dwarf.  A fine addition to any library's collection.\"|r" } } }
local function tipFor(id) return TIPS[id] end
local function boot(prof, extra)
	package.loaded.mock = nil
	local M = require("mock")
	_G.C_TooltipInfo = { GetHyperlink = function(link)
		local id = tonumber(tostring(link):match("item:(%d+)"))
		if id then reads[id] = (reads[id] or 0) + 1 end
		return id and tipFor(id) or { lines = {} }
	end }
	M.sizes[0] = 16
	M.put(0, 1, { id = 70001, name = "Everyday Etiquette", q = 1, count = 1, class = 15, subclass = 1, type = "Miscellaneous", sub = "Reagent", bind = 1 })
	M.put(0, 2, { id = 70002, name = "Nar'thalas Almanac, Vol. 74", q = 2, count = 1, class = 5, subclass = 0, type = "Reagent", sub = "Reagent", bind = 1 })
	M.put(0, 3, { id = 17031, name = "Rune of Teleportation", q = 1, count = 5, class = 15, subclass = 1, type = "Miscellaneous", sub = "Reagent" })
	M.put(0, 4, { id = 70004, name = "A Curious Note", q = 1, count = 1, class = 15, subclass = 4, type = "Miscellaneous", sub = "Other" })
	M.put(0, 5, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth" })
	M.put(0, 6, { id = 70006, name = "Torn Library Page", q = 0, count = 1, class = 15, subclass = 1, type = "Miscellaneous", sub = "Reagent" })
	for k, f in pairs(extra or {}) do f(M) end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); pump(M)
	return n, M
end
local function recOf(n, id) for _, r in ipairs(n.items or {}) do if r.itemID == id then return r end end end
local function resetTips()
	TIPS = {
		[70001] = BOOK,
		[70002] = { lines = { { leftText = "Nar'thalas Almanac, Vol. 74" }, { leftText = "Item Level 50" }, { leftText = "A fine addition to any library's collection." } } },
		[17031] = { lines = { { leftText = "Rune of Teleportation" }, { leftText = "Max Stack: 20" } } },
		[70004] = { lines = { { leftText = "A Curious Note" }, { leftText = "A fine addition to any library's collection." } } },
		[2589] = { lines = { { leftText = "Linen Cloth" }, { leftText = "Max Stack: 20" } } },
		[70006] = { lines = { { leftText = "Torn Library Page" }, { leftText = "A fine addition to any library's collection." } } },
	}
	reads = {}
end

------------------------------------------------------------------------
-- 1. Library Books: the books leave Reagents
------------------------------------------------------------------------
do
	resetTips()
	local n, M = boot()
	check(n.CAT_LABEL.LibraryBooks == "Library Books" and n.Sections:Label("LibraryBooks") == "Library Books", "the section is called Library Books")
	check(recOf(n, 70001).cat == "LibraryBooks", "a Miscellaneous: Reagent book whose tooltip ends \"A fine addition to any library's collection.\" (two spaces before it, in a color): Library Books")
	check(recOf(n, 70002).cat == "LibraryBooks", "one the game types Reagent: Library Books too")
	check(recOf(n, 17031).cat == "Reagents", "a reagent without those words stays in Reagents")
	check(recOf(n, 70004).cat == "Other", "an item that would not be in Reagents is never read for it (Other stays Other)")
	check((reads[70004] or 0) == 0 and (reads[2589] or 0) == 0, "only items that would be in Reagents have their tooltip read")
	check(recOf(n, 70006).cat == "Junk", "a grey one is still junk")
	check(n.Sections:CanTake("LibraryBooks"), "an item can be moved into Library Books, as into any built-in section")
	-- read once, kept
	local before = reads[70001] or 0
	n.Sections:Reapply(); n:RefreshViews(true); pump(M)
	check((reads[70001] or 0) == before, "a book's tooltip is read once, then kept (" .. tostring(before) .. ", " .. tostring(reads[70001]) .. ")")
	-- the lists it belongs to
	local B = n.Sections.BUILTIN
	local r, l
	for i, id in ipairs(B) do if id == "Reagents" then r = i elseif id == "LibraryBooks" then l = i end end
	check(r and l == r + 1, "the built-in sections: Library Books right after Reagents")
	local o = n.db.laneOrder
	check(n.IndexOf(o, "LibraryBooks") == n.IndexOf(o, "Reagents") + 1, "Section Order: right after Reagents for a new player")
	local cats = n.IndexOf(n.CATS, "LibraryBooks")
	check(cats and n.CATS[cats - 1] == "Reagents", "and among the item sections a filter offers")
	check((n.errors or 0) == 0, "Library Books: no errors")
end
do
	-- an update: a saved Section Order gets Library Books right after Reagents, wherever you put Reagents
	resetTips()
	local n = boot({ laneOrder = { "~recent", "~fav", "Reagents", "Gear", "Consumables", "TradeGoods", "Recipes", "Quest", "Tokens", "Other", "Junk", "~all", "~ky", "~rb", "~gs" } })
	local o = n.db.laneOrder
	check(n.IndexOf(o, "Reagents") == 3 and n.IndexOf(o, "LibraryBooks") == 4 and n.IndexOf(o, "Gear") == 5, "an update: your own order kept, Library Books joins right after Reagents (" .. table.concat(o, ",") .. ")")
	local count = 0
	for _, id in ipairs(o) do if id == "LibraryBooks" then count = count + 1 end end
	check(count == 1, "and only once")
end
do
	-- the tooltip not sent yet: Reagents for now, Library Books once the game sends the item's data
	resetTips()
	TIPS[70001] = { lines = { { leftText = "Everyday Etiquette" } } }   -- (only the name: still loading)
	TIPS[70007] = { lines = { { leftText = "Lost Folio" } } }   -- (and one whose tooltip never comes)
	local n, M = boot(nil, { function(M) M.put(0, 7, { id = 70007, name = "Lost Folio", q = 1, count = 1, class = 15, subclass = 1, type = "Miscellaneous", sub = "Reagent" }) end })
	check(recOf(n, 70001).cat == "Reagents", "its tooltip still loading: in Reagents for now")
	local tries = n.Usability.TextTries()[70001] or 0
	check(tries >= 1 and tries <= n.Usability.TEXT_TRIES, "it was asked about, and will be again (" .. tries .. ")")
	-- unanswered: after a few reads it is left alone until its data arrives
	for _ = 1, 6 do n.Sections:Reapply(); n:RefreshViews(true); M.fire("BAG_UPDATE_DELAYED"); pump(M) end
	local r0 = reads[70001] or 0
	for _ = 1, 4 do n.Sections:Reapply(); n:RefreshViews(true); M.fire("BAG_UPDATE_DELAYED"); pump(M) end
	check((reads[70001] or 0) == r0 and r0 <= n.Usability.TEXT_TRIES + 1, "never answered: read a few times, then left alone (" .. r0 .. " reads)")
	TIPS[70001] = BOOK
	M.fire("GET_ITEM_INFO_RECEIVED", 70001); pump(M)
	check(recOf(n, 70001).cat == "LibraryBooks", "its data arrives: read again, and into Library Books")
	-- one that never sends a tooltip, however often its data comes: settled after a few, never rescanned for ever
	check(recOf(n, 70007).cat == "Reagents", "(setup) a book whose tooltip never comes: in Reagents")
	local scans = 0
	local realScan = n.Scan
	n.Scan = function(...) scans = scans + 1; return realScan(...) end
	for _ = 1, 8 do M.fire("GET_ITEM_INFO_RECEIVED", 70007); pump(M) end
	local early = scans
	for _ = 1, 8 do M.fire("GET_ITEM_INFO_RECEIVED", 70007); pump(M) end
	n.Scan = realScan
	check(scans == early and early >= 1 and early <= n.Usability.TEXT_RESETS + 2, "an item whose tooltip never comes: rescanned a few times at most, then settled (" .. early .. ", " .. scans .. ")")
	check((n.errors or 0) == 0, "waiting: no errors")
end

------------------------------------------------------------------------
-- 2. The tooltip as words
------------------------------------------------------------------------
do
	resetTips()
	local n = boot()
	local U = n.Usability
	local text = U:TooltipText(recOf(n, 70001))
	check(type(text) == "string" and text:find("manners maketh the dwarf. a fine addition to any library's collection.", 1, true) ~= nil,
		"every line, colors out, spaces run together, lower case (" .. tostring(text) .. ")")
	check(type(text) == "string" and not text:find("|c", 1, true) and not text:find("|r", 1, true) and not text:find("  ", 1, true), "no color codes left, no double spaces")
	check(U:TooltipHas(recOf(n, 70001), "LIBRARY'S   Collection") == true and U:TooltipHas(recOf(n, 70001), "mount") == false, "words typed any way match; others don't")
	check(U.Words("  A   Fine\taddition ") == "a fine addition", "typed words: spaces run together, trimmed, lower case")
	TIPS[17031] = { lines = {} }
	U.TextTries()[17031] = nil
	check(U:TooltipText({ itemID = 17032, link = "item:17032" }) == nil, "nothing sent: not known (nil), never an empty answer")
end

------------------------------------------------------------------------
-- 3. The Tooltip rule for custom sections
------------------------------------------------------------------------
do
	resetTips()
	local n, M = boot()
	local R = n.Rules
	local def = R.KEYS.tip
	check(def and def.label == "Tooltip" and def.text and def.verbs[1] == "contains" and def.verbs[2] == "does not contain", "a Tooltip rule: contains, or does not contain, words you type")
	check(n.IndexOf(R.MORE_KEYS, "tip") ~= nil, "among the item's facts a rule can use")
	local src = slurp("BagSmith/Frames/RuleList.lua")
	check(src:find('{ k = "tip", hint = ', 1, true) ~= nil, "on the Add a Rule list, under About the item")
	local function one(v, neg) return R.Clean({ mode = "all", rows = { { k = "tip", v = v, n = neg } } }) end
	local rules = one({ "Fine Addition" })
	check(rules and R:RowText(rules.rows[1]) == 'Tooltip contains "Fine Addition"', "it reads as written: " .. tostring(rules and R:RowText(rules.rows[1])))
	check(R:Fits(rules, recOf(n, 70001)) and R:Fits(rules, recOf(n, 70004)) and not R:Fits(rules, recOf(n, 17031)), "whatever the capitals: the books and the note fit, the rune doesn't")
	check(R:Fits(one({ "max stack" }, true), recOf(n, 70001)) and not R:Fits(one({ "max stack" }, true), recOf(n, 17031)), "does not contain: the other way round")
	check(R:Fits(one({ "nothing here", "library" }), recOf(n, 70002)), "one of several phrases is enough")
	check(not one({ ("x"):rep(41) }) and not one({ "a|cffff0000b" }) and one({ ("x"):rep(40) }) ~= nil, "a phrase of up to 40 letters, never a color code")
	-- a section from it files the items
	local sec = n.Sections:CreateWithRules("Collection", rules); pump(M)
	check(recOf(n, 70001).cat == sec and recOf(n, 70004).cat == sec and recOf(n, 17031).cat ~= sec, "a custom section with it takes what fits")
	-- each item's tooltip read once, however often the sections are looked at again
	local once = reads[2589] or 0
	for _ = 1, 3 do n.Sections:Reapply(); n:RefreshViews(true); pump(M) end
	check(once == 1 and (reads[2589] or 0) == 1, "every item's tooltip read once for the rule, then kept (" .. once .. ", " .. tostring(reads[2589]) .. ")")
	-- an item whose tooltip isn't known fits neither way, until it is
	local cold = { itemID = 70099, link = "item:70099", name = "Unread Book" }
	TIPS[70099] = { lines = {} }
	check(not R:Fits(rules, cold) and not R:Fits(one({ "fine addition" }, true), cold), "a tooltip not sent yet fits neither way: it waits")
	check((n.errors or 0) == 0, "the Tooltip rule: no errors")
end

------------------------------------------------------------------------
-- 5. A campfire or a sleeping bag with a controller: Use again puts it down at your feet (since 2.5.0-beta23: the mouse)
------------------------------------------------------------------------
-- The same tester on beta18 and later (12 Dec): "Can't place sleeping bag and campfire ... after using placeable items
-- you get aura but pressing X don't start placing it and game keep saying "you don't have target to attack"", "cursor
-- is gloving so you then put bag/campfire by mouse". Using the item again (the plain item action) looked for a target.
do
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	M.put(0, 1, { id = 3001, name = "Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 })
	M.put(0, 3, { id = 45001, name = "Sleeping Bag", q = 1, count = 1, stack = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 0 })
	M.put(0, 7, { id = 45002, name = "Basic Campfire Kit", q = 1, count = 3, stack = 20, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 0 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	local C, V = n.Controller, n.Window.main
	local function settle() for _ = 1, 4 do M.runTimers() end end
	local function bound(key) local b = pad.bindings[key]; return b and (b.name or b.cmd) or nil end
	local function find(id) for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == id then return b end end end
	local function useAndClose(id)
		if not V.frame:IsShown() then ToggleAllBags(); settle() end
		pad.select(V.frame, find(id)); settle()
		pad.press("PAD3")
		pad.targeting, pad.place = true, true
		M.fire("CURRENT_SPELL_CAST_CHANGED")
		ToggleAllBags(); settle()
	end
	local function done() pad.targeting, pad.place = nil, nil; M.fire("CURRENT_SPELL_CAST_CHANGED"); settle() end
	-- (by design since 2.5.0-beta23, Shweep on beta22: "now no way to drop it onto the ground to use"; his chat tests
	-- showed no macro puts it down on Forever, "/use [@player]" among them, and players report the same: the place
	-- button is gone, Use is the game's own while it waits, and the prompt says the mouse puts it down)
	useAndClose(45001)
	check(not V.frame:IsShown() and bound("PAD3") == nil, "the sleeping bag waits, the bags closed: Use is the game's own, no place button")
	check(_G.BagSmithControllerPlace == nil and C.PLACE_MACRO == nil, "(BagSmith has no place button or macro at all)")
	check(bound("PAD2") == C.STOP_BUTTON, "Back still cancels it")
	done()
	check(bound("PAD2") == nil, "put down: Back is the game's again")
	check((n.errors or 0) == 0, "placing: no errors")
end

------------------------------------------------------------------------
-- 6. About & Support: Special Thanks, for legendiguess's controller testing
------------------------------------------------------------------------
-- Shweep (12 Dec): "Want to make sure a credit is added as a new part of about under contribs that is general credits
-- "Special Thanks" for final version for legendiguess and how much help they were with testing gamepad".
for _, skin in ipairs({ "modern", "classic" }) do
	resetTips()
	local n, M = boot({ skin = skin })
	local P = n.SettingsPanel
	local function plain(t) return (tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
	P:Show(); P:ShowPage("about"); pump(M)
	local a
	for _, w in ipairs(P.pools.about or {}) do if w:IsShown() then a = w end end
	check(a and a.contribHead.text == "Contributors" and a.thanksHead and a.thanksHead.text == "Special Thanks", skin .. ": About has Special Thanks of its own, after Contributors")
	local last = a and a.contribs[#a.contribs]
	local function y(fs) local p = fs and fs.points and fs.points[1]; return p and p[#p] end
	local cy, hy = y(last), y(a and a.thanksHead)
	check(cy and hy and hy < cy, skin .. ": below the last contributor (" .. tostring(cy) .. ", " .. tostring(hy) .. ")")
	local line = a and a.thanks and a.thanks[1]
	local said = line and plain(line.text):gsub("%s+", " ")
	-- (Shweep on the first wording: "Can be more simple name followed by - GamePad Testing")
	-- (by design since 2.5.0-beta23, Shweep: "Gamepad with a lowercase p next time")
	check(line and said == "legendiguess - Gamepad Testing"
		and line.text:find("^|cff8cc8fflegendiguess|r %- Gamepad Testing$"), skin .. ": legendiguess, in the names' color, then \"- Gamepad Testing\" (" .. tostring(said) .. ")")
	check(#P.SPECIAL_THANKS == 1 and #P.CONTRIBUTORS == 2, skin .. ": (Contributors as they were: Jeor, Teozard)")
	check(line and not line.text:find("\226\128\148"), skin .. ": no long dash")
	check((n.errors or 0) == 0, skin .. ": About: no errors")
end
do
	local src = slurp("BagSmith/Frames/SettingsPanel.lua")
	check(src:find("special thanks jeor teozard legendiguess", 1, true) ~= nil, "Settings' search finds the page by Special Thanks and by the name")
end

------------------------------------------------------------------------
-- 4. The notes and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(flat:find("Library Books", 1, true) ~= nil, "the notes: the Library Books section")
	check(flat:find("Tooltip", 1, true) ~= nil and flat:find("contains", 1, true) ~= nil, "the notes: the Tooltip rule")
	-- (by design since 2.5.0-beta23: the mouse puts it down)
	check(RELEASED_25 or flat:find("the game only lets your mouse put it down", 1, true) ~= nil, "the notes: a campfire, put down with the mouse")   -- (by design since 2.5.0: RELEASED_25)
	check(flat:find("Special Thanks: legendiguess", 1, true) ~= nil, "the notes: Special Thanks for legendiguess")
	check(not flat:find("%f[%a][ABXY]%f[%A]") and not flat:find("LT", 1, true) and not flat:find("RT", 1, true), "no button letters")
	local toc = slurp("BagSmith/BagSmith.toc")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 22, "the version: 2.5.0-beta22 (or a later beta)")   -- (by design since 2.5.0: RELEASED_25)
end
