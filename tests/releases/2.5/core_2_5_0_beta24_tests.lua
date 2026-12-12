-- ======== 2.5.0-beta24: nine controller fixes from Shweep's own testing of beta23 ========
-- Shweep, testing beta23 with a controller (12 Dec), then "build":
-- 1. "can't get to the clear button in search, should we allow that?", "Clear key, but show me a mockup", on it "Yes,
--    I like A": Clear at the end of the keyboard's line (Core/Controller.lua: C.KB_WORDS.clear, C:KeyClear, C:KeyLayout,
--    C:KeyLinks).
-- 2. "if you get to a far edge, woudl a wraparound behavior be easy to do, this would apply everywere", then "Yes":
--    C:WrapTarget, in the line rule (C:LineWant), the tool rows (C:LinkTop), the list (C:Link) and the keyboard.
-- 3. "when currency panel is open you need to move somewhat down the bag before you can move left / right into it":
--    C:DrawerLines, by lines as the side tabs (2.5.0-beta23).
-- 4. "can't seem to select pins in curreny panel to toggle them on or off": a drawer row is the stop, Select pins it
--    (C:DrawerSelect), More Actions has the rest (C:CurrencyMenu), its small buttons passed over (C:PassDrawerRow).
-- 5. "in list view, can't seem to go down to get to anything in footer": C:BelowList, from the stops' own places.
-- 6. "in DE Helper, can't seem to Press Disenchant Anyway" / "I could get to the Disenchant Anyway button but pressing
--    it did nothing": two stops in the same place, the one on top (C:LinePick); after it, on to Disenchant.
-- 7. "when you open Gear Sets ... go straight past the Create Button": a note's buttons in the list area as its rows
--    (C:ListArea, C:AreaBelow); a Classic button's art never a stop (C:StopsIn).
-- 8. "weird glow around loot helper": the glow's shape from what the window wears (C:GlowShape).
-- 9. "with a long list like you see here, it feels awkward to get to the Destroy / Protect buttons": the Loot Helper's
--    Select on a way takes the controller to its button (MR:Paint, onPick), Up from it back to the way (f.ctlLinks).

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local function nm(N, b) if b == true then return "held" elseif b == nil then return "nothing" end return N.name(b) end
local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end

