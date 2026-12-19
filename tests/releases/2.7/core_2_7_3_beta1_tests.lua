-- ======== 2.7.3-beta1: the Blizzard's Bags button no longer opens the game's bags from BagSmith's code ========
-- A player's report (19 Dec, through Shweep): the game refused to learn plans, then to put a shield spike on a shield,
-- "BagSmith tried to call the protected function", until BagSmith was turned off. Their taint log named the place: the
-- game's own right-click use of an item, refused because the bank panel's bank type carried an addon's mark, and every
-- item right-click reads that. Read in the game's source and then tried by Shweep in his game ("I did get: false
-- BagSmith"): since 2.7.0 the Blizzard's Bags button, clicked with the mouse, called the game's OpenAllBags from
-- BagSmith's code; the game's bag setup was then written under BagSmith's mark; the next bank visit passed the mark on;
-- and until a /reload the game refused the item uses it protects.
-- The fix, his pick of the two put to him (of a plain game macro pressing the game's backpack button: "B worked with
-- that Macro"): one press is kept, and the game opens its own bags. Core/Hooks.lua: BagSmith's code calls none of the
-- game's bag functions; while the pointer rests on the button a secure button of the screen's lies over it
-- (Hooks:OfferClick), and its click presses the game's own bag bar buttons (Hooks:ClickMacro), BagSmith standing aside
-- before and closing its own bags after. With a modifier held, an item on the pointer, in combat, with the Controller
-- UI on, or on a client without those buttons: the two steps, as before 2.7.0.
-- The game's side is modelled as its source has it (2.7.2-beta6's model, and tests/bagbar.lua for its bag bar and how
-- a mouse click and a secure button's macro are acted on). What a mark is cannot be modelled here: only his game says
-- the marks are gone (the checklist's line).
--   1. One press, by the game's own buttons.  2. What is pressed, by how the game shows its bags.
--   3. The secure button: whose it is, where it lies, when it goes.  4. When it is the two steps.
--   5. The visit after it.  6. The source.  7. The build.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local STOCK = { TOGGLEBACKPACK = { "B", "F12" }, OPENALLBAGS = { "SHIFT-B" } }   -- Forever's own keys
-- o: combined (default true), reagent (default true), pad (the Controller UI on), without (bag bar buttons the client lacks)
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	dofile("tests/controller.lua")(M, o.pad and { on = true } or { uninstall = true })
	local CB = CreateFrame("Frame", "ContainerFrameCombinedBags", ContainerFrameContainer)
	CB:Hide(); CB:SetID(0)
	local G = { combined = o.combined ~= false, reagent = o.reagent ~= false, keys = STOCK, calls = {} }
	M.game = G
	_G.ContainerFrameSettingsManager = { IsUsingCombinedBags = function() return G.combined end }
	local own = {}
	for bag = 0, 5 do local f = _G["ContainerFrame" .. (bag + 1)]; f:SetParent(ContainerFrameContainer); f:Hide(); f:SetID(bag); own[bag] = f end
	G.own, G.CB = own, CB
	local function window(bag) return (G.combined and bag <= 4) and CB or own[bag] end
	local function has(bag) return bag <= 4 or G.reagent end
	local function isOpen(bag) return has(bag) and window(bag):IsShown() end
	local function openBag(bag) if has(bag) and not G.stuck then window(bag):Show() end end
	local function closeBag(bag) window(bag):Hide() end
	local depth = 0
	local function press(name, fn)
		return function(...)
			if depth == 0 then M.runTimers() end
			depth = depth + 1
			G.calls[#G.calls + 1] = name
			local ok, e = pcall(fn, ...)
			depth = depth - 1
			if not ok then error(e, 0) end
		end
	end
	G.frame = function(fn)
		if depth == 0 then M.runTimers() end
		depth = depth + 1
		local ok, e = pcall(fn)
		depth = depth - 1
		if not ok then error(e, 0) end
	end
	_G.ToggleBag = press("ToggleBag", function(bag)
		if G.combined and bag <= 4 then if CB:IsShown() then CB:Hide() elseif not G.stuck then CB:Show() end return end
		if not has(bag) then return end
		if own[bag]:IsShown() then
			if bag == 0 then for b2 = 0, 5 do closeBag(b2) end else own[bag]:Hide() end
		else openBag(bag) end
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
	_G.GetBindingKey = function(action) return unpack(G.keys[action] or {}) end
	M.screen = {}
	_G.UIErrorsFrame = { AddMessage = function(_, msg) M.screen[#M.screen + 1] = msg end }
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	G.bar = dofile("tests/bagbar.lua")(M, { frame = G.frame, without = o.without })
	M.faithfulVisibility = true
	UIParent:Show(); ContainerFrameContainer:Show()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	return n, M, G, settle
end
local function key(G) ToggleBackpack() end   -- (Forever's stock B)
local function onScreen(G)
	local t = {}
	if G.CB:IsVisible() then t[#t + 1] = "combined" end
	for bag = 0, 5 do if G.own[bag]:IsVisible() then t[#t + 1] = (bag == 5) and "reagent" or ("bag" .. bag) end end
	return table.concat(t, "+")
end
local function called(G, from) local t = {}; for i = from, #G.calls do t[#t + 1] = G.calls[i] end return table.concat(t, ",") end
local function said(M, from) local t = {}; for i = from, #M.log do t[#t + 1] = tostring(M.log[i]) end return table.concat(t, " // ") end
local function secure() return _G.BagSmithBlizzardBagsClick end
local function inTree(top, f) local x = f; for _ = 1, 30 do if not x then return false end if x == top then return true end x = x.GetParent and x:GetParent() end return false end
local WHEN = "[nocombat]"
local function lines(...) local t = {}; for _, name in ipairs({ ... }) do t[#t + 1] = "/click " .. WHEN .. " " .. name end return table.concat(t, "\n") end
local TWO_STEPS = "BagSmith is standing aside. Press your bag key (B) and Blizzard's bags will open. BagSmith is back when you close them."

------------------------------------------------------------------------
-- 1. One press, by the game's own buttons (his case: the game's bags combined, a reagent bag)
------------------------------------------------------------------------
do
	local n, M, G, settle = boot()
	local H, V, BAR = n.Hooks, n.Window.main, nil
	BAR = G.bar
	key(G); settle()
	check(n.Window:IsShown() and onScreen(G) == "" and secure() == nil, "(setup) BagSmith's bags open, none of Blizzard's on the screen, no secure button made yet")
	-- the pointer comes onto the button
	local s = BAR.hover(V.btnBlizzard)
	check(s ~= nil and s:IsShown() and s.over == V.btnBlizzard, "the pointer on the Blizzard's Bags button: a secure button lies over it")
	check(s:GetAttribute("type") == "macro" and s:GetAttribute("macrotext") == lines("MainMenuBarBackpackButton", "CharacterReagentBag0Slot"), "ready to press the game's own backpack button and its reagent bag's (" .. tostring(s:GetAttribute("macrotext")):gsub("\n", " | ") .. ")")
	check(H.visiting == false and n.Window:IsShown() and onScreen(G) == "", "nothing has happened yet: BagSmith's bags open, BagSmith standing in")
	-- the click
	local at, log = #G.calls + 1, #M.log + 1
	BAR.mouseClick(V.btnBlizzard)
	check(onScreen(G) == "combined+reagent" and not n.Window:IsShown() and H.visiting == true, "the click: every one of Blizzard's bags is open and BagSmith's are shut, in that one press (" .. onScreen(G) .. ")")
	check(table.concat(BAR.clicks, ",") == "MainMenuBarBackpackButton,CharacterReagentBag0Slot" and called(G, at) == "ToggleBag,ToggleBag", "by the game's own bag bar buttons, each pressed once (" .. called(G, at) .. ")")
	check(not called(G, 1):find("OpenAllBags", 1, true), "the game's open-all was never called")
	check(G.CB:GetParent() ~= H.parked and G.own[5]:GetParent() ~= H.parked, "each window in its own place")
	check(not s:IsShown() and s.over == nil, "the secure button is away again")
	settle()
	check(onScreen(G) == "combined+reagent" and H.visiting == true and #M.screen == 0 and not said(M, log):find("standing aside", 1, true), "frames later: still open, and nothing was said (there is no second step to explain)")
	check(H.openedThem == nil, "nothing is remembered for the session: BagSmith opened nothing")
	-- the visit ends as it has since 2.7.2
	key(G); settle()
	check(H.visiting == false and onScreen(G) == "" and not n.Window:IsShown(), "the bag key closes the main bags: the visit is over, and that press does not open BagSmith")
	key(G); settle()
	check(n.Window:IsShown() and onScreen(G) == "", "the next press opens BagSmith's bags")
	-- and again
	BAR.clicks = {}
	BAR.mouseClick(V.btnBlizzard); settle()
	check(onScreen(G) == "combined+reagent" and H.visiting == true and #BAR.clicks == 2, "a second visit: the same")
	CloseAllBags(); settle()
	check(H.visiting == false and onScreen(G) == "", "closed with Escape: over")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 2. What is pressed, by how the game shows its bags
------------------------------------------------------------------------
do
	-- separate bags: each bag's own button
	local n, M, G, settle = boot({ combined = false })
	local H, V, BAR = n.Hooks, n.Window.main, G.bar
	n.Window:Show(); settle()
	check(H:ClickMacro() == lines("MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot"), "the game's bags separate: the backpack's button, each bag's and the reagent bag's, in that order")
	check(#H:ClickMacro() <= 255 and H.CLICK_MAX == 255, "within a macro's 255 characters (" .. #H:ClickMacro() .. ")")
	local keep = H.CLICK_WHEN
	H.CLICK_WHEN = "[nomod,nocombat,nostealth,nomounted]"
	check(H:ClickMacro() == nil, "(were its lines ever longer than a macro may be: none, the two steps)")
	H.CLICK_WHEN = keep
	BAR.mouseClick(V.btnBlizzard); settle()
	check(onScreen(G) == "bag0+bag1+bag2+bag3+bag4+reagent" and H.visiting == true and not n.Window:IsShown(), "the click opens every bag's own window (" .. onScreen(G) .. ")")
	check(#BAR.clicks == 6 and not called(G, 1):find("OpenAllBags", 1, true), "six buttons pressed, the game's open-all never called")
	key(G); settle()
	check(H.visiting == false and onScreen(G) == "", "the bag key closes them: over")
	_G.BagSmithDB = nil
	-- combined, no reagent bag in its slot: its button is pressed all the same and the game opens nothing for it
	n, M, G, settle = boot({ reagent = false })
	H, V, BAR = n.Hooks, n.Window.main, G.bar
	n.Window:Show(); settle()
	BAR.mouseClick(V.btnBlizzard); settle()
	check(onScreen(G) == "combined" and H.visiting == true, "no reagent bag: the one window, and the visit begun (" .. onScreen(G) .. ")")
	_G.BagSmithDB = nil
	-- a client whose bag bar has no reagent bag button: the line is left out
	n, M, G, settle = boot({ without = { CharacterReagentBag0Slot = true } })
	H = n.Hooks
	check(H:ClickMacro() == lines("MainMenuBarBackpackButton"), "a bag bar without a reagent bag button: the backpack's alone")
	check(H.GameBagsCombined() == true, "(the game is asked how it shows its bags, and only asked)")
	_G.ContainerFrameSettingsManager = nil
	_G.GetCVarBool = function(name) return name == "combinedBags" end
	check(H.GameBagsCombined() == true, "(where it cannot be asked: the game's own setting)")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 3. The secure button: whose it is, where it lies, when it goes
------------------------------------------------------------------------
do
	local n, M, G, settle = boot()
	local H, V, BAR = n.Hooks, n.Window.main, G.bar
	n.Window:Show(); settle()
	local vis = V.btnBlizzard
	vis.GetRect = function() return 200, 400, 24, 24 end
	vis.GetEffectiveScale = function() return 0.8 end
	vis:SetFrameStrata("HIGH"); vis:SetFrameLevel(7)
	local s = BAR.hover(vis)
	check(s and s:GetName() == H.CLICK_NAME and H.CLICK_NAME == "BagSmithBlizzardBagsClick", "its name")
	check(s.template == "SecureActionButtonTemplate" and s:GetAttribute("useOnKeyDown") == false, "one of the game's secure buttons, acting on the mouse button's release")
	check(s:GetParent() == UIParent and not inTree(V.frame, s), "the screen's own child, never BagSmith's window's")
	check(M.ProtectedTree(V.frame) == false, "so BagSmith's bags window holds nothing of the game's protected kind")
	local pt = s.points and s.points[1]
	check(pt and pt[1] == "BOTTOMLEFT" and pt[2] == UIParent and pt[3] == "BOTTOMLEFT" and math.abs(pt[4] - 160) < 0.01 and math.abs(pt[5] - 320) < 0.01,
		"placed by the screen's own measure, where the visible button is (a window at 80%: 200, 400 is 160, 320)")
	check(math.abs(s:GetWidth() - 19.2) < 0.01 and math.abs(s:GetHeight() - 19.2) < 0.01, "and as large as it shows")
	check(s:GetFrameStrata() == "HIGH" and s:GetFrameLevel() > 7, "in the button's layer, over it")
	check(H:OfferClick(vis) == true and s:IsShown(), "(asked again while it lies there: nothing changes)")
	-- the pointer leaves
	BAR.leave()
	check(not s:IsShown() and s.over == nil, "the pointer leaves: it is put away")
	check(H.visiting == false and n.Window:IsShown(), "and nothing has happened")
	-- BagSmith's window closes under the pointer
	BAR.hover(vis)
	check(s:IsShown(), "(over it again)")
	n.Window:Hide(); settle()
	check(not s:IsShown(), "BagSmith's bags close: it is put away")
	n.Window:Show(); settle()
	-- combat starts with the pointer on it: away while the game still lets it be hidden
	BAR.hover(vis)
	check(s:IsShown(), "(over it again)")
	M.fire("PLAYER_REGEN_DISABLED"); M.combat = true
	check(not s:IsShown() and s.over == nil, "combat starting: it is put away before the game locks it")
	-- in combat it is never offered, and BagSmith's window still opens and closes
	check(H:OfferClick(vis) == false and not s:IsShown(), "in combat: not offered")
	local ok = pcall(function() n.Window:Hide(); n.Window:Show() end)
	check(ok and n.Window:IsShown(), "BagSmith's bags close and open in combat as before")
	local log = #M.log + 1
	BAR.mouseClick(vis); settle()
	check(H.visiting == false and n.Window:IsShown() and said(M, log):find("BagSmith can't step aside in combat. Try again once combat ends.", 1, true) ~= nil and #BAR.clicks == 0, "a click in combat: refused with its words, nothing pressed")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	check(H:OfferClick(vis) == true, "combat over: offered again")
	BAR.leave()
	-- during a visit it is not offered
	H.visiting = true
	check(H:OfferClick(vis) == false, "during a visit: not offered")
	H.visiting = false
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
	-- made hidden (a frame of the game's starts shown), and never made in combat
	n, M, G, settle = boot()
	H = n.Hooks
	M.combat = true
	check(H:Clicker() == nil and not H.clicker and secure() == nil, "asked for in combat: not made, and not given up on")
	M.combat = false
	M.allStartShown = true
	local made = H:Clicker()
	M.allStartShown = nil
	check(made ~= nil and made == secure() and not made:IsShown() and made:GetAttribute("macrotext") == "", "made out of combat: hidden, with nothing to press yet")
	check(H:Clicker() == made, "(once)")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 4. When it is the two steps
------------------------------------------------------------------------
do
	-- a modifier held: the game's bag buttons would do something else, so none is pressed
	local n, M, G, settle = boot()
	local H, V, BAR = n.Hooks, n.Window.main, G.bar
	n.Window:Show(); settle()
	_G.IsModifiedClick = function() return true end
	local at, log = #G.calls + 1, #M.log + 1
	BAR.mouseClick(V.btnBlizzard); settle()
	check(#BAR.clicks == 0 and called(G, at) == "", "a modifier held: none of the game's buttons is pressed")
	check(H.visiting == true and not n.Window:IsShown() and onScreen(G) == "" and said(M, log):find(TWO_STEPS, 1, true) ~= nil and M.screen[#M.screen] == "Press your bag key (B) for Blizzard's bags", "BagSmith stands aside and says which press opens them: the two steps")
	_G.IsModifiedClick = function() return false end
	key(G); settle()
	check(onScreen(G) == "combined" and H.visiting == true, "and the bag key opens them")
	key(G); settle()
	check(H.visiting == false, "(over)")
	_G.BagSmithDB = nil
	-- an item on the pointer: the game's bag buttons would take it, so none is pressed and it stays on the pointer
	n, M, G, settle = boot()
	H, V, BAR = n.Hooks, n.Window.main, G.bar
	n.Window:Show(); settle()
	M.cursorItem = 2589
	log = #M.log + 1
	BAR.mouseClick(V.btnBlizzard); settle()
	check(#BAR.clicks == 0 and BAR.put == 0 and M.cursorItem == 2589, "an item on the pointer: nothing is pressed, and the item is still on the pointer")
	check(H.visiting == true and said(M, log):find(TWO_STEPS, 1, true) ~= nil, "the two steps")
	M.cursorItem = nil
	_G.BagSmithDB = nil
	-- the Controller UI on: a mouse click is the two steps, as it has been (the gamepad's A is its own one press)
	n, M, G, settle = boot({ pad = true })
	H, V, BAR = n.Hooks, n.Window.main, G.bar
	n.Window:Show(); settle()
	check(BAR.hover(V.btnBlizzard) == nil and H:OfferClick(V.btnBlizzard) == false and secure() == nil and not H.clicker, "the Controller UI on: no secure button, not even made")
	at = #G.calls + 1
	BAR.mouseClick(V.btnBlizzard); settle()
	check(H.visiting == true and not n.Window:IsShown() and onScreen(G) == "" and #BAR.clicks == 0 and not called(G, at):find("Open", 1, true), "its click: BagSmith stands aside and nothing is pressed or called")
	check(#M.screen == 1 and M.screen[1] == H.VISIT_HINT_PAD, "and it says so, in a gamepad's words")
	_G.BagSmithDB = nil
	-- a client without the game's backpack button: nothing to press, the two steps
	n, M, G, settle = boot({ without = { MainMenuBarBackpackButton = true } })
	H, V, BAR = n.Hooks, n.Window.main, G.bar
	n.Window:Show(); settle()
	check(H:ClickMacro() == nil and BAR.hover(V.btnBlizzard) == nil and H:OfferClick(V.btnBlizzard) == false and not H.clicker, "no backpack button on the client: nothing to press, no secure button")
	log = #M.log + 1
	BAR.mouseClick(V.btnBlizzard); settle()
	check(H.visiting == true and not n.Window:IsShown() and said(M, log):find(TWO_STEPS, 1, true) ~= nil, "the two steps")
	_G.BagSmithDB = nil
	-- the game brings nothing onto the screen for the press: the words, a frame later
	n, M, G, settle = boot()
	H, V, BAR = n.Hooks, n.Window.main, G.bar
	n.Window:Show(); settle()
	G.stuck = true
	log = #M.log + 1
	BAR.mouseClick(V.btnBlizzard)
	check(H.visiting == true and not n.Window:IsShown() and onScreen(G) == "" and #M.screen == 0 and #BAR.clicks == 2, "(setup) pressed, and the game showed nothing")
	settle()
	check(said(M, log):find(TWO_STEPS, 1, true) ~= nil and #M.screen == 1, "a frame later it says the next press is the player's")
	G.stuck = nil
	key(G); settle()
	check(onScreen(G) == "combined" and H.visiting == true, "and the bag key opens them")
	_G.BagSmithDB = nil
	-- BagSmith's own way in, asked for outright (what the visible button's own click does): never one of the game's calls
	n, M, G, settle = boot()
	H, V = n.Hooks, n.Window.main
	n.Window:Show(); settle()
	at, log = #G.calls + 1, #M.log + 1
	check(H:VisitBlizzardBags() == true, "(Hooks:VisitBlizzardBags)")
	settle()
	check(called(G, at) == "" and H.visiting == true and not n.Window:IsShown() and onScreen(G) == "" and said(M, log):find(TWO_STEPS, 1, true) ~= nil, "the two steps, and nothing of the game's called (" .. called(G, at) .. ")")
	-- the secure button's click in combat, were it still on the screen: nothing set, nothing pressed, the words
	n.Window:Show(); settle()
	check(H.visiting == false, "(BagSmith's bags opened: the visit that never began is over)")
	local s = G.bar.hover(V.btnBlizzard)
	check(s and s:IsShown(), "(the secure button over it)")
	M.combat = true
	log = #M.log + 1
	local ok, err = pcall(G.bar.secureClick, s)
	check(ok and #G.bar.clicks == 0 and H.visiting == false and said(M, log):find("BagSmith can't step aside in combat", 1, true) ~= nil, "its click with combat begun: nothing pressed, the combat words, no error (" .. tostring(err) .. ")")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 5. The visit after it: as 2.7.2 left it
------------------------------------------------------------------------
do
	local n, M, G, settle = boot()
	local H, V, BAR = n.Hooks, n.Window.main, G.bar
	n.Window:Show(); settle()
	BAR.mouseClick(V.btnBlizzard); settle()
	n.Window:Show(); settle()
	check(n.Window:IsShown() and onScreen(G) == "combined+reagent" and H.visiting == true, "BagSmith's bags opened beside them: both stay")
	check(H:OfferClick(V.btnBlizzard) == false, "and the button offers no second visit while one is on")
	local log0, screen0, at0 = #M.log + 1, #M.screen, #G.calls + 1
	BAR.mouseClick(V.btnBlizzard); settle()
	check(not n.Window:IsShown() and onScreen(G) == "combined+reagent" and H.visiting == true and called(G, at0) == "" and #BAR.clicks == 2, "the button clicked again then: BagSmith's bags close, Blizzard's stay as they are, nothing pressed or called")
	check(#M.screen == screen0 and not said(M, log0):find("standing aside", 1, true), "and nothing is said: there is no press to make")
	n.Window:Show(); settle()
	key(G); settle()
	check(H.visiting == false and onScreen(G) == "" and n.Window:IsShown(), "the bag key closes Blizzard's: over, BagSmith's bags still open")
	check(G.own[5]:GetParent() == H.parked, "the reagent bag's window under BagSmith's hidden frame, as every bag is while BagSmith stands in")
	-- turning the Controller UI on afterwards says what it always said, and no stronger line
	local log = #M.log + 1
	n.Controller:Enable(); settle()
	check(said(M, log):find(n.Buttons.RELOAD_NOTE, 1, true) ~= nil and not said(M, log):find("after BagSmith opened Blizzard's bags", 1, true), "the Controller UI turned on after such a visit: only the line it has always said")
	n.Controller:Disable(); settle()
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 6. The source: BagSmith's code calls none of the game's bag functions
------------------------------------------------------------------------
do
	local FUNCS = { "OpenAllBags", "CloseAllBags", "ToggleAllBags", "OpenBackpack", "CloseBackpack", "ToggleBackpack", "OpenBag", "CloseBag", "ToggleBag" }
	local toc = slurp("BagSmith/BagSmith.toc")
	local files, found = 0, {}
	for path in toc:gmatch("\n([%w_\\/]+%.lua)") do
		path = path:gsub("\\", "/")
		if not path:find("^Libs/") then
			files = files + 1
			local code = ("\n" .. slurp("BagSmith/" .. path)):gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
			for _, fn in ipairs(FUNCS) do
				for _ in code:gmatch("[^%w_\"%.:]" .. fn .. "%s*%(") do found[#found + 1] = path .. ": " .. fn end
				if code:find("pcall%(%s*" .. fn .. "%s*[,%)]") then found[#found + 1] = path .. ": pcall " .. fn end
			end
		end
	end
	check(files > 30, "(every file the addon loads but its libraries: " .. files .. ")")
	check(#found == 0, "none of them calls one of the game's bag functions (" .. table.concat(found, "; ") .. ")")
	local hooks = slurp("BagSmith/Core/Hooks.lua")
	local code = hooks:gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
	check(not code:find("openedThem", 1, true) and not code:find("VISIT_RELOAD", 1, true) and not code:find("ControllerTurnedOn", 1, true), "what 2.7.0 kept for its own call's marks is gone: nothing remembered, no stronger /reload line")
	check(not slurp("BagSmith/Core/Controller.lua"):gsub("%-%-[^\n]*", ""):find("ControllerTurnedOn", 1, true), "and the gamepad's code no longer asks for it")
	check(code:find('pcall(CreateFrame, "Button", Hooks.CLICK_NAME, UIParent, "SecureActionButtonTemplate")', 1, true) ~= nil, "the secure button is made as the screen's own child")
	check(code:find('Hooks.CLICK_WHEN = "[nocombat]"', 1, true) ~= nil and code:find("local plain = not (type(IsModifiedClick) == \"function\" and IsModifiedClick())", 1, true) ~= nil, "its lines press nothing in combat, and a modifier held is seen before the click is acted on")
	check(hooks:find("2.7.3-beta1 took it back out", 1, true) ~= nil, "the file's header says what changed")
	local view = slurp("BagSmith/Frames/View.lua"):gsub("%-%-[^\n]*", "")
	check(view:find('self.btnBlizzard:HookScript("OnEnter", function(btn) if ns.Hooks and ns.Hooks.OfferClick then ns.Hooks:OfferClick(btn) end end)', 1, true) ~= nil, "the bags window's button offers it when the pointer comes onto it")
end

------------------------------------------------------------------------
-- 7. The build
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n\r]+)") or ""
	local major, minor, patch, beta = ver:match("^(%d+)%.(%d+)%.(%d+)%-?b?e?t?a?(%d*)$")
	major, minor, patch, beta = tonumber(major), tonumber(minor), tonumber(patch), tonumber(beta)
	local later = major and (major > 2 or (major == 2 and (minor > 7 or (minor == 7 and (patch > 3 or (patch == 3 and (beta == nil or beta >= 1)))))))
	check(later, "the version: 2.7.3-beta1 or later (" .. ver .. ")")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.7%.3\n(.-)\n## 2%.7%.2\n")
	check(sec ~= nil, "a 2.7.3 section, right above 2.7.2")
	sec = sec or ""
	local flat = sec:gsub("\n  ", " ")
	local fixed = "\n" .. (flat:match("\nFixed:\n(.*)$") or "")
	check(fixed:find("\n- After using the 'Blizzard's Bags' button with the mouse and then visiting the bank, the game could refuse to use some items until a /reload, such as learning a recipe or putting a shield spike on a shield.", 1, true) ~= nil, "the fix, in what a player saw")
	check(fixed:find("BagSmith no longer causes this. The button still opens Blizzard's bags in one click.", 1, true) ~= nil, "what is so now")
	check(fixed:find("If you hold a modifier key or have an item on your pointer when you click it, it asks you to press your bag key instead.", 1, true) ~= nil, "and when the click is two steps")
	local long, dash = false, false
	for line in (sec .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no line over 116 characters, no dashes")
	check(not flat:find("add%-on") and not flat:find("game's bags", 1, true) and not flat:find("taint", 1, true) and not flat:find("OpenAllBags", 1, true), "the words players know")
end
