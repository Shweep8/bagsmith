-- ======== 2.6.0-beta1: other characters' bags, Library Books by ID, Modern's gamepad glow, ItemTree's View ========
-- (1) A player on Discord: "Is there a way to see what size bags your alts have equipped? I had a bag drop tonight and I
-- couldn't figure out who needed it the most." Shweep: "showing bag bar in a read only as you swap between alts", and "as
-- for bag picture - shouldn't we be pulling that w/ the ID?". Core/Init.lua: ns:BagItemID. Core/Scanner.lua: each saved
-- bag's id. Frames/BagBar.lua: BB:FillAlt, BB:AltIcon, BB:NameIcons, BB:AltFree, BB:AltTooltip, BB:AltFreeTooltip, the
-- slots' guards. Frames/View.lua: the bag bar button with another character picked.
-- (2) Shweep: "as for library should treat IDs as primary w/ our current solution as a back for any future books".
-- Core/Classify.lua: ns.LIBRARY_BOOK_IDS (the 40 books; Librarian's list), ns:IsLibraryBook, ns:Categorize. CREDITS.txt.
-- (3) Shweep: "in gamepad mode I've noticed the highlight for modern has these weird corners that make no sense on any
-- window when it is in focus", then "use the game's color". Core/Controller.lua: C:ModernGlow, C:FocusColor, GlowLook.
-- (4) Shweep, after his note to ItemTree's author: "a bridge to support item tree once they make that change". Core/
-- Controller.lua: C:ItemTreeTakesView, and the View button's search in C:ShoulderUse.
-- (5) The changelog and the version.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function settle(M) for _ = 1, 6 do M.runTimers() end end
local function deep(t) if type(t) ~= "table" then return t end local o = {}; for k, v in pairs(t) do o[k] = deep(v) end return o end
local function plain(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- o.pad: the Controller UI (on); o.skin; o.stock(M); o.tips: item id -> tooltip lines
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local pad = o.pad and dofile("tests/controller.lua")(M, { on = true }) or nil
	M.sizes[0] = 16
	M.sizes[1] = 10
	M.bagNames = M.bagNames or {}
	M.bagNames[1] = "Linen Bag"
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	if o.stock then o.stock(M) end
	local tips = o.tips or {}
	_G.C_TooltipInfo = { GetHyperlink = function(link)
		local id = tonumber(tostring(link):match("item:(%d+)"))
		return id and tips[id] or { lines = {} }
	end }
	_G.GetInventoryItemID = function(_, inv) if inv == 20 then return 4245 end return nil end   -- bag 1: a Linen Bag (4245 for the set)
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", view = "icons", grp = "type", bagBar = true } }, whatsNewSeen = "2.5.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); settle(M)
	return n, M, pad
end
local function recOf(n, id) for _, r in ipairs(n.items or {}) do if r.itemID == id then return r end end end

------------------------------------------------------------------------
-- 1. Library Books: by ID first, the tooltip's words for a book not on the list
------------------------------------------------------------------------
do
	local BOOK_ID = 220348   -- Everyday Etiquette, on the list
	local OTHER_ID = 215820   -- Mummies: A Guide to the Unsavory Undead, on the list
	local NEW_ID = 999001     -- a book added after the list (its tooltip says so)
	local n, M = boot({
		stock = function(MM)
			MM.put(0, 2, { id = BOOK_ID, name = "Everyday Etiquette", q = 1, count = 1, class = 15, subclass = 1, type = "Miscellaneous", sub = "Reagent", bind = 1 })
			MM.put(0, 3, { id = OTHER_ID, name = "Mummies: A Guide to the Unsavory Undead", q = 1, count = 1, class = 15, subclass = 4, type = "Miscellaneous", sub = "Other", bind = 1 })
			MM.put(0, 4, { id = NEW_ID, name = "A Brand New Book", q = 1, count = 1, class = 15, subclass = 1, type = "Miscellaneous", sub = "Reagent", bind = 1 })
			MM.put(0, 5, { id = 17031, name = "Rune of Teleportation", q = 1, count = 5, class = 15, subclass = 1, type = "Miscellaneous", sub = "Reagent" })
		end,
		tips = { [999001] = { lines = { { leftText = "A Brand New Book" }, { leftText = "A fine addition to any library's collection." } } } },
	})
	local count = 0
	for id, v in pairs(n.LIBRARY_BOOK_IDS) do if type(id) == "number" and v == true then count = count + 1 end end
	check(count == 40, "the list: all 40 library books by item ID (" .. count .. ")")
	check(n.LIBRARY_BOOK_IDS[203754] and n.LIBRARY_BOOK_IDS[228140] and n.LIBRARY_BOOK_IDS[220348], "with the first, the last and Everyday Etiquette on it")
	settle(M)
	check(recOf(n, BOOK_ID) and recOf(n, BOOK_ID).cat == "LibraryBooks", "a book on the list: Library Books, by its ID")
	check(recOf(n, OTHER_ID) and recOf(n, OTHER_ID).cat == "LibraryBooks", "one the game types Miscellaneous: Other (not a reagent), with no tooltip read: Library Books too")
	check(recOf(n, NEW_ID) and recOf(n, NEW_ID).cat == "LibraryBooks", "a book not on the list, its tooltip saying so: Library Books (the words, as the fallback)")
	check(recOf(n, 17031) and recOf(n, 17031).cat == "Reagents", "an ordinary reagent stays in Reagents")
	check(n:IsLibraryBook({ itemID = BOOK_ID }) == true, "IsLibraryBook: true by the ID alone, without a tooltip")
	check(n:IsLibraryBook("not a record") == false and n:IsLibraryBook(nil) == false, "IsLibraryBook: nothing but a record answers no")
	local src = slurp("BagSmith/Core/Classify.lua")
	local isb = src:match("function ns:IsLibraryBook%(rec%).-\nend") or ""
	local idAt, wordsAt = isb:find("LIBRARY_BOOK_IDS", 1, true), isb:find("TooltipHas", 1, true)
	check(idAt and wordsAt and idAt < wordsAt, "the ID is asked before the tooltip's words")
	check(slurp("BagSmith/CREDITS.txt"):find("Librarian (by thoriphes, MIT licensed)", 1, true), "CREDITS names where the IDs come from")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. ItemTree's View: passed on only while its window is open and it counts the window as bags
------------------------------------------------------------------------
do
	local n, M, pad = boot({ pad = true })
	n.Window:Show(); settle(M)
	-- (by design since 2.7.1-beta2: View is BagSmith's search only with View Button Opens Search on; the bridge is about that case)
	n:Set("ctlViewSearch", true)
	local C, V = n.Controller, n.Window.main
	local cloth
	for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and b.rec.itemID == 2589 then cloth = b end end
	check(cloth ~= nil, "(setup) the bags show the cloth")
	pad.select(V.frame, cloth)
	check(C:ItemTreeTakesView(V) == false, "no ItemTree: View is BagSmith's")
	local shown, counts = false, {}
	local win = { IsShown = function() return shown end }
	_G.ItemTreeAPI = { version = 1, GetWindow = function() return win end }
	_G.ItemTree = { UI = { Frame = { PadIsBag = function(f) return counts[f] == true end } } }
	check(C:ItemTreeTakesView(V) == false, "ItemTree's window closed: BagSmith's")
	shown = true
	check(C:ItemTreeTakesView(V) == false, "its window open, our window not on its list (as ItemTree 1.4.5): BagSmith's")
	pad.kept = {}
	pad.press("PADBACK"); pad.release("PADBACK")
	check(C.keyboard and C.keyboard.open and pad.kept[1] == "down PADBACK", "so View still opens BagSmith's search")
	if C.keyboard and C.keyboard.open then C:KeyBack() end
	settle(M)
	counts[V.frame] = true
	check(C:ItemTreeTakesView(V) == true, "its window open, our window on its list: ItemTree's")
	pad.select(V.frame, cloth)
	pad.kept = {}
	pad.press("PADBACK"); pad.release("PADBACK")
	check(not (C.keyboard and C.keyboard.open) and pad.kept[1] == nil, "so View goes on to ItemTree: no keyboard, the press not kept")
	shown = false
	pad.kept = {}
	pad.press("PADBACK"); pad.release("PADBACK")
	check(C.keyboard and C.keyboard.open and pad.kept[1] == "down PADBACK", "its window closed again: View is BagSmith's search again")
	if C.keyboard and C.keyboard.open then C:KeyBack() end
	-- anything odd about ItemTree: BagSmith's
	shown = true
	_G.ItemTree.UI.Frame.PadIsBag = function() error("renamed inside") end
	check(C:ItemTreeTakesView(V) == false, "its check raising an error: BagSmith's")
	_G.ItemTree.UI.Frame.PadIsBag = nil
	check(C:ItemTreeTakesView(V) == false, "its check gone: BagSmith's")
	_G.ItemTree.UI.Frame.PadIsBag = function() return "yes" end
	check(C:ItemTreeTakesView(V) == false, "an answer that isn't true: BagSmith's")
	_G.ItemTreeAPI.GetWindow = function() error("no window") end
	_G.ItemTree.UI.Frame.PadIsBag = function() return true end
	check(C:ItemTreeTakesView(V) == false, "its window can't be asked: BagSmith's")
	_G.ItemTreeAPI, _G.ItemTree = nil, nil
	check((n.errors or 0) == 0, "no errors")
	local src = slurp("BagSmith/Core/Controller.lua")
	local f = src:match("function C:ItemTreeTakesView%(view%).-\nend") or ""
	check(not f:find("rawset", 1, true) and not f:find("[%a_]+%.[%w_]+%s*=%s"), "it only reads ItemTree: nothing of ItemTree's is written")
	check(f:find("pcall(isBag, view.frame)", 1, true) and f:find("pcall(api.GetWindow)", 1, true), "every ItemTree call guarded")
end

------------------------------------------------------------------------
-- 3. Modern's glow: BagSmith's own edge, in the game's focus color and opacity
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, pad = boot({ pad = true, skin = skin })
	n.Window:Show(); settle(M)
	local C, V = n.Controller, n.Window.main
	local cloth
	for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and b.rec.itemID == 2589 then cloth = b end end
	pad.select(V.frame, cloth)
	check(V.ctlFocused and V.ctlGlow and V.ctlGlow:IsShown(), skin .. ": (setup) the bags have the gamepad and glow")
	local look = C:GlowLook(V)
	if skin == "modern" then
		local g = V.ctlGlow
		check(look == "modern" and g == V.ctlGlows.modern and g.bsModernGlow, "modern: the glow is BagSmith's own")
		check(V.ctlGlowHolders.modern.layoutType == nil, "modern: no game frame shape named (the diamond dialog ring is gone)")
		check(g.borderColor and math.abs(g.borderColor[1] - 1) < 1e-6 and math.abs(g.borderColor[2] - 0.9) < 1e-6 and math.abs(g.borderColor[3] - 0.4) < 1e-6,
			"modern: no color chosen in the game: gold, as the game's own glow")
		check(math.abs(g:GetAlpha() - 1) < 1e-6, "modern: full opacity")
		-- the game's settings: blue, half opacity
		_G.C_CVar.GetCVar = function(k) if k == "GamepadFocusStateColor" then return "3" elseif k == "GamepadFocusStateOpacity" then return "0.5" end end
		g:Hide(); C:ShowGlow(V, true)
		check(g.borderColor and math.abs(g.borderColor[1] - 0.3) < 1e-6 and math.abs(g.borderColor[3] - 1) < 1e-6 and math.abs(g:GetAlpha() - 0.5) < 1e-6,
			"modern: the game's Blue at half opacity: the glow follows")
		_G.C_CVar.GetCVar = function(k) if k == "GamepadFocusStateColor" then return "9" elseif k == "GamepadFocusStateOpacity" then return "7" end end
		local onShow = g:GetScript("OnShow")
		g:SetScript("OnShow", nil)   -- (already showing: the game runs no OnShow, so ShowGlow itself recolors)
		C:ShowGlow(V, true)
		g:SetScript("OnShow", onShow)
		check(math.abs(g.borderColor[2] - 0.9) < 1e-6 and math.abs(g:GetAlpha() - 1) < 1e-6, "modern: values the game doesn't have: gold, full")
		_G.C_CVar.GetCVar = nil
		local p1 = { g:GetPoint(1) }
		check(C.MODERN_GLOW_OUT >= 2 and C.MODERN_GLOW_OUT <= 8 and p1[4] == -C.MODERN_GLOW_OUT and p1[5] == C.MODERN_GLOW_OUT, "modern: just outside the window's edge (" .. tostring(p1[4]) .. ")")
		check(V.ctlGlow:GetFrameLevel() == V.frame:GetFrameLevel() + C.GLOW_LEVEL, "modern: at the game's glow height, over the window's art, as before")
	else
		check(look == "classic" and V.ctlGlow == V.ctlGlows.classic and not V.ctlGlow.bsModernGlow, "classic: the game's own glow, as before")
	end
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	local src = slurp("BagSmith/Core/Controller.lua")
	check(not src:find('C.GLOW_LAYOUT = "Dialog"', 1, true), "the diamond dialog ring is no longer Modern's shape")
end

------------------------------------------------------------------------
-- 4. Each bag's item ID, saved with the character's bags
------------------------------------------------------------------------
do
	local n, M = boot()
	check(n:BagItemID(1) == 4245, "a bag in a bag slot: its item ID")
	check(n:BagItemID(0) == nil, "the backpack: none (it isn't an item)")
	check(n:BagItemID(2) == nil, "an empty bag slot: none")
	n:SaveCache()
	local mine = BagSmithDB.cache[n:CharKey()]
	check(mine and mine.bags and mine.bags["1"] and mine.bags["1"].id == 4245 and mine.bags["1"].size == 10, "saved: bag 1's size and its item ID")
	check(mine and mine.bags["0"] and mine.bags["0"].id == nil and mine.bags["0"].size == 16, "the backpack: its size, no ID")
	local saved = _G.GetInventoryItemID
	_G.GetInventoryItemID = nil
	check(n:BagItemID(1) == nil, "a client that can't say: none (and nothing breaks)")
	_G.GetInventoryItemID = saved
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Another character's bags on the strip, to look at
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot({ skin = skin })
	_G.GetItemIcon = function(id) if id == 4245 then return 133652 elseif id == 14046 then return 133654 end return nil end
	n.Window:Show(); settle(M)
	local V = n.Window.main
	n:SaveCache()
	local mine = BagSmithDB.cache[n:CharKey()]
	-- an alt: a Runecloth Bag saved with its ID, a Linen Bag saved before IDs (its name among these bags' saved items),
	-- a Mageweave Bag nobody has a copy of, and an empty slot
	local alt = deep(mine)
	alt.name, alt.guid = "Altrin", "Player-1-ALT00000"
	alt.bags = {
		["0"] = { size = 16, free = 2, name = "Backpack" },
		["1"] = { size = 14, free = 3, name = "Runecloth Bag", id = 14046 },
		["2"] = { size = 6, free = 6, name = "Linen Bag (2)" },
		["3"] = { size = 12, free = 0, name = "Mageweave Bag" },
	}
	table.insert(alt.items, { bag = 0, slot = 9, itemID = 4245, name = "Linen Bag", icon = 133652, count = 1, q = 1 })
	local key = "Altrin - " .. mine.realm
	BagSmithDB.cache[key] = alt
	n.BagBar.nameIcons = nil
	V:SetOwner(key); settle(M)
	check(n.ui.owner == key, skin .. ": (setup) viewing Altrin's bags")
	check(V.btnBagBar and V.btnBagBar:IsShown(), skin .. ": the bag bar's button shows with another character picked")
	local bar = V.bagBar
	local function slot(bag) for _, b in ipairs(bar and bar.slots or {}) do if b:IsShown() and b.bag == bag then return b end end end
	check(bar and bar.altKey == key and slot(1) and slot(0), skin .. ": the strip shows, Altrin's")
	check(not (bar.keySlot and bar.keySlot:IsShown()), skin .. ": no Keys slot for another character")
	check(plain(bar.hint.text) == "11 of 48 slots free", skin .. ": their free slots, as saved (" .. plain(bar.hint.text) .. ")")
	check(slot(1).icon.texture == 133654, skin .. ": a bag saved with its ID: its picture by ID")
	check(slot(2).icon.texture == 133652, skin .. ": a bag saved before IDs: its picture by name, from the items saved")
	check(slot(3).icon.texture == n.BagBar.ALT_BAG_ICON, skin .. ": a bag no one has a copy of: a plain bag")
	check(slot(4) and slot(4).icon.texture == n.BagBar.EMPTY and slot(4).altInfo == nil, skin .. ": an empty slot: the empty slot's picture")
	check(slot(0).icon.texture == "Interface\\Buttons\\Button-Backpack-Up", skin .. ": the backpack: its own picture")
	check(slot(1).freeCount and slot(1).freeCount:IsShown() and slot(1).freeCount.text == "3", skin .. ": each bag's free slots on it, as saved")
	check(slot(1).bsBagSlot == nil, skin .. ": not a bag slot for the gamepad's menu (no Take Out)")
	-- read only: clicks, drags and drops do nothing
	M.pickedBag, M.putInBag = nil, nil
	local wasWindows = n.ui.bagWindows
	slot(1):GetScript("OnClick")(slot(1), "LeftButton"); settle(M)
	check(n.ui.bagWindows == wasWindows and not (rawget(n.Window.bagViews, 1) and rawget(n.Window.bagViews, 1):IsShown()), skin .. ": a click opens no window")
	-- (with the slot's inventory slot set, as it is on your own strip: the read-only guard alone)
	slot(1).inv = 20
	slot(1):GetScript("OnDragStart")(slot(1))
	check(M.pickedBag == nil, skin .. ": a drag picks no bag up")
	M.cursorItem = 4245
	slot(1):GetScript("OnReceiveDrag")(slot(1))
	check(M.putInBag == nil, skin .. ": a dropped bag isn't equipped")
	M.cursorItem = nil
	slot(1).inv = nil
	-- the hover
	local lines = {}
	local rt, rl, rs = n.TipText, n.TipLine, GameTooltip.SetInventoryItem
	n.TipText = function(_, t) lines[#lines + 1] = plain(t) end
	n.TipLine = function(_, t) lines[#lines + 1] = plain(t) end
	GameTooltip.SetInventoryItem = function() lines[#lines + 1] = "(this character's own bag)" end
	slot(1):GetScript("OnEnter")(slot(1))
	local tip1 = table.concat(lines, " // "); lines = {}
	slot(4):GetScript("OnEnter")(slot(4))
	local tip4 = table.concat(lines, " // "); lines = {}
	bar.freeHover:GetScript("OnEnter")(bar.freeHover)
	n.TipText, n.TipLine, GameTooltip.SetInventoryItem = rt, rl, rs
	check(tip1 == "Runecloth Bag // 3 of 14 slots free // As of this character's last login", skin .. ": hover: the bag's name, its slots, and when it's from (" .. tip1 .. ")")
	check(tip4 == "Empty Bag Slot // As of this character's last login", skin .. ": an empty slot says so (" .. tip4 .. ")")
	-- a bag update while looking: still Altrin's
	M.fire("BAG_UPDATE", 0); settle(M)
	n.BagBar:UpdateStatus(bar)
	check(slot(1).icon.texture == 133654 and bar.altKey == key, skin .. ": a bag update doesn't paint your own bags over theirs")
	-- back to your own bags
	V:SetOwner(nil); settle(M)
	check(bar.altKey == nil and slot(1) and slot(1).altKey == nil and slot(1).bsBagSlot == true, skin .. ": back to your own: your strip again, a bag slot again")
	check(bar.keySlot and bar.keySlot:IsShown(), skin .. ": with its Keys slot")
	check(n.ui.bagWindows == wasWindows, skin .. ": (nothing was opened meanwhile)")
	slot(1):GetScript("OnClick")(slot(1), "LeftButton"); settle(M)
	check(rawget(n.Window.bagViews, 1) and rawget(n.Window.bagViews, 1):IsShown(), skin .. ": and a click opens your bag's window, as before")
	-- a character saved with no bags: no strip, as before
	local bare = deep(mine); bare.name, bare.guid, bare.bags = "Bareo", "Player-1-BAR00000", nil
	BagSmithDB.cache["Bareo - " .. mine.realm] = bare
	V:SetOwner("Bareo - " .. mine.realm); settle(M)
	check(n.ui.owner and bar.altKey == "Bareo - " .. mine.realm and plain(bar.hint.text) == "0 of 0 slots free" and slot(1) and slot(1).icon.texture == n.BagBar.EMPTY,
		skin .. ": a character saved without bags: empty slots, nothing breaks")
	V:SetOwner(nil); settle(M)
	-- saved data that isn't what it should be
	alt.bags["1"] = { size = "lots", free = {}, name = 7, id = "x" }
	alt.bags["2"] = "a word"
	V:SetOwner(key); settle(M)
	check(slot(1) and slot(1).icon.texture == n.BagBar.EMPTY and slot(2) and slot(2).icon.texture == n.BagBar.EMPTY, skin .. ": broken saved bags: empty slots")
	V:SetOwner(nil); settle(M)
	_G.GetItemIcon = nil
	check((n.errors or 0) == 0, skin .. ": no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 6. The build
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.6%.0%-beta1\n") or toc:find("\n## Version: 2%.6%.0%-beta[2-9]") or toc:find("\n## Version: 2%.6%.%d+\n") or toc:find("\n## Version: 2%.6%.[1-9]%d*%-beta%d+\n") or toc:find("\n## Version: 2%.[7-9]") or toc:find("\n## Version: [3-9]%."), "the version: 2.6.0-beta1 or later")   -- (by design since 2.7.0-beta1: and the releases after 2.6)   -- (by design since 2.6.1-beta1: a patch's own betas (2.6.1-beta1) are later too)
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = log:match("## 2%.6%.0\n(.-)\n## 2%.5%.0\n") or ""
	check(sec ~= "", "the changelog: a 2.6.0 section, above 2.5.0")
	check(sec:find("Library Books", 1, true) and sec:find("in combat", 1, true) and sec:find("bags", 1, true), "it tells of Library Books, the in combat wording and other characters' bags")
	check(not sec:find("\226\128\148", 1, true) and not sec:find("\226\128\147", 1, true), "no dashes")
	local long = 0
	for line in (sec .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = long + 1 end end
	check(long == 0, "no line longer than 116")
end
