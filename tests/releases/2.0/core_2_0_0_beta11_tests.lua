-- ======== 2.0.0-beta11 (Shweep, 30 Nov, on his look at beta10 in the game) ========
-- What he said, and what this set holds to:
--   1. "when a line break is unappealing such as the word "size" here being orphaned, instead start second sentence
--      on a new line": a line that runs past its width breaks between its sentences, when that is no taller.
--   2. "we should explain how to pin a section when you see that in setup"; "a reminder that you can change the
--      thickness of icon frames would be helpful" (on the Item Icons step: "Yes"); "Opens to the" naming the Currency
--      Drawer ("Yes").
--   3. Quick Setup's first page ("simplify that to something more like Your bags have been opened so you can preview
--      your choices in this setup. - we can get rid of the already setup language, that's implied") and last page
--      ("something like "you can return to Quick Setup anytime from settings. "").
--   4. "reload interface should be a blue/silver link inside setup" / "skip step and back as well".
--   5. "also next build needs the What's New", in his words ("want these more like this... also tabs inside and
--      outside bottom is missing").
--   6. The NEW tags with it ("Yes"), Quick Setup's inside its button with the words centered ("yes centered is fine").
--   7. What Quick Setup keeps across a reload no longer says whether someone is new; the version.
--
-- (by design since 2.0.0-beta12) Rarity Frames' hint at Icon Frame Weight, part of 2 above, is gone again: seen in
-- the game, Shweep: "talking about the Frame weight here was a bad choice, it's really confusing. go back to what it
-- was before if anything was there or if nothing that is fine." The row has no line under it, as before beta11. And
-- the 2.0 card has a ninth bullet, for the bag sorting choices ("make sure What's New is updated to include this").

local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function fresh(greet)
	package.loaded.mock = nil
	local M = require("mock")
	M.greetNew = greet and true or nil
	local tex0 = M.tex
	M.tex = function() local t = tex0(); t.SetWidth = function(self, w) self.w = w end; return t end
	return M
end
-- o.version: what the addon believes it is (the mock's own is 0.1.0, under which nothing is NEW and no card is due)
local function boot(skin, profile, o)
	o = o or {}
	local M = fresh(o.greet)
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = o.cdb or { version = 1, firstSeen = {} }
	if o.saved == "none" then _G.BagSmithDB = nil
	else
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = o.seen or "1.12.2" }
		for k, v in pairs(o.db or {}) do _G.BagSmithDB[k] = v end
	end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	if o.version then n.version = o.version end
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	if o.version then n.version = o.version end
	return n, M, n.SettingsPanel, n.QuickSetup
end
local function click(M, b) b:GetScript("OnClick")(b); M.runTimers() end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function top(w) return -(w.points[1][5]) end
local function sorted(t) table.sort(t, function(a, b) return top(a) < top(b) end); return t end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function same(c, r, g, b, a) return c and math.abs(c[1] - r) < 1e-9 and math.abs(c[2] - g) < 1e-9 and math.abs(c[3] - b) < 1e-9 and (a == nil or math.abs((c[4] or 1) - a) < 1e-9) end
local function openAll(P) P.moreOpen = setmetatable({}, { __index = function() return true end }) end
local function rowOf(P, key) for _, pool in ipairs({ "pick", "seg", "check" }) do for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end end
local function lines(QS) local t = {}; for _, l in ipairs(QS.center.lines) do if l:IsShown() then t[#t + 1] = l end end; return t end
local function plain(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function tagOn(w) return w and w.newTag ~= nil and w.newTag:IsShown() end

------------------------------------------------------------------------
-- 1. A line that runs past its width breaks between its sentences
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	local B = P.SentenceBreaks
	local function six(s) return #s * 6 end   -- the mock's letters: 6 wide each
	-- the one his screenshot showed, at the width a row's help has
	local size = "Shrinks to fit your items, up to the max size under Size Limits. Dragging the corner sets the max size."
	check(B(size, 489, six) == "Shrinks to fit your items, up to the max size under Size Limits.\nDragging the corner sets the max size.", "Window Size's help: its second sentence starts a line of its own: " .. B(size, 489, six):gsub("\n", " // "))
	-- left as they are
	check(B(size, 700, six) == size, "a line that fits is left alone")
	check(B("One sentence that is a good deal longer than the width it has to fit in here.", 200, six) == "One sentence that is a good deal longer than the width it has to fit in here.", "a single sentence wraps as it did")
	check(B("First line.\nSecond sentence. Third one here.", 100, six) == "First line.\nSecond sentence. Third one here.", "a text with a line break of its own is left alone")
	-- (sentences that would each fit a line, so only the break already in it holds this back)
	check(B("Aaaa bbbb.|nCccc dddd. Eeee ffff gggg.", 150, six) == "Aaaa bbbb.|nCccc dddd. Eeee ffff gggg." and B("Aaaa bbbb.\nCccc dddd. Eeee ffff gggg.", 150, six) == "Aaaa bbbb.\nCccc dddd. Eeee ffff gggg.",
		"(the game's own line break, |n, too)")
	local long = "This first sentence is far too long to fit on one line of this width by itself. Short."
	check(B(long, 300, six) == long, "a sentence too long for one line: plain wrapping")
	-- three short sentences, two lines' worth of words: plain wrapping needs two lines, a sentence a line would take three
	local three = "Aaaa bbbb cccc dddd. Eeee ffff gggg hhhh. Iiii jjjj kkkk llll."
	check(B(three, 200, six) == three, "broken by sentence it would stand taller than plain wrapping: left alone")
	-- sentences share a line while they fit
	check(B("Aa bb. Cc dd. Ee ff gg hh ii jj kk ll mm nn.", 200, six) == "Aa bb. Cc dd.\nEe ff gg hh ii jj kk ll mm nn.", "two short sentences share a line, the third starts the next")
	-- what ends a sentence
	check(B("Is it wide enough for this? Then it breaks here. And so on.", 200, six) == "Is it wide enough for this?\nThen it breaks here. And so on.", "a question mark ends a sentence")
	check(B("Shortcuts like e.g. boe and il>20 stay. A saved tab keeps its search.", 300, six) == "Shortcuts like e.g. boe and il>20 stay.\nA saved tab keeps its search.", "a full stop inside a sentence (before a small letter) does not")
	-- (were "e.g." an end, the two halves of this first sentence would each fit and it would be broken after "e.g."; it
	-- is one sentence, too long for the line, so the text wraps as it did)
	local eg = "Aaaa bbbb cccc e.g. dddd eeee ffff gggg. Hhhh iiii."
	check(B(eg, 200, six) == eg, "a sentence is never broken at a full stop inside it")
	check(B("On top of Scale in Style it adds more. 100% matches the main window size.", 300, six) == "On top of Scale in Style it adds more.\n100% matches the main window size.", "a sentence may start with a figure")
	check(B("It says so in plain words here. \"Quoted\" starts the next one off.", 300, six) == "It says so in plain words here.\n\"Quoted\" starts the next one off.", "or with a quote")
	check(B(nil, 100, six) == nil and B("", 100, six) == "" and B(size, 0, six) == size and B(size, -5, six) == size, "nothing to break, or no width to break it for: nothing happens")
	-- the measure is the caller's: at the game's narrower letters the same line may fit, and is left alone
	check(B(size, 489, function(s) return #s * 4.6 end) == size, "(measured narrower, the same line fits and is not broken)")
	check((n.errors or 0) == 0, "no errors")
end
for _, skin in ipairs({ "modern", "classic" }) do
	-- in Settings and in Quick Setup alike: the same row, the same break
	local n, M, P, QS = boot(skin, { sizeMode = "auto" })
	P:Show(); M.runTimers()
	openAll(P)
	P:ShowPage("window"); M.runTimers()
	-- (by design since 2.0.0-beta18: the card that holds the max size is Width & Height; it was Size Limits)
	local want = "Shrinks to fit your items, up to the max size under Width & Height.\nDragging the corner sets the max size."
	local r = rowOf(P, "sizeMode")
	check(r and r.help.text == want, skin .. ": Settings > Windows: Window Size's help breaks between its sentences: " .. tostring(r and r.help.text):gsub("\n", " // "))
	local h = r.help
	check(h.bsPlain == "Shrinks to fit your items, up to the max size under Width & Height. Dragging the corner sets the max size." and h.bsBroken == want, skin .. ": (the line remembers its own words, for the next time it is laid out)")
	-- laid out again at another width, it is measured from its own words, not from the broken text
	local tall = P.WrapText(h, 489)
	check(h.text == want and tall == 28, skin .. ": laid out again at the same width: the same two lines (" .. tostring(tall) .. ")")
	P.WrapText(h, 900)
	check(h.text == "Shrinks to fit your items, up to the max size under Width & Height. Dragging the corner sets the max size." and h.bsPlain == h.text and h.bsBroken == nil, skin .. ": at a width it fits, it is one line again, in its own words")
	P.WrapText(h, 489)
	check(h.text == want, skin .. ": and broken again at the narrower one")
	-- Scalable's help is two short sentences that fit: untouched
	n:Set("sizeMode", "fixed"); M.runTimers()
	check(rowOf(P, "sizeMode").help.text == "Stays the size you set. Drag the corner to resize it.", skin .. ": a help line that fits is as it was")
	n:Set("sizeMode", "auto"); M.runTimers()
	P.moreOpen = {}
	click(M, P.frame.quick)
	QS:Go(3); M.runTimers()
	check(rowOf(P, "sizeMode").help.text == want, skin .. ": Quick Setup's Windows step shows it the same")
	-- its centered lines wrap by the same rule
	QS:Go(0); M.runTimers()
	local t = lines(QS)
	check(#t == 2 and t[2].text == "Your bags have been opened so you can preview your choices." and t[2].h == 14, skin .. ": the first page's second line is one line")
	local was = QS.WELCOME.lines[2]
	QS.WELCOME.lines[2] = "Aaaa bbbb cccc dddd eeee ffff gggg hhhh iiii jjjj kkkk llll mmmm. Nnnn oooo pppp qqqq rrrr ssss."
	QS:Go(0); M.runTimers()
	t = lines(QS)
	check(t[2].text == "Aaaa bbbb cccc dddd eeee ffff gggg hhhh iiii jjjj kkkk llll mmmm.\nNnnn oooo pppp qqqq rrrr ssss." and t[2].h == 28, skin .. ": (were it two sentences past its width, the page would break it between them)")
	QS.WELCOME.lines[2] = was
	QS:Go(0); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. Three rows' words
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P, QS = boot(skin)
	P:Show(); M.runTimers()
	openAll(P)
	local PIN = "A light background in your accent color behind each pinned section.\nPin a section by right-clicking it and selecting Pin Section."
	-- Settings
	P:ShowPage("sections"); M.runTimers()
	local pin = rowOf(P, "pinnedHighlight")
	check(pin and pin.help.text == PIN, skin .. ": Settings > Sections > Pinned Sections says how to pin a section, on a line of its own: " .. tostring(pin and pin.help.text):gsub("\n", " // "))
	check(P.ROWS.pinnedHighlight.help == "A light background in your accent color behind each pinned section. Pin a section by right-clicking it and selecting Pin Section.", skin .. ": (as written: two sentences)")
	P:ShowPage("icons"); M.runTimers()
	local frames = rowOf(P, "border")
	-- (by design since 2.0.0-beta12: the hint is taken out; no line under Rarity Frames, as before beta11)
	check(frames and not frames.help:IsShown() and frames.help.text == "" and P.ROWS.border.help == nil and rowOf(P, "borderWeight") ~= nil, skin .. ": Settings > Item Icons: Rarity Frames has no line under it")
	P:ShowPage("window"); M.runTimers()
	local side = rowOf(P, "side")
	check(side and side.text.text == "Currency Drawer Opens to the" and more(P, "Currency Drawer") ~= nil and more(P, "Currency Drawer").summary == "Opens to the left", skin .. ": Settings > Windows > Currency Drawer: the row names the drawer")
	-- the menu really says Pin Section
	check(slurp("BagSmith/Frames/SectionsUI.lua"):find('pinned and "Unpin Section" or "Pin Section"', 1, true) ~= nil, skin .. ": (a section's menu has Pin Section, as the line says)")
	-- Quick Setup: the same rows
	P.moreOpen = {}
	click(M, P.frame.quick)
	QS:Go(3); M.runTimers()
	check(rowOf(P, "side").text.text == "Currency Drawer Opens to the", skin .. ": the Windows step: Currency Drawer Opens to the")
	QS:Go(7); M.runTimers()   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Item Icons is the sixth, after Auto Size)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	-- (by design since 2.0.0-beta12: no hint here either; it is the same row)
	-- (by design since 2.0.0-beta31: a tenth step, Collapsible, after Position, so Finishing Touches is the ninth)
	check(not rowOf(P, "border").help:IsShown() and rowOf(P, "questFrame") ~= nil and QS.col.rows[6].name.text == "Pinned Sections", skin .. ": the Item Icons step: Rarity Frames with no line under it")   -- (by design since 2.3.0-beta5: no Finishing Touches; Highlight Pinned Sections has a step of its own under Sections, the sixth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Finishing Touches is the tenth)
	QS:Go(6); M.runTimers()   -- (by design since 2.3.0-beta5: Pinned Sections, the sixth, holds what Finishing Touches did of it)
	check(rowOf(P, "pinnedHighlight").help.text == PIN, skin .. ": the Pinned Sections step: how to pin a section")
	-- every step still fits the window
	local room = 520 - (skin == "classic" and 66 or 50) - 46
	local tallest = 0
	for i = 1, #QS.STEPS do QS:Go(i); M.runTimers(); tallest = math.max(tallest, P.frame.child:GetHeight()) end
	check(tallest <= room and QS.WIN_H == 520, skin .. ": with the two lines added every step still fits (the tallest " .. tallest .. " of " .. room .. ")")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Quick Setup's first and last page
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	-- someone who has used BagSmith before, and someone new: the same first page
	for _, who in ipairs({ "used before", "new" }) do
		local n, M, P, QS = boot(skin, nil, who == "new" and { saved = "none" } or nil)
		P:Show(); M.runTimers(); click(M, P.frame.quick)
		local t = lines(QS)
		local S = skin .. ", " .. who .. ": "
		check(QS.new == (who == "new") and QS.center.ask.text == "Welcome to BagSmith" and #t == 2 and t[1].text == "Let's set up your bags." and t[2].text == "Your bags have been opened so you can preview your choices.",
			S .. "the first page: Let's set up your bags. / Your bags have been opened so you can preview your choices.")
		check(n.Window.main:IsShown(), S .. "(and the bags are open, as it says)")
		QS:Go(99); M.runTimers()
		t = lines(QS)
		check(QS.center.ask.text == "You're all set" and #t == 1 and t[1].text == "You can return to Quick Setup anytime from Settings.", S .. "the last page: You can return to Quick Setup anytime from Settings.")
		check((n.errors or 0) == 0, S .. "no errors")
	end
end
do
	local n, M, P, QS = boot("modern")
	check(QS.WELCOME.again == nil and #QS.WELCOME.lines == 2, "there is no line for someone who has used BagSmith before")
	local said = { QS.WELCOME.ask, QS.WELCOME.lines[1], QS.WELCOME.lines[2], QS.DONE.ask, QS.DONE.line }
	local all = table.concat(said, " | ")
	check(not all:find("Already set up", 1, true) and not all:find("top of its list", 1, true) and not all:find("Everything else is in Settings", 1, true) and not all:find("beside this window", 1, true), "none of the lines he asked to drop is left: " .. all)
end

------------------------------------------------------------------------
-- 4. Inside Quick Setup, the lesser things to press are links
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P, QS = boot(skin)
	local reloaded = 0
	local realReload = _G.ReloadUI
	_G.ReloadUI = function() reloaded = reloaded + 1 end
	P:Show(); M.runTimers()
	local f = P.frame
	local lc = P.NEW_COLOR
	-- in Settings, Reload Interface beside the Skin choice is the button it was
	P:ShowPage("look"); M.runTimers()
	local r = rowOf(P, "skin")
	check(r.extraBtn and r.extraBtn:IsShown() and r.extraBtn.label.text == "Reload Interface" and r.extraBtn.SetClassic ~= nil and not (r.extraLink and r.extraLink:IsShown()), skin .. ": Settings > Style: Reload Interface is a button")
	click(M, r.extraBtn)
	check(reloaded == 1, skin .. ": and reloads")
	-- in Quick Setup it is a link, in the first page's blue
	click(M, f.quick); click(M, QS.center.go)
	r = rowOf(P, "skin")
	local l = r.extraLink
	check(QS.step == 1 and l and l:IsShown() and l.isLink and l.label.text == "Reload Interface" and not r.extraBtn:IsShown() and l.SetClassic == nil, skin .. ": Quick Setup's Skin step: Reload Interface is a link")
	check(same(l.label.textColor, lc[1], lc[2], lc[3]) and not l.line:IsShown() and l.label.fontObject == "GameFontNormal", skin .. ": in the soft blue of BagSmith's links, in the game's bold font")
	l:GetScript("OnEnter")(l)
	check(same(l.label.textColor, 0.82, 0.92, 1) and l.line:IsShown(), skin .. ": brighter and underlined under the pointer")
	l:GetScript("OnLeave")(l)
	-- at the right end of the help's line, where the button stood, as wide as its words
	check(l.points[1][1] == "TOPRIGHT" and l.points[1][2] == r and l.points[1][4] == 0 and l:GetWidth() == #"Reload Interface" * 6 + 4 and r.help.width == 489 - (l:GetWidth() + 10), skin .. ": at the right end of the help's line, the help stopping short of it")
	click(M, l)
	check(reloaded == 2, skin .. ": a click reloads the interface")
	-- in combat it says so and does not reload, as the button does
	M.combat = true
	local said = #M.log
	click(M, l)
	check(reloaded == 2 and #M.log == said + 1 and tostring(M.log[#M.log]):find("You can reload the interface once combat ends.", 1, true) ~= nil, skin .. ": in combat it says to wait, and does not reload")
	M.combat = false
	-- the same row drawn for Settings again: the button, not the link
	P:ShowPage("look"); M.runTimers()
	r = rowOf(P, "skin")
	check(P.wizard == nil and r.extraBtn:IsShown() and not (r.extraLink and r.extraLink:IsShown()), skin .. ": back in Settings it is the button again")
	-- a row with no such button shows neither
	click(M, f.quick); QS:Go(2); M.runTimers()
	local v = rowOf(P, "view")
	check(not (v.extraBtn and v.extraBtn:IsShown()) and not (v.extraLink and v.extraLink:IsShown()), skin .. ": (a row without one shows neither, though it may be the widget Skin was drawn on)")
	-- the footer on a step: Back | Skip Step as links, Next the one button
	local B = QS.buttons
	check(B.back:IsShown() and B.skip:IsShown() and B.next:IsShown() and B.back.isLink and B.skip.isLink and not B.next.isLink and B.next.primary == true and B.back.SetClassic == nil and B.skip.SetClassic == nil,
		skin .. ": on a step Back and Skip Step are links and Next is the one button")
	check(B.back.label.text == "Back" and B.skip.label.text == "Skip Step" and B.next.label.text == "Next" and QS.sep:IsShown() and QS.sep.text == "|", skin .. ": Back | Skip Step, then Next")
	check(B.next.points[1][1] == "RIGHT" and B.next.points[1][2] == f.foot and B.skip.points[1][1] == "RIGHT" and B.skip.points[1][2] == B.next and B.skip.points[1][4] == -16
		and QS.sep.points[1][2] == B.skip and QS.sep.points[1][4] == -10 and B.back.points[1][2] == QS.sep and B.back.points[1][4] == -10, skin .. ": from the right: Next, 16, Skip Step, 10, the divider, 10, Back")
	check(B.back:GetWidth() == #"Back" * 6 + 4 and B.skip:GetWidth() == #"Skip Step" * 6 + 4, skin .. ": each link as wide as its words")
	check(same(B.back.label.textColor, lc[1], lc[2], lc[3]) and same(B.skip.label.textColor, lc[1], lc[2], lc[3]), skin .. ": in the links' blue")
	local mr, mg, mb = n.Skins:Color("muted")
	check(same(QS.sep.textColor, mr, mg, mb), skin .. ": the divider quiet")
	check(B.skip.tip == "Leaves this step as it is and goes to the next." and B.back.tip == nil, skin .. ": Skip Step still says what it does when pointed at")
	-- they do what the buttons did
	click(M, B.skip)
	check(QS.step == 3 and not QS.picked[2], skin .. ": Skip Step goes on and leaves the step unmarked")
	click(M, B.back)
	check(QS.step == 2, skin .. ": Back goes back")
	click(M, B.next)
	check(QS.step == 3 and QS.picked[2] == true, skin .. ": Next goes on and marks it")
	-- the skin changed under it: the links are the same in both, Next keeps standing out
	local other = skin == "modern" and "classic" or "modern"
	n:Set("skin", other); M.runTimers()
	check(B.back.isLink and B.back:IsShown() and same(B.back.label.textColor, lc[1], lc[2], lc[3]) and B.back.classicOn == nil and B.next.primary == true, skin .. " to " .. other .. ": the links are as they were")
	n:Set("skin", skin); M.runTimers()
	-- the first page: nothing in the footer; the last: Back alone, a link
	QS:Go(0); M.runTimers()
	check(not B.back:IsShown() and not B.skip:IsShown() and not B.next:IsShown() and not QS.sep:IsShown(), skin .. ": the first page's footer is empty")
	QS:Go(99); M.runTimers()
	check(B.back:IsShown() and B.back.isLink and not B.skip:IsShown() and not B.next:IsShown() and not QS.sep:IsShown() and B.back.points[1][1] == "RIGHT" and B.back.points[1][2] == f.foot and B.back.points[1][4] == -4,
		skin .. ": the last page: Back alone at the footer's right, a link")
	click(M, B.back)
	check(QS.step == #QS.STEPS, skin .. ": and it goes back to the last step")
	-- Settings again: nothing of the footer's is left showing
	P:Show(); M.runTimers()
	check(P.wizard == nil and not B.back:IsShown() and not B.skip:IsShown() and not B.next:IsShown() and not QS.sep:IsShown(), skin .. ": in Settings again none of them shows")
	_G.ReloadUI = realReload
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. The 2.0 What's New card, in his words
------------------------------------------------------------------------
do
	local n, M = boot("modern", nil, { version = "2.0.0-beta11", seen = "1.12.2" })
	local WN = n.WhatsNew
	local e, at = (function() for i, x in ipairs(WN.ENTRIES) do if x.v == "2.0.0" then return x, i end end return { items = {} }, 0 end)()   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.0 card found by its version, not its place)
	-- (by design since 2.0.0-beta12: nine, with the bag sorting choices seventh)
	-- (by design since 2.0.0-beta28: ten, with Collapsible Tabs after the tabs' others; it was nine)
	-- (by design since 2.0.0-beta31: eleven, with TradeSkillMaster Prices last; it was ten)
	-- (by design since 2.0.0-beta32, Shweep: "can we somewhat condense the what's new verbage on tabs especially about
	-- sides and inside and outside": ten, Tabs on the Left or Right and Tabs Outside or Inside the Window one bullet)
	check(e.v == "2.0.0" and e.heading == "BagSmith 2.0" and #e.items == 10, "the 2.0 card leads What's New, ten bullets")
	local WANT = {
		"A New Look for Settings: enjoy a redesigned and improved settings experience.",
		-- (by design since 2.0.0-beta16, Shweep: "\"anytime\" not \"any time\"", and "yes fix \"anytime\" everywhere")
		"Quick Setup: onboarding is now here for both new and existing BagSmith users. Open it anytime from the top of Settings.",
		"Graphical Selections: choices that change how things look, like Skin and Window Size, show a small example of each option.",
		-- (by design since 2.0.0-beta18: Tab Type is on Settings > Tabs; and bullet 7 names the Sections switch)
		-- (by design since 2.0.0-beta26: Icons and Names; names on a side; Tab Placement, for every side)
		"Icons on Your Tabs: set Tab Type to Icons, or Icons and Names, in Settings > Tabs. Right-click any tab to choose its icon.",
		-- (by design since 2.0.0-beta32, Shweep: "can we somewhat condense the what's new verbage on tabs especially about
		-- sides and inside and outside": one bullet for where the tabs stand, for "Tabs on the Left or Right: Tab Position
		-- moves your tabs to the window's left or right edge, with names, icons or both." and the one below it; and
		-- Collapsible Tabs in fewer words)
		"Tabs Where You Want Them: along the bottom or on either side, outside the window or inside it.",
		-- (by design since 2.0.0-beta16, Shweep: "also can we rename \"Along the bottom\"": the row is Bottom Tab Placement) ("puts them", where "places them" would have followed "Placement")
		-- (by design since 2.0.0-beta28, Shweep: "I like the one setting idea": Tab Placement on every edge, and a bullet
		-- of its own for Collapsible Tabs and Hide Tabs in Travel Mode)
		-- (it was "Tabs Outside or Inside the Window: Tab Placement puts your tabs outside the window or inside it, along the
		-- bottom or on either side.", now in the bullet above)
		-- (by design since 2.0.0-beta31, Shweep: "prefer collapsible from folding": the handle collapses them)
		"Collapsible Tabs: a handle collapses tabs outside the window. Hide Tabs in Travel Mode gives your items more room while you travel.",
		-- (by design since 2.0.0-beta14, Shweep: "the What's New doesn't say you can right click bag icons also for Bag
		-- Assignment"; of the two wordings offered he took the first, all three ways to reach it)
		"Choose What Goes in Each Bag: assign a bag to equipment, consumables and more, or have Cleanup and Sell Junk leave it alone, just like the game's own bags. Right-click the Clean Up button, a bag window's icon or a bag's section (Sections: By Bag) to set it.",
		"New Uniform Naming: sheets are now simply called tabs, borders are universally called frames, and the reagent bag is the Reagent Bag Slot.",
		"Loot Helper and Disenchant Helper Have Their Own Pages: find them under Helpers in Settings.",
		-- (by design since 2.0.0-beta31: the 2.1.0 list folded into 2.0, TradeSkillMaster as a price source)
		"TradeSkillMaster Prices: BagSmith can take auction prices from TradeSkillMaster too. Pick it in Settings > Addon Sources.",
	}
	for i, want in ipairs(WANT) do
		check(plain(e.items[i]) == want, "bullet " .. i .. ", word for word: " .. plain(e.items[i]))
	end
	local lead, dash = true, false
	for _, item in ipairs(e.items) do
		if not item:find("^|cfffac775[^|]+:|r ") then lead = false end
		if item:find("\226\128\148") or item:find("\226\128\147") then dash = true end
	end
	check(lead and not dash, "each bullet leads with its name in the accent; no dashes")
	-- the one that names a place in Settings is a link to it
	local linked = WN.Linkify(e.items[4])
	check(linked ~= e.items[4] and linked:find("bagsmith:settings:sheets", 1, true) ~= nil and linked:find("Tabs", 1, true) ~= nil, "Settings > Tabs in the fourth is a link to the Tabs page (by design since 2.0.0-beta18: was Style > Tabs): " .. plain(linked))
	local okLink = WN.OnLink("bagsmith:settings:sheets:"); M.runTimers()
	check(okLink and n.SettingsPanel.page == "sheets" and rowOf(n.SettingsPanel, "tabStyle") ~= nil, "which opens the Tabs page, where Tab Type is")
	n.SettingsPanel:Hide(); M.runTimers()
	-- 1.12.1's and 1.12's are under it, as they were
	check((WN.ENTRIES[at + 1] or {}).v == "1.12.1" and #WN.ENTRIES[at + 1].items == 2 and (WN.ENTRIES[at + 2] or {}).v == "1.12.0" and #WN.ENTRIES[at + 2].items == 4, "1.12.1's and 1.12's cards are under it, as they were")   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the two cards right under 2.0's, wherever it now stands)
	-- someone updating from 1.12.2 has it waiting, and it leads the card when it opens
	check(WN:Pending() and WN:UnseenReleases()[1].v == "2.0.0" and WN:Latest()[1].v == "2.0.0", "someone updating from 1.12.2 has the 2.0 card waiting")
	WN:ShowLatest(); M.runTimers()
	local card = _G.BagSmithWhatsNew
	local texts = {}
	for _, l in ipairs(card and card.lines or {}) do if l:IsShown() and l.text then texts[#texts + 1] = plain(l.text) end end
	local all = table.concat(texts, " || ")
	check(card and card:IsShown() and all:find("A New Look for Settings:", 1, true) ~= nil and all:find("Loot Helper and Disenchant Helper Have Their Own Pages:", 1, true) ~= nil, "the card opens on it: " .. all:sub(1, 120))
	-- once seen it does not open by itself again
	local n2 = boot("modern", nil, { version = "2.0.0-beta11", seen = "2.0.0" })
	check(not n2.WhatsNew:Pending(), "once seen, it does not open again")
	-- a first install has nothing waiting
	local n3 = boot("modern", nil, { version = "2.0.0-beta11", saved = "none" })
	check(not n3.WhatsNew:Pending(), "a first install has no card waiting")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0 and (n3.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. The NEW tags of 2.0
------------------------------------------------------------------------
-- (by design since 2.1.0-beta1: the shipped NEW list is 2.1's now; 2.0's, as it last shipped, for this section's checks of how
-- 2.0's tags were drawn, as 1.11's sets do for 1.11's)
local function NEW20() return { release = "2.0", pages = {}, heads = { ["sheets/Placement, Collapsing & Hiding"] = "sheets" },
	keys = { tabStyle = "sheets", tabPosition = "sheets", tabBottom = "sheets" }, buttons = { ["Quick Setup"] = "quicksetup" }, added = {} } end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P, QS = boot(skin, nil, { version = "2.0.0-beta11" })
	P.NEW = NEW20()   -- (by design since 2.1.0-beta1, above)
	local N = P.NEW
	local function count(t) local c = 0; for _ in pairs(t) do c = c + 1 end; return c end
	-- (by design since 2.0.0-beta18, Shweep: the tab rows "to the primary setting page for Tabs and put it at top of that page as
	-- the primary settings": the three rows and their NEW tags are on the Tabs page, on its plain card, so no folded card is
	-- named in the list; it named Style's Tabs card. Below, the Tabs page wears what Style wore.)
	-- (by design since 2.0.0-beta32, his Option A: Tab Placement is in the Tabs page's folded Placement and Collapsing,
	-- which is listed under heads so that, folded, it wears NEW for the new setting it holds, as a folded More card does)
	-- (by design since 2.0.0-beta39, Shweep: "update Placement and Collapsing to Placement, Collapsing & Hiding")
	check(N.release == "2.0" and count(N.pages) == 0 and count(N.heads) == 1 and N.heads["sheets/Placement, Collapsing & Hiding"] == "sheets" and count(N.keys) == 3 and N.keys.tabStyle == "sheets" and N.keys.tabPosition == "sheets" and N.keys.tabBottom == "sheets"
		and count(N.buttons) == 1 and N.buttons["Quick Setup"] == "quicksetup" and P.NEW_QUICK == "quicksetup" and count(N.added) == 0,
		skin .. ": 2.0's list: Tab Type, Tab Position and Bottom Tab Placement on the Tabs page, and Quick Setup")
	P:Show(); M.runTimers()
	local f = P.frame
	local q = f.quick
	-- Quick Setup: inside the button at its right end, the words in its middle
	local tw = P.NewTagWidth(q.newTag)
	check(tagOn(q) and q.newTag.points[1][1] == "LEFT" and q.newTag.points[1][2] == q and q.newTag.points[1][4] == 160 - tw - 6 and q:GetWidth() == 160, skin .. ": Quick Setup wears NEW inside its button, 6 from the right edge (at " .. tostring(q.newTag.points[1][4]) .. ")")
	check(q.label.points[1][1] == "CENTER" and #q.label.points == 1 and q.label.text == "Quick Setup", skin .. ": its words stay in the middle")
	-- room between the words and the tag
	local wordsEnd = 160 / 2 + (#"Quick Setup" * 6) / 2
	check(q.newTag.points[1][4] - wordsEnd >= 10, skin .. ": with room between them (" .. (q.newTag.points[1][4] - wordsEnd) .. ")")
	-- the page list: Tabs, and no other page
	local tagged = {}
	for _, b in ipairs(P.navButtons) do if tagOn(b) then tagged[#tagged + 1] = b.page .. "@" .. tostring(b.newTag.points[1][4]) end end
	check(table.concat(tagged, ",") == "sheets@" .. (160 - tw), skin .. ": in the list Tabs wears one, at the row's right edge, and no other page: " .. table.concat(tagged, ","))
	-- Style: no card of its wears one
	P.page = "general"   -- (not Tabs yet)
	P:ShowPage("general"); M.runTimers()
	P.moreOpen = {}
	P:ShowPage("look"); M.runTimers()
	local tagsOn = {}
	for _, m in ipairs(shown(P, "more")) do if tagOn(m) then tagsOn[#tagsOn + 1] = m.title end end
	check(#tagsOn == 0 and more(P, "Tabs") == nil, skin .. ": on Style no card wears one: " .. table.concat(tagsOn, ","))
	-- the Tabs page: its three tab rows wear theirs, Tabs Remember Their View does not
	P:ShowPage("sheets"); M.runTimers()
	local keys = {}
	for _, pool in ipairs({ "pick", "seg", "check" }) do for _, w in ipairs(shown(P, pool)) do if tagOn(w) then keys[#keys + 1] = w.key end end end
	table.sort(keys)
	-- (by design since 2.0.0-beta32, his Option A: folded, Tab Placement is out of sight and the folded Placement and
	-- Collapsing wears NEW in its place; opened, Tab Placement wears its own)
	local fd = shown(P, "fold")[1]
	check(table.concat(keys, ",") == "tabPosition,tabStyle" and fd and tagOn(fd) and not tagOn(rowOf(P, "sheetViews")), skin .. ": on the Tabs page, Tab Type and Tab Position wear NEW, and the folded Placement and Collapsing for Tab Placement: " .. table.concat(keys, ","))
	fd:GetScript("OnClick")(fd); M.runTimers()
	check(tagOn(rowOf(P, "tabBottom")), skin .. ": opened, Tab Placement wears its own")
	fd = shown(P, "fold")[1]; fd:GetScript("OnClick")(fd); M.runTimers()
	-- searching "new" finds them all release long
	P:SetQuery("new"); M.runTimers()
	local found = {}
	for _, w in ipairs(shown(P, "pick")) do found[w.key] = true end
	check(found.tabStyle and found.tabPosition and found.tabBottom, skin .. ": searching Settings for \"new\" finds the three")
	P:SetQuery(""); M.runTimers()
	-- seen: from the next time Settings opens, Style's are gone; Quick Setup's stays until Quick Setup has been opened
	P:Hide(); M.runTimers(); P:Show(); M.runTimers()
	P:ShowPage("sheets"); M.runTimers()
	local left = 0
	for _, b in ipairs(P.navButtons) do if tagOn(b) then left = left + 1 end end
	check(left == 0 and not tagOn(rowOf(P, "tabStyle")) and tagOn(q), skin .. ": the Tabs page opened once: next time its tags are gone, and Quick Setup still wears its own")
	click(M, q)
	check(P.wizard == QS and BagSmithDB.newSeen["2.0"].quicksetup ~= nil and tagOn(q), skin .. ": Quick Setup opened: remembered (the tag stays while this window is open)")
	P:Hide(); M.runTimers(); P:Show(); M.runTimers()
	check(not tagOn(q) and P:IsNew("buttons", "Quick Setup") == false, skin .. ": and gone the next time Settings opens")
	check(q.label.points[1][1] == "CENTER", skin .. ": (the words where they were)")
	-- /bs new reset: all of them again
	P:ResetNewForTesting(); M.runTimers()
	check(tagOn(q) and P:NewPage("sheets") and P:IsNew("keys", "tabStyle") and P:IsNew("keys", "tabBottom"), skin .. ": /bs new reset shows them all again")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- Quick Setup opened before Style has been looked at: only Quick Setup's own tag goes
	local n, M, P, QS = boot("modern", nil, { version = "2.0.0-beta11" })
	P.NEW = NEW20()   -- (by design since 2.1.0-beta1, above)
	P:Show(); M.runTimers()
	check(P.page ~= "sheets" and tagOn(P.frame.quick) and P:NewPage("sheets"), "(setup) Settings open on another page: Quick Setup and the Tabs page both wear NEW (by design since 2.0.0-beta18: Tabs, was Style)")
	click(M, P.frame.quick)
	P:Hide(); M.runTimers(); P:Show(); M.runTimers()
	local styleTag = false
	for _, b in ipairs(P.navButtons) do if b.page == "sheets" and tagOn(b) then styleTag = true end end
	check(not tagOn(P.frame.quick) and styleTag and P:NewPage("sheets") and BagSmithDB.newSeen["2.0"].sheets == nil, "Quick Setup opened and closed: its tag is gone, the Tabs page's is not")
	-- a folded card is named in the list by its key (page, slash, title), not by its title alone
	local shipped = P.NEW
	-- (by design since 2.0.0-beta18: tried on Windows, whose folded cards are several; Style has one left)
	P.NEW = { release = "2.0", pages = {}, heads = { ["Width & Height"] = "window", ["window/Opacity, Fading & Combat"] = "window" }, keys = {}, buttons = {}, added = {} }
	P.moreOpen = {}
	P:SnapshotNew()
	P:ShowPage("window"); M.runTimers()
	check(not tagOn(more(P, "Width & Height")) and tagOn(more(P, "Opacity, Fading & Combat")) and not tagOn(more(P, "Currency Drawer")), "a folded card wears NEW when the list names its key, not when it names only its title")
	P.NEW = shipped
	check((n.errors or 0) == 0, "no errors")
end
do
	-- who sees none: a first install; another release; the button while its file is missing
	local n, M, P = boot("modern", nil, { version = "2.0.0-beta11", saved = "none" })
	-- (by design since 2.1.0-beta1, above; a first install marks the list it loaded with, 2.1's now, so its marking is
	-- replayed under 2.0's, as it happened then)
	P.NEW = NEW20(); P:MarkAllNewSeen()
	P:Show(); M.runTimers()
	local any = tagOn(P.frame.quick)
	for _, b in ipairs(P.navButtons) do if tagOn(b) then any = true end end
	-- (by design since 2.0.0-beta18: the page marked seen is Tabs, which holds the release's new rows now; it was Style)
	check(not any and BagSmithDB.newSeen and BagSmithDB.newSeen["2.0"] and BagSmithDB.newSeen["2.0"].quicksetup ~= nil and BagSmithDB.newSeen["2.0"].sheets ~= nil, "a first install: nothing is new to them, Quick Setup's tag included")
	local n2, M2, P2 = boot("modern", nil, { version = "2.1.0" })
	P2.NEW = NEW20()   -- (by design since 2.1.0-beta1, above: 2.0's list under 2.1, as this check meant)
	P2:Show(); M2.runTimers()
	any = tagOn(P2.frame.quick)
	for _, b in ipairs(P2.navButtons) do if tagOn(b) then any = true end end
	check(not any and not P2:IsNew("buttons", "Quick Setup"), "another release (2.1): 2.0's list shows nothing")
	local n3, M3, P3 = boot("modern", nil, { version = "2.0.0" })
	P3.NEW = NEW20()   -- (by design since 2.1.0-beta1, above)
	P3:Show(); M3.runTimers()
	check(tagOn(P3.frame.quick) and P3:NewPage("sheets"), "the release itself (2.0.0): they show, as in its betas (by design since 2.0.0-beta18: on the Tabs page)")
	P3.frame.quick.ready = false
	P3:SyncNav()
	check(not tagOn(P3.frame.quick), "(a Quick Setup button that can do nothing wears no tag)")
	-- 1.11's entries are no longer tagged
	check(not P3:IsNew("keys", "closeOnLeave") and not P3:IsNew("buttons", "Sections on a Tab...") and not P3:IsNew("heads", "Auto-Open and Auto-Close"), "what 1.11 marked is not marked any more")
	-- a folded card that holds nothing new, on a page that has something new, wears none; nor does a card named Tabs elsewhere
	P3:ShowPage("sheets"); M3.runTimers()
	check(not P3:IsNew("heads", "Tabs") and not P3:IsNew("heads", "sheets/Tabs"), "(the Tabs page's own card is not the one meant)")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0 and (n3.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. What is kept across a reload; the version
------------------------------------------------------------------------
do
	local n, M, P, QS = boot("modern")
	P:Show(); M.runTimers(); click(M, P.frame.quick); click(M, QS.center.go); click(M, QS.buttons.next)
	M.fire("PLAYER_LOGOUT")
	local kept = BagSmithCharDB.quickResume
	local fields = {}
	for k in pairs(kept) do fields[#fields + 1] = k end
	table.sort(fields)
	-- (by design since 2.0.0-beta36, the beta35 audit's BS35-02: the record keeps the steps' keys, { at, done }, not their numbers; a numbered one brings Quick Setup back on its first page, nothing marked)
	check(table.concat(fields, ",") == "at,done" and kept.at == "view" and kept.done[1] == "skin", "across a reload Quick Setup keeps its step and its marks, and nothing else: " .. table.concat(fields, ","))
	-- one saved by beta10, with its mark for someone new, loads without it and still brings Quick Setup back
	local M2 = fresh(true)
	M2.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {}, quickResume = { step = 6, picked = { 1, 2 }, new = true } }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "1.12.2" }
	local n2 = M2.loadAddon("BagSmith")
	M2.fire("ADDON_LOADED", "BagSmith")
	-- (by design since 2.0.0-beta36, the beta35 audit's BS35-02: the record keeps the steps' keys, { at, done }, not their numbers; a numbered one brings Quick Setup back on its first page, nothing marked)
	check(BagSmithCharDB.quickResume.at == "welcome" and BagSmithCharDB.quickResume.new == nil, "what beta10 kept loads without its mark for someone new")
	M2.fire("PLAYER_ENTERING_WORLD", false, true); M2.runTimers(); M2.runTimers()
	local P2, QS2 = n2.SettingsPanel, n2.QuickSetup
	check(P2.wizard == QS2 and QS2.step == 0 and next(QS2.picked) == nil and QS2.new == false, "and Quick Setup comes back on its step all the same")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
	local toc = slurp("BagSmith/BagSmith.toc")
	local beta = tonumber(toc:match("## Version: 2%.0%.0%-beta(%d+)\n"))
	local final = toc:find("## Version: 2%.0%.%d+\n") ~= nil or toc:find("## Version: [3-9]%.") ~= nil or toc:find("## Version: 2%.[1-9]") ~= nil
	check((beta and beta >= 11) or final, "the TOC is at 2.0.0-beta11 or later (the exact version is pinned in tests/run.lua)")
	for _, file in ipairs({ "BagSmith/Frames/QuickSetup.lua", "BagSmith/Frames/WhatsNew.lua" }) do
		local s = slurp(file)
		check(not s:find("\226\128\148") and not s:find("\226\128\147"), "no em or en dash in " .. file)
	end
end
