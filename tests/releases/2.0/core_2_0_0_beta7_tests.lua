-- ======== 2.0.0-beta7 (Shweep, 30 Nov US Eastern, on beta6: "make changes and begin beta7 w/ new stuff") ========
-- Three things he asked for beside the Organize pages (which have their own sets: core_2_0_0_beta7_sections_tests.lua
-- and core_2_0_0_beta7_columns_tests.lua):
--   (1) "We need to have consistency - we use the term borders and frames interchangeably - let's use the word frame".
--       The edge around an item icon is a frame wherever a player reads. Rarity Borders is Rarity Frames, Icon Border
--       Weight is Icon Frame Weight, and their page's line and help say frame. Of Gold Frame for Quest Items' help,
--       "Quest items get a gold frame, whatever Rarity Borders is set to.": "the second half of that is so confusing";
--       of three lines offered, "Go with 2": "Shows a gold frame on quest items." The saved keys stay as they were.
--   (2) "Yes allow search to interchange frame and border always": in a Settings search the two are one word.
--   (3) "the Unusable Item Overlay, in Classic style has an issue of the red tint slightly going past the frames in the
--       corners": the wash takes the shape of the artwork under it, which the Classic look cuts at the corners.
--   (4) "fix those two search oddities in this beta too": two faults in Settings' search results that a helper saw
--       while this beta was built, both older than 2.0. A row of several buttons (Custom Sections' examples) was not
--       a searched row, so it was drawn whatever was searched for; and when an indented setting was the first match
--       of its page or card, the page's name and the card's heading were drawn indented and the rows after them out
--       of place.
-- The mock draws nothing: what is tested is what each piece is told. How it looks in the game is Shweep's to see.

local FLAT = "Interface\\Buttons\\WHITE8X8"
local MASK = "Interface\\AddOns\\BagSmith\\Media\\ui-icon-mask.tga"
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	-- textures that remember what they were laid over (the mock's forget it)
	local tex0 = M.tex
	M.tex = function() local t = tex0(); t.SetAllPoints = function(self, rel) self.allPoints = rel or true end; return t end
	-- a client without mask textures: its Classic artwork is square
	if o.noMasks then
		local make = CreateFrame
		_G.CreateFrame = function(...) local f = make(...); f.CreateMaskTexture = nil; return f end
	end
	for i = 1, (o.armor or 0) do
		M.put(0, i, { id = 10000 + i, name = "Armor " .. i, q = 2, count = 1, class = 4, subclass = 1, type = "Armor", sub = "Cloth", price = 10 })
	end
	M.put(4, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.1" }
	_G.BagSmithWhatsNew = nil
	-- items above your level: the game's own line, in red, in their tooltips
	if o.red then
		_G.ITEM_MIN_LEVEL = "Requires Level %d"
		_G.C_TooltipInfo = { GetHyperlink = function(link)
			local id = tonumber(tostring(link):match("item:(%d+)"))
			local lines = { { leftText = "Armor " .. tostring(id) }, { leftText = "Cloth" } }
			if o.red[id] then lines[#lines + 1] = { leftText = ITEM_MIN_LEVEL:format(60), leftColor = { r = 1, g = 0.1, b = 0.1 } } end
			return { lines = lines }
		end }
	else
		_G.C_TooltipInfo = nil
	end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel
end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
local function card(P, key, value) local r = row(P, "pick", key); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end
local function cardNames(r)
	local names = {}
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() then names[#names + 1] = c.label.text .. (c.active and "*" or "") end end
	return table.concat(names, "|")
end
local POOLS = { "check", "seg", "pick", "step", "color", "dropdown" }
local function keysShown(P)
	local t = {}
	for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do t[w.key] = pool end end
	return t
end
local function count(t) local n = 0; for _ in pairs(t) do n = n + 1 end; return n end
local function top(w) return -(w.points[1][5]) end
local function heads(P) local t = {}; for _, h in ipairs(shown(P, "head")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function titles(P) local t = {}; for _, h in ipairs(shown(P, "ptitle")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function under(P, w)
	local best
	for _, h in ipairs(shown(P, "head")) do if w and top(h) < top(w) and (not best or top(h) > top(best)) then best = h end end
	return best and best.text.text or nil
end
-- every word a page shows a player, with every card open: names, help, the words behind an (i), texts, option names,
-- card titles and their lines, headings, buttons, pills
local function words(P)
	local t = {}
	local function add(s) if type(s) == "string" and s ~= "" then t[#t + 1] = s end end
	for _, pool in ipairs({ "text", "check", "seg", "pick", "step", "color", "dropdown", "head", "sub", "toggles", "caption", "pagetitle" }) do
		for _, w in ipairs(shown(P, pool)) do
			add(w.text and w.text.text); add(w.help and w.help:IsShown() and w.help.text or nil)
			if w.info and w.info:IsShown() then add(w.info.title); for _, l in ipairs(w.info.lines or {}) do add(l) end end
			for _, c in ipairs(w.cards or w.btns or {}) do if c:IsShown() and c.label then add(c.label.text) end end
			for _, b in ipairs(w.pills or {}) do if b:IsShown() then add(b.label.text); add(b.tip); add(b.tipHelp) end end
		end
	end
	for _, w in ipairs(shown(P, "more")) do add(w.title); add(w.summary) end
	for _, w in ipairs(shown(P, "btn")) do add(w.label and w.label.text) end
	return table.concat(t, " || ")
end

local QUEST_HELP = "Shows a gold frame on quest items."
local WEIGHT_HELP = "Bold makes frames brighter in the Classic skin and thicker in the Modern skin."

------------------------------------------------------------------------
-- 1. Frame, not border
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:Show(); M.runTimers()
	P:ShowPage("icons"); M.runTimers()
	local texts = shown(P, "text")
	-- (by design since 2.3.0-beta4: the marks and corners have a page of their own, Corners & Marks, so the page's line
	-- says what it is for now; it was "Frames, marks and corners on your item icons.")
	check(#texts == 1 and texts[1].text.text == "How your item icons look, and what they tell you.", skin .. ": Item Icons opens with: " .. tostring(texts[1] and texts[1].text.text))
	local b, q, w = row(P, "pick", "border"), row(P, "pick", "questFrame"), row(P, "pick", "borderWeight")
	-- (2.0.0-beta11 gave Rarity Frames a line of help and 2.0.0-beta12 took it out again, by design both times, on
	-- Shweep's word: this check is as it was before the two)
	check(b and b.text.text == "Rarity Frames" and cardNames(b) == "All*|Green and Up|Off" and not b.help:IsShown(), skin .. ": Rarity Borders is named Rarity Frames, its three choices as they were: " .. tostring(b and b.text.text))
	check(w and w.text.text == "Icon Frame Weight" and cardNames(w) == "Normal*|Bold" and w.help:IsShown() and w.help.text == WEIGHT_HELP, skin .. ": Icon Border Weight is named Icon Frame Weight, and its help says frames: " .. tostring(w and w.help.text))
	-- (by design since 2.3.0-beta4, Shweep: "think that is backwards for ease of skimming": Quest Item Frame)
	check(q and q.text.text == "Quest Item Frame" and cardNames(q) == "Gold Frame*|Off" and q.help:IsShown() and q.help.text == QUEST_HELP, skin .. ": Quest Item Frame, and its help is the line he chose: " .. tostring(q and q.help.text))
	check(top(b) < top(q) and top(q) < top(w), skin .. ": the three rows in the order they had")
	-- the keys are as they were: what a card saves, and where
	click(M, card(P, "border", "unc"))
	check(n.db.border == "unc" and cardNames(row(P, "pick", "border")) == "All|Green and Up*|Off", skin .. ": Rarity Frames still saves under border")
	click(M, card(P, "borderWeight", "bold"))
	check(n.db.borderWeight == "bold" and cardNames(row(P, "pick", "borderWeight")) == "Normal|Bold*", skin .. ": Icon Frame Weight still saves under borderWeight")
	click(M, card(P, "border", "all")); click(M, card(P, "borderWeight", "normal"))
	check(n.db.border == "all" and n.db.borderWeight == "normal" and n.db.questFrame == true, skin .. ": and back")
	-- a profile from before the rename reads the same
	check((n.errors or 0) == 0, skin .. ": no errors")
	-- no page of Settings says border any more, with every card open: not in a name, a help line, an (i), or a card's line
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	local said, pagesRead, frames = {}, 0, 0
	for _, b2 in ipairs(P.navButtons) do
		if b2.page then
			P:ShowPage(b2.page); M.runTimers()
			pagesRead = pagesRead + 1
			local all = words(P)
			if all:lower():find("border", 1, true) then said[#said + 1] = b2.page end
			if b2.page == "icons" then for _ in all:gmatch("[Ff]rame") do frames = frames + 1 end end
		end
	end
	check(pagesRead >= 24 and #said == 0, skin .. ": with every card open, none of Settings' " .. pagesRead .. " pages says border (" .. table.concat(said, ",") .. ")")
	-- (2.0.0-beta11 gave Rarity Frames a line of help and 2.0.0-beta12 took it out again, by design both times, on
	-- Shweep's word: this check is as it was before the two)
	-- (by design since 2.3.0-beta4: six; the page's new line names no frame)
	check(frames == 6, skin .. ": and Item Icons says frame where it means an icon's edge: three names, a card and two help lines (" .. frames .. " times)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- a profile saved before the rename: the same keys, read as before
	local n, M, P = boot("modern", { border = "off", borderWeight = "bold", questFrame = false })
	P:Show(); P:ShowPage("icons"); M.runTimers()
	check(cardNames(row(P, "pick", "border")) == "All|Green and Up|Off*" and cardNames(row(P, "pick", "borderWeight")) == "Normal|Bold*" and cardNames(row(P, "pick", "questFrame")) == "Gold Frame|Off*",
		"a profile from before the rename shows what it holds under the new names")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. In a search, border and frame are one word
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	-- the word itself
	local A = P.SearchAlike
	check(A("border") == "frame" and A("frame") == "border", "border is frame, and frame is border")
	check(A("borders") == "frames" and A("frames") == "borders", "a plural stays a plural")
	check(A("bord") == "frame" and A("borde") == "frame" and A("fram") == "border", "the first four letters or more are enough")
	check(A("bor") == nil and A("fra") == nil and A("b") == nil and A("") == nil, "three letters or fewer are not")
	check(A("bordering") == nil and A("framed") == nil and A("frameset") == nil and A("borderss") == nil, "a longer word that only starts the same is left alone")
	check(A("rarity") == nil and A("weight") == nil and A("gold") == nil, "and so is every other word")
	-- (by design since 2.0.0-beta10: sheets are called tabs: a second pair, sheet and tab, so that a search for "sheet"
	-- finds what "tab" finds; until then border and frame were the one pair)
	check(#P.SEARCH_SAME == 2 and P.SEARCH_SAME[1][1] == "border" and P.SEARCH_SAME[1][2] == "frame" and P.SEARCH_SAME[2][1] == "sheet" and P.SEARCH_SAME[2][2] == "tab", "two pairs of words are treated so: border and frame, and sheet and tab")
end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:Show(); M.runTimers()
	P:ShowPage("general"); M.runTimers()
	local function find(q) P:SetQuery(q); M.runTimers(); return keysShown(P) end
	-- the old names find the renamed rows
	local k = find("rarity borders")
	-- (by design since 2.0.0-beta18: the card Rarity Frames is on is named Frames; it was Appearance)
	check(k.border == "pick" and count(k) == 1 and row(P, "pick", "border").text.text == "Rarity Frames" and under(P, row(P, "pick", "border")) == "At a Glance" and titles(P) == "Results:|Item Icons",   -- (by design since 2.3.0-beta4: its heading is At a Glance)
		skin .. ": rarity borders finds Rarity Frames, alone, under Item Icons: " .. titles(P))
	k = find("icon border weight")
	-- (2.0.0-beta11 gave Rarity Frames a line of help and 2.0.0-beta12 took it out again, by design both times, on
	-- Shweep's word: this check is as it was before the two)
	check(k.borderWeight == "pick" and count(k) == 1 and row(P, "pick", "borderWeight").text.text == "Icon Frame Weight", skin .. ": icon border weight finds Icon Frame Weight, alone")
	k = find("Rarity Borders")
	check(k.border == "pick" and count(k) == 1, skin .. ": in any case")
	-- and the new names find them, of course
	k = find("rarity frames")
	check(k.border == "pick" and count(k) == 1, skin .. ": rarity frames finds it")
	k = find("icon frame weight")
	-- (2.0.0-beta11 gave Rarity Frames a line of help and 2.0.0-beta12 took it out again, by design both times, on
	-- Shweep's word: this check is as it was before the two)
	check(k.borderWeight == "pick" and count(k) == 1, skin .. ": icon frame weight finds it")
	-- the one word, either way, finds the same rows
	local kb = find("border")
	local hb, tb = heads(P), titles(P)
	local kf = find("frame")
	check(kb.border == "pick" and kb.questFrame == "pick" and kb.borderWeight == "pick" and count(kb) >= 3, skin .. ": border finds Rarity Frames, Gold Frame for Quest Items and Icon Frame Weight")
	local sameRows = count(kb) == count(kf)
	for key, kind in pairs(kb) do if kf[key] ~= kind then sameRows = false end end
	check(sameRows and hb == heads(P) and tb == titles(P), skin .. ": border and frame find the same rows, under the same headings (" .. count(kb) .. " and " .. count(kf) .. ")")
	-- the plurals
	kb, kf = find("borders"), find("frames")
	-- (by design since 2.0.0-beta18: the card that holds the three is named Frames, so "frames", and "borders" with it, name the
	-- card and find it whole, Gold Frame for Quest Items too; they found the two rows that say frames. "frame" and
	-- "border", above, still find the three by their own words.)
	-- (by design since 2.3.0-beta4: no card is named Frames now; At a Glance holds the three, so "frames" and "borders"
	-- find the two rows that say frames, as they did before 2.0.0-beta18, under At a Glance)
	check(kb.border == "pick" and kb.borderWeight == "pick" and not kb.questFrame and count(kb) == count(kf) and kf.border == "pick" and kf.borderWeight == "pick" and not kf.questFrame and under(P, row(P, "pick", "border")) == "At a Glance",
		skin .. ": borders and frames find the two rows that say frames")
	-- while the word is being typed: nothing from three letters, the rows from four
	k = find("bor")
	check(not k.border and not k.borderWeight and not k.questFrame, skin .. ": bor is not yet looking for frames")
	k = find("bord")
	check(k.border == "pick" and k.questFrame == "pick" and k.borderWeight == "pick", skin .. ": bord already is")
	k = find("borde")
	check(k.border == "pick" and k.questFrame == "pick" and k.borderWeight == "pick", skin .. ": and borde")
	k = find("fram")
	check(k.border == "pick" and k.questFrame == "pick" and k.borderWeight == "pick", skin .. ": fram finds them too")
	-- with other words: every word must still match
	k = find("gold border")
	check(k.questFrame == "pick" and count(k) == 1, skin .. ": gold border finds Gold Frame for Quest Items, alone")
	k = find("border weight")
	-- (2.0.0-beta11 gave Rarity Frames a line of help and 2.0.0-beta12 took it out again, by design both times, on
	-- Shweep's word: this check is as it was before the two)
	check(k.borderWeight == "pick" and not k.border and not k.questFrame, skin .. ": border weight finds Icon Frame Weight and not the others")
	k = find("border zzqx")
	check(next(k) == nil, skin .. ": a second word that nothing has still finds nothing")
	-- everywhere, not only on Item Icons: a frame that is a window's is found by border too
	k = find("border background")
	check(k.bgOpacity == "step" and titles(P):find("Windows", 1, true) ~= nil, skin .. ": border finds Background Opacity, whose help says the frame of your bags: " .. titles(P))
	n:Set("glow_herb", true); M.runTimers()
	k = find("frame color")
	local kc = find("border color")
	check(k.glowEmpty_herb == "pick" and k.glowFilled_herb == "pick" and kc.glowEmpty_herb == "pick" and kc.glowFilled_herb == "pick" and count(k) == count(kc),
		skin .. ": frame color and border color both find a special bag's Empty and Filled Slots, whose choices include Frame Color (" .. count(k) .. " rows)")
	n:Set("glow_herb", false); M.runTimers()
	-- a search that names neither word is as it was
	k = find("rarity")
	check(k.border == "pick" and k.rtext == "check", skin .. ": rarity finds Rarity Frames and Color Item Names by Rarity, as before")
	k = find("dim junk")
	-- (by design since 2.3.0-beta4: At a Glance's search words are only the old headings' names, so a search for a row
	-- finds that row: Dim Junk, alone; it found the three rows of Junk & Unusable Items)
	check(k.__dimJunk == "pick" and not k.iconSize and count(k) == 1, skin .. ": dim junk finds Dim Junk, alone")   -- (by design since 2.3.0-beta1: Dim Junk Look's name holds the words too)   -- (by design since 2.3.0-beta2: Dim Junk as four cards, one row in place of the switch and Dim Junk Look)   -- (by design since 2.3.0-beta3: the card is named for junk, so its name finds its three rows)
	-- a picture drawn in a text is not words: Show Section Values has a coin in its help, whose file is "...MoneyFrame..."
	k = find("gold frame")
	check(k.questFrame == "pick" and not k.sectionValues and count(k) == 1, skin .. ": gold frame finds Gold Frame for Quest Items, and not Show Section Values by its coin's file name")
	k = find("frame")
	check(not k.sectionValues, skin .. ": frame does not find Show Section Values either")
	k = find("moneyframe")
	check(next(k) == nil, skin .. ": the coin's file name finds nothing")
	k = find("goldicon")
	check(next(k) == nil, skin .. ": nor its other half")
	-- (by design since 2.7.2-beta2, Shweep's "help text is good": the coin's sentence names 'Compact View' now, so the
	-- words around the coin are "the header shows a coin"; they were "displayed as a coin")
	k = find("header shows a coin")
	check(k.sectionValues == "check", skin .. ": Show Section Values is still found by the words around the coin")
	k = find("displayed as a coin")
	check(next(k) == nil, skin .. ": and no longer by the old sentence's words")
	k = find("show section values")
	check(k.sectionValues == "check" and count(k) == 1, skin .. ": and by its name")
	-- only the picture goes: the words on either side of it, and between two pictures, are searched
	local function drawn(word)
		P:ShowPage("general"); M.runTimers()
		P.filter = { words = { word }, pageShown = true }
		P:Check("dimJunk", "A Row With Pictures", "Before |TInterface\\MoneyFrame\\UI-GoldIcon:0|t between |TInterface\\Icons\\Temp:12:12|t after.")
		P.filter = nil
		return row(P, "check", "dimJunk") ~= nil
	end
	check(drawn("before") and drawn("between") and drawn("after"), skin .. ": the words before, between and after two pictures in a help line find its row")
	check(not drawn("moneyframe") and not drawn("temp") and not drawn("interface") and not drawn("12"), skin .. ": the pictures' file names and sizes do not")
	P:SetQuery("x"); P:SetQuery(""); M.runTimers()
	P:SetQuery(""); M.runTimers()
	check(not P:Searching() and P.page == "general", skin .. ": the search over, the page it started from")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the rank: a name that starts with what was typed is the best match, in either word
	local n, M, P = boot("modern")
	P:Show(); P:ShowPage("general"); M.runTimers()
	local seen
	local pick = P.Pick
	P.Pick = function(self, key, ...)
		if key == "borderWeight" and self.filter and self.filter.measure then seen = { phrase = self.filter.phrase, alike = self.filter.phraseAlike } end
		return pick(self, key, ...)
	end
	P:SetQuery("icon border"); M.runTimers()
	check(seen and seen.phrase == "icon border" and seen.alike == "icon frame", "while grading, the search knows the typed words both ways: " .. tostring(seen and seen.alike))
	seen = nil
	P:SetQuery("icon size"); M.runTimers()
	check(seen and seen.phrase == "icon size" and seen.alike == nil, "and only one way when neither word is typed")
	P.Pick = pick
	P:SetQuery(""); M.runTimers()
	local function grade(phrase, alike, label)
		local ws = {}
		for w in phrase:gmatch("%S+") do ws[#ws + 1] = w end
		P.filter = { words = ws, phrase = phrase, phraseAlike = alike, measure = true, best = math.huge }
		P:Pick("borderWeight", label, { { "normal", "Normal" }, { "bold", "Bold" } }, "Some help.")
		local best = P.filter.best
		P.filter = nil
		return best
	end
	check(grade("icon frame", nil, "Icon Frame Weight") == 1, "a name that starts with the typed words ranks first")
	check(grade("icon border", "icon frame", "Icon Frame Weight") == 1, "and so does one that starts with them in the other word")
	check(grade("icon border", nil, "Icon Frame Weight") == 2, "(without that, it would rank second: a name that only holds the words)")
	check(grade("frame weight", "border weight", "Icon Frame Weight") == 2, "a name that holds them further in ranks second, as before")
	check(grade("border", "frame", "Icon Size") == math.huge, "and a row with neither word is not found")
	-- headings too: a heading that starts with the typed words, either way
	local function gradeHead(phrase, alike, text)
		local ws = {}
		for w in phrase:gmatch("%S+") do ws[#ws + 1] = w end
		P.filter = { words = ws, phrase = phrase, phraseAlike = alike, measure = true, best = math.huge }
		P:Head(text)
		local best = P.filter.best
		P.filter = nil
		return best
	end
	check(gradeHead("frame", "border", "Border Things") == 1 and gradeHead("border", "frame", "Frame Things") == 1, "a heading that starts with the typed word, in either word, ranks first")
	check(gradeHead("frame", nil, "Border Things") == 2 and gradeHead("things", nil, "Border Things") == 2 and gradeHead("zzqx", nil, "Border Things") == math.huge,
		"(without the other way of saying it, it would only be found, ranked second; a word it lacks does not find it)")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. The red tint on an item you can't use has the shape of its icon
------------------------------------------------------------------------
do
	-- the Classic look's mask image, which the wash wears: white, solid in the middle, clear at its four cut corners
	local TGA = dofile("tests/tga.lua")
	local t = TGA.load("BagSmith/Media/ui-icon-mask.tga")
	local N = t and t.w or 0
	local function alpha(x, y) return t.pixels:byte((y * N + x) * 4 + 4) end
	local white = true
	for i = 0, N * N - 1 do if t.pixels:byte(i * 4 + 1) ~= 255 or t.pixels:byte(i * 4 + 2) ~= 255 or t.pixels:byte(i * 4 + 3) ~= 255 then white = false end end
	check(t and t.w == t.h and N >= 64 and white, "the icon mask is a square image, white all over")
	check(alpha(N / 2, N / 2) == 255 and alpha(N / 2, 8) == 255 and alpha(8, N / 2) == 255 and alpha(N - 9, N / 2) == 255 and alpha(N / 2, N - 9) == 255, "solid across its middle, to each side")
	check(alpha(2, 2) == 0 and alpha(N - 3, 2) == 0 and alpha(2, N - 3) == 0 and alpha(N - 3, N - 3) == 0 and alpha(6, 6) == 0, "and clear at its four corners, which are cut: a wash in this shape stays inside the frame")
end
for _, view in ipairs({ "icons", "list" }) do
	local RED = { [10001] = true, [10002] = true }
	local n, M, P = boot("classic", { view = view }, { armor = 6, red = RED })
	n.Window:Show(); M.runTimers(); M.runTimers()
	local function btn(id) local f; n.Buttons:EachLive(function(b) if b.filled and b.rec and b.rec.itemID == id then f = b end end); return f end
	local S = "Classic, " .. view .. " view: "
	local b1, b3 = btn(10001), btn(10003)
	local o = b1 and b1.unusableOverlay
	check(n.Buttons.CLASSIC_MASK == MASK, S .. "(the Classic look's icon mask is the image above)")
	check(b1 and o and o:IsShown() and b3 and not (b3.unusableOverlay and b3.unusableOverlay:IsShown()), S .. "(setup) the piece above your level is tinted, the one you can wear is not")
	check(b1.classicMask and b1.classicMask.texture == MASK and b1.icon.mask == b1.classicMask, S .. "(setup) its artwork is masked to the frame's contour")
	check(o.texture == MASK, S .. "the tint is the same contour: the mask's own image, not a plain square (" .. tostring(o.texture) .. ")")
	check(o.color and o.color[1] == 1 and o.color[2] == 0 and o.color[3] == 0 and o.color[4] == 0.35 and not o.colorTexture, S .. "tinted red at the opacity set: an image with a color, not a block of color")
	check(o.allPoints == b1.icon and o.layer == "ARTWORK" and o.sublayer == 7, S .. "laid over the artwork exactly, above it and under the frame, as before")
	check(n.Buttons:IconShape(b1) == MASK and n.Buttons:IconShape(b3) == MASK, S .. "(every icon's shape is the contour in this look)")
	-- the opacity and the switch still work
	n:Set("unusableOverlayOpacity", 0.6); M.runTimers()
	check(btn(10001).unusableOverlay.color[4] == 0.6 and btn(10001).unusableOverlay.texture == MASK, S .. "the opacity follows its setting, the shape kept")
	n:Set("unusableOverlay", false); M.runTimers()
	check(not btn(10001).unusableOverlay:IsShown(), S .. "the switch turns the tint off")
	n:Set("unusableOverlay", true); n:Set("unusableOverlayOpacity", 0.35); M.runTimers()
	check(btn(10001).unusableOverlay:IsShown() and btn(10002).unusableOverlay:IsShown() and btn(10002).unusableOverlay.texture == MASK, S .. "and on again, both pieces, in the contour")
	-- Modern: square icons, a square tint
	n:Set("skin", "modern"); M.runTimers(); M.runTimers()
	local m1 = btn(10001)
	check(m1 and m1.unusableOverlay and m1.unusableOverlay:IsShown() and m1.unusableOverlay.texture == FLAT and n.Buttons:IconShape(m1) == FLAT, S .. "switched to Modern, the tint is a plain square again, as its icons are")
	check(m1.unusableOverlay.color[1] == 1 and m1.unusableOverlay.color[4] == 0.35 and not m1.unusableOverlay.colorTexture, S .. "red at the opacity set")
	n:Set("skin", "classic"); M.runTimers(); M.runTimers()
	check(btn(10001).unusableOverlay.texture == MASK and btn(10001).unusableOverlay:IsShown(), S .. "and back to Classic, the contour")
	check((n.errors or 0) == 0, S .. "no errors")
end
do
	-- Modern from the start
	local n, M, P = boot("modern", { view = "icons" }, { armor = 4, red = { [10001] = true } })
	n.Window:Show(); M.runTimers(); M.runTimers()
	local function btn(id) local f; n.Buttons:EachLive(function(b) if b.filled and b.rec and b.rec.itemID == id then f = b end end); return f end
	local o = btn(10001).unusableOverlay
	check(o and o:IsShown() and o.texture == FLAT and o.color[1] == 1 and o.color[2] == 0 and o.color[3] == 0 and o.color[4] == 0.35 and not o.colorTexture and o.allPoints == btn(10001).icon,
		"Modern: the tint is a plain square over the icon, red at the opacity set")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the look changed with nothing decorating the buttons again: the frame's own pass gives the tint its shape
	local n, M, P = boot("classic", { view = "icons" }, { armor = 4, red = { [10001] = true } })
	n.Window:Show(); M.runTimers(); M.runTimers()
	local function btn(id) local f; n.Buttons:EachLive(function(b) if b.filled and b.rec and b.rec.itemID == id then f = b end end); return f end
	local b = btn(10001)
	check(b.unusableOverlay.texture == MASK, "(setup) Classic: the contour")
	local decorated = 0
	local real = n.Usability.Decorate
	n.Usability.Decorate = function(...) decorated = decorated + 1; return real(...) end
	n.db.skin = "modern"
	n.Buttons:RefreshSkin()
	check(decorated == 0 and b.unusableOverlay.texture == FLAT and b.classicMask.texture == FLAT, "the frames redrawn for Modern, and nothing else: the tint is square with the artwork")
	n.db.skin = "classic"
	n.Buttons:RefreshSkin()
	check(decorated == 0 and b.unusableOverlay.texture == MASK and b.classicMask.texture == MASK, "and for Classic: the contour again")
	n.Usability.Decorate = real
	-- the texture is set only when the shape changes
	local sets = 0
	local o = b.unusableOverlay
	local setTexture = o.SetTexture
	o.SetTexture = function(self, f) sets = sets + 1; return setTexture(self, f) end
	n.Usability:Decorate(b, b.rec); n.Usability:Decorate(b, b.rec); n.Buttons:RefreshSkin()
	check(sets == 0 and o.texture == MASK, "an icon drawn again in the same look is not given its image again")
	-- a tint made new has its shape at once: it does not wait for the frames to be drawn again
	b.unusableOverlay = nil
	n.Usability:Decorate(b, b.rec)
	check(b.unusableOverlay and b.unusableOverlay ~= o and b.unusableOverlay:IsShown() and b.unusableOverlay.texture == MASK and b.unusableOverlay.color[4] == 0.35, "a tint made new is in the contour from the start")
	n.db.skin = "modern"; n.Buttons:RefreshSkin()
	b.unusableOverlay = nil
	n.Usability:Decorate(b, b.rec)
	check(b.unusableOverlay and b.unusableOverlay.texture == FLAT, "and a square one in Modern")
	n.db.skin = "classic"; n.Buttons:RefreshSkin()
	-- a button with no tint yet has nothing to shape
	local bare = {}
	n.Usability:Shape(bare)
	check(next(bare) == nil, "(a button with no tint is left alone)")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- what shape an icon has
	local n, M, P = boot("classic")
	local B = n.Buttons
	check(B:IconShape({}) == FLAT, "a button with no mask is square")
	check(B:IconShape({ classicMask = {}, classicMaskIs = FLAT }) == FLAT, "one whose mask is the plain square (Modern, or a Global Inventory child icon) is square")
	check(B:IconShape({ classicMask = {}, classicMaskIs = MASK }) == MASK, "one whose artwork is masked to the contour has the contour")
	check(B:IconShape({ classicMaskIs = MASK }) == FLAT, "(the mask itself must be there)")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- a client without mask textures: its Classic artwork is square, so its tint is too
	local n, M, P = boot("classic", { view = "icons" }, { armor = 4, red = { [10001] = true }, noMasks = true })
	n.Window:Show(); M.runTimers(); M.runTimers()
	local b
	n.Buttons:EachLive(function(x) if x.filled and x.rec and x.rec.itemID == 10001 then b = x end end)
	check(b and b.classicMask == nil and b.unusableOverlay and b.unusableOverlay:IsShown() and b.unusableOverlay.texture == FLAT and b.unusableOverlay.color[4] == 0.35,
		"without mask textures the artwork is not cut, and the tint stays the square it covers")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Search results: a row of buttons is searched, and an indented match keeps everything in line
------------------------------------------------------------------------
-- every row a search shows, top to bottom: its kind, how far in it is, and its name
local function resultRows(P)
	local t = {}
	for _, pool in ipairs({ "ptitle", "head", "check", "seg", "pick", "step", "toggles", "btn", "text", "list", "sub", "dropdown", "color" }) do
		for _, w in ipairs(P.pools[pool] or {}) do
			if w:IsShown() and w.points and w.points[1] then
				local name = (w.text and w.text.text) or (type(w.label) == "table" and w.label.text) or w.label or "?"
				t[#t + 1] = { pool = pool, x = w.points[1][4], y = -w.points[1][5], name = tostring(name), w = w }
			end
		end
	end
	table.sort(t, function(a, b) if a.y ~= b.y then return a.y < b.y end return a.x < b.x end)
	return t
end
local function line(rows, from, to)
	local t = {}
	for i = from or 1, to or #rows do local r = rows[i]; t[#t + 1] = r.pool .. "@" .. r.x .. ":" .. r.name end
	return table.concat(t, " | ")
end
-- the rows of one page in the results: from its name down to the next page's name
local function pageRows(rows, page)
	local t, on = {}, false
	for _, r in ipairs(rows) do
		if r.pool == "ptitle" then on = r.name == page elseif on then t[#t + 1] = r end
		if r.pool == "ptitle" and on then t[#t + 1] = r end
	end
	return t
end
local EXAMPLES = { "Cloth", "Herbs", "Gear to Sell", "Food and Drink" }
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, { splitCons = true, pinnedHighlight = true })
	P:Show(); M.runTimers()
	P:ShowPage("general"); M.runTimers()
	local function find(q) P:SetQuery(q); M.runTimers(); return resultRows(P) end
	local function examples(rows) local c = 0; for _, r in ipairs(rows) do if r.pool == "btn" then for _, e in ipairs(EXAMPLES) do if r.name == e then c = c + 1 end end end end; return c end
	-- (a) the example buttons: only where they were searched for
	local rows = find("favorites")
	local custom = pageRows(rows, "Custom Sections")
	check(#custom >= 2 and examples(rows) == 0, skin .. ": favorites finds something on Custom Sections, and its example buttons are not among the results: " .. line(custom))
	check(rows[1].pool == "ptitle" and rows[1].name == "Results:" and rows[2].pool == "ptitle", skin .. ": the results start with their title and a page's name, nothing above them")
	rows = find("show empty custom sections")
	check(examples(rows) == 0 and line(pageRows(rows, "Custom Sections")) == "ptitle@0:Custom Sections | head@0:Custom Sections | check@10:Show Empty Custom Sections", skin .. ": a setting of that page found by name comes alone: " .. line(pageRows(rows, "Custom Sections")))
	rows = find("dim junk")
	check(examples(rows) == 0 and #pageRows(rows, "Custom Sections") == 0, skin .. ": a search that has nothing on Custom Sections shows nothing of it")
	-- found by a button's name: the whole row of them, under their card's heading, on the card
	for _, q in ipairs({ "cloth", "gear to sell", "food and drink" }) do
		rows = find(q)
		custom = pageRows(rows, "Custom Sections")
		local at = {}
		for _, r in ipairs(custom) do if r.pool == "btn" then at[#at + 1] = r end end
		check(examples(custom) == 4 and #at == 4 and custom[1].name == "Custom Sections" and custom[2].pool == "head" and custom[2].name == "Sections That Fill Themselves" and custom[2].x == 0
			and at[1].name == "Cloth" and at[1].x == 10 and at[2].x > at[1].x and at[3].x > at[2].x and at[4].x > at[3].x and at[1].y == at[4].y and at[1].y > custom[2].y,
			skin .. ": " .. q .. " finds the row of examples, all four on one line, under Sections That Fill Themselves: " .. line(custom))
	end
	-- found by its card's name: the card whole, its two texts and the examples
	rows = find("sections that fill themselves")
	custom = pageRows(rows, "Custom Sections")
	local kinds = {}
	for _, r in ipairs(custom) do kinds[#kinds + 1] = r.pool end
	check(table.concat(kinds, ",") == "ptitle,head,text,text,btn,btn,btn,btn" and examples(custom) == 4, skin .. ": the card's own name finds it whole: " .. table.concat(kinds, ","))
	-- a button from the results still does what it did
	local opened
	local edit = n.Sections.EditSection
	n.Sections.EditSection = function(_, id, preset) opened = preset and preset.name end
	for _, r in ipairs(custom) do if r.pool == "btn" and r.name == "Herbs" then r.w:GetScript("OnClick")(r.w) end end
	check(opened == "Herbs", skin .. ": an example in the results opens the editor with that example")
	n.Sections.EditSection = edit
	-- a single button is searched as before
	rows = find("new section...")
	custom = pageRows(rows, "Custom Sections")
	check(line(custom) == "ptitle@0:Custom Sections | head@0:Custom Sections | btn@10:New Section...", skin .. ": New Section... is found by its name, alone: " .. line(custom))

	-- (b) an indented setting that is the first match of its page: everything in line
	rows = find("elixirs")
	local sec = pageRows(rows, "Sections")
	-- (by design since 2.0.0-beta10: the order of More on Sections: Move, Pin and Hide Sections is the first folded card, and
	-- its list has a row for Elixirs while Consumables are split, so in these results its heading and its list come
	-- before Consumables: Consumables' heading is the fourth row of the page's results, its switch the fifth and Split
	-- Out the sixth. They were the second, third and fourth, with Move, Pin and Hide Sections after them. So for this
	-- word the indented match is no longer the first of its page; "highlight opacity", "combat" and "loot rolls", below,
	-- still are.)
	check(sec[1] and sec[1].x == 0 and sec[4] and sec[4].pool == "head" and sec[4].name == "Consumables" and sec[4].x == 0, skin .. ": elixirs: the page's name and the card's heading at the left edge: " .. line(sec, 1, 6))
	check(sec[5] and sec[5].pool == "check" and sec[5].name == "Split Consumables by Type" and sec[5].x == 10 and sec[5].w:GetWidth() == 493, skin .. ": the setting the match belongs to on the card, one step out from it")
	check(sec[6] and sec[6].pool == "toggles" and sec[6].name == "Split Out" and sec[6].x == 28 and sec[6].w:GetWidth() == 475 and sec[6].y > sec[5].y, skin .. ": the match itself indented under it, 18 further in")
	-- (2.0.0-beta10) and the case this block is about, kept with words only Split Out's Food toggle has: the indented
	-- match is the first of its page again, as "elixirs" was until Move, Pin and Hide Sections came first
	rows = find("both food and drink")
	sec = pageRows(rows, "Sections")
	check(sec[1] and sec[1].x == 0 and sec[2] and sec[2].pool == "head" and sec[2].name == "Consumables" and sec[2].x == 0, skin .. ": both food and drink: the page's name and the card's heading at the left edge: " .. line(sec, 1, 4))
	check(sec[3] and sec[3].pool == "check" and sec[3].name == "Split Consumables by Type" and sec[3].x == 10 and sec[3].w:GetWidth() == 493, skin .. ": the setting the match belongs to on the card, one step out from it")
	check(sec[4] and sec[4].pool == "toggles" and sec[4].name == "Split Out" and sec[4].x == 28 and sec[4].w:GetWidth() == 475 and sec[4].y > sec[3].y and #sec == 4, skin .. ": the match itself indented under it, 18 further in, and nothing else of the page")
	rows = find("highlight opacity")
	sec = pageRows(rows, "Sections")
	-- (by design since 2.0.0-beta8: Highlight Pinned Sections is a picture row in a folded card of its own, Pinned
	-- Sections, which heads it in the results; it was a switch at the end of Move, Pin and Hide Sections)
	check(line(sec) == "ptitle@0:Sections | head@0:Pinned Sections | pick@10:Highlight Pinned Sections | step@28:Highlight Opacity", skin .. ": highlight opacity: " .. line(sec))
	-- the rows after it, on the same card and on later cards, are where they belong
	-- (by design since 2.0.0-beta18, Shweep, of the names offered: "all sounds good": the card is Opacity, Fading & Combat, so
	-- "combat" names the card and finds it whole, below. The word typed here is "fade", which, as "combat" did, first
	-- matches the indented Whole Window and then rows further down the card, and is not in the card's name.)
	rows = find("fade")
	local win = pageRows(rows, "Windows")
	-- (by design since 2.4.1: Prevent Accidental Clicks works on its own, faded or not, and its line no longer says
	-- "faded", so "fade" doesn't find it; "combat", below, still does)
	check(line(win) == "ptitle@0:Windows | head@0:Opacity, Fading & Combat | step@10:Background Opacity | check@28:Whole Window | check@10:Fade While Moving | check@10:Fade in Combat",
		skin .. ": fade on Windows: the indented first match, then the card's other rows at the card's edge and their own indents: " .. line(win))
	local widths = {}
	for i = 3, #win do widths[#widths + 1] = win[i].w:GetWidth() end
	check(table.concat(widths, ",") == "493,475,493,493", skin .. ": each as wide as its place allows: " .. table.concat(widths, ","))
	rows = find("combat")
	win = pageRows(rows, "Windows")
	-- (by design since 2.2.0-beta4: Brighten on Mouseover, indented under Fade While Moving after Opacity While Moving)
	-- (by design since 2.4.1: Brighten on Mouseover for combat, indented under Fade in Combat after Opacity in Combat)
	check(line(win) == "ptitle@0:Windows | head@0:Opacity, Fading & Combat | sub@10:Always | step@10:Background Opacity | check@28:Whole Window | sub@10:While Moving | check@10:Fade While Moving | step@28:Opacity While Moving | check@28:Brighten on Mouseover | sub@10:In Combat | check@10:Fade in Combat | step@28:Opacity in Combat | check@28:Brighten on Mouseover | check@10:Prevent Accidental Clicks in Combat",
		skin .. ": combat names the card, and finds it whole, each row at its own indent: " .. line(win))
	-- two steps in: the setting it belongs to comes one step out from it, as on the page
	rows = find("loot rolls")
	local auto = pageRows(rows, "Automations")
	check(line(auto) == "ptitle@0:Automations | head@0:Prompts | check@28:Also Outside BagSmith | check@46:Loot Rolls", skin .. ": loot rolls, two steps in: " .. line(auto))
	-- a match that is not indented, and an indented one after its own setting matched, are as they were
	rows = find("also outside")
	auto = pageRows(rows, "Automations")
	check(line(auto) == "ptitle@0:Automations | head@0:Prompts | check@10:Auto-Confirm Prompts From BagSmith Actions | check@28:Also Outside BagSmith", skin .. ": also outside: " .. line(auto))
	rows = find("consumables by type")
	sec = pageRows(rows, "Sections")
	check(line(sec) == "ptitle@0:Sections | head@0:Consumables | check@10:Split Consumables by Type", skin .. ": a setting found by its own name does not bring what is indented under it: " .. line(sec))
	-- the same search twice gives the same places, and a third after others too
	local first = line(find("elixirs"))
	local again = line(find("elixirs"))
	find("combat"); find("loot rolls"); find("highlight opacity")
	check(first == again and line(find("elixirs")) == first, skin .. ": the same search gives the same places every time")
	-- and a page outside a search is laid out as before, straight after searches that started inside an indent
	P:SetQuery(""); M.runTimers()
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	P:ShowPage("sections"); M.runTimers()
	local pageX = {}
	-- (by design since 2.0.0-beta8: Highlight Pinned Sections is a picture row, read from the pick rows; it was a switch)
	for _, key in ipairs({ "remember", "splitCons" }) do pageX[#pageX + 1] = row(P, "check", key).points[1][4] end
	pageX[#pageX + 1] = row(P, "pick", "pinnedHighlight").points[1][4]
	local out = P.pools.toggles[1]
	check(table.concat(pageX, ",") == "10,10,10" and out:IsShown() and out.label == "Split Out" and out.points[1][4] == 28 and row(P, "step", "pinnedHighlightAlpha").points[1][4] == 28
		and shown(P, "pagetitle")[1].points[1][4] == 0 and shown(P, "text")[1].points[1][4] == 0, skin .. ": Sections, opened after those searches: its rows at 10, the indented ones at 28, its title and line at 0")
	P:ShowPage("automation"); M.runTimers()
	check(row(P, "check", "autoConfirm").points[1][4] == 10 and row(P, "check", "autoConfirmEverywhere").points[1][4] == 28 and row(P, "check", "autoConfirmRoll").points[1][4] == 46, skin .. ": and Automations' Prompts: 10, 28 and 46, as before")
	-- an indented block that fails leaves no indent behind
	P.moreOpen = {}
	P:ShowPage("icons"); M.runTimers()
	local ok = pcall(function() P:Indented(function() error("boom") end) end)
	P:Check("dimJunk", "After a Failure")
	local after = row(P, "check", "dimJunk")
	check(not ok and after and after.points[1][4] == 0, skin .. ": an indented block that fails does not leave the rows after it indented")
	P:Refresh(); M.runTimers()
	-- a heading drawn from inside an indented block (no page does it, but nothing forbids it): its card's rows keep the
	-- indent while the block lasts, and lose it after
	P:ShowPage("icons"); M.runTimers()
	P:Indented(function() P:Head("Inside an Indent"); P:Check("dimJunk", "Inside") end)
	P:Check("newdot", "After")
	check(row(P, "check", "dimJunk").points[1][4] == 28 and row(P, "check", "newdot").points[1][4] == 10, skin .. ": a card begun inside an indented block: its rows indented while the block lasts, at the card's edge after")
	P:Refresh(); M.runTimers()
	-- a failure in the middle of drawing results that began inside an indent leaves nothing behind for the next page
	local title = P.PageTitle
	local calls = 0
	P.PageTitle = function(self, text) calls = calls + 1; if calls == 2 then error("boom") end return title(self, text) end
	-- (by design since 2.0.0-beta10: the order of More on Sections. "elixirs" now finds Move, Pin and Hide Sections'
	-- list first, outside any indent, so the words searched are ones only Split Out's Food toggle has: the page's
	-- title is drawn for an indented match again, which is the case this check is about)
	local okSearch = pcall(function() P:SetQuery("both food and drink") end)
	P.PageTitle = title
	P.query = nil
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	P:ShowPage("sections"); M.runTimers()
	local out2 = P.pools.toggles[1]
	check(not okSearch and calls >= 2 and row(P, "check", "remember").points[1][4] == 10 and row(P, "check", "splitCons").points[1][4] == 10 and out2:IsShown() and out2.points[1][4] == 28
		and shown(P, "pagetitle")[1].points[1][4] == 0 and row(P, "check", "splitCons"):GetWidth() == 493, skin .. ": a search that failed while drawing an indented match: the next page is laid out as ever")
	P.moreOpen = {}
	P:Refresh(); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- what a row of buttons is searched by
	local n, M, P = boot("modern")
	P:Show(); M.runTimers()
	local function drawn(word)
		P:ShowPage("general"); M.runTimers()
		local before = #shown(P, "btn")
		P.filter = { words = { word }, pageShown = true }
		P:Buttons({ { "Alder", function() end }, { "Birch Tree", function() end } })
		P.filter = nil
		return #shown(P, "btn") - before
	end
	check(drawn("alder") == 2 and drawn("birch") == 2 and drawn("tree") == 2, "a row of buttons is found by any of its buttons' names, and comes whole")
	check(drawn("cedar") == 0 and drawn("function") == 0, "and by nothing else")
	local function grade(phrase)
		local ws = {}
		for w in phrase:gmatch("%S+") do ws[#ws + 1] = w end
		P.filter = { words = ws, phrase = phrase, measure = true, best = math.huge }
		P:Buttons({ { "Alder", function() end }, { "Birch Tree", function() end } })
		local best = P.filter.best
		P.filter = nil
		return best
	end
	check(grade("birch") == 2 and grade("alder") == 2 and grade("cedar") == math.huge, "it ranks as a row that names what was typed, like a list")
	P:Refresh(); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
end

for _, skin in ipairs({ "modern", "classic" }) do
	-- Global Inventory's three pages: that their settings live outside your profiles is the page's opening line, and in
	-- search results the first line of the card, as it was when they led with a heading (Shweep, 1.9.0-beta6)
	local GLOBAL = "These apply to Global Inventory, the globe button, on every character. They aren't part of any profile, so switching profile or character doesn't change them."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #6)
	local n, M, P = boot(skin)
	P:Show(); M.runTimers()
	local function texts() local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = w end; table.sort(t, function(a, b) return top(a) < top(b) end); return t end
	-- (by design since 2.0.0-beta10: sheets are called tabs: the third page's name is Global Inv Tabs; it was Global Inv Sheets)
	for _, page in ipairs({ { "globalsections", "Global Inv Sections" }, { "globalcols", "Global Inv Columns" }, { "globalsheets", "Global Inv Tabs" } }) do
		P:SetQuery(""); P:ShowPage(page[1]); M.runTimers()
		local t = texts()
		local cardF = shown(P, "card")[1]
		check(t[1] and t[1].text.text == GLOBAL and t[1].points[1][4] == 0 and cardF and top(t[1]) < top(cardF) and #shown(P, "head") == 0, skin .. ": " .. page[2] .. ": on the page the explanation is the opening line, above the card")
		P:SetQuery(page[2]:lower()); M.runTimers()
		t = texts()
		check(titles(P) == "Results:|" .. page[2] and heads(P) == page[2] and t[1] and t[1].text.text == GLOBAL and t[1].points[1][4] == 10 and top(t[1]) > top(shown(P, "head")[1]),
			skin .. ": searched by its name, the card comes whole with the explanation as its first line: " .. tostring(t[1] and t[1].text.text):sub(1, 40))
	end
	-- found by a row and not by the card's name: the row alone, without the explanation
	P:SetQuery("reset global column widths"); M.runTimers()
	check(#shown(P, "text") == 0 and #shown(P, "btn") == 1 and heads(P) == "Global Inv Columns", skin .. ": a row found by its own name comes without the explanation")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the BagSmith mark on a page's title: a pixel lower, as on the headings Bag Columns and Bag Sheets led with
	local n, M, P = boot("modern")
	P:Show(); M.runTimers()
	local at = {}
	for _, page in ipairs({ "bagcols", "bagsheets", "bankcols", "sections", "general", "dynamic" }) do
		P:ShowPage(page); M.runTimers()
		local t = shown(P, "pagetitle")[1]
		local ip, tp = { t.icon:GetPoint(1) }, { t.text:GetPoint(1) }
		at[#at + 1] = page .. ":" .. tostring(ip[1]) .. "," .. tostring(ip[2]) .. "," .. tostring(ip[3]) .. "/" .. tostring(tp[4]) .. "," .. tostring(tp[5])
		if not (t.icon.texture == P.PAGE_ICON[page] and tp[2] == t.icon and tp[1] == "LEFT" and tp[3] == "RIGHT") then at[#at] = at[#at] .. "!" end
	end
	check(table.concat(at, " ") == "bagcols:LEFT,2,-1/7,1 bagsheets:LEFT,2,-1/7,1 bankcols:LEFT,2,0/7,0 sections:LEFT,2,0/7,0 general:LEFT,2,0/7,0 dynamic:LEFT,2,0/7,0",
		"the mark sits a pixel lower on Bag Columns' and Bag Tabs' titles, their names on the middle line; no other page's icon is moved, before or after them: " .. table.concat(at, " "))   -- (by design since 2.0.0-beta10: sheets are called tabs: the message names the page Bag Sheets as it is now, Bag Tabs)
	check(P.ICON_NUDGE[P.PAGE_ICON.bagcols] == -1 and P.PAGE_ICON.bagcols == P.PAGE_ICON.bagsheets and P.ICON_NUDGE[P.PAGE_ICON.bankcols] == nil, "(the mark is the one icon that is nudged)")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The changelog, and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 1.12.3 was published, 30 Nov: its section follows 2.0.0's; this read up to 1.12.2's heading, and before that 1.12.1's)   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- BagSmith says \"frame\" for the edge around an item icon everywhere now. Rarity Borders is named Rarity Frames, and Icon Border Weight is named Icon Frame Weight. What you chose carries over, and searching Settings for \"border\" still finds them.\n", 1, true),
		"Changed: the word frame, the two new names, and that border still finds them")
	check(flat:find("\nFixed:\n- Classic skin: the red tint on items you can't use no longer shows past the cut corners of the icon's frame.\n", 1, true), "Fixed: the red tint's corners in the Classic skin")
	check(flat:find("\n- Settings search: a result that sits under another setting lines up under it, with the page's name and the card's heading at the left edge. Custom Sections' example buttons no longer show up in unrelated results.\n", 1, true),
		"Fixed: the two faults in search results")
	-- (by design since 2.0.0-beta8, Shweep: "please fix that": a third entry under Fixed, unticking Custom Sections
	-- under Shared Between Characters. By design since 1.12.2 was published, 30 Nov: that fix went out in 1.12.2
	-- first and is listed there, so beta7's two, read just above, are the list again.)
	-- (by design since 2.0.0-beta16: a third under Fixed, Full-Width Pinned in All)
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry, the beta23 re-audit's BS23-03: 32 entries, four fixed; 36 "- " lines)
	check(select(2, (flat:match("\nFixed:\n(.*)$") or ""):gsub("%f[^\n%z]%- ", "")) == 4, "four entries under Fixed (two until beta16, three until beta24)")
	check(flat:find("\n- Round toggles: switches that belong together are rows of round toggles you switch on and off. On Automations, the places BagSmith opens your bags at and the places Travel Mode steps aside for. On Sections, the types that Split Consumables and Split Gear split out.\n", 1, true),
		"New: round toggles, on Automations and on Sections")
	local newAt, changedAt, fixedAt = top:find("\nNew:\n", 1, true) or top:find("^New:\n"), top:find("\nChanged:\n", 1, true), top:find("\nFixed:\n", 1, true)
	local _, fixedCount = top:gsub("\nFixed:\n", "")
	check(changedAt and fixedAt and changedAt < fixedAt and fixedCount == 1 and (newAt or 0) < changedAt, "New, then Changed, then one Fixed list")
	-- the 2.0.0 section says frame for an icon's edge: border is left only where it names what the two settings were called
	local rest = flat:gsub("Rarity Borders is named", ""):gsub("Icon Border Weight is named", ""):gsub("searching Settings for \"border\"", "")
	check(not rest:lower():find("border", 1, true), "the 2.0.0 notes say border only to name what was renamed")
	local toc = slurp("BagSmith/BagSmith.toc")
	local beta = tonumber(toc:match("## Version: 2%.0%.0%-beta(%d+)\n"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check((beta ~= nil and beta >= 7) or (beta == nil and toc:find("## Version: %d+%.%d+%.%d+\n") ~= nil) or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%.")) ~= nil, "the TOC says 2.0.0-beta7 or a later build")
end
