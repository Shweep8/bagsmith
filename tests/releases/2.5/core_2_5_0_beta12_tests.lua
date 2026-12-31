-- ======== 2.5.0-beta12: the keyboard's caret, suggestions, and the Classic window frame ========
-- Shweep on beta11: (1) a screenshot of "|r" before the search, "why the pipe r '|r' at start of search?": the caret
-- was written "||r" (a bar, then a plain r); (2) "ty can we also add auto-complete?", then "love it" on the mockup:
-- suggestions above the keys, RB takes the first; (3) "can we also use the same frame for classic keyboard as the bag
-- uses?"; then "add it to beta12 and build". Core/Controller.lua: KeyPaint's caret, KeyLayout, KeyTitle, the
-- suggestions (SuggestSource, SuggestIndex, Suggest, KeySuggest, KeySuggested, KeyComplete), the catcher's RB, the
-- strip's Complete; the boxes' words and titles (View, Popups, SettingsPanel, MakeRoom, Disenchant, SectionsUI).
-- tests/mock.lua: M.render, a line as the game shows it. Move & Size has a set of its own (beta12_movesize).
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(skin)
	package.loaded.mock = nil
	local M = require("mock")
	if skin == "classic" then dofile("tests/layout.lua").install(M) end
	M.faithfulEditBox = true
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
	M.put(0, 2, { id = 1251, name = "Linen Bandage", q = 1, count = 4, stack = 20, class = 0, subclass = 7, type = "Consumable", sub = "Bandage", price = 5 })
	M.put(0, 3, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	M.put(0, 4, { id = 858, name = "Lesser Healing Potion", q = 1, count = 3, stack = 5, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 5 })
	M.put(0, 5, { id = 2318, name = "Light Leather", q = 1, count = 6, stack = 20, class = 7, subclass = 6, type = "Trade Goods", sub = "Leather", price = 4 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	return n, M, pad
end
local n, M, pad = boot()
local C, V = n.Controller, n.Window.main
local function tap(key) pad.press(key); pad.release(key) end
local function same(a, b) return a and b and math.abs(a[1] - b[1]) < 0.01 and math.abs(a[2] - b[2]) < 0.01 and math.abs(a[3] - b[3]) < 0.01 end
local function chips(kb)
	local out = {}
	for _, c in ipairs(kb.chips) do if c:IsShown() then out[#out + 1] = c.label:GetText() end end
	return out
end
local function typeWord(kb, w) for ch in w:gmatch(".") do pad.select(kb, kb.letters[ch]); pad.click() end end

------------------------------------------------------------------------
-- 1. The caret: a bar, as the game shows it (no stray "r")
------------------------------------------------------------------------
check(M.render("a||b") == "a|b" and M.render("|cffffd84dgold|r!") == "gold!" and M.render("x|T" .. "Interface\\Icons\\X:14|ty") == "xy", "(the helper) bars, colors and pictures read the game's way")
check(M.render("|cffffd84d||r") == "|r", "(the helper) beta11's caret shows a bar and a stray r, as on Shweep's screen")
local s = V.search
pad.select(V.frame, s); pad.click(s)
local kb = C.kb
check(kb and kb:IsShown(), "(setup) the keyboard on the bags' search")
check(M.render(kb.text:GetText()) == "|Search your bags", "empty: the caret, then the hint (" .. M.render(kb.text:GetText()) .. ")")
typeWord(kb, "li")
check(M.render(kb.text:GetText()) == "li|", "typed: the text, then a bar, nothing else (" .. M.render(kb.text:GetText()) .. ")")
s:SetText("a|b"); C:KeyPaint()
check(M.render(kb.text:GetText()) == "a|b|", "a bar typed into the box shows as one bar")
s:SetText(""); C:KeySet("")
local src = slurp("BagSmith/Core/Controller.lua")
check(src:find('"|cff%02x%02x%02x|||r"', 1, true) ~= nil and not src:find('"|cff%02x%02x%02x||r"', 1, true), "KeyPaint writes the bar and the color's end apart")

------------------------------------------------------------------------
-- 2. Suggestions: a row above the keys, from what's in the bags
------------------------------------------------------------------------
check(C.keyboard.suggest == true and #chips(kb) == 0, "the bags' search has words to suggest; nothing typed: none yet")
local P = C.KB_PAD
check(kb.chipsY == P + C.KB_LINE_H + 8 and kb.keysTop == kb.chipsY + C.KB_CHIP_H + C.KB_GAP, "their row between the line and the keys (" .. tostring(kb.chipsY) .. ", " .. tostring(kb.keysTop) .. ")")
local k1 = kb.letters["1"]
local qp = k1.points[1]
check(qp and qp[5] == -kb.keysTop and qp[4] == k1.kbX, "the keys under it (the top row at the row's foot)")
check(kb.h == kb.keysTop + kb.lettersAreaH + P, "the keyboard tall enough for the row (" .. tostring(kb.h) .. ")")
typeWord(kb, "li")
local got = chips(kb)
check(got[1] == "linen" and #got == 4, "li: linen first, it finds the most (" .. table.concat(got, ", ") .. ")")
check(got[2] == "light", "then light (a shorter word before a longer one that finds as many)")
local phr = false
for _, w in ipairs(got) do if w == "linen cloth" or w == "linen bandage" or w == "light leather" then phr = true end end
check(phr, "whole names too (linen cloth...)")
local accent = { n.Skins:Color("accent") }
check(same(kb.chips[1].borderColor, accent) and not same(kb.chips[2].borderColor, accent), "the first, which RB takes, edged in the light")
check(kb.chips[1].w > 0 and math.abs(kb.chips[1].w - kb.chips[2].w) < 1, "the four share the row")
local strip = kb.ctlStrip
local function has(list, t) for _, x in ipairs(list) do if x == t then return true end end return false end
check(has(pad.prompts(strip), "PADRSHOULDER Complete"), "the strip: RB Complete (" .. table.concat(pad.prompts(strip), "; ") .. ")")
-- RB takes the first
pad.kept = {}
tap("PADRSHOULDER")
check(s:GetText() == "linen " and has(pad.kept, "down PADRSHOULDER"), "RB: the word finished, then a space (" .. s:GetText() .. ")")
check(kb.chips[1].kbFlash, "and the suggestion flashes")
M.runTimers()
got = chips(kb)
check(got[1] == "cloth" and got[2] == "bandage" and #got == 2, "after a space: the next word, from what's still showing (" .. table.concat(got, ", ") .. ")")
-- Up then A on another
pad.select(kb, kb.chips[2])
check(kb.chosen == kb.chips[2] and kb.ring:IsShown(), "Up from the keys reaches the row; the one chosen is lit")
pad.click()
check(s:GetText() == "linen bandage ", "A takes it (" .. s:GetText() .. ")")
check(#chips(kb) == 0 and not has(pad.prompts(strip), "PADRSHOULDER Complete"), "nothing more to suggest: no row, no Complete")
pad.kept = {}
tap("PADRSHOULDER")
check(#pad.kept == 0, "and RB goes on to the game")
-- kinds, searches' own words, and only what would find something
s:SetText(""); C:KeySet("")
typeWord(kb, "po")
check(chips(kb)[1] == "potion", "po: potion (" .. table.concat(chips(kb), ", ") .. ")")
C:KeySet("q:c")
check(chips(kb)[1] == "q:common", "q:c: q:common, BagSmith's own search word")
C:KeySet("q:e")
check(#chips(kb) == 0, "q:e: nothing (no epic in the bags: a word that finds nothing isn't suggested)")
C:KeySet("ba")
check(chips(kb)[1] == "bandage", "ba: bandage (a kind, and a name's word)")
C:KeySet("LI")
check(chips(kb)[1] == "linen", "capitals typed: the same suggestions")
C:KeySet("")
-- the strip's Complete only for letters, the chips gone when the keyboard closes and opens on another box
pad.back(kb)
local host = CreateFrame("Frame", nil, UIParent); host:Show()
local nameBox = CreateFrame("EditBox", nil, host, "InputBoxTemplate"); nameBox:Show()
C:TypingBox(nameBox); pad.click(nameBox)
C:KeySet("Li")
check(not C.keyboard.suggest and #chips(kb) == 0 and kb.chipsY == nil, "a name box: no suggestions, no row")
check(kb.keysTop == P + C.KB_LINE_H + 8, "its keys right under the line")
pad.back(kb)
local numBox = CreateFrame("EditBox", nil, host, "InputBoxTemplate"); numBox:SetNumeric(true); numBox:Show()
numBox.bsSuggest = function() return { names = { "10", "12" } } end
C:TypingBox(numBox); pad.click(numBox)
check(not C.keyboard.suggest and #chips(kb) == 0, "a number box: none, even with words given")
pad.back(kb)
nameBox:SetText("")

------------------------------------------------------------------------
-- 3. Each box's words and title
------------------------------------------------------------------------
local function sourceOf(box) return C:SuggestSource(box) end
local vs = sourceOf(V.search)
check(vs and vs.recs and #vs.recs >= 5, "the bags' search: the items in the bags")
check(C.KB_TITLE and V.search.bsTitle() == "Search Your Bags", "its title: Search Your Bags")
local viewSrc = dofile("tests/plainwords.lua")(slurp("BagSmith/Frames/View.lua"))
check(viewSrc:find('self.isBank and "Search Your Bank" or "Search Your Bags"', 1, true) and viewSrc:find("function View:SearchRecords()", 1, true), "the bank's: Search Your Bank, its own items (View:SearchRecords)")
n.Popups:OpenFilters(V, "browse"); M.runTimers()
local fsearch = n.Popups.filter and n.Popups.filter.search
local fsrc = fsearch and sourceOf(fsearch)
check(fsrc and fsrc.recs and #fsrc.recs == #vs.recs, "Filters' search: the items of the window it filters")
n.Popups.filter:Hide(); M.runTimers()
local SP = n.SettingsPanel
SP:Open("window"); M.runTimers()
local ssrc = sourceOf(SP.frame.search)
local hasWin, hasFade = false, false
for _, nm in ipairs(ssrc and ssrc.names or {}) do if nm == "Windows" then hasWin = true end; if nm == "Fade in Combat" then hasFade = true end end
check(ssrc and not ssrc.phrase and hasWin and hasFade, "Settings' search: the pages' names and its settings' (Windows, Fade in Combat)")
check(SP.frame.search.bsTitle == "Search Settings" and SP.frame.search.bsSearch, "its title: Search Settings, and no capital to start")
SP:Hide(); M.runTimers()
local MR = n.MakeRoom
local nw = MR:NeverWindow()
local nsrc = nw and sourceOf(nw.search)
check(nsrc and nsrc.phrase == true and type(nsrc.names) == "table" and nw.search.bsTitle == "Loot Exclusion List", "the Loot Helper's lists: their names, found as a phrase, the list's title")
nw:Hide()
local de = n.Disenchant:NeverWindow()
local dsrc = de and sourceOf(de.search)
check(dsrc and dsrc.phrase == true and de.search.bsTitle == "DE Exclusion List", "the DE Exclusion List: the same, its own title")
de:Hide()
n.Prompt("Rename Section", "Cloth", function() return true end)
local pf = n.promptFrame
check(pf and type(pf.edit.bsTitle) == "function" and pf.edit.bsTitle() == "Rename Section", "a name prompt: its own title")
pf:Hide(); M.runTimers()
check(slurp("BagSmith/Frames/SettingsPanel.lua"):find("s.value.bsTitle = label", 1, true), "Settings' number boxes: the row's name")

------------------------------------------------------------------------
-- 4. Classic: the bags' own window frame, its title strip
------------------------------------------------------------------------
-- Modern first: the flat panel, no strip
pad.select(V.frame, s); pad.click(s)
check(not (kb.classicState and kb.classicState.on), "Modern: the flat panel")
check(kb.line.points[1] and kb.line.points[1][3] == -C.KB_PAD, "its line at the top edge")
check(C:KeyTitle() == "Search Your Bags", "the title it would show")
pad.back(kb)
local n2, M2, pad2 = boot("classic")
local C2, V2 = n2.Controller, n2.Window.main
pad2.select(V2.frame, V2.search); pad2.click(V2.search)
local kb2 = C2.kb
local st = kb2 and kb2.classicState
check(st and st.on and st.chrome and st.chrome:IsShown(), "Classic: the game's window frame, as the bags wear it")
check(st and st.title and st.title:GetText() == "Search Your Bags", "its title strip: what's being typed into (" .. tostring(st and st.title and st.title:GetText()) .. ")")
check(kb2.line.points[1] and kb2.line.points[1][3] == -(C2.KB_PAD + C2.KB_CLASSIC_TOP), "the line under the strip")
check(st and st.close and not pad2.ignored[st.close], "its X: a stop, reached by Up from Clear (B does the same)")   -- (by design since 2.5.0-beta31, Shweep: "can't navigate up to close button in keyboard"; it was passed over)
local closeClick = st and st.close and st.close:GetScript("OnClick")
if closeClick then closeClick(st.close) end
check(closeClick and not kb2:IsShown(), "the X closes it, as Back does")
local host2 = CreateFrame("Frame", nil, UIParent); host2:Show()
local nb2 = CreateFrame("EditBox", nil, host2, "InputBoxTemplate"); nb2:Show()
nb2.bsTitle = "Rename Section"
C2:TypingBox(nb2); pad2.click(nb2)
check(st.title:GetText() == "Rename Section", "another box, its own title")
pad2.back(kb2)
local nb3 = CreateFrame("EditBox", nil, host2, "InputBoxTemplate"); nb3:Show()
C2:TypingBox(nb3); pad2.click(nb3)
check(st.title:GetText() == "Keyboard", "a box with no title: Keyboard")
pad2.back(kb2)

------------------------------------------------------------------------
-- 5. As written
------------------------------------------------------------------------
check(src:find('if key == C.KEY_NEXT and self:KeySuggested() then return "complete", 1 end', 1, true), "RB is the catcher's only while there's a suggestion")
local ks = src:match("function C:KeySuggest%(%).-\nend")
check(ks and not ks:find("CreateFrame", 1, true), "KeySuggest makes no frame (the row's buttons are made with the keyboard)")
local tin = src:match("function C:TypeIn%(box%).-\nend")
check(tin and not tin:find("CreateFrame", 1, true), "TypeIn still makes none")
local toc = slurp("BagSmith/BagSmith.toc")
check((tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)\n") or 0) >= 12) or toc:find("## Version: 2%.5%.%d+\n") or toc:find("## Version: 2%.[6-9]") or toc:find("## Version: [3-9]%."), "the version: 2.5.0-beta12 or later")   -- (by design since 2.6.0-beta1: a later release too)   -- (by design since 2.5.0-beta20: any later beta, beta20 and on too)
local cl = slurp("BagSmith/CHANGELOG.md"):match("## 2%.5%.0\n(.-)\n## 2%.4%.1") or ""
check(RELEASED_25 or cl:gsub("\n  ", " "):find("it suggests words from what's really there", 1, true) and cl:gsub("\n  ", " "):find("same window frame as your bags", 1, true), "the changelog: suggestions and the Classic frame")   -- (by design since 2.5.0: RELEASED_25)
