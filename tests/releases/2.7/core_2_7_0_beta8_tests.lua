-- ======== 2.7.0-beta8: the 2.7 card says what the betas added (the production candidate) ========
-- Shweep, with beta7 tested well in the game (16 Dec): "can we add to What's new? as part of production, show me
-- suggested text first"; of the text shown, "yes can fold 4 into 3" and "keep the new ones". Words on the card only:
-- hiding the button is the button's own last sentence, and three items follow for the loot window, the Disenchant
-- Helper and the item menu's icons. Six items. (His word on the checking of it: "don't think we need a full run for
-- this ... this is words on the What's New card": this set and the sets that describe the card, no more.)
--   1. The six items, word for word, in the card's own rules.
--   2. The card as it opens: the heading and six lines; the pointer to 2.6 for those who never saw it.
--   3. The build.

local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	dofile("tests/controller.lua")(M, { uninstall = true })
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = o.seen or "2.6.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	n.version = "2.7.0-beta8"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	return n, M, settle
end

------------------------------------------------------------------------
-- 1. The six items
------------------------------------------------------------------------
do
	local n = boot()
	local WN = n.WhatsNew
	local e = (function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.0" then return x end end return { items = {} } end)(WN)   -- (by design since 2.7.2-beta3, Shweep: "let's have a card now for this in what's new w/ everything in this patch": 2.7.2's card is the first entry now, an update under 2.7's tab; 2.7's own is found by its version)
	check(e.v == "2.7.0" and e.heading == "A Holiday Gift - One More Update" and e.opens == nil, "2.7's card is the newest, under Shweep's heading, opening by itself as a release's does")
	check(#e.items == 6, "six items (" .. #e.items .. ")")
	check(e.items[1]:find("^|cfffac775Bind to Action Bar:|r ") and e.items[2]:find("^|cfffac775See Before You Choose:|r "), "the gamepad's two lead it, as they were")
	check(e.items[3] == "|cfffac775A Button for Blizzard's Bags:|r for the few other things only Blizzard's bags can do, click the new button at the top right of your bags and Blizzard's own bags open this once. Close them and BagSmith is back, with 'Open with the Bag Keybind' left just as you set it. To hide the button, turn on 'Hide the Blizzard's Bags Button' in Settings > General.",
		"the button's item ends with how to hide it (it was an item of its own)")
	check(e.items[4] == "|cfffac775Your Loot in Plain View:|r the loot window now stays in front of your bags, whether it's the game's own or another addon's. If the two share a spot on your screen, your loot is never hidden.",
		"then the loot window, word for word")
	check(e.items[5] == "|cfffac775Every Disenchant Counts:|r the Disenchant Helper now counts items you disenchant yourself, not only the ones started with its 'Disenchant' button, and it learns from them too.",
		"the Disenchant Helper, word for word")
	check(e.items[6] == "|cfffac775Icons in the Item Menu:|r every entry in an item's menu has its own icon now, so each one is quicker to spot.",
		"and the item menu's icons, word for word")
	local titles = {}
	for i, it in ipairs(e.items) do
		local title, body = it:match("^|cfffac775(.-):|r (.+)$")
		check(title ~= nil and body ~= nil and body:sub(1, 1) == body:sub(1, 1):lower() and body:sub(-1) == ".", "item " .. i .. ": a gold title, a body that starts lower-case and ends with a full stop")
		titles[#titles + 1] = title
	end
	check(not table.concat(titles, "|"):find("Hide It If You Like", 1, true), "no item of its own for hiding the button any more")
	local all = table.concat(e.items, " ") .. " " .. e.note .. " " .. e.art.caption
	check(not all:find("\226\128\148", 1, true) and not all:find("\226\128\147", 1, true), "no dashes between sentences")
	check(not all:find("add%-on") and not all:find("in a fight", 1, true) and not all:find("Gamepad", 1, true) and not all:find("game's bags", 1, true), "addon, gamepad, Blizzard's bags: the words players know")
	check(WN.Linkify(e.items[3]):find(WN.LINK_COLOR, 1, true) ~= nil, "Settings > General in the button's item is a link that opens Settings there")
	check(e.note:find("Happy holidays!", 1, true) and e.art.caption == "The new 'Blizzard's Bags' button, at the top right of your bags beside 'Global Inventory'.", "the note and the picture's line are as they were")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The card as it opens
------------------------------------------------------------------------
do
	local n, M, settle = boot({ seen = "2.6.0" })
	local WN = n.WhatsNew
	n.Window:Show(); settle()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and f.entries[f.sel].v == "2.7.0", "coming from 2.6.0: the card opens with the bags, on 2.7's notes")
	local shown = 0
	for _, s in ipairs(f.lines) do if s:IsShown() then shown = shown + 1 end end
	check(shown == 1 + 6, "the heading and six items (" .. shown .. " lines)")
	check(f.note:IsShown() and f.art.tex:IsShown(), "with the note and the button's picture")
	WN:Close(); settle()
	local n2, M2, settle2 = boot({ seen = "2.5.3" })
	local e2 = (function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.0" then return x end end return { items = {} } end)(n2.WhatsNew)
	local items = n2.WhatsNew:Items(e2)
	check(#items == 7 and items[7] == e2.remind.text, "coming straight from 2.5: one more line, the pointer to the 2.6 tab")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. The build
------------------------------------------------------------------------
do
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.7%.0%-beta[8-9]") or toc:find("\n## Version: 2%.7%.0%-beta%d%d") or toc:find("\n## Version: 2%.7%.%d+\n") or toc:find("\n## Version: 2%.7%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[8-9]") or toc:find("## Version: [3-9]%."), "the version: 2.7.0-beta8 or later")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
end
