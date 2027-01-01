-- ======== 2.0.0-beta8: the Loot Helper and Disenchant Helper pages of Settings, redone ========
-- The Settings redesign reaches the last pages. This set is the two under Helpers that are not Automations: Loot Helper
-- and Disenchant Helper, to the pattern Shweep settled with the mockup (as every page since beta1):
--   the page's name is a title row, as on every other page now (these two led with a heading that carried their name
--   and icon, and had no title); then one line saying what the page is for; a plain card with what most players set;
--   a quiet More; and the rest in folded More cards that say in a line what they hold.
--   Loot Helper: its switch, Rank Suggestions By and the two Ask switches on the plain card; its two lists, Loot
--   Exclusion List and Protected Items, folded, each saying how many items it has; and how the helper decides, which
--   was a sub-heading and three long texts in the middle of the page, as a callout at its foot: What Shows Up First.
--   Disenchant Helper: its switch and the button that opens it on the plain card; What It Suggests (the five settings
--   that sat indented under the switch, none indented now), DE Exclusion List, Learned Results and Opt-in folded.
-- Nothing saved changes: every setting keeps its key, its name, its help and what it saves (Leveling Enchanting's help
-- says "disenchanting is suggested even when", where it said "wins even when"); every button does what it did; a search
-- still finds every row; a link to a heading the pages had still lands.
-- The mock draws nothing: what is tested is what each piece is told (its text, its place, its color). How a page looks
-- in the game is Shweep's to see.