------------------------------------------------------------------------
-- 1. The keyboard's Clear
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local V, C = n.Window.main, n.Controller
	C:TypeIn(V.search); settle(M, 3)
	local kb = C.kb
	local clear = kb and kb.clear
	check(clear and clear:IsShown() and clear.label.text == "CLEAR", "Clear shows on the keyboard (" .. tostring(clear and clear.label.text) .. ")")
	local p = clear and clear.points and clear.points[1]
	check(p and p[1] == "TOPRIGHT" and p[2] == kb and clear:GetHeight() == C.KB_LINE_H and clear:GetWidth() == C.KB_CLEAR_W, "at the line's right end, as tall as the line, two keys wide")
	local lp = kb.line.points and kb.line.points[2]
	check(lp and lp[1] == "TOPRIGHT" and lp[2] == -(C.KB_PAD + C.KB_CLEAR_W + C.KB_GAP), "the line ends where Clear starts")
	check(clear.kbText == C.KB_DIM, "dimmed while there's nothing to clear")
	C:KeySet("linen cloth"); settle(M, 2)
	check(clear.kbText ~= C.KB_DIM, "lit once there's something to clear")
	C:KeyChosen(clear)
	C:KeyPressed("clear", clear); settle(M, 2)
	check((V.search:GetText() or "") == "", "Clear: the search emptied in one press (" .. tostring(V.search:GetText()) .. ")")
	check(kb:IsShown() and C.keyboard.open, "the keyboard stays open")
	clear.kbFlash = nil; C:KeyLook(clear)   -- (its flash over)
	check(clear.kbText == C.KB_DIM, "and Clear dims again")
	-- the mouse too
	C:KeySet("abc"); pad.click(clear); settle(M, 2)
	check((V.search:GetText() or "") == "", "a click on it clears too")
	-- the links: no suggestions, the top row's Up to Clear; Clear down to the key under it, round up to Done
	C:KeySet(""); settle(M, 2); C:KeyLinks(kb)
	local all = true
	for _, id in ipairs(C.KB_LETTERS[1]) do if pad.go(kb.letters[id], "up") ~= clear then all = false end end
	check(all, "nothing suggested: Up from the top row reaches Clear")
	local cd = pad.go(clear, "down")
	check(cd == kb.letters["9"] or cd == kb.letters["0"], "Down from Clear: a key under it, 9 or 0 (" .. nm(N, cd) .. ")")
	check(pad.go(clear, "up") == kb.letters["done"], "Up from Clear: round to Done, at the bottom of its column (" .. nm(N, pad.go(clear, "up")) .. ")")
	-- with suggestions: their Up goes to Clear, Clear's Down to the last of them
	C:KeySet("l"); settle(M, 2); C:KeyLinks(kb)
	local chips = {}
	for _, c in ipairs(kb.chips) do if c:IsShown() and c.kbWord then chips[#chips + 1] = c end end
	check(#chips > 0, "(setup) suggestions for l")
	local up = #chips > 0
	for _, c in ipairs(chips) do if pad.go(c, "up") ~= clear then up = false end end
	check(up and pad.go(clear, "down") == chips[#chips], "with suggestions: Up from any of them to Clear, Clear down to the last")
	pad.back(kb); settle(M)
	-- a name box: Clear starts it with a capital again
	local host = CreateFrame("Frame", nil, UIParent); host:Show()
	local plain = CreateFrame("EditBox", nil, host, "InputBoxTemplate"); plain:Show()
	C:TypingBox(plain); C:TypeIn(plain); settle(M, 2)
	C:KeySet("bandage"); C.keyboard.shift = false
	C:KeyPressed("clear", kb.clear)
	check((plain:GetText() or "") == "" and C.keyboard.shift == true, "a name box: cleared, and Shift on again, as when it opens empty")
	pad.back(kb); settle(M)
	-- the number pad: Clear a number key wide, the top row's Up to it
	local num = CreateFrame("EditBox", nil, host, "InputBoxTemplate"); num:Show(); num.bsNumeric = true
	C:TypingBox(num); C:TypeIn(num); settle(M, 2)
	check(kb.clear:IsShown() and kb.clear:GetWidth() == C.KB_CLEAR_NUM_W, "the number pad: Clear, a number key wide")
	C:KeySet("42"); C:KeyPressed("clear", kb.clear)
	check((num:GetText() or "") == "", "it clears the number")
	C:KeyLinks(kb)
	check(pad.go(kb.numbers["1"], "up") == kb.clear and pad.go(kb.numbers["3"], "up") == kb.clear, "the number pad's top row: Up to Clear")
	pad.back(kb); settle(M)
	-- the notes and the strip keep their words
	check(C.KB_WORDS.clear == "Clear", "its word: Clear")
	check((n.errors or 0) == 0, "Clear: no errors")
end

------------------------------------------------------------------------
-- 2. Wraparound
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local V, C = n.Window.main, n.Controller
	-- the rule alone: round to the far end of the same row or column, only where nothing lies that way
	local function st(name, x, y) return { b = { name = name }, x = x, y = y, w = 20, h = 20 } end
	local a, b, c = st("a", 0, 0), st("b", 40, 0), st("c", 80, 0)
	check(C:WrapTarget(c, "RIGHT", { a, b, c }).name == "a" and C:WrapTarget(a, "LEFT", { a, b, c }).name == "c", "a row: Right from its last to its first, Left from its first to its last")
	check(C:WrapTarget(b, "RIGHT", { a, b, c }) == nil, "not from the middle (something lies that way)")
	local d = st("d", 120, 25)   -- right of c and a little up: within the game's own 45 degrees
	check(C:WrapTarget(c, "RIGHT", { a, b, c, d }) == nil, "something within the game's own 45 degrees that way: no round (its guess goes there)")
	local top, mid, low = st("top", 0, 100), st("mid", 0, 50), st("low", 0, 0)
	check(C:WrapTarget(low, "DOWN", { top, mid, low }).name == "top" and C:WrapTarget(top, "UP", { top, mid, low }).name == "low", "a column: Down from its bottom to its top, Up from its top to its bottom")
	local lone = st("lone", 300, 300)
	check(C:WrapTarget(lone, "LEFT", { lone, a }) == nil, "nothing else on its line: no round")
	-- the keyboard: along a row, round
	C:TypeIn(V.search); settle(M, 3)
	local kb = C.kb
	C:KeyLinks(kb)
	check(pad.go(kb.letters["0"], "right") == kb.letters["1"] and pad.go(kb.letters["1"], "left") == kb.letters["0"], "the keyboard: Right from 0 round to 1, Left from 1 round to 0")
	check(pad.go(kb.letters["p"], "right") == kb.letters["q"] and pad.go(kb.letters["q"], "left") == kb.letters["p"], "and Q to P, P to Q")
	pad.back(kb); settle(M)
	-- the bags: the toolbar's lowest row, round at its ends where nothing lies that way
	C:Link(V, true); settle(M, 3)
	local rows = C:TopRows(V)
	local low2 = rows[#rows]
	local first, last = low2[1].b, low2[#low2].b
	local l, r = pad.go(first, "left"), pad.go(last, "right")
	check((l == last or l == true) and (r == first or r == true) and (l == last or r == first), "the tool row's ends: round to the other end (" .. nm(N, l) .. ", " .. nm(N, r) .. ")")
	-- the sweep: wraps by design, nothing else
	S.check("bags with wraparound", N, V.frame, C:FirstItem(V), V)
	-- a yes/no question: Right from Yes round to Cancel
	local okAsk = pcall(function() n.Confirm(V.frame, "Wrap?", function() end) end); settle(M, 3)
	local ask = _G.BagSmithConfirm or (n.confirmFrame)
	if okAsk and ask and ask:IsShown() then
		local yes, no = ask.yes or ask.ok, ask.no or ask.cancel
		if yes and no then
			check(pad.go(yes, "right") == no or pad.go(no, "right") == yes, "a question's two buttons: round from one to the other")
		end
		pad.back(ask); settle(M)
	end
	check((n.errors or 0) == 0, "wraparound: no errors")
end

------------------------------------------------------------------------
-- 3 and 4. The Currency Drawer: reached from every row; Select pins
------------------------------------------------------------------------
local ITEMS = {}
for i = 1, 14 do ITEMS[#ITEMS + 1] = { id = 200 + i, name = "Cloth " .. i, q = 1, count = 1, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 1 } end
for i = 1, 2 do ITEMS[#ITEMS + 1] = { id = 100 + i, name = "Food " .. i, q = 1, count = 1, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 1 } end
local function rect(b) local l, bt, w, h = b:GetRect(); return l and { b = b, x = l, w = w, h = h, my = bt + h / 2 } or nil end
do
	local n, M, pad, N = S.boot({ skin = "modern" }, ITEMS)
	local V, C = n.Window.main, n.Controller
	n.Drawer:Show(); settle(M, 6)
	C:Link(V, true); settle(M, 3)
	local D = n.Drawer.frame
	local side = n.Drawer.side
	local dir = side == "left" and "left" or "right"
	local isDrawer = {}
	local drawerStops = {}
	for _, s in ipairs(C:StopsIn(D)) do isDrawer[s.b] = true; drawerStops[#drawerStops + 1] = s end
	-- every row's end toward the drawer leads into it (the tester's rows "somewhat down the bag" first)
	local els = C:Elements(V)
	local ends, into = 0, 0
	for _, e in ipairs(els) do
		if C:AtRowEdge(els, e, side) then
			ends = ends + 1
			if isDrawer[pad.go(e.b, dir)] then into = into + 1 end
		end
	end
	check(ends > 2 and into == ends, ("every row's end toward the drawer goes into it (%d of %d)"):format(into, ends))
	-- and the one on its line where one is: the first rows beside the drawer's rows
	local r1 = rect(D.rows[1])
	local onLine
	for _, e in ipairs(els) do
		if C:AtRowEdge(els, e, side) then
			local r = rect(e.b)
			if r and math.abs(r.my - r1.my) <= math.max(r.h, r1.h) / 2 then onLine = e.b end
		end
	end
	check(onLine and pad.go(onLine, dir) == D.rows[1], "a row level with the drawer's first currency: to that currency")
	-- the drawer's rows lead back into the bags
	local back = pad.go(D.rows[1], dir == "left" and "right" or "left")
	check(back and back ~= true and (back.rec ~= nil or back.laneId ~= nil), "the drawer's row back into the bags (" .. nm(N, back) .. ")")
	-- the small buttons passed over: the row is the stop
	local passed = true
	for _, r in ipairs(D.rows) do
		for _, k in ipairs({ "star", "up", "down", "remove" }) do if r[k] and not pad.ignored[r[k]] then passed = false end end
	end
	check(passed, "each row's pin, arrows and x are passed over with a controller")
	-- Select pins and unpins; the choice follows the currency to its new place
	local row = D.rows[2]
	local key = row.key
	check(not n.Currency:IsFavorite(key), "(setup) " .. tostring(key) .. " not pinned")
	pad.select(V.frame, row)
	check(C.SelectLabel() == "Pin", "Select says Pin (" .. tostring(C.SelectLabel()) .. ")")
	row:OnSmartNavClick(); settle(M, 2)
	check(n.Currency:IsFavorite(key), "Select pins it")
	local now = pad.current
	check(now and now.key == key, "and the choice is on it in its new place, under Pinned (" .. nm(N, now) .. ")")
	check(C.SelectLabel() == "Unpin", "Select now says Unpin")
	now:OnSmartNavClick(); settle(M, 2)
	check(not n.Currency:IsFavorite(key), "Select again unpins it")
	-- More Actions: Pin, and for a pinned one Move Up, Move Down; Stop Tracking for a tracked item
	local cur = pad.current
	check(C:MoreKind(V, cur) == "currency", "More Actions has a menu on a currency")
	local m = C:CurrencyMenu(V, cur)
	local texts = {}
	for _, r in ipairs((m and m.rows) or {}) do if r:IsShown() and r.text then texts[#texts + 1] = r.text:GetText() end end
	check(has(texts, "Pin to Footer"), "its menu: Pin to Footer (" .. table.concat(texts, ", ") .. ")")
	if m then m:Hide() end
	local pinKey = cur.key
	n.Currency:ToggleFavorite(pinKey); n.Drawer:Refresh(); settle(M, 2)
	local pinnedRow
	for _, r in ipairs(D.rows) do if r:IsShown() and r.key == pinKey then pinnedRow = r end end
	m = C:CurrencyMenu(V, pinnedRow)
	texts = {}
	for _, r in ipairs((m and m.rows) or {}) do if r:IsShown() and r.text then texts[#texts + 1] = r.text:GetText() end end
	check(has(texts, "Unpin") and has(texts, "Move Up") and has(texts, "Move Down"), "a pinned one: Unpin, Move Up, Move Down (" .. table.concat(texts, ", ") .. ")")
	if m then m:Hide() end
	S.check("bags with the drawer, wraparound", N, V.frame, C:FirstItem(V), V)
	check((n.errors or 0) == 0, "the drawer: no errors")
end

------------------------------------------------------------------------
-- 5. Down from the list's last row, the list scrolled or not
------------------------------------------------------------------------
for _, view in ipairs({ "list", "icons" }) do
	local n, M, pad, N = S.boot({ skin = "modern", view = view, fixH = 300 })
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	check((V:ScrollRange() or 0) > 0, "(setup) " .. view .. ": the list scrolls")
	local last
	for _, e in ipairs(C:Elements(V)) do if not last or e.y > last.y or (e.y == last.y and e.x < last.x) then last = e end end
	local function below(t)
		if not (t and t ~= true and t.GetRect) then return false end
		local _, bt, _, h = t:GetRect()
		local okB, low = pcall(V.scroll.GetBottom, V.scroll)
		return okB and low and bt + h <= low + 1
	end
	local d0 = pad.go(last.b, "down")
	check(below(d0), view .. ": Down from the last row, read with it out of sight, goes under the list (" .. nm(N, d0) .. ")")
	pad.select(V.frame, last.b); settle(M, 3)
	check((V.scroll:GetVerticalScroll() or 0) > 0 and below(pad.go(last.b, "down")), view .. ": scrolled down to it: still under the list")
end

------------------------------------------------------------------------
-- 7. An empty Gear Sets tab: Create Gear Set as the list's row
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, pad, N = S.boot({ skin = skin, view = "icons" })
	local V, C = n.Window.main, n.Controller
	n.GearSets.Available = function() return true end
	n.GearSets.Sets = function() return {} end
	V:SetSheet("GearSets"); n:RefreshViews(true); settle(M, 8)
	C:Link(V, true); settle(M, 3)
	local btn = V.gsNote and V.gsNote.btn
	check(btn and btn:IsShown() and #C:Elements(V) == 0, skin .. ": (setup) an empty Gear Sets tab, Create Gear Set showing")
	local rows = C:TopRows(V)
	local all = true
	for _, e in ipairs(rows[#rows] or {}) do if pad.go(e.b, "down") ~= btn then all = false end end
	check(all, skin .. ": Down from every button of the lowest tool row reaches Create Gear Set")
	local up = pad.go(btn, "up")
	local inTop = false
	for _, e in ipairs(rows[#rows] or {}) do if e.b == up then inTop = true end end
	check(inTop, skin .. ": its Up back to the tool row (" .. nm(N, up) .. ")")
	local down = pad.go(btn, "down")
	check(down and down ~= true and down ~= btn, skin .. ": its Down on under the list (" .. nm(N, down) .. ")")
	S.check(skin .. ": the empty Gear Sets tab", N, V.frame, rows[#rows][1].b, V)
	-- (a Classic button's art laid over it is never a stop)
	local art = false
	for _, s in ipairs(C:StopsIn(V.frame)) do if s.b.bsArt then art = true end end
	check(not art, skin .. ": no Classic art among the stops")
end

------------------------------------------------------------------------
-- 6. Disenchant Anyway: the stop on top
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local C = n.Controller
	-- the rule alone: two stops in the same place, the higher one
	local under, over = CreateFrame("Button", nil, UIParent), CreateFrame("Button", nil, UIParent)
	under:SetFrameLevel(5); over:SetFrameLevel(10)
	local from = { b = CreateFrame("Button", nil, UIParent), x = 200, y = 0, w = 40, h = 20 }
	local s1, s2 = { b = under, x = 100, y = 0, w = 40, h = 20 }, { b = over, x = 100, y = 0, w = 40, h = 20 }
	check(C:LinePick(from, "LEFT", { s1, s2, from }) and C:LinePick(from, "LEFT", { s1, s2, from }).b == over, "two stops in the same place: the one on top, found second")
	check(C:LinePick(from, "LEFT", { s2, s1, from }).b == over, "and found first")
	-- the Disenchant Helper: Disenchant Anyway over the greyed Disenchant button
	n.db.deEnabled = true; _G.IsSpellKnown = function(id) return id == 13262 end
	local DE = n.Disenchant
	pcall(function() DE:Show() end)
	_G.IsSpellKnown = nil
	settle(M, 3)
	local f = DE.frame
	local b = DE:Button()
	-- as with a held-back piece in the panel: the button greyed, Disenchant Anyway over it, Skip beside it
	f.cur:Show(); b:Show(); b:Disable(); f.offer:Show(); f.skip:Show()
	f.skip:ClearAllPoints(); f.skip:SetPoint("LEFT", f.offer, "RIGHT", 6, 0)
	settle(M, 2)
	check(f.offer:GetFrameLevel() > b:GetFrameLevel(), "(setup) Disenchant Anyway lies over the Disenchant button")
	C:LinkLines(f)
	check(pad.go(f.skip, "left") == f.offer, "Left from Skip: Disenchant Anyway, not the greyed button under it (" .. nm(N, pad.go(f.skip, "left")) .. ")")
	local toB = false
	for _, l in pairs(pad.links) do for _, t in pairs(l) do if t == b then toB = true end end end
	check(not toB, "nothing leads to the greyed button under it")
	-- after it: on to the Disenchant button in that place
	local targeted
	local realT = C.TargetIn
	C.TargetIn = function(_, fr, btn) targeted = btn end
	local realOffer = DE.CanOffer
	DE.CanOffer = function() return "yes" end
	local realHeld = DE.HeldNow
	DE.HeldNow = function(_, e) return e end
	DE.view = "list"; DE.IsOpen = function() return true end
	pcall(DE.OfferAnyway, DE, { rec = { guid = "g1" }, itemID = 7001, held = "keep", name = "Boots" }, true)
	C.TargetIn, DE.CanOffer, DE.HeldNow = realT, realOffer, realHeld
	check(targeted == b, "pressed: the controller moves onto the Disenchant button in that place")
end

------------------------------------------------------------------------
-- 8. The glow's shape: what the window wears
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local C = n.Controller
	local shown, hidden = CreateFrame("Frame", nil, UIParent), CreateFrame("Frame", nil, UIParent)
	hidden:Hide()
	check(C:GlowShape({ layoutType = "PortraitFrameTemplate", PortraitContainer = shown }) == "PortraitFrameTemplate", "a window frame with its portrait: the portrait's shape")
	check(C:GlowShape({ layoutType = "PortraitFrameTemplate", PortraitContainer = hidden }) == "ButtonFrameTemplateNoPortrait", "its portrait hidden: the game's own shape for that border")
	check(C:GlowShape({ layoutType = "Dialog" }) == "Dialog", "a dialog border: the dialog's")
	check(C:GlowShape({ NineSlice = {} }) == "PortraitFrameTemplate", "(nothing known: as before)")
	-- the Loot Helper in Classic, its frame from the game's template, its portrait hidden
	local realCreate = _G.CreateFrame
	_G.CreateFrame = function(kind, name, parent, template)
		local f = realCreate(kind, name, parent, template)
		if template == "PortraitFrameTemplate" then
			f.layoutType = "PortraitFrameTemplate"
			f.NineSlice = realCreate("Frame", nil, f)
			f.PortraitContainer = realCreate("Frame", nil, f)
			f.TitleContainer = realCreate("Frame", nil, f); f.TitleContainer.TitleText = f.TitleContainer:CreateFontString()
		end
		return f
	end
	n.db.skin = "classic"
	local ok = pcall(function() n.MakeRoom:Show() end); settle(M, 4)
	_G.CreateFrame = realCreate
	local h = n.MakeRoom.frame
	local st = h and h.classicState
	local chrome = st and st.chrome
	check(ok and chrome and chrome.PortraitContainer and not chrome.PortraitContainer:IsShown(), "(setup) the Loot Helper in Classic: the game's window frame, its portrait hidden")
	local face = h and h.ctlFace
	if face then C:ShowGlow(face, true) end
	local holder = face and face.ctlGlowHolders and face.ctlGlowHolders.classic
	check(holder and holder.layoutType == "ButtonFrameTemplateNoPortrait", "its glow: the shape for a frame without a portrait (" .. tostring(holder and holder.layoutType) .. ")")
end

------------------------------------------------------------------------
-- 9. The Loot Helper: Select on a way, on to its button; Up back
------------------------------------------------------------------------
local loot = {}
_G.GetNumLootItems = function() return #loot end
_G.GetLootSlotType = function(i) return loot[i] and 1 or 0 end
_G.GetLootSlotLink = function(i) return loot[i] and ("|Hitem:" .. loot[i].id .. ":0|h[" .. loot[i].name .. "]|h") end
_G.GetLootSlotInfo = function(i) local l = loot[i]; if l then return "icon", l.name, l.qty or 1, nil, l.q or 1 end end
_G.LootSlot = function() end
do
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 4; for b = 1, 5 do M.sizes[b] = 0 end
	M.put(0, 1, { id = 9701, name = "Broken Fang", q = 0, class = 15, subclass = 0, price = 3 })
	M.put(0, 2, { id = 9702, name = "Linen Belt", q = 1, class = 4, subclass = 1, price = 22, equip = "INVTYPE_WAIST" })
	M.put(0, 3, { id = 9703, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, price = 1 })
	M.put(0, 4, { id = 9703, name = "Linen Cloth", q = 1, count = 7, stack = 20, class = 7, subclass = 5, price = 1 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", makeRoom = true, makeRoomValue = "vendor" } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local realInfo = C_Item.GetItemInfo
	C_Item.GetItemInfo = function(id)
		local num = tonumber(tostring(id):match("item:(%d+)")) or id
		if num == 9710 then return "Shiny Ring", nil, 2, nil, nil, nil, nil, 1, nil, nil, 500 end
		return realInfo(id)
	end
	_G.LootFrame = CreateFrame("Frame", "LootFrame", UIParent); LootFrame.GetRight = function() return 300 end; LootFrame.GetTop = function() return 700 end
	LootFrame:Show(); loot = { { id = 9710, name = "Shiny Ring", q = 2 } }; M.fire("LOOT_OPENED"); settle(M, 3)
	local C = n.Controller
	local h = n.MakeRoom.frame
	check(h and h:IsShown() and h.act:IsShown(), "(setup) the Loot Helper, a way to make room and its button")
	local other
	for _, list in ipairs({ h.destroyRows or {}, h.combineRows or {} }) do
		for _, r in ipairs(list) do if r:IsShown() and r.choosable and not r.dotFill:IsShown() then other = other or r end end
	end
	check(other ~= nil, "(setup) another way, not chosen")
	pad.target = nil
	pad.select(h, other); pad.click(other); settle(M, 2)
	check(other.dotFill:IsShown(), "Select on it chooses it, as before")
	check(pad.target == h.act, "and takes the controller on to the button that does it (" .. tostring(h.act.label and h.act.label.text) .. ")")
	C:LinkLines(h)
	check(pad.go(h.act, "up") == other, "Up from that button goes back to the way chosen, not the list's last row")
	if h.protect:IsShown() then check(pad.go(h.protect, "up") == other, "and from Protect") end
	-- Select on the way already chosen: on to the button too
	pad.target = nil; pad.click(other); settle(M, 2)
	check(pad.target == h.act, "Select on the way already chosen: on to the button as well")
	check(not h.act.armed, "nothing armed yet: a Destroy still asks on its own button, twice")
	check((n.errors or 0) == 0, "the Loot Helper: no errors")
end

------------------------------------------------------------------------
-- The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	for _, words in ipairs({ "Clear", "round to the other end", "Currency Drawer", "pin", "footer", "Disenchant Anyway", "Create Gear Set", "Loot Helper" }) do
		check(flat:find(words, 1, true) ~= nil, "the notes mention: " .. words)
	end
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(toc:find("## Version: 2.5.0-beta24", 1, true) ~= nil, "the version: 2.5.0-beta24")
end
