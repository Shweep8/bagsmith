-- ======== 2.4.0-beta5: the drop area you can read ========
-- Shweep on beta4, with a screenshot of the drop area over By Section in the Classic look: "the overaly whereever we
-- show it is really hard to see - the words especially". Two mockups on his screenshot (A: the words on a dark plate;
-- B: the plate, and the list dimmed); his pick: "B". The drop area (Frames/Drop.lua) now dims the list under it
-- (Drop.VEIL_ALPHA) with an edge in the look's accent, and its words sit on a dark plate in the middle (Drop.PLATE_ALPHA),
-- the main line bigger (GameFontNormalHuge), both with a shadow; the plate fits its words and its edge takes their
-- color: the accent, or red when there's no room. Wherever the drop area shows: a split in your bags, an item from the
-- bank, and so on.

local function boot(skin, fill)
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0] = 8
	for b = 1, 5 do M.sizes[b] = 0 end
	local function linen(c) return { id = 2589, name = "Linen Cloth", q = 1, count = c, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 } end
	M.put(0, 1, linen(20)); M.put(0, 2, linen(7))
	M.put(0, 3, { id = 2592, name = "Wool Cloth", q = 1, count = 4, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 33 })
	if fill then for s = 4, 8 do M.put(0, s, { id = 117, name = "Tough Jerky", q = 1, count = 20, stack = 20, class = 0, subclass = 5, price = 1 }) end end
	C_Container.SplitContainerItem = function(bag, slot, count)
		local it = M.bags[bag][slot]; it.count = it.count - count; it.locked = true
		M.cursorItem = it.id; M.cursorCount = count
	end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin, mergeStacks = true } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); M.runTimers(); M.runTimers()
	local V = n.Window.main
	V:SetPref("view", "icons"); V:SetPref("grp", "type"); n:RefreshViews(true); M.runTimers()
	C_Container.SplitContainerItem(0, 1, 5); M.fire("ITEM_LOCK_CHANGED", 0, 1); n:Scan(); M.runTimers()
	V.scroll.IsMouseOver = function() return true end
	for _, b in ipairs(V.used or {}) do b.IsMouseOver = function() return b.rec and b.rec.itemID == 2592 end end
	for _ = 1, 12 do M.tick() end
	return n, M, V
end
local function same(a, b) return a and b and math.abs(a[1] - b[1]) < 1e-6 and math.abs(a[2] - b[2]) < 1e-6 and math.abs(a[3] - b[3]) < 1e-6 end

for _, skin in ipairs({ "classic", "modern" }) do
	local n, M, V = boot(skin)
	local D = n.Drop
	local o = V.dropOverlay
	check(o and o:IsShown() and o.label.text == "Drop to put it in a free slot", "(setup) " .. skin .. ": a split held over another item, the drop area shows")
	-- the list dims under it, with an edge in the look's accent
	local bg = o.bgColor or {}
	check(bg[1] == 0 and bg[2] == 0 and bg[3] == 0 and bg[4] == D.VEIL_ALPHA and D.VEIL_ALPHA >= 0.4, skin .. ": the list dims under the drop area (black at " .. tostring(bg[4]) .. ")")
	local ar, ag, ab = n.Skins:Accent()
	check(same(o.borderColor, { ar, ag, ab }) and (o.borderColor or {})[4] >= 0.9, skin .. ": its edge in the look's accent")
	-- the words on a dark plate
	local p = o.plate
	check(p and p:IsShown() and o.label.parentFrame == p and o.sub.parentFrame == p, skin .. ": the words sit on a plate")
	local pb = p and p.bgColor or {}
	check(pb[1] <= 0.1 and pb[2] <= 0.1 and pb[3] <= 0.1 and pb[4] == D.PLATE_ALPHA and D.PLATE_ALPHA >= 0.9, skin .. ": a dark plate (" .. tostring(pb[4]) .. ")")
	check(o.label.fontObject == "GameFontNormalHuge", skin .. ": the main line bigger (" .. tostring(o.label.fontObject) .. ")")
	check(same(p.borderColor, o.label.textColor), skin .. ": the plate's edge in the words' color, the accent")
	local need = math.max(o.label:GetStringWidth(), o.sub:GetStringWidth())
	check(p.w and p.w >= need + 40 and p.h == D.PLATE_HEIGHT, skin .. ": the plate fits its words (" .. tostring(p.w) .. " for " .. need .. ")")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

-- no room: the words and the plate's edge turn red
do
	local n, M, V = boot("classic", true)
	local o = V.dropOverlay
	check(o and o:IsShown() and o.label.text == "No free slot", "(setup) bags full: No free slot")
	check(same(o.plate.borderColor, { 0.94, 0.58, 0.58 }), "the plate's edge turns red with the words")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- (Shweep: "can recent be less sensative and care about new to the bag not new in other ways, like splitting") A stack
-- you split off isn't new: it keeps the age of the stack it came from, so it stays out of Recent Items. The scanner's
-- own check (a new stack while another shrank by that much since the last scan) misses in the game, where the stack
-- you split from shrinks while the split is still on your cursor and a scan in between has already counted it; the
-- split BagSmith watched (ns.splitPending) now hands its age on (Core/Scanner.lua ns:SettleSplits).
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0] = 10
	for b = 1, 5 do M.sizes[b] = 0 end
	local function linen(c) return { id = 2589, name = "Linen Cloth", q = 1, count = c, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 } end
	M.put(0, 1, linen(20)); M.put(0, 2, linen(7))
	C_Container.SplitContainerItem = function(bag, slot, count)
		local it = M.bags[bag][slot]; it.count = it.count - count; it.locked = true
		M.cursorItem = it.id; M.cursorCount = count
	end
	M.now = 1790000000
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", mergeStacks = true, recentSection = true } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	local function inRecent(bag, slot) for _, r in ipairs(n:RecentRecords(n.items)) do if r.bag == bag and r.slot == slot then return true end end return false end
	local function recentLinen() for _, r in ipairs(n:RecentRecords(n.items)) do if r.itemID == 2589 then return true end end return false end
	check(not recentLinen(), "(setup) the Linen Cloth you logged in with isn't in Recent Items")
	M.now = M.now + 120
	-- the game's order: split, a scan while it's on the cursor (the stack it came from already shows 15), then it lands
	C_Container.SplitContainerItem(0, 1, 5); M.fire("ITEM_LOCK_CHANGED", 0, 1); n:Scan()
	M.now = M.now + 2
	M.cursorItem, M.cursorCount = nil, nil
	M.put(0, 6, linen(5)); M.bags[0][1].locked = nil; n:Scan()
	check(n.splitApart["0:6"] == 2589, "(setup) the split landed in slot 6")
	check(not inRecent(0, 6) and not recentLinen(), "the stack you split off isn't new: it stays out of Recent Items")
	local src; for _, r in ipairs(n.items) do if r.bag == 0 and r.slot == 1 then src = r end end
	local split6; for _, r in ipairs(n.items) do if r.bag == 0 and r.slot == 6 then split6 = r end end
	check(src and split6 and split6.firstSeen == src.firstSeen, "it keeps the age of the stack it came from")
	-- new Linen Cloth from loot still is new
	M.now = M.now + 60
	M.put(0, 8, linen(3)); n:Scan()
	check(inRecent(0, 8), "Linen Cloth you loot later is new, as ever")
	check((n.errors or 0) == 0, "no errors")
end
