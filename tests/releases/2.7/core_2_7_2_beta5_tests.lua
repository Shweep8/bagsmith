-- ======== 2.7.2-beta5: after the Blizzard's Bags button, the bag key brings BagSmith back ========
-- Shweep, with production approved and under way: "wait just noticed one bug": "if you click 'blizzard's bags' button
-- and then close those bags w/ bag keybind 'b' then you are stuck with blizzards bags opening w/ subsequent 'b' keybind
-- presses until you close them w/ esc or the click close". His /bs debug and two /run lines from the game: the bag key
-- runs TOGGLEBACKPACK, the game's bags are combined, the click "opened by the click (they are open)", and after one
-- press of the key: "visiting true bags shown true", "6 bag 5 visible true", "combined false false".
-- So: the click opened every one of the game's bags (its OpenAllBags), which with combined bags is two windows, the
-- combined one and the reagent bag's own (bag 5, always a window of its own); Toggle Backpack, Forever's stock action
-- for B, closes only the combined one; one of Blizzard's bags was still on the screen, so the visit went on.
-- Core/Hooks.lua: Hooks:VisitOpener: with the game's bags combined and the bag key on Toggle Backpack, the click opens
-- the backpack alone (the game's OpenBackpack), which that key closes again. Core/KeyBinds.lua: KB:MainBagAction.
-- The game's bag functions are modelled here as its own source has them (facts, in this file's words):
--   * combined bags: one window for bags 0 to 4; the reagent bag (5) always has its own;
--   * Toggle Backpack: combined, it shows or hides the combined window; separate, it closes EVERY bag when the
--     backpack is open, and opens the backpack alone when it is not;
--   * Open All Bags' key: it closes each open bag, and opens them all again if fewer were open than there are;
--   * the game's open-all: nothing when any bag is open, else every bag.
--   1. The bag key's action.  2. His case.  3. Every other case is as it was.  4. The rule that stays.  5. The build.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local STOCK = { TOGGLEBACKPACK = { "B", "F12" }, OPENALLBAGS = { "SHIFT-B" } }   -- Forever's own keys
-- o: combined (default true), reagent (a reagent bag equipped; default true), keys (default Forever's), noKeys (the game
-- can't be asked), pad (the Controller UI on)
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	dofile("tests/controller.lua")(M, o.pad and { on = true } or { uninstall = true })
	local CB = CreateFrame("Frame", "ContainerFrameCombinedBags", ContainerFrameContainer)
	CB:Hide(); CB:SetID(0)
	local G = { combined = o.combined ~= false, reagent = o.reagent ~= false, keys = o.keys or STOCK, calls = {} }
	M.game = G
	_G.ContainerFrameSettingsManager = { IsUsingCombinedBags = function() return G.combined end }
	local own = {}   -- a bag's own window: bags 0 to 4 in ContainerFrame1 to 5 (separate bags), the reagent bag in ContainerFrame6
	for bag = 0, 5 do local f = _G["ContainerFrame" .. (bag + 1)]; f:SetParent(ContainerFrameContainer); f:Hide(); f:SetID(bag); own[bag] = f end
	G.own, G.CB = own, CB
	local function window(bag) return (G.combined and bag <= 4) and CB or own[bag] end
	local function has(bag) return bag <= 4 or G.reagent end
	local function isOpen(bag) return has(bag) and window(bag):IsShown() end
	local function openBag(bag) if has(bag) then window(bag):Show() end end
	local function closeBag(bag) window(bag):Hide() end
	local depth = 0
	local function press(name, fn)
		return function(...)
			if depth == 0 then M.runTimers() end   -- (an outermost call is a new press, a frame after the last)
			depth = depth + 1
			G.calls[#G.calls + 1] = name
			local ok, e = pcall(fn, ...)
			depth = depth - 1
			if not ok then error(e, 0) end
		end
	end
	_G.OpenBackpack = press("OpenBackpack", function() openBag(0) end)
	_G.CloseAllBags = press("CloseAllBags", function() for bag = 0, 5 do closeBag(bag) end end)
	_G.OpenAllBags = press("OpenAllBags", function() for bag = 0, 5 do if isOpen(bag) then return end end for bag = 0, 5 do openBag(bag) end end)
	_G.ToggleBackpack = press("ToggleBackpack", function()
		if G.combined then if CB:IsShown() then CB:Hide() else CB:Show() end
		elseif own[0]:IsShown() then for bag = 0, 5 do closeBag(bag) end
		else own[0]:Show() end
	end)
	_G.ToggleAllBags = press("ToggleAllBags", function()
		local open, total = 0, 1
		if isOpen(0) then open = open + 1; closeBag(0) end
		for bag = 1, 5 do
			if not (G.combined and bag <= 4) then
				if has(bag) then total = total + 1 end
				if isOpen(bag) then closeBag(bag); open = open + 1 end
			end
		end
		if open < total then for bag = 0, 5 do openBag(bag) end end
	end)
	if o.noKeys then _G.GetBindingKey = nil else _G.GetBindingKey = function(action) return unpack(G.keys[action] or {}) end end
	M.screen = {}
	_G.UIErrorsFrame = { AddMessage = function(_, msg) M.screen[#M.screen + 1] = msg end }
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	M.faithfulVisibility = true
	UIParent:Show(); ContainerFrameContainer:Show()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	return n, M, G, settle
end
-- the player's bag key: the game's function behind its action
local function key(G, action)
	if (action or "TOGGLEBACKPACK") == "TOGGLEBACKPACK" then ToggleBackpack() else ToggleAllBags() end
end
local function click(b) b:GetScript("OnClick")(b, "LeftButton") end
-- which of the game's bag windows are on the screen
local function onScreen(G)
	local t = {}
	if G.CB:IsVisible() then t[#t + 1] = "combined" end
	for bag = 0, 5 do if G.own[bag]:IsVisible() then t[#t + 1] = (bag == 5) and "reagent" or ("bag" .. bag) end end
	return table.concat(t, "+")
end
local function called(G, from) local t = {}; for i = from, #G.calls do t[#t + 1] = G.calls[i] end return table.concat(t, ",") end

------------------------------------------------------------------------
-- 1. The bag key's action
------------------------------------------------------------------------
do
	local n, M, G = boot()
	local KB = n.KeyBinds
	check(KB:MainBagAction() == "TOGGLEBACKPACK", "Forever's own keys (B and F12 on Toggle Backpack, Shift-B on Open All Bags): the bag key is Toggle Backpack's")
	G.keys = { TOGGLEBACKPACK = { "F12" }, OPENALLBAGS = { "TAB" } }
	local named = KB:MainBagKey(KB:BagKeys())
	check(KB:MainBagAction() == "OPENALLBAGS" and named ~= "F12" and named:upper() == "TAB", "a player's own key on Open All Bags, F12 left on Toggle Backpack: Open All Bags', the key BagSmith names (" .. tostring(named) .. ")")
	G.keys = { OPENALLBAGS = { "B" } }
	check(KB:MainBagAction() == "OPENALLBAGS", "only Open All Bags has a key: that one")
	G.keys = { TOGGLEBACKPACK = { "F12" } }
	check(KB:MainBagAction() == "TOGGLEBACKPACK", "nothing but a function key: the first of them")
	G.keys = { TOGGLEBACKPACK = { "PAD4" }, OPENALLBAGS = { "B" } }
	check(KB:MainBagAction() == "TOGGLEBACKPACK" and KB:MainBagAction(true) == "OPENALLBAGS", "a gamepad's button on Toggle Backpack, B on Open All Bags: for the keyboard alone it is Open All Bags'")
	G.keys = {}
	check(KB:MainBagAction() == nil, "no key on either: none")
	G.keys = { TOGGLEBAG1 = { "F8" } }
	check(KB:MainBagAction() == nil, "one bag's own key is not the bag key")
	local realKey = _G.GetBindingKey
	_G.GetBindingKey = nil
	check(KB:MainBagAction() == nil, "the game can't be asked: none")
	_G.GetBindingKey = realKey
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 2. His case: the game's bags combined, a reagent bag, B on Toggle Backpack
------------------------------------------------------------------------
do
	local n, M, G, settle = boot()
	local H, V = n.Hooks, n.Window.main
	key(G); settle()
	check(n.Window:IsShown() and onScreen(G) == "", "(setup) the bag key opens BagSmith's bags, none of Blizzard's on the screen")
	local opener, what = H:VisitOpener()
	check(opener == "OpenBackpack" and what == "the backpack, as the bag key opens it", "what the click will open: the backpack, as his key does")
	local at = #G.calls + 1
	click(V.btnBlizzard)
	check(onScreen(G) == "combined" and not n.Window:IsShown() and H.visiting == true, "the click: Blizzard's combined bags are open and BagSmith's shut (" .. onScreen(G) .. ")")
	check(not G.own[5]:IsShown(), "the reagent bag's own window is NOT opened with them (it was: the bag key does not close it)")
	check(called(G, at) == "OpenBackpack", "by the game's own OpenBackpack, called once, and not its open-all (" .. called(G, at) .. ")")
	settle()
	check(onScreen(G) == "combined" and H.visiting == true and #M.screen == 0, "frames later: still open, nothing said")
	-- the bag key closes them: the visit is over
	key(G); settle()
	check(onScreen(G) == "" and H:BlizzardBagsShown() == false, "the bag key closes them: none of Blizzard's bags is on the screen")
	check(H.visiting == false, "so the visit is over")
	check(not n.Window:IsShown(), "and that press does not open BagSmith as well")
	key(G); settle()
	check(n.Window:IsShown() and onScreen(G) == "", "the next press opens BagSmith's bags, not Blizzard's (he was stuck here)")
	key(G); settle()
	check(not n.Window:IsShown() and onScreen(G) == "", "and the next closes them")
	-- again, and closed with Escape this time (the game's close-all)
	key(G); settle()
	click(V.btnBlizzard); settle()
	check(onScreen(G) == "combined" and H.visiting == true, "a second visit: the same")
	CloseAllBags(); settle()
	check(onScreen(G) == "" and H.visiting == false, "closed with Escape: over, as before")
	key(G); settle()
	check(n.Window:IsShown(), "and the bag key opens BagSmith")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end
do
	-- as it was until now, shown with the game's open-all in the click's place: the reagent bag's window stays, and the visit with it
	local n, M, G, settle = boot()
	local H, V = n.Hooks, n.Window.main
	H.VisitOpener = function() return "OpenAllBags", "every bag" end
	key(G); settle()
	click(V.btnBlizzard); settle()
	check(onScreen(G) == "combined+reagent", "(the old way: the click opens the combined bags and the reagent bag's window)")
	key(G); settle()
	check(onScreen(G) == "reagent" and H.visiting == true and H:BlizzardBagsShown() == true, "(his /run lines: after the bag key, bag 5 is still on the screen and the visit is still on)")
	key(G); settle()
	check(onScreen(G) == "combined+reagent" and not n.Window:IsShown(), "(and the next press opens Blizzard's bags again: stuck)")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 3. Every other case is as it was: the game's open-all, and the same key closes it all
------------------------------------------------------------------------
for _, c in ipairs({
	{ tag = "combined bags, the bag key on Open All Bags", o = { keys = { OPENALLBAGS = { "B" } } }, action = "OPENALLBAGS", open = "combined+reagent" },
	{ tag = "combined bags, a player's key on Open All Bags and F12 left on Toggle Backpack", o = { keys = { TOGGLEBACKPACK = { "F12" }, OPENALLBAGS = { "TAB" } } }, action = "OPENALLBAGS", open = "combined+reagent" },
	{ tag = "combined bags, a gamepad's button on Toggle Backpack and B on Open All Bags", o = { keys = { TOGGLEBACKPACK = { "PAD4" }, OPENALLBAGS = { "B" } } }, action = "OPENALLBAGS", open = "combined+reagent" },
	{ tag = "separate bags, Forever's own keys", o = { combined = false }, action = "TOGGLEBACKPACK", open = "bag0+bag1+bag2+bag3+bag4+reagent" },
	{ tag = "separate bags, the bag key on Open All Bags", o = { combined = false, keys = { OPENALLBAGS = { "B" } } }, action = "OPENALLBAGS", open = "bag0+bag1+bag2+bag3+bag4+reagent" },
	{ tag = "combined bags, no key on the bags at all", o = { keys = {} }, action = nil, open = "combined+reagent" },
	{ tag = "combined bags, the game can't be asked for its keys", o = { noKeys = true }, action = nil, open = "combined+reagent" },
}) do
	local T = c.tag .. ": "
	local n, M, G, settle = boot(c.o)
	local H, V = n.Hooks, n.Window.main
	n.Window:Show(); settle()
	local opener = H:VisitOpener()
	check(opener == "OpenAllBags", T .. "the click opens every bag, as it has since 2.7.0")
	local at = #G.calls + 1
	click(V.btnBlizzard); settle()
	check(onScreen(G) == c.open and H.visiting == true and called(G, at):find("^OpenAllBags") ~= nil, T .. "they are open (" .. onScreen(G) .. ")")
	if c.action then
		key(G, c.action); settle()
		check(onScreen(G) == "" and H.visiting == false, T .. "the bag key closes all of them: the visit is over (" .. onScreen(G) .. ")")
		key(G, c.action); settle()
		check(n.Window:IsShown() and onScreen(G) == "", T .. "and the next press opens BagSmith")
	else
		CloseAllBags(); settle()
		check(onScreen(G) == "" and H.visiting == false, T .. "closed with Escape: over")
	end
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end
do
	-- combined bags and no reagent bag: either way opens the one window
	local n, M, G, settle = boot({ reagent = false })
	local H, V = n.Hooks, n.Window.main
	n.Window:Show(); settle()
	click(V.btnBlizzard); settle()
	check(onScreen(G) == "combined" and H.visiting == true, "combined bags, no reagent bag: the combined bags open")
	key(G); settle()
	check(onScreen(G) == "" and H.visiting == false, "the bag key closes them: over")
	_G.BagSmithDB = nil
	-- the game's settings can't be read, or it has no OpenBackpack: the game's open-all, as before
	n, M, G, settle = boot()
	H = n.Hooks
	_G.ContainerFrameSettingsManager = nil
	check(H:VisitOpener() == "OpenAllBags", "no settings to ask whether the game's bags are combined: every bag, as before")
	_G.ContainerFrameSettingsManager = { IsUsingCombinedBags = function() error("no") end }
	check(H:VisitOpener() == "OpenAllBags", "asking fails: every bag")
	_G.ContainerFrameSettingsManager = { IsUsingCombinedBags = function() return true end }
	local realOpen = _G.OpenBackpack
	_G.OpenBackpack = nil
	check(H:VisitOpener() == "OpenAllBags", "no OpenBackpack in the game: every bag")
	_G.OpenBackpack = realOpen
	check(H:VisitOpener() == "OpenBackpack", "(and with both: the backpack)")
	_G.BagSmithDB = nil
	-- with the Controller UI on the click opens nothing itself, as since 2.6.1
	n, M, G, settle = boot({ pad = true })
	H = n.Hooks
	n.Window:Show(); settle()
	local at = #G.calls + 1
	click(n.Window.main.btnBlizzard); settle()
	check(H.visiting == true and onScreen(G) == "" and not called(G, at):find("Open", 1, true), "with the Controller UI on: BagSmith stands aside and opens nothing itself (" .. called(G, at) .. ")")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 4. The rule that stays: the visit lasts while any of Blizzard's bags is on the screen
------------------------------------------------------------------------
do
	local n, M, G, settle = boot()
	local H, V = n.Hooks, n.Window.main
	n.Window:Show(); settle()
	click(V.btnBlizzard); settle()
	G.own[5]:Show()   -- (the player opens the reagent bag's window himself, from the bag bar)
	settle()
	key(G); settle()
	check(onScreen(G) == "reagent" and H.visiting == true, "a bag window the player opened himself is still on the screen: the visit goes on, by its rule")
	G.own[5]:Hide(); settle()   -- (its own close button)
	check(onScreen(G) == "" and H.visiting == false, "he closes it: over")
	key(G); settle()
	check(n.Window:IsShown(), "and the bag key opens BagSmith")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 5. The build
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n\r]+)") or ""
	local major, minor, patch, beta = ver:match("^(%d+)%.(%d+)%.(%d+)%-?b?e?t?a?(%d*)$")
	major, minor, patch, beta = tonumber(major), tonumber(minor), tonumber(patch), tonumber(beta)
	local later = major and (major > 2 or (major == 2 and (minor > 7 or (minor == 7 and (patch > 2 or (patch == 2 and (beta == nil or beta >= 5)))))))
	check(later, "the version: 2.7.2-beta5 or later (" .. ver .. ")")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.7%.2\n(.-)\n## 2%.7%.1\n") or ""
	local flat = sec:gsub("\n  ", " ")
	local fixed = flat:match("\nFixed:\n(.*)$") or ""
	check(fixed:find("\n- After the 'Blizzard's Bags' button, closing Blizzard's bags with your bag key now brings BagSmith back.", 1, true) ~= nil, "the changelog's fix")
	check(fixed:find("With Blizzard's bags combined, the button also opened the reagent bag's own window, which that key doesn't close, so the key kept opening Blizzard's bags until you closed them another way.", 1, true) ~= nil, "what went wrong, in a player's words")
	check(fixed:find("The button now opens what your bag key opens.", 1, true) ~= nil, "and what it does now")
	check(select(2, ("\n" .. fixed):gsub("\n%- ", "")) == 2, "two fixes in 2.7.2 now")
	local long, dash = false, false
	for line in (sec .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no line over 116 characters, no dashes")
	check(not flat:find("add%-on") and not flat:find("game's bags", 1, true) and not flat:find("TOGGLEBACKPACK", 1, true), "the words players know: Blizzard's bags, your bag key")
	local card
	for _, e in ipairs((function() local n = boot(); local t = n.WhatsNew.ENTRIES; _G.BagSmithDB = nil; return t end)()) do if e.v == "2.7.2" then card = e end end
	check(card and #card.items == 4 and card.items[4] == "|cfffac775Back to BagSmith with Your Bag Key:|r after the 'Blizzard's Bags' button, closing Blizzard's bags with your bag key now always brings BagSmith back.", "the card's fourth item, for this fix")
	local hooks = slurp("BagSmith/Core/Hooks.lua")
	local code = hooks:gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
	check(code:find('if which == "OpenBackpack" then ok, err = pcall(OpenBackpack) else ok, err = pcall(OpenAllBags) end', 1, true) ~= nil, "the click asks which to call: the game's OpenBackpack or its OpenAllBags, each named where it is called")
	check(select(2, code:gsub("pcall%(OpenBackpack%)", "")) == 1 and select(2, code:gsub("pcall%(OpenAllBags%)", "")) == 1, "each in that one place")
end
