-- ======== 2.5.0-beta10: pop-ups' own button strips, and typing with a controller ========
-- Shweep (11 Dec): "build + typing". (1) The strip agreed after the mockup ("when in a Y menu, you lose sight of the
-- button strip at bottom of bags", "problem tho is dropdown also coverrs a good portion of bottom of bags", then "add it to
-- beta10"): the Y menu, the yes/no question and Filters carry a strip of their own, the game's own kind with no key
-- bindings, under them or over them when there's no room below (Core/Controller.lua: StripList, MakeStrip, PopupStrip,
-- StripPlace, ShowStrip, HideStrip). (2) Typing: A on any of BagSmith's boxes for typing, or the View button in a window,
-- opens BagSmith's own keyboard; a box for numbers only gets a number pad and the shoulders step it ("for pure number
-- fields let's follow mobile inspiration and only provide numbers or a simple way to modify"; Core/Controller.lua:
-- Keyboard, TypeIn, KeyType, KeyDelete, KeyStep, KeyDone, KeyBack, the catcher's X, Y, shoulders and View). The name
-- prompt and the item menu's New Section entries with a controller. And the build.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(on, skin)
	package.loaded.mock = nil
	local M = require("mock")
	if skin then dofile("tests/layout.lua").install(M) end   -- (where things are: the rows above the list need it)
	M.faithfulEditBox = true
	local pad = dofile("tests/controller.lua")(M, { on = on })
	M.sizes[0] = 16
	M.put(0, 1, { id = 3001, name = "Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 })
	M.put(0, 2, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	M.put(0, 3, { id = 858, name = "Lesser Healing Potion", q = 1, count = 3, stack = 5, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 5 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function find(V, id) for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == id then return b end end end
local function rowText(r) return ((r.text and r.text:GetText()) or ""):gsub("^%s+", "") end
local function row(m, s) for _, r in ipairs(m.rows or {}) do if r:IsShown() and rowText(r) == s then return r end end end
local function says(pad, ft, key) for _, s in ipairs(pad.prompts(ft)) do if s:find("^" .. key .. " ") then return s:sub(#key + 2) end end end
local function strip(pad, ft) return table.concat(pad.prompts(ft), " | ") end
local function tap(pad, key) local a = pad.press(key); pad.release(key); return a end

------------------------------------------------------------------------
-- 1. The Y menu's own strip
------------------------------------------------------------------------
local n, M, pad = boot(true)
local C, V = n.Controller, n.Window.main
local cloth = find(V, 3001)
pad.select(V.frame, cloth)
check(V.ctlPromptsShown == true, "(setup) the bags have the controller: their strip shows")
pad.press("PAD4"); pad.release("PAD4")
local m = n.menuFrame
check(m and m:IsShown() and m.ctlOpen and pad.focused == m, "(setup) Y: the item's menu has the controller")
local ft = m.ctlStrip
check(ft and ft.name == "BagSmithMenuPrompts" and ft.parent == m, "the menu has a strip of its own (" .. tostring(ft and ft.name) .. ")")
check(ft and ft.shown and m.ctlStripShown, "it shows while the menu has the controller")
check(not V.ctlPromptsShown, "the bags' strip hides meanwhile, as before")
check(says(pad, ft, "PAD1") == "Select" and says(pad, ft, "PAD2") == "Back", "Select and Back (" .. strip(pad, ft) .. ")")
check(not says(pad, ft, "PADLSHOULDER/PADRSHOULDER"), "no Amount on a row that isn't Split Stack")
local r = row(m, "Split Stack")
check(r ~= nil, "(setup) Split Stack's row")
pad.select(m, r)
check(says(pad, ft, "PADLSHOULDER/PADRSHOULDER") == "Amount", "on Split Stack's row: LB/RB Amount (" .. strip(pad, ft) .. ")")
local other = row(m, "Favorite") or row(m, "Mark as Junk")
pad.select(m, other)
check(not says(pad, ft, "PADLSHOULDER/PADRSHOULDER"), "moved off it: Amount goes")
check(ft.functionBindings == 0 and not ft.requiresBindingGroup, "the strip binds nothing (no binding group, the beta7 path)")
-- where: under the menu, or over it with no room below
local pts = ft.legend and ft.legend.points[1]
check(pts and pts[1] == "TOPLEFT" and pts[2] == m and pts[3] == "BOTTOMLEFT" and pts[5] < 0, "under the menu, joined to its bottom edge")
check(m.ctlStripAt == "TOPLEFT", "(recorded: under)")
m:Hide(); settle(M)
check(not ft.shown and not m.ctlStripShown, "the menu closed: its strip goes")
check(V.ctlPromptsShown == true, "and the bags' strip is back")
pad.select(V.frame, cloth)
local realBottom = m.GetBottom
m.GetBottom = function() return 20 end
pad.press("PAD4"); pad.release("PAD4")
pts = ft.legend and ft.legend.points[1]
check(m:IsShown() and pts and pts[1] == "BOTTOMLEFT" and pts[3] == "TOPLEFT" and pts[5] > 0, "a menu low on the screen: the strip goes on its top edge")
check(m.ctlStripAt == "BOTTOMLEFT", "(recorded: over)")
m:Hide(); settle(M)
m.GetBottom = realBottom

------------------------------------------------------------------------
-- 2. The yes/no question and Filters
------------------------------------------------------------------------
pad.select(V.frame, cloth)
n.Confirm(nil, "Sure?", function() end)
local q = n.Popups.confirm
check(q and q.ctlOpen and q.ctlStrip and q.ctlStrip.shown, "the question: a strip of its own")
check(says(pad, q.ctlStrip, "PAD1") == "Select" and says(pad, q.ctlStrip, "PAD2") == "Cancel", "Select and Cancel (" .. strip(pad, q.ctlStrip) .. ")")
pad.back(q)
check(not q:IsShown() and not q.ctlStrip.shown, "B: gone, its strip too")
n.Popups:ToggleFilters(V)
local fl = n.Popups.filters and n.Popups.filters[V]
check(fl and fl.ctlOpen and fl.ctlStrip and fl.ctlStrip.shown, "Filters: a strip of its own")
-- (by design since 2.5.0-beta32: Filters is a window of its own, its strip a window's: Select, Switch Window, Close)
check(says(pad, fl.ctlStrip, "PAD1") == "Select" and says(pad, fl.ctlStrip, "PAD2") == "Close", "Select and Close (" .. strip(pad, fl.ctlStrip) .. ")")
check(not pad.ignored[fl.search] and fl.search.OnSmartNavClick ~= nil, "its search box is a stop now: A opens the keyboard")
check(fl.sheetBox and fl.sheetBox.OnSmartNavClick ~= nil, "and its other boxes (a tab's name) too")
pad.back(fl)
check(not fl:IsShown() and not fl.ctlStrip.shown and pad.focused == V.frame, "B: closed, back on the bags")
for _, f in ipairs(pad.footers) do
	if f.name ~= "BagSmithBagsPrompts" and f.name ~= "BagSmithBankPrompts" then
		check(f.functionBindings == 0 and not f.requiresBindingGroup, f.name .. ": binds nothing")
	end
end

------------------------------------------------------------------------
-- 3. Typing in the bags' search
------------------------------------------------------------------------
local s = V.search
check(not pad.ignored[s] and s.OnSmartNavClick ~= nil, "the bags' search box: a stop now, A opens the keyboard (it was passed over)")
pad.select(V.frame, s)
check(pad.click(s), "A on it")
local kb = C.kb
check(kb and kb:IsShown() and kb.ctlOpen and pad.focused == kb, "BagSmith's keyboard opens and has the controller")
-- (by design since 2.7.1-beta1: FULLSCREEN_DIALOG, one layer under the game's own gamepad pointer, which lives in TOOLTIP:
-- in the pointer's own layer the keyboard's Classic border covered it. Still above BagSmith's windows, HIGH.)
check(kb:GetName() == "BagSmithKeyboard" and kb:GetFrameStrata() == "FULLSCREEN_DIALOG", "(its own frame, above the windows)")
check(pad.current == kb.letters.q, "it starts on q")
check(kb.letters.a:IsShown() and not kb.numbers["5"]:IsShown(), "letters (no number pad) for a search")
check(not C.keyboard.shift, "a search starts without a capital")
local kft = kb.ctlStrip
check(says(pad, kft, "PAD1") == "Type" and says(pad, kft, "PAD3") == "Delete" and says(pad, kft, "PAD4") == "Space" and says(pad, kft, "PAD2") == "Back",
	"its strip: A Type, X Delete, Y Space, B Back (" .. strip(pad, kft) .. ")")
check(not says(pad, kft, "PADLSHOULDER/PADRSHOULDER"), "no Change for letters")
for _, k in ipairs({ "p", "o", "t" }) do pad.select(kb, kb.letters[k]); pad.click() end
check(s:GetText() == "pot" and V.st.filters.text == "pot", "typed: the box has it, and the search filters as you go (" .. tostring(s:GetText()) .. ")")
-- (by design since 2.5.0-beta11: a gold caret, in the line's own colors)
check((kb.text:GetText() or ""):find("^pot|c") ~= nil, "the keyboard's line shows it too")
pad.kept = {}
pad.press("PAD3")
check(s:GetText() == "po" and pad.kept[1] == "down PAD3", "X: one deleted (kept from the game)")
check(C.keyHeld ~= nil, "held: it keeps deleting")
pad.release("PAD3")
check(C.keyHeld == nil, "let go: it stops")
tap(pad, "PAD4")
check(s:GetText() == "po ", "Y: a space")
tap(pad, "PAD3")
pad.kept = {}
pad.press("PAD1")
check(#pad.kept == 0, "A goes on to the game (its navigation types the key chosen)")
pad.kept = {}
pad.press("PADLSHOULDER")
check(#pad.kept == 0, "the shoulders go on to the game with letters")
pad.back(kb)
check(not kb:IsShown() and s:GetText() == "po" and V.st.filters.text == "po", "B: closed, what you typed kept")
check(pad.focused == V.frame, "back on the bags")
pad.kept = {}
pad.press("PAD3")
check(pad.kept[1] == nil, "closed: X is the bags' own again")
pad.release("PAD3")
-- the View button in the bags: their search
-- (by design since 2.7.1-beta2, Shweep: "let's default it off so players gt back games default behavior": View is the
-- game's unless View Button Opens Search is on; on here, the way 2.5 had it)
n:Set("ctlViewSearch", true)
pad.select(V.frame, cloth)
pad.kept = {}
tap(pad, "PADBACK")
check(kb:IsShown() and C.keyboard.box == s and pad.kept[1] == "down PADBACK", "the View button in the bags: the keyboard on their search")
-- Delete key, Shift key, Done
pad.select(kb, kb.letters.delete); pad.click(); pad.click()
check(s:GetText() == "", "the Delete key too")
pad.select(kb, kb.letters.shift); pad.click()
-- (by design since 2.5.0-beta11, Shweep: "capitals and bold": the keys always show capitals; Shift lights up instead)
check(C.keyboard.shift and kb.letters.shift.kbLit, "Shift: lit while it's on")
pad.select(kb, kb.letters.h); pad.click()
pad.select(kb, kb.letters.i); pad.click()
check(s:GetText() == "Hi" and not C.keyboard.shift, "one capital, then back to small letters")
local entered = 0
local oldEnter = s:GetScript("OnEnterPressed")
s:SetScript("OnEnterPressed", function(b) entered = entered + 1; if oldEnter then oldEnter(b) end end)
pad.select(kb, kb.letters.done); pad.click()
check(not kb:IsShown() and entered == 1 and s:GetText() == "Hi", "Done: closed, and Enter's own work done once")
s:SetScript("OnEnterPressed", oldEnter)
s:SetText(""); settle(M)
-- a letter that takes more than one byte
C:TypeIn(s); s:SetText("Café"); C:KeyDelete()
check(s:GetText() == "Caf", "Delete takes the whole last letter (é)")
pad.back(kb)
s:SetText(""); settle(M)

------------------------------------------------------------------------
-- 4. A number pad for a number
------------------------------------------------------------------------
local host = CreateFrame("Frame", nil, UIParent); host:Show()
local box = CreateFrame("EditBox", nil, host, "InputBoxTemplate")
box:SetNumeric(true); box:SetMaxLetters(2); box:Show()
box.bsStep = 5
local applied, escaped, typed = nil, 0, 0
box:SetScript("OnEnterPressed", function(b) applied = b:GetText() end)
box:SetScript("OnTextChanged", function(b, user) if user or n.typedByKeyboard then typed = typed + 1 end end)
box:SetScript("OnEscapePressed", function(b) escaped = escaped + 1; b:SetText("30") end)
box:SetText("30")
C:TypingBox(box)
pad.select(V.frame, cloth)
check(pad.click(box), "(setup) A on a box for numbers")
check(kb:IsShown() and C.keyboard.numbers, "the number pad")
check(kb.numbers["5"]:IsShown() and not kb.letters.a:IsShown() and not kb.letters.space:IsShown(), "numbers only: no letters, no space")
check(pad.current == kb.numbers["1"], "it starts on 1")
check(kb:GetWidth() < 260, "(narrow: three keys across)")
check(says(pad, kb.ctlStrip, "PADLSHOULDER/PADRSHOULDER") == "Change" and not says(pad, kb.ctlStrip, "PAD4"), "its strip: LB/RB Change, no Space (" .. strip(pad, kb.ctlStrip) .. ")")
tap(pad, "PADRSHOULDER")
check(box:GetText() == "35", "RB: up one step (the box's own, 5)")
check(typed == 1 and not n.typedByKeyboard, "a box that takes only what's typed takes the keyboard's (and only while it types)")
tap(pad, "PADLSHOULDER"); tap(pad, "PADLSHOULDER")
check(box:GetText() == "25", "LB: down")
for _ = 1, 20 do tap(pad, "PADRSHOULDER") end
check(box:GetText() == "99", "never past what the box holds (two digits)")
box:SetText("5"); tap(pad, "PADLSHOULDER"); tap(pad, "PADLSHOULDER")
check(box:GetText() == "0", "never below 0")
pad.select(kb, kb.numbers["7"]); pad.click()
check(box:GetText() == "7", "a digit after 0: no leading zero")
pad.kept = {}
C:KeyType("a"); tap(pad, "PAD4")
check(box:GetText() == "7", "no letters, no spaces")
check(#pad.kept == 0, "Y on the number pad goes on to the game (it has no use there)")
pad.select(kb, kb.numbers["2"]); pad.click(); pad.click()
check(box:GetText() == "72", "full: nothing more (two digits)")
pad.back(kb)
check(not kb:IsShown() and escaped == 1 and box:GetText() == "30" and applied == nil, "B: a number not applied goes back (the box's own Escape)")
pad.click(box)
pad.select(kb, kb.numbers.delete); pad.click(); pad.click()
pad.select(kb, kb.numbers["4"]); pad.click()
pad.select(kb, kb.numbers.done); pad.click()
check(not kb:IsShown() and applied == "4" and escaped == 1, "Done: applied (Enter's own work), nothing put back")
-- the box gone while typing (its window closed): the keyboard goes too
pad.click(box)
host:Hide()
kb.scripts.OnUpdate(kb)
check(not kb:IsShown(), "the box's window closed: the keyboard closes")
host:Show()
-- a box only to copy from: passed over
local copy = CreateFrame("EditBox", nil, host, "InputBoxTemplate"); copy.bsNoTyping = true
C:TypingBox(copy)
check(pad.ignored[copy] and copy.OnSmartNavClick == nil, "a box only to copy from (a link, a profile's code) is still passed over")
check(n.Popups.link == nil or (n.Popups.link.edit and n.Popups.link.edit.bsNoTyping), "(the link box is one)")

------------------------------------------------------------------------
-- 5. A name: the prompt and its keyboard; New Section with a controller
------------------------------------------------------------------------
pad.select(V.frame, cloth)
pad.press("PAD4"); pad.release("PAD4")
m = n.menuFrame
-- (by design since 2.5.0-beta17, a tester on beta15: at the end of Move to Section's list beside the menu, A opens it)
pad.select(m, row(m, "Move to Section")); pad.click()
check(m.sub and m.sub:IsShown() and row(m.sub, "New Section...") and row(m.sub, "New Section From This Item..."), "the item's menu with a controller: New Section... is back (typing works now)")
pad.select(m, row(m.sub, "New Section...")); pad.click()
settle(M)
local pr = n.promptFrame
check(pr and pr:IsShown() and pr.ctlOpen, "the name prompt: handed to the controller")
check(kb:IsShown() and C.keyboard.box == pr.edit and pad.focused == kb, "its keyboard opens on the box at once, as a phone's does")
check(C.keyboard.shift, "an empty name starts with a capital")
for _, k in ipairs({ "h", "e", "r", "b", "s" }) do pad.select(kb, kb.letters[k]); pad.click() end
check(pr.edit:GetText() == "Herbs", "typed: Herbs")
pad.back(kb)
check(not kb:IsShown() and pr:IsShown() and pad.focused == pr and pr.edit:GetText() == "Herbs", "B: back to the prompt, the name kept")
check(pr.ctlStrip and pr.ctlStrip.shown and says(pad, pr.ctlStrip, "PAD1") == "Select" and says(pad, pr.ctlStrip, "PAD2") == "Back", "the prompt's own strip: Select, Back")
pad.select(pr, pr.edit); pad.click()
check(kb:IsShown() and C.keyboard.box == pr.edit and not C.keyboard.shift, "A on the box: the keyboard again (a name already there: no capital)")
pad.select(kb, kb.letters.done); pad.click()
settle(M)
local made
for id, sec in pairs(n.db.customSections or {}) do if type(sec) == "table" and sec.name == "Herbs" then made = id end end
check(made ~= nil, "Done: the section is made (Save's own work)")
check(not pr:IsShown() and not kb:IsShown() and pad.focused == V.frame, "the prompt closed: back on the bags")

------------------------------------------------------------------------
-- 6. Fights, switching off, a fight's lock
------------------------------------------------------------------------
pad.click(s)
check(kb:IsShown(), "(setup) typing")
pad.fight(true)
check(not kb:IsShown() and not (C.catcher and C.catcher:IsShown()), "a fight: the keyboard closes, the catcher lets go before the lock")
check(C:TypeIn(s) == false and not kb:IsShown(), "in a fight: no keyboard")
pad.fight(false); settle(M)
n.Window:Show(); for _ = 1, 6 do M.runTimers() end
pad.select(V.frame, s); pad.click(s)
check(kb:IsShown(), "(setup) typing again")
pad.switch(false); C:Disable()
check(not kb:IsShown() and not (C.catcher and C.catcher:IsShown()), "the Controller UI turned off: the keyboard closes")
pad.switch(true); C:Enable(); settle(M)
-- the keyboard's keys are made once
local made1 = #M.frames
n.Window:Show(); for _ = 1, 6 do M.runTimers() end
pad.click(s); pad.back(kb); pad.click(s); pad.back(kb)
check(#M.frames == made1 and C:Keyboard() == kb, "opened again and again: no new frames (every key made once)")

-- the search box among the buttons above the list (a fresh client, Classic: the rows need its layout)
do
	local n2, _, pad2 = boot(true, "classic")
	local V2 = n2.Window.main
	local at, rowOf = nil, {}
	for i, rw in ipairs(n2.Controller:TopRows(V2)) do for _, e in ipairs(rw) do rowOf[e.b] = i end end
	at = rowOf[V2.search]
	check(at ~= nil and rowOf[V2.btnFilter] == at and pad2.go(V2.search, "right") == V2.btnFilter and pad2.go(V2.btnFilter, "left") == V2.search,
		"it's in the rows above the list: Filter's row, right to Filter and back (Classic)")
end

------------------------------------------------------------------------
-- 7. The pieces, as written
------------------------------------------------------------------------
local src = slurp("BagSmith/Core/Controller.lua")
local tin = src:match("function C:TypeIn%(box%).-\nend")
check(tin and not tin:find("CreateFrame", 1, true), "TypeIn makes no frame (the keyboard and its keys are made once, before the game has it)")
local mk = src:match("function C:MakeStrip%(.-\nend")
check(mk and not mk:find("AddFooterFunction", 1, true) and not mk:find("AddFunctionBinding", 1, true), "MakeStrip adds prompts only, never a function")
check(src:find('C.KEY_SEARCH = GAMEPAD_MENU_LEFT or "PADBACK"', 1, true), "the View button: the game's own name for it")
local settings = slurp("BagSmith/Frames/SettingsPanel.lua")
check(settings:find("w.value.bsNumeric = true", 1, true) and settings:find("s.value.bsStep = step", 1, true), "Settings' number boxes: the number pad, stepping by the row's own step")
local rules = slurp("BagSmith/Frames/RuleList.lua")
check(rules:find("b.bsNumeric = true", 1, true) and rules:find("if user or ns.typedByKeyboard then onChange(n) end", 1, true), "Filters' numbers: the number pad, applied as you type")
check(slurp("BagSmith/Frames/WhatsNew.lua"):find("f.url.bsNoTyping = true", 1, true), "What's New's address: only to copy from")
do local _, c = slurp("BagSmith/Frames/Popups.lua"):gsub("f%.edit%.bsNoTyping = true", ""); check(c == 2, "the link box and a profile's code box: only to copy from (" .. c .. ")") end
check(slurp("BagSmith/Frames/SectionEditor.lua"):find("if user or ns.typedByKeyboard then E:Error", 1, true), "the section editor's name takes the keyboard's typing")
check(slurp("BagSmith/Frames/IconPicker.lua"):find("ns.typedByKeyboard", 1, true), "the icon picker's search takes the keyboard's typing")

------------------------------------------------------------------------
-- 8. The build
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
-- (by design since 2.5.0-beta11: a later beta too)
check((tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)\n") or 0) >= 10) or toc:find("## Version: 2%.5%.%d+\n") or toc:find("## Version: 2%.[6-9]") or toc:find("## Version: [3-9]%."), "the version: 2.5.0-beta10 or later")   -- (by design since 2.6.0-beta1: a later release too)   -- (by design since 2.5.0-beta20: any later beta, beta20 and on too)
local log = slurp("BagSmith/CHANGELOG.md")
local sec = log:match("## 2%.5%.0\n(.-)\n## 2%.4%.1") or ""
check(RELEASED_25 or sec:find("prompts of their own", 1, true) and sec:find("keyboard", 1, true), "the changelog: the pop-ups' strips and the keyboard")   -- (by design since 2.5.0: RELEASED_25)
check(not sec:find("\226\128\148", 1, true), "no em dash in 2.5.0's notes")
