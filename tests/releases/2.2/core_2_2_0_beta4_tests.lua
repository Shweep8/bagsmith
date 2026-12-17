-- ======== 2.2.0-beta4 (Shweep, 5 Dec: "One more thing to include in 2.2 is a sub-setting to allow opacity to revert
-- on mouse over while moving", "Want it listed on what new and tag", then "Build") ========
-- Brighten on Mouseover (movingHover, off by default), indented under Fade While Moving in Settings > Windows > Opacity,
-- Fading & Combat: while the character moves, the bag window the pointer is over shows at its normal opacity, and fades
-- again when the pointer leaves. Since 1.6.0-beta3 pointing did nothing (his choice then); that stays the default.
-- A small check (ns.HOVER_STEP seconds apart) runs only while the character moves with both settings on.
--   1. The fade and the pointer, both skins.
--   2. The check runs only while it's wanted, and applies the fade only when something changed.
--   3. Settings: the row, greyed without Fade While Moving, and NEW.
--   4. The version, the changelog and What's New.
local function slurp(p) local f = io.open(p); local s = f:read("*a"); f:close(); return s end
local function boot(opts)
	opts = opts or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2592, name = "Wool Cloth", q = 1, count = 20, class = 7, subclass = 5, price = 3 })
	local prof = { skin = opts.skin or "modern", fadeMoving = opts.fade ~= false, movingAlpha = 0.5, movingHover = opts.hover }
	for k, v in pairs(opts.prof or {}) do prof[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = prof }, whatsNewSeen = "2.2.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false)
	for _ = 1, 4 do M.runTimers() end
	n.Window:Show(); for _ = 1, 3 do M.runTimers() end
	return n, M, n.Window.main.frame
end
local function settle(M) for _ = 1, 6 do M.runTimers() end end
local function steps(M, k) for _ = 1, (k or 8) do M.tick() end end   -- (8 frames of 0.016 s: past one HOVER_STEP)
local function point(f, on) f.IsMouseOver = function() return on end end
local function near(a, b) return math.abs((a or -1) - b) < 0.001 end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end

------------------------------------------------------------------------
-- 1. The fade and the pointer
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	-- off (the default): pointing does nothing, as since 1.6.0-beta3
	local n, M, F = boot({ skin = skin })
	check(n.db.movingHover == false, skin .. ": Brighten on Mouseover is off by default")
	M.fire("PLAYER_STARTED_MOVING"); settle(M)
	check(near(F:GetAlpha(), 0.5), skin .. ": moving dims the bags (" .. tostring(F:GetAlpha()) .. ")")
	point(F, true); steps(M); n:ApplyCombatFade(false)
	check(near(F:GetAlpha(), 0.5), skin .. ": off, pointing at them changes nothing: dim until you stop")
	check(not n:HoverFollowing(), skin .. ": off, nothing checks the pointer")
	M.fire("PLAYER_STOPPED_MOVING"); settle(M)
	check(near(F:GetAlpha(), 1), skin .. ": stopping brings them back")

	-- on
	n, M, F = boot({ skin = skin, hover = true })
	point(F, false)
	check(not n:HoverFollowing(), skin .. ": on, standing still: nothing checks the pointer")
	M.fire("PLAYER_STARTED_MOVING"); settle(M)
	check(near(F:GetAlpha(), 0.5) and n:HoverFollowing(), skin .. ": on, moving: dim, and the pointer is followed")
	point(F, true); steps(M)
	check(near(F:GetAlpha(), 1), skin .. ": pointed at while moving: back to normal (" .. tostring(F:GetAlpha()) .. ")")
	point(F, false); steps(M)
	check(near(F:GetAlpha(), 0.5), skin .. ": the pointer leaves while still moving: dim again (" .. tostring(F:GetAlpha()) .. ")")
	point(F, true); steps(M)
	M.fire("PLAYER_STOPPED_MOVING"); settle(M)
	check(near(F:GetAlpha(), 1) and not n:HoverFollowing(), skin .. ": stopping: normal, and the check stops")
	-- the pointer already on the window when you start moving: normal at once
	M.fire("PLAYER_STARTED_MOVING"); settle(M)
	check(near(F:GetAlpha(), 1), skin .. ": the pointer already on the bags as you start moving: they stay normal")
	point(F, false); steps(M)
	check(near(F:GetAlpha(), 0.5), skin .. ": and dim once it leaves")
	M.fire("PLAYER_STOPPED_MOVING"); settle(M)

	-- Whole Window: pointed at, no brighter than Background Opacity
	n, M, F = boot({ skin = skin, hover = true, prof = { bgWhole = true, bgOpacity = 0.7 } })
	M.fire("PLAYER_STARTED_MOVING"); settle(M)
	check(near(F:GetAlpha(), 0.5), skin .. ", Whole Window at 70%: moving dims to 50%")
	point(F, true); steps(M)
	check(near(F:GetAlpha(), 0.7), skin .. ", Whole Window at 70%: pointed at, back to 70%, not brighter (" .. tostring(F:GetAlpha()) .. ")")

	-- combat: the combat fade wins, pointed at or not, and nothing follows the pointer
	M.combat = true; M.fire("PLAYER_REGEN_DISABLED"); settle(M)
	check(near(F:GetAlpha(), n.db.combatAlpha) and not n:HoverFollowing(), skin .. ": in combat the combat fade wins, and the pointer isn't followed")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle(M)
	check(n:HoverFollowing() and near(F:GetAlpha(), 0.7), skin .. ": combat over, still moving and pointed at: normal, followed again")
	M.fire("PLAYER_STOPPED_MOVING"); settle(M)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

