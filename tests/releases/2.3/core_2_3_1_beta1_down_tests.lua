-- ======== 2.3.1-beta1: Auto Height grows downward once it reaches the top of the screen (Shweep, 6 Dec) ========
-- His questions on the held-size fix (the window grows upward, keeping its bottom edge): "and what if a player has window
-- at top of window?", "I just mean what if top edge is at top of their monitor screen", "can this be it's only exception
-- or is that dangeroud?"; of the proposal, "I like what you propose there, let's put that in beta 1". So, with Auto
-- Height:
-- 1. the window grows upward to the top of the screen first, then downward to its bottom (10 px from each edge, and
--    clear of tabs hanging below it); only a list taller than all that scrolls;
-- 2. lowered for the moment: the saved place (its bottom edge) never moves, so the window comes back up as it shrinks
--    (Travel Mode on, fewer items) and can't creep down the screen;
-- 3. a window already at the top of the screen grows downward when Travel Mode turns off;
-- 4. Auto Height off is as it was (the game keeps a window on the screen by itself);
-- 5. Settings says it: "It grows upward, then downward once it reaches the top of your screen."
-- Kept quick: one boot per case, items and Travel Mode changed live.

local SCREEN_H, M_EDGE = 700, 10
local function boot(profile, things)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = "deferred"; G.install(M)
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 36, 36, 36, 36
	local slots = {}
	for b = 0, 4 do M.bags[b] = M.bags[b] or {}; for sl = 1, M.sizes[b] do slots[#slots + 1] = { b, sl } end end
	for i = 1, things do M.put(slots[i][1], slots[i][2], { id = 1000 + i, name = "Thing " .. i, q = 1, count = 1, class = (i % 4 == 0) and 0 or ((i % 4 == 1) and 7 or 15), subclass = 0, price = 5 }) end
	local p = { grp = "type", tabStyle = "names", tabPosition = "bottom", sizeMode = "auto", view = "icons", autoWidth = true, autoHeight = true, iconsAcross = 10, maxH = 400 }
	for key, v in pairs(profile) do p[key] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	G.screen(1920, SCREEN_H)
	ToggleAllBags()
	local function frames(c) for _ = 1, c or 12 do M.tick(); M.runTimers() end end
	frames()
	return n, M, n.Window.main, frames, slots
end
local function near(a, b) return a and b and math.abs(a - b) <= 0.51 end
local function r(x) return tostring(math.floor((x or -1) + 0.5)) end
local function where(V) return ("bottom %s, top %s, height %s"):format(r(V.frame:GetBottom()), r(V.frame:GetTop()), r(V.frame:GetHeight())) end
-- the strip of tabs hanging below the window (Classic's default), or none
local function hangs(V) return (V.tabsOut and not V.tabsSide and not V.tabsAway and V.tabs and V.tabs:IsShown()) and V.tabs:GetHeight() or 0 end

for _, skin in ipairs({ "modern", "classic" }) do
	------------------------------------------------------------------------
	-- 1 and 2. Up first, then down; the saved place never moves
	------------------------------------------------------------------------
	local n, M, V, frames, slots = boot({ skin = skin, point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -40, 250 } }, 60)
	local saved = n.db.point[5]
	local tag = skin .. ", saved 250 up"
	local up = SCREEN_H - M_EDGE - 250
	check(saved == 250 and V.frame:GetHeight() > up and near(V.frame:GetTop(), SCREEN_H - M_EDGE) and V.frame:GetBottom() < 250 and V.frame:GetBottom() >= M_EDGE + hangs(V) - 0.5,
		tag .. ": taller than the room above: up to the top of the screen, the rest below its bottom edge (" .. where(V) .. ")")
	check(V.barHidden and not V.scroll.ScrollBar:IsShown(), tag .. ": everything shows, nothing to scroll")
	check(n.db.point[5] == 250, tag .. ": its saved place untouched (" .. tostring(n.db.point[5]) .. ")")
	-- Travel Mode on: shorter by the toolbar row, it comes up by that much; off: down again
	local H0, B0 = V.frame:GetHeight(), V.frame:GetBottom()
	n:ToggleTravel(); frames()
	check(V.frame:GetHeight() < H0 and near(V.frame:GetTop(), SCREEN_H - M_EDGE) and near(V.frame:GetBottom(), B0 + (H0 - V.frame:GetHeight())), tag .. ": Travel Mode on: shorter, its top still at the screen's, its bottom up (" .. where(V) .. ")")
	n:ToggleTravel(); frames()
	check(near(V.frame:GetHeight(), H0) and near(V.frame:GetBottom(), B0), tag .. ": Travel Mode off: as before (" .. where(V) .. ")")
	-- fewer items: it fits above its bottom edge again, and stands where it was put
	for i = 9, 60 do M.bags[slots[i][1]][slots[i][2]] = nil end
	for b = 0, 4 do M.fire("BAG_UPDATE", b) end
	M.fire("BAG_UPDATE_DELAYED"); frames()
	check(V.frame:GetHeight() <= up and near(V.frame:GetBottom(), 250) and n.db.point[5] == 250, tag .. ": fewer items, it fits above: back on its own bottom edge (" .. where(V) .. ")")
	check((n.errors or 0) == 0, tag .. ": no errors")
	------------------------------------------------------------------------
	-- 1. More than the whole screen: the bar, not off the screen
	------------------------------------------------------------------------
	n, M, V, frames = boot({ skin = skin, point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -40, 400 }, iconsAcross = 8 }, 150)
	tag = skin .. ", more than the screen"
	check(near(V.frame:GetTop(), SCREEN_H - M_EDGE) and near(V.frame:GetBottom(), M_EDGE + hangs(V)) and not V.barHidden and V.scroll.ScrollBar:IsShown(),
		tag .. ": from 10 below the top to 10 above the bottom (clear of tabs hanging below), and the list scrolls (" .. where(V) .. ")")
	check(n.db.point[5] == 400, tag .. ": its saved place untouched")
	------------------------------------------------------------------------
	-- 3. Already at the top of the screen: Travel Mode off grows it downward
	------------------------------------------------------------------------
	n, M, V, frames = boot({ skin = skin, travelMode = true, point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -40, 400 } }, 40)
	-- put it so its top meets the screen's top margin in Travel Mode
	local h = V.frame:GetHeight()
	n:Set("point", { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -40, SCREEN_H - M_EDGE - math.floor(h + 0.5) }, true)
	n:RefreshViews(true); frames()
	local top, bottom = V.frame:GetTop(), V.frame:GetBottom()
	tag = skin .. ", top at the screen's"
	check(near(top, SCREEN_H - M_EDGE) and not V.autoDrop, tag .. ": (set up) in Travel Mode its top at the screen's top margin (" .. where(V) .. ")")
	n:ToggleTravel(); frames()
	check(near(V.frame:GetTop(), top) and V.frame:GetBottom() < bottom and V.barHidden, tag .. ": Travel Mode off: it grows downward by the toolbar row, nothing to scroll (" .. where(V) .. ")")
	n:ToggleTravel(); frames()
	check(near(V.frame:GetTop(), top) and near(V.frame:GetBottom(), bottom), tag .. ": and back up when it goes on again (" .. where(V) .. ")")
	------------------------------------------------------------------------
	-- 4. Auto Height off: as it was
	------------------------------------------------------------------------
	n, M, V, frames = boot({ skin = skin, autoHeight = false, maxH = 600, point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -40, 400 } }, 60)
	check(near(V.frame:GetBottom(), 400) and not V.autoDrop, skin .. ", Auto Height off: BagSmith keeps it on its bottom edge, as before (" .. where(V) .. ")")
	------------------------------------------------------------------------
	-- 5. Settings says it
	------------------------------------------------------------------------
	check(n.SettingsPanel.AUTO.heightOn == "Adjusts the height for you: to the items on your first tab. It grows upward, then downward once it reaches the top of your screen.",
		skin .. ": Auto Height's line says it grows upward, then downward")   -- (by design since 2.3.1-beta3: Settings shows Quick Setup's cards, whose On line this is; the checkbox's own line, heightCheck, is gone)
	check((n.errors or 0) == 0, skin .. ": no errors")
end
