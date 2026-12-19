-- ======== 2.7.2-beta6: a visit to Blizzard's bags ends when the main bags close ========
-- Shweep, with production approved and under way: "wait just noticed one bug": "if you click 'blizzard's bags' button
-- and then close those bags w/ bag keybind 'b' then you are stuck with blizzards bags opening w/ subsequent 'b' keybind
-- presses until you close them w/ esc or the click close". His /bs debug and two /run lines from the game: the bag key
-- runs TOGGLEBACKPACK, the game's bags are combined, the click "opened by the click (they are open)", and after one
-- press of the key: "visiting true bags shown true", "6 bag 5 visible true", "combined false false".
-- So: the click opens every one of the game's bags, which with combined bags is two windows, the combined one and the
-- reagent bag's own (bag 5, always a window of its own); Toggle Backpack, Forever's stock action for B, closes only
-- the combined one; one of Blizzard's bags was still on the screen, so the visit went on.
-- beta5 made the click open only what that key closes (this file was its set). His answer: "what if the player
-- actually really does expect that to open up all of their blizzard bags? ... I don't think it really solves the exact
-- problem"; and of the other way put to him, with the gamepad left as it is: "we can handle it one way for controller
-- and a different way for keyboard", "Please just go ahead and build the beta and let's see if it works".
-- Core/Hooks.lua: the click opens every bag again (the game's OpenAllBags, as since 2.7.0); Hooks:BlizzardMainBagsShown;
-- the visit ends when the main bags close (the combined window, or the backpack's own), and another of Blizzard's bag
-- windows still on the screen then goes under BagSmith's hidden frame as it stands in again. With the Controller UI
-- on: as before, every bag closed.
-- The game's bag functions are modelled here as its own source has them (facts, in this file's words):
--   * combined bags: one window for bags 0 to 4; the reagent bag (5) always has its own;
--   * Toggle Backpack: combined, it shows or hides the combined window; separate, it closes EVERY bag when the
--     backpack is open, and opens the backpack alone when it is not;
--   * Open All Bags' key: it closes each open bag, and opens them all again if fewer were open than there are;
--   * the game's open-all: nothing when any bag is open, else every bag.
-- (2.7.3-beta1, by design) The click no longer calls the game's open-all from BagSmith's code: that call left
-- BagSmith's mark on the game's bag setup, and after a bank visit the game refused protected item uses (a player's
-- report and log; Shweep's try: "I did get: false BagSmith"). A mouse click is now a secure button's, which presses the
-- game's own bag bar buttons (tests/bagbar.lua): every bag still opens in the one press, by the game's own ToggleBag,
-- once a bag window. Everything this set says about the visit's end stands as it was.
--   1. His case.  2. Other keys and separate bags.  3. What keeps a visit on, and what does not.
--   4. With the Controller UI on: as it was.  5. In combat.  6. The source.  7. The build.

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
	-- (2.7.3-beta1) a whole click of the mouse is one press: its lines are one frame's work
	G.frame = function(fn)
		if depth == 0 then M.runTimers() end
		depth = depth + 1
		local ok, e = pcall(fn)
		depth = depth - 1
		if not ok then error(e, 0) end
	end
	-- (2.7.3-beta1) the game's ToggleBag, which its bag bar buttons call: a held bag with combined bags shows or hides
	-- the combined window; otherwise a bag's own window is shown or hidden, the backpack's closing closing every bag
	_G.ToggleBag = press("ToggleBag", function(bag)
		if G.combined and bag <= 4 then if CB:IsShown() then CB:Hide() else CB:Show() end return end
		if not has(bag) then return end
		if own[bag]:IsShown() then
			if bag == 0 then for b2 = 0, 5 do closeBag(b2) end else own[bag]:Hide() end
		else own[bag]:Show() end
	end)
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
	G.bar = dofile("tests/bagbar.lua")(M, { frame = G.frame })   -- (2.7.3-beta1) the game's bag bar
	M.faithfulVisibility = true
	UIParent:Show(); ContainerFrameContainer:Show()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	return n, M, G, settle
end
-- the player's bag key: the game's function behind its action
local function key(G, action)
	if (action or "TOGGLEBACKPACK") == "TOGGLEBACKPACK" then ToggleBackpack() else ToggleAllBags() end
end
-- (2.7.3-beta1) a click of the mouse, as the game routes it: to the secure button over the Blizzard's Bags button where
-- BagSmith has put one, else to the button itself
local function click(b) local M = require("mock"); M.game.bar.mouseClick(b) end
-- which of the game's bag windows are on the screen
local function onScreen(G)
	local t = {}
	if G.CB:IsVisible() then t[#t + 1] = "combined" end
	for bag = 0, 5 do if G.own[bag]:IsVisible() then t[#t + 1] = (bag == 5) and "reagent" or ("bag" .. bag) end end
	return table.concat(t, "+")
end
local function called(G, from) local t = {}; for i = from, #G.calls do t[#t + 1] = G.calls[i] end return table.concat(t, ",") end

------------------------------------------------------------------------
-- 1. His case: the game's bags combined, a reagent bag, B on Toggle Backpack
------------------------------------------------------------------------
do
	local n, M, G, settle = boot()
	local H, V = n.Hooks, n.Window.main
	key(G); settle()
	check(n.Window:IsShown() and onScreen(G) == "", "(setup) the bag key opens BagSmith's bags, none of Blizzard's on the screen")
	local at = #G.calls + 1
	click(V.btnBlizzard)
	check(onScreen(G) == "combined+reagent" and not n.Window:IsShown() and H.visiting == true, "the click: every one of Blizzard's bags is open, the reagent bag's own window too (" .. onScreen(G) .. ")")
	check(called(G, at) == "ToggleBag,ToggleBag" and table.concat(G.bar.clicks, ",") == "MainMenuBarBackpackButton,CharacterReagentBag0Slot", "by the game's own bag bar buttons, the backpack's and the reagent bag's, each pressed once (2.7.3-beta1; " .. called(G, at) .. ")")
	check(H:BlizzardMainBagsShown() == true and H:BlizzardBagsShown() == true, "the main bags are on the screen")
	settle()
	check(onScreen(G) == "combined+reagent" and H.visiting == true and #M.screen == 0, "frames later: still open, nothing said")
	-- the bag key closes the combined window, and only that
	key(G)
	check(G.own[5]:IsShown() and not G.CB:IsShown(), "the bag key closes the combined bags; the game leaves the reagent bag's window open (his /run: \"6 bag 5 visible true\")")
	settle()
	check(H.visiting == false, "the main bags are closed: the visit is over (he was stuck here)")
	check(onScreen(G) == "" and H:BlizzardBagsShown() == false, "and nothing of Blizzard's bags is left on the screen (" .. onScreen(G) .. ")")
	check(G.own[5]:GetParent() == H.parked and G.own[5]:IsShown(), "the reagent bag's window is under BagSmith's hidden frame, where the game still counts it open, like every bag while BagSmith stands in")
	check(not n.Window:IsShown(), "that press does not open BagSmith as well")
	key(G); settle()
	check(n.Window:IsShown() and onScreen(G) == "", "the next press opens BagSmith's bags, not Blizzard's")
	key(G); settle()
	check(not n.Window:IsShown() and onScreen(G) == "", "and the next closes them")
	-- a second visit: all of them again, and Escape ends it as before
	key(G); settle()
	click(V.btnBlizzard); settle()
	check(onScreen(G) == "combined+reagent" and H.visiting == true and G.own[5]:GetParent() ~= H.parked, "a second visit: every bag again, each in its own place (" .. onScreen(G) .. ")")
	CloseAllBags(); settle()
	check(onScreen(G) == "" and H.visiting == false, "closed with Escape: over, as before")
	key(G); settle()
	check(n.Window:IsShown(), "and the bag key opens BagSmith")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 2. Other keys and separate bags
------------------------------------------------------------------------
for _, c in ipairs({
	{ tag = "combined bags, the bag key on Open All Bags", o = { keys = { OPENALLBAGS = { "B" } } }, action = "OPENALLBAGS", open = "combined+reagent" },
	{ tag = "separate bags, Forever's own keys", o = { combined = false }, action = "TOGGLEBACKPACK", open = "bag0+bag1+bag2+bag3+bag4+reagent" },
	{ tag = "separate bags, the bag key on Open All Bags", o = { combined = false, keys = { OPENALLBAGS = { "B" } } }, action = "OPENALLBAGS", open = "bag0+bag1+bag2+bag3+bag4+reagent" },
	{ tag = "combined bags, no reagent bag", o = { reagent = false }, action = "TOGGLEBACKPACK", open = "combined" },
	{ tag = "combined bags, no key on the bags at all", o = { keys = {} }, action = nil, open = "combined+reagent" },
	{ tag = "combined bags, the game can't be asked for its keys", o = { noKeys = true }, action = nil, open = "combined+reagent" },
}) do
	local T = c.tag .. ": "
	local n, M, G, settle = boot(c.o)
	local H, V = n.Hooks, n.Window.main
	n.Window:Show(); settle()
	local at = #G.calls + 1
	click(V.btnBlizzard); settle()
	check(onScreen(G) == c.open and H.visiting == true and called(G, at):find("^ToggleBag") ~= nil and not called(G, at):find("OpenAllBags", 1, true), T .. "the click opens every bag (" .. onScreen(G) .. ")")
	if c.action then
		key(G, c.action); settle()
		check(onScreen(G) == "" and H.visiting == false, T .. "the bag key closes them: the visit is over (" .. onScreen(G) .. ")")
		key(G, c.action); settle()
		check(n.Window:IsShown() and onScreen(G) == "", T .. "and the next press opens BagSmith")
	else
		CloseAllBags(); settle()
		check(onScreen(G) == "" and H.visiting == false, T .. "closed with Escape: over")
	end
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 3. What keeps a visit on, and what does not
------------------------------------------------------------------------
do
	-- combined: closing the reagent bag's window alone changes nothing; closing the combined one ends it
	local n, M, G, settle = boot()
	local H, V = n.Hooks, n.Window.main
	n.Window:Show(); settle()
	click(V.btnBlizzard); settle()
	G.own[5]:Hide(); settle()   -- (its own close button)
	check(onScreen(G) == "combined" and H.visiting == true, "the reagent bag's window closed by its own button: the main bags are still open, the visit goes on")
	G.own[5]:Show(); settle()   -- (opened again by the player, from the bag bar)
	check(onScreen(G) == "combined+reagent" and H.visiting == true, "(opened again by the player)")
	G.CB:Hide(); settle()   -- (the combined window's own close button, were it to close that window alone)
	check(H.visiting == false and onScreen(G) == "", "the combined window closed: over, and the window the player opened himself goes out of sight with it")
	key(G); settle()
	check(n.Window:IsShown(), "the bag key opens BagSmith")
	_G.BagSmithDB = nil
	-- BagSmith's own bags opened during a visit: both stay while Blizzard's main bags are on the screen
	n, M, G, settle = boot()
	H, V = n.Hooks, n.Window.main
	n.Window:Show(); settle()
	click(V.btnBlizzard); settle()
	n.Window:Show(); settle()
	check(n.Window:IsShown() and onScreen(G) == "combined+reagent" and H.visiting == true, "BagSmith's bags opened beside them: both stay, BagSmith never closes Blizzard's main bags")
	key(G); settle()
	check(H.visiting == false and onScreen(G) == "" and n.Window:IsShown(), "the bag key closes Blizzard's: over, BagSmith's bags still open")
	_G.BagSmithDB = nil
	-- BagSmith's bags opened while only another window of Blizzard's is on the screen: over
	n, M, G, settle = boot()
	H = n.Hooks
	n.Window:Show(); settle()
	H.visiting = true
	G.own[5]:SetParent(ContainerFrameContainer); G.own[5]:Show()
	H:EndVisit(); settle()
	check(H.visiting == false and onScreen(G) == "", "a visit with none of the main bags on the screen ends when BagSmith stands in, whatever else is open")
	_G.BagSmithDB = nil
end
do
	-- separate bags: one bag's window closed changes nothing; the backpack's own window closed ends it
	local n, M, G, settle = boot({ combined = false })
	local H, V = n.Hooks, n.Window.main
	n.Window:Show(); settle()
	click(V.btnBlizzard); settle()
	G.own[3]:Hide(); settle()
	check(onScreen(G) == "bag0+bag1+bag2+bag4+reagent" and H.visiting == true, "separate bags, one bag's window closed: the visit goes on (" .. onScreen(G) .. ")")
	G.own[0]:Hide(); settle()
	check(H.visiting == false and onScreen(G) == "", "the backpack's own window closed: over, and the other bags' windows go out of sight (" .. onScreen(G) .. ")")
	key(G); settle()
	check(n.Window:IsShown() and onScreen(G) == "", "the bag key opens BagSmith")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 4. With the Controller UI on: as it was
------------------------------------------------------------------------
do
	local n, M, G, settle = boot({ pad = true })
	local H, V = n.Hooks, n.Window.main
	n.Window:Show(); settle()
	local at = #G.calls + 1
	click(V.btnBlizzard); settle()
	check(H.visiting == true and onScreen(G) == "" and not called(G, at):find("Open", 1, true), "the click: BagSmith stands aside and opens nothing itself (" .. called(G, at) .. ")")
	ToggleBackpack(); settle()   -- (the game's own bag command, from the player's press: the combined window alone)
	check(onScreen(G) == "combined" and H.visiting == true, "the game's own bag command opens the combined bags, and nothing else")
	G.own[5]:Show(); settle()   -- (the player opens the reagent bag's window himself)
	ToggleBackpack(); settle()
	check(onScreen(G) == "reagent" and H.visiting == true, "the combined bags closed with another window of Blizzard's open: the visit goes on, as it always has with a gamepad")
	check(G.own[5]:GetParent() ~= H.parked, "and BagSmith hides nothing of the game's there")
	check(H.VisitDone() == false, "(the rule there: every bag closed)")
	G.own[5]:Hide(); settle()
	check(onScreen(G) == "" and H.visiting == false, "that window closed too: over")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 5. In combat: the end waits for combat's end
------------------------------------------------------------------------
do
	local n, M, G, settle = boot()
	local H, V = n.Hooks, n.Window.main
	n.Window:Show(); settle()
	click(V.btnBlizzard); settle()
	M.combat = true
	key(G); settle()
	check(H.visiting == true and G.own[5]:GetParent() ~= H.parked and onScreen(G) == "reagent", "the main bags closed in combat: nothing of the game's is moved, the visit waits")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	check(H.visiting == false and onScreen(G) == "", "combat over: the visit ends, the other window out of sight")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 6. The source
------------------------------------------------------------------------
do
	local hooks = slurp("BagSmith/Core/Hooks.lua")
	local code = hooks:gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
	check(select(2, code:gsub("pcall%(OpenAllBags%)", "")) == 0 and not code:find("OpenBackpack", 1, true), "(2.7.3-beta1) BagSmith's code calls none of the game's bag functions, the open-all neither (beta5's other way is gone too)")
	check(not code:find("VisitOpener", 1, true) and not slurp("BagSmith/Core/KeyBinds.lua"):find("MainBagAction", 1, true), "and so are its helpers")
	check(code:find("if padOn() then return not Hooks:BlizzardBagsShown() end", 1, true) and code:find("return not Hooks:BlizzardMainBagsShown()", 1, true), "the visit's end: every bag with a gamepad, the main bags otherwise")
	check(select(2, code:gsub("not visitDone%(%)", "")) == 2, "asked in both places a visit can end")
	local n = boot()
	check(type(n.Hooks.BlizzardMainBagsShown) == "function" and n.Hooks.VisitOpener == nil and n.KeyBinds.MainBagAction == nil, "(and at run time)")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 7. The build
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n\r]+)") or ""
	local major, minor, patch, beta = ver:match("^(%d+)%.(%d+)%.(%d+)%-?b?e?t?a?(%d*)$")
	major, minor, patch, beta = tonumber(major), tonumber(minor), tonumber(patch), tonumber(beta)
	local later = major and (major > 2 or (major == 2 and (minor > 7 or (minor == 7 and (patch > 2 or (patch == 2 and (beta == nil or beta >= 6)))))))
	check(later, "the version: 2.7.2-beta6 or later (" .. ver .. ")")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.7%.2\n(.-)\n## 2%.7%.1\n") or ""
	local flat = sec:gsub("\n  ", " ")
	local fixed = flat:match("\nFixed:\n(.*)$") or ""
	check(fixed:find("\n- After the 'Blizzard's Bags' button, closing Blizzard's bags with your bag key now brings BagSmith back.", 1, true) ~= nil, "the changelog's fix")
	check(fixed:find("With Blizzard's bags combined, the reagent bag's own window stayed open, since that key doesn't close it, and the key kept opening Blizzard's bags until you closed them another way.", 1, true) ~= nil, "what went wrong, in a player's words")
	check(fixed:find("Now BagSmith is back as soon as the main bags close, and any other window of Blizzard's bags is put away with them.", 1, true) ~= nil, "and what happens now")
	check(not flat:find("The button now opens what your bag key opens", 1, true), "(beta5's sentence is gone)")
	check(select(2, ("\n" .. fixed):gsub("\n%- ", "")) == 2, "two fixes in 2.7.2")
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
end
