-- ======== 2.0.0-beta8 (Shweep, 30 Nov US Eastern, on beta7: "all above is good, build") ========
-- What he settled on beta7's Sections pages, built here with the last eight Settings pages (which have their own
-- sets: core_2_0_0_beta8_helpers_tests.lua and core_2_0_0_beta8_system_tests.lua):
--   (1) "can we style them differently, maybe more styled like a callout box"; of three sketches, "Callout A (it's
--       default section - not usual) also don't like speaking of it as a win"; "should we explain that the Recent (if
--       used) is the one exception?" A callout is a new piece (Panel:Note) for explanation that is not a setting. How
--       an Item Finds Its Section is one, at the foot of Sections and of Custom Sections, with the order as steps.
--   (2) "highlight pinned sections seems a bit buried and could be another skeleton"; "Pinned highlight: its own folded
--       card". Pinned Sections, a folded card on Sections, with two picture cards.
--   (3) "List View tag is great and be good to include that and Icons View tag when applicable, but not egregiously".
--       A small tag after the four Columns pages' titles and after two rows of Item Icons.
--   (4) "yes update all to use the term default": default section, where it said usual section.
--   (5) "yes update DE helper lang too": the Disenchant Helper no longer speaks of winning.
-- The mock draws nothing: what is tested is what each piece is told. How it looks in the game is Shweep's to see.