-- each window on its own: the bank pointed at brightens; the bags not pointed at stay dim
do
	local n, M, F = boot({ hover = true })
	M.fire("BANKFRAME_OPENED"); settle(M)
	local B
	for _, v in pairs(n.views) do if v.frame ~= F and v.frame:IsShown() then B = v.frame end end
	check(B ~= nil, "(set up: the bank window is open beside the bags)")
	if B then
		point(F, false); point(B, false)
		M.fire("PLAYER_STARTED_MOVING"); settle(M)
		check(near(F:GetAlpha(), 0.5) and near(B:GetAlpha(), 0.5), "moving dims both")
		point(B, true); steps(M)
		check(near(B:GetAlpha(), 1) and near(F:GetAlpha(), 0.5), "pointing at the bank brightens the bank only")
		point(B, false); point(F, true); steps(M)
		check(near(B:GetAlpha(), 0.5) and near(F:GetAlpha(), 1), "then the bags only")
		M.fire("PLAYER_STOPPED_MOVING"); settle(M)
	end
	-- Fade While Moving off: the setting does nothing, and nothing runs
	n:Set("fadeMoving", false); settle(M)
	point(F, false)
	M.fire("PLAYER_STARTED_MOVING"); settle(M)
	check(near(F:GetAlpha(), 1) and not n:HoverFollowing(), "Fade While Moving off: no fade, and nothing follows the pointer")
	M.fire("PLAYER_STOPPED_MOVING"); settle(M)
	-- turned on while moving: followed from then; turned off while moving: dim and not followed
	n:Set("fadeMoving", true); n:Set("movingHover", false); settle(M)
	M.fire("PLAYER_STARTED_MOVING"); settle(M)
	check(not n:HoverFollowing(), "(moving with it off)")
	point(F, true)
	n:Set("movingHover", true); settle(M)
	check(n:HoverFollowing() and near(F:GetAlpha(), 1), "turned on while moving and pointed at: normal at once, and followed")
	n:Set("movingHover", false); settle(M)
	check(not n:HoverFollowing() and near(F:GetAlpha(), 0.5), "turned off while moving: dim again, and not followed")
	M.fire("PLAYER_STOPPED_MOVING"); settle(M)
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The check is cheap: it applies the fade again only when the pointer's place changed
------------------------------------------------------------------------
do
	local n, M, F = boot({ hover = true })
	point(F, false)
	M.fire("PLAYER_STARTED_MOVING"); settle(M)
	local calls, real = 0, n.ApplyCombatFade
	n.ApplyCombatFade = function(...) calls = calls + 1; return real(...) end
	steps(M, 120)   -- about two seconds of running past the bags
	check(calls == 0, "two seconds moving, the pointer elsewhere: the fade isn't applied again (" .. calls .. ")")
	point(F, true); steps(M, 120)
	check(calls == 1, "the pointer arrives: applied once, and not again while it stays (" .. calls .. ")")
	point(F, false); steps(M, 120)
	check(calls == 2, "the pointer leaves: once more (" .. calls .. ")")
	n.ApplyCombatFade = real
	M.fire("PLAYER_STOPPED_MOVING"); settle(M)
	check(not n:HoverFollowing(), "stopped: the check is gone")
	check(n.HOVER_STEP == 0.1, "it looks ten times a second")
	-- a stop the fade wasn't told of (the moving flag cleared without the game's event): the check still stops itself
	M.fire("PLAYER_STARTED_MOVING"); settle(M)
	check(n:HoverFollowing(), "(moving again: followed)")
	n.moving = false; steps(M)
	check(not n:HoverFollowing(), "the moving flag cleared without an event: the check stops itself at its next look")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Settings > Windows > Opacity, Fading & Combat
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot({ skin = skin, fade = false })
	local P = n.SettingsPanel
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	P:Show(); settle(M); P:ShowPage("window"); settle(M)
	local r = row(P, "check", "movingHover")
	check(r and r.text.text == "Brighten on Mouseover", skin .. ": a Brighten on Mouseover row")
	check(r and tostring(r.help and r.help.text or ""):gsub("\n", " ") == "While you're moving, pointing at a window brings it back to normal until you move the pointer away.", skin .. ": its help says what it does")
	local fm, ma = row(P, "check", "fadeMoving"), row(P, "step", "movingAlpha")
	local function top(w) return w and w.points and w.points[1] and -(w.points[1][5] or 0) or nil end
	check(r and fm and top(r) and top(fm) and top(r) > top(fm) and (not ma or not top(ma) or top(r) > top(ma)), skin .. ": it sits under Fade While Moving and Opacity While Moving")
	check(r and fm and r.points[1] and fm.points[1] and (r.points[1][4] or 0) > (fm.points[1][4] or 0), skin .. ": indented under Fade While Moving")
	check(r and not r.box:IsEnabled() and r.why == "Works only while Fade While Moving is on.", skin .. ": greyed while Fade While Moving is off, saying why")
	n:Set("fadeMoving", true); settle(M); P:Refresh(); settle(M)
	r = row(P, "check", "movingHover")
	check(r and r.box:IsEnabled() and not r.box:GetChecked(), skin .. ": with Fade While Moving on, it can be ticked (unticked)")
	if r then r.box:SetChecked(true); r.box:GetScript("OnClick")(r.box); settle(M) end
	check(n.db.movingHover == true, skin .. ": ticking it turns it on")
	n.version = "2.2.0-beta4"
	check(P.NEW.release ~= "2.2" and P.NEW.keys.movingHover == nil and P.NEW.heads["window/Opacity, Fading & Combat"] == nil and not P:InRelease("keys", "movingHover"), skin .. ": the row and its folded card were listed NEW in 2.2; 2.4's list does not carry them")   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	P.moreOpen = {}
	P:Refresh(); settle(M)
	local m = more(P, "Opacity, Fading & Combat")
	check(m and ((m.newTag and m.newTag:IsShown()) and true or false) == P:IsNew("heads", "window/Opacity, Fading & Combat"), skin .. ": folded, the card's line says NEW exactly while it is listed and new (2.3's list does not carry it)")   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.3's now; that it wears NEW exactly while listed and new is still checked)
	P:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do   -- a saved value that isn't true or false is read as off
	local n = boot({ prof = { movingHover = "yes" } })
	check(n.db.movingHover ~= "yes", "a bad saved value isn't kept: " .. tostring(n.db.movingHover))
