-- ======== 2.0.0-beta5, the Item Icons page ========
-- The Settings redesign reaches Item Icons (beta1 did the frame, Style and Windows; Automations is redone in this beta
-- too, in core_2_0_0_beta5_automations_tests.lua). The page as Shweep settled it with the mockup:
--   an opening line; a plain card with the two choices most players change, Rarity Borders and Icon Border Weight, as
--   picture cards; then four folded More cards, each saying in a line what it holds: Special Bag Slot Indicators (the
--   kinds that are on), Size and Dimming (the icon size, junk dimmed or not), Marks (the marks that are on) and Icon
--   Corners. Gold Frame for Quest Items moves from the top of the page into Marks. A special bag's Empty and Filled
--   Slots choices are picture cards too, every kind sharing one set of drawings.
-- Why this set: nothing saved changes and every setting keeps its key, name and help, so most of it compares the page
-- with what it held before; the rest is the fold, the lines, the drawings, and that search and links still see
-- through the fold.
-- (by design since 2.0.0-beta6, Shweep on beta5: "can quest items also be a skeleton under rarity borders?"; "I do
-- think slightly toned down color-wise") Two things this set pinned have changed, and its checks say so where they do.
-- Gold Frame for Quest Items is back on the plain card, right under Rarity Borders, as two picture cards (beta5 had
-- moved it into Marks as a switch), so the plain card holds three rows and Marks' line no longer names the gold
-- frame. And a border in a drawing is its rarity's color made quieter, not the game's full color.
-- (by design since 2.0.0-beta7, Shweep: "we use the term borders and frames interchangeably - let's use the word
-- frame"; of Gold Frame's help, "the second half of that is so confusing") The page's words say frame: its opening
-- line, Rarity Frames (it was Rarity Borders), Icon Frame Weight (Icon Border Weight) and its help, and Gold Frame for
-- Quest Items' help is the line he chose. The keys are as they were. The constants and names below carry the new words.

local function boot(skin, version)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern" } }, whatsNewSeen = "1.12.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = version or "2.0.0-beta5"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	return n, M, P
end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function mores(P) local t = {}; for _, w in ipairs(shown(P, "more")) do t[#t + 1] = w.title .. " = " .. tostring(w.summary) end; return table.concat(t, " | ") end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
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
local function anyRow(P, key) for _, pool in ipairs(POOLS) do local w = row(P, pool, key); if w then return w end end end
local function card(P, key, value) local r = row(P, "pick", key); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end
local function cardNames(r)
	local names = {}
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() then names[#names + 1] = c.label.text .. (c.active and "*" or "") end end
	return table.concat(names, "|")
end
-- where a row sits on the page: how far down, and how far in from the left
local function top(w) return -(w.points[1][5]) end
local function left(w) return w.points[1][4] end
local function heads(P) local t = {}; for _, h in ipairs(shown(P, "head")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
-- the heading a row is listed under (search results): the last one above it
local function under(P, w)
	local best
	for _, h in ipairs(shown(P, "head")) do if w and top(h) < top(w) and (not best or top(h) > top(best)) then best = h end end
	return best and best.text.text or nil
end
local function openAll(P, M) P.moreOpen = setmetatable({}, { __index = function() return true end }); P:Refresh(); M.runTimers() end
-- the pieces a card's drawing is made of, by tone
local function tones(c)
	local t = {}
	for _, px in ipairs(c.px or {}) do if px:IsShown() then t[px.tone] = (t[px.tone] or 0) + 1 end end
	return t
end
local KINDS = { "ammo", "cooking", "enchanting", "engineering", "herb", "leatherworking", "mining", "quiver", "reagent", "soul", "fishing", "trinket" }
-- (by design since 2.0.0-beta18, Shweep, of the names offered: "all sounds good": the second card is Icon Size & Dimming; it
-- was Size and Dimming. Through this set the card is found and read by its new name; a search or a link that says the old
-- one, "size and dimming", still finds it, as tried below.)
-- (by design since 2.3.0-beta3, Shweep: "let's update Icon Size & Dimming ... says nothing about Junk and unusable items
-- is lost inside there", his "A - two cards": the second card is Icon Size, the third Junk & Unusable Items; a link or a
-- search that says "Icon Size & Dimming" or "size and dimming" lands on Junk & Unusable Items, as tried below.)
local TITLES = { "Special Bag Slot Indicators", "Icon Size", "Junk & Unusable Items", "Marks", "Icon Corners" }
local CORNERS_LINE = "Choose what shows in each corner of an icon"
local WEIGHT_HELP = "Bold makes frames brighter in the Classic skin and thicker in the Modern skin."   -- (by design since 2.0.0-beta7: the note at the top)
local QUEST_HELP = "Shows a gold frame on quest items."   -- (by design since 2.0.0-beta7: the note at the top)
local FILLED_HELP = "Frame Color shows this color instead of the item's rarity color."

------------------------------------------------------------------------
-- 1. The opening line and the plain card: Rarity Borders and Icon Border Weight as picture cards
--    (by design since 2.0.0-beta6: and Gold Frame for Quest Items between them)
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("icons"); M.runTimers()
	local texts = shown(P, "text")
	check(#shown(P, "head") == 0 and #texts == 1 and texts[1].text.text == "Frames, marks and corners on your item icons.",
		skin .. ": Item Icons opens with a line saying what the page is for, and no headed card: " .. tostring(texts[1] and texts[1].text.text))
	local title = shown(P, "pagetitle")
	check(#title == 1 and title[1].text.text == "Item Icons" and top(texts[1]) > top(title[1]), skin .. ": under the page's name")
	-- closed, the page is that line, one plain card with two picture rows, a quiet More and four folded cards
	-- (by design since 2.0.0-beta6: questFrame is on the plain card, so in this list of the page's keys)
	check(keyList(P) == "border,borderWeight,questFrame" and #shown(P, "pick") == 3 and #shown(P, "seg") == 0 and #shown(P, "card") == 1,
		skin .. ": the plain card holds Rarity Borders, Gold Frame for Quest Items and Icon Border Weight, as picture rows, and nothing else: " .. keyList(P))
	local b, w = row(P, "pick", "border"), row(P, "pick", "borderWeight")
	local qf = row(P, "pick", "questFrame")
	check(qf and qf.text.text == "Gold Frame for Quest Items" and cardNames(qf) == "Gold Frame*|Off" and qf.help:IsShown() and qf.help.text == QUEST_HELP
		and top(b) < top(qf) and top(qf) < top(w) and left(qf) == 10, skin .. ": Gold Frame for Quest Items is two picture cards right under Rarity Borders, with its help: " .. cardNames(qf))
	-- (2.0.0-beta11 gave Rarity Frames a line of help and 2.0.0-beta12 took it out again, by design both times, on
	-- Shweep's word: this check is as it was before the two)
	check(b.text.text == "Rarity Frames" and cardNames(b) == "All*|Green and Up|Off" and not b.help:IsShown(), skin .. ": Rarity Borders is three picture cards, the one in use marked: " .. cardNames(b))
	check(w.text.text == "Icon Frame Weight" and cardNames(w) == "Normal*|Bold" and w.help:IsShown() and w.help.text == WEIGHT_HELP, skin .. ": Icon Border Weight is two, and keeps its help line: " .. cardNames(w))
	check(top(b) < top(w) and left(b) == 10 and left(w) == 10 and top(b) > top(texts[1]), skin .. ": Rarity Borders first, both on the card under the opening line")
	-- a picture row's cards answer as written buttons did
	check(b.btns == b.cards and w.btns == w.cards and b.btns[2].value == "unc" and b.btns[2].label.text == "Green and Up", skin .. ": a picture row's cards answer as its written buttons did")
	-- each card has a drawing
	local counts = {}
	for _, c in ipairs(b.cards) do counts[#counts + 1] = c.drawn end
	for _, c in ipairs(w.cards) do counts[#counts + 1] = c.drawn end
	check(table.concat(counts, ",") == "25,17,5,15,15", skin .. ": each of the five cards has its drawing: " .. table.concat(counts, ","))
	-- the cards side by side under the name, the drawing at its own size (one to one on a 132 wide card)
	local c1, c2, c3 = b.cards[1], b.cards[2], b.cards[3]
	check(c1:GetWidth() == 132 and c2.points[1][4] == 140 and c3.points[1][4] == 280 and c1.points[1][5] == c2.points[1][5] and c1.canvas:GetWidth() == 120 and c1.canvas:GetHeight() == 56,
		skin .. ": the cards sit side by side, each 132 wide with a 120 by 56 drawing")
	-- pressing a card sets it, and the accent moves
	click(M, card(P, "border", "unc"))
	check(n.db.border == "unc" and cardNames(row(P, "pick", "border")) == "All|Green and Up*|Off", skin .. ": pressing Green and Up sets it: " .. tostring(n.db.border))
	click(M, card(P, "border", "off"))
	check(n.db.border == "off" and cardNames(row(P, "pick", "border")) == "All|Green and Up|Off*", skin .. ": pressing Off sets it")
	click(M, card(P, "border", "all"))
	check(n.db.border == "all" and card(P, "border", "all").active and not card(P, "border", "off").active, skin .. ": and All")
	click(M, card(P, "borderWeight", "bold"))
	check(n.db.borderWeight == "bold" and cardNames(row(P, "pick", "borderWeight")) == "Normal|Bold*", skin .. ": pressing Bold sets it")
	click(M, card(P, "borderWeight", "normal"))
	check(n.db.borderWeight == "normal" and card(P, "borderWeight", "normal").active, skin .. ": and Normal")
	-- the one in use wears the accent, two pixels; the others a quiet line
	local on, off = card(P, "border", "all"), card(P, "border", "unc")
	local ar, ag, ab = n.Skins:Accent()
	check(on.edge[1].color[1] == ar and on.edge[1].color[2] == ag and on.edge[1].color[3] == ab and on.edge[1].color[4] == 1 and off.edge[1].color[4] == 0.7 and on.label.textColor[1] == n.Skins:Color("heading") and off.label.textColor[1] == n.Skins:Color("muted"),
		skin .. ": the one in use has the accent around it and its name in the heading color")
	-- a quiet More above the folded cards
	local cap = shown(P, "caption")
	local first = shown(P, "more")[1]
	check(#cap == 1 and cap[1].label == "More" and top(cap[1]) > top(w) and first and top(cap[1]) < top(first) and first.title == TITLES[1], skin .. ": a quiet More between the plain card and the folded ones, " .. TITLES[1] .. " the first of them")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. Four More cards, closed, each saying in a line what it holds
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("icons"); M.runTimers()
	-- a fresh profile
-- (by design since 2.0.0-beta18, Shweep, of the names offered: "all sounds good": Icon Size & Dimming, was Size and Dimming)
	check(mores(P) == "Special Bag Slot Indicators = None on | Icon Size = 37, in Icons view | Junk & Unusable Items = Junk not dimmed, unusable items in red | Marks = Green dot on new items | Icon Corners = " .. CORNERS_LINE,
		skin .. ": five More cards, in order, and what each holds on a fresh profile: " .. mores(P))   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	local closed, down = true, true
	for i, t in ipairs(TITLES) do
		local m = more(P, t)
		if not m or m.open then closed = false end
		if m and i > 1 and top(m) ~= top(more(P, TITLES[i - 1])) + 36 then down = false end
		if m and (m.text.text ~= t or m.sum.text ~= m.summary or m.key ~= "icons/" .. t) then closed = false end
	end
	check(closed and down and #shown(P, "more") == 5, skin .. ": all five closed, one under the other, each a single line with its name and its line")   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	check(#shown(P, "cornerCards") == 0 and #shown(P, "dropdown") == 0 and #shown(P, "check") == 0 and #shown(P, "step") == 0 and #shown(P, "color") == 0 and #shown(P, "btn") == 0,
		skin .. ": closed, none of their settings is on the page")

	-- Special Bag Slot Indicators: the kinds that are on, by name while there are one or two
	local function bags() return more(P, "Special Bag Slot Indicators").summary end
	n:Set("glow_herb", true); M.runTimers()
	check(bags() == "Herb Bag is on", skin .. ": one kind on: " .. bags())
	n:Set("glow_soul", true); M.runTimers()
	check(bags() == "Herb Bag and Soul Bag are on", skin .. ": two kinds on, in the order of the list: " .. bags())
	n:Set("glow_quiver", true); M.runTimers()
	check(bags() == "3 kinds are on", skin .. ": three kinds on: " .. bags())
	n:Set("glow_herb", false); M.runTimers()
	check(bags() == "Quiver and Soul Bag are on", skin .. ": one off again: " .. bags())
	n:Set("glow_soul", false); M.runTimers()
	check(bags() == "Quiver is on", skin .. ": and another: " .. bags())
	for _, k in ipairs(KINDS) do n:Set("glow_" .. k, true) end
	M.runTimers()
	check(bags() == "12 kinds are on", skin .. ": every kind on: " .. bags())
	for _, k in ipairs(KINDS) do n:Set("glow_" .. k, false) end
	M.runTimers()
	check(bags() == "None on", skin .. ": all off again: " .. bags())
	-- a kind's other settings do not count: only its switch
	n:Set("glowEmpty_herb", "frame"); n:Set("glowColor_herb", "112233"); M.runTimers()
	check(bags() == "None on", skin .. ": a kind's style and color do not make it on: " .. bags())

	-- Icon Size: the icon size; Junk & Unusable Items: junk dimmed and how, the red overlay on or off   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	local function size() return more(P, "Icon Size").summary end
	local function junk() return more(P, "Junk & Unusable Items").summary end
	n:Set("dimJunk", true); M.runTimers()
	check(junk() == "Junk in Sepia, unusable items in red" and size() == "37, in Icons view", skin .. ": junk dimmed: " .. junk())
	n:Set("iconSize", 41); M.runTimers()
	check(size() == "41, in Icons view", skin .. ": the icon size follows: " .. size())
	n:Set("dimJunk", false); n:Set("iconSize", 24); M.runTimers()
	check(size() == "24, in Icons view" and junk() == "Junk not dimmed, unusable items in red", skin .. ": smallest, not dimmed: " .. size() .. " / " .. junk())
	n:Set("unusableOverlay", false); M.runTimers()
	check(junk() == "Junk not dimmed, no red on unusable items", skin .. ": the overlay is part of Junk & Unusable Items' line: " .. junk())

	-- Marks: only the marks that are on, the first word capitalized; None on when none is
	local function marks(dot, quest, ilvl)
		n:Set("newdot", dot); n:Set("questFrame", quest); n:Set("iconItemLevel", ilvl); M.runTimers()
		return more(P, "Marks").summary
	end
	-- (by design since 2.0.0-beta6: the gold frame is not under Marks, so the line names the green dot and the item
	-- level only, whatever the gold frame is set to; it named all three)
	local want = {
		{ false, false, false, "None on" },
		{ true, false, false, "Green dot on new items" },
		{ false, true, false, "None on" },
		{ false, false, true, "Item level on gear" },
		{ true, true, false, "Green dot on new items" },
		{ true, false, true, "Green dot on new items, item level on gear" },
		{ false, true, true, "Item level on gear" },
		{ true, true, true, "Green dot on new items, item level on gear" },
	}
	for _, c in ipairs(want) do
		local got = marks(c[1], c[2], c[3])
		check(got == c[4], skin .. ": Marks with " .. tostring(c[1]) .. ", " .. tostring(c[2]) .. ", " .. tostring(c[3]) .. ": " .. tostring(got))
	end
	-- Clear Recent's switch and the item level's color are not marks of their own
	n:Set("newdot", false); n:Set("newdotClearRecent", true); n:Set("iconItemLevel", false); n:Set("questFrame", false); n:Set("iconItemLevelColor", "ff0000"); M.runTimers()
	check(more(P, "Marks").summary == "None on", skin .. ": Clear Recent's switch and the item level's color are not marks: " .. more(P, "Marks").summary)
	-- Icon Corners: always the same words
	n.Corners:ClearCorner("top_left"); P:Refresh(); M.runTimers()
	check(more(P, "Icon Corners").summary == CORNERS_LINE, skin .. ": Icon Corners' line is always the same")
	check(mores(P) == "Special Bag Slot Indicators = None on | Icon Size = 24, in Icons view | Junk & Unusable Items = Junk not dimmed, no red on unusable items | Marks = None on | Icon Corners = " .. CORNERS_LINE, skin .. ": the five together: " .. mores(P))   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Opening each: its rows, one open at a time
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	n:Set("glow_herb", true); n:Set("newdot", true); n:Set("questFrame", true); n:Set("unusableOverlay", true); M.runTimers()
	P.bagKind = "herb"
	P:ShowPage("icons"); M.runTimers()
	local function openOnes() local t = {}; for _, w in ipairs(shown(P, "more")) do if w.open then t[#t + 1] = w.title end end; return table.concat(t, "|") end

	-- Special Bag Slot Indicators: the Special Bag list, and the picked kind's rows
	click(M, more(P, TITLES[1]))
	-- (by design since 2.0.0-beta6: questFrame is on the plain card, so in this list of the page's keys)
	check(openOnes() == TITLES[1] and keyList(P) == "bagKindPick,border,borderWeight,glowAlpha_herb,glowColor_herb,glowEmpty_herb,glowFilled_herb,glow_herb,questFrame",
		skin .. ": Special Bag Slot Indicators opens to the Special Bag list and the picked kind's rows: " .. keyList(P))
	local k = keysShown(P)
	check(k.bagKindPick == "dropdown" and k.glow_herb == "check" and k.glowEmpty_herb == "pick" and k.glowFilled_herb == "pick" and k.glowColor_herb == "color" and k.glowAlpha_herb == "step",
		skin .. ": each the kind of row it was, but Empty and Filled Slots, which are picture rows now")
	local drop = row(P, "dropdown", "bagKindPick")
	local labels = {}
	for _, c in ipairs(drop.choices) do labels[#labels + 1] = c.label end
	check(drop.text.text == "Special Bag" and drop.help.text == "Choose a kind of bag, then set up its indicator below." and drop.btn.label.text == "Herb Bag (On)"
		and table.concat(labels, "|") == "Ammo Pouch|Cooking Bag|Enchanting Bag|Engineering Bag|Herb Bag (On)|Leatherworking Bag|Mining Bag|Quiver|Reagent Bag|Soul Bag|Tackle Box|Trinket Bag",
		skin .. ": the Special Bag list, each kind marked when it is on: " .. table.concat(labels, "|"))
	-- its rows hang from the card's line: inside the card, the kind's own rows indented under its switch
	local line = more(P, TITLES[1])
	check(top(drop) == top(line) + 36 and left(drop) == 10 and left(row(P, "check", "glow_herb")) == 10 and left(row(P, "pick", "glowEmpty_herb")) == 28 and left(row(P, "color", "glowColor_herb")) == 28 and left(row(P, "step", "glowAlpha_herb")) == 28,
		skin .. ": the rows sit on a card that hangs from the line, the kind's own indented under its switch")
	check(top(row(P, "check", "glow_herb")) < top(row(P, "pick", "glowEmpty_herb")) and top(row(P, "pick", "glowEmpty_herb")) < top(row(P, "pick", "glowFilled_herb"))
		and top(row(P, "pick", "glowFilled_herb")) < top(row(P, "color", "glowColor_herb")) and top(row(P, "color", "glowColor_herb")) < top(row(P, "step", "glowAlpha_herb")),
		skin .. ": in the order they had: the switch, Empty, Filled, the color, the opacity")
	-- picking another kind from the list shows that kind's rows; its switch off, only the switch
	drop.binding.set("soul"); M.runTimers()
	-- (by design since 2.0.0-beta6: questFrame is on the plain card, so in this list of the page's keys)
	check(keyList(P) == "bagKindPick,border,borderWeight,glow_soul,questFrame" and row(P, "dropdown", "bagKindPick").btn.label.text == "Soul Bag" and more(P, TITLES[1]).open and more(P, TITLES[1]).summary == "Herb Bag is on",
		skin .. ": another kind picked: its switch, off, and nothing under it: " .. keyList(P))
	local box = row(P, "check", "glow_soul").box
	box:SetChecked(true); click(M, box)
	check(n.db.glow_soul == true, skin .. ": its switch ticked turns the Soul Bag's indicator on")
	check(keysShown(P).glowEmpty_soul == "pick" and keysShown(P).glowFilled_soul == "pick" and more(P, TITLES[1]).summary == "Herb Bag and Soul Bag are on" and more(P, TITLES[1]).open,
		skin .. ": turned on, its rows come and the card's line follows, the card still open")

	-- Icon Size   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	click(M, more(P, TITLES[2]))
	check(openOnes() == TITLES[2] and keyList(P) == "border,borderWeight,iconSize,questFrame",
		skin .. ": Icon Size opens to its one row, and Special Bag Slot Indicators folds: " .. keyList(P) .. " / " .. openOnes())
	local sz = row(P, "step", "iconSize")
	check(top(sz) == top(more(P, TITLES[2])) + 36 and left(sz) == 10, skin .. ": Icon Size, at the top of its card")
	check(sz.info and sz.info:IsShown() and sz.info.title == "Smaller icons" and #sz.info.lines == 2 and sz.info.lines[1]:find("^Cooldown numbers show on an icon only when they fit%."), skin .. ": Icon Size keeps its (i)")   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #2)
	click(M, row(P, "step", "iconSize").plus)
	check(n.db.iconSize == 39 and more(P, TITLES[2]).summary == "39, in Icons view" and more(P, TITLES[2]).open, skin .. ": a step up, and the card's line follows while it stays open")
	-- Junk & Unusable Items   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	click(M, more(P, TITLES[3]))
	check(openOnes() == TITLES[3] and keyList(P) == "__dimJunk,border,borderWeight,questFrame,unusableOverlay,unusableOverlayOpacity",
		skin .. ": Junk & Unusable Items opens to its three rows, and Icon Size folds: " .. keyList(P) .. " / " .. openOnes())
	k = keysShown(P)
	check(k.__dimJunk == "pick" and k.unusableOverlay == "check" and k.unusableOverlayOpacity == "step", skin .. ": each the kind of row it was")
	local dim, ov, op = row(P, "pick", "__dimJunk"), row(P, "check", "unusableOverlay"), row(P, "step", "unusableOverlayOpacity")
	check(top(dim) == top(more(P, TITLES[3])) + 36 and top(dim) < top(ov) and top(ov) < top(op) and left(dim) == 10 and left(ov) == 10 and left(op) == 28,
		skin .. ": Dim Junk, the overlay and, indented under it, its opacity")
	check(op.plus:IsEnabled() and op.value.text == "35", skin .. ": the opacity can be set while the overlay is on")
	n:Set("unusableOverlay", false); M.runTimers()
	op = row(P, "step", "unusableOverlayOpacity")
	check(op and not op.plus:IsEnabled() and not op.minus:IsEnabled() and more(P, TITLES[3]).open, skin .. ": and is greyed, still listed, while it is off")
	n:Set("unusableOverlay", true); M.runTimers()

	-- Marks: the green dot (Clear Recent under it while it is on), the gold frame, the item level and its color
	click(M, more(P, TITLES[4]))
	check(openOnes() == TITLES[4] and keyList(P) == "border,borderWeight,iconItemLevel,iconItemLevelColor,newdot,newdotClearRecent,questFrame", skin .. ": Marks opens to its four rows, and Junk & Unusable Items folds: " .. keyList(P))   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	k = keysShown(P)
	-- (by design since 2.0.0-beta6: Marks holds four rows; the gold frame, its fifth, is a picture row on the plain card)
	check(k.newdot == "check" and k.newdotClearRecent == "check" and k.questFrame == "pick" and k.iconItemLevel == "check" and k.iconItemLevelColor == "color" and row(P, "check", "questFrame") == nil, skin .. ": each the kind of row it was, and the gold frame not among them")
	local dot, clr, il, ilc = row(P, "check", "newdot"), row(P, "check", "newdotClearRecent"), row(P, "check", "iconItemLevel"), row(P, "color", "iconItemLevelColor")
	check(top(dot) == top(more(P, TITLES[4])) + 36 and top(dot) < top(clr) and top(clr) < top(il) and top(il) < top(ilc) and top(row(P, "pick", "questFrame")) < top(more(P, TITLES[1])), skin .. ": in order: the green dot, Clear Recent, the item level, its color")
	check(left(dot) == 10 and left(clr) == 28 and left(il) == 10 and left(ilc) == 28, skin .. ": Clear Recent and the color indented under theirs")
	n:Set("newdot", false); M.runTimers()
	check(keyList(P) == "border,borderWeight,iconItemLevel,iconItemLevelColor,newdot,questFrame" and more(P, TITLES[4]).open, skin .. ": with the green dot off, Clear Recent goes: " .. keyList(P))   -- (by design since 2.3.0-beta3: a card more on the page; the index moves with it)
	n:Set("newdot", true); M.runTimers()

	-- Icon Corners: what it always drew, on the card that hangs from its line, with no heading of its own
	click(M, more(P, TITLES[5]))   -- (by design since 2.3.0-beta3: a card more on the page; the index moves with it)
	local cc = shown(P, "cornerCards")
	local texts = shown(P, "text")
	local said = {}
	for _, t in ipairs(texts) do said[#said + 1] = t.text.text end
	local btns = shown(P, "btn")
	-- (by design since 2.0.0-beta6: questFrame is on the plain card, so in this list of the page's keys)
	check(openOnes() == TITLES[5] and keyList(P) == "border,borderWeight,questFrame" and #cc == 1 and cc[1] == P.cornerEditor, skin .. ": Icon Corners opens to the corner editor, and Marks folds")   -- (by design since 2.3.0-beta3: a card more on the page; the index moves with it)
	check(#shown(P, "head") == 0, skin .. ": with no heading of its own: the card's title is its heading (" .. heads(P) .. ")")
	check(#texts == 4 and said[2] == "Choose what shows in each corner of your item icons, plus a second choice for items the first one doesn't apply to. In List view, item level and stack count have their own columns."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #3)
		and said[3] == "Other addons' marks show up here when they support BagSmith."
		and said[4] == "Some addons draw their own marks on your icons. Those aren't in the corners above, and they can cover yours. You change them in each addon's own settings.",   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #4 and audit #24)
		skin .. ": its three lines, as they were: " .. tostring(said[2]))
	check(texts[3].info and texts[3].info:IsShown() and texts[3].info.title == "Marks from other addons" and texts[4].emphasis == "heading", skin .. ": the line about other addons keeps its (i), the last its weight")
	check(#btns == 1 and btns[1].label.text == "Reset Icon Corners", skin .. ": and Reset Icon Corners")
	local line4 = more(P, TITLES[5])   -- (by design since 2.3.0-beta3: a card more on the page; the index moves with it)
	local groups = 0
	for _, corner in ipairs({ "top_left", "top_right", "bottom_left", "bottom_right" }) do local g = cc[1].groups[corner]; if g and g:IsShown() and g:GetWidth() == cc[1]:GetWidth() then groups = groups + 1 end end
	check(top(texts[2]) == top(line4) + 36 and left(texts[2]) == 10 and left(cc[1]) == 10 and cc[1]:GetWidth() == 493 and groups == 4 and top(texts[2]) < top(cc[1]) and top(cc[1]) < top(texts[3]) and top(texts[4]) < top(btns[1]),
		skin .. ": all of it inside the card, as wide as the card's rows, the four corners' lists among them")
	-- the editor works from inside the card: emptying a corner, and Reset
	local before = #n.db.iconCorners.top_right
	n.Corners:ClearCorner("top_right"); P:Refresh(); M.runTimers()
	check(before > 0 and #n.db.iconCorners.top_right == 0 and more(P, TITLES[5]).open, skin .. ": (a corner emptied)")   -- (by design since 2.3.0-beta3: a card more on the page; the index moves with it)
	click(M, shown(P, "btn")[1])
	check(#n.db.iconCorners.top_right == before and more(P, TITLES[5]).open and #shown(P, "cornerCards") == 1, skin .. ": Reset Icon Corners puts it back, the card still open")   -- (by design since 2.3.0-beta3: a card more on the page; the index moves with it)

	-- one open at a time; pressed again, it folds; the page comes back as it was left
	click(M, more(P, TITLES[1]))
	check(openOnes() == TITLES[1] and #shown(P, "cornerCards") == 0, skin .. ": opening another folds Icon Corners")
	P:ShowPage("look"); P:ShowPage("icons"); M.runTimers()
	check(openOnes() == TITLES[1], skin .. ": coming back to the page, it is as it was left")
	click(M, more(P, TITLES[1]))
	-- (by design since 2.0.0-beta6: questFrame is on the plain card, so in this list of the page's keys)
	check(openOnes() == "" and keyList(P) == "border,borderWeight,questFrame", skin .. ": pressed again, it folds: " .. keyList(P))
	-- a card open on another page stays open: the fold is each page's own
	-- (by design since 2.0.0-beta18: Style's card for this is Scale, Text Size & Font, its one card; List View Rows went to
	-- Settings > Columns)
	P:ShowPage("look"); M.runTimers()
	click(M, more(P, "Scale, Text Size & Font"))
	P:ShowPage("icons"); M.runTimers()
	click(M, more(P, TITLES[4]))   -- (by design since 2.3.0-beta3: a card more on the page; the index moves with it)
	P:ShowPage("look"); M.runTimers()
	check(more(P, "Scale, Text Size & Font").open, skin .. ": opening a card here leaves Style's open card alone")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. Gold Frame for Quest Items (by design since 2.0.0-beta6, Shweep on beta5: "can quest items also be a skeleton
--    under rarity borders?": on the plain card, right under Rarity Borders, as picture cards. Beta5 had moved it into
--    Marks as a switch, and this section checked that it was there and not at the top.)
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("icons"); M.runTimers()
	local g = row(P, "pick", "questFrame")
	check(g and #shown(P, "check") == 0 and g.text.text == "Gold Frame for Quest Items" and g.help.text == QUEST_HELP and card(P, "questFrame", true).active,
		skin .. ": Gold Frame for Quest Items is at the top of the page, with its name and help, and on")
	click(M, more(P, "Junk & Unusable Items"))
	check(row(P, "check", "questFrame") == nil, skin .. ": not under Junk & Unusable Items, with the rest of what Appearance held")   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	click(M, more(P, "Marks"))
	check(row(P, "check", "questFrame") == nil and #shown(P, "check") == 3, skin .. ": nor under Marks any more: the green dot, Clear Recent and the item level")
	openAll(P, M)
	g = row(P, "pick", "questFrame")
	local count = 0
	for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do if w.key == "questFrame" then count = count + 1 end end end
	check(count == 1 and top(g) > top(row(P, "pick", "border")) and top(g) < top(row(P, "pick", "borderWeight")) and top(g) < top(more(P, TITLES[1])),
		skin .. ": once on the page, between Rarity Borders and Icon Border Weight")
	-- it still does what it did
	n:Set("questFrame", false); M.runTimers()
	check(n.db.questFrame == false and cardNames(row(P, "pick", "questFrame")) == "Gold Frame|Off*", skin .. ": and it still turns the gold frame off")
	click(M, card(P, "questFrame", true))
	check(n.db.questFrame == true and cardNames(row(P, "pick", "questFrame")) == "Gold Frame*|Off", skin .. ": pressing Gold Frame saves true, as ticking it did")
	click(M, card(P, "questFrame", false))
	check(n.db.questFrame == false and card(P, "questFrame", false).active, skin .. ": and Off saves false")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. A special bag's Empty and Filled Slots: picture cards, every kind sharing one set of drawings
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	n:Set("glow_herb", true); n:Set("glow_soul", true); M.runTimers()
	P.bagKind = "herb"
	P:ShowPage("icons"); M.runTimers()
	click(M, more(P, "Special Bag Slot Indicators"))
	local e, f = row(P, "pick", "glowEmpty_herb"), row(P, "pick", "glowFilled_herb")
	check(#shown(P, "seg") == 0 and e and f, skin .. ": Empty and Filled Slots are picture rows, not written buttons")
	check(e.text.text == "Empty Herb Bag Slots" and cardNames(e) == "Inner Glow*|Frame Color|Off" and not e.help:IsShown(), skin .. ": Empty Herb Bag Slots: three cards, the one in use marked: " .. cardNames(e))
	check(f.text.text == "Filled Herb Bag Slots" and cardNames(f) == "Inner Glow*|Frame Color|Off" and f.help:IsShown() and f.help.text == FILLED_HELP, skin .. ": Filled Herb Bag Slots: three, and it keeps its help line")
	check(e.btns == e.cards and e.btns[2].value == "frame" and e.btns[3].value == "off", skin .. ": their cards answer as the written buttons did")
	-- the drawings come from the key's stem: the setting is made per kind, the drawings are not
	local pics = P.PICTURES
	check(pics.glowEmpty_herb == nil and pics.glowFilled_herb == nil and pics.glowEmpty and pics.glowFilled, skin .. ": no drawings under a kind's own key: they are under glowEmpty and glowFilled")
	local same = true
	for _, v in ipairs({ "glow", "frame", "off" }) do
		if card(P, "glowEmpty_herb", v).drawn ~= #pics.glowEmpty[v]() or card(P, "glowFilled_herb", v).drawn ~= #pics.glowFilled[v]() then same = false end
		if card(P, "glowEmpty_herb", v).drawn < 5 then same = false end
	end
	check(same, skin .. ": each of the six cards draws the stem's drawing for its option")
	local eg, ef, eo = tones(card(P, "glowEmpty_herb", "glow")), tones(card(P, "glowEmpty_herb", "frame")), tones(card(P, "glowEmpty_herb", "off"))
	check(eg.glow1 == 4 and eg.glow2 == 4 and eg.accentfill == 4 and not eg.accent and eg.edge == 4, skin .. ": Inner Glow: a slot with three rings of glow inside its frame")
	check(ef.accent == 4 and not ef.glow1 and not ef.glow2 and not ef.accentfill and not ef.edge, skin .. ": Frame Color: the slot's frame in color, no glow")
	check(eo.edge == 4 and not eo.accent and not eo.glow1 and not eo.glow2 and not eo.accentfill, skin .. ": Off: a plain slot")
	check(eg.panel == 1 and ef.panel == 1 and eo.panel == 1 and not eo.block and not eo.bar, skin .. ": an empty slot has nothing in it")
	local fg, ff, fo = tones(card(P, "glowFilled_herb", "glow")), tones(card(P, "glowFilled_herb", "frame")), tones(card(P, "glowFilled_herb", "off"))
	check(fg.block == 1 and fg.bar == 1 and ff.block == 1 and ff.bar == 1 and fo.block == 1 and fo.bar == 1 and not fo.panel, skin .. ": a filled slot has an item in it")
	check(fg.glow1 == 4 and fg.glow2 == 4 and ff.accent == 4 and not fo.accent and not fo.glow1, skin .. ": and the same three ways of marking it")
	-- the cards at their full size though the rows are indented
	local c1 = card(P, "glowEmpty_herb", "glow")
	check(c1:GetWidth() == 132 and c1.canvas:GetWidth() == 120 and card(P, "glowEmpty_herb", "off").points[1][4] == 280, skin .. ": the cards are full size, though their rows are indented")
	-- pressing a card sets that kind's setting, and only that
	click(M, card(P, "glowEmpty_herb", "frame"))
	check(n.db.glowEmpty_herb == "frame" and n.db.glowFilled_herb == "glow" and n.db.glowEmpty_soul == "glow" and cardNames(row(P, "pick", "glowEmpty_herb")) == "Inner Glow|Frame Color*|Off" and cardNames(row(P, "pick", "glowFilled_herb")) == "Inner Glow*|Frame Color|Off",
		skin .. ": pressing Frame Color under Empty sets glowEmpty_herb, and nothing else")
	click(M, card(P, "glowFilled_herb", "off"))
	check(n.db.glowFilled_herb == "off" and n.db.glowEmpty_herb == "frame" and cardNames(row(P, "pick", "glowFilled_herb")) == "Inner Glow|Frame Color|Off*", skin .. ": pressing Off under Filled sets glowFilled_herb")
	click(M, card(P, "glowEmpty_herb", "glow"))
	check(n.db.glowEmpty_herb == "glow" and more(P, "Special Bag Slot Indicators").open, skin .. ": and Inner Glow again, the card still open")
	-- another kind: its own rows and settings, the same drawings
	row(P, "dropdown", "bagKindPick").binding.set("soul"); M.runTimers()
	local s = row(P, "pick", "glowEmpty_soul")
	check(s and s.text.text == "Empty Soul Bag Slots" and row(P, "pick", "glowFilled_soul").text.text == "Filled Soul Bag Slots" and not row(P, "pick", "glowEmpty_herb")
		and card(P, "glowEmpty_soul", "glow").drawn == #pics.glowEmpty.glow() and card(P, "glowFilled_soul", "frame").drawn == #pics.glowFilled.frame(), skin .. ": the Soul Bag's rows share the drawings")
	click(M, card(P, "glowEmpty_soul", "off"))
	check(n.db.glowEmpty_soul == "off" and n.db.glowEmpty_herb == "glow", skin .. ": and set the Soul Bag's own setting")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. Every setting the page had is still on it: its key, its name, its help
------------------------------------------------------------------------
-- what Item Icons held before this beta, row by row (the Herb Bag picked, its indicator on)
local WAS = {
	-- (2.0.0-beta11 gave Rarity Frames a line of help and 2.0.0-beta12 took it out again, by design both times, on
	-- Shweep's word: this check is as it was before the two)
	{ "border", "Rarity Frames" },   -- (by design since 2.0.0-beta7: the note at the top)
	{ "questFrame", "Gold Frame for Quest Items", QUEST_HELP },
	{ "borderWeight", "Icon Frame Weight", WEIGHT_HELP },
	{ "iconSize", "Icon Size" },   -- (by design since 2.0.0-beta8: the view is a tag after its name, "Icons view"; it was in the name, "Icon Size (Icons View)")
	{ "__dimJunk", "Dim Junk", "Junk looks like the rest of your items." },   -- (by design since 2.3.0-beta2: Dim Junk as four cards, Off and the three looks, in place of its switch and Dim Junk Look; the help is Off's)
	{ "unusableOverlay", "Unusable Item Overlay", "Puts a see-through red overlay on gear, recipes and consumables whose requirements this character doesn't meet." },   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #1)
	{ "unusableOverlayOpacity", "Unusable Item Opacity", "How strong the red tint is on unusable items." },
	{ "newdot", "Green Dot on New Items", "Marks new items with a green dot until you point at them." },
	{ "newdotClearRecent", "Clear Recent Also Clears Green Dots", "Clearing your Recent Items also removes the green dots." },
	-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences, so the row shows this help with
	-- a line break where the space between its two sentences was)
	{ "iconItemLevel", "Item Level (ilvl)", "Shows the item level on weapons and armor in Icons view.\nChoose its corner under Icon Corners." },
	{ "iconItemLevelColor", "Item Level Color", "The color of the item level." },   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #7)
	{ "bagKindPick", "Special Bag", "Choose a kind of bag, then set up its indicator below." },
	{ "glow_herb", "Herb Bag Indicator", "Shows which slots are in your herb bag, so you can tell them apart at a glance." },
	{ "glowEmpty_herb", "Empty Herb Bag Slots" },
	{ "glowFilled_herb", "Filled Herb Bag Slots", FILLED_HELP },
	{ "glowColor_herb", "Herb Bag Indicator Color", "The indicator's color in your herb bag." },   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #7)
	{ "glowAlpha_herb", "Herb Bag Indicator Opacity", "How strong the indicator is in your herb bag." },
}
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	n:Set("glow_herb", true); n:Set("newdot", true); M.runTimers()
	P.bagKind = "herb"
	P:ShowPage("icons"); M.runTimers()
	openAll(P, M)
	local missing, wrong, keys = {}, {}, {}
	for _, was in ipairs(WAS) do
		local w = anyRow(P, was[1])
		keys[#keys + 1] = was[1]
		if not w then missing[#missing + 1] = was[1]
		else
			if w.text.text ~= was[2] then wrong[#wrong + 1] = was[1] .. " is named " .. tostring(w.text.text) end
			local help = w.help:IsShown() and w.help.text or nil
			if help ~= was[3] then wrong[#wrong + 1] = was[1] .. "'s help is " .. tostring(help) end
		end
	end
	check(#missing == 0, skin .. ": with every card open, each of the seventeen rows the page has had is there under its key (missing: " .. table.concat(missing, ",") .. ")")   -- (by design since 2.3.0-beta1: Dim Junk Look joins the page; it had seventeen)   -- (by design since 2.3.0-beta2: Dim Junk as four cards) (one row where the switch and Dim Junk Look were; seventeen again)
	check(#wrong == 0, skin .. ": each with the name and the help it had (" .. table.concat(wrong, "; ") .. ")")
	table.sort(keys)
	check(keyList(P) == table.concat(keys, ","), skin .. ": and no other: " .. keyList(P))
	-- each once
	local seen, twice = {}, {}
	for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do if seen[w.key] then twice[#twice + 1] = w.key end; seen[w.key] = true end end
	check(#twice == 0, skin .. ": each once (" .. table.concat(twice, ",") .. ")")
	-- the option names, as they were
	local function options(key) local t = {}; for _, c in ipairs(row(P, "pick", key).cards) do if c:IsShown() then t[#t + 1] = c.value .. "=" .. c.label.text end end; return table.concat(t, ",") end
	check(options("border") == "all=All,unc=Green and Up,off=Off" and options("borderWeight") == "normal=Normal,bold=Bold"
		and options("glowEmpty_herb") == "glow=Inner Glow,frame=Frame Color,off=Off" and options("glowFilled_herb") == "glow=Inner Glow,frame=Frame Color,off=Off", skin .. ": the four choices keep their options and their names")
	-- Icon Corners, whole, and the four cards in order with the editor last
	check(#shown(P, "cornerCards") == 1 and #shown(P, "btn") == 1 and #shown(P, "text") == 4 and #shown(P, "head") == 0 and #shown(P, "more") == 5, skin .. ": Icon Corners is there whole, under its card")   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	local order = true
	for i = 2, 4 do if top(more(P, TITLES[i])) <= top(more(P, TITLES[i - 1])) then order = false end end
	check(order and top(row(P, "dropdown", "bagKindPick")) < top(more(P, TITLES[2])) and top(row(P, "step", "iconSize")) > top(more(P, TITLES[2])) and top(row(P, "step", "unusableOverlayOpacity")) < top(more(P, TITLES[4]))   -- (by design since 2.3.0-beta3: a card more on the page; the index moves with it)
		and top(row(P, "check", "newdot")) > top(more(P, TITLES[4])) and top(row(P, "color", "iconItemLevelColor")) < top(more(P, TITLES[5])) and top(shown(P, "cornerCards")[1]) > top(more(P, TITLES[5])),   -- (by design since 2.3.0-beta3: a card more on the page; the index moves with it)
		skin .. ": each row under its own card")
	-- nothing saved changed by looking: a fresh profile's values
	check(n.db.border == "all" and n.db.borderWeight == "normal" and n.db.iconSize == 37 and n.db.questFrame == true and n.db.glowEmpty_herb == "glow" and n.db.glowFilled_herb == "glow", skin .. ": opening the page and its cards saves nothing")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 7. Search sees through the fold
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	n:Set("glow_herb", true); n:Set("newdot", true); M.runTimers()
	P:ShowPage("icons"); M.runTimers()
	-- (by design since 2.0.0-beta6: questFrame is on the plain card, so in this list of the page's keys)
	check(keyList(P) == "border,borderWeight,questFrame", skin .. ": (every card folded)")
	local function search(q) P:SetQuery(q); M.runTimers(); return keysShown(P) end
	-- a row in each folded card, under its card's name as a heading
	local k = search("dim junk")
	check(k.__dimJunk == "pick" and under(P, row(P, "pick", "__dimJunk")) == "Junk & Unusable Items" and #shown(P, "more") == 0 and #shown(P, "caption") == 0, skin .. ": Dim Junk is found, under Junk & Unusable Items as a heading: " .. heads(P))   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)   -- (by design since 2.3.0-beta2: Dim Junk as four cards)
	k = search("green dot")
	check(k.newdot == "check" and k.newdotClearRecent == "check" and under(P, row(P, "check", "newdot")) == "Marks" and #shown(P, "more") == 0, skin .. ": Green Dot on New Items under Marks: " .. heads(P))
	k = search("gold frame")
	-- (by design since 2.0.0-beta6: under Appearance, the plain card's name, where it sits again; it was under Marks)
	check(k.questFrame == "pick" and under(P, row(P, "pick", "questFrame")) == "Frames" and not heads(P):find("Marks", 1, true), skin .. ": Gold Frame for Quest Items under Frames (by design since 2.0.0-beta18, was Appearance), where it sits now: " .. heads(P))
	k = search("empty herb")
	check(k.glowEmpty_herb == "pick" and k.glow_herb == "check" and under(P, row(P, "pick", "glowEmpty_herb")) == "Special Bag Slot Indicators", skin .. ": Empty Herb Bag Slots under Special Bag Slot Indicators, with the switch it belongs to: " .. heads(P))
	k = search("inner glow")
	check(k.glowEmpty_herb == "pick" and k.glowFilled_herb == "pick", skin .. ": a picture row is found by its options' names")
	k = search("rarity color")
	check(k.glowFilled_herb == "pick" and not k.glowEmpty_herb, skin .. ": and by its help line")
	k = search("stack count")
	check(#shown(P, "cornerCards") == 1 and under(P, shown(P, "cornerCards")[1]) == "Icon Corners", skin .. ": Icon Corners is found by a mark's name, as before: " .. heads(P))
	k = search("icon corners")
	local n1 = 0
	for _, h in ipairs(shown(P, "head")) do if h.text.text == "Icon Corners" then n1 = n1 + 1 end end
	check(n1 == 1 and #shown(P, "cornerCards") == 1 and #shown(P, "btn") == 1 and k.iconItemLevel == "check", skin .. ": searched by name, its heading shows once, with the editor and Reset under it (and Item Level, whose help names it)")
	-- the plain card: its name as a heading, its picture rows found by name, option and help
	k = search("rarity borders")
	check(k.border == "pick" and under(P, row(P, "pick", "border")) == "Frames", skin .. ": Rarity Borders under Frames (by design since 2.0.0-beta18, was Appearance), the plain card's name: " .. heads(P))
	k = search("green and up")
	check(k.border == "pick" and not k.borderWeight, skin .. ": found by an option's name")
	-- (by design since 2.0.0-beta7: its help's new words; it was found by "thickens modern")
	k = search("thicker in the modern")
	check(k.borderWeight == "pick" and not k.border, skin .. ": Icon Frame Weight by its help")
	k = search("appearance")
	check(k.border == "pick" and k.borderWeight == "pick" and not k.iconSize and k.questFrame == "pick", skin .. ": the card's name finds its three rows (by design since 2.0.0-beta6: the gold frame is one of them)")
	-- a card's name finds the whole card
	k = search("size and dimming")
	check(k.__dimJunk == "pick" and k.unusableOverlay == "check" and k.unusableOverlayOpacity == "step" and not k.border and under(P, row(P, "step", "unusableOverlayOpacity")) == "Junk & Unusable Items", skin .. ": the old name finds Junk & Unusable Items' rows")   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)   -- (by design since 2.3.0-beta2: Dim Junk as four cards)
	k = search("cooldown")
	check(k.iconSize == "step", skin .. ": Icon Size is still found by what its (i) says")
	-- every kind's rows are listed, though the page shows one kind at a time
	k = search("indicator")
	local listed, extra = 0, {}
	for _, kind in ipairs(KINDS) do if k["glow_" .. kind] == "check" then listed = listed + 1 end end
	check(listed == 12 and k.glowColor_herb == "color" and k.glowAlpha_herb == "step" and not k.glowColor_soul and not k.bagKindPick, skin .. ": searching lists every kind's switch (" .. listed .. " of 12), and the color and opacity of the one that is on")
	n:Set("glow_soul", true); n:Set("glow_quiver", true); M.runTimers()
	k = search("slots")
	check(k.glowEmpty_herb == "pick" and k.glowFilled_herb == "pick" and k.glowEmpty_soul == "pick" and k.glowFilled_soul == "pick" and k.glowEmpty_quiver == "pick" and k.glowFilled_quiver == "pick" and not k.glowEmpty_ammo,
		skin .. ": and the Empty and Filled Slots of every kind that is on")
	check(card(P, "glowEmpty_quiver", "glow").drawn == #P.PICTURES.glowEmpty.glow() and card(P, "glowFilled_soul", "off").drawn == #P.PICTURES.glowFilled.off(), skin .. ": each with its drawings")
	-- searching opens nothing: the search over, the cards are folded as they were
	search("")
	-- (by design since 2.0.0-beta6: questFrame is on the plain card, so in this list of the page's keys)
	check(keyList(P) == "border,borderWeight,questFrame" and #shown(P, "more") == 5 and not more(P, "Marks").open, skin .. ": the search over, the page is folded as it was")   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 8. Links to the old headings still land
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	local function openOnes() local t = {}; for _, w in ipairs(shown(P, "more")) do if w.open then t[#t + 1] = w.title end end; return table.concat(t, "|") end
	local ok, y = P:Open("icons", "Marks")
	check(ok and y and P.page == "icons" and openOnes() == "Marks" and y == top(more(P, "Marks")) and keysShown(P).newdot, "a link to Item Icons > Marks opens that card and goes to it")
	ok, y = P:Open("icons", "Special Bag Slot Indicators")
	check(ok and y and openOnes() == "Special Bag Slot Indicators" and y == top(more(P, "Special Bag Slot Indicators")) and keysShown(P).bagKindPick, "Item Icons > Special Bag Slot Indicators opens that card, and Marks folds")
	ok, y = P:Open("icons", "Icon Corners")
	check(ok and y and openOnes() == "Icon Corners" and y == top(more(P, "Icon Corners")) and #shown(P, "cornerCards") == 1 and #shown(P, "head") == 0, "Item Icons > Icon Corners opens the corner editor")
	check(y == top(more(P, "Marks")) + 36, "(as the page stands once the card that was open has folded)")
	ok, y = P:Open("icons", "Appearance")
	check(ok and y and y == top(row(P, "pick", "border")) - 6 and y < top(more(P, "Special Bag Slot Indicators")) and openOnes() == "Icon Corners", "Item Icons > Appearance lands on the plain card, and opens nothing")
	ok, y = P:Open("icons", "size and dimming")
	check(ok and y and openOnes() == "Junk & Unusable Items", "a card's old name, in any case, opens the card that has its settings")   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	ok, y = P:Open("icons", "icon size")
	check(ok and y and openOnes() == "Icon Size", "and a card's own name opens it")
	ok, y = P:Open("icons", "No Such Heading")
	check(ok and y == nil, "(a heading the page does not have leaves it at the top, as before)")
	ok, y = P:Open("icons")
	check(ok and y == nil and P.page == "icons", "(and so does a link to the page alone)")
	-- as What's New's notes link to them
	local WN = n.WhatsNew
	P.moreOpen = {}
	local t = WN.Linkify("thicker borders in Settings > Item Icons > Appearance. Thanks")
	check(t:find("|Hbagsmith:settings:icons:Appearance|hSettings > Item Icons > Appearance|h|r. Thanks", 1, true) ~= nil, "an older note's Settings > Item Icons > Appearance is still a link")
	P:ShowPage("general"); M.runTimers()
	check(WN.OnLink("bagsmith:settings:icons:Appearance") and P.page == "icons" and openOnes() == "", "and it opens Item Icons")
	t = WN.Linkify("in Settings > Item Icons > Special Bag Slot Indicators.")
	check(t:find("|Hbagsmith:settings:icons:Special Bag Slot Indicators|h", 1, true) ~= nil and WN.OnLink("bagsmith:settings:icons:Special Bag Slot Indicators") and openOnes() == "Special Bag Slot Indicators",
		"a note's Settings > Item Icons > Special Bag Slot Indicators opens that card")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 9. The drawings
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	local pics = P.PICTURES
	local MINE = { border = { "all", "unc", "off" }, borderWeight = { "normal", "bold" }, glowEmpty = { "glow", "frame", "off" }, glowFilled = { "glow", "frame", "off" } }
	local inside, whole, drawn, toned = true, true, 0, true
	for key, values in pairs(MINE) do
		for _, v in ipairs(values) do
			local spec = pics[key] and pics[key][v] and pics[key][v]()
			if not (spec and #spec >= 5) then whole = false end
			drawn = drawn + 1
			for _, r in ipairs(spec or {}) do
				if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120 or r[2] + r[4] > 56 or r[3] <= 0 or r[4] <= 0 then inside = false end
				local cr, cg, cb, ca = P.ToneColor(r[5])
				if not (type(r[5]) == "string" and cr and cg and cb and ca and ca > 0 and ca <= 1) then toned = false end
			end
		end
	end
	check(drawn == 11 and whole, "eleven new drawings, none empty")
	check(inside, "each made of rectangles inside its 120 by 56 field")
	check(toned, "each piece in a tone the drawings know")
	local function by(spec, tone) local t = {}; for _, r in ipairs(spec) do if r[5] == tone then t[#t + 1] = r end end; return t end
	local function count(spec) local t = {}; for _, r in ipairs(spec) do t[r[5]] = (t[r[5]] or 0) + 1 end; return t end
	local function thick(spec, tone) local lo; for _, r in ipairs(by(spec, tone)) do local m = math.min(r[3], r[4]); lo = lo and math.min(lo, m) or m end; return lo end
	local function overlap(a, b) return a[1] < b[1] + b[3] and b[1] < a[1] + a[3] and a[2] < b[2] + b[4] and b[2] < a[2] + a[4] end

	-- Rarity Borders: five icons, Poor to Epic from the left; bordered all, from green up, or not at all
	local all, unc, off = pics.border.all(), pics.border.unc(), pics.border.off()
	local ca, cu, co = count(all), count(unc), count(off)
	check(ca.block == 5 and ca.q0 == 4 and ca.q1 == 4 and ca.q2 == 4 and ca.q3 == 4 and ca.q4 == 4 and #all == 25, "All: five icons, each with a border in its rarity's color")
	check(cu.block == 5 and not cu.q0 and not cu.q1 and cu.q2 == 4 and cu.q3 == 4 and cu.q4 == 4 and #unc == 17, "Green and Up: borders on the green, the blue and the purple only")
	check(co.block == 5 and #off == 5, "Off: five icons and no border")
	local ordered, same = true, true
	for q = 1, 4 do if by(all, "q" .. q)[1][1] <= by(all, "q" .. (q - 1))[1][1] then ordered = false end end
	for i = 1, 5 do
		local a, u, o = by(all, "block")[i], by(unc, "block")[i], by(off, "block")[i]
		-- a bordered icon's picture sits inside its border; an unbordered one's fills the icon
		if not (a[3] == 12 and a[4] == 12 and o[3] == 16 and o[4] == 16 and u[3] == (i <= 2 and 16 or 12) and a[1] == o[1] + 2 and a[2] == o[2] + 2) then same = false end
	end
	check(ordered and same and thick(all, "q2") == 2, "the rarities run from the left, the icons in the same places on all three cards, a border two thick around the picture")
	local clear = true
	for _, r in ipairs(all) do if r[5] ~= "block" then for _, b in ipairs(by(all, "block")) do if overlap(r, b) then clear = false end end end end
	check(clear, "a border is around its picture, not over it")
	local span = by(off, "block")
	check(span[1][1] == 120 - (span[5][1] + span[5][3]) and span[1][2] == 56 - (span[1][2] + span[1][4]), "the row sits in the middle of the field")

	-- Icon Border Weight: three icons, the same but for how heavy the border is
	local normal, bold = pics.borderWeight.normal(), pics.borderWeight.bold()
	local cn, cb = count(normal), count(bold)
	check(cn.block == 3 and cn.q2 == 4 and cn.q3 == 4 and cn.q4 == 4 and #normal == 15 and cb.block == 3 and cb.q2 == 4 and cb.q3 == 4 and cb.q4 == 4 and #bold == 15, "Normal and Bold: three icons each, green, blue and purple")
	check(thick(normal, "q2") == 1 and thick(normal, "q4") == 1 and thick(bold, "q2") == 3 and thick(bold, "q4") == 3, "Normal's border is thin and Bold's heavy: " .. tostring(thick(normal, "q2")) .. " and " .. tostring(thick(bold, "q2")))
	local outer = true
	for i = 1, #normal do if normal[i][5] ~= bold[i][5] then outer = false end end
	for _, q in ipairs({ "q2", "q3", "q4" }) do
		local a, b = by(normal, q)[1], by(bold, q)[1]
		if not (a[1] == b[1] and a[2] == b[2] and a[3] == b[3]) then outer = false end
	end
	check(outer and by(normal, "block")[1][3] == 22 and by(bold, "block")[1][3] == 18, "the icons are the same size in both; the heavier border takes its room from the picture")
	local n2, n3, n4 = by(normal, "q2")[1], by(normal, "q3")[1], by(normal, "q4")[1]
	check(n2[1] == 120 - (n4[1] + n4[3]) and n3[1] - (n2[1] + n2[3]) == n4[1] - (n3[1] + n3[3]) and n3[1] > n2[1] + n2[3] and n2[2] == 56 - (n2[2] + 24),
		"green, blue and purple from the left, evenly apart, in the middle of the field")

	-- a special bag's slot: plain, with its frame in color, or with a soft glow inside it
	for key, filled in pairs({ glowEmpty = false, glowFilled = true }) do
		local glow, frame, plain = pics[key].glow(), pics[key].frame(), pics[key].off()
		local cg, cf, cp = count(glow), count(frame), count(plain)
		check(cp.edge == 4 and not cp.accent and not cp.glow1 and not cp.glow2 and not cp.accentfill and #plain == (filled and 6 or 5), key .. ": Off is a plain slot, a quiet line around it")
		check(cf.accent == 4 and not cf.edge and not cf.glow1 and thick(frame, "accent") == 2 and thick(plain, "edge") == 1 and #frame == #plain, key .. ": Frame Color is the same slot with its frame in the accent, two thick")
		check(cg.glow1 == 4 and cg.glow2 == 4 and cg.accentfill == 4 and cg.edge == 4 and not cg.accent and #glow == #plain + 12, key .. ": Inner Glow is the plain slot with three rings inside it")
		check((filled and cp.block == 1 and cp.bar == 1 and not cp.panel) or (not filled and cp.panel == 1 and not cp.block and not cp.bar), key .. ": " .. (filled and "with an item in it" or "with nothing in it"))
		-- the rings: each inside the one before, none over another (their tones are see-through), all inside the frame
		local rings, nested, apart = {}, true, true
		for _, r in ipairs(glow) do if r[5] == "glow1" or r[5] == "glow2" or r[5] == "accentfill" then rings[#rings + 1] = r end end
		for i = 1, #rings do for j = i + 1, #rings do if overlap(rings[i], rings[j]) then apart = false end end end
		local g1, g2, g3 = by(glow, "glow1")[1], by(glow, "glow2")[1], by(glow, "accentfill")[1]
		if not (g1[1] == 41 and g1[2] == 9 and g2[1] == g1[1] + 2 and g2[2] == g1[2] + 2 and g3[1] == g2[1] + 2 and g3[2] == g2[2] + 2) then nested = false end
		check(#rings == 12 and apart and nested, key .. ": the rings sit one inside the other, strongest at the slot's edge, and no two pieces of them overlap")
		-- what is drawn over what: the slot, the item, the glow, the frame
		local levels = true
		for _, r in ipairs(glow) do
			local want = ((r[5] == "panel" or r[5] == "block") and 0) or (r[5] == "bar" and 1) or (r[5] == "edge" and 3) or 2
			if r[7] ~= want then levels = false end
		end
		for _, r in ipairs(frame) do if r[5] == "accent" and r[7] ~= 3 then levels = false end end
		check(levels, key .. ": the frame is drawn over the glow, the glow over the item, the item over the slot")
		local slot = by(plain, "edge")
		check(slot[1][1] == 40 and slot[1][2] == 8 and slot[1][3] == 40 and slot[2][2] + slot[2][4] == 48, key .. ": one slot, forty square, in the middle of the field")
	end

	-- the tones: the glow is the accent, fading; a border is its rarity's own color, made quieter
	-- (by design since 2.0.0-beta6, Shweep: "I do think slightly toned down color-wise": the game's color a quarter of
	-- the way to the drawings' text color, then a fifth of the way to the window's, still solid; it was the game's own)
	local function soft(c)
		local tr, tg, tb = n.Skins:Color("text")
		local bg = n.Skins:Current().bg
		local r, g, b = c[1] + (tr - c[1]) * 0.25, c[2] + (tg - c[2]) * 0.25, c[3] + (tb - c[3]) * 0.25
		return { r + (bg[1] - r) * 0.2, g + (bg[2] - g) * 0.2, b + (bg[3] - b) * 0.2 }
	end
	local function near(a, b) return math.abs(a - b) < 1e-9 end
	local Q = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 } }
	local asked = {}
	C_Item.GetItemQualityColor = function(q) asked[#asked + 1] = q; return unpack(Q[q]) end
	local okTones = true
	for q = 0, 4 do
		local r, g, b, a = P.ToneColor("q" .. q)
		local want = soft(Q[q])
		if not (near(r, want[1]) and near(g, want[2]) and near(b, want[3]) and a == 1) then okTones = false end
	end
	check(okTones and table.concat(asked, ",") == "0,1,2,3,4" and P.TONE_SOFT.text == 0.25 and P.TONE_SOFT.back == 0.2, "a border's tone is its rarity's color as the game gives it, made quieter, solid: q0 is Poor, q4 Epic")
	local ar, ag, ab = n.Skins:Accent()
	local r1, g1, b1, a1 = P.ToneColor("glow1")
	local r2, g2, b2, a2 = P.ToneColor("glow2")
	local r3, g3, b3, a3 = P.ToneColor("accentfill")
	check(r1 == ar and g1 == ag and b1 == ab and r2 == ar and g2 == ag and b2 == ab and a1 == 0.55 and a2 == 0.3 and a3 == 0.14, "the glow is the accent, weaker ring by ring: " .. a1 .. ", " .. a2 .. ", " .. a3)
	-- the tones the other drawings use are as they were
	local tr, tg, tb = n.Skins:Color("text")
	local br, bg, bb, ba = P.ToneColor("block")
	local er, eg, eb, ea = P.ToneColor("accent")
	local _, _, _, da = P.ToneColor("dim")
	local _, _, _, pa = P.ToneColor("panel")
	check(br == tr and bg == tg and bb == tb and ba == 0.24 and er == ar and ea == 0.9 and da == 0.16 and pa == 0.045, "the tones the other drawings use are as they were")
	-- and on the page: a card's pieces are colored by their tones, at the drawing's own size
	P:ShowPage("icons"); M.runTimers()
	local c = card(P, "border", "all")
	local good, sized = true, true
	local spec = pics.border.all()
	for i, px in ipairs(c.px) do
		if px:IsShown() then
			local q = tonumber(tostring(px.tone):match("^q(%d)$"))
			local want = q and soft(Q[q])
			if q and not (near(px.color[1], want[1]) and near(px.color[2], want[2]) and near(px.color[3], want[3]) and px.color[4] == 1) then good = false end
			if px:GetWidth() ~= spec[i][3] or px:GetHeight() ~= spec[i][4] or px.points[1][4] ~= spec[i][1] or px.points[1][5] ~= -spec[i][2] then sized = false end
		end
	end
	check(good and tones(c).q4 == 4 and tones(c).block == 5, "on the page, All's borders are in the rarity colors, the quieter ones")
	check(sized, "and each piece is where and as big as its drawing says, one to one")
	check(tones(card(P, "border", "unc")).q2 == 4 and not tones(card(P, "border", "unc")).q1 and not tones(card(P, "border", "off")).q2, "Green and Up and Off draw theirs")
	-- a slot's pieces are put in order where they overlap
	n:Set("glow_herb", true); P.bagKind = "herb"; M.runTimers()
	click(M, more(P, "Special Bag Slot Indicators"))
	local g = card(P, "glowFilled_herb", "glow")
	local layered = true
	for _, px in ipairs(g.px) do
		if px:IsShown() then
			local want = (px.tone == "block" and 0) or (px.tone == "bar" and 1) or (px.tone == "edge" and 3) or 2
			if px.sublayer ~= want then layered = false end
		end
	end
	check(layered and g.drawn == 18, "on the page, a filled slot's glow is drawn over its item and under its frame")
	-- a row's cards are used again from page to page: coming from Style, whose Classic card has more pieces, round
	-- ones and levels of its own, Rarity Borders' cards show their own pieces and nothing of that drawing
	P:ShowPage("look"); M.runTimers()
	local was = card(P, "skin", "classic")
	P:ShowPage("icons"); M.runTimers()
	local clean = card(P, "border", "unc") == was
	for _, v in ipairs({ "all", "unc", "off" }) do
		local c2, live = card(P, "border", v), 0
		for _, px in ipairs(c2.px) do
			if px:IsShown() then
				live = live + 1
				if px.texture ~= "Interface\\Buttons\\WHITE8X8" or px.round or px.sublayer ~= 0 then clean = false end
			end
		end
		if live ~= #pics.border[v]() or c2.drawn ~= live then clean = false end
	end
	check(clean, "a card that showed Style's Classic drawing shows Green and Up's seventeen pieces now, square and flat, and no more")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 10. The pages this did not touch are as they were
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	P:ShowPage("general"); M.runTimers()
	-- (by design since 2.0.0-beta8: General's turn came. It is redone as the others are: no headed card, a plain card
	-- and three More cards, read in core_2_0_0_beta8_system_tests.lua. In beta5 it was laid out as it had been: three
	-- or more headed cards, no More cards. It still has no picture rows.)
	check(#shown(P, "head") == 0 and #shown(P, "more") == 3 and #shown(P, "card") == 1 and #shown(P, "pick") == 0 and #shown(P, "pagetitle") == 1, "General is redone too, since beta8: a plain card and three More cards, no picture rows")
	P:ShowPage("look"); M.runTimers()
	-- (by design since 2.0.0-beta10: sheets are called tabs, so Style's third More card, Sheet Tabs, is named Tabs;
	-- what it holds and its line are as they were)
	-- (by design since 2.0.0-beta15, Shweep: "also move Tabs just under More": Tabs is the first of Style's folded cards; it stood third)
	-- (by design since 2.0.0-beta18, Shweep's notes of 1 Dec: Tabs to the Tabs page, List View Rows to Columns, Full-Width
	-- Recent and Pinned to the sections they act on, Show Empty Slots under Icons View Layout, and "Size and Text" renamed
	-- ("#3 and can use an ampersand"): Style keeps one More card)
	check(mores(P) == "Scale, Text Size & Font = Scale 100%, text 100%, Default Font",
		"Style's four More cards are as they were: " .. mores(P))
	-- its picture rows still find their drawings under their own keys
	check(card(P, "skin", "modern").drawn == #P.PICTURES.skin.modern() and card(P, "skin", "classic").drawn == #P.PICTURES.skin.classic() and card(P, "iconLayout", "compact").drawn == #P.PICTURES.iconLayout.compact(),
		"Style's picture cards draw what they drew")
	P:ShowPage("window"); M.runTimers()
	check(card(P, "view", "list").drawn == #P.PICTURES.view.list() and card(P, "sizeMode", "fixed").drawn == #P.PICTURES.sizeMode.fixed() and #shown(P, "more") == 5, "so do Windows'")
	-- a picture row whose key has no drawings, and is not a special bag's, draws none (and does not fail)
	P:ShowPage("icons"); M.runTimers()
	P:Pick("glowless_thing", "A Row With No Drawings", { { "a", "One" }, { "b", "Two" } })
	local r = row(P, "pick", "glowless_thing")
	check(r and r.cards[1].drawn == 0 and r.cards[2].drawn == 0, "a picture row with no drawings under its key or its stem has empty cards")
	P:Refresh(); M.runTimers()
	check(not row(P, "pick", "glowless_thing"), "(the page drawn again, it is gone)")
	check((n.errors or 0) == 0, "no errors")
end