local FLAT = "Interface\\Buttons\\WHITE8X8"
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, profile)
	package.loaded.mock = nil
	local M = require("mock")
	local tex0 = M.tex
	M.tex = function() local t = tex0(); t.SetHeight = function(self, h) self.h = h end; t.SetWidth = function(self, w) self.w = w end; return t end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.1" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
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
local function top(w) return -(w.points[1][5]) end
local function left(w) return w.points[1][4] end
local function heads(P) local t = {}; for _, h in ipairs(shown(P, "head")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function titles(P) local t = {}; for _, h in ipairs(shown(P, "ptitle")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = w end; table.sort(t, function(a, b) return top(a) < top(b) end); return t end
local function note(P, title) for _, w in ipairs(shown(P, "note")) do if w.title == title then return w end end end
local function stepNames(w) local t = {}; for _, c in ipairs(w and w.chips or {}) do if c:IsShown() then t[#t + 1] = c.name end end; return table.concat(t, " > ") end
local function tagOf(w) return w and w.viewTag and w.viewTag:IsShown() and w.viewTag.view or nil end
local function same(c, r, g, b, a) return c and math.abs(c[1] - r) < 1e-9 and math.abs(c[2] - g) < 1e-9 and math.abs(c[3] - b) < 1e-9 and (a == nil or math.abs((c[4] or 1) - a) < 1e-9) end

local NOTE = "How an Item Finds Its Section"
local LINE = "An item goes to the first one that fits, so it's only ever in one section."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #7)
-- (by design since 2.0.0-beta11: sentence breaks: the callout's line runs past its width, so its second sentence starts
-- a new line: a line break before it where there was a space. The words are unchanged.)
local RECENT = "\nRecent Items is the one exception: it lists what you just picked up as well."

------------------------------------------------------------------------
-- 1. The callout: How an Item Finds Its Section, at the foot of Sections and of Custom Sections
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, page in ipairs({ "sections", "custom" }) do
		local n, M, P = boot(skin)
		local S = skin .. ", " .. page .. ": "
		P:ShowPage(page); M.runTimers()
		local w = note(P, NOTE)
		check(w and #shown(P, "note") == 1 and w.text.text == NOTE and #shown(P, "head") == 0, S .. "a callout named How an Item Finds Its Section, and no heading")
		-- at the foot of the page, under the last folded card, and always showing
		local last
		for _, m in ipairs(shown(P, "more")) do if not last or top(m) > top(last) then last = m end end
		check(last and top(w) > top(last) and left(w) == 0, S .. "it stands at the foot of the page, under the last folded card (" .. tostring(last and last.title) .. ")")
		local closed = true
		for _, m in ipairs(shown(P, "more")) do if m.open then closed = false end end
		check(closed and w:IsShown(), S .. "with every card folded it is showing: it does not fold")
		check(w:GetScript("OnClick") == nil and w:GetObjectType() == "Frame", S .. "it is not a button: nothing to click")
		-- its look: an (i) in the accent, its name in the heading color
		local ar, ag, ab = n.Skins:Accent()
		local hr, hg, hb = n.Skins:Color("heading")
		check(w.icon.texture == "Interface\\AddOns\\BagSmith\\Media\\ui-info.tga" and same(w.icon.color, ar, ag, ab, 1) and same(w.text.textColor, hr, hg, hb)
			and w.icon.points[1][1] == "LEFT" and w.icon.points[1][2] == 13 and w.text.points[1][2] == w.icon and w.text.points[1][3] == "RIGHT",
			S .. "an (i) in the accent, then its name in the heading color")
		-- its box: a kind of its own, with the accent down its left edge and faintly over its fill
		local box = shown(P, "notebox")
		local b = box[1]
		check(#box == 1 and #shown(P, "card") == 1, S .. "one callout box, and it is not counted among the page's cards (" .. #shown(P, "card") .. ")")
		check(b.bar and b.bar.texture == FLAT and same(b.bar.color, ar, ag, ab, 0.9) and b.bar.w == 3 and P.NOTE_BAR == 3 and b.bar.points[1][1] == "TOPLEFT" and b.bar.points[2][1] == "BOTTOMLEFT",
			S .. "the accent in a bar three wide down its left edge")
		check(b.wash and b.wash.texture == FLAT and same(b.wash.color, ar, ag, ab, 0.05) and P.NOTE_WASH == 0.05, S .. "and faintly over its fill")
		local lr, lg, lb = n.Skins:Color("line")
		check(same(b.edge[1].color, lr, lg, lb, 0.7) and b.fill.color[4] == (skin == "classic" and 0.18 or 0.025), S .. "the edge and fill a card has, under them")
		-- the box runs from the title's top to under its last row, the full width
		local st, tx = shown(P, "steps")[1], nil
		for _, t in ipairs(texts(P)) do if t.text.text:find("^An item goes to the first one that fits") then tx = t end end
		check(st and tx and top(b) == top(w) and b:GetWidth() == 513 and top(st) > top(w) and top(tx) > top(st) and top(tx) + tx:GetHeight() <= top(b) + b:GetHeight(),
			S .. "its box holds its title, the steps and the line, in that order")
		check(left(st) == 13 and left(tx) == 13 and st:GetWidth() == 513 - 23 and tx:GetWidth() == 513 - 23, S .. "its rows start 13 in: the card's inset and the bar")
		-- the steps, on a fresh profile: no gear sets here, Favorites on
		-- (by design since 2.0.0-beta10: the callout's steps: the last is "Default section"; it was "Its default section")
		check(stepNames(st) == "Junk > Favorites > Moved by hand > Your sections > Default section", S .. "the steps, in order: " .. stepNames(st))
		check(tx.text.text == LINE .. RECENT, S .. "the line, with Recent Items' exception while it is on: " .. tx.text.text)
		-- opening a folded card leaves it where it is in the order, still showing
		local first = shown(P, "more")[1]
		click(M, first)
		check(note(P, NOTE) and note(P, NOTE):IsShown() and top(note(P, NOTE)) > top(first) and #shown(P, "notebox") == 1, S .. "a card opened above it: it is still there, below")
		click(M, first)
		check((n.errors or 0) == 0, S .. "no errors")
	end
end
for _, skin in ipairs({ "modern", "classic" }) do
	-- the steps follow the character: a gear set and Favorites only while they show as sections
	local n, M, P = boot(skin)
	P:ShowPage("sections"); M.runTimers()
	local function steps() return stepNames(shown(P, "steps")[1]) end
	local function line() for _, t in ipairs(texts(P)) do if t.text.text:find("^An item goes to the first one that fits") then return t.text.text end end end
	n:Set("favSection", false); M.runTimers()
	-- (by design since 2.0.0-beta10: the callout's steps: "Gear set" and "Default section" in the three checks of the
	-- steps below; they were "Its gear set" and "Its default section")
	check(steps() == "Junk > Moved by hand > Your sections > Default section", skin .. ": Favorites off: no Favorites step: " .. steps())
	n:Set("favSection", true); M.runTimers()
	local GS = n.GearSets
	local avail, showing = GS.Available, GS.Showing
	GS.Available = function() return true end; GS.Showing = function() return true end
	P:Refresh(); M.runTimers()
	check(steps() == "Gear set > Junk > Favorites > Moved by hand > Your sections > Default section", skin .. ": gear sets showing as sections: the gear set comes first: " .. steps())
	GS.Showing = function() return false end
	P:Refresh(); M.runTimers()
	check(steps() == "Junk > Favorites > Moved by hand > Your sections > Default section", skin .. ": gear sets there but not shown as sections: no step for them")
	GS.Available, GS.Showing = avail, showing
	-- the exception is said only while Recent Items is on
	n:Set("recentSection", false); M.runTimers()
	check(line() == LINE, skin .. ": Recent Items off: the line ends at one section: " .. tostring(line()))
	n:Set("recentSection", true); M.runTimers()
	check(line() == LINE .. RECENT, skin .. ": on again: the exception is back")
	-- the words: default, not usual; nothing about winning
	local all = steps() .. " " .. line()
	-- (by design since 2.0.0-beta10: the callout's steps: the step that says it is "Default section"; it was "Its default section")
	check(not all:lower():find("usual", 1, true) and not all:lower():find("win", 1, true) and all:find("Default section", 1, true) ~= nil, skin .. ": it says default section, and nothing wins")
	-- the same on Custom Sections
	P:ShowPage("custom"); M.runTimers()
	-- (by design since 2.0.0-beta10: the callout's steps: "Default section" on Custom Sections too)
	check(steps() == "Junk > Favorites > Moved by hand > Your sections > Default section" and line() == LINE .. RECENT, skin .. ": Custom Sections' callout says the same")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
for _, skin in ipairs({ "modern", "classic" }) do
	-- it replaces the two folded cards that held only words; their names still find it
	local n, M, P = boot(skin)
	P:ShowPage("sections"); M.runTimers()
	check(more(P, "Which Section an Item Goes To") == nil and mores(P):find("first one that fits", 1, true) == nil, skin .. ": Sections has no folded card Which Section an Item Goes To any more")
	-- (by design since 2.0.0-beta10: the order of More on Sections, and Reagent Bag Slot: Move, Pin and Hide Sections and
	-- Pinned Sections lead, and Keys & Reagent Bag is Keys & Reagent Bag Slot, its line saying "reagent bag slot". It was
	-- "Keys & Reagent Bag = Keys on their own, reagent bag on its own | Consumables = Not split | Gear = Not split | Pinned
	-- Sections = Not highlighted | Move, Pin and Hide Sections = None pinned or hidden".)
	check(mores(P) == "Move, Pin and Hide Sections = None pinned or hidden | Pinned Sections = Not highlighted | Keys & Reagent Bag Slot = Keys on their own, reagent bag slot on its own | Consumables = Not split | Gear = Not split",
		skin .. ": Sections' folded cards: " .. mores(P))
	P:ShowPage("custom"); M.runTimers()
	check(more(P, NOTE) == nil and mores(P) == "Sections That Fill Themselves = Rules, and 4 examples to start from", skin .. ": Custom Sections' one folded card: " .. mores(P))
	-- links
	for _, link in ipairs({ { "sections", "Which Section an Item Goes To" }, { "sections", NOTE }, { "custom", NOTE }, { "custom", "how an item finds its section" } }) do
		P:ShowPage("look"); M.runTimers()
		local ok, y = P:Open(link[1], link[2])
		M.runTimers()
		local w = note(P, NOTE)
		local open = 0
		for _, m in ipairs(shown(P, "more")) do if m.open then open = open + 1 end end
		check(ok and y and w and y == top(w) and open == 0, skin .. ": a link to " .. link[1] .. " > " .. link[2] .. " lands on the callout, and opens nothing")
	end
	-- search: a heading of its name on both pages, steps and line with it
	P:ShowPage("look"); M.runTimers()
	local function find(q) P:SetQuery(q); M.runTimers() end
	for _, q in ipairs({ "how an item finds its section", "which section an item goes to" }) do
		find(q)
		check(titles(P) == "Results:|Sections|Custom Sections" and heads(P) == NOTE .. "|" .. NOTE and #shown(P, "steps") == 2 and #shown(P, "note") == 0 and #shown(P, "notebox") == 0,
			skin .. ": " .. q .. " finds it on both pages, as a heading with its steps: " .. titles(P) .. " / " .. heads(P))
		local t = texts(P)
		check(#t == 2 and t[1].text.text == LINE .. RECENT and t[2].text.text == LINE .. RECENT, skin .. ": and its line")
	end
	find("priority")
	check(heads(P):find(NOTE, 1, true) ~= nil, skin .. ": its old search word, priority, still finds it")
	find("default section")   -- (by design since 2.0.0-beta10: the callout's steps: the step's name is "Default section"; "its default section" was typed here)
	check(heads(P):find(NOTE, 1, true) ~= nil or #shown(P, "steps") == 0, skin .. ": (a step's name alone is not a search word; default is one of the callout's)")
	find("default")
	check(heads(P):find(NOTE, 1, true) ~= nil, skin .. ": default finds it")
	find("split consumables")
	check(#shown(P, "steps") == 0 and not heads(P):find(NOTE, 1, true), skin .. ": a search for something else on the page does not bring the callout")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. The pieces by themselves: Panel:Note and Panel:Steps
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	P:ShowPage("icons"); M.runTimers()
	check(#shown(P, "note") == 0 and #shown(P, "notebox") == 0 and #shown(P, "steps") == 0, "(a page with no callout has none of its pieces)")
	local ran = 0
	P:Note("A Callout", function() ran = ran + 1; P:Text("One."); P:Text("Two.") end)
	P:Check("dimJunk", "After the Callout")
	local w, box = note(P, "A Callout"), shown(P, "notebox")[1]
	local t = {}
	for _, x in ipairs(shown(P, "text")) do if x.text.text == "One." or x.text.text == "Two." then t[#t + 1] = x end end
	check(ran == 1 and w and box and #t == 2 and left(t[1]) == 13 and left(t[2]) == 13, "a callout draws what it is given, once, 13 in")
	check(box:GetHeight() == (top(t[2]) + t[2]:GetHeight()) - top(w) + 6 and top(box) == top(w), "its box is as tall as its title and its rows, and a little under them: " .. box:GetHeight())
	local after = row(P, "check", "dimJunk")
	check(after and left(after) == 0 and top(after) >= top(box) + box:GetHeight(), "what follows it is outside its box, at the page's edge")
	check(P.NOTE_H == 30 and w:GetHeight() == 30, "its title row is 30 high")
	-- an empty callout draws no box
	P:Refresh(); M.runTimers()
	P:Note("Nothing in It", function() end)
	check(note(P, "Nothing in It") ~= nil and #shown(P, "notebox") == 0, "a callout given nothing has its title and no box")
	-- two on a page: two boxes, each its own
	P:Refresh(); M.runTimers()
	P:Note("First", function() P:Text("a") end); P:Note("Second", function() P:Text("b") end)
	check(#shown(P, "note") == 2 and #shown(P, "notebox") == 2 and top(note(P, "Second")) > top(shown(P, "notebox")[1]) + shown(P, "notebox")[1]:GetHeight() - 1, "two callouts are two boxes, one under the other")
	-- while searching: a heading named for it, graded as a heading is, by its name and by the search words it is given;
	-- its texts do not count. (The grading pass of a search, which draws nothing.)
	local function grade(phrase, head)
		P:ShowPage("icons"); M.runTimers()
		local ws = {}
		for x in phrase:gmatch("%S+") do ws[#ws + 1] = x end
		local before = #shown(P, "note")
		P.filter = { words = ws, phrase = phrase, measure = true, best = math.huge }
		P:Note("Harbor Notes", function() P:Text("Ships leave at dawn.") end, nil, head)
		local best = P.filter.best
		P.filter = nil
		return best, #shown(P, "note") - before
	end
	local best, drawnNotes = grade("harbor")
	check(best == 1 and drawnNotes == 0, "while searching, a callout is a heading of its name: found first by a name that starts with what was typed, and no callout is drawn")
	check(grade("notes") == 2 and grade("dawn") == math.huge, "found by a word further into its name; not by its text, as with any card's text")
	check(grade("tide", { noIcon = true, keywords = "tide moon" }) == 3 and grade("tide") == math.huge, "the search words it is given find it, and only when given")
	P:Refresh(); M.runTimers()
	-- a link to its name, or to a name it took over
	P.seek = "old harbor"; P.seekY = nil
	P:Text("above"); P:Note("Harbor Notes", function() P:Text("x") end, { "Old Harbor" })
	check(P.seekY ~= nil and P.seekY == top(note(P, "Harbor Notes")), "a link to a heading a callout took over lands on it")
	P.seek, P.seekY = nil, nil
	P:Refresh(); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
end
for _, skin in ipairs({ "modern", "classic" }) do
	-- the steps row
	local n, M, P = boot(skin)
	P:ShowPage("icons"); M.runTimers()
	P:Steps({ "One", "Two", "Three" })
	local w = shown(P, "steps")[1]
	local c = w.chips
	check(stepNames(w) == "One > Two > Three" and c[1].label.text == "One" and c[3].label.text == "Three", skin .. ": a step for each name, in order")
	-- (by design since 2.0.0-beta10: the steps' padding 7 and gap 12, so six fit one line: a step is its name and 7 either
	-- side, so its width is its text's and 14, and the next starts 12 after it. The padding was 8 and the gap 18.)
	check(P.STEP_H == 22 and P.STEP_PAD == 7 and P.STEP_GAP == 12 and c[1]:GetHeight() == 22 and c[1]:GetWidth() == 3 * 6 + 14 and c[3]:GetWidth() == 5 * 6 + 14, skin .. ": each as wide as its name and 7 either side, 22 high")
	check(c[1].points[1][4] == 2 and c[2].points[1][4] == 2 + c[1]:GetWidth() + 12 and c[3].points[1][4] == c[2].points[1][4] + c[2]:GetWidth() + 12 and c[1].points[1][5] == -4 and c[3].points[1][5] == -4,
		skin .. ": side by side on one line, 12 apart")
	local arrows = 0
	for i, a in ipairs(w.arrows) do if a:IsShown() then arrows = arrows + 1; if not (a.texture == "Interface\\AddOns\\BagSmith\\Media\\ui-chev-right.tga" and a.points[1][2] == c[i] and a.points[1][1] == "LEFT" and a.points[1][3] == "RIGHT") then arrows = -99 end end end
	check(arrows == 2 and #w.arrows == 2, skin .. ": an arrow after each step but the last, in the gap; none is made for the last")
	local lr, lg, lb = n.Skins:Color("line")
	local tr, tg, tb = n.Skins:Color("text")
	local mr, mg, mb = n.Skins:Color("muted")
	check(same(c[1].edge[1].color, lr, lg, lb, 0.9) and same(c[1].fill.color, tr, tg, tb, 0.07) and same(c[1].label.textColor, tr, tg, tb) and same(w.arrows[1].color, mr, mg, mb), skin .. ": a quiet outline, the name in the text color, the arrow quiet")
	check(c[1]:GetScript("OnClick") == nil and c[1]:GetObjectType() == "Frame" and w:GetHeight() == 30, skin .. ": a step is not a button; the row is 30 high")
	-- fewer steps on a row used again: the others and their arrows are put away
	P:Refresh(); M.runTimers()
	P:Steps({ "Only" })
	w = shown(P, "steps")[1]
	local live, liveArrows = 0, 0
	for _, x in ipairs(w.chips) do if x:IsShown() then live = live + 1 end end
	for _, a in ipairs(w.arrows) do if a:IsShown() then liveArrows = liveArrows + 1 end end
	check(live == 1 and liveArrows == 0 and stepNames(w) == "Only", skin .. ": a row used again for one step shows one step and no arrow")
	-- a narrow row: the steps go on to the next line, 28 below
	P:Refresh(); M.runTimers()
	local function narrow(times, fn) if times == 0 then return fn() end P:Indented(function() narrow(times - 1, fn) end) end
	narrow(24, function() P:Steps({ "Alpha", "Beta", "Gamma", "Delta" }) end)
	w = shown(P, "steps")[1]
	c = w.chips
	check(w:GetWidth() == 513 - 24 * 18 and c[1].points[1][5] == -4 and c[2].points[1][5] == -32 and c[2].points[1][4] == 2 and c[3].points[1][5] == -60 and c[4].points[1][5] == -88 and w:GetHeight() == 4 + 4 * 22 + 3 * 6 + 4,
		skin .. ": in a row too narrow for two, each step starts a line, 28 under the last: " .. w:GetHeight())
	P:Refresh(); M.runTimers()
	-- a row with room for two: two to a line, and the last line's steps start at the left again
	narrow(22, function() P:Steps({ "Alpha", "Beta", "Gamma", "Delta" }) end)
	w = shown(P, "steps")[1]
	c = w.chips
	-- (by design since 2.0.0-beta10: the steps' padding 7 and gap 12, so six fit one line: Alpha and Gamma are 44 wide
	-- where they were 46, and the second step of a line starts at 2 + 44 + 12 = 58 where it started at 2 + 46 + 18 = 66.
	-- Still two to a line: Gamma would end at 152 of the row's 117.)
	check(w:GetWidth() == 117 and c[1].points[1][4] == 2 and c[2].points[1][4] == 2 + 44 + 12 and c[2].points[1][5] == -4 and c[3].points[1][4] == 2 and c[3].points[1][5] == -32 and c[4].points[1][4] == 58 and c[4].points[1][5] == -32 and w:GetHeight() == 58,
		skin .. ": with room for two, two to a line: a step moves down only when it would pass the row's end")
	P:Refresh(); M.runTimers()
	-- a step wider than the row itself stays where it is: nothing is gained by an empty line above it
	narrow(24, function() P:Steps({ "A name longer than its row", "Beta" }) end)
	w = shown(P, "steps")[1]
	c = w.chips
	check(c[1]:GetWidth() > w:GetWidth() and c[1].points[1][4] == 2 and c[1].points[1][5] == -4 and c[2].points[1][5] == -32 and w:GetHeight() == 58,
		skin .. ": a step wider than its row stays on the first line, and the next starts the second")
	P:Refresh(); M.runTimers()
	-- not a searched row: it shows only with its whole card
	P.filter = { words = { "alpha" }, pageShown = true }
	P:Steps({ "Alpha", "Beta" })
	P.filter = nil
	check(#shown(P, "steps") == 0, skin .. ": a step's name does not find the row in a search")
	P.filter = { words = { "zzz" }, pageShown = true, cardAll = true }
	P:Steps({ "Alpha", "Beta" })
	P.filter = nil
	check(#shown(P, "steps") == 1, skin .. ": it shows with its whole card")
	P:Refresh(); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Pinned Sections: a folded card of its own, with picture cards
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("sections"); M.runTimers()
	local m = more(P, "Pinned Sections")
	local order = {}
	for _, x in ipairs(shown(P, "more")) do order[#order + 1] = x.title end
	-- (by design since 2.0.0-beta10: the order of More on Sections, and Reagent Bag Slot: Pinned Sections is the second
	-- card, just under Move, Pin and Hide Sections, which leads; it was the fourth, just above it. The order was "Keys &
	-- Reagent Bag|Consumables|Gear|Pinned Sections|Move, Pin and Hide Sections".)
	check(m and not m.open and m.summary == "Not highlighted" and table.concat(order, "|") == "Move, Pin and Hide Sections|Pinned Sections|Keys & Reagent Bag Slot|Consumables|Gear",
		skin .. ": Pinned Sections, folded, just under Move, Pin and Hide Sections: " .. table.concat(order, "|"))
	check(not keysShown(P).pinnedHighlight and not keysShown(P).pinnedHighlightAlpha, skin .. ": folded, its setting is not on the page")
	click(M, m)
	local r = row(P, "pick", "pinnedHighlight")
	-- (by design since 2.0.0-beta11: three rows' words: its help has a second sentence, how to pin a section; and
	-- sentence breaks: the row shows that sentence on a new line)
	check(more(P, "Pinned Sections").open and r and r.text.text == "Highlight Pinned Sections" and cardNames(r) == "Highlighted|Off*" and r.cards[1].value == true and r.cards[2].value == false
		and r.help:IsShown() and r.help.text == "A light background in your accent color behind each pinned section.\nPin a section by right-clicking it and selecting Pin Section.", skin .. ": it opens to Highlight Pinned Sections as two picture cards, with the help it had and how to pin a section: " .. cardNames(r))
	check(row(P, "check", "pinnedHighlight") == nil and not keysShown(P).pinnedHighlightAlpha and #shown(P, "step") == 0, skin .. ": no switch any more, and no opacity while it is off")
	check(r.cards[1].drawn == #P.PICTURES.pinnedHighlight[true]() and r.cards[2].drawn == #P.PICTURES.pinnedHighlight[false]() and r.cards[1].drawn == r.cards[2].drawn + 1, skin .. ": each card with its drawing")
	click(M, card(P, "pinnedHighlight", true))
	check(n.db.pinnedHighlight == true and cardNames(row(P, "pick", "pinnedHighlight")) == "Highlighted*|Off" and more(P, "Pinned Sections").summary == "Highlighted" and more(P, "Pinned Sections").open,
		skin .. ": pressing Highlighted saves true, the card's line follows, and it stays open")
	local st = row(P, "step", "pinnedHighlightAlpha")
	-- (by design since 2.0.0-beta10: the order of More on Sections, and Reagent Bag Slot: the card under Pinned Sections,
	-- which Highlight Opacity must stand above to be inside its own, is Keys & Reagent Bag Slot; it was Move, Pin and
	-- Hide Sections)
	check(st and st.text.text == "Highlight Opacity" and left(st) == 28 and top(st) > top(row(P, "pick", "pinnedHighlight")) and top(st) < top(more(P, "Keys & Reagent Bag Slot")), skin .. ": Highlight Opacity comes, indented under it, inside the card")
	click(M, st.plus)
	check(n.db.pinnedHighlightAlpha > 0 and row(P, "step", "pinnedHighlightAlpha") ~= nil, skin .. ": and steps as it did")
	click(M, card(P, "pinnedHighlight", false))
	check(n.db.pinnedHighlight == false and row(P, "step", "pinnedHighlightAlpha") == nil and more(P, "Pinned Sections").summary == "Not highlighted", skin .. ": pressing Off saves false and the opacity goes")
	-- it left the card it was buried in
	click(M, more(P, "Move, Pin and Hide Sections"))
	local k = keysShown(P)
	-- (by design since issue #35: the Sections card has three switches, All Tab Shows Combined under Open with Sections)
	check(more(P, "Move, Pin and Hide Sections").open and not k.pinnedHighlight and not k.pinnedHighlightAlpha and #shown(P, "check") == 3 and #shown(P, "list") == 1, skin .. ": Move, Pin and Hide Sections holds its list and no highlight setting")
	-- search and links
	P:ShowPage("look"); M.runTimers()
	P:SetQuery("highlight pinned sections"); M.runTimers()
	check(keysShown(P).pinnedHighlight == "pick" and heads(P) == "Pinned Sections" and titles(P) == "Results:|Sections", skin .. ": found by its name, under Pinned Sections: " .. heads(P))
	P:SetQuery("highlighted"); M.runTimers()
	check(keysShown(P).pinnedHighlight == "pick", skin .. ": and by a card's name")
	P:SetQuery(""); M.runTimers()
	local ok, y = P:Open("sections", "Pinned Sections")
	M.runTimers()
	check(ok and y and more(P, "Pinned Sections").open and y == top(more(P, "Pinned Sections")) and keysShown(P).pinnedHighlight == "pick", skin .. ": a link to Sections > Pinned Sections opens it")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- a saved profile, and the two drawings
	local n, M, P = boot("modern", { pinnedHighlight = true, pinnedHighlightAlpha = 0.2 })
	P:ShowPage("sections"); M.runTimers()
	check(more(P, "Pinned Sections").summary == "Highlighted", "a profile with the highlight on says Highlighted")
	click(M, more(P, "Pinned Sections"))
	check(cardNames(row(P, "pick", "pinnedHighlight")) == "Highlighted*|Off" and row(P, "step", "pinnedHighlightAlpha").value.text == "20", "and shows its opacity")
	-- a profile that has no word on it at all reads as off: one card is always the one in use
	n.db.pinnedHighlight = nil
	P:Refresh(); M.runTimers()
	check(n.db.pinnedHighlight == nil and more(P, "Pinned Sections").summary == "Not highlighted" and cardNames(row(P, "pick", "pinnedHighlight")) == "Highlighted|Off*" and not row(P, "step", "pinnedHighlightAlpha"),
		"a profile with no word on the highlight shows Off as the one in use: " .. tostring(cardNames(row(P, "pick", "pinnedHighlight"))))
	n.db.pinnedHighlight = true
	P:Refresh(); M.runTimers()
	local on, off = P.PICTURES.pinnedHighlight[true](), P.PICTURES.pinnedHighlight[false]()
	local function by(spec, tone) local t = {}; for _, r in ipairs(spec) do if r[5] == tone then t[#t + 1] = r end end; return t end
	local band = by(on, "accentfill")
	check(#on == #off + 1 and #band == 1 and #by(off, "accentfill") == 0, "Highlighted is Off's drawing with one more piece: the band")
	local sameRest, j = true, 0
	for _, r in ipairs(on) do
		if r[5] ~= "accentfill" then j = j + 1; for i = 1, 5 do if off[j] == nil or r[i] ~= off[j][i] then sameRest = false end end end
	end
	check(sameRest and j == #off, "every other piece is the same in both")
	local pin, bars = by(off, "accent"), by(off, "bar")
	check(#pin == 1 and pin[1][3] == 5 and pin[1][4] == 5 and #bars == 3 and #by(off, "block") == 27 and pin[1][1] < bars[1][1] and pin[1][2] <= bars[1][2] and bars[1][1] > bars[2][1],
		"a window of three sections, the first with a pin mark before its name")
	local b = band[1]
	local firstIcons = by(off, "block")[1]
	check(b[2] <= pin[1][2] and b[2] + b[4] >= firstIcons[2] + firstIcons[4] and b[2] + b[4] <= bars[2][2] and b[1] <= pin[1][1] and b[1] + b[3] >= 100, "the band lies behind the pinned section, name and items, and stops before the next")
	local at
	for i, r in ipairs(on) do if r[5] == "accentfill" then at = i end end
	check(at == 6, "it is drawn first after the window, so the name and items are over it")
	local inside = true
	for _, spec in ipairs({ on, off }) do for _, r in ipairs(spec) do if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120 or r[2] + r[4] > 56 or r[6] or r[7] then inside = false end end end
	local count = 0
	for _, values in pairs(P.PICTURES) do for _ in pairs(values) do count = count + 1 end end
	-- (by design since 2.0.0-beta16: forty-one with Tab Type's third, No Tabs; it was forty)
	-- (by design since 2.0.0-beta26: forty-two with Tab Type's fourth, Icons and Names; it was forty-one)
	-- (by design since 2.0.0-beta28: forty-four with Collapsible Tabs' two; it was forty-two)
	-- (by design since 2.0.0-beta31: forty-six with Hide Tabs in Travel Mode's two; it was forty-four)
	check(inside and count == 60, "both inside the 120 by 56 field, square and flat; sixty drawings in all")   -- (by design since 2.5.0-beta28: Wrap Around at the Edges' two and Wrap Around To's two, for Quick Setup's Gamepad Setup)   -- (by design since 2.3.0-beta1: forty-nine with Dim Junk Look's three, Sepia, Grayscale and Black and White; it was forty-six)   -- (by design since 2.3.0-beta2: Dim Junk as four cards: Dim Junk's Off, Sepia, Grayscale and Black and White in place of Dim Junk Look's three)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: fifty-four with their four, Off and On each)   -- (by design since 2.3.0-beta4: fifty-six with Unusable Items' two, Red Overlay and Off)
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. The view tags: List view on the Columns pages' titles, Icons view on two rows of Item Icons
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	local tagged, n4 = {}, 0
	for page, view in pairs(P.PAGE_VIEW) do tagged[#tagged + 1] = page .. "=" .. view; n4 = n4 + 1 end
	table.sort(tagged)
	check(table.concat(tagged, ",") == "bagcols=List view,bankcols=List view,columns=List view,globalcols=List view", skin .. ": four pages are tagged, all List view: " .. table.concat(tagged, ","))
	local mr, mg, mb = n.Skins:Color("muted")
	local seen, bare = {}, {}
	for _, b in ipairs(P.navButtons) do
		if b.page then
			P:ShowPage(b.page); M.runTimers()
			local t = shown(P, "pagetitle")[1]
			if tagOf(t) then seen[#seen + 1] = b.page .. "=" .. tagOf(t) else bare[#bare + 1] = b.page end
			if P.PAGE_VIEW[b.page] then
				local g = t.viewTag
				local ok = g.label.text == "List view" and same(g.label.textColor, mr, mg, mb) and same(g.edge[1].color, mr, mg, mb, 0.8) and g:GetHeight() == 16 and g:GetWidth() == #"List view" * 6 + 12
					and g.points[1][1] == "LEFT" and g.points[1][2] == t.text and g.points[1][3] == "LEFT" and g.points[1][4] == #t.text.text * 6 + 10 and g:GetScript("OnClick") == nil
				if not ok then seen[#seen] = seen[#seen] .. "!" end
			end
		end
	end
	table.sort(seen)
	check(table.concat(seen, ",") == "bagcols=List view,bankcols=List view,columns=List view,globalcols=List view", skin .. ": their titles wear a quiet outlined tag right after the name: " .. table.concat(seen, ","))
	check(#bare >= 20, skin .. ": and no other page's title has one, even opened right after a tagged page (" .. #bare .. " pages)")
	-- the opening lines name the view
	P:ShowPage("columns"); M.runTimers()
	-- (by design since 2.0.0-beta11: sentence breaks: each of the three opening lines runs past the page's width, so it
	-- breaks between two sentences: a line break where there was a space. Bag Columns' and Bank Columns' have three
	-- sentences and take two lines: the sentences that fit a line together share it.)
	-- (by design since 2.0.0-beta18: Columns holds List view's rows too, and its line says so: "How List view looks: its rows
	-- and its columns."; it said "The columns of List view.")
	check(texts(P)[1].text.text == "How List view looks: its rows and its columns.\nChoose and order each window's columns in Bag Columns and Bank Columns.", skin .. ": Columns' opening line: " .. texts(P)[1].text.text)
	P:ShowPage("bagcols"); M.runTimers()
	check(texts(P)[1].text.text == "Your bags window's columns in List view. Its Bank tab uses them too.\nCheck a column to show it. Item is always shown, but you can move it.", skin .. ": Bag Columns': " .. texts(P)[1].text.text)   -- (by design since 2.0.0-beta11: sentence breaks: after the first sentence)   -- (by design since 2.3.0-beta1: the plain-words pass, batch 7 #4 and #5)
	P:ShowPage("bankcols"); M.runTimers()
	check(texts(P)[1].text.text == "Your bank window's columns in List view. Check a column to show it.\nItem is always shown, but you can move it.", skin .. ": Bank Columns': " .. texts(P)[1].text.text)   -- (by design since 2.0.0-beta11: sentence breaks: after the second sentence)   -- (by design since 2.3.0-beta1: the plain-words pass, batch 7 #5)
	-- two rows of Item Icons
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	P:ShowPage("icons"); M.runTimers()
	-- (by design since 2.3.0-beta4: Item Level is on Corners & Marks, under Item Icons; each row is read on its page)
	local size = row(P, "step", "iconSize")
	check(size and size.text.text == "Icon Size" and tagOf(size) == "Icons view" and size.viewTag.label.text == "Icons view", skin .. ": Icon Size is named Icon Size, with an Icons view tag: " .. tostring(size and size.text.text))
	check(size.info and size.info:IsShown() and size.viewTag.points[1][2] == size.text and size.viewTag.points[1][4] == #"Icon Size" * 6 + 8 + 20, skin .. ": the tag after its (i)")
	local others = {}
	for _, pool in ipairs({ "check", "step" }) do for _, w in ipairs(shown(P, pool)) do if tagOf(w) and w.key ~= "iconSize" then others[#others + 1] = tostring(w.key) end end end
	P:ShowPage("iconcorners"); M.runTimers()
	local ilvl = row(P, "check", "iconItemLevel")
	check(ilvl and ilvl.text.text == "Item Level (ilvl)" and tagOf(ilvl) == "Icons view" and ilvl.viewTag.label.text == "Icons view" and ilvl.viewTag.points[1][4] == #"Item Level (ilvl)" * 6 + 8, skin .. ": Item Level (ilvl) has the tag right after its name")
	for _, pool in ipairs({ "check", "step" }) do for _, w in ipairs(shown(P, pool)) do if tagOf(w) and w.key ~= "iconItemLevel" then others[#others + 1] = tostring(w.key) end end end
	check(#others == 0, skin .. ": no other row of the two pages has one (" .. table.concat(others, ",") .. ")")
	-- no row anywhere else, with every card open, on rows used again after these two
	local elsewhere = {}
	for _, b in ipairs(P.navButtons) do
		if b.page and b.page ~= "icons" and b.page ~= "iconcorners" then
			P:ShowPage(b.page); M.runTimers()
			for _, pool in ipairs({ "check", "step" }) do for _, w in ipairs(shown(P, pool)) do if tagOf(w) then elsewhere[#elsewhere + 1] = b.page .. ":" .. tostring(w.key) end end end
		end
	end
	-- (by design since 2.0.0-beta18: three more rows wear the Icons view tag, each where it went: Show Empty Slots on Style,
	-- Full-Width Pinned on Sections, Full-Width Recent on Dynamic Sections; they were untagged on Style's Icons View Extras)
	table.sort(elsewhere)
	check(table.concat(elsewhere, ",") == "dynamic:splitViewRecentWide,look:emptySlots,sections:splitViewPinnedWide", skin .. ": and on other pages only the three that moved this beta: nine tags in all (" .. table.concat(elsewhere, ",") .. ")")
	P.moreOpen = {}
	-- search: the tag's words are the row's, and the old name still finds Icon Size
	P:ShowPage("general"); M.runTimers()
	local function find(q) P:SetQuery(q); M.runTimers(); return keysShown(P) end
	local k = find("icon size (icons view)")
	check(k.iconSize == "step" and row(P, "step", "iconSize").text.text == "Icon Size" and tagOf(row(P, "step", "iconSize")) == "Icons view", skin .. ": the old name, Icon Size (Icons View), still finds it, tag and all")
	k = find("icon size")
	check(k.iconSize == "step", skin .. ": and its new name")
	k = find("icons view")
	check(k.iconSize == "step" and k.iconItemLevel == "check", skin .. ": icons view finds both tagged rows")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the tag by itself
	local n, M, P = boot("modern")
	P:ShowPage("icons"); M.runTimers()
	P:Check("dimJunk", "A Row", "Its help.", { view = "List view" })
	local w = row(P, "check", "dimJunk")
	check(tagOf(w) == "List view" and w.viewTag.label.text == "List view", "a switch given a view wears its tag")
	P:Refresh(); M.runTimers()
	P:Check("dimJunk", "A Row", "Its help.")
	check(tagOf(row(P, "check", "dimJunk")) == nil, "the same row used again without one has none")
	P:Refresh(); M.runTimers()
	check(P.ViewTag({}, nil) == 0, "(no tag asked for and none there: nothing happens)")
	local function drawn(word, opts)
		P:ShowPage("general"); M.runTimers()
		P.filter = { words = { word }, pageShown = true }
		P:Check("dimJunk", "A Row", "Its help.", opts)
		P.filter = nil
		return row(P, "check", "dimJunk") ~= nil
	end
	check(drawn("list", { view = "List view" }) and not drawn("list") and not drawn("icons", { view = "List view" }), "a row is found by its tag's words, and only when it has the tag")
	check(drawn("fathom", { view = "List view", keywords = "fathom" }), "and still by its other search words")
	local function drawnStep(word, opts)
		P:ShowPage("general"); M.runTimers()
		P.filter = { words = { word }, pageShown = true }
		P:Step("iconSize", "A Number", 2, "%d", "Its help.", nil, opts)
		P.filter = nil
		local w = row(P, "step", "iconSize")
		return w ~= nil, w and tagOf(w)
	end
	local found, itsTag = drawnStep("list", { view = "List view" })
	check(found and itsTag == "List view" and not drawnStep("list") and not drawnStep("icons", { view = "List view" }) and drawnStep("help", { view = "List view" }),
		"a number row likewise: found by its tag's words, only when it has the tag, and still by its help")
	P:Refresh(); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Default section, and a Disenchant Helper that does not speak of winning
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	P:ShowPage("dynamic"); M.runTimers()
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	local GS = n.GearSets
	GS.Available = function() return true end
	P:Refresh(); M.runTimers()
	local recent, sets = row(P, "check", "recentSection"), row(P, "check", "gearSetSections")
	check(recent.info.lines[1] == "What you've picked up since logging in, newest first. The items stay in their default sections too, and Clear Recent empties the list.", "Recent Items' help says default sections: " .. tostring(recent.info.lines[1]))
	check(sets and sets.help.text == "When off, set items stay in their default sections and are still kept safe.", "Show Gear Sets as Sections' help too: " .. tostring(sets and sets.help.text))
	-- every file a player's words come from: no "usual section" left but the old What's New note
	local left, where = 0, {}
	for _, f in ipairs({ "Frames/SettingsPanel.lua", "Frames/ViewList.lua", "Frames/SectionEditor.lua", "Frames/View.lua", "Frames/SectionsUI.lua", "Core/Sections.lua", "Core/Disenchant.lua", "Core/MakeRoom.lua" }) do
		local src = slurp("BagSmith/" .. f)
		for line in src:gmatch("[^\n]+") do
			if not line:match("^%s*%-%-") then
				local code = line:gsub("%s%-%-.*$", "")
				if code:lower():find("usual section", 1, true) then left = left + 1; where[#where + 1] = f end
			end
		end
	end
	check(left == 0, "no line of the addon says usual section any more (" .. table.concat(where, ",") .. ")")
	local wn = slurp("BagSmith/Frames/WhatsNew.lua")
	check(select(2, wn:gsub("usual sections", "")) == 1, "(the 1.x What's New note keeps its word, as written then)")
	local readme = slurp("BagSmith/README.md")
	check(readme:find("(also kept in its default section)", 1, true) and not readme:lower():find("usual section", 1, true), "the README that ships with the addon says default section too")
	local vl, se = slurp("BagSmith/Frames/ViewList.lua"), slurp("BagSmith/Frames/SectionEditor.lua")
	check(vl:find("\"Recent items also appear in their default sections.\"", 1, true) and vl:find("They're also in their default sections; Clear Recent empties this list", 1, true), "Recent Items' two tooltips in the bags say default sections")
	-- (by design since 2.0.0-beta10: sheets are called tabs: the editor's second line says "On your other tabs"; it said "On your other sheets")
	check(se:find("Everywhere else, its items stay in their default section.\"", 1, true) and se:find("\"On your other tabs, these items stay in their default section.\"", 1, true), "and the section editor's two lines")
	-- the Disenchant Helper
	P:ShowPage("dehelper"); M.runTimers()
	local lev = row(P, "seg", "deLeveling")
	check(lev and lev.help.text == "While you're leveling, materials count at full value and disenchanting is suggested even when it's worth up to 10% less than selling. Automatic does this until your Enchanting reaches its current cap.",
		"Leveling Enchanting's help: disenchanting is suggested: " .. tostring(lev and lev.help.text))
	local de = dofile("tests/plainwords.lua")(slurp("BagSmith/Core/Disenchant.lua"))
	local winner = 0
	for line in de:gmatch("[^\n]+") do if not line:match("^%s*%-%-") and line:find("\"[^\"]*[Ww]inner[^\"]*\"") then winner = winner + 1 end end
	check(winner == 0 and select(2, de:gsub("\"Can't compare yet: a disenchant is still collecting its loot%.\"", "")) == 1 and select(2, de:gsub("\"Can't compare: part of the saved record couldn't be read%.\"", "")) == 1
		and de:find("\"Can't compare: %d of these had no auction price when you disenchanted it.\"", 1, true) and de:find("\"Can't compare: %d of these had no auction price when you disenchanted them.\"", 1, true),
		"the disenchant record's notes say Can't compare, and none names a winner")
	-- no page of Settings says that anything wins, with every card open
	local wins, pagesRead = {}, 0
	for _, b in ipairs(P.navButtons) do
		if b.page then
			P:ShowPage(b.page); M.runTimers()
			pagesRead = pagesRead + 1
			local all = {}
			for _, pool in ipairs({ "text", "check", "seg", "pick", "step" }) do
				for _, w in ipairs(shown(P, pool)) do
					all[#all + 1] = (w.text and w.text.text or "") .. " " .. (w.help and w.help.text or "") .. " " .. ((w.info and w.info.lines and table.concat(w.info.lines, " ")) or "")
				end
			end
			for _, w in ipairs(shown(P, "more")) do all[#all + 1] = tostring(w.title) .. " " .. tostring(w.summary) end
			local said = (" " .. table.concat(all, " "):lower() .. " ")
			if said:find("[^%a]wins?[^%a]") or said:find("winner", 1, true) then wins[#wins + 1] = b.page end
		end
	end
	check(pagesRead >= 24 and #wins == 0, "with every card open, no page of Settings says wins or winner (" .. table.concat(wins, ",") .. ")")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5b. Keybindings: how to set a key opens the page, and a search still shows it with the keys
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	local HOW = "Click Set Key and press a key. Shift, Ctrl and Alt combinations work, and Esc cancels. These are also in the game's Keybindings under BagSmith."
	P:ShowPage("keys"); M.runTimers()
	local t = texts(P)
	local cards = shown(P, "card")
	check(t[1].text.text == HOW and #cards == 1 and top(t[1]) < top(cards[1]) and #shown(P, "head") == 0, skin .. ": on its page the how-to is the opening line, above the card")
	local n1 = 0
	for _, w in ipairs(t) do if w.text.text == HOW then n1 = n1 + 1 end end
	check(n1 == 1, skin .. ": said once")
	-- in a search the keys' card has a heading, and the how-to is its first line (a search shows nothing that
	-- stands before a card)
	P:SetQuery("keybind"); M.runTimers()
	t = texts(P)
	local head, firstKey
	for _, h in ipairs(shown(P, "head")) do if h.text.text == "Keybindings" then head = h end end
	for _, b in ipairs(shown(P, "bind")) do if not firstKey or top(b) < top(firstKey) then firstKey = b end end
	local how, count = nil, 0
	for _, w in ipairs(t) do if w.text.text == HOW then how = w; count = count + 1 end end
	check(head and firstKey and how and count == 1 and top(head) < top(how) and top(how) < top(firstKey), skin .. ": searched for, it shows once: under the heading Keybindings and above the first key")
	local inCard = false
	for _, c in ipairs(shown(P, "card")) do if how and top(c) <= top(how) and top(how) < top(c) + c:GetHeight() then inCard = true end end
	check(inCard, skin .. ": inside the card")
	P:SetQuery(""); M.runTimers()
	t = texts(P)
	check(t[1].text.text == HOW and top(t[1]) < top(shown(P, "card")[1]), skin .. ": and back above the card when the search is cleared")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. Every page has its title; the changelog; the version
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	-- (by design since 2.3.0-beta4, Shweep, of the drawing: "what you shared originally was fine": Item Icons' At a Glance
	-- and Corners & Marks' Icon Corners and Marks are headings on the page, the two pages that have them)
	local HEADED = { icons = true, iconcorners = true }
	local bad, count = {}, 0
	for _, b in ipairs(P.navButtons) do
		if b.page then
			P:ShowPage(b.page); M.runTimers()
			count = count + 1
			local t = shown(P, "pagetitle")
			if not (#t == 1 and t[1].page == b.page and t[1].text.text == b.text.text and t[1].icon.texture == P.PAGE_ICON[b.page] and (#shown(P, "head") == 0 or HEADED[b.page])) then bad[#bad + 1] = b.page end
		end
	end
	check(count >= 24 and #bad == 0, skin .. ": every one of the " .. count .. " pages has one title, its name and icon, and no heading: the two Helpers too (" .. table.concat(bad, ",") .. ")")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 1.12.3 was published, 30 Nov: its section follows 2.0.0's; this read up to 1.12.2's heading, and before that 1.12.1's)   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- Calmer pages: every page shows what most players change, and the rest sits in folded More cards that say in a line what they hold. Click one to open it, and the one you had open folds away. Search still finds every setting.\n", 1, true),
		"New: calmer pages, on every page now")
	check(flat:find("\n- Callouts: explanations that aren't settings, like how an item finds its section, stand in a box of their own at the foot of the page.\n", 1, true), "New: callouts")
	check(flat:find("\n- A small \"List view\" or \"Icons view\" tag marks the pages and settings that apply to one view only.\n", 1, true), "New: the view tags")
	-- (by design since 2.0.0-beta18: the entry says Full-Width Pinned is there too, and where Full-Width Recent is)
	check(flat:find("\n- Highlight Pinned Sections has a folded card of its own on Sections, Pinned Sections, with a drawing of each choice. Full-Width Pinned is there too, and Full-Width Recent is with Recent Items' options on Dynamic Sections.\n", 1, true), "Changed: Pinned Sections")
	check(flat:find("\n- The section an item goes to when nothing else claims it is called its default section everywhere. It was also called its usual section.\n", 1, true), "Changed: default section")
	local entries, long = 0, false
	for _ in ("\n" .. top):gmatch("\n%- ") do entries = entries + 1 end
	for line in (top .. "\n"):gmatch("(.-)\n") do if #line > 120 then long = true end end
	-- (by design since 1.12.2 was published, 30 Nov: the fix for unsharing Custom Sections went out in 1.12.2 first,
	-- so it is listed there and no longer under 2.0.0; it was 22 entries here, three of them fixed. By design since
	-- 2.0.0-beta9: Quick Setup is one more under New, so 22 again: eleven new, nine changed, two fixed.)
	-- (by design since 2.0.0-beta10: the changelog's 2.0.0 section has two more under Changed, tabs for sheets and the
	-- Reagent Bag Slot, so 24: eleven new, eleven changed, two fixed)
	-- (by design since 2.0.0-beta12: one more under New, the game's bag sorting choices in BagSmith: 25, twelve new)
	-- (by design since 2.0.0-beta14: one more under Changed, menus showing what kind of choice a row is: 26, twelve changed)
	-- (by design since 2.0.0-beta16: one more under New, No Tabs, and one more under Fixed, Full-Width Pinned in All: 28, thirteen new, three fixed)
	-- (by design since 2.0.0-beta17: one more under New, the restart reminder: 29 entries, fourteen new. The section also
	-- opens with a Heads up list of three lines, Shweep: "the idea is a good idea to add to our 2.0 notes", which a count
	-- of every "- " line takes in: 32 lines)
	-- (by design since 2.0.0-beta18: two more under Changed, the Sections choice All called Combined and the icon buttons for
	-- Merge Stacks and List / Icons, and a fourth Heads up line, the rename: 31 entries, fourteen changed; 35 "- " lines)
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry selling only marked items after a marked sale,
	-- the beta23 re-audit's BS23-03: 32 entries, four fixed; 36 "- " lines)
	-- (by design since 2.0.0-beta26: a fifth Heads up line, the new look of tabs with names, Shweep: "the new tabs we have for icons, I want to use that with names"; 37 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: 36 entries, sixteen new, sixteen changed; 41 "- " lines)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time)
	check(entries == 46 and not long, "twenty-one new, sixteen changed, four fixed, under five Heads up lines; no long line (" .. entries .. ")")
	local toc = slurp("BagSmith/BagSmith.toc")
	local beta = tonumber(toc:match("## Version: 2%.0%.0%-beta(%d+)\n"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check((beta ~= nil and beta >= 8) or (beta == nil and toc:find("## Version: %d+%.%d+%.%d+\n") ~= nil) or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%.")) ~= nil, "the TOC says 2.0.0-beta8 or a later build")
end