end

------------------------------------------------------------------------
-- 4. The version, the changelog and What's New
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\n]+)\n") or ""
	check(ver == "2.2.0" or ver:match("^2%.2%.0%-beta%d+$") ~= nil or (tonumber(ver:match("^2%.(%d+)%.")) or 0) * 100 + (tonumber(ver:match("^2%.%d+%.(%d+)")) or 0) > 200, "the TOC says 2.2.0-beta4 or later in 2.2.0: " .. ver)   -- (by design since 2.2.0: the version moves on, to the release)   -- (by design since 2.2.1-beta1: a later version passes too)
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.2%.0\n(.-)\n## 2%.1%.0\n") or ""   -- (by design since 2.2.1-beta1: the 2.2.1 hotfix goes above 2.2.0)
	local new = (sec:match("\nNew:\n(.-)\n\nFixed:") or ""):gsub("%s+", " ")
	check(new:find("Brighten on Mouseover, under Fade While Moving", 1, true) ~= nil, "2.2.0's New list tells of it")
	check(not sec:find("\226\128\148", 1, true), "no em dash")
	local n = boot({})
	local e = (function() for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "2.2.0" then return x end end return { items = {} } end)()   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.2 card found by its version, not its place)
	check(e.v == "2.2.0" and #e.items == 4, "the 2.2 card has four bullets now")
	check(e.items[4]:find("Brighten on Mouseover:", 1, true) and e.items[4]:find("Settings > Windows > Opacity, Fading & Combat", 1, true) and not e.items[4]:find("\226\128\148", 1, true), "the fourth: Brighten on Mouseover, and where to find it")
	check((n.errors or 0) == 0, "no errors")
end
