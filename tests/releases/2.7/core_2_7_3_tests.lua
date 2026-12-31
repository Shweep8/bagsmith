-- ======== 2.7.3 (Shweep, 19 Dec US Eastern, after beta2: "all tested well ... need this fixed and go right to production") ========
-- The release: beta2, and one change his last test asked for. Beta1: the 'Blizzard's Bags' button's mouse click goes
-- through a secure button that presses the game's own bag bar buttons, so BagSmith's code calls none of the game's
-- bag functions (a player's report: after the button and a bank visit the game refused protected item uses until a
-- /reload). Beta2: 'Dim Junk' dims every grey item; the helpers' lists go row by row with a gamepad, and the
-- Disenchant Helper's 'Results' and 'Close' are reached from its list; a What's New card for the patch.
-- The release's own change, his words: "did notice this one issue in DE helper if no AH data where all this text
-- shows up about no price yet, that looks terrible. we need to fix this. a simple ? with a tool tip that uses less
-- space is better." With his screenshot: "no price yet" in the list's AH and Mats columns, "No price y..." cut short
-- in Rec. Action, and on the item's own lines "AH no price yet   Mats no price yet" running into the likely results
-- beside them, with "No price yet for Vision Dust" under it. Core/Disenchant.lua: DE.NO_PRICE ("?") in those columns
-- and on the values line; nothing on the recommendation line; the item's tooltip (DE:RowTip, its row's and the item
-- panel's) says what each ? stands for, the item's own price, a material's, or both.
-- This set pins the release itself: the version, the changelog's 2.7.3 section as shipped, the card, what someone
-- updating from 2.7.2 finds, and the ?.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.7.3" or ver:find("^2%.7%.[4-9]%d*$") or ver:find("^2%.7%.[4-9]%d*%-beta%d+$") or ver:find("^2%.7%.%d%d+") or ver:find("^2%.[8-9]") or ver:find("^2%.%d%d") or ver:find("^[3-9]%."),
	"the TOC's version is 2.7.3, not a beta (or a later release, or a later patch's beta): " .. ver)
check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")