-- items in the bags, so the lists have names to show (the mock knows an item's name only while it is in a bag)
local ITEMS = {
	{ id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 },
	{ id = 9702, name = "Linen Belt", q = 1, class = 4, subclass = 1, price = 22, equip = "INVTYPE_WAIST" },
	{ id = 9720, name = "Gnoll Paw", q = 1, count = 5, class = 15, subclass = 0, price = 2 },
	{ id = 9731, name = "Fine Ring", q = 2, class = 4, subclass = 0, price = 80, equip = "INVTYPE_FINGER" },
	{ id = 7001, name = "Sturdy Boots", q = 2, class = 4, subclass = 1, price = 452, ilvl = 23, equip = "INVTYPE_FEET" },
	{ id = 7002, name = "Worn Dagger", q = 2, class = 2, subclass = 15, price = 800, ilvl = 33, equip = "INVTYPE_WEAPON" },
}
-- o.char: what the character has saved (its lists, its answer to the offer)
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	-- textures that keep a width or a height set alone (the mock's forget it): a callout's bar has one
	local tex0 = M.tex
	M.tex = function() local t = tex0(); t.SetHeight = function(self, h) self.h = h end; t.SetWidth = function(self, w) self.w = w end; return t end
	M.removeEquipmentSets()
	for i, it in ipairs(ITEMS) do local copy = {}; for k, v in pairs(it) do copy[k] = v end; M.put(0, i, copy) end
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	local c = { version = 1, firstSeen = {} }
	for k, v in pairs(o.char or {}) do c[k] = v end
	_G.BagSmithCharDB = c
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.1" }
	_G.BagSmithWhatsNew = nil
	_G.Auctionator, _G.BlackthornesTS_API, _G.ItemTreeAPI = nil, nil, nil
	_G.PawnShouldItemLinkHaveUpgradeArrow, _G.PawnCommon = nil, nil
	-- (by design since 2.0.0-beta18: the character knows Enchanting, unless o.noEnchanting, so the Disenchant Helper's offer
	-- card is there to read: Helper Opt-In shows only on a character the offer is for, or one that said no)
	_G.IsSpellKnown = function(id) return not o.noEnchanting and id == 13262 end
	local n = M.loadAddon("BagSmith")
	n.version = "2.0.0-beta8"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	return n, M, P
end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function mores(P) local t = {}; for _, w in ipairs(shown(P, "more")) do t[#t + 1] = w.title .. " = " .. tostring(w.summary) end; return table.concat(t, " | ") end
local function openOnes(P) local t = {}; for _, w in ipairs(shown(P, "more")) do if w.open then t[#t + 1] = w.title end end; return table.concat(t, "|") end
local function line(P, title) local m = more(P, title); return tostring(m and m.summary) end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
local function tick(M, c, on) c.box:SetChecked(on); click(M, c.box) end
local function go(P, M, page) P:ShowPage(page); M.runTimers() end
local function note(P, title) for _, w in ipairs(P.pools.note or {}) do if w:IsShown() and w.title == title then return w end end end
local POOLS = { "check", "seg", "pick", "step", "color", "dropdown" }
local function keysShown(P)
	local t = {}
	for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do t[w.key] = pool end end
	return t
end
local function keyList(P)
	local t = {}
	for k in pairs(keysShown(P)) do t[#t + 1] = k end
	table.sort(t)
	return table.concat(t, ",")
end
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = w.text.text end; return t end
local function hasText(P, words) for _, w in ipairs(shown(P, "text")) do if w.text.text == words then return w end end end
local function button(P, label) for _, b in ipairs(shown(P, "btn")) do if b.label.text == label then return b end end end
-- the buttons on the page, top to bottom and left to right, by name
local function buttons(P)
	local t = {}
	for _, b in ipairs(shown(P, "btn")) do t[#t + 1] = b end
	table.sort(t, function(a, b) if a.points[1][5] ~= b.points[1][5] then return a.points[1][5] > b.points[1][5] end return a.points[1][4] < b.points[1][4] end)
	local names = {}
	for i, b in ipairs(t) do names[i] = b.label.text end
	return table.concat(names, "|")
end
local function heads(P) local t = {}; for _, h in ipairs(shown(P, "head")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function head(P, name) for _, h in ipairs(shown(P, "head")) do if h.text.text == name then return h end end end
local function titles(P) local t = {}; for _, h in ipairs(shown(P, "ptitle")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
-- where a row sits on the page: how far down, and how far in from the left
local function top(w) return -(w.points[1][5]) end
local function left(w) return w.points[1][4] end
-- the heading a row is listed under (search results): the last one above it; and the page's name above that
local function under(P, w)
	local best
	for _, h in ipairs(shown(P, "head")) do if w and top(h) < top(w) and (not best or top(h) > top(best)) then best = h end end
	return best and best.text.text or nil
end
local function onPage(P, w)
	local best
	for _, h in ipairs(shown(P, "ptitle")) do if w and top(h) < top(w) and (not best or top(h) > top(best)) then best = h end end
	return best and best.text.text or nil
end
local function openAll(P, M) P.moreOpen = setmetatable({}, { __index = function() return true end }); P:Refresh(); M.runTimers() end
local function same(c, r, g, b, a) return c and math.abs(c[1] - r) < 1e-9 and math.abs(c[2] - g) < 1e-9 and math.abs(c[3] - b) < 1e-9 and (a == nil or math.abs(c[4] - a) < 1e-9) end
-- the plain card (the first on the page), the card that hangs from an open More card's line, and a callout's box
local function plain(P) return shown(P, "card")[1] end
local function hung(P, m) for _, c in ipairs(shown(P, "card")) do if m and top(c) == top(m) + P.MORE_H - 1 then return c end end end
local function noteBox(P, w) for _, b in ipairs(shown(P, "notebox")) do if w and top(b) == top(w) then return b end end end
-- what sits on a card, top to bottom (and left to right on a line): each row as its kind and its key, a button by its
-- name
local NOT_ROWS = { card = true, sep = true, notebox = true }
local function rowsOn(P, c)
	if not c then return "(no card)" end
	local t = {}
	local lo, hi = top(c), top(c) + c:GetHeight()
	for pool, list in pairs(P.pools) do
		if not NOT_ROWS[pool] then
			for _, w in ipairs(list) do
				if w:IsShown() and w.points[1] and top(w) >= lo and top(w) < hi then
					local name = pool
					if w.key and pool ~= "more" then name = pool .. ":" .. tostring(w.key)
					elseif pool == "btn" then name = "btn:" .. tostring(w.label.text) end
					t[#t + 1] = { top(w), left(w), name }
				end
			end
		end
	end
	table.sort(t, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end if a[2] ~= b[2] then return a[2] < b[2] end return a[3] < b[3] end)
	local names = {}
	for i, r in ipairs(t) do names[i] = r[3] end
	return table.concat(names, " > ")
end
-- the hairlines inside a card
local function hairlines(P, c)
	local k = 0
	for _, s in ipairs(shown(P, "sep")) do if c and top(s) > top(c) and top(s) < top(c) + c:GetHeight() then k = k + 1 end end
	return k
end
-- a row's choices as words: each value and name, a star on the one in use
local function seg(r) local t = {}; for _, b in ipairs(r and r.btns or {}) do if b:IsShown() then t[#t + 1] = tostring(b.value) .. "=" .. b.label.text .. (b.active and "*" or "") end end; return table.concat(t, ",") end
local function segBtn(r, value) for _, b in ipairs(r and r.btns or {}) do if b:IsShown() and b.value == value then return b end end end
-- a row's help, wherever it is: the line under it, or the one line behind its (i)
local function helpOf(w)
	if w.help and w.help:IsShown() then return w.help.text end
	if w.info and w.info:IsShown() and #w.info.lines == 1 then return w.info.lines[1] end
end
-- everything saved, as one string, to see that nothing changed
local function ser(v, seen)
	local t = type(v); if t ~= "table" then return t .. ":" .. tostring(v) end
	seen = seen or {}; if seen[v] then return "<cycle>" end; seen[v] = true
	local keys = {}; for k in pairs(v) do keys[#keys + 1] = k end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	local out = {}; for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. "=" .. ser(v[k], seen) end
	seen[v] = nil
	return "{" .. table.concat(out, ",") .. "}"
end
-- everything saved in the profile but the keys named, as one string
local function rest(n, ...)
	local held = {}
	for i = 1, select("#", ...) do local k = select(i, ...); held[k] = n.db[k]; n.db[k] = nil end
	local s = ser(n.db)
	for k, v in pairs(held) do n.db[k] = v end
	return s
end
-- every ns:Set while fn runs, as "key=value" in order
local function sets(n, fn)
	local calls = {}
	local realSet = n.Set
	n.Set = function(self, key, value, ...) calls[#calls + 1] = tostring(key) .. "=" .. tostring(value); return realSet(self, key, value, ...) end
	fn()
	n.Set = realSet
	return table.concat(calls, ",")
end
-- the question BagSmith is asking (its Confirm window), and its two answers
local function asked(n) local f = n.Popups and n.Popups.confirm; return f and f:IsShown() and f.text.text or nil end
local function answer(n, M, yes) local f = n.Popups.confirm; click(M, yes and f.yes or f.no) end
-- a page's title row: its name, its icon in the accent at full strength, and that it is the only title, with no
-- heading on the page
local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local function titled(n, P, page, name, file)
	local t = shown(P, "pagetitle")
	local ar, ag, ab = n.Skins:Accent()
	return #t == 1 and t[1].page == page and t[1].text.text == name and t[1].icon.texture == P.PAGE_ICON[page] and P.PAGE_ICON[page] == MEDIA .. file and same(t[1].icon.color, ar, ag, ab, 1)
		and #shown(P, "head") == 0 and #shown(P, "ptitle") == 0 and top(t[1]) == 4 and left(t[1]) == 0
end

local SKINS = { "modern", "classic" }
local NOTHING = "No results found. Try different words."
-- the Loot Helper's words
local LH_OPENING = "When your bags are too full for your loot, the Loot Helper shows ways to make room, then picks up the rest."
local RANK_HELP = "The prices it goes by. Where there's no AH price, it uses the vendor's."
local ASK_HELP = "Asks before destroying anything. Junk always goes in one click."
local RARE_HELP = "Blue and purple items always ask first, as they do in the game."
local NEVER, PROT, FIRST = "Loot Exclusion List", "Protected Items", "What Shows Up First"
-- (by design since 2.0.0-beta11: sentence breaks: the first text runs past its width, so its second sentence starts a
-- new line: a line break where there was a space between the two. The words are unchanged.)
local NEVER_TEXTS = { "Items the Loot Helper won't make room for.\nThis list only affects the Loot Helper.", "The helpers never destroy or disenchant favorites, but junk selling still sells grey favorites." }
local NEVER_EMPTY = "Your Loot Exclusion List is empty. Use Exclude in the Loot Helper to add items."
local PROT_TEXT = "Items in your bags the Loot Helper won't suggest destroying.\nUnlike favorites, they're treated normally everywhere else."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 6 #2; and, a line past its width breaking between its sentences, the second on a line of its own)
local PROT_EMPTY = "Nothing is protected yet. Use Protect in the Loot Helper to add items."
local FIRST_TEXTS = {
	"It makes room for the most valuable item waiting, or the one you click. Free ways come first, then what you'd miss least. Mostly it goes by price, cheapest first. Things you craft with stay further down, and if you have two stacks of something, the smaller one goes first. It learns what you craft with when you open your profession window.",
	"Junk always shows up, even when it's worth more than what you're looting. Anything you still need for a quest is never on the list, unless its heading is collapsed in your quest log.",
	"Favorites, gear-set items, quest items and items you protect are never suggested for destroying. Settings > Addon Sources sets what your upgrade addons and ItemTree hold back.",   -- (by design since 2.2.0-beta1: Pawn's hold-backs are any upgrade addon's now, set on Gear Upgrades)
}
local LH_TITLES = { NEVER, PROT }
local LH_FRESH = "Loot Exclusion List = Empty | Protected Items = None yet"
local LH_KEYS = "makeRoom,makeRoomAsk,makeRoomAskRare,makeRoomValue"
local LH_CARD = "check:makeRoom > seg:makeRoomValue > check:makeRoomAsk > check:makeRoomAskRare"
-- the Disenchant Helper's words
local DE_OPENING = "Lists the gear in your bags you could disenchant, with what each is worth, and takes you through it one click at a time. It never disenchants on its own."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 6 #3)
local DE_HELP = "Adds the Disenchant Helper button by the Gear Sets shield. /bs de and its keybinding open it too."
local MARGIN_HELP = "Disenchanting is only recommended when the materials, after the auction house's 5% cut, are worth this much more than selling."   -- (by design since 2.7.5: the cut is said)
local AH_HELP = "Selling at the AH is only recommended when, after the auction house's 5% cut, it pays this much more than the vendor."
-- (Shweep: "yes update DE helper lang too") "is suggested": it said "disenchanting wins even when"
local LEVEL_HELP = "While you're leveling, materials count at full value and disenchanting is suggested even when it's worth up to 10% less than selling. Automatic does this until your Enchanting reaches its current cap."
local EPICS_HELP = "Lets the helper list epic items too."
local SKIP_HELP = "Leaves out items you could still return or trade to your group."
-- (by design since 2.0.0-beta18, Shweep: "I've also thought we could improve that opt-in one to make more sense.. especially
-- once an opt-in has occured"; the title his, "Helper Opt-In") The card is Helper Opt-In, shown only while it has
-- something to say: the offer still to come on a character with Enchanting, or Don't Ask Again chosen on this
-- character. With the helper on it is not there (the switch above says it). Its one line says which, and what to do.
-- It was Opt-in, always there, with a line on when the helper is offered and one on this character's answer.
local SUGGESTS, DE_NEVER, LEARNED, OPT = "What It Suggests", "DE Exclusion List", "Learned Results", "Helper Opt-In"
local DE_NEVER_TEXT = "Favorites and gear-set items are always left out.\nThe DE Exclusion List only affects this helper."   -- (by design since 2.0.0-beta11: sentence breaks: the second sentence starts a new line)
local DE_NEVER_EMPTY = "Your DE Exclusion List is empty. Use Exclude in the helper to add items."
local LEARN_TEXT = "Estimates start from typical disenchant results. After 20 disenchants of the same kind of item, BagSmith uses your own results instead. Your characters share them, so a disenchant on any of them counts for all."
local OPT_OUT = "This character chose Don't Ask Again when BagSmith offered the helper. Ask Again brings the offer back the next time you open your bags, or turn it on above."
local OPT_NOT = "This character has Enchanting, so BagSmith offers the helper the next time you open your bags. Or turn it on above."
local OPT_TEXT = OPT_NOT   -- (the card's one text while the offer is still to come)
local DE_TITLES = { SUGGESTS, DE_NEVER, LEARNED, OPT }
local DE_FRESH = "What It Suggests = Disenchanting must beat selling by 10% | DE Exclusion List = Empty | Learned Results = None yet | Helper Opt-In = Offered when you open your bags"
local DE_CARD = "check:deEnabled > btn:Open Disenchant Helper"
local SUGGESTS_CARD = "step:deMargin > step:deAhMargin > seg:deLeveling > check:deIncludeEpics > check:deSkipRefundable"
local SUGGESTS_KEYS = "deAhMargin,deEnabled,deIncludeEpics,deLeveling,deMargin,deSkipRefundable"
local OPEN_HINT = "Turn on the Disenchant Helper in Settings > Disenchant Helper first."   -- (it named Settings > Automations > Disenchant Helper until this beta, where the page has not been since 2.0.0-beta1)

------------------------------------------------------------------------
-- 1. Loot Helper: its title, its line, the plain card, two folded cards, and the callout
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	go(P, M, "loothelper")
	check(titled(n, P, "loothelper", "Loot Helper", "ui-pouch.tga"), skin .. ": Loot Helper has its name as a title row, its pouch in the accent at full strength, and no heading")
	local t = shown(P, "pagetitle")[1]
	local hr, hg, hb = n.Skins:Color("heading")
	check(t:GetHeight() == 24 and t.icon.w == 18 and t.icon.h == 18 and t.icon.points[1][1] == "LEFT" and t.icon.points[1][2] == 2 and t.icon.points[1][3] == 0 and t.text.points[1][1] == "LEFT" and t.text.points[1][2] == t.icon and t.text.points[1][3] == "RIGHT"
		and t.text.points[1][4] == 7 and t.text.points[1][5] == 0 and same(t.text.textColor, hr, hg, hb) and t.text.fontObject == "GameFontNormalLarge" and not (t.viewTag and t.viewTag:IsShown()),
		skin .. ": the title is as every page's: the icon, 18 across, at the left, the name after it in the large font and the heading color, level with it, and no view tag")
	check(#shown(P, "sub") == 0 and #shown(P, "pick") == 0 and #shown(P, "toggles") == 0 and #shown(P, "steps") == 0, skin .. ": no sub-heading (What Shows Up First was one), no picture rows, no round toggles, no steps")
	local lines = shown(P, "text")
	check(#lines == 4 and lines[1].text.text == LH_OPENING and left(lines[1]) == 0 and top(lines[1]) == 22 and lines[1].emphasis == nil,
		skin .. ": it opens with one line saying what the Loot Helper does, right under its title: " .. tostring(lines[1] and lines[1].text.text))
	-- the plain card: the switch, what it ranks by, and the two Ask switches
	local c = plain(P)
	check(#shown(P, "card") == 1 and c and top(c) == top(lines[1]) + lines[1]:GetHeight() and left(c) == 0 and c:GetWidth() == 513 and rowsOn(P, c) == LH_CARD,
		skin .. ": one plain card under the line: the switch, Rank Suggestions By, Ask Before Destroying and Always Ask for Rare or Better, in that order: " .. rowsOn(P, c))
	check(keyList(P) == LH_KEYS and #shown(P, "check") == 3 and #shown(P, "seg") == 1 and #shown(P, "step") == 0 and #shown(P, "btn") == 0, skin .. ": and no other setting or button is on the page while its cards are folded: " .. keyList(P))
	local sw, rank, ask, rare = row(P, "check", "makeRoom"), row(P, "seg", "makeRoomValue"), row(P, "check", "makeRoomAsk"), row(P, "check", "makeRoomAskRare")
	check(sw.text.text == "Show Loot Helper When Loot Won't Fit" and not sw.help:IsShown() and not (sw.info and sw.info:IsShown()) and sw.box:GetChecked() == true and sw.box:IsEnabled() and left(sw) == 10 and sw:GetWidth() == 493 and top(sw) == top(c) + 6,
		skin .. ": Show Loot Helper When Loot Won't Fit, on as it starts, with no help as before, first on the card")
	check(rank.text.text == "Rank Suggestions By" and seg(rank) == "ah=AH Price*,vendor=Vendor Price" and rank.help:IsShown() and rank.help.text == RANK_HELP and not (rank.info and rank.info:IsShown()) and left(rank) == 10 and rank:GetWidth() == 493,
		skin .. ": Rank Suggestions By, its two written buttons and its help, AH Price in use: " .. seg(rank))
	check(ask.text.text == "Ask Before Destroying" and ask.help:IsShown() and ask.help.text == ASK_HELP and ask.box:GetChecked() == false and ask.box:IsEnabled() and left(ask) == 10, skin .. ": Ask Before Destroying, with its help, off as it starts")
	check(rare.text.text == "Always Ask for Rare or Better" and rare.help:IsShown() and rare.help.text == RARE_HELP and rare.box:GetChecked() == true and rare.box:IsEnabled() and rare.box:GetAlpha() == 1 and left(rare) == 28 and rare:GetWidth() == 475,
		skin .. ": Always Ask for Rare or Better, with its help, on as it starts, a step in under Ask Before Destroying")
	check(top(sw) < top(rank) and top(rank) < top(ask) and top(ask) < top(rare) and top(c) + c:GetHeight() >= top(rare) + rare:GetHeight() and hairlines(P, c) == 3, skin .. ": the four rows are inside the card, a hairline between one and the next")
	-- a quiet More, then the two lists, folded
	local cap = shown(P, "caption")
	check(#cap == 1 and cap[1].label == "More" and cap[1].text.text == "More" and top(cap[1]) == top(c) + c:GetHeight() + 8 and top(cap[1]) < top(more(P, NEVER)), skin .. ": a quiet More between the plain card and the folded ones")
	check(mores(P) == LH_FRESH, skin .. ": two More cards, Loot Exclusion List then Protected Items, each saying what it holds on a fresh profile: " .. mores(P))
	local closed = true
	for i, title in ipairs(LH_TITLES) do
		local m = more(P, title)
		if not m or m.open or m.key ~= "loothelper/" .. title or m.text.text ~= title or m.sum.text ~= m.summary or m:GetHeight() ~= 30 or left(m) ~= 0 or m:GetWidth() ~= 513 then closed = false end
		if m and not m.arrow.texture:find("ui%-chev%-right%.tga$") then closed = false end
		if m and top(m) ~= top(cap[1]) + 22 + (i - 1) * 36 then closed = false end
	end
	check(closed and #shown(P, "more") == 2 and openOnes(P) == "", skin .. ": both closed, one under the other, each a single line with its name and its line")
	check(not hasText(P, NEVER_TEXTS[1]) and not hasText(P, NEVER_TEXTS[2]) and not hasText(P, NEVER_EMPTY) and not hasText(P, PROT_TEXT) and not hasText(P, PROT_EMPTY), skin .. ": closed, none of their texts is on the page")
	-- the callout at the foot: how the helper decides
	local nt = note(P, FIRST)
	local nb = noteBox(P, nt)
	check(#shown(P, "note") == 1 and nt and nt.text.text == FIRST and nt:GetHeight() == 30 and left(nt) == 0 and top(nt) == top(more(P, PROT)) + 36 and nt:GetScript("OnClick") == nil and nt.key == nil,
		skin .. ": under the folded cards, a callout named What Shows Up First, which is no button: it cannot be folded")
	check(#shown(P, "notebox") == 1 and nb and left(nb) == 0 and nb:GetWidth() == 513 and rowsOn(P, nb) == "note > text > text > text", skin .. ": its box starts at its title and holds three texts: " .. rowsOn(P, nb))
	local inBox = true
	for i = 1, 3 do
		local x = lines[i + 1]
		if not (x and x.text.text == FIRST_TEXTS[i] and left(x) == 13 and x:GetWidth() == 490 and top(x) > top(nt) and top(x) + x:GetHeight() <= top(nb) + nb:GetHeight() and (i == 1 or top(x) == top(lines[i]) + lines[i]:GetHeight())) then inBox = false end
	end
	check(inBox and top(lines[2]) == top(nt) + 26 and hairlines(P, nb) == 2, skin .. ": how it decides, what always shows, and what is never suggested, word for word, in that order, inside the box, 13 in")
	check(top(nb) + nb:GetHeight() == top(lines[4]) + lines[4]:GetHeight() + 6 and P.frame.child:GetHeight() == top(nb) + nb:GetHeight() + 8 + 10, skin .. ": the box ends just under its last text, and the page ends with it: the callout is at the foot")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. Loot Helper: what each list's line says, with none, one and several items
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	local MR = n.MakeRoom
	go(P, M, "loothelper")
	local function never(ids) local t = MR:Never(); for id in pairs(t) do t[id] = nil end; for _, id in ipairs(ids) do t[id] = true end; P:Refresh(); M.runTimers() end
	local function protect(ids) local t = MR:Protected(); for id in pairs(t) do t[id] = nil end; for _, id in ipairs(ids) do t[id] = true end; P:Refresh(); M.runTimers() end
	check(line(P, NEVER) == "Empty" and line(P, PROT) == "None yet", skin .. ": nothing on either list: Empty, and None yet")
	never({ 9702 })
	check(line(P, NEVER) == "1 item" and line(P, PROT) == "None yet" and more(P, NEVER).sum.text == "1 item", skin .. ": one item excluded: " .. line(P, NEVER))
	never({ 9702, 9720 })
	check(line(P, NEVER) == "2 items", skin .. ": two: " .. line(P, NEVER))
	never({ 9702, 9720, 9731 })
	check(line(P, NEVER) == "3 items" and line(P, PROT) == "None yet", skin .. ": three, and Protected Items does not count them: " .. line(P, NEVER))
	local many = {}
	for i = 1, 12 do many[i] = 60000 + i end
	never(many)
	check(line(P, NEVER) == "12 items", skin .. ": twelve: " .. line(P, NEVER))
	never({})
	check(line(P, NEVER) == "Empty", skin .. ": emptied again: " .. line(P, NEVER))
	protect({ 9731 })
	check(line(P, PROT) == "1 item" and line(P, NEVER) == "Empty" and more(P, PROT).sum.text == "1 item", skin .. ": one item protected: " .. line(P, PROT))
	protect({ 9731, 2589 })
	check(line(P, PROT) == "2 items", skin .. ": two: " .. line(P, PROT))
	protect(many)
	check(line(P, PROT) == "12 items" and line(P, NEVER) == "Empty", skin .. ": twelve, and the Loot Exclusion List does not count them: " .. line(P, PROT))
	never({ 9702 })
	check(mores(P) == "Loot Exclusion List = 1 item | Protected Items = 12 items", skin .. ": the two together, each its own count: " .. mores(P))
	protect({})
	check(line(P, PROT) == "None yet" and line(P, NEVER) == "1 item", skin .. ": nothing protected again: " .. line(P, PROT))
	-- protecting an item through the helper's own way shows at once
	MR:Protect(9720); M.runTimers()
	check(line(P, PROT) == "1 item" and n.cdb.makeRoomProtect[9720] == true, skin .. ": an item protected from the Loot Helper shows in the line at once")
	MR:Unprotect(9720); M.runTimers()
	check(line(P, PROT) == "None yet", skin .. ": and one taken off its list")
	check(#shown(P, "more") == 2 and openOnes(P) == "" and keyList(P) == LH_KEYS, skin .. ": (the cards stayed folded throughout)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the lists a character saved are read when the page is first drawn
	local n, M, P = boot("modern", nil, { char = { makeRoomNever = { [9702] = true, [9720] = true }, makeRoomProtect = { [9731] = true }, deNever = { [7001] = true, [7002] = true, [9731] = true } } })
	go(P, M, "loothelper")
	check(mores(P) == "Loot Exclusion List = 2 items | Protected Items = 1 item", "a character's saved lists show in the lines: " .. mores(P))
	go(P, M, "dehelper")
	check(line(P, DE_NEVER) == "3 items", "and the DE Exclusion List's: " .. line(P, DE_NEVER))
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Loot Helper: opening each list, and its buttons
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	local MR = n.MakeRoom
	go(P, M, "loothelper")
	-- Loot Exclusion List, empty
	local noteAt, protAt = top(note(P, FIRST)), top(more(P, PROT))
	click(M, more(P, NEVER))
	local m = more(P, NEVER)
	local h = hung(P, m)
	check(openOnes(P) == NEVER and m.arrow.texture:find("ui%-chev%-down%.tga$") and #shown(P, "card") == 2 and rowsOn(P, h) == "text > text > text" and keyList(P) == LH_KEYS and #shown(P, "btn") == 0,
		skin .. ": Loot Exclusion List opens to three texts while it is empty, on a card hanging from its line, with no button: " .. rowsOn(P, h))
	local a, b, c3 = hasText(P, NEVER_TEXTS[1]), hasText(P, NEVER_TEXTS[2]), hasText(P, NEVER_EMPTY)
	check(a and b and c3 and top(a) == top(m) + 36 and top(b) == top(a) + a:GetHeight() and top(c3) == top(b) + b:GetHeight() and left(a) == 10 and left(b) == 10 and left(c3) == 10 and a:GetWidth() == 493 and #shown(P, "text") == 7,
		skin .. ": what the list is, that favorites are never destroyed, and that it is empty, word for word, in that order")
	check(top(more(P, PROT)) == top(h) + h:GetHeight() + 8 and top(more(P, PROT)) == protAt + h:GetHeight() + 1 and top(note(P, FIRST)) == noteAt + h:GetHeight() + 1 and top(noteBox(P, note(P, FIRST))) == top(note(P, FIRST)),
		skin .. ": Protected Items' line and the callout move down under the open card")
	-- with items: how many, and Manage... and Clear All on one row
	MR:Never()[9702] = true; P:Refresh(); M.runTimers()
	m = more(P, NEVER); h = hung(P, m)
	check(m.open and m.summary == "1 item" and rowsOn(P, h) == "text > text > text > btn:Manage... > btn:Clear All" and hasText(P, "Loot Exclusion List: 1 item") and not hasText(P, NEVER_EMPTY) and hasText(P, NEVER_TEXTS[1]) and hasText(P, NEVER_TEXTS[2]),
		skin .. ": with one item it says so, and Manage... and Clear All come under it: " .. rowsOn(P, h))
	MR:Never()[9720] = true; P:Refresh(); M.runTimers()
	local mg, cl = button(P, "Manage..."), button(P, "Clear All")
	local count = hasText(P, "Loot Exclusion List: 2 items")
	check(count and left(count) == 10 and not hasText(P, "Loot Exclusion List: 1 item") and mg and cl and #shown(P, "btn") == 2 and left(mg) == 10 and left(cl) == left(mg) + mg:GetWidth() + 6 and top(mg) == top(cl) and top(mg) == top(count) + count:GetHeight() + 4
		and mg:GetWidth() == 80 and cl:GetWidth() == 80, skin .. ": with two it counts two, the two buttons side by side under the count")
	-- Manage... opens the list's own window
	click(M, mg)
	local w = MR.neverFrame
	local names = {}
	for _, r in ipairs(w and w.rows or {}) do if r:IsShown() then names[#names + 1] = r.name.text end end
	check(w and w:IsShown() and w.title.text == "Loot Exclusion List" and w.sub.text == "2 items on your Loot Exclusion List." and table.concat(names, ",") == "Gnoll Paw,Linen Belt" and not (MR.protectFrame and MR.protectFrame:IsShown()),
		skin .. ": Manage... opens the Loot Exclusion List's window with its two items: " .. table.concat(names, ","))
	-- Clear All asks first
	MR:Protected()[9731] = true; P:Refresh(); M.runTimers()
	click(M, button(P, "Clear All"))
	check(asked(n) == "Ask about all 2 items again?" and MR:Never()[9702] == true and MR:Never()[9720] == true and line(P, NEVER) == "2 items", skin .. ": Clear All asks first, and nothing is cleared yet: " .. tostring(asked(n)))
	answer(n, M, false)
	check(asked(n) == nil and MR:Never()[9702] == true and MR:Never()[9720] == true and line(P, NEVER) == "2 items" and button(P, "Clear All") ~= nil, skin .. ": Cancel leaves the list as it is")
	click(M, button(P, "Clear All"))
	answer(n, M, true)
	m = more(P, NEVER)
	check(next(MR:Never()) == nil and asked(n) == nil and m.open and m.summary == "Empty" and rowsOn(P, hung(P, m)) == "text > text > text" and hasText(P, NEVER_EMPTY) and #shown(P, "btn") == 0,
		skin .. ": Yes empties it: the card, still open, says it is empty and the buttons go")
	check(MR:Protected()[9731] == true and line(P, PROT) == "1 item" and w:IsShown() and w.empty:IsShown() and w.sub.text == "0 items on your Loot Exclusion List.", skin .. ": Protected Items is untouched, and the list's open window empties too")
	w:Hide()

	-- Protected Items: one text, then the same
	click(M, more(P, PROT))
	m = more(P, PROT); h = hung(P, m)
	check(openOnes(P) == PROT and #shown(P, "card") == 2 and rowsOn(P, h) == "text > text > btn:Manage... > btn:Clear All" and hasText(P, PROT_TEXT) and top(hasText(P, PROT_TEXT)) == top(m) + 36 and left(hasText(P, PROT_TEXT)) == 10
		and hasText(P, "Protected Items: 1 item") and not hasText(P, NEVER_TEXTS[1]) and top(m) == top(more(P, NEVER)) + 36, skin .. ": Protected Items opens to what it is, its count and its two buttons, and the Loot Exclusion List folds: " .. rowsOn(P, h))
	MR:Protected()[9702] = true; MR:Protected()[2589] = true; P:Refresh(); M.runTimers()
	mg, cl = button(P, "Manage..."), button(P, "Clear All")
	check(hasText(P, "Protected Items: 3 items") and line(P, PROT) == "3 items" and left(mg) == 10 and left(cl) == 96 and top(mg) == top(cl), skin .. ": with three it counts three")
	click(M, mg)
	local pw = MR.protectFrame
	names = {}
	for _, r in ipairs(pw and pw.rows or {}) do if r:IsShown() then names[#names + 1] = r.name.text end end
	check(pw and pw:IsShown() and pw ~= w and pw.title.text == "Protected Items" and pw.sub.text == "3 items the Loot Helper won't suggest destroying." and table.concat(names, ",") == "Fine Ring,Linen Belt,Linen Cloth" and not w:IsShown(),
		skin .. ": its Manage... opens the Protected Items window, not the other list's: " .. table.concat(names, ","))
	MR:Never()[9720] = true; P:Refresh(); M.runTimers()
	click(M, button(P, "Clear All"))
	check(asked(n) == "Let the Loot Helper suggest all 3 items again?" and MR:IsProtected(9731) and line(P, PROT) == "3 items", skin .. ": its Clear All asks in its own words, and nothing is cleared yet: " .. tostring(asked(n)))
	answer(n, M, false)
	check(MR:IsProtected(9731) and MR:IsProtected(9702) and MR:IsProtected(2589), skin .. ": Cancel leaves it")
	click(M, button(P, "Clear All"))
	answer(n, M, true)
	m = more(P, PROT)
	check(next(MR:Protected()) == nil and m.open and m.summary == "None yet" and rowsOn(P, hung(P, m)) == "text > text" and hasText(P, PROT_EMPTY) and top(hasText(P, PROT_EMPTY)) > top(hasText(P, PROT_TEXT)) and #shown(P, "btn") == 0,
		skin .. ": Yes empties it: the card, still open, says nothing is protected yet")
	check(MR:Never()[9720] == true and line(P, NEVER) == "1 item" and pw.empty:IsShown(), skin .. ": and the Loot Exclusion List is untouched")
	pw:Hide()

	-- one open at a time; left as it was when the page is opened again; pressed again, it folds
	check(#shown(P, "card") == 2 and #shown(P, "notebox") == 1 and top(note(P, FIRST)) == top(hung(P, m)) + hung(P, m):GetHeight() + 8, skin .. ": one card open at a time: the plain card and one more, the callout under it")
	go(P, M, "look")
	check(#shown(P, "note") == 0 and #shown(P, "notebox") == 0 and not hasText(P, PROT_TEXT), skin .. ": (on another page)")
	go(P, M, "loothelper")
	check(openOnes(P) == PROT and hasText(P, PROT_TEXT) and hasText(P, PROT_EMPTY), skin .. ": coming back to the page, the card left open is still the open one")
	click(M, more(P, PROT))
	check(openOnes(P) == "" and keyList(P) == LH_KEYS and #shown(P, "card") == 1 and #shown(P, "text") == 4 and top(note(P, FIRST)) == noteAt, skin .. ": pressed again, it folds, and the callout is back where it was")
	-- a card open on another page is left alone: the fold is each page's own
	-- (by design since 2.0.0-beta18: Style's one card is Scale, Text Size & Font; List View Rows went to Settings > Columns)
	go(P, M, "look")
	click(M, more(P, "Scale, Text Size & Font"))
	go(P, M, "loothelper")
	click(M, more(P, NEVER))
	go(P, M, "look")
	check(more(P, "Scale, Text Size & Font").open, skin .. ": opening a card here leaves Style's open card alone")
	go(P, M, "dehelper")
	check(openOnes(P) == "", skin .. ": and opens none on the Disenchant Helper's page")
	go(P, M, "loothelper")
	check(openOnes(P) == NEVER and hasText(P, "Loot Exclusion List: 1 item"), skin .. ": and Style's leaves this page's")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. Loot Helper: its four settings save what they saved
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	go(P, M, "loothelper")
	local MINE = { "makeRoom", "makeRoomValue", "makeRoomAsk", "makeRoomAskRare" }
	local before = rest(n, unpack(MINE))
	local function saved() return tostring(n.db.makeRoom) .. "," .. tostring(n.db.makeRoomValue) .. "," .. tostring(n.db.makeRoomAsk) .. "," .. tostring(n.db.makeRoomAskRare) end
	check(saved() == "true,ah,false,true", skin .. ": (as a profile starts: the helper on, ranking by AH price, not asking, asking for rare or better)")
	-- the switch
	local did = sets(n, function() tick(M, row(P, "check", "makeRoom"), false) end)
	check(did == "makeRoom=false" and saved() == "false,ah,false,true" and row(P, "check", "makeRoom").box:GetChecked() == false, skin .. ": unticking the switch turns the Loot Helper off, through one Set: " .. did)
	did = sets(n, function() tick(M, row(P, "check", "makeRoom"), true) end)
	check(did == "makeRoom=true" and saved() == "true,ah,false,true", skin .. ": ticking it turns it on again")
	check(keyList(P) == LH_KEYS and row(P, "seg", "makeRoomValue"):IsShown(), skin .. ": (its other settings stay on the card while it is off or on)")
	-- Rank Suggestions By
	did = sets(n, function() click(M, segBtn(row(P, "seg", "makeRoomValue"), "vendor")) end)
	check(did == "makeRoomValue=vendor" and saved() == "true,vendor,false,true" and seg(row(P, "seg", "makeRoomValue")) == "ah=AH Price,vendor=Vendor Price*", skin .. ": pressing Vendor Price ranks by the vendor's price: " .. seg(row(P, "seg", "makeRoomValue")))
	did = sets(n, function() click(M, segBtn(row(P, "seg", "makeRoomValue"), "ah")) end)
	check(did == "makeRoomValue=ah" and saved() == "true,ah,false,true" and seg(row(P, "seg", "makeRoomValue")) == "ah=AH Price*,vendor=Vendor Price", skin .. ": pressing AH Price ranks by it again")
	-- Always Ask for Rare or Better, while Ask Before Destroying is off: a switch of its own
	local mr, mg, mb = n.Skins:Color("muted")
	local tr, tg, tb = n.Skins:Color("text")
	local rare = row(P, "check", "makeRoomAskRare")
	check(rare.box:IsEnabled() and rare.box:GetAlpha() == 1 and same(rare.text.textColor, tr, tg, tb), skin .. ": while Ask Before Destroying is off, Always Ask for Rare or Better is a switch you can use, its name in the text color")
	did = sets(n, function() tick(M, rare, false) end)
	check(did == "makeRoomAskRare=false" and saved() == "true,ah,false,false" and row(P, "check", "makeRoomAskRare").box:GetChecked() == false, skin .. ": unticking it saves that rare items go without asking")
	-- Ask Before Destroying on: the other is greyed and shown ticked, whatever it has saved
	did = sets(n, function() tick(M, row(P, "check", "makeRoomAsk"), true) end)
	rare = row(P, "check", "makeRoomAskRare")
	check(did == "makeRoomAsk=true" and saved() == "true,ah,true,false" and row(P, "check", "makeRoomAsk").box:GetChecked() == true, skin .. ": ticking Ask Before Destroying turns it on, and saves nothing else: " .. did)
	check(rare.box:GetChecked() == true and not rare.box:IsEnabled() and rare.box:GetAlpha() == 0.5 and same(rare.text.textColor, mr, mg, mb) and n.db.makeRoomAskRare == false and left(rare) == 28 and rare.help.text == RARE_HELP,
		skin .. ": while it is on, Always Ask for Rare or Better is greyed and shown ticked, though it is saved off, as before")
	n:Set("makeRoomAskRare", true); M.runTimers()
	rare = row(P, "check", "makeRoomAskRare")
	check(rare.box:GetChecked() == true and not rare.box:IsEnabled() and rare.box:GetAlpha() == 0.5, skin .. ": and the same when it is saved on")
	n:Set("makeRoomAskRare", false); M.runTimers()
	did = sets(n, function() tick(M, row(P, "check", "makeRoomAsk"), false) end)
	rare = row(P, "check", "makeRoomAskRare")
	check(did == "makeRoomAsk=false" and saved() == "true,ah,false,false" and rare.box:GetChecked() == false and rare.box:IsEnabled() and rare.box:GetAlpha() == 1 and same(rare.text.textColor, tr, tg, tb),
		skin .. ": Ask Before Destroying off again: the other is a switch again, and shows what it has saved, off")
	did = sets(n, function() tick(M, rare, true) end)
	check(did == "makeRoomAskRare=true" and saved() == "true,ah,false,true", skin .. ": ticking it saves it on")
	check(rest(n, unpack(MINE)) == before, skin .. ": nothing else in the profile changed")
	-- a profile that already asks: the page opens with the other greyed
	n, M, P = boot(skin, { makeRoomAsk = true, makeRoomAskRare = false, makeRoomValue = "vendor", makeRoom = false })
	go(P, M, "loothelper")
	rare = row(P, "check", "makeRoomAskRare")
	check(row(P, "check", "makeRoom").box:GetChecked() == false and seg(row(P, "seg", "makeRoomValue")) == "ah=AH Price,vendor=Vendor Price*" and row(P, "check", "makeRoomAsk").box:GetChecked() == true
		and rare.box:GetChecked() == true and not rare.box:IsEnabled() and n.db.makeRoomAskRare == false, skin .. ": a profile saved otherwise shows as saved: off, by vendor price, asking, the rare switch greyed and ticked")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. The callout What Shows Up First: its look, in both skins
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	go(P, M, "loothelper")
	local nt = note(P, FIRST)
	local nb = noteBox(P, nt)
	local ar, ag, ab = n.Skins:Accent()
	local hr, hg, hb = n.Skins:Color("heading")
	local lr, lg, lb = n.Skins:Color("line")
	local mr, mg, mb = n.Skins:Color("muted")
	check(nt.icon.texture == MEDIA .. "ui-info.tga" and same(nt.icon.color, ar, ag, ab, 1) and nt.icon.w == 14 and nt.icon.h == 14 and nt.icon.points[1][1] == "LEFT" and nt.icon.points[1][2] == 13,
		skin .. ": the callout's title has an (i) before it, in the accent at full strength, 13 in")
	check(same(nt.text.textColor, hr, hg, hb) and nt.text.fontObject == "GameFontNormal" and nt.text.points[1][2] == nt.icon and nt.text.points[1][3] == "RIGHT" and nt.text.points[1][4] == 7, skin .. ": its name after the (i), in the heading color")
	check(nb.bar and nb.bar.w == 3 and same(nb.bar.color, ar, ag, ab, 0.9) and nb.wash and same(nb.wash.color, ar, ag, ab, 0.05), skin .. ": its box has the accent down its left edge, 3 wide, and faintly over its fill")
	local edges = true
	for i = 1, 4 do if not same(nb.edge[i].color, lr, lg, lb, 0.7) then edges = false end end
	check(edges and ((skin == "classic" and same(nb.fill.color, 0, 0, 0, 0.18)) or (skin == "modern" and same(nb.fill.color, 1, 1, 1, 0.025))), skin .. ": and a card's own fill and edges under them")
	local quiet = true
	for i = 1, 3 do local x = hasText(P, FIRST_TEXTS[i]); if not (x and same(x.text.textColor, mr, mg, mb) and x.emphasis == nil) then quiet = false end end
	check(quiet, skin .. ": its three texts are in the quiet color, as any explanation")
	-- the plain card is a card, not a callout: no bar
	local c = plain(P)
	check(c.bar == nil and c.wash == nil and #shown(P, "card") == 1, skin .. ": the plain card above has no accent bar: a callout's box is a kind of its own")
	n:Set("accent", "33cc66"); M.runTimers()
	nt = note(P, FIRST); nb = noteBox(P, nt)
	local nr, ng, nbl = n.Skins:Accent()
	check(math.abs(nr - 0.2) < 1e-6 and same(nt.icon.color, nr, ng, nbl, 1) and same(nb.bar.color, nr, ng, nbl, 0.9) and same(nb.wash.color, nr, ng, nbl, 0.05) and same(shown(P, "pagetitle")[1].icon.color, nr, ng, nbl, 1),
		skin .. ": a new accent color: the (i), the bar, the wash and the page's icon take it")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. Disenchant Helper: its title, its line, the plain card and four folded cards
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	go(P, M, "dehelper")
	check(titled(n, P, "dehelper", "Disenchant Helper", "ui-disenchant.tga"), skin .. ": Disenchant Helper has its name as a title row, its icon in the accent at full strength, and no heading")
	local t = shown(P, "pagetitle")[1]
	local hr, hg, hb = n.Skins:Color("heading")
	check(t:GetHeight() == 24 and t.icon.w == 18 and t.icon.h == 18 and t.icon.points[1][1] == "LEFT" and t.icon.points[1][2] == 2 and t.icon.points[1][3] == 0 and t.text.points[1][2] == t.icon and t.text.points[1][3] == "RIGHT" and t.text.points[1][4] == 7
		and t.text.points[1][5] == 0 and same(t.text.textColor, hr, hg, hb) and t.text.fontObject == "GameFontNormalLarge" and not (t.viewTag and t.viewTag:IsShown()), skin .. ": the title is as every page's, with no view tag")
	local lines = shown(P, "text")
	check(#lines == 1 and lines[1].text.text == DE_OPENING and left(lines[1]) == 0 and top(lines[1]) == 22, skin .. ": it opens with one line saying what the Disenchant Helper does, and that is the page's only text: " .. tostring(lines[1] and lines[1].text.text))
	-- the plain card: the switch, and the button that opens the helper
	local c = plain(P)
	check(#shown(P, "card") == 1 and c and top(c) == top(lines[1]) + lines[1]:GetHeight() and left(c) == 0 and c:GetWidth() == 513 and rowsOn(P, c) == DE_CARD and keyList(P) == "deEnabled",
		skin .. ": one plain card under the line: the switch, then Open Disenchant Helper, and no other setting on the page: " .. rowsOn(P, c))
	local sw, open = row(P, "check", "deEnabled"), button(P, "Open Disenchant Helper")
	check(sw.text.text == "Disenchant Helper" and sw.help:IsShown() and sw.help.text == DE_HELP and not (sw.info and sw.info:IsShown()) and sw.box:GetChecked() == false and sw.box:IsEnabled() and left(sw) == 10 and sw:GetWidth() == 493 and top(sw) == top(c) + 6,
		skin .. ": the switch, named Disenchant Helper, with its help, off as it starts")
	check(open and #shown(P, "btn") == 1 and left(open) == 10 and top(open) == top(sw) + sw:GetHeight() + 4 and open:GetWidth() == #"Open Disenchant Helper" * 6 + 20 and not (open.newTag and open.newTag:IsShown())
		and top(c) + c:GetHeight() >= top(open) + 22 and hairlines(P, c) == 1, skin .. ": Open Disenchant Helper under it, at the card's left, not indented, inside the card")
	check(#shown(P, "step") == 0 and #shown(P, "seg") == 0 and #shown(P, "check") == 1 and #shown(P, "note") == 0 and #shown(P, "notebox") == 0 and #shown(P, "sub") == 0, skin .. ": nothing else: no number rows, no choices, no callout")
	local cap = shown(P, "caption")
	check(#cap == 1 and cap[1].label == "More" and cap[1].text.text == "More" and top(cap[1]) == top(c) + c:GetHeight() + 8, skin .. ": a quiet More under the card")
	check(mores(P) == DE_FRESH, skin .. ": four More cards, each saying what it holds on a fresh profile: " .. mores(P))
	local closed = true
	for i, title in ipairs(DE_TITLES) do
		local m = more(P, title)
		if not m or m.open or m.key ~= "dehelper/" .. title or m.text.text ~= title or m.sum.text ~= m.summary or m:GetHeight() ~= 30 or left(m) ~= 0 then closed = false end
		if m and not m.arrow.texture:find("ui%-chev%-right%.tga$") then closed = false end
		if m and top(m) ~= top(cap[1]) + 22 + (i - 1) * 36 then closed = false end
	end
	check(closed and #shown(P, "more") == 4 and openOnes(P) == "", skin .. ": all four closed, one under the other, in the order What It Suggests, DE Exclusion List, Learned Results, Opt-in")
	check(P.frame.child:GetHeight() == top(more(P, OPT)) + 36 + 10, skin .. ": and the page ends with the last of them")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 7. Disenchant Helper: what each folded card's line says, in every state
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	local DE = n.Disenchant
	go(P, M, "dehelper")
	-- What It Suggests follows Disenchant Must Beat Selling By
	local said = {}
	for i, v in ipairs({ 0.25, 0, 0.05, 1, 2, 0.144, 0.146, 0.10 }) do n:Set("deMargin", v); M.runTimers(); said[i] = line(P, SUGGESTS):match("by (%d+%%)$") or line(P, SUGGESTS) end
	check(table.concat(said, " ") == "25% 0% 5% 100% 200% 14% 15% 10%", skin .. ": What It Suggests says how much disenchanting must beat selling by, as a whole percent: " .. table.concat(said, " "))
	n:Set("deMargin", 0.35); M.runTimers()
	check(line(P, SUGGESTS) == "Disenchanting must beat selling by 35%" and more(P, SUGGESTS).sum.text == "Disenchanting must beat selling by 35%", skin .. ": word for word: " .. line(P, SUGGESTS))
	n:Set("deAhMargin", 0.50); n:Set("deLeveling", "never"); n:Set("deIncludeEpics", true); M.runTimers()
	check(line(P, SUGGESTS) == "Disenchanting must beat selling by 35%", skin .. ": its other four settings do not change the line")
	n:Set("deMargin", 0.10); n:Set("deAhMargin", 0.20); n:Set("deLeveling", "auto"); n:Set("deIncludeEpics", false); M.runTimers()
	-- DE Exclusion List
	local function never(ids) local t = DE:Never(); for id in pairs(t) do t[id] = nil end; for _, id in ipairs(ids) do t[id] = true end; P:Refresh(); M.runTimers() end
	said = { line(P, DE_NEVER) }
	never({ 7001 }); said[2] = line(P, DE_NEVER)
	never({ 7001, 7002 }); said[3] = line(P, DE_NEVER)
	never({ 7001, 7002, 9731 }); said[4] = line(P, DE_NEVER)
	check(table.concat(said, " / ") == "Empty / 1 item / 2 items / 3 items", skin .. ": DE Exclusion List says how many items it has: " .. table.concat(said, " / "))
	n.MakeRoom:Never()[9702] = true; n.MakeRoom:Protected()[9720] = true; P:Refresh(); M.runTimers()
	check(line(P, DE_NEVER) == "3 items", skin .. ": the Loot Helper's two lists are not counted in it")
	never({})
	check(line(P, DE_NEVER) == "Empty" and more(P, DE_NEVER).sum.text == "Empty", skin .. ": emptied: " .. line(P, DE_NEVER))
	-- Learned Results
	said = { line(P, LEARNED) }
	DE:Record("2:2:a", { { id = 10940, count = 2 } }); P:Refresh(); M.runTimers()
	said[2] = line(P, LEARNED)
	DE:Record("2:2:a", { { id = 10940, count = 1 } }); P:Refresh(); M.runTimers()
	said[3] = line(P, LEARNED)
	for _ = 1, 19 do DE:Record("2:3:w", { { id = 10938, count = 1 } }) end
	P:Refresh(); M.runTimers()
	said[4] = line(P, LEARNED)
	check(table.concat(said, " / ") == "None yet / 1 disenchant on record / 2 disenchants on record / 21 disenchants on record" and DE:LearnedCount() == 21, skin .. ": Learned Results says how many disenchants are on record, of every kind together: " .. table.concat(said, " / "))
	DE:ResetLearned(); P:Refresh(); M.runTimers()
	check(line(P, LEARNED) == "None yet", skin .. ": forgotten: " .. line(P, LEARNED))
	-- Helper Opt-In: its line in each state, and gone while the helper is on
	check(line(P, OPT) == "Offered when you open your bags" and n.db.deEnabled == false and not n.cdb.deOfferDeclined, skin .. ": Helper Opt-In, on an enchanter never asked: " .. line(P, OPT))
	n.cdb.deOfferDeclined = true; P:Refresh(); M.runTimers()
	check(line(P, OPT) == "You chose Don't Ask Again", skin .. ": after Don't Ask Again: " .. line(P, OPT))
	n:Set("deEnabled", true); M.runTimers()
	check(more(P, OPT) == nil, skin .. ": with the helper on, whatever was answered before, there is no card")
	n.cdb.deOfferDeclined = nil; P:Refresh(); M.runTimers()
	check(more(P, OPT) == nil, skin .. ": and none with it on and no answer on record")
	n:Set("deEnabled", false); M.runTimers()
	check(line(P, OPT) == "Offered when you open your bags", skin .. ": off again, never having said no: " .. line(P, OPT))
	DE.offeredThisSession = true; P:Refresh(); M.runTimers()
	check(line(P, OPT) == "Offered at your next login", skin .. ": offered this session and put off (Ask Later): " .. line(P, OPT))
	DE.offeredThisSession = nil
	n.cdb.deOfferDeclined = false; P:Refresh(); M.runTimers()
	check(line(P, OPT) == "Offered when you open your bags", skin .. ": (an answer saved as false is no opt-out)")
	n.cdb.deOfferDeclined = nil
	check(mores(P) == DE_FRESH and openOnes(P) == "" and keyList(P) == "deEnabled", skin .. ": back as it started, the cards folded throughout: " .. mores(P))
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 8. Disenchant Helper: opening each card, one at a time
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	local DE = n.Disenchant
	go(P, M, "dehelper")
	-- What It Suggests: the five settings that sat indented under the switch
	local nextAt = top(more(P, DE_NEVER))
	click(M, more(P, SUGGESTS))
	local m = more(P, SUGGESTS)
	local h = hung(P, m)
	check(openOnes(P) == SUGGESTS and m.arrow.texture:find("ui%-chev%-down%.tga$") and #shown(P, "card") == 2 and rowsOn(P, h) == SUGGESTS_CARD and keyList(P) == SUGGESTS_KEYS and #shown(P, "btn") == 1 and #shown(P, "text") == 1,
		skin .. ": What It Suggests opens to its five settings, on a card hanging from its line: " .. rowsOn(P, h))
	local dm, am, lv, ep, sk = row(P, "step", "deMargin"), row(P, "step", "deAhMargin"), row(P, "seg", "deLeveling"), row(P, "check", "deIncludeEpics"), row(P, "check", "deSkipRefundable")
	check(dm.text.text == "Disenchant Must Beat Selling By" and dm.help:IsShown() and dm.help.text == MARGIN_HELP and dm.value.text == "10" and dm.percent == true and dm.unit:IsShown() and dm.step == 0.05 and not (dm.info and dm.info:IsShown()) and top(dm) == top(m) + 36,
		skin .. ": Disenchant Must Beat Selling By, a percent in steps of five, with its help, at 10: " .. tostring(dm.value.text))
	check(am.text.text == "Selling at the AH Must Beat the Vendor By" and am.help:IsShown() and am.help.text == AH_HELP and am.value.text == "20" and am.percent == true and am.unit:IsShown() and am.step == 0.05, skin .. ": Selling at the AH Must Beat the Vendor By, the same way, at 20: " .. tostring(am.value.text))
	check(lv.text.text == "Leveling Enchanting" and seg(lv) == "auto=Automatic*,always=Always,never=Never" and lv.help:IsShown() and lv.help.text == LEVEL_HELP and not lv.help.text:find("wins", 1, true),
		skin .. ": Leveling Enchanting, its three written buttons, and its help, which says disenchanting is suggested: " .. tostring(lv.help.text))
	check(ep.text.text == "Include Epics" and ep.help:IsShown() and ep.help.text == EPICS_HELP and ep.box:GetChecked() == false and ep.box:IsEnabled(), skin .. ": Include Epics, with its help, off as it starts")
	check(sk.text.text == "Skip Refundable and Tradeable Items" and sk.help:IsShown() and sk.help.text == SKIP_HELP and sk.box:GetChecked() == true and sk.box:IsEnabled(), skin .. ": Skip Refundable and Tradeable Items, with its help, on as it starts")
	local flush = true
	for _, w in ipairs({ dm, am, lv, ep, sk }) do if left(w) ~= 10 or w:GetWidth() ~= 493 then flush = false end end
	check(flush and left(row(P, "check", "deEnabled")) == 10 and hairlines(P, h) == 4, skin .. ": none of the five is indented now: each starts where the switch on the plain card does")
	check(top(more(P, DE_NEVER)) == top(h) + h:GetHeight() + 8 and top(more(P, DE_NEVER)) == nextAt + h:GetHeight() + 1 and top(more(P, OPT)) == top(more(P, DE_NEVER)) + 72, skin .. ": the other three cards' lines move down under it")

	-- DE Exclusion List
	click(M, more(P, DE_NEVER))
	m = more(P, DE_NEVER); h = hung(P, m)
	check(openOnes(P) == DE_NEVER and rowsOn(P, h) == "text > text" and keyList(P) == "deEnabled" and hasText(P, DE_NEVER_TEXT) and hasText(P, DE_NEVER_EMPTY) and top(hasText(P, DE_NEVER_TEXT)) == top(m) + 36
		and top(hasText(P, DE_NEVER_EMPTY)) > top(hasText(P, DE_NEVER_TEXT)) and left(hasText(P, DE_NEVER_TEXT)) == 10 and #shown(P, "btn") == 1 and #shown(P, "text") == 3,
		skin .. ": DE Exclusion List opens to what it is and that it is empty, and What It Suggests folds: " .. rowsOn(P, h))
	DE:Never()[7001] = true; P:Refresh(); M.runTimers()
	m = more(P, DE_NEVER)
	check(m.open and m.summary == "1 item" and rowsOn(P, hung(P, m)) == "text > text > btn:Manage... > btn:Clear All" and hasText(P, "DE Exclusion List: 1 item") and not hasText(P, DE_NEVER_EMPTY), skin .. ": with one item it says so, and Manage... and Clear All come under it: " .. rowsOn(P, hung(P, m)))
	DE:Never()[7002] = true; P:Refresh(); M.runTimers()
	local mg, cl = button(P, "Manage..."), button(P, "Clear All")
	check(hasText(P, "DE Exclusion List: 2 items") and not hasText(P, "DE Exclusion List: 1 item") and left(mg) == 10 and left(cl) == left(mg) + mg:GetWidth() + 6 and top(mg) == top(cl) and #shown(P, "btn") == 3, skin .. ": with two it counts two, the two buttons side by side")
	click(M, mg)
	local w = DE.neverFrame
	local names = {}
	for _, r in ipairs(w and w.rows or {}) do if r:IsShown() then names[#names + 1] = r.name.text end end
	check(w and w:IsShown() and w.title.text == "DE Exclusion List" and table.concat(names, ",") == "Sturdy Boots,Worn Dagger" and not (n.MakeRoom.neverFrame and n.MakeRoom.neverFrame:IsShown()),
		skin .. ": Manage... opens the DE Exclusion List's window, not the Loot Helper's: " .. table.concat(names, ","))
	n.MakeRoom:Never()[9702] = true
	click(M, button(P, "Clear All"))
	check(asked(n) == "Consider all 2 items again?" and DE:Never()[7001] == true and DE:Never()[7002] == true, skin .. ": Clear All asks first, and nothing is cleared yet: " .. tostring(asked(n)))
	answer(n, M, false)
	check(asked(n) == nil and DE:Never()[7001] == true and line(P, DE_NEVER) == "2 items", skin .. ": Cancel leaves the list as it is")
	click(M, button(P, "Clear All"))
	answer(n, M, true)
	m = more(P, DE_NEVER)
	check(next(DE:Never()) == nil and m.open and m.summary == "Empty" and rowsOn(P, hung(P, m)) == "text > text" and hasText(P, DE_NEVER_EMPTY) and #shown(P, "btn") == 1 and n.MakeRoom:Never()[9702] == true,
		skin .. ": Yes empties it: the card, still open, says it is empty, and the Loot Exclusion List is untouched")
	w:Hide()
	n.MakeRoom:Never()[9702] = nil

	-- Learned Results
	click(M, more(P, LEARNED))
	m = more(P, LEARNED); h = hung(P, m)
	check(openOnes(P) == LEARNED and rowsOn(P, h) == "text" and hasText(P, LEARN_TEXT) and top(hasText(P, LEARN_TEXT)) == top(m) + 36 and left(hasText(P, LEARN_TEXT)) == 10 and #shown(P, "btn") == 1 and #shown(P, "text") == 2 and keyList(P) == "deEnabled",
		skin .. ": Learned Results opens to how estimates are made, alone while nothing is on record: " .. rowsOn(P, h))
	DE:Record("2:2:a", { { id = 10940, count = 2 } }); P:Refresh(); M.runTimers()
	m = more(P, LEARNED)
	local forget = button(P, "Forget Learned Results")
	local count = hasText(P, "Disenchants on record, shared by all your characters: 1.")
	check(m.open and m.summary == "1 disenchant on record" and rowsOn(P, hung(P, m)) == "text > text > btn:Forget Learned Results" and count and top(count) > top(hasText(P, LEARN_TEXT)) and forget and left(forget) == 10 and top(forget) == top(count) + count:GetHeight() + 4,
		skin .. ": with one on record it says so, and Forget Learned Results comes under it: " .. rowsOn(P, hung(P, m)))
	DE:Record("2:2:a", { { id = 10940, count = 2 } }); DE:Record("2:3:w", { { id = 10938, count = 1 } }); P:Refresh(); M.runTimers()
	check(hasText(P, "Disenchants on record, shared by all your characters: 3.") and line(P, LEARNED) == "3 disenchants on record", skin .. ": with three it counts three")
	click(M, button(P, "Forget Learned Results"))
	check(asked(n) == "Forget all 3 recorded disenchants? Estimates go back to the typical results." and DE:LearnedCount() == 3, skin .. ": Forget Learned Results asks first, and nothing is forgotten yet: " .. tostring(asked(n)))
	answer(n, M, false)
	check(DE:LearnedCount() == 3 and line(P, LEARNED) == "3 disenchants on record" and button(P, "Forget Learned Results") ~= nil, skin .. ": Cancel keeps them")
	click(M, button(P, "Forget Learned Results"))
	answer(n, M, true)
	m = more(P, LEARNED)
	check(DE:LearnedCount() == 0 and next(DE:Log()) == nil and m.open and m.summary == "None yet" and rowsOn(P, hung(P, m)) == "text" and button(P, "Forget Learned Results") == nil and hasText(P, LEARN_TEXT),
		skin .. ": Yes forgets them: the card, still open, has its one text again and no button")

	-- Helper Opt-In, in its states
	click(M, more(P, OPT))
	m = more(P, OPT); h = hung(P, m)
	check(openOnes(P) == OPT and rowsOn(P, h) == "text" and hasText(P, OPT_NOT) and top(hasText(P, OPT_NOT)) == top(m) + 36 and left(hasText(P, OPT_NOT)) == 10
		and button(P, "Ask Again") == nil and #shown(P, "btn") == 1 and #shown(P, "text") == 2, skin .. ": Helper Opt-In opens to when this enchanter is offered the helper, with no Ask Again: " .. rowsOn(P, h))
	n.cdb.deOfferDeclined = true; P:Refresh(); M.runTimers()
	m = more(P, OPT)
	local again = button(P, "Ask Again")
	check(m.open and m.summary == "You chose Don't Ask Again" and rowsOn(P, hung(P, m)) == "text > btn:Ask Again" and hasText(P, OPT_OUT) and not hasText(P, OPT_NOT) and again and left(again) == 10 and again:GetWidth() == 80,
		skin .. ": said no: it says so, and offers Ask Again: " .. rowsOn(P, hung(P, m)))
	click(M, again)
	m = more(P, OPT)
	check(n.cdb.deOfferDeclined == nil and m.open and m.summary == "Offered when you open your bags" and rowsOn(P, hung(P, m)) == "text" and hasText(P, OPT_NOT) and button(P, "Ask Again") == nil and n.db.deEnabled == false,
		skin .. ": Ask Again forgets the answer: the card says when the offer comes, the button goes, and the helper is not turned on")
	n.cdb.deOfferDeclined = true
	tick(M, row(P, "check", "deEnabled"), true)
	check(n.db.deEnabled == true and more(P, OPT) == nil and button(P, "Ask Again") == nil and n.cdb.deOfferDeclined == true,
		skin .. ": the switch ticked: the card goes, though an old no is still on record")
	tick(M, row(P, "check", "deEnabled"), false)
	check(n.db.deEnabled == false and more(P, OPT) ~= nil and line(P, OPT) == "You chose Don't Ask Again", skin .. ": unticked: the old no counts again")
	check(more(P, OPT).open and hasText(P, OPT_OUT) and button(P, "Ask Again") ~= nil, skin .. ": (still open, it offers Ask Again again)")
	n.cdb.deOfferDeclined = nil; P:Refresh(); M.runTimers()

	-- one open at a time; left as it was when the page is opened again; pressed again, it folds
	check(#shown(P, "card") == 2 and openOnes(P) == OPT, skin .. ": one card open at a time: the plain card and one more")
	go(P, M, "look")
	check(not hasText(P, OPT_TEXT), skin .. ": (on another page)")
	go(P, M, "dehelper")
	check(openOnes(P) == OPT and hasText(P, OPT_TEXT) and hasText(P, OPT_NOT), skin .. ": coming back to the page, the card left open is still the open one")
	click(M, more(P, OPT))
	check(openOnes(P) == "" and keyList(P) == "deEnabled" and #shown(P, "card") == 1 and #shown(P, "text") == 1 and mores(P) == DE_FRESH, skin .. ": pressed again, it folds: " .. mores(P))
	go(P, M, "loothelper")
	click(M, more(P, PROT))
	go(P, M, "dehelper")
	click(M, more(P, SUGGESTS))
	go(P, M, "loothelper")
	check(openOnes(P) == PROT, skin .. ": a card opened here leaves the Loot Helper's open card alone")
	go(P, M, "dehelper")
	check(openOnes(P) == SUGGESTS and row(P, "step", "deMargin") ~= nil, skin .. ": and the Loot Helper's leaves this page's")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 9. Disenchant Helper: its six settings save what they saved, and its button opens the helper
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	-- (by design since 2.0.0-beta18: a character without Enchanting here, as every character of this set was: one that has
	-- it gets the helper's Disenchant button, which this test client can't guard in combat, and says so)
	local n, M, P = boot(skin, nil, { noEnchanting = true })
	local DE = n.Disenchant
	go(P, M, "dehelper")
	local MINE = { "deEnabled", "deMargin", "deAhMargin", "deLeveling", "deIncludeEpics", "deSkipRefundable" }
	local before = rest(n, unpack(MINE))
	local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-9 end
	check(n.db.deEnabled == false and near(n.db.deMargin, 0.10) and near(n.db.deAhMargin, 0.20) and n.db.deLeveling == "auto" and n.db.deIncludeEpics == false and n.db.deSkipRefundable == true, skin .. ": (as a profile starts)")
	-- Open Disenchant Helper, while the helper is off: it says how to turn it on, and opens nothing
	local said = #M.log
	click(M, button(P, "Open Disenchant Helper"))
	check(not (DE.frame and DE.frame:IsShown()) and #M.log == said + 1 and tostring(M.log[#M.log]):find(OPEN_HINT, 1, true) ~= nil and n.db.deEnabled == false, skin .. ": with the helper off, Open Disenchant Helper says to turn it on first, as before: " .. tostring(M.log[#M.log]))
	-- the switch
	local did = sets(n, function() tick(M, row(P, "check", "deEnabled"), true) end)
	check(did == "deEnabled=true" and n.db.deEnabled == true and row(P, "check", "deEnabled").box:GetChecked() == true and button(P, "Open Disenchant Helper") ~= nil, skin .. ": ticking the switch turns the Disenchant Helper on, through one Set: " .. did)
	said = #M.log
	click(M, button(P, "Open Disenchant Helper"))
	check(DE.frame and DE.frame:IsShown() and #M.log == said, skin .. ": and now Open Disenchant Helper opens it")
	DE.frame:Hide()
	-- What It Suggests
	click(M, more(P, SUGGESTS))
	did = sets(n, function() click(M, row(P, "step", "deMargin").plus) end)
	check(did:find("^deMargin=0%.15") ~= nil and near(n.db.deMargin, 0.15) and row(P, "step", "deMargin").value.text == "15" and line(P, SUGGESTS) == "Disenchanting must beat selling by 15%" and more(P, SUGGESTS).open and near(n.db.deAhMargin, 0.20),
		skin .. ": a step up sets Disenchant Must Beat Selling By to 15, the card's line follows, and it stays open")
	click(M, row(P, "step", "deMargin").minus); click(M, row(P, "step", "deMargin").minus)
	check(near(n.db.deMargin, 0.05) and row(P, "step", "deMargin").value.text == "5" and line(P, SUGGESTS) == "Disenchanting must beat selling by 5%", skin .. ": two steps down: 5")
	local box = row(P, "step", "deMargin").value
	box:SetText("35"); box:GetScript("OnEnterPressed")(box); M.runTimers()
	check(near(n.db.deMargin, 0.35) and row(P, "step", "deMargin").value.text == "35" and line(P, SUGGESTS) == "Disenchanting must beat selling by 35%", skin .. ": typed, 35 is 35 percent")
	did = sets(n, function() click(M, row(P, "step", "deAhMargin").plus) end)
	check(did:find("^deAhMargin=0%.25") ~= nil and near(n.db.deAhMargin, 0.25) and row(P, "step", "deAhMargin").value.text == "25" and near(n.db.deMargin, 0.35) and line(P, SUGGESTS) == "Disenchanting must beat selling by 35%",
		skin .. ": a step up sets Selling at the AH Must Beat the Vendor By to 25, and the other is as it was")
	click(M, row(P, "step", "deAhMargin").minus); click(M, row(P, "step", "deAhMargin").minus)
	check(near(n.db.deAhMargin, 0.15) and row(P, "step", "deAhMargin").value.text == "15", skin .. ": two steps down: 15")
	for _, v in ipairs({ "always", "never", "auto" }) do
		did = sets(n, function() click(M, segBtn(row(P, "seg", "deLeveling"), v)) end)
		check(did == "deLeveling=" .. v and n.db.deLeveling == v and segBtn(row(P, "seg", "deLeveling"), v).active and seg(row(P, "seg", "deLeveling")):gsub("%*", "") == "auto=Automatic,always=Always,never=Never", skin .. ": pressing Leveling Enchanting's " .. v .. " saves " .. v)
	end
	did = sets(n, function() tick(M, row(P, "check", "deIncludeEpics"), true) end)
	check(did == "deIncludeEpics=true" and n.db.deIncludeEpics == true and n.db.deSkipRefundable == true, skin .. ": ticking Include Epics saves it on, and nothing else: " .. did)
	did = sets(n, function() tick(M, row(P, "check", "deSkipRefundable"), false) end)
	check(did == "deSkipRefundable=false" and n.db.deSkipRefundable == false and n.db.deIncludeEpics == true and row(P, "check", "deSkipRefundable").box:GetChecked() == false and more(P, SUGGESTS).open,
		skin .. ": unticking Skip Refundable and Tradeable Items saves it off, the card still open: " .. did)
	did = sets(n, function() tick(M, row(P, "check", "deEnabled"), false) end)
	check(did == "deEnabled=false" and n.db.deEnabled == false and keyList(P) == SUGGESTS_KEYS, skin .. ": unticking the switch turns the helper off, and its settings stay in their card")
	check(rest(n, unpack(MINE)) == before, skin .. ": nothing else in the profile changed")
	-- a profile saved otherwise shows as saved
	n, M, P = boot(skin, { deEnabled = true, deMargin = 0.4, deAhMargin = 0.05, deLeveling = "never", deIncludeEpics = true, deSkipRefundable = false })
	go(P, M, "dehelper")
	check(row(P, "check", "deEnabled").box:GetChecked() == true and mores(P):find("^What It Suggests = Disenchanting must beat selling by 40%% | DE Exclusion List = Empty | Learned Results = None yet$") ~= nil,
		skin .. ": a profile saved otherwise: the switch on, and the lines say so: " .. mores(P))
	click(M, more(P, SUGGESTS))
	check(row(P, "step", "deMargin").value.text == "40" and row(P, "step", "deAhMargin").value.text == "5" and seg(row(P, "seg", "deLeveling")) == "auto=Automatic,always=Always,never=Never*" and row(P, "check", "deIncludeEpics").box:GetChecked() == true
		and row(P, "check", "deSkipRefundable").box:GetChecked() == false, skin .. ": and its five settings show what is saved")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 10. Every setting, text and button the two pages had is still there, once; and looking saves nothing
------------------------------------------------------------------------
-- what each page held before this beta: each setting's key, the kind of row it was, its name, and its help (Leveling
-- Enchanting's is the one that changed a word)
local WAS = {
	{ "loothelper", {
		{ "makeRoom", "check", "Show Loot Helper When Loot Won't Fit" },
		{ "makeRoomValue", "seg", "Rank Suggestions By", RANK_HELP },
		{ "makeRoomAsk", "check", "Ask Before Destroying", ASK_HELP },
		{ "makeRoomAskRare", "check", "Always Ask for Rare or Better", RARE_HELP },
	} },
	{ "dehelper", {
		{ "deEnabled", "check", "Disenchant Helper", DE_HELP },
		{ "deMargin", "step", "Disenchant Must Beat Selling By", MARGIN_HELP },
		{ "deAhMargin", "step", "Selling at the AH Must Beat the Vendor By", AH_HELP },
		{ "deLeveling", "seg", "Leveling Enchanting", LEVEL_HELP },
		{ "deIncludeEpics", "check", "Include Epics", EPICS_HELP },
		{ "deSkipRefundable", "check", "Skip Refundable and Tradeable Items", SKIP_HELP },
	} },
}
local function anyRows(P, key) local t = {}; for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do if w.key == key then t[#t + 1] = { w, pool } end end end; return t end
for _, skin in ipairs(SKINS) do
	-- a character with something on every list, some disenchants on record, and a no to the offer: every text and
	-- button the pages can show but the lists' "empty" lines
	local n, M, P = boot(skin, nil, { char = { makeRoomNever = { [9702] = true, [9720] = true }, makeRoomProtect = { [9731] = true }, deNever = { [7001] = true }, deOfferDeclined = true } })
	n.Disenchant:Record("2:2:a", { { id = 10940, count = 2 } }); n.Disenchant:Record("2:2:a", { { id = 10940, count = 1 } })
	local saved, char, account = ser(n.db), ser(n.cdb), ser(BagSmithDB.deShared)
	local had = {}
	for _, page in ipairs(WAS) do
		go(P, M, page[1])
		had[page[1] .. " folded"] = { texts = #shown(P, "text"), btns = buttons(P), keys = keyList(P) }
		openAll(P, M)
		local missing, wrong, keys = {}, {}, {}
		for _, was in ipairs(page[2]) do
			local found = anyRows(P, was[1])
			keys[#keys + 1] = was[1]
			if #found == 0 then missing[#missing + 1] = was[1]
			else
				local w, pool = found[1][1], found[1][2]
				if #found ~= 1 then wrong[#wrong + 1] = was[1] .. " is on the page " .. #found .. " times" end
				if pool ~= was[2] then wrong[#wrong + 1] = was[1] .. " is a " .. pool .. " row" end
				if w.text.text ~= was[3] then wrong[#wrong + 1] = was[1] .. " is named " .. tostring(w.text.text) end
				if helpOf(w) ~= was[4] then wrong[#wrong + 1] = was[1] .. "'s help is " .. tostring(helpOf(w)) end
			end
		end
		check(#missing == 0, skin .. ": " .. page[1] .. ": with every card open, each setting the page had is there under its key (missing: " .. table.concat(missing, ",") .. ")")
		check(#wrong == 0, skin .. ": " .. page[1] .. ": each once, the kind of row it was, with the name and the help it had (" .. table.concat(wrong, "; ") .. ")")
		table.sort(keys)
		check(keyList(P) == table.concat(keys, ","), skin .. ": " .. page[1] .. ": and no other: " .. keyList(P))
		local notes = {}
		for _, w in ipairs(shown(P, "note")) do notes[#notes + 1] = w.title end
		had[page[1]] = { texts = table.concat(texts(P), "\n"), mores = #shown(P, "more"), cards = #shown(P, "card"), heads = #shown(P, "head"), subs = #shown(P, "sub"), btns = buttons(P), notes = table.concat(notes, "|"), open = openOnes(P) }
		P.moreOpen = {}
	end
	-- the words the pages had are still there, each once, under the card they belong to
	check(had.loothelper.texts == table.concat({ LH_OPENING, NEVER_TEXTS[1], NEVER_TEXTS[2], "Loot Exclusion List: 2 items", PROT_TEXT, "Protected Items: 1 item", FIRST_TEXTS[1], FIRST_TEXTS[2], FIRST_TEXTS[3] }, "\n"),
		skin .. ": Loot Helper's texts are all there, word for word, each once: " .. had.loothelper.texts)
	check(had.loothelper.btns == "Manage...|Clear All|Manage...|Clear All" and had.loothelper.mores == 2 and had.loothelper.cards == 3 and had.loothelper.heads == 0 and had.loothelper.subs == 0 and had.loothelper.notes == FIRST
		and had.loothelper.open == "Loot Exclusion List|Protected Items", skin .. ": and its buttons, a Manage... and a Clear All for each list: " .. had.loothelper.btns)
	-- (by design since 2.0.0-beta18: Helper Opt-In, said no to, has one text, which says so; Opt-in had two)
	check(had.dehelper.texts == table.concat({ DE_OPENING, DE_NEVER_TEXT, "DE Exclusion List: 1 item", LEARN_TEXT, "Disenchants on record, shared by all your characters: 2.", OPT_OUT }, "\n"),
		skin .. ": Disenchant Helper's texts too: " .. had.dehelper.texts)
	check(had.dehelper.btns == "Open Disenchant Helper|Manage...|Clear All|Forget Learned Results|Ask Again" and had.dehelper.mores == 4 and had.dehelper.cards == 5 and had.dehelper.heads == 0 and had.dehelper.subs == 0 and had.dehelper.notes == ""
		and had.dehelper.open == "What It Suggests|DE Exclusion List|Learned Results|Helper Opt-In", skin .. ": and its five buttons, each once, Open Disenchant Helper first: " .. had.dehelper.btns)
	-- folded, only the plain card's rows and the callout's texts are on the page
	check(had["loothelper folded"].texts == 4 and had["loothelper folded"].btns == "" and had["loothelper folded"].keys == LH_KEYS, skin .. ": folded, the Loot Helper's page has its four settings, four texts and no button")
	check(had["dehelper folded"].texts == 1 and had["dehelper folded"].btns == "Open Disenchant Helper" and had["dehelper folded"].keys == "deEnabled", skin .. ": folded, the Disenchant Helper's has its switch, its button and its opening line")
	-- nothing saved changed by looking
	check(ser(n.db) == saved and ser(n.cdb) == char and ser(BagSmithDB.deShared) == account, skin .. ": opening the two pages and every card on them saves nothing: not in the profile, the character's lists or the learned results")
	check(n.db.makeRoom == true and n.db.makeRoomValue == "ah" and n.db.makeRoomAsk == false and n.db.makeRoomAskRare == true and n.db.deEnabled == false and n.db.deMargin == 0.10 and n.db.deAhMargin == 0.20 and n.db.deLeveling == "auto"
		and n.db.deIncludeEpics == false and n.db.deSkipRefundable == true, skin .. ": the defaults are the ones the pages always started from")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the same on a character with nothing saved: the "empty" lines
	local n, M, P = boot("modern")
	go(P, M, "loothelper"); openAll(P, M)
	check(table.concat(texts(P), "\n") == table.concat({ LH_OPENING, NEVER_TEXTS[1], NEVER_TEXTS[2], NEVER_EMPTY, PROT_TEXT, PROT_EMPTY, FIRST_TEXTS[1], FIRST_TEXTS[2], FIRST_TEXTS[3] }, "\n") and buttons(P) == "",
		"with nothing on its lists, the Loot Helper's page says each is empty, and has no button")
	go(P, M, "dehelper")
	check(table.concat(texts(P), "\n") == table.concat({ DE_OPENING, DE_NEVER_TEXT, DE_NEVER_EMPTY, LEARN_TEXT, OPT_NOT }, "\n") and buttons(P) == "Open Disenchant Helper",   -- (by design since 2.0.0-beta18: Helper Opt-In's one text)
		"and the Disenchant Helper's: an empty list, nothing on record, not asked, and its one button")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 11. Search sees through the fold, and finds every row by what it was found by
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin, nil, { char = { makeRoomNever = { [9702] = true, [9720] = true }, makeRoomProtect = { [9731] = true }, deNever = { [7001] = true }, deOfferDeclined = true } })
	n.Disenchant:Record("2:2:a", { { id = 10940, count = 2 } }); n.Disenchant:Record("2:2:a", { { id = 10940, count = 1 } })
	go(P, M, "look")
	local function find(q) P:SetQuery(q); M.runTimers(); return keysShown(P) end
	local function settings() local t = {}; for k in pairs(keysShown(P)) do t[#t + 1] = k end; table.sort(t); return table.concat(t, ",") end

	-- the Loot Helper's plain card: its rows, under its name as a heading
	local k = find("show loot helper")
	check(settings() == "makeRoom" and heads(P) == "Loot Helper" and titles(P) == "Results:|Loot Helper" and under(P, row(P, "check", "makeRoom")) == "Loot Helper" and left(row(P, "check", "makeRoom")) == 10,
		skin .. ": from another page, Show Loot Helper When Loot Won't Fit, by its name, under its page's name and its card's: " .. heads(P))
	check(#shown(P, "more") == 0 and #shown(P, "caption") == 0 and #shown(P, "pagetitle") == 0 and #shown(P, "note") == 0 and #shown(P, "notebox") == 0 and #shown(P, "card") == 1 and not (head(P, "Loot Helper").icon and head(P, "Loot Helper").icon:IsShown()),
		skin .. ": in the results a card is a heading: no fold, no quiet More, no page title row, no callout, and no icon on the heading")
	local res = shown(P, "ptitle")
	check(res[1].text.text == "Results:" and top(res[1]) == 4 and res[2].text.text == "Loot Helper" and top(res[2]) == 38 and top(head(P, "Loot Helper")) == 72, skin .. ": the results start at the top of the page, where a page's title would be: no room is left for one")
	tick(M, row(P, "check", "makeRoom"), false)
	check(n.db.makeRoom == false and P:Searching() and row(P, "check", "makeRoom").box:GetChecked() == false, skin .. ": and it is the real thing: unticked, the Loot Helper is off, the search still open")
	n:Set("makeRoom", true); M.runTimers()
	k = find("rank suggestions")
	check(settings() == "makeRoomValue" and heads(P) == "Loot Helper" and seg(row(P, "seg", "makeRoomValue")) == "ah=AH Price*,vendor=Vendor Price", skin .. ": Rank Suggestions By, by its name: " .. settings())
	k = find("vendor price")
	check(k.makeRoomValue == "seg" and under(P, row(P, "seg", "makeRoomValue")) == "Loot Helper" and onPage(P, row(P, "seg", "makeRoomValue")) == "Loot Helper", skin .. ": by an option's name")
	k = find("uses the vendor's")
	check(settings() == "makeRoomValue", skin .. ": and by its help: " .. settings())
	k = find("ask before destroying")
	check(settings() == "makeRoomAsk" and heads(P) == "Loot Helper", skin .. ": Ask Before Destroying, by its name, alone: " .. settings())
	k = find("junk always goes")
	check(settings() == "makeRoomAsk", skin .. ": by its help: " .. settings())
	-- the words the old help lines said are still its own
	k = find("confirm")
	local ask, rare = row(P, "check", "makeRoomAsk"), row(P, "check", "makeRoomAskRare")
	check(k.makeRoomAsk == "check" and k.makeRoomAskRare == "check" and under(P, ask) == "Loot Helper" and under(P, rare) == "Loot Helper" and left(ask) == 10 and left(rare) == 28 and top(ask) < top(rare) and not ask.help.text:find("confirm", 1, true),
		skin .. ": confirm, a word neither row shows any more, still finds Ask Before Destroying and Always Ask for Rare or Better")
	k = find("confirmation")
	check(k.makeRoomAsk == "check" and k.makeRoomAskRare == "check", skin .. ": and confirmation")
	-- Ask Before Destroying is found by those words by itself, not only as the row the other belongs to (a row that
	-- matches brings the one it sits under): the row as its page draws it, drawn alone in a search of one row
	P:SetQuery(""); M.runTimers()
	local drawn = {}
	local realCheck = P.Check
	P.Check = function(self, key, ...) if key == "makeRoomAsk" or key == "makeRoomAskRare" then drawn[key] = { n = select("#", ...) + 1, key, ... } end; return realCheck(self, key, ...) end
	go(P, M, "loothelper")
	P.Check = realCheck
	local alone = {}
	for _, word in ipairs({ "confirm", "confirmation", "destroyed", "ask before" }) do
		for _, key in ipairs({ "makeRoomAsk", "makeRoomAskRare" }) do
			go(P, M, "look")
			P.filter = { words = { word }, phrase = word, pageShown = true }
			P:Check(unpack(drawn[key], 1, drawn[key].n))
			P.filter = nil
			alone[#alone + 1] = word .. (row(P, "check", key) and "+" or "-")
		end
	end
	P:Refresh(); M.runTimers()
	check(table.concat(alone, " ") == "confirm+ confirm+ confirmation+ confirmation+ destroyed- destroyed+ ask before+ ask before-",
		skin .. ": each of the two rows is found by confirm and confirmation by itself; destroyed is the second row's word alone, and Ask Before the first's name: " .. table.concat(alone, " "))
	go(P, M, "look")
	k = find("destroyed")
	check(settings() == "makeRoomAsk,makeRoomAskRare" and heads(P) == "Loot Helper" and left(row(P, "check", "makeRoomAskRare")) == 28 and left(row(P, "check", "makeRoomAsk")) == 10,
		skin .. ": destroyed, a keyword of Always Ask for Rare or Better alone, finds it, a step in under the switch it belongs to: " .. settings())
	k = find("always ask for rare")
	check(settings() == "makeRoomAsk,makeRoomAskRare" and row(P, "check", "makeRoomAskRare").box:IsEnabled(), skin .. ": by its name: " .. settings())
	k = find("blue and purple")
	check(settings() == "makeRoomAsk,makeRoomAskRare", skin .. ": and by its help")
	n:Set("makeRoomAsk", true); M.runTimers()
	k = find("always ask for rare")
	rare = row(P, "check", "makeRoomAskRare")
	check(rare and rare.box:GetChecked() == true and not rare.box:IsEnabled() and rare.box:GetAlpha() == 0.5, skin .. ": in the results too it is greyed and shown ticked while Ask Before Destroying is on")
	n:Set("makeRoomAsk", false); M.runTimers()

	-- the two lists: each More card's name is the heading
	k = find("loot exclusion list")
	check(next(k) == nil and heads(P) == NEVER and titles(P) == "Results:|Loot Helper" and under(P, hasText(P, NEVER_TEXTS[1])) == NEVER and hasText(P, NEVER_TEXTS[2]) and hasText(P, "Loot Exclusion List: 2 items") and buttons(P) == "Manage...|Clear All"
		and under(P, button(P, "Manage...")) == NEVER and left(button(P, "Manage...")) == 10 and #shown(P, "text") == 3, skin .. ": Loot Exclusion List, by its name: its texts, its count and its two buttons under its heading: " .. heads(P))
	k = find("protected items")
	check(next(k) == nil and heads(P) == PROT and under(P, hasText(P, PROT_TEXT)) == PROT and hasText(P, "Protected Items: 1 item") and buttons(P) == "Manage...|Clear All" and #shown(P, "text") == 2, skin .. ": Protected Items the same: " .. heads(P))
	k = find("clear all")
	local got = {}
	for _, b in ipairs(shown(P, "btn")) do if b.label.text == "Clear All" then got[#got + 1] = tostring(onPage(P, b)) .. " > " .. tostring(under(P, b)) end end
	check(table.concat(got, " | ") == "Loot Helper > Loot Exclusion List | Loot Helper > Protected Items | Disenchant Helper > DE Exclusion List" and #shown(P, "text") == 0,
		skin .. ": Clear All, a button's name, finds each list's row of buttons under its card's name, and no text: " .. table.concat(got, " | "))
	-- a button in the results works: it asks, and Yes clears that list
	for _, b in ipairs(shown(P, "btn")) do if b.label.text == "Clear All" and under(P, b) == NEVER then click(M, b) end end
	check(asked(n) == "Ask about all 2 items again?", skin .. ": the Loot Exclusion List's Clear All in the results asks as on the page: " .. tostring(asked(n)))
	answer(n, M, true)
	got = {}
	for _, b in ipairs(shown(P, "btn")) do if b.label.text == "Clear All" then got[#got + 1] = tostring(under(P, b)) end end
	check(next(n.MakeRoom:Never()) == nil and n.MakeRoom:Protected()[9731] == true and n.Disenchant:Never()[7001] == true and P:Searching() and table.concat(got, " | ") == "Protected Items | DE Exclusion List",
		skin .. ": and Yes clears that list and no other, the search still open, its buttons gone from the results: " .. table.concat(got, " | "))
	n.MakeRoom:Never()[9702] = true; n.MakeRoom:Never()[9720] = true

	-- the callout: a heading named for its title, with its three texts
	k = find("what shows up first")
	local h = head(P, FIRST)
	check(h and not (h.info and h.info:IsShown()) and titles(P):find("^Results:|Loot Helper") ~= nil and onPage(P, h) == "Loot Helper" and hasText(P, FIRST_TEXTS[1]) and hasText(P, FIRST_TEXTS[2]) and hasText(P, FIRST_TEXTS[3])
		and under(P, hasText(P, FIRST_TEXTS[1])) == FIRST and under(P, hasText(P, FIRST_TEXTS[3])) == FIRST and top(hasText(P, FIRST_TEXTS[1])) < top(hasText(P, FIRST_TEXTS[2])) and top(hasText(P, FIRST_TEXTS[2])) < top(hasText(P, FIRST_TEXTS[3]))
		and left(hasText(P, FIRST_TEXTS[1])) == 10 and #shown(P, "note") == 0 and #shown(P, "notebox") == 0 and not k.makeRoom,
		skin .. ": What Shows Up First, by its name: a heading on the Loot Helper's page with its three texts under it, and none of the page's settings")
	k = find("profession window")
	check(next(k) == nil and hasText(P, NOTHING) and #shown(P, "head") == 0, skin .. ": its texts are not searched by themselves, as explanations never were: a phrase only they have finds nothing")
	k = find("loot helper")
	check(heads(P):find("^Loot Helper|Loot Exclusion List|Protected Items|What Shows Up First") ~= nil and titles(P):find("^Results:|Loot Helper") ~= nil and k.makeRoom and k.makeRoomValue and k.makeRoomAsk and k.makeRoomAskRare
		and hasText(P, FIRST_TEXTS[3]) and hasText(P, PROT_TEXT) and buttons(P):find("Manage...|Clear All|Manage...|Clear All", 1, true) == 1, skin .. ": the page's name finds it whole, each card's name a heading, the callout's last: " .. heads(P))
	check(not hasText(P, LH_OPENING), skin .. ": (the opening line is not part of the results, as on every redone page: it belongs to the page, not to a card)")

	-- Disenchant Helper
	k = find("adds the disenchant helper button")
	check(settings() == "deEnabled" and heads(P) == "Disenchant Helper" and titles(P) == "Results:|Disenchant Helper" and #shown(P, "btn") == 0, skin .. ": the Disenchant Helper's switch, by its help, under its plain card's name: " .. heads(P))
	k = find("open disenchant helper")
	check(settings() == "deEnabled" and buttons(P) == "Open Disenchant Helper" and under(P, button(P, "Open Disenchant Helper")) == "Disenchant Helper" and onPage(P, button(P, "Open Disenchant Helper")) == "Disenchant Helper" and left(button(P, "Open Disenchant Helper")) == 10
		and top(button(P, "Open Disenchant Helper")) > top(row(P, "check", "deEnabled")) and heads(P) == "Disenchant Helper", skin .. ": Open Disenchant Helper, by its name, under the same heading, after the switch, whose help has the same words")
	k = find("disenchant must beat")
	check(settings() == "deMargin" and heads(P) == SUGGESTS and titles(P) == "Results:|Disenchant Helper" and left(row(P, "step", "deMargin")) == 10 and left(head(P, SUGGESTS)) == 0,
		skin .. ": Disenchant Must Beat Selling By, under What It Suggests, its card's name, not indented and without the switch: " .. settings())
	k = find("worth this much more than selling")
	check(settings() == "deMargin", skin .. ": by its help")
	k = find("selling at the ah must")
	check(settings() == "deAhMargin" and heads(P) == SUGGESTS, skin .. ": Selling at the AH Must Beat the Vendor By, by its name: " .. settings())
	k = find("than the vendor")
	check(settings() == "deAhMargin", skin .. ": by its help")   -- (by design since 2.7.5: "5% cut" is in both helps)
	k = find("leveling enchanting")
	check(settings() == "deLeveling" and heads(P) == SUGGESTS and seg(row(P, "seg", "deLeveling")) == "auto=Automatic*,always=Always,never=Never", skin .. ": Leveling Enchanting, by its name: " .. settings())
	k = find("is suggested even when")
	check(settings() == "deLeveling", skin .. ": by its help's new words")
	k = find("wins even when")
	check(next(k) == nil and hasText(P, NOTHING), skin .. ": and no longer by the words it said before")
	k = find("always never")
	check(k.deLeveling == "seg" and under(P, row(P, "seg", "deLeveling")) == SUGGESTS, skin .. ": by two of its options' names")
	click(M, segBtn(row(P, "seg", "deLeveling"), "always"))
	check(n.db.deLeveling == "always" and P:Searching(), skin .. ": a choice in the results works: Always is saved")
	n:Set("deLeveling", "auto"); M.runTimers()
	k = find("include epics")
	check(settings() == "deIncludeEpics" and heads(P) == SUGGESTS, skin .. ": Include Epics, by its name")
	k = find("list epic items")
	check(settings() == "deIncludeEpics", skin .. ": by its help")
	k = find("skip refundable")
	check(settings() == "deSkipRefundable" and heads(P) == SUGGESTS, skin .. ": Skip Refundable and Tradeable Items, by its name")
	k = find("trade to your group")
	check(settings() == "deSkipRefundable", skin .. ": by its help")
	k = find("what it suggests")
	check(settings() == "deAhMargin,deIncludeEpics,deLeveling,deMargin,deSkipRefundable" and heads(P) == SUGGESTS and #shown(P, "btn") == 0 and #shown(P, "text") == 0, skin .. ": the card's name finds its five rows, and only them: " .. settings())
	k = find("de exclusion list")
	check(next(k) == nil and heads(P) == DE_NEVER and titles(P) == "Results:|Disenchant Helper" and under(P, hasText(P, DE_NEVER_TEXT)) == DE_NEVER and hasText(P, "DE Exclusion List: 1 item") and buttons(P) == "Manage...|Clear All" and #shown(P, "text") == 2,
		skin .. ": DE Exclusion List, by its name: its texts and its two buttons: " .. heads(P))
	k = find("learned results")
	check(next(k) == nil and heads(P) == LEARNED and under(P, hasText(P, LEARN_TEXT)) == LEARNED and hasText(P, "Disenchants on record, shared by all your characters: 2.") and buttons(P) == "Forget Learned Results" and under(P, button(P, "Forget Learned Results")) == LEARNED,
		skin .. ": Learned Results, by its name: how estimates are made, how many are on record, and its button: " .. heads(P))
	k = find("forget learned")
	check(next(k) == nil and heads(P) == LEARNED and titles(P) == "Results:|Disenchant Helper" and buttons(P) == "Forget Learned Results" and left(button(P, "Forget Learned Results")) == 10 and #shown(P, "text") == 0, skin .. ": Forget Learned Results, by its own name, alone under that heading")
	k = find("opt-in")
	-- (by design since 2.0.0-beta18: "opt-in", the card's old name and in its new one, finds Helper Opt-In: its one text and Ask Again)
	check(next(k) == nil and heads(P) == OPT and titles(P) == "Results:|Disenchant Helper" and under(P, hasText(P, OPT_OUT)) == OPT and buttons(P) == "Ask Again" and under(P, button(P, "Ask Again")) == OPT, skin .. ": Opt-in, by its name: its text and Ask Again: " .. heads(P))
	k = find("ask again")
	check(buttons(P) == "Ask Again" and under(P, button(P, "Ask Again")) == OPT and onPage(P, button(P, "Ask Again")) == "Disenchant Helper" and #shown(P, "text") == 0, skin .. ": Ask Again, by its name, alone under Opt-in")
	click(M, button(P, "Ask Again"))
	check(n.cdb.deOfferDeclined == nil and P:Searching() and button(P, "Ask Again") == nil and hasText(P, NOTHING), skin .. ": pressed in the results it forgets the answer, and with it the button goes from them")
	n.cdb.deOfferDeclined = true
	k = find("disenchant helper")
	check(heads(P):find("^Disenchant Helper|What It Suggests|DE Exclusion List|Learned Results|Helper Opt%-In") ~= nil and titles(P):find("^Results:|Disenchant Helper") ~= nil and k.deEnabled and k.deMargin and k.deAhMargin and k.deLeveling and k.deIncludeEpics and k.deSkipRefundable
		and hasText(P, OPT_OUT) and buttons(P):find("Open Disenchant Helper|Manage...|Clear All|Forget Learned Results|Ask Again", 1, true) == 1, skin .. ": the page's name finds it whole, each card's name a heading, in the page's order: " .. heads(P))
	check(not hasText(P, DE_OPENING), skin .. ": (its opening line is not part of the results either)")
	check(under(P, row(P, "check", "deEnabled")) == "Disenchant Helper" and under(P, row(P, "step", "deMargin")) == SUGGESTS and under(P, button(P, "Ask Again")) == OPT and left(row(P, "check", "deSkipRefundable")) == 10, skin .. ": each row under its own card's heading")

	-- nothing for a word no row has; and the search over, the page is as it was
	k = find("zzqx")
	check(next(k) == nil and hasText(P, NOTHING) and #shown(P, "btn") == 0, skin .. ": (a word no setting has finds nothing)")
	P:SetQuery(""); M.runTimers()
	check(not P:Searching() and P.page == "look" and #shown(P, "pagetitle") == 1 and #shown(P, "head") == 0, skin .. ": clearing the box is back on the page it started from")
	go(P, M, "loothelper")
	find("clear all")
	P:SetQuery(""); M.runTimers()
	check(P.page == "loothelper" and openOnes(P) == "" and keyList(P) == LH_KEYS and mores(P) == "Loot Exclusion List = 2 items | Protected Items = 1 item" and #shown(P, "caption") == 1 and #shown(P, "note") == 1 and #shown(P, "btn") == 0
		and titled(n, P, "loothelper", "Loot Helper", "ui-pouch.tga"), skin .. ": a search from the Loot Helper's page opens nothing: over, the page is folded as before: " .. mores(P))
	go(P, M, "dehelper")
	click(M, more(P, LEARNED))
	find("include epics")
	P:SetQuery(""); M.runTimers()
	check(P.page == "dehelper" and openOnes(P) == LEARNED and button(P, "Forget Learned Results") ~= nil and #shown(P, "card") == 2 and keyList(P) == "deEnabled" and titled(n, P, "dehelper", "Disenchant Helper", "ui-disenchant.tga"),
		skin .. ": and on the Disenchant Helper's, a card that was open is still the open one, and no other")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- with nothing on the lists, a list's buttons are not on the page, so their names find nothing there
	local n, M, P = boot("modern")
	go(P, M, "look")
	P:SetQuery("clear all"); M.runTimers()
	check(button(P, "Clear All") == nil and button(P, "Manage...") == nil, "with every list empty, Clear All finds no list's buttons")
	P:SetQuery("forget learned"); M.runTimers()
	check(button(P, "Forget Learned Results") == nil and hasText(P, NOTHING), "with nothing on record, Forget Learned Results is not there to find")
	P:SetQuery("ask again"); M.runTimers()
	check(button(P, "Ask Again") == nil, "and a character that never said no has no Ask Again")
	P:SetQuery("loot exclusion list"); M.runTimers()
	check(heads(P) == NEVER and hasText(P, NEVER_EMPTY) and buttons(P) == "" and #shown(P, "text") == 3, "the empty list's card is found by its name, with its empty line")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 12. Links to the headings the pages had still land
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	local function link(page, heading)
		go(P, M, "look")
		local ok, y = P:Open(page, heading)
		M.runTimers()
		return ok, y
	end
	-- Loot Helper: the heading the plain card took over, then each list by the name it kept
	for _, h in ipairs({ "Loot Helper", "loot helper" }) do
		local ok, y = link("loothelper", h)
		check(ok and y and P.page == "loothelper" and y == top(plain(P)) and #shown(P, "card") == 1 and openOnes(P) == "", skin .. ": a link to Loot Helper > " .. h .. " lands on the plain card, and opens nothing")
	end
	local ok, y = link("loothelper", NEVER)
	check(ok and y and P.page == "loothelper" and openOnes(P) == NEVER and y == top(more(P, NEVER)) and y > top(plain(P)) and hasText(P, NEVER_EMPTY), skin .. ": a link to Loot Helper > Loot Exclusion List opens that card and lands on it")
	ok, y = link("loothelper", PROT)
	check(ok and y and openOnes(P) == PROT and y == top(more(P, PROT)) and y == top(more(P, NEVER)) + 36 and hasText(P, PROT_EMPTY) and not hasText(P, NEVER_EMPTY), skin .. ": Loot Helper > Protected Items opens that one, and the card a link opened before folds: " .. tostring(y))
	ok, y = link("loothelper", "protected items")
	check(ok and y and openOnes(P) == PROT and y == top(more(P, PROT)), skin .. ": a card's name in any case opens it")
	-- the callout: a link lands on it, and opens nothing
	ok, y = link("loothelper", FIRST)
	check(ok and y and P.page == "loothelper" and note(P, FIRST) and y == top(note(P, FIRST)) and y > top(more(P, PROT)) and openOnes(P) == PROT, skin .. ": Loot Helper > What Shows Up First, which was a sub-heading, lands on the callout, and the open card stays open")
	ok, y = link("loothelper", "No Such Heading")
	check(ok and y == nil and P.page == "loothelper" and openOnes(P) == PROT, skin .. ": (a heading the page does not have leaves it at the top, as it was)")
	ok, y = P:Open("loothelper")
	check(ok and y == nil and P.page == "loothelper" and row(P, "check", "makeRoom") ~= nil, skin .. ": and a link to the page alone opens it")
	-- Disenchant Helper
	ok, y = link("dehelper", "Disenchant Helper")
	check(ok and y and P.page == "dehelper" and y == top(plain(P)) and openOnes(P) == "" and #shown(P, "card") == 1, skin .. ": a link to Disenchant Helper > Disenchant Helper lands on the plain card, and opens nothing")
	for i, title in ipairs(DE_TITLES) do
		ok, y = link("dehelper", title)
		local m = more(P, title)
		check(ok and y and P.page == "dehelper" and openOnes(P) == title and m and y == top(m) and y == top(more(P, SUGGESTS)) + (i - 1) * 36, skin .. ": a link to Disenchant Helper > " .. title .. " opens that card, only that, and lands on it: " .. tostring(y))
	end
	check(hasText(P, OPT_TEXT) and hasText(P, OPT_NOT), skin .. ": (Opt-in, the last, shows its texts)")
	ok, y = P:Open("nosuchpage", "Opt-in")
	check(ok == false and P.page == "dehelper", skin .. ": (a page Settings does not have is refused, as before)")
	-- each page keeps the card a link last opened on it
	go(P, M, "loothelper")
	check(openOnes(P) == PROT, skin .. ": (each page keeps the card a link last opened on it)")

	-- What's New's older notes that send the player to these pages still open them
	local WN = n.WhatsNew
	P.moreOpen = {}
	local t = WN.Linkify("Turn it on in Settings > Automations > Loot Helper. Then")
	check(t:find("|Hbagsmith:settings:loothelper:|hSettings > Automations > Loot Helper|h|r. Then", 1, true) ~= nil, skin .. ": an older note's Settings > Automations > Loot Helper is still a link to the Loot Helper's page")
	go(P, M, "general")
	check(WN.OnLink("bagsmith:settings:loothelper:") and P.page == "loothelper" and openOnes(P) == "" and titled(n, P, "loothelper", "Loot Helper", "ui-pouch.tga") and row(P, "check", "makeRoom") ~= nil, skin .. ": and it opens that page, titled, with nothing unfolded")
	t = WN.Linkify("in Settings > Automations > Disenchant Helper first.")
	go(P, M, "general")
	check(t:find("|Hbagsmith:settings:dehelper:|hSettings > Automations > Disenchant Helper|h|r first.", 1, true) ~= nil and WN.OnLink("bagsmith:settings:dehelper:") and P.page == "dehelper" and openOnes(P) == ""
		and titled(n, P, "dehelper", "Disenchant Helper", "ui-disenchant.tga"), skin .. ": Settings > Automations > Disenchant Helper the same")
	local NAMES = { loothelper = { "Settings > Loot Helper", "Settings > Automations > Loot Helper" }, dehelper = { "Settings > Disenchant Helper", "Settings > Automations > Disenchant Helper" } }
	local links, mentions, opened, bad = { loothelper = 0, dehelper = 0 }, { loothelper = 0, dehelper = 0 }, 0, {}
	for _, e in ipairs(WN.ENTRIES) do
		for _, it in ipairs(e.items or {}) do
			for key, words in pairs(NAMES) do for _, w in ipairs(words) do mentions[key] = mentions[key] + select(2, it:gsub((w:gsub("%p", "%%%0")), "")) end end
			for key, heading, text in WN.Linkify(it):gmatch("|Hbagsmith:settings:(%w+):([^|]*)|h([^|]*)|h") do
				if NAMES[key] then
					links[key] = links[key] + 1
					go(P, M, "general")
					if WN.OnLink("bagsmith:settings:" .. key .. ":" .. heading) and P.page == key and heading == "" and (text == NAMES[key][1] or text == NAMES[key][2]) and openOnes(P) == "" and #shown(P, "pagetitle") == 1 and #shown(P, "head") == 0 then opened = opened + 1
					else bad[#bad + 1] = text end
				end
			end
		end
	end
	check(links.loothelper >= 2 and links.dehelper >= 1 and links.loothelper == mentions.loothelper and links.dehelper == mentions.dehelper,
		skin .. ": every older note that says Settings > Loot Helper or Settings > Disenchant Helper, under Automations or not, is still a link: " .. links.loothelper .. ", " .. links.dehelper)
	check(opened == links.loothelper + links.dehelper and #bad == 0, skin .. ": and each opens its page, with nothing unfolded (" .. table.concat(bad, "; ") .. ")")
	-- and a note that names a card
	t = WN.Linkify("See Settings > Loot Helper > Protected Items for it.")
	go(P, M, "general")
	check(t:find("|Hbagsmith:settings:loothelper:Protected Items|hSettings > Loot Helper > Protected Items|h|r for it.", 1, true) ~= nil and WN.OnLink("bagsmith:settings:loothelper:Protected Items") and P.page == "loothelper" and openOnes(P) == PROT,
		skin .. ": a note's Settings > Loot Helper > Protected Items is a link that opens the Loot Helper's page with that card unfolded")
	t = WN.Linkify("Look in Settings > Automations > Disenchant Helper > Learned Results.")
	go(P, M, "general")
	check(t:find("|Hbagsmith:settings:dehelper:|hSettings > Automations > Disenchant Helper|h", 1, true) ~= nil and WN.OnLink("bagsmith:settings:dehelper:Learned Results") and P.page == "dehelper" and openOnes(P) == LEARNED and hasText(P, LEARN_TEXT),
		skin .. ": and a link to the Disenchant Helper's Learned Results opens that card")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 13. The two pages' titles, among every page's
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	-- the title row is one row used by every page: coming from a page that wears a view tag, the Helpers' has none
	go(P, M, "bagcols")
	local t = shown(P, "pagetitle")[1]
	check(t and t.viewTag and t.viewTag:IsShown() and t.viewTag.view == "List view", skin .. ": (Bag Columns' title wears a List view tag)")
	go(P, M, "loothelper")
	local t2 = shown(P, "pagetitle")[1]
	check(t2 == t and t2.page == "loothelper" and t2.text.text == "Loot Helper" and not t2.viewTag:IsShown() and t2.viewTag.view == nil and P.PAGE_VIEW.loothelper == nil and P.PAGE_VIEW.dehelper == nil,
		skin .. ": the same row is the Loot Helper's title next, and its tag is gone: these pages are for no one view")
	go(P, M, "dehelper")
	t2 = shown(P, "pagetitle")[1]
	check(t2 == t and t2.page == "dehelper" and t2.text.text == "Disenchant Helper" and t2.icon.texture == MEDIA .. "ui-disenchant.tga" and not t2.viewTag:IsShown(), skin .. ": and the Disenchant Helper's after it")
	-- the two icons are their own, and no page's icon is nudged but the mark's
	check(P.PAGE_ICON.loothelper == MEDIA .. "ui-pouch.tga" and P.PAGE_ICON.dehelper == MEDIA .. "ui-disenchant.tga" and P.PAGE_ICON.loothelper ~= P.PAGE_ICON.automation and P.ICON_NUDGE[P.PAGE_ICON.loothelper] == nil and P.ICON_NUDGE[P.PAGE_ICON.dehelper] == nil,
		skin .. ": the pouch and the disenchant icon are these two pages' own, neither nudged")
	-- every page in the list has exactly one title row and, outside a search, no heading
	-- (by design since 2.3.0-beta4, Shweep, of the drawing: "what you shared originally was fine": Item Icons' At a Glance
	-- and Corners & Marks' Icon Corners and Marks are headings on the page, the two pages that have them)
	local HEADED = { icons = true, iconcorners = true }
	local bad, count = {}, 0
	for _, b in ipairs(P.navButtons) do
		if b.page and b.page ~= "about" then
			count = count + 1
			go(P, M, b.page)
			local rows = shown(P, "pagetitle")
			if not (#rows == 1 and rows[1].page == b.page and rows[1].text.text == b.text.text and rows[1].icon.texture == P.PAGE_ICON[b.page] and (#shown(P, "head") == 0 or HEADED[b.page]) and top(rows[1]) == 4) then bad[#bad + 1] = b.page end
		end
	end
	check(count == 27 and #bad == 0, skin .. ": every one of the 27 pages in the list has one title row with its name and icon, and no heading but Item Icons' and Corners & Marks': " .. table.concat(bad, ","))   -- (by design since 2.3.0-beta4: 27 pages)
	-- in the list the two pages are where they were, under Helpers, after Automations
	local order = {}
	for _, b in ipairs(P.navButtons) do if b.page == "automation" or b.page == "loothelper" or b.page == "dehelper" or b.page == "keys" then order[#order + 1] = b.page .. "=" .. b.text.text end end
	check(table.concat(order, ",") == "automation=Automations,loothelper=Loot Helper,dehelper=Disenchant Helper,keys=Keybindings", skin .. ": in the list they are where they were, after Automations: " .. table.concat(order, ","))
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	local f = assert(io.open("tests/releases/2.0/core_2_0_0_beta8_helpers_tests.lua", "r"))
	local src = f:read("*a"); f:close()
	check(not src:find("\226\128\148", 1, true) and not src:find("\226\128\147", 1, true), "no em dash or en dash in this set")
end
