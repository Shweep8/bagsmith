-- ======== 2.4.0 (production, no beta of its own): the split window beside the row's icon in List view ========
-- Shweep on beta5, with a screenshot of List view, the split window at the window's far right for Melon Juice: "in
-- list view i noticed the split window tends to always show up on the far right of the window and not near the icon
-- which is prob where someone will expect it". The game opens it at the item button's top right corner
-- (StackSplitFrame:OpenStackSplitFrame(count, self, "BOTTOMRIGHT", "TOPRIGHT"), its owner the button), and a List view
-- row is one wide button. Right after the click that opened it, BagSmith moves it above the row's icon
-- (Buttons.SplitBesideIcon, from the row's own OnClick hook: never a hook on StackSplitFrame's method, which this client
-- breaks). Icons view's cells are the icon already: as the game puts it.

package.loaded.mock = nil
local M = require("mock")
M.sizes[0] = 8
for b = 1, 5 do M.sizes[b] = 0 end
M.put(0, 1, { id = 1205, name = "Melon Juice", q = 1, count = 3, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 25 })
M.put(0, 2, { id = 2589, name = "Linen Cloth", q = 1, count = 12, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 })
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "classic" } }, whatsNewSeen = "2.4.0" }
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
n.Window:Show(); M.runTimers(); M.runTimers()
local V = n.Window.main

-- the game's split window, as this client's StackSplitMixin:OpenStackSplitFrame sets it up
local SSF = CreateFrame("Frame", "StackSplitFrame", UIParent)
_G.StackSplitFrame = SSF
SSF:Hide()
SSF.OpenStackSplitFrame = function(self, maxStack, parent, anchor, anchorTo)
	self.owner = parent
	self:ClearAllPoints(); self:SetPoint(anchor, parent, anchorTo, 0, 0)
	self:Show()
end
local function buttonOf(id) for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and b.rec.itemID == id then return b end end end
-- a Shift+click on a row: the game's handler opens the window from the button, then the button's hooks run
local function shiftClick(b, opens)
	if opens ~= false then SSF:OpenStackSplitFrame(b.rec.count, b, "BOTTOMRIGHT", "TOPRIGHT") end
	b:GetScript("OnClick")(b, "LeftButton")
end
local function at() local p = SSF.points and SSF.points[1] or {}; return p[1], p[2], p[3], p[4], p[5] end

------------------------------------------------------------------------
-- List view: above the row's icon
------------------------------------------------------------------------
V:SetPref("view", "list"); n:RefreshViews(true); M.runTimers()
local juice = buttonOf(1205)
check(juice and juice.mode == "row" and juice.icon, "(setup) Melon Juice is a List view row")
shiftClick(juice)
local p1, rel, p2, x, y = at()
check(SSF:IsShown() and p1 == "BOTTOMLEFT" and rel == juice.icon and p2 == "TOPLEFT", "List view: the split window sits above the row's icon, not at the window's far right (" .. tostring(p1) .. ", " .. tostring(p2) .. ")")
check(x == -6 and y == 2, "just above it, lined up with its left edge")
-- another row clicked while it's open for Melon Juice: it isn't that row's window, so it stays
local linen = buttonOf(2589)
shiftClick(linen, false)
check(select(2, at()) == juice.icon, "a click on another row leaves Melon Juice's split window where it is")
-- opened again from Linen Cloth: beside Linen Cloth's icon
shiftClick(linen)
check(select(2, at()) == linen.icon, "opened for Linen Cloth, it moves to Linen Cloth's icon")
-- closed: a click on the row it last opened from does nothing to it
SSF:Hide(); SSF:ClearAllPoints(); SSF:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
shiftClick(linen, false)
check(at() == "CENTER", "closed, the split window isn't touched, even by the row it last opened from")

------------------------------------------------------------------------
-- Icons view: as the game puts it
------------------------------------------------------------------------
V:SetPref("view", "icons"); n:RefreshViews(true); M.runTimers()
local cell = buttonOf(1205)
check(cell and cell.mode ~= "row", "(setup) Icons view: a cell")
shiftClick(cell)
p1, rel, p2 = at()
check(p1 == "BOTTOMRIGHT" and rel == cell and p2 == "TOPRIGHT", "Icons view: where the game puts it, at the icon's corner")
check((n.errors or 0) == 0, "no errors")