------------------------------------------------------------------------
-- The changelog's 2.7.3 section, as shipped
------------------------------------------------------------------------
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.7%.3\n(.-)\n## 2%.7%.2\n")
check(top ~= nil and not log:find("## 2%.7%.3%-beta"), "one 2.7.3 section, right above 2.7.2, no beta sections")
top = "\n" .. (top or "")
local ch, fx = top:find("\nChanged:\n", 1, true), top:find("\nFixed:\n", 1, true)
check(ch and fx and ch < fx and not top:find("\nNew:\n", 1, true), "Changed, then Fixed (a patch: nothing under New)")
local function count(a, b) local c = 0; for _ in top:sub(a, b):gmatch("\n%- ") do c = c + 1 end return c end
check(ch and fx and count(ch, fx) == 3 and count(fx, #top) == 3, ("three changed, three fixed (%d, %d)"):format(ch and fx and count(ch, fx) or -1, ch and fx and count(fx, #top) or -1))
local flat = top:gsub("\n  ", " ")
for _, s in ipairs({
	"\n- 'Dim Junk' now dims every grey item, also ones a vendor won't buy, such as a note you can read.",
	"They already sat in the Junk section, but stayed in full color beside the junk around them.",
	"The coin on junk and 'Sell All Junk' are unchanged: they still cover grey items a vendor buys, and anything you marked as junk.",
	"\n- In the Disenchant Helper, a price that isn't known yet now shows as a ? instead of a few words that didn't fit their columns.",
	"Hover the item to see which price is missing and how to get it.",
	"\n- What's New has a card for this update, on its own button under the 2.7 tab.",
	"\n- After using the 'Blizzard's Bags' button with the mouse and then visiting the bank, the game could refuse to use some items until a /reload, such as learning a recipe or putting a shield spike on a shield.",
	"BagSmith no longer causes this. The button still opens Blizzard's bags in one click.",
	"If you hold a modifier key or have an item on your pointer when you click it, it asks you to press your bag key instead.",
	"\n- With a gamepad, Up and Down in the Loot Helper, the Disenchant Helper and their lists (both Exclusion Lists and Protected Items) now always go through the list row by row, all the way to its end.",
	"Before, Down could leave the list early if you had scrolled it with the mouse wheel, or if the Disenchant Helper was sized very short.",
	"\n- With a gamepad, Down from the Disenchant Helper's last row now goes to 'Results' instead of round to the top of the window, and Up from 'Results' or 'Close' goes back to the list.",
}) do check(flat:find(s, 1, true) ~= nil, "the entry: " .. s:gsub("^\n%- ", ""):sub(1, 60)) end
local long, dash, gt = false, false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	if line:find("^%s*>") then gt = true end
end
check(not long and not dash and not gt, "no line over 116 characters, no em or en dashes, none starting with >")
check(not flat:find("'Settings", 1, true) and not flat:find("\"Settings", 1, true), "Settings paths not quoted")
check(not flat:find("in a fight", 1, true) and not flat:find("add%-on") and not flat:find("game's bags", 1, true) and not flat:find("GamePad", 1, true) and not flat:find("no price yet", 1, true), "the words players know")

------------------------------------------------------------------------
-- The card, as shipped
------------------------------------------------------------------------
local ITEMS = {
	"|cfffac775Your Items After a Bank Visit:|r after using the 'Blizzard's Bags' button and then visiting the bank, the game could refuse to use some items until a /reload, like learning a recipe or putting a spike on a shield. BagSmith no longer causes this, and the button still opens Blizzard's bags in one click.",
	"|cfffac775All Your Grey Items Dimmed:|r with 'Dim Junk' on, every grey item is dimmed now, even ones a vendor won't buy. The coin still marks only what 'Sell All Junk' will sell.",
	"|cfffac775Helper Lists with a Gamepad:|r in the Loot Helper and the Disenchant Helper, Up and Down now always go through the list row by row. In the Disenchant Helper, Down from the last row goes to 'Results', and Up from there goes back to the list.",
	"|cfffac775A Tidier Disenchant Helper:|r a price that isn't known yet now shows as a ?, instead of words that didn't fit. Hover the item to see which price is missing and how to get it.",
}
local function boot(seen, prof)
	package.loaded.mock = nil
	local M = require("mock")
	for b, size in pairs({ [0] = 16, [1] = 6 }) do M.sizes[b] = size end
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = seen, whatsNewButtonSeen = seen, whatsNewPatchSeen = { [seen] = true } }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.7.3"   -- (the mock has no TOC: the release this card is for)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	return n, M
end
do
	local n, M = boot("2.7.2")
	local WN = n.WhatsNew
	local card = (function(W, v) for _, x in ipairs(W.ENTRIES) do if x.v == v then return x end end return { items = {} } end)(WN, "2.7.3")   -- (by design since 2.7.4-beta1: 2.7.4's card above it)
	check(card.v == "2.7.3" and card.heading == "BagSmith 2.7.3" and #card.items == 4, "the 2.7.3 card: four items")
	for i, want in ipairs(ITEMS) do check(card.items[i] == want, "item " .. i .. ", as shipped: " .. tostring(card.items[i]):sub(1, 70)) end
	check(card.opens == nil and card.note == nil and card.art == nil, "an update's card: no note, no picture, and it does not open by itself")
	local text = table.concat(card.items, " ")
	check(not text:find("\226\128\148") and not text:find("\226\128\147") and not text:find(" %- ") and not text:find('"', 1, true), "no dashes, no double quotes")
	for i, t in ipairs(card.items) do check(t:find("^|cfffac775[A-Z][^|]-:|r %l") ~= nil, "item " .. i .. ": a title in the cards' gold, then its words from a small letter") end
	local tabs = WN:Tabs()
	check(tabs[1].primary.v == "2.7.0" and tabs[1].heading == "A Holiday Gift - One More Update" and #tabs[1].patches == 2 and tabs[1].patches[1] == card and tabs[1].patches[2].v == "2.7.2", "its own button under the 2.7 tab, before 2.7.2's; the tab still reads as 2.7's card")
	check(not WN:Pending() and WN:UnseenOpener() == nil, "someone updating from 2.7.2 is shown no card by itself")
	ToggleAllBags(); M.runTimers(); M.runTimers()
	check(not (BagSmithWhatsNew and BagSmithWhatsNew:IsShown()), "the bags open: no card")
	check(WN:PatchNew(card) == true and WN:ButtonNew() == true, "NEW on its button and on Settings' What's New button, until it is opened")
	WN:ShowLatest(); M.runTimers(); WN:SelectPatch(1); M.runTimers()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and f.sub == 1 and WN:PatchNew(card) == false, "opened: its notes show, and its NEW is cleared")
	WN:Close(); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
	local n6 = boot("2.6.0")
	check(n6.WhatsNew:Pending() and n6.WhatsNew:UnseenReleases()[1].v == "2.7.0", "someone coming straight from 2.6.0 still sees the 2.7 card once")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- The ? in the Disenchant Helper
------------------------------------------------------------------------
-- His case: Auctionator installed, no scan yet, so no auction price for anything.
local function bootDE(prices, items)
	package.loaded.mock = nil
	local M = require("mock")
	for i, it in ipairs(items) do M.put(0, i, it) end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", deEnabled = true } }, whatsNewSeen = "9.9.9", quickOffered = true }
	_G.IsSpellKnown = function(id) return id == 13262 end
	_G.GetNumSkillLines = function() return 2 end
	_G.GetSkillLineInfo = function(i) if i == 1 then return "Professions", true end return "Enchanting", false, nil, 150 end
	_G.GetSpellInfo = function(id) if id == 13262 then return "Disenchant" end end
	_G.RegisterStateDriver = function() end
	_G.UnregisterStateDriver = function() end
	_G.Auctionator = { API = { v1 = {
		GetAuctionPriceByItemLink = function(_, link) local id = tonumber(link:match("item:(%d+)")); return id and prices[id] end,
		GetAuctionPriceByItemID = function(_, id) return prices[id] end,
		GetAuctionAgeByItemLink = function() return nil end,
	} } }
	local MATNAMES = { [10940] = "Strange Dust", [10938] = "Lesser Magic Essence", [10998] = "Lesser Astral Essence", [10978] = "Small Glimmering Shard", [11083] = "Soul Dust", [11137] = "Vision Dust", [11082] = "Greater Astral Essence", [11084] = "Large Glimmering Shard" }
	local realInfo = C_Item.GetItemInfo
	C_Item.GetItemInfo = function(link) local id = tonumber(tostring(link):match("item:(%d+)")) or link; if MATNAMES[id] then return MATNAMES[id] end return realInfo(link) end
	GameTooltip.ClearLines = GameTooltip.ClearLines or function(self) self.lines = {} end   -- (the mock's tooltip has none)
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Disenchant:Show(); M.runTimers(); M.runTimers()
	return n, M, n.Disenchant
end
local ITEMS_DE = {
	{ id = 7101, name = "Sentinel Gloves", q = 2, count = 1, class = 4, subclass = 2, price = 2243, ilvl = 33, equip = "INVTYPE_HAND" },
	{ id = 7102, name = "Huntsman's Cape", q = 2, count = 1, class = 4, subclass = 1, price = 2919, ilvl = 30, equip = "INVTYPE_CLOAK" },
}
local function rowsOf(DE)
	local out = {}
	for _, r in ipairs(DE.frame.rows or {}) do if r:IsShown() and r.entry then out[#out + 1] = r end end
	return out
end
local function tipText() return table.concat(GameTooltip.lines or {}, "\n") end
do
	local n, M, DE = bootDE({}, ITEMS_DE)
	local f = DE.frame
	local rows = rowsOf(DE)
	check(f and f:IsShown() and #rows == 2 and DE.current ~= nil, "(setup) the helper, two items, no auction price for anything (" .. #rows .. ")")
	check(DE.NO_PRICE == "?" and DE.VERDICT_TEXT.unknown == "?", "a price not known yet is a ?, and so is the recommendation it leaves open")
	for i, r in ipairs(rows) do
		local e = r.entry
		check(e.ah == nil and e.verdict == "unknown", "(setup) row " .. i .. ": no auction price, no recommendation")
		check(r.cells[3].text == DE.Money(e.vendor), "row " .. i .. ": the vendor price, as before")
		check(r.cells[4].text == "?" and r.cells[5].text == "?" and r.cells[6].text == "?", ("row %d: AH, Mats and Rec. Action each a ? (%s, %s, %s)"):format(i, tostring(r.cells[4].text), tostring(r.cells[5].text), tostring(r.cells[6].text)))
	end
	local values = f.cur.values.text or ""
	check(values == ("Vendor %s   AH ?   Mats ?"):format(DE.Money(DE.current.vendor)), "the item's own line: Vendor, then AH ? and Mats ? (" .. values .. ")")
	check((f.cur.verdict.text or "") == "", "and nothing on the line under it (it said No price yet for the material): " .. tostring(f.cur.verdict.text))
	-- nothing in the helper's main view says no price yet any more
	local said = {}
	local function scan(fr, depth)
		if depth > 8 or not fr then return end
		for _, rgn in ipairs({ fr.GetRegions and fr:GetRegions() }) do
			if rgn.IsShown and rgn:IsShown() and type(rgn.text) == "string" and rgn.text:lower():find("no price yet", 1, true) then said[#said + 1] = rgn.text end
		end
		for _, c in ipairs({ fr.GetChildren and fr:GetChildren() }) do if c.IsShown and c:IsShown() then scan(c, depth + 1) end end
	end
	scan(f, 0)
	check(#said == 0, "no text in the helper says no price yet (" .. table.concat(said, " | ") .. ")")
	-- the tooltip: what each ? stands for
	local r1 = rows[1]
	r1:GetScript("OnEnter")(r1)
	local tip = tipText()
	check(GameTooltip.shown and tip:find(DE.NO_PRICE_TIP, 1, true) ~= nil, "hovering the row: the tooltip says a ? means there's no price yet")
	check(tip:find(n.AH:NoPriceText(r1.entry.name), 1, true) ~= nil, "it names the item's own price as missing, with how to get it")
	check(r1.entry.matsWhy == "no-price" and tip:find(n.AH:NoPriceText(DE.MatName(r1.entry.missing)), 1, true) ~= nil, "and the material's (it said one of the two)")
	check(tip:find("run an Auctionator scan", 1, true) ~= nil, "with Auctionator's own way to scan")
	GameTooltip:Hide()
	f.cur.hover:GetScript("OnEnter")(f.cur.hover)
	check(GameTooltip.shown and tipText():find(DE.NO_PRICE_TIP, 1, true) ~= nil, "hovering the item's own lines, where its ? marks are: the same tooltip")
	GameTooltip:Hide()
	check(DE.NO_PRICE_TIP == "A ? means there's no price yet:", "the tooltip's line, word for word")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- prices known: money, as before, and no ? anywhere; the tooltip has no no-price line
	local prices = { [7101] = 5000, [7102] = 6000, [10940] = 120, [10938] = 300, [10998] = 700, [10978] = 800, [11083] = 150, [11137] = 400, [11082] = 900, [11084] = 1000, [10939] = 500, [11134] = 600, [11135] = 900, [11174] = 1100, [11175] = 1300, [11138] = 1200, [11139] = 1400, [11176] = 500, [11177] = 2500, [11178] = 3000 }
	local n, M, DE = bootDE(prices, ITEMS_DE)
	local rows = rowsOf(DE)
	check(#rows == 2, "(setup) with prices: two items")
	for i, r in ipairs(rows) do
		check(r.cells[4].text == DE.Money(r.entry.ah) and r.cells[4].text ~= "?", "row " .. i .. ": its auction price in money")
		if r.entry.mats then check(r.cells[5].text == DE.Money(r.entry.mats) and r.cells[6].text ~= "?", "row " .. i .. ": its materials in money, and a recommendation") end
	end
	rows[1]:GetScript("OnEnter")(rows[1])
	check(not tipText():find(DE.NO_PRICE_TIP, 1, true), "the tooltip has no line about a missing price")
	GameTooltip:Hide()
	check(not (DE.frame.cur.values.text or ""):find("?", 1, true), "the item's line has no ?")
	check((n.errors or 0) == 0, "with prices: no errors")
end
do
	-- no price addon at all: dashes, as before; no ?
	local n, M, DE = bootDE({}, ITEMS_DE)
	_G.Auctionator = nil; DE:Refresh(); M.runTimers()
	local rows = rowsOf(DE)
	check(#rows == 2 and rows[1].cells[4].text == "-" and rows[1].cells[5].text == "-", "without a price addon: dashes in AH and Mats, as before")
	rows[1]:GetScript("OnEnter")(rows[1])
	check(tipText():find(DE.NO_AUCTIONATOR, 1, true) ~= nil and not tipText():find(DE.NO_PRICE_TIP, 1, true), "the tooltip says to install one, as before, and nothing about a ?")
	GameTooltip:Hide()
	check((n.errors or 0) == 0, "without a price addon: no errors")
end
do
	local de = dofile("tests/plainwords.lua")(slurp("BagSmith/Core/Disenchant.lua")):gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
	check(select(2, de:gsub('"no price yet"', "")) == 1 and de:find('m.value and coins(m.value) or "no price yet"', 1, true) ~= nil, "the words are left only in the Results view, where its value column has room")
	check(not de:find('"No price yet for %s"', 1, true), "the recommendation line no longer names the material")
end
