-- ======== 2.5.0-beta11: the controller keyboard's new look ========
-- Shweep on beta10: "the font on the keyboard could be capitals and bold to be seen easier. think we can also improve
-- it's overall look a tad?", then "go with that look, add it to beta11" (the mockup's third board), then "build".
-- Core/Controller.lua: kbKey, kbFont, Keyboard, KeyGold, KeyLook, KeyChosen, KeyFlash, KeyFor, KeyPaint, KeyPressed;
-- Frames/View.lua: the bags' search hint. And the build.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
package.loaded.mock = nil
local M = require("mock")
M.faithfulEditBox = true
local pad = dofile("tests/controller.lua")(M, { on = true })
M.sizes[0] = 16
M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 })
M.put(0, 2, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.4.0" }
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
n.Window:Show(); for _ = 1, 6 do M.runTimers() end
local C, V = n.Controller, n.Window.main
local function same(a, b) return a and b and math.abs(a[1] - b[1]) < 0.01 and math.abs(a[2] - b[2]) < 0.01 and math.abs(a[3] - b[3]) < 0.01 end
local function tap(key) pad.press(key); pad.release(key) end

------------------------------------------------------------------------
-- 1. The keys: BagSmith's own, bold capitals, a little larger
------------------------------------------------------------------------
local s = V.search
pad.select(V.frame, s); pad.click(s)
local kb = C.kb
check(kb and kb:IsShown(), "(setup) the keyboard on the bags' search")
local q = kb.letters.q
check(q.classic == nil and q.SetActive == nil and q.kbId == "q", "keys of BagSmith's own, not its text buttons (no Classic red button art)")
local caps, small = 0, 0
for _, b in ipairs(kb.letters) do
	local want = (C.KB_WORDS[b.kbId] or b.kbId):upper()
	if b.label:GetText() == want then caps = caps + 1 else small = small + 1 end
end
check(small == 0 and caps == #kb.letters, "every key in capitals, the words too (" .. caps .. ", " .. small .. " not)")
check(kb.letters.shift.label:GetText() == "SHIFT" and kb.letters.done.label:GetText() == "DONE", "SHIFT, SPACE, DELETE, DONE")
local f1 = q.label.font
check(f1 and f1[1] == C.KB_FONT and f1[2] == 17 and f1[3] == "OUTLINE", "letters bold: the game's font at 17 with an outline (" .. tostring(f1 and f1[2]) .. ")")
local fw = kb.letters.space.label.font
check(fw and fw[2] == 12 and fw[3] == "OUTLINE", "the words at 12, outlined")
check(q.w == 40 and q.h == 38 and kb.letters.space.w == 85, "keys 40 by 38, a wide key two and the gap (" .. tostring(q.w) .. ", " .. tostring(kb.letters.space.w) .. ")")
-- (by design since 2.5.0-beta12: a search that has words to suggest has their row between the line and the keys)
local chipsRow = (C.keyboard.suggest and C.KB_CHIP_H) and (C.KB_CHIP_H + C.KB_GAP) or 0
check(kb.w == 473 and kb.h == C.KB_PAD + C.KB_LINE_H + 8 + chipsRow + 5 * 38 + 4 * 5 + C.KB_PAD, "the keyboard 473 wide (" .. tostring(kb.w) .. " by " .. tostring(kb.h) .. ")")
check(kb.line.h == 36 and kb.text.font and kb.text.font[2] == 18, "a bigger line: 36 high, its text at 18")
-- faces
check(same(kb.letters.w.bgColor, C.KB_FACE) and same(kb.letters.w.borderColor, C.KB_EDGE), "a key: a dark face, a thin edge")
check(same(kb.letters.w.label.textColor, C.KB_TEXT), "its label warm white")
check(same(kb.letters.done.bgColor, C.KB_DONE_FACE) and same(kb.letters.done.borderColor, C.KB_DONE_EDGE), "Done in green")

------------------------------------------------------------------------
-- 2. The key you're on, lit by BagSmith
------------------------------------------------------------------------
local accent = { n.Skins:Color("accent") }
check(kb.chosen == q and same(q.bgColor, C.KB_CHOSEN_FACE) and same(q.label.textColor, C.KB_WHITE), "opened: q lit (a lighter face, a white label)")
local ring = kb.ring
local rp = ring and ring.points
check(ring and ring:IsShown() and rp[1] and rp[1][2] == q and rp[1][4] == -3 and rp[2][2] == q and rp[2][4] == 3, "a ring round it, a little outside its edge")
check(same(ring.borderColor, accent) and same(q.borderColor, accent), "in the Modern look: the accent color")
pad.select(kb, kb.letters.w)
check(kb.chosen == kb.letters.w and same(q.bgColor, C.KB_FACE) and same(kb.letters.w.bgColor, C.KB_CHOSEN_FACE), "moved on: the new key lit, the old one back to normal")
check(ring.points[1][2] == kb.letters.w, "the ring moves with it")
local enter = kb.letters.e.scripts.OnEnter
if enter then enter(kb.letters.e) end
check(enter ~= nil and kb.chosen == kb.letters.e, "the mouse over a key lights it too")
local realOn = n.Classic.IsOn
n.Classic.IsOn = function() return true end
pad.select(kb, kb.letters.r)
check(same(ring.borderColor, C.KB_GOLD) and same(kb.letters.r.borderColor, C.KB_GOLD), "in the Classic look: gold")
n.Classic.IsOn = realOn
pad.select(kb, kb.letters.r)

------------------------------------------------------------------------
-- 3. A flash when a key types; X and Y show on their keys
------------------------------------------------------------------------
pad.click()
check(s:GetText() == "r" and kb.letters.r.kbFlash and same(kb.letters.r.bgColor, accent) and same(kb.letters.r.label.textColor, C.KB_DARK), "A: typed, and the key flashes")
M.runTimers()
check(not kb.letters.r.kbFlash and same(kb.letters.r.bgColor, C.KB_CHOSEN_FACE), "a moment later: back to lit")
pad.press("PAD3")
check(s:GetText() == "" and kb.letters.delete.kbFlash, "X: deleted, and Delete flashes")
pad.release("PAD3"); M.runTimers()
tap("PAD4")
check(s:GetText() == " " and kb.letters.space.kbFlash, "Y: a space, and Space flashes")
M.runTimers()
tap("PAD3"); M.runTimers()
-- Shift: lit while on, even while it's the key you're on
pad.select(kb, kb.letters.shift); pad.click(); M.runTimers()
check(C.keyboard.shift and kb.letters.shift.kbLit and same(kb.letters.shift.label.textColor, accent), "Shift on: its word lit, even while you're on it")
pad.select(kb, kb.letters.a)
check(same(kb.letters.shift.bgColor, C.KB_LIT_FACE) and same(kb.letters.shift.borderColor, accent), "moved off: still lit")
pad.select(kb, kb.letters.shift); pad.click(); M.runTimers()
pad.select(kb, kb.letters.a)
check(not kb.letters.shift.kbLit and same(kb.letters.shift.bgColor, C.KB_FACE), "off: back to normal")

------------------------------------------------------------------------
-- 4. The line: what's typed, or a hint
------------------------------------------------------------------------
check(s:GetText() == "" and (kb.text:GetText() or ""):find("Search your bags", 1, true), "empty: a hint (Search your bags)")
check((kb.text:GetText() or ""):find("|cff" .. C.KB_HINT_COLOR, 1, true) ~= nil, "in a quieter color")
pad.select(kb, kb.letters.l); pad.click()
local line = kb.text:GetText() or ""
check(line:find("^l|c") and not line:find("Search your bags", 1, true), "typed: the text, then the caret (" .. line .. ")")
check(line:find("||", 1, true) ~= nil, "(the caret: a bar, written as the game needs it)")
pad.back(kb)
check(not kb:IsShown() and kb.chosen == nil and not kb.ring:IsShown(), "closed: nothing left lit")
s:SetText(""); M.runTimers()
-- a box that isn't a search: a plain hint
local host = CreateFrame("Frame", nil, UIParent); host:Show()
local nameBox = CreateFrame("EditBox", nil, host, "InputBoxTemplate"); nameBox:Show()
C:TypingBox(nameBox); pad.click(nameBox)
check((kb.text:GetText() or ""):find(C.KB_HINT_TYPE, 1, true), "a name box: Type here")
pad.back(kb)

------------------------------------------------------------------------
-- 5. The number pad, the same way
------------------------------------------------------------------------
local box = CreateFrame("EditBox", nil, host, "InputBoxTemplate")
box:SetNumeric(true); box:SetMaxLetters(3); box:Show()
C:TypingBox(box); pad.click(box)
local one = kb.numbers["1"]
check(kb.chosen == one and one.w == 64 and one.h == 46, "the number pad: keys 64 by 46, 1 lit to start")
check(one.label:GetText() == "1" and one.label.font[2] == 22 and kb.numbers.delete.label:GetText() == "DELETE", "digits at 22, DELETE and DONE in capitals")
check(kb.w == 232, "the pad 232 wide (" .. tostring(kb.w) .. ")")
check(same(kb.numbers.done.bgColor, C.KB_DONE_FACE), "Done in green")
check((kb.text:GetText() or "") ~= "" and not (kb.text:GetText() or ""):find("|cff" .. C.KB_HINT_COLOR, 1, true), "an empty number: just the caret, no hint")
pad.select(kb, kb.numbers["7"]); pad.click()
check(box:GetText() == "7" and kb.numbers["7"].kbFlash, "a digit typed, its key flashes")
tap("PAD3")
check(box:GetText() == "" and kb.numbers.delete.kbFlash, "X on the pad: its Delete flashes")
M.runTimers()
pad.back(kb)

------------------------------------------------------------------------
-- 6. The pieces, as written; the build
------------------------------------------------------------------------
local src = slurp("BagSmith/Core/Controller.lua")
local kk = src:match("local function kbKey%(.-\nend")
check(kk and not kk:find("ns.TextButton", 1, true) and kk:find('CreateFrame("Button", nil, f, "BackdropTemplate")', 1, true), "kbKey makes a plain button of BagSmith's own")
check(dofile("tests/plainwords.lua")(slurp("BagSmith/Frames/View.lua")):find('search.bsHint = function() return self.isBank and "Search your bank" or "Search your bags" end', 1, true), "the bank's search says Search your bank")
local toc = slurp("BagSmith/BagSmith.toc")
check((tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)\n") or 0) >= 11) or toc:find("## Version: 2%.5%.%d+\n") or toc:find("## Version: 2%.[6-9]") or toc:find("## Version: [3-9]%."), "the version: 2.5.0-beta11 or later")   -- (by design since 2.6.0-beta1: a later release too)   -- (by design since 2.5.0-beta20: any later beta, beta20 and on too)   -- (by design since 2.5.0-beta12: later betas)
local log = slurp("BagSmith/CHANGELOG.md")
local sec = log:match("## 2%.5%.0\n(.-)\n## 2%.4%.1") or ""
check(RELEASED_25 or sec:gsub("\n  ", " "):find("big, bold keys", 1, true), "the changelog: big, bold keys")   -- (by design since 2.5.0: RELEASED_25)
check(not sec:find("\226\128\148", 1, true), "no em dash in 2.5.0's notes")
